import json,tempfile,threading,time,unittest,urllib.request,hashlib
from pathlib import Path
from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
from lxml import etree as E
import model_bridge as b
import test238 as old
from lua_test_harness import run
P=Path(__file__).resolve().parent
class OllamaFixture(BaseHTTPRequestHandler):
    requests=[]; digest='sha256:fixture'; mode='normal'
    def log_message(self,*args):pass
    def answer(self,d):
        raw=json.dumps(d).encode();self.send_response(200);self.send_header('Content-Type','application/json');self.send_header('Content-Length',str(len(raw)));self.end_headers();self.wfile.write(raw)
    def do_GET(self):self.answer({'models':[{'name':b.MODEL,'digest':self.digest}]})
    def do_POST(self):
        p=json.loads(self.rfile.read(int(self.headers['Content-Length'])));self.requests.append(p)
        schema=p['format']['properties'];value={'ready':'ready'} if 'ready' in schema else {'write':True,'text':'Fixture model response only.'}
        if self.mode=='invalid':value={'unexpected':True}
        self.answer({'model':b.MODEL,'done_reason':'stop','message':{'content':json.dumps(value)}})
class Integration(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup);self.path=Path(self.tmp.name)/'pin.json'
        OllamaFixture.requests=[];OllamaFixture.digest='sha256:fixture';OllamaFixture.mode='normal'
        self.server=ThreadingHTTPServer(('127.0.0.1',0),OllamaFixture);threading.Thread(target=self.server.serve_forever,daemon=True).start();self.addCleanup(self.server.server_close);self.addCleanup(self.server.shutdown)
        self.backend=type('FixtureBackend',(b.Backend,),{'base':'http://127.0.0.1:'+str(self.server.server_port)})
    def test_actual_genesis_http_schema_pin_and_letter(self):
        fp=b.preflight(self.backend,self.path);self.assertEqual(fp,'sha256:fixture');self.assertEqual(json.loads(self.path.read_text()),{'model':b.MODEL,'digest':fp});self.assertEqual(OllamaFixture.requests[0]['keep_alive'],'30m');self.assertFalse(OllamaFixture.requests[0]['think'])
        svc=b.Service(self.tmp.name,self.backend,fp);job=svc.submit('letter',old.packet())['job']
        for _ in range(150):
            r=svc.poll(job)
            if not r.get('pending'):break
            time.sleep(.02)
        self.assertEqual(r['text'],'Fixture model response only.');self.assertEqual(r['model'],b.MODEL);self.assertEqual(OllamaFixture.requests[1]['format']['required'],['write','text'])
    def test_pin_refuses_changed_weights(self):
        b.preflight(self.backend,self.path);OllamaFixture.digest='changed'
        with self.assertRaisesRegex(ValueError,'digest differs'):b.preflight(self.backend,self.path)
        self.assertEqual(json.loads(self.path.read_text())['digest'],'sha256:fixture');self.assertEqual(len(OllamaFixture.requests),1)
    def test_invalid_preflight_does_not_pin(self):
        OllamaFixture.mode='invalid'
        with self.assertRaisesRegex(ValueError,'invalid output'):b.preflight(self.backend,self.path)
        self.assertFalse(self.path.exists())
    def test_bad_letter_reports_error_no_fake_post(self):
        fp=b.preflight(self.backend,self.path);OllamaFixture.mode='invalid';svc=b.Service(self.tmp.name,self.backend,fp);job=svc.submit('letter',old.packet())['job']
        for _ in range(150):
            r=svc.poll(job)
            if not r.get('pending'):break
            time.sleep(.02)
        self.assertTrue(r['unavailable']);self.assertIn('invalid letter',r['error']);self.assertNotIn('text',r)
    def test_bridge_health_and_request_error(self):
        fp=b.preflight(self.backend,self.path);oldsvc=b.SERVICE;b.SERVICE=b.Service(self.tmp.name,self.backend,fp);self.addCleanup(setattr,b,'SERVICE',oldsvc)
        s=ThreadingHTTPServer(('127.0.0.1',0),b.Handler);threading.Thread(target=s.serve_forever,daemon=True).start();self.addCleanup(s.server_close);self.addCleanup(s.shutdown)
        url='http://127.0.0.1:'+str(s.server_port)
        with urllib.request.urlopen(url+'/health') as res: r=json.load(res)
        self.assertEqual(r['protocol'],241);self.assertTrue(r['ready']);self.assertEqual(r['digest'],fp)
        req=urllib.request.Request(url+'/submit',data=b'{"kind":"letter","record":{}}',headers={'Content-Type':'application/json'})
        try:urllib.request.urlopen(req)
        except urllib.error.HTTPError as e:self.assertEqual(e.code,400);self.assertEqual(json.load(e)['error'],'identity')
        else:self.fail('invalid request accepted')
class Transport(unittest.TestCase):
    def test_http_disabled_error_visible(self):run(old.PRE+'''http.JSONEncode=function(_,v)return v end;http.RequestAsync=function()error('HTTP requests are not enabled')end;local r=B.request('letter',{});assert(r.unavailable and r.error:find('not enabled'));local s=C.new();local p=person('a');local q=C.begin(s,p,1,1);assert(not C.finish(s,q,r,2,true));assert(s.errors==1 and s.silence==0 and #s.rows==0 and s.status:find('not enabled'))''')
    def test_trust_fallback_and_long_poll(self):run(old.PRE+'''local n=0;http.JSONEncode=function(_,v)return v end;http.JSONDecode=function(_,v)return v end;http.RequestAsync=function(_,r)n=n+1;if n==1 then assert(r.Url:find('127.0.0.1',1,true));error('Trust check failed') elseif n==2 then assert(r.Url:find('localhost',1,true));return {Success=true,Body={job='a'}} elseif n<100 then return {Success=true,Body={pending=true}} else return {Success=true,Body={write=false,text=''}} end end;local r=B.request('letter',{});assert(n==100 and r.write==false)''')
    def test_no_ambiguous_submit_retry(self):run(old.PRE+'''local n=0;http.JSONEncode=function(_,v)return v end;http.RequestAsync=function()n=n+1;error('Timed out')end;local r=B.request('letter',{});assert(r.unavailable and n==1)''')
    def test_http_400_detail(self):run(old.PRE+'''http.JSONEncode=function(_,v)return v end;http.JSONDecode=function(_,v)return v end;http.RequestAsync=function()return {Success=false,StatusCode=400,Body={error='packet bounds'}}end;local r=B.request('letter',{});assert(r.unavailable and r.error=='packet bounds')''')
    def test_saved_http_property_and_manifest(self):
        t=E.parse(str(P/'HeelKawn_241_Connected.rbxlx'));self.assertEqual(t.xpath('//Item[@class="HttpService"]/Properties/bool[@name="HttpEnabled"]')[0].text,'true');m=json.loads((P/'MANIFEST_241.json').read_text());self.assertEqual(m['unchanged_scripts'],44);self.assertEqual(hashlib.sha256((P/'HeelKawn_241_Connected.rbxlx').read_bytes()).hexdigest(),m['candidate_sha256'])
    def test_current_world_wiring(self):
        w=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
        from lua_test_harness import extract
        part=extract(w,'local function pickTask(person)','-- Phase 15: Autonomous Roaming')
        self.assertLess(part.index('Survival.applyWorkEvidence(person,desires)'),part.index('HKDiag.genesis.modelChoice'))
        self.assertLess(part.index('HKDiag.genesis.modelChoice'),part.index('HKDiag.genesis.attachDecision'))
        self.assertIn('survival: hunger',part[:part.index('HKDiag.genesis.modelChoice')])
        self.assertIn('b.step(s,people,simTick,HKDiag.genesis,currentWeather,available)',w)
        self.assertIn('HKDiag.genesis.outcome(p,action,success,simTick,currentWeather)',w)
    def test_timeout_budget_consistent(self):self.assertEqual(b.INFERENCE_TIMEOUT,240);self.assertIn('for i=1,150 do',(P/'GenesisBrain.luau').read_text())
if __name__=='__main__':unittest.main(verbosity=2)
