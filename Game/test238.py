import unittest,tempfile,time,json,threading,urllib.request,hashlib
from pathlib import Path
import model_bridge as b
from lua_test_harness import run,extract,translate
P=Path(__file__).resolve().parent
W=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
B=(P/'GenesisBrain.luau').read_text();C=(P/'CreatorBoard.luau').read_text()
PRE='table.clone=function(t)local q={};for k,v in pairs(t)do q[k]=v end;return q end\nlocal B=(function()\n'+B+'\nend)();local C=(function()\n'+C+'\nend)();\n'+'''local now=0;os.clock=function()return now end
local http={GenerateGUID=function()return string.rep('a',32) end};local services={HttpService=http,RunService={IsStudio=function()return true end},Players={GetPlayers=function()return {1}end},Workspace={GetAttribute=function()return nil end}};game={GetService=function(_,k)return services[k]end};local cb;task={spawn=function(f)cb=f end,wait=function()end};local function person(id)return {identityKey=id,alive=true,model={},needs={hunger=.8,energy=.8,warmth=.8},spark={},fullName=function(self)return id end,sparkState=function(self)return self.spark end}end
'''
class Fake:
    def __init__(self,data):self.data=data;self.calls=[]
    def model_fingerprint(self,m):return 'fixture-digest'
    def structured_response(self,m,messages,schema,num_predict):self.calls.append((messages,schema));return json.dumps(self.data)
def packet(id='a',tick=10):return {'worldSession':'a'*32,'identity':id,'name':id,'tick':tick,'needs':{'hunger':.8,'energy':.8,'warmth':.8},'activity':'mine','personalEvents':[{'kind':'mine','data':{'amount':2}}]}
def action(id='a',tick=10):return {**packet(id,tick),'candidates':[{'action':'mine','priority':10},{'action':'forage','priority':1}]}
PROPOSAL={'action':'forage','goal':'Gather fruit','prediction':'I might find berries','reflection':'I have seen stone'}
class Bridge(unittest.TestCase):
 def setUp(self):self.temp=tempfile.TemporaryDirectory();self.addCleanup(self.temp.cleanup);self.root=self.temp.name
 def mind(self,p):return b.ResidentMind(self.root,p)
 def test_original_genesis_actual_modules(self):
  self.assertEqual(b.LocalModel.__module__,'mind');self.assertEqual(b.Judgment.__module__,'judgment');self.assertEqual(b.tokens.__module__,'active_memory');self.assertEqual(b.fingerprint.__module__,'truman')
 def test_low_priority_choice_not_overridden_and_original_goal(self):
  p=action();f=Fake(PROPOSAL);r=self.mind(p).infer('action',b.validate('action',p),f);self.assertEqual(r['focus'],'forage');self.assertEqual(f.calls[0][1]['properties']['action']['enum'],['mine','forage']);m=self.mind(p);row=m.rows('SELECT * FROM traces')[0];self.assertEqual(json.loads(row['raw']),PROPOSAL);self.assertIsNone(row['applied']);self.assertEqual(m.judgment.records()[0]['verdict'],None)
 def test_receipts_deduplicate_and_recall(self):
  p=action();m=self.mind(p);r=m.infer('action',p,Fake(PROPOSAL));pid=r['proposal'];q=action(tick=20);q['actionReceipts']=[{'kind':'applied','proposal':pid,'action':'forage','tick':11},{'kind':'outcome','proposal':pid,'action':'forage','tick':12,'success':False}];m.receipts(q);m.receipts(q);self.assertEqual(len(m.judgment.history()),1);self.assertEqual(m.judgment.history()[0]['verdict'],'failure');ctx=m.context(q);self.assertEqual(ctx['recordedOutcomes'][0]['verdict'],'failure');self.assertEqual(ctx['pastIntentionsAndLetters'][0]['appliedTick'],11)
 def test_no_unapplied_or_wrong_person_outcome(self):
  p=action();m=self.mind(p);r=m.infer('action',p,Fake(PROPOSAL));receipt={'kind':'outcome','proposal':r['proposal'],'action':'forage','tick':12,'success':True};q=action(tick=20);q['actionReceipts']=[receipt];m.receipts(q);self.assertFalse(m.judgment.history());other=action('b',20);other['actionReceipts']=[{**receipt,'kind':'applied'},receipt];n=self.mind(other);n.receipts(other);self.assertFalse(n.judgment.history());self.assertFalse(n.context(other)['pastIntentionsAndLetters']);self.assertNotEqual(m.path,n.path)
 def test_rename_same_identity_new_session_separate(self):
  p=action();m=self.mind(p);m.infer('action',p,Fake(PROPOSAL));q={**p,'name':'new name'};self.assertEqual(self.mind(q).path,m.path);q['worldSession']='b'*32;self.assertFalse(self.mind(q).context(q)['pastIntentionsAndLetters'])
 def test_invalid_action_no_proposal(self):
  p=action();m=self.mind(p);witherr={**PROPOSAL,'action':'invent'}
  with self.assertRaises(ValueError):m.infer('action',p,Fake(witherr))
  self.assertEqual(m.rows('SELECT status FROM traces')[0]['status'],'failed');self.assertFalse(m.judgment.records())
 def test_letters_exact_silence_and_trace(self):
  p=packet();m=self.mind(p);raw='  My own words.\n';r=m.infer('letter',p,Fake({'write':True,'text':raw}));self.assertEqual(r['text'],raw);row=m.rows('SELECT * FROM traces WHERE id=?',(r['traceId'],))[0];self.assertEqual(b.fingerprint(json.loads(row['packet'])),r['contextDigest']);s=m.infer('letter',p,Fake({'write':False,'text':''}));self.assertFalse(s['write']);self.assertEqual(len(m.rows("SELECT id FROM traces WHERE status='letter'")),1)
 def test_no_fake_letter_on_model_failure(self):
  p=packet();m=self.mind(p)
  with self.assertRaises(ValueError):m.infer('letter',p,Fake({'write':False,'text':'invented'}))
  self.assertEqual(m.rows('SELECT status FROM traces')[0]['status'],'failed')
 def test_validation(self):
  for q in [{**action(),'worldSession':'../escape'},{**action(),'candidates':[{'action':'a','priority':True}]},{**action(),'tick':True},{**action(),'actionReceipts':[{'proposal':'x'}]}]:
   with self.assertRaises(ValueError):b.validate('action',q)
 def test_async_http_and_busy(self):
  ready=threading.Event();release=threading.Event()
  class Slow(Fake):
   def structured_response(self,*args,**kwargs):ready.set();release.wait(3);return super().structured_response(*args,**kwargs)
  old=b.SERVICE;b.SERVICE=b.Service(self.root,Slow({'write':True,'text':'fixture'}));server=b.ThreadingHTTPServer(('127.0.0.1',0),b.Handler);t=threading.Thread(target=server.serve_forever,daemon=True);t.start()
  def post(path,data):
   req=urllib.request.Request('http://127.0.0.1:%d/%s'%(server.server_port,path),data=json.dumps(data).encode(),headers={'Content-Type':'application/json'});return json.load(urllib.request.urlopen(req,timeout=3))
  try:
   req={'kind':'letter','record':packet()};r=post('submit',req);self.assertTrue(ready.wait(2));self.assertEqual(post('poll',r),{'pending':True});self.assertEqual(post('submit',req),{'busy':True});release.set()
   for i in range(100):
    v=post('poll',r)
    if not v.get('pending'):break
    time.sleep(.02)
   self.assertEqual(v['text'],'fixture')
  finally:release.set();server.shutdown();server.server_close();t.join();b.SERVICE=old
class Lua(unittest.TestCase):
 def lua(self,s):run(PRE+s)
 def test_legal_model_choice_no_weight_cutoff(self):self.lua("local a={{type='mine',weight=10},{type='forage',weight=1},{type='rest',weight=0}};assert(B.modelChoice(a,'forage')==a[2]);assert(not B.modelChoice(a,'rest'));assert(not B.modelChoice(a,'fake'))")
 def test_actual_async_selection_stale_and_receipts(self):self.lua('''local p=person('a');local opts={{type='mine',weight=10},{type='forage',weight=1}};local id=string.rep('b',32);B.request=function(kind,payload)assert(kind=='action' and payload.worldSession==string.rep('a',32) and #payload.candidates==2);return {focus='forage',proposal=id}end;assert(not B.advice(p,opts,10,C,'clear'));assert(not B.available('letter'));cb();local focus,proposal=B.advice(p,opts,11,C,'clear');assert(focus=='forage' and proposal==id);p.task={type='forage'};assert(B.attachDecision(p,p.task,proposal,focus,11));B.outcome(p,'forage',true,12);B.outcome(p,'forage',true,13);local rows=B.receipts(p);assert(#rows==2 and rows[1].kind=='applied' and rows[2].success==true);assert(#B.receipts(person('other'))==0);now=90;B.advice(p,opts,50,C,'clear');cb();p.bodyEpoch=1;assert(not B.advice(p,opts,51,C,'clear'));assert(#B.receipts(p)==2)''')
 def test_no_receipt_for_stale_or_other_action(self):self.lua("local p=person('a');local id=string.rep('b',32);p.task={type='mine'};assert(not B.attachDecision(p,p.task,id,'forage',1));assert(B.attachDecision(p,p.task,id,'mine',1));p.controlEpoch=1;B.outcome(p,'mine',true,2);assert(#B.receipts(p)==1)")
 def test_board_uses_same_person_and_no_fabrication(self):self.lua('''local p=person('a');local s=C.new();B.request=function(kind,payload)assert(kind=='letter' and payload.identity=='a' and payload.worldSession==B.session());return {write=true,text='  exact text ',model='qwen',traceId=string.rep('a',32),contextDigest=string.rep('b',64)}end;C.step(s,{p},25,B);assert(#s.rows==0);cb();assert(#s.rows==1 and s.rows[1].text=='  exact text ' and #s.rows[1].contextDigest==64);now=130;B.request=function()return nil end;C.step(s,{p},50,B);cb();assert(#s.rows==1 and s.errors==1)''')
 def test_poll_transport(self):self.lua('''local n=0;http.JSONEncode=function(_,v)return v end;http.JSONDecode=function(_,v)return v end;http.RequestAsync=function(_,r)n=n+1;if n==1 then assert(r.Url:match('/submit$'));return {Success=true,Body={job='a'}} elseif n==2 then return {Success=true,Body={pending=true}} else assert(r.Url:match('/poll$'));return {Success=true,Body={write=false,text=''}} end end;local r=B.request('letter',{});assert(n==3 and r.write==false)''')
 def test_context_learning_preserved(self):self.lua('''local p=person('a');local tick=0;for i=1,16 do for _,weather in ipairs({'clear','rain'})do tick=tick+1;p.task={type='mine'};B.beginContext(p,p.task,weather,tick);assert(B.observeContext(p,'mine',weather=='clear',tick,weather))end end;local d={{type='mine',weight=1.05},{type='roam',weight=1}};assert(B.applyContext(p,d,'rain',tick)==1 and d[1].weight<d[2].weight)''')
 def test_actual_world_wiring(self):
  p=extract(W,'local function pickTask(person)','-- Phase 15: Autonomous Roaming');self.assertLess(p.index('Survival.applyWorkEvidence(person,desires)'),p.index('HKDiag.genesis.modelChoice'));self.assertLess(p.index('HKDiag.genesis.modelChoice'),p.index('HKDiag.genesis.attachDecision'));self.assertIn('survival: hunger',p[:p.index('HKDiag.genesis.modelChoice')]);self.assertIn('HKDiag.creatorBoard.step,HKDiag.creatorLetters,people,simTick,HKDiag.genesis',W);self.assertIn('HKDiag.genesis.outcome(p,action,success,simTick,currentWeather)',W)
 def test_syntax_ui(self):run((P/'CreatorBoardUI.luau').read_text(),False)
 def test_manifest(self):
  m=json.loads((P/'MANIFEST.json').read_text());self.assertEqual(m['unchanged_existing'],42)
  for k,h in m['source_sha256'].items():self.assertEqual(hashlib.sha256((P/'Complete_Embedded_Source'/(k+'.luau')).read_bytes()).hexdigest(),h)
if __name__=='__main__':unittest.main(verbosity=2)
