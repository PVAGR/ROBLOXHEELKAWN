import unittest,tempfile,copy,json
from pathlib import Path
from Review.HK254G.allocation import Allocation
from Review.HK254G.lifecycle import Journal
from Review.HK250E.stage2_ledger import Ledger,SCHEMA
from test252 import packet,Fake
from test253f import typed
from project_reasoning import project_tradeoffs
import model_bridge as bridge

S=packet()['exactScope']; BENCH={'wood':4}; GARDEN={'wood':2}; BED={'wood':3,'fiber':2}
class Alloc(unittest.TestCase):
 def setUp(self):self.a=Allocation(S,{'wood':3,'fiber':2})
 def hold(self,project,cost,amount,now=1,expires=10):return self.a.reserve(S,self.a.revision,now,project,cost,amount,expires,voluntary=True)
 def test_three_plus_one_no_duplicate(self):
  self.hold('bench',BENCH,{'wood':3})
  with self.assertRaises(ValueError):self.hold('garden',GARDEN,GARDEN)
  with self.assertRaises(ValueError):self.hold('bed',BED,BED)
  with self.assertRaises(ValueError):self.a.pay(S,self.a.revision,2,'bench','pay1','bench1','i',BENCH)
  self.a.acquire(S,self.a.revision,2,{'wood':4,'fiber':2});self.hold('bench',BENCH,BENCH,2)
  r=self.a.pay(S,self.a.revision,3,'bench','pay1','bench1','i',BENCH);self.assertEqual(r['after']['wood'],0)
  with self.assertRaises(ValueError):self.a.pay(S,self.a.revision,3,'bench','pay1','bench1','i',BENCH)
 def test_voluntary_priority_change(self):
  self.hold('bench',BENCH,{'wood':3});self.a.release(S,self.a.revision,2,'bench',voluntary=True);self.hold('bed',BED,BED,2)
  self.assertEqual(self.a.pay(S,self.a.revision,3,'bed','paybed','bed1','i',BED)['after'],{'wood':0,'fiber':0})
 def test_expiry_stale_revision(self):
  self.hold('bench',BENCH,{'wood':3});rev=self.a.revision
  with self.assertRaises(ValueError):self.hold('garden',GARDEN,GARDEN,10,20)
  self.a.snapshot(S,10)
  with self.assertRaises(ValueError):self.a.reserve(S,rev,10,'garden',GARDEN,GARDEN,20,voluntary=True)
  self.hold('garden',GARDEN,GARDEN,10,20)
 def test_urgent_interrupt(self):
  self.hold('bed',BED,BED)
  with self.assertRaises(ValueError):self.a.other_debit(S,self.a.revision,2,{'wood':1})
  self.a.other_debit(S,self.a.revision,2,{'wood':1},urgent_authorized=True);self.assertEqual(self.a.holds,{});self.assertEqual(self.a.stock['wood'],2)
  with self.assertRaises(ValueError):self.a.other_debit(S,self.a.revision,3,{'wood':3},urgent_authorized=True)
 def test_external_loss_reconcile(self):
  self.hold('bed',BED,BED);self.a.acquire(S,self.a.revision,2,{'wood':1,'fiber':2});self.assertEqual(self.a.holds,{})
 def test_no_voluntary_no_hold(self):
  with self.assertRaises(ValueError):self.a.reserve(S,0,1,'bed',BED,BED,10)
 def test_scope_and_changed_cost(self):
  self.hold('bed',BED,BED)
  with self.assertRaises(ValueError):self.a.pay({**S,'body':1},self.a.revision,2,'bed','x','bed1','i',BED)
  with self.assertRaises(ValueError):self.a.pay(S,self.a.revision,2,'bed','x','bed1','i',{'wood':2})
 def test_second_payment_target(self):
  self.hold('garden',GARDEN,GARDEN);self.a.pay(S,self.a.revision,2,'garden','a','target','i',GARDEN)
  self.a.acquire(S,self.a.revision,3,{'wood':3});self.hold('garden',GARDEN,GARDEN,3)
  with self.assertRaises(ValueError):self.a.pay(S,self.a.revision,4,'garden','b','target','i',GARDEN)
class Evidence(unittest.TestCase):
 def setUp(self):
  self.t=tempfile.TemporaryDirectory();self.addCleanup(self.t.cleanup);self.root=Path(self.t.name);self.l=Ledger(self.root/'exact.db');self.j=Journal(self.root/'project.db',self.root/'exact.db')
 def binding(self,pid,stage,op,cost=None,target='bench1'):
  self.l.register({'schema':SCHEMA,'proposal':pid,'scope':S,'observed':1,'expires':10,'offered':['o1'],'chosen':'o1','prediction':None})
  b={'proposal':pid,'option':'o1','scope':S,'project':'bench','target':target,'incarnation':'i','operation':op,'stage':stage,'expectedCost':cost or {}};self.j.bind(b);return b
 def event(self,b,seq,kind,t):
  return {'schema':SCHEMA,'event':b['proposal']+str(seq),'proposal':b['proposal'],'scope':S,'option':'o1','seq':seq,'tick':t,'kind':kind,'reason':'fixture','measurement':None}
 def finish(self,b,status='completed'):
  for i,k in enumerate(['bound','entered',status],1):self.l.accept(self.event(b,i,k,i+1))
 def sample(self,b,payload,result='success'):
  return {'id':b['proposal']+'-e','binding':b,'tick':4,'result':result,'payload':payload}
 def test_payment_geometry_access_use_independent(self):
  b=self.binding('p','payment','place',BENCH);self.finish(b);e=self.sample(b,{'cost':BENCH,'before':{'wood':4},'after':{'wood':0},'placed':True});self.j.accept(e)
  self.assertEqual(self.j.summary(S,'bench','bench1','i')['use']['status'],'unknown')
  for pid,stage,op,p in [('g','geometry','construct',{'completed':True,'revision':4}),('a','access','approach',{'reached':True,'revision':4}),('u','use','use',{'success':True,'output':{'tool':1},'before':{'tool':0},'after':{'tool':1}})]:
   z=self.binding(pid,stage,op);self.finish(z);self.j.accept(self.sample(z,p))
  self.assertTrue(all(v['status']=='observed_success' for v in self.j.summary(S,'bench','bench1','i').values()))
 def test_late_ack_and_replay(self):
  b=self.binding('g','geometry','construct');e=self.sample(b,{'completed':True,'revision':2})
  with self.assertRaises(ValueError):self.j.accept(e)
  self.finish(b);self.j.bind(b);a=self.j.accept(e);self.assertEqual(self.j.accept(e),a)
  self.assertEqual(Journal(self.root/'project.db',self.root/'exact.db').summary(S,'bench','bench1','i')['geometry']['refs'],['g-e'])
 def test_wrong_scope_project_incarnation(self):
  b=self.binding('g','geometry','construct');self.finish(b)
  for k,v in [('project','garden'),('incarnation','new'),('scope',{**S,'control':1})]:
   e=self.sample({**b,k:v},{'completed':True,'revision':2})
   with self.assertRaises(ValueError):self.j.accept(e)
 def test_blocked_no_access_claim(self):
  b=self.binding('a','access','approach');self.finish(b,'failed');self.j.accept(self.sample(b,{},'blocked'));self.assertEqual(self.j.summary(S,'bench','bench1','i')['access']['status'],'blocked')
 def test_emergency_interruption_no_use(self):
  b=self.binding('u','use','use');self.finish(b,'interrupted');self.j.accept(self.sample(b,{},'interrupted'));self.assertEqual(self.j.summary(S,'bench','bench1','i')['use']['status'],'interrupted')
 def test_unknown_or_lost_event_not_success(self):
  b=self.binding('g','geometry','construct');self.finish(b,'unknown');self.assertEqual(self.j.summary(S,'bench','bench1','i')['geometry']['status'],'unknown')
  with self.assertRaises(ValueError):self.j.accept(self.sample(b,{'completed':True,'revision':2}))
 def test_distinct_stages_same_proposal(self):
  b=self.binding('both','access','approach');u={**b,'stage':'use','operation':'use'};self.j.bind(u);self.finish(b)
  self.j.accept(self.sample(b,{'reached':True,'revision':4}));e=self.sample(u,{'success':True,'output':{'tool':1},'before':{'tool':0},'after':{'tool':1}});e['id']='use-e';self.j.accept(e)
  v=self.j.summary(S,'bench','bench1','i');self.assertEqual(v['access']['status'],'observed_success');self.assertEqual(v['use']['status'],'observed_success')
 def test_artifact_output_requires_new_id_and_paid_inputs(self):
  b=self.binding('u','use','use');self.finish(b);payload={'success':True,'artifact':'tool42','beforeIds':['old'],'afterIds':['old','tool42'],'cost':{'wood':1,'stone':2,'fiber':1},'before':{'wood':1,'stone':2,'fiber':1},'after':{'wood':0,'stone':0,'fiber':0}}
  for bad in ({**payload,'beforeIds':['old','tool42']},{**payload,'after':{'wood':1,'stone':0,'fiber':0}}):
   with self.assertRaises(ValueError):self.j.accept(self.sample(b,bad))
  self.j.accept(self.sample(b,payload));self.assertEqual(self.j.summary(S,'bench','bench1','i')['use']['status'],'observed_success')
 def test_wrong_debit_and_repeat_component(self):
  b=self.binding('p','payment','place',BENCH);self.finish(b)
  with self.assertRaises(ValueError):self.j.accept(self.sample(b,{'cost':BENCH,'before':{'wood':4},'after':{'wood':1},'placed':True}))
  payload={'cost':BENCH,'before':{'wood':4},'after':{'wood':0},'placed':True};self.j.accept(self.sample(b,payload))
  b=self.binding('p2','payment','place',BENCH);self.finish(b)
  with self.assertRaises(ValueError):self.j.accept(self.sample(b,payload))
class Active(unittest.TestCase):
 def test_live_tradeoff_no_chest_or_reserve_assumption(self):
  p=packet();p['ownInventory']={'wood':3,'fiber':2};p['materialCosts']={'bed':BED,'garden':GARDEN};p['projectEvidence']=typed(p);p['projectEvidence']['reservedOther']={};f=Fake()
  with tempfile.TemporaryDirectory() as d:bridge.ResidentMind(d,p).infer('action',bridge.validate('action',p),f)
  v=json.loads(f.calls[0][0][-1]['content'])['derivedEvidence']['activeProject'];self.assertIsNone(v['budget']['wood']['uncommittedCarried']);self.assertEqual(v['tradeoffs']['selectedCarriedSufficiency'],'short');self.assertEqual(v['tradeoffs']['alternatives'][1]['sharedShortIfSelectedPaid']['wood'],2)
 def test_legacy_receipt_untyped_prediction_never_verified(self):
  from test252 import event
  p=packet();f=Fake()
  with tempfile.TemporaryDirectory() as d:
   m=bridge.ResidentMind(d,p);pid=m.infer('action',p,f)['proposal'];bridge.receipt_batch(d,[event(pid,1,'bound',11),event(pid,2,'entered',12)])
   p['tick']=14;p['personalEvents']=[{'kind':'projectMaterialReceipt','tick':13,'data':{'projectId':7,'proposal':pid,'chest':1,'incarnation':'A','item':'wood','beforeCarried':3,'afterCarried':4,'beforeStored':7,'afterStored':6,'requested':1,'revisionBefore':5,'revisionAfter':6}}];m.infer('action',p,f);r=json.loads(f.calls[-1][0][-1]['content'])['derivedEvidence']['projectTransfers'][0];self.assertEqual((r['projectBinding'],r['predictionGrade']),('unverified','indeterminate'))
 def test_missing_stock_unknown(self):
  p=packet();p['ownInventory']={};v=project_tradeoffs(p,typed(p));self.assertEqual(v['selectedCarriedSufficiency'],'unknown');self.assertIsNone(v['alternatives'][0]['sharedShortIfSelectedPaid']['wood'])
 def test_stale_chest_excluded(self):
  from project_reasoning import typed_projection
  p=packet();x=typed(p);x['storage'][0]['observedTick']=9;self.assertIsNone(typed_projection(p,x)['budget']['wood']['remembered'])
if __name__=='__main__':unittest.main()
