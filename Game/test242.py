import json, time, threading, tempfile, unittest, urllib.request, urllib.error, hashlib
from pathlib import Path
from http.server import ThreadingHTTPServer
import model_bridge as b
import test238 as old
from studio_transport import start
from websockets.sync.client import connect
from websockets.exceptions import InvalidStatus
from lua_test_harness import run
from launch_heelkawn import relay_world
P=Path(__file__).resolve().parent
class NativeTransport(unittest.TestCase):
 def setUp(self):
  self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup)
  self.svc=b.Service(self.tmp.name,old.Fake({'write':True,'text':'  Fixture only.  '}))
 def test_ws_roundtrip_real_socket_and_exact_model_text(self):
  server=start(self.svc,0);self.addCleanup(server.shutdown)
  with connect('ws://127.0.0.1:'+str(server.socket.getsockname()[1]),proxy=None) as ws:
   def post(path,data):
    ws.send(json.dumps({'id':'id1','path':path,'data':data}));r=json.loads(ws.recv(timeout=3));self.assertEqual(r['id'],'id1');return r['result']
   self.assertEqual(post('hello',{}),{'ready':True,'protocol':242});job=post('submit',{'kind':'letter','record':old.packet()})
   for _ in range(100):
    r=post('poll',job)
    if not r.get('pending'):break
    time.sleep(.02)
   self.assertEqual(r['text'],'  Fixture only.  ');self.assertEqual(r['model'],b.MODEL)
   self.assertTrue(post('wrong',{}).get('unavailable'))
 def test_ws_rejects_browser_origin(self):
  server=start(self.svc,0);self.addCleanup(server.shutdown)
  with self.assertRaises(InvalidStatus):
   with connect('ws://127.0.0.1:'+str(server.socket.getsockname()[1]),origin='https://example.com',proxy=None):pass
 def test_http_auth_all_routes(self):
  token='a'*64;prev=b.AUTH_TOKEN;b.AUTH_TOKEN=token;self.addCleanup(setattr,b,'AUTH_TOKEN',prev);prevsvc=b.SERVICE;b.SERVICE=self.svc;self.addCleanup(setattr,b,'SERVICE',prevsvc)
  server=ThreadingHTTPServer(('127.0.0.1',0),b.Handler);threading.Thread(target=server.serve_forever,daemon=True).start();self.addCleanup(server.server_close);self.addCleanup(server.shutdown)
  url='http://127.0.0.1:'+str(server.server_port)
  for path,body in [('health',None),('submit',b'{}'),('poll',b'{}')]:
   for headers in [{},{'Authorization':'Bearer wrong'}]:
    with self.assertRaises(urllib.error.HTTPError) as e:urllib.request.urlopen(urllib.request.Request(url+'/'+path,data=body,headers=headers));
    self.assertEqual(e.exception.code,401)
  with urllib.request.urlopen(urllib.request.Request(url+'/health',headers={'Authorization':'Bearer '+token})) as r:self.assertEqual(json.load(r)['protocol'],242)
  self.assertEqual(self.svc.jobs,{})
  def post(path,data):
   req=urllib.request.Request(url+'/'+path,data=json.dumps(data).encode(),headers={'Authorization':'Bearer '+token,'Content-Type':'application/json'})
   with urllib.request.urlopen(req) as r:return json.load(r)
  job=post('submit',{'kind':'letter','record':old.packet()})
  for _ in range(100):
   result=post('poll',job)
   if not result.get('pending'):break
   time.sleep(.02)
  self.assertEqual(result['text'],'  Fixture only.  ')
 def test_relay_place_generated_only_and_validation(self):
  src=Path(self.tmp.name)/'original.rbxlx';src.write_text('local relayUrl = ""\nlocal relayToken = ""');before=src.read_bytes();out=relay_world('https://test.trycloudflare.com','b'*64,src);self.assertEqual(src.read_bytes(),before);self.assertIn('https://test.trycloudflare.com',out.read_text());self.assertIn('b'*64,out.read_text());self.assertNotEqual(out,src)
  with self.assertRaises(ValueError):relay_world('http://127.0.0.1','b'*64,src)
class LuaTransport(unittest.TestCase):
 def test_mock_ws_success_and_cleanup(self):
  run(old.PRE+'''local events={};local function signal(k)return {Connect=function(_,f)events[k]=f;return {Disconnect=function()events[k]=nil end}end}end
Enum={WebStreamClientType={WebSocket=1},WebStreamClientState={Open=1}};local ws={ConnectionState=1,Error=signal('error'),Closed=signal('closed'),MessageReceived=signal('message')};local calls={};local closed=false
http.JSONEncode=function(_,v)return v end;http.JSONDecode=function(_,v)return v end;http.CreateWebStreamClient=function(_,k,r)assert(k==1 and r.Url=='ws://localhost:8767');return ws end;http.RequestAsync=function()error('should not use HTTP')end
ws.Send=function(_,r)calls[#calls+1]=r.path;local d={ready=true,protocol=242};if r.path=='submit' then d={job='x'} elseif r.path=='poll' then d={write=true,text='exact'} end;events.message({id='wrong',result={bad=true}});events.message({id=r.id,result=d})end;ws.Close=function()closed=true end
local r=B.request('letter',{});assert(r.text=='exact' and closed and not next(events));assert(table.concat(calls,',')=='hello,submit,poll')''')
 def test_no_resubmit_after_websocket_submit_error(self):
  run(old.PRE+'''local events={};local function signal(k)return {Connect=function(_,f)events[k]=f;return {Disconnect=function()events[k]=nil end}end}end;Enum={WebStreamClientType={WebSocket=1},WebStreamClientState={Open=1}};local ws={ConnectionState=1,Error=signal('error'),Closed=signal('closed'),MessageReceived=signal('message')};local count=0;local httpCount=0;http.JSONEncode=function(_,v)return v end;http.JSONDecode=function(_,v)return v end;http.CreateWebStreamClient=function()return ws end;http.RequestAsync=function()httpCount=httpCount+1 end;ws.Close=function()end;ws.Send=function(_,r)if r.path=='hello' then events.message({id=r.id,result={ready=true,protocol=242}})else count=count+1;error('ambiguous submit')end end;local r=B.request('letter',{});assert(r.unavailable and count==1 and httpCount==0)''')
 def test_private_rejection_visible(self):
  run(old.PRE+'''Enum={WebStreamClientType={WebSocket=1}};http.CreateWebStreamClient=function()error('WebSocket blocked')end;http.RequestAsync=function()error('Request to private/reserved IP addresses is not allowed')end;http.JSONEncode=function(_,v)return v end;local r=B.request('letter',{});assert(r.unavailable and r.error:find('private/reserved',1,true))''')
 def test_original_http_path_when_ws_unavailable(self):
  run(old.PRE+'''local n=0;http.JSONEncode=function(_,v)return v end;http.JSONDecode=function(_,v)return v end;http.RequestAsync=function(_,r)n=n+1;if n==1 then return {Success=true,Body={job='x'}} else return {Success=true,Body={write=false,text=''}} end end;local r=B.request('letter',{});assert(n==2 and r.write==false)''')
 def test_build_integrity(self):
  m=json.loads((P/'MANIFEST_242.json').read_text());self.assertEqual(m['unchanged_scripts'],44);self.assertEqual(hashlib.sha256((P/'HeelKawn_242_Studio_Bridge.rbxlx').read_bytes()).hexdigest(),m['candidate_sha256']);self.assertIn('local relayToken = ""',(P/'GenesisBrain.luau').read_text())
if __name__=='__main__':unittest.main(verbosity=2)
