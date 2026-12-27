import unittest,tempfile,time,json,hashlib,sqlite3,zipfile
from pathlib import Path
from lua_test_harness import run
import model_bridge as b
from studio_transport import start
from websockets.sync.client import connect
P=Path(__file__).parent
B=(P/'GenesisBrain.luau').read_text();W=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
PRE='''table.clone=function(t)local q={};for k,v in pairs(t)do q[k]=v end;return q end
typeof=type
local B=(function()\n'''+B+'''\nend)()
local now=0;os.clock=function()return now end
local http={GenerateGUID=function()return string.rep('a',32) end};local services={HttpService=http,RunService={IsStudio=function()return true end},Players={GetPlayers=function()return {1}end},Workspace={GetAttribute=function()return nil end}};game={GetService=function(_,k)return services[k]end};local cb;task={spawn=function(f)cb=f end,wait=function()end};local p={identityKey='actor',alive=true,model={},needs={hunger=.8,energy=.8,warmth=.8},spark={},sparkState=function(self)return self.spark end}
local C={snapshot=function(p,tick)return {identity=p.identityKey,tick=tick}end,village=function()return 'founding'end}
local opts={{type='construct',kind='bed',componentId=1,weight=5},{type='construct',kind='chest',componentId=2,weight=3},{type='roam',weight=1}}
local id=string.rep('b',32);local offered;local events
B.shadow.enabled=true
B.request=function(kind,payload)
 if kind=='receipt' then events=payload;local ids={};for _,e in ipairs(payload)do ids[#ids+1]=e.event end;return {acked=ids}end
 offered=payload;assert(#payload.exactOptions==3 and #payload.candidates==2);return {focus='construct',proposal=id,exactToken=payload.exactOptions[2].token}
end
local function begin()assert(not B.advice(p,opts,10,C,'clear'));cb();assert(B.pendingReview(p,11,'clear'))end
local function bind(tick) local d,prop=B.advice(p,opts,tick,C,'clear');assert(d==opts[2] and prop==id);p.task={type=d.type,kind=d.kind,componentId=d.componentId};assert(B.attachDecision(p,p.task,prop,d.type,tick));B.shadowCall('bind',p,p.task,prop,d,opts,tick);return p.task end
'''
class Fake:
 def __init__(self,token='o2'):self.token=token;self.calls=[]
 def model_fingerprint(self,m):return 'fixture-digest'
 def structured_response(self,m,messages,schema,num_predict):
  self.calls.append((messages,schema));return json.dumps({'action':self.token,'goal':'Store items','prediction':'Storage may be available','reflection':'Previous attempt blocked'})
def packet():
 return {'worldSession':'a'*32,'identity':'actor','name':'Actor','tick':10,'needs':{'hunger':.8,'energy':.8,'warmth':.8},'ownInventory':{'wood':2},'materialCosts':{'bed':{'wood':3}},'candidates':[{'action':'construct','priority':5}],'exactScope':{'world':'a'*32,'run':'a'*32,'actor':'actor','body':0,'control':0},'exactExpires':2410,'exactOptions':[{'token':'o1','action':'construct','target':'bed','incarnation':'1','detail':'bed','priority':5},{'token':'o2','action':'construct','target':'chest','incarnation':'2','detail':'chest','priority':3}]}
def event(pid,seq,kind,tick,token='o2'):
 return {'schema':b.SCHEMA,'event':'event'+str(seq),'proposal':pid,'scope':packet()['exactScope'],'option':token,'seq':seq,'tick':tick,'kind':kind,'reason':'fixture'}
class LiveLua(unittest.TestCase):
 def test_same_category_exact_lower_weight(self):run(PRE+"begin();local t=bind(11);assert(t.componentId==2 and t.genesisExact.token==offered.exactOptions[2].token);assert(B.stats.exactBound==1)")
 def test_changed_target_reject(self):run(PRE+"begin();opts[2].componentId=3;assert(not B.advice(p,opts,11,C,'clear'));assert(B.stats.discarded==1);B.flushExact();cb();assert(events[1].kind=='rejected' and B.stats.exactAcked==1)")
 def test_ambiguous_reject(self):run(PRE+"begin();opts[4]=table.clone(opts[2]);assert(not B.advice(p,opts,11,C,'clear'));assert(B.stats.discarded==1)")
 def test_scope_changed_reject(self):run(PRE+"begin();p.controlEpoch=1;assert(not B.advice(p,opts,11,C,'clear'));assert(B.stats.discarded==1)")
 def test_entry_expiry(self):run(PRE+"begin();local t=bind(11);assert(not B.enterExact(p,t,2411));assert(not B.enterExact(p,t,2412));B.flushExact();cb();assert(#events==2 and events[1].kind=='bound' and events[2].kind=='interrupted')")
 def test_actual_entry_and_terminal(self):run(PRE+"begin();local t=bind(11);assert(B.enterExact(p,t,12));assert(B.enterExact(p,t,13));B.shadowCall('transition',p,t,14,'task cleared',false);B.flushExact();cb();assert(#events==3 and events[1].kind=='bound' and events[2].kind=='entered' and events[3].kind=='unknown' and B.stats.exactAcked==3 and B.stats.exactQueued==0)")
 def test_lost_ack_retries_same_events(self):run(PRE+"begin();local t=bind(11);local first;B.request=function(kind,payload)first=payload[1].event;return {unavailable=true,error='lost ack'}end;B.flushExact();cb();assert(B.stats.exactQueued==1);B.request=function(kind,payload)assert(payload[1].event==first);return {acked={first}}end;B.flushExact();cb();assert(B.stats.exactQueued==0 and B.stats.exactAcked==1)")
 def test_scope_change_after_binding(self):run(PRE+"begin();local t=bind(11);p.bodyEpoch=1;assert(not B.enterExact(p,t,12));B.flushExact();cb();assert(events[2].kind=='interrupted')")
 def test_stale_async_offer_swept(self):run(PRE+"begin();now=130;B.shadowCall('sweep',{p},12);cb();assert(events[1].kind=='rejected')")
 def test_source_wiring(self):
  self.assertIn('selected=exactChoice',W);self.assertNotIn('modelChoice(desires,focus)',W);self.assertIn('HKDiag.genesis.enterExact(person,t,simTick)',W);self.assertIn('HKDiag.genesis.flushExact()',W);self.assertIn('HeelKawnExactDecisionEnabled',W)
class Bridge(unittest.TestCase):
 def setUp(self):self.temp=tempfile.TemporaryDirectory();self.addCleanup(self.temp.cleanup);self.root=self.temp.name
 def infer(self,model=None):
  p=b.validate('action',packet());return b.ResidentMind(self.root,p).infer('action',p,model or Fake())
 def test_exact_token_enum_and_registration(self):
  f=Fake();r=self.infer(f);self.assertEqual(r['exactToken'],'o2');self.assertEqual(r['focus'],'construct');self.assertEqual(f.calls[0][1]['properties']['action']['enum'],['o1','o2']);self.assertEqual(b.exact_ledger(self.root).state(r['proposal'])['state'],'generated');ctx=json.loads(f.calls[0][0][-1]['content']);self.assertEqual(ctx['derivedEvidence']['affordability']['bed']['status'],'insufficient_carried')
 def test_category_not_accepted_as_token(self):
  with self.assertRaises(ValueError):self.infer(Fake('construct'))
 def test_packet_validation(self):
  for mutate in (lambda p:p['exactOptions'][1].update(token='o1'),lambda p:p['exactScope'].update(actor='other'),lambda p:p.update(exactExpires=99999),lambda p:p['exactOptions'][0].update(action='mine')):
   p=packet();mutate(p)
   with self.assertRaises(ValueError):b.validate('action',p)
 def test_receipt_commit_and_replay(self):
  pid=self.infer()['proposal'];es=[event(pid,1,'bound',11),event(pid,2,'entered',12),event(pid,3,'unknown',13)];r=b.receipt_batch(self.root,es);self.assertEqual(r['acked'],['event1','event2','event3']);self.assertEqual(b.receipt_batch(self.root,es)['acked'],r['acked']);state=b.exact_ledger(self.root).state(pid);self.assertEqual(state['state'],'unknown');self.assertEqual(state['grade'],'indeterminate')
 def test_reject_wrong_exact_token(self):
  pid=self.infer()['proposal'];r=b.receipt_batch(self.root,[event(pid,1,'bound',11,'o1')]);self.assertEqual(r['acked'],[]);self.assertEqual(b.exact_ledger(self.root).state(pid)['state'],'generated')
 def test_websocket_live_exact_and_receipts(self):
  service=b.Service(self.root,Fake());server=start(service,0);self.addCleanup(server.shutdown)
  with connect('ws://127.0.0.1:'+str(server.socket.getsockname()[1]),proxy=None) as ws:
   def post(path,data):
    ws.send(json.dumps({'id':'fixture','path':path,'data':data}));return json.loads(ws.recv(timeout=3))['result']
   self.assertTrue(post('hello',{})['exactDecision']);j=post('submit',{'kind':'action','record':packet()})
   for _ in range(100):
    r=post('poll',j)
    if not r.get('pending'):break
    time.sleep(.02)
   self.assertEqual(r['exactToken'],'o2');ack=post('receipt',{'events':[event(r['proposal'],1,'bound',11),event(r['proposal'],2,'entered',12)]});self.assertEqual(ack['acked'],['event1','event2'])
if __name__=='__main__':unittest.main(verbosity=2)
