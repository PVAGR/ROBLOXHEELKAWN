import tempfile,unittest,copy,sqlite3
from pathlib import Path
from stage2_ledger import Ledger,Outbox,SCHEMA,grade
from report_evidence import affordability,classify_report,peer_statements,need_evidence,comparable_observations
class T(unittest.TestCase):
 def setUp(self):
  self.t=tempfile.TemporaryDirectory(); self.addCleanup(self.t.cleanup); self.path=Path(self.t.name)/'ledger.sqlite'; self.l=Ledger(self.path); self.o=Outbox(Path(self.t.name)/'out.sqlite'); self.s=dict(world='world1',run='run1',actor='Oak',body=1,control=1); self.p=dict(schema=SCHEMA,proposal='p1',scope=self.s,observed=10,expires=20,offered=['bed:1','bed:2'],chosen='bed:2',prediction=dict(metric='placed',target='bed:2',unit='count',op='ge',value=1,through=30)); self.l.register(self.p)
 def event(self,n,k,t=None,**kw): return dict(schema=SCHEMA,event='e'+str(n),proposal='p1',scope=copy.deepcopy(self.s),option='bed:2',seq=n,tick=t or 10+n,kind=k,reason='host evidence',measurement=None)|kw
 def enter(self): self.l.accept(self.event(1,'bound')); self.l.accept(self.event(2,'entered'))
 def test_success_prediction(self):
  self.enter(); self.l.accept(self.event(3,'completed',measurement=dict(metric='placed',target='bed:2',unit='count',value=0,tick=13))); self.assertEqual(self.l.state('p1')['grade'],'contradicted'); self.assertEqual(self.l.state('p1')['state'],'completed')
 def test_failure_supported_prediction(self):
  self.enter(); self.l.accept(self.event(3,'failed',measurement=dict(metric='placed',target='bed:2',unit='count',value=1,tick=13))); self.assertEqual(self.l.state('p1')['grade'],'supported')
 def test_reorder(self):
  with self.assertRaises(ValueError): self.l.accept(self.event(2,'entered'))
  self.enter(); self.assertEqual(self.l.state('p1')['seq'],2)
 def test_restart_lost_ack(self):
  e=self.event(1,'bound'); self.o.enqueue(e); a=self.l.accept(e); self.l=Ledger(self.path); self.o=Outbox(self.o.path); self.assertEqual(self.o.pending(),[e]); self.assertEqual(self.l.accept(e),a); self.o.ack(a); self.assertEqual(self.o.pending(),[])
 def test_false_ack(self):
  e=self.event(1,'bound'); self.o.enqueue(e)
  with self.assertRaises(ValueError): self.o.ack(dict(event='e1',digest='bad',committed=True))
  self.assertEqual(len(self.o.pending()),1)
 def test_conflict(self):
  self.l.accept(self.event(1,'bound'))
  with self.assertRaises(ValueError): self.l.accept(self.event(1,'bound',reason='changed'))
  with self.assertRaises(ValueError): self.l.accept(self.event(1,'bound',event='other'))
 def test_body_change(self):
  with self.assertRaises(ValueError): self.l.accept(self.event(1,'bound',scope=self.s|{'body':2}))
  self.l.accept(self.event(1,'interrupted')); self.assertEqual(self.l.state('p1')['grade'],'indeterminate')
 def test_scope(self):
  for key in ('world','run','actor','control'):
   with self.assertRaises(ValueError): self.l.accept(self.event(1,'bound',scope=self.s|{key:2 if key=='control' else 'different'}))
 def test_stale(self):
  with self.assertRaises(ValueError): self.l.accept(self.event(1,'bound',21))
  self.l.accept(self.event(1,'rejected',21))
 def test_stale_entry(self):
  self.l.accept(self.event(1,'bound'))
  with self.assertRaises(ValueError): self.l.accept(self.event(2,'entered',21))
 def test_exact_option(self):
  with self.assertRaises(ValueError): self.l.accept(self.event(1,'bound',option='bed:1'))
 def test_invalid_proposal(self):
  with self.assertRaises(ValueError): self.l.register(self.p|{'chosen':'bed:3'})
  with self.assertRaises(ValueError): self.l.register(self.p|{'expires':9})
 def test_duplicate_register(self): self.assertEqual(self.l.register(self.p)['committed'],True)
 def test_no_entry(self):
  with self.assertRaises(ValueError): self.l.accept(self.event(1,'completed'))
 def test_unknown_terminal(self):
  self.enter(); self.l.accept(self.event(3,'unknown')); self.assertEqual(self.l.state('p1')['grade'],'indeterminate')
  with self.assertRaises(ValueError): self.l.accept(self.event(4,'completed'))
 def test_measurement_mismatch(self):
  self.enter(); self.l.accept(self.event(3,'completed',measurement=dict(metric='placed',target='bed:1',unit='count',value=1,tick=13))); self.assertEqual(self.l.state('p1')['grade'],'indeterminate')
 def test_measurement_window(self): self.assertEqual(grade(self.p['prediction'],dict(metric='placed',target='bed:2',unit='count',value=1,tick=31),12,32,'completed'),'indeterminate')
 def test_tick_regression(self):
  self.l.accept(self.event(1,'bound',18))
  with self.assertRaises(ValueError): self.l.accept(self.event(2,'entered',17))
 def test_bed_costs(self):
  for wood in (0,2): self.assertEqual(affordability({'ownInventory':{'wood':wood},'materialCosts':{'bed':{'wood':3}}},'bed')['status'],'insufficient_carried')
 def test_historical_not_inventory(self): self.assertEqual(affordability({'personalEvents':[{'wood':3}],'ownInventory':{'wood':0},'materialCosts':{'bed':{'wood':3}}},'bed')['status'],'insufficient_carried')
 def test_missing_inventory(self): self.assertEqual(affordability({'ownInventory':{},'materialCosts':{'bed':{'wood':3}}},'bed')['status'],'unknown')
 def test_no_new(self): self.assertFalse(classify_report('Nothing new.','no_new_insight',[])['reviewCandidate'])
 def test_routine(self): self.assertFalse(classify_report('Chopped wood.','routine',['event1'])['reviewCandidate'])
 def test_hypothesis(self):
  r=classify_report('Maybe flood.','hypothesis',['event1']); self.assertFalse(r['verified']); self.assertEqual(r['original'],'Maybe flood.')
 def test_unchanged_evidence(self): self.assertFalse(classify_report('Same issue.','new_issue',['event1'],['event1'])['reviewCandidate'])
 def test_peer(self): self.assertEqual([x['text'] for x in peer_statements([dict(actor='a',ref='1',text='dry'),dict(actor='b',ref='2',text='wet')])],['dry','wet'])
 def test_terminal_retry(self):
  self.enter(); e=self.event(3,'completed'); a=self.l.accept(e); self.assertEqual(Ledger(self.path).accept(e),a)
 def test_rollback_before_ack(self):
  with sqlite3.connect(self.path) as c: c.execute("CREATE TRIGGER fail_update BEFORE UPDATE ON proposals BEGIN SELECT RAISE(ABORT,'injected failure'); END")
  e=self.event(1,'bound'); self.o.enqueue(e)
  with self.assertRaises(sqlite3.Error): self.l.accept(e)
  self.assertEqual(self.l.state('p1')['seq'],0); self.assertEqual(self.o.pending(),[e])
  with sqlite3.connect(self.path) as c: c.execute('DROP TRIGGER fail_update')
  self.o.ack(self.l.accept(e)); self.assertEqual(self.o.pending(),[])
 def test_plant_vs_harvest(self):
  a=dict(operation='plant',target='site1',targetIncarnation=1,metric='available',unit='bool'); b=a|{'operation':'harvest'}
  self.assertFalse(comparable_observations(a,b)); self.assertTrue(comparable_observations(a,a)); self.assertFalse(comparable_observations({},{}))
 def test_fullness(self):
  r=need_evidence({'needs':{'hunger':.2},'tick':10},'hunger'); self.assertEqual(r['metric'],'food fullness'); self.assertEqual(r['fraction'],.2)
  self.assertEqual(need_evidence({'needs':{'hunger':1.2}},'hunger')['status'],'unknown')
 def test_sufficient_not_permission(self): self.assertEqual(affordability({'ownInventory':{'wood':3},'materialCosts':{'bed':{'wood':3}}},'bed')['status'],'sufficient_carried_only')
if __name__=='__main__': unittest.main(verbosity=2)
