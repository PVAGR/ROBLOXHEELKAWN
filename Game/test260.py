import json,sqlite3,tempfile,unittest,hashlib
from pathlib import Path
from test259l import BASE,SCOPE,GIFT,GIFT_FIX,obs,ev,B,S
from lua_test_harness import run,extract,translate
from project_reasoning import measured_life_events
from EXPORT_NATIVE_260 import qualify
STACK='''Survival.dropLimits={wood=10};a.inventory.wood=5;b.inventory.wood=1;Survival.payload=function()return {item='wood',amount=4} end;Survival.acceptPayload=function(p,pl)p.inventory.wood=p.inventory.wood+2;return 2 end;Survival.takePayload=function(p,pl)p.inventory.wood=p.inventory.wood-pl.amount end;'''
class Host(unittest.TestCase):
 def test_partial_gift(self):
  run(BASE+SCOPE+GIFT+GIFT_FIX+STACK+'''assert(Survival.give(a,{},'wood',4));assert(a.inventory.wood==3 and b.inventory.wood==3);local x,y=a.events[1].data,b.events[1].data;assert(x.sequence==y.sequence and x.requested==4 and x.amount==2 and x.pairedDelta==2 and y.pairedDelta==-2 and x.carriedAfter==3 and y.carriedAfter==3)''')
 def test_full_gift(self):
  run(BASE+SCOPE+GIFT+GIFT_FIX+STACK+'''Survival.acceptPayload=function(p,pl)p.inventory.wood=p.inventory.wood+pl.amount;return pl.amount end;assert(Survival.give(a,{},'wood',4));assert(a.inventory.wood==1 and b.inventory.wood==5 and a.events[1].data.amount==4)''')
 def test_refusal(self):
  run(BASE+SCOPE+GIFT+GIFT_FIX+STACK+'''Survival.acceptPayload=function()return 0 end;assert(not Survival.give(a,{},'wood',4));assert(a.inventory.wood==5 and b.inventory.wood==1 and #a.events==0 and #b.events==0)''')
 def test_scope_and_conservation(self):
  run(BASE+SCOPE+GIFT+GIFT_FIX+STACK+'''local s=Survival.capturePersonStack(a,b,{item='wood',amount=4});a.inventory.wood=3;b.inventory.wood=2;Survival.recordPersonStack(a,b,s,2);assert(#a.events==0);b.inventory.wood=3;b.controlEpoch=9;Survival.recordPersonStack(a,b,s,2);assert(#a.events==0);assert(not Survival.capturePersonStack(a,a,{item='wood',amount=1}))''')
 def test_callback_isolation(self):
  run(BASE+SCOPE+GIFT+GIFT_FIX+STACK+'''a.sparkEvent=function()error('offline')end;assert(Survival.give(a,{},'wood',4));assert(#b.events==1 and a.inventory.wood==3 and b.inventory.wood==3)''')
 def test_board_scope(self):
  f=extract(S,'function Person:sparkState()','function Person:sparkObserve');run('local Person={hostObservationScope=function()return {run="R",branch="B"}end};'+f+'''local p=setmetatable({identityKey='P',fullName=function()return 'P'end},{__index=Person});p:sparkEvent(1,'physicalPersonStackObserved',{sequence=1,item='wood',requested=4,amount=2,carriedBefore=5,carriedAfter=3,pairedDelta=2,peer='Q',direction='give',bodyEpoch=1,controlEpoch=2});local board=(function()\n'''+translate(B)+'''\nend)();local e=board.snapshot(p,1,{}).personalEvents[1];assert(e.data.requested==4 and e.data.pairedDelta==2 and e.hostRun=='R')''')
def gift(**changes):
 d=dict(sequence=7,item='wood',peer='B',direction='give',requested=4,amount=2,carriedBefore=5,carriedAfter=3,pairedDelta=2);d.update(changes);return ev('physicalPersonStackObserved',d)
class Projection(unittest.TestCase):
 def test_valid(self):
  r=measured_life_events(obs(gift()))[0];self.assertEqual(r['transferStatus'],'partial_payload');self.assertEqual(r['stage'],'person_stack_transfer');self.assertEqual(measured_life_events(obs(gift(requested=2)))[0]['transferStatus'],'full_payload')
 def test_invalid(self):
  for c in [dict(amount=3),dict(requested=1),dict(pairedDelta=-2),dict(item='tool:x'),dict(peer='actor'),dict(amount=True)]:self.assertEqual(measured_life_events(obs(gift(**c))),[],c)
 def test_receive_and_conflict(self):
  self.assertEqual(measured_life_events(obs(gift(direction='receive',carriedBefore=1,carriedAfter=3,pairedDelta=-2)))[0]['direction'],'receive');self.assertEqual(measured_life_events(obs(gift(),gift(requested=3))),[])
 def test_model_context(self):
  import model_bridge as b
  from test252 import Fake
  p=b.validate('action',obs(gift()));f=Fake()
  with tempfile.TemporaryDirectory() as d:b.ResidentMind(d,p).infer('action',p,f)
  self.assertEqual(json.loads(f.calls[0][0][-1]['content'])['derivedEvidence']['measuredLifeEvents'][0]['stage'],'person_stack_transfer')
class Export(unittest.TestCase):
 def test_missing(self):
  with tempfile.TemporaryDirectory() as d:r=qualify(d);self.assertFalse(r['summary']['ledgerPresent']);self.assertEqual(r['summary']['traces'],0)
 def test_real_fixture_join_prune_and_read_only(self):
  import model_bridge as b
  from test252 import Fake
  p=b.validate('action',obs(gift()));f=Fake()
  with tempfile.TemporaryDirectory() as d:
   mind=b.ResidentMind(d,p);mind.infer('action',p,f)
   with mind.db() as c:
    t=c.execute('SELECT * FROM traces').fetchone();req={'messages':f.calls[0][0]};prompt=json.loads(req['messages'][-1]['content']);prompt['derivedEvidence'].pop('measuredLifeEvents');req['messages'][-1]['content']=json.dumps(prompt);c.execute('INSERT INTO inference_attempts VALUES(?,?,?,?,?,?,?,?)',(t['id'],1,'fixture',json.dumps(req),None,'{}',None,1.0))
   before={q:hashlib.sha256(q.read_bytes()).digest() for q in Path(d).rglob('*.sqlite3')};r=qualify(d);after={q:hashlib.sha256(q.read_bytes()).digest() for q in Path(d).rglob('*.sqlite3')};self.assertEqual(before,after);self.assertEqual(r['summary']['promptEvidenceCounts']['measuredLifeEvents:pruned'],1);self.assertEqual(r['summary']['traces'],1);self.assertEqual(r['summary']['readErrors'],0);self.assertEqual(r['residents'][0]['qualification'][0]['receiptJoin'],'scope_and_offer_matched')
if __name__=='__main__':unittest.main(verbosity=2)
