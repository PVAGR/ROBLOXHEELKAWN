"""Regression of production adapter with real loopback HTTP and mocked model outputs, not real Qwen."""
import json, tempfile, threading, time, unittest, hashlib, urllib.request
from pathlib import Path
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from lxml import etree as E
import model_bridge as b
import test238 as old
from lua_test_harness import run
from studio_transport import start
from websockets.sync.client import connect
P=Path(__file__).resolve().parent
class OllamaFixture(BaseHTTPRequestHandler):
    responses=[]; requests=[]
    def log_message(self,*args):pass
    def send(self,data,status=200):
        raw=json.dumps(data).encode();self.send_response(status);self.send_header('Content-Type','application/json');self.send_header('Content-Length',str(len(raw)));self.end_headers();self.wfile.write(raw)
    def do_GET(self):self.send({'models':[{'name':b.MODEL,'digest':'fixture-digest'}]})
    def do_POST(self):
        p=json.loads(self.rfile.read(int(self.headers['Content-Length'])));self.requests.append(p)
        if 'ready' in p.get('format',{}).get('properties',{}) if isinstance(p.get('format'),dict) else False:
            return self.send({'model':b.MODEL,'done_reason':'stop','message':{'content':'{"ready":"ready"}'}})
        status,result=self.responses.pop(0) if self.responses else (500,{'error':'Unexpected fixture call'})
        self.send(result,status)
def result(text,reason='stop'):return (200,{'model':b.MODEL,'done_reason':reason,'message':{'content':text},'eval_count':12})
class Inference(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup);OllamaFixture.requests=[];OllamaFixture.responses=[]
        self.server=ThreadingHTTPServer(('127.0.0.1',0),OllamaFixture);threading.Thread(target=self.server.serve_forever,daemon=True).start();self.addCleanup(self.server.server_close);self.addCleanup(self.server.shutdown)
        self.backend=type('FixtureBackend',(b.Backend,),{'base':'http://127.0.0.1:'+str(self.server.server_port)})
    def mind(self,p=None):return b.ResidentMind(self.tmp.name,p or old.packet())
    def attempts(self,m):return m.rows('SELECT * FROM inference_attempts ORDER BY attempt')
    def test_real_transport_letter_exact(self):
        text='  Fixture only; exact spaces.\nSecond line.  ';OllamaFixture.responses=[result('LETTER\n'+text)]
        m=self.mind();r=m.infer('letter',old.packet(),self.backend);self.assertEqual(r['text'],text);self.assertTrue(r['write']);a=self.attempts(m)[0];self.assertEqual(a['raw'],'LETTER\n'+text);self.assertNotIn('format',OllamaFixture.requests[0]);self.assertEqual(OllamaFixture.requests[0]['options']['temperature'],.65)
    def test_silence_not_retried_or_letter(self):
        OllamaFixture.responses=[result('PASS')];m=self.mind();r=m.infer('letter',old.packet(),self.backend);self.assertFalse(r['write']);self.assertEqual(len(OllamaFixture.requests),1);self.assertEqual(m.rows('SELECT status FROM traces')[0]['status'],'silent')
    def test_500_fallback_then_letter(self):
        OllamaFixture.responses=[(500,{'error':'runner failed fixture'}),result('LETTER\nFixture')];m=self.mind();r=m.infer('letter',old.packet(),self.backend);self.assertEqual(r['text'],'Fixture');a=self.attempts(m);self.assertEqual(len(a),2);self.assertIn('runner failed fixture',a[0]['error']);self.assertTrue(OllamaFixture.requests[1]['think']);self.assertFalse(OllamaFixture.requests[0]['think'])
    def test_length_then_valid_action(self):
        OllamaFixture.responses=[result('{"action":"forage"','length'),result(json.dumps(old.PROPOSAL))];p=old.action();m=self.mind(p);r=m.infer('action',p,self.backend);self.assertEqual(r['focus'],'forage');a=self.attempts(m);self.assertEqual(a[0]['raw'],'{"action":"forage"');self.assertIn('length',a[0]['error']);self.assertEqual(OllamaFixture.requests[1]['format'],'json');self.assertEqual(len(m.judgment.records()),1)
    def test_invalid_action_then_fail(self):
        OllamaFixture.responses=[result(json.dumps({**old.PROPOSAL,'action':'madeUp'})),result('{}')];m=self.mind(old.action());self.assertRaises(ValueError,m.infer,'action',old.action(),self.backend);self.assertEqual(len(self.attempts(m)),2);self.assertFalse(m.judgment.records());self.assertEqual(m.rows('SELECT status FROM traces')[0]['status'],'failed')
    def test_truncated_letter_never_posted(self):
        OllamaFixture.responses=[result('LETTER\nUnfinished','length'),result('unframed')];m=self.mind();self.assertRaises(ValueError,m.infer,'letter',old.packet(),self.backend);self.assertEqual(len(self.attempts(m)),2);self.assertEqual(m.rows('SELECT status FROM traces')[0]['status'],'failed')
    def test_empty_receipt_object_and_context(self):
        p={**old.packet(),'actionReceipts':{}};b.validate('letter',p);self.assertEqual(p['actionReceipts'],[]);OllamaFixture.responses=[result('PASS')];m=self.mind(p);m.infer('letter',p,self.backend);sent=json.loads(OllamaFixture.requests[0]['messages'][1]['content']);self.assertNotIn('actionReceipts',sent['observation']);self.assertNotIn('worldSession',sent['observation']);self.assertEqual(sent['observation']['personalEvents'],p['personalEvents']);self.assertEqual(json.loads(m.rows('SELECT packet FROM traces')[0]['packet'])['observation']['worldSession'],p['worldSession'])
    def test_real_ws_242_compatibility_and_letter(self):
        OllamaFixture.responses=[result('LETTER\nFixture WS')];svc=b.Service(self.tmp.name,self.backend,'fixture-digest');server=start(svc,0);self.addCleanup(server.shutdown)
        with connect('ws://127.0.0.1:'+str(server.socket.getsockname()[1]),proxy=None) as ws:
            def post(path,data):
                ws.send(json.dumps({'id':'fixture','path':path,'data':data}));return json.loads(ws.recv(timeout=3))['result']
            self.assertEqual(post('hello',{}),{'ready':True,'protocol':242});job=post('submit',{'kind':'letter','record':old.packet()})
            for _ in range(100):
                r=post('poll',job)
                if not r.get('pending'):break
                time.sleep(.02)
            self.assertEqual(r['text'],'Fixture WS')
    def test_preflight_pin(self):
        path=Path(self.tmp.name)/'pin.json';self.assertEqual(b.preflight(self.backend,path),'fixture-digest');self.assertEqual(json.loads(path.read_text())['model'],b.MODEL)
    def test_timeout_not_repeated(self):
        class Slow(self.backend):
            @classmethod
            def call(cls,path,payload=None,timeout=8):
                if path=='/api/chat':raise TimeoutError('fixture timeout')
                return super().call(path,payload,timeout)
        m=self.mind();self.assertRaises(TimeoutError,m.infer,'letter',old.packet(),Slow);self.assertEqual(len(self.attempts(m)),1)
class World(unittest.TestCase):
    def test_accelerated_advice_still_legal(self):
        run(old.PRE+'''local p=person('a');local opts={{type='mine',weight=10},{type='forage',weight=1}};local id=string.rep('b',32);B.request=function()return {focus='forage',proposal=id}end;B.advice(p,opts,10,C,'clear');now=25;cb();local focus=B.advice(p,opts,1010,C,'clear');assert(focus=='forage')''')
    def test_accelerated_advice_wrong_weather_rejected(self):
        run(old.PRE+'''local p=person('a');local opts={{type='mine',weight=10},{type='forage',weight=1}};B.request=function()return {focus='forage',proposal=string.rep('b',32)}end;B.advice(p,opts,10,C,'clear');now=25;cb();assert(not B.advice(p,opts,1010,C,'rain'))''')
    def test_expired_advice_rejected(self):
        run(old.PRE+'''local p=person('a');local opts={{type='mine',weight=10},{type='forage',weight=1}};B.request=function()return {focus='forage',proposal=string.rep('b',32)}end;B.advice(p,opts,10,C,'clear');now=121;cb();assert(not B.advice(p,opts,1010,C,'clear'))''')
    def test_preservation(self):
        m=json.loads((P/'MANIFEST_243.json').read_text());self.assertEqual(m['unchanged_scripts'],44);self.assertEqual(hashlib.sha256((P/'HeelKawn_243_Resident_Inference.rbxlx').read_bytes()).hexdigest(),m['candidate_sha256']);self.assertEqual(m['changed_scripts'],['ServerStorage/HeelKawn/GenesisBrain','ServerScriptService/HeelKawnWorld']);
        for k,h in m['source_sha256'].items():self.assertEqual(hashlib.sha256((P/'Complete_Embedded_Source'/(k+'.luau')).read_bytes()).hexdigest(),h)
        xml=E.parse(str(P/'HeelKawn_243_Resident_Inference.rbxlx'));self.assertEqual(xml.xpath('//Item[@class="HttpService"]/Properties/bool[@name="HttpEnabled"]')[0].text,'true')
if __name__=='__main__':unittest.main(verbosity=2)
