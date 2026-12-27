import unittest,tempfile,copy,sqlite3
from pathlib import Path
from Review.HK256I.durable_evidence import Receiver,Sender,ack

class Durable(unittest.TestCase):
 def setUp(self):
  self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup);p=Path(self.tmp.name);self.rp=p/'receiver.db';self.sp=p/'sender.db'
  self.r=Receiver(self.rp);self.r.register_run('world','run');self.s=Sender(self.sp,'world','run');self.scope=dict(world='world',run='run',actor='a',body=1,control=1);self.b=dict(project='p',target='bench',incarnation='i1',stage='payment',expectedCost={'wood':4});self.pay=dict(cost={'wood':4},before={'wood':5},after={'wood':1},placed=True)
  self.send('scope',at=0)
 def packet(self,kind,at=1,aid=None,b=None,result=None,payload=None,s=None):return self.s.append(s or self.scope,at,kind,aid,b,result,payload)
 def send(self,*args,**kw):
  e=self.packet(*args,**kw);self.s.acknowledge(self.r.accept(e));return e
 def intent(self,b=None,aid='attempt',at=1):return self.send('intent',at,aid,b or self.b)
 def success(self,b=None,aid='attempt',at=2,payload=None):return self.send('outcome',at,aid,b or self.b,'success',payload if payload is not None else self.pay)
 def summary(self,s=None,b=None):
  b=b or self.b;return self.r.summary(s or self.scope,b['project'],b['target'],b['incarnation'])
 def test_payment(self):self.intent();self.success();self.assertEqual(self.summary()['payment'][0]['status'],'success');self.assertEqual(self.summary()['use'],[])
 def test_lost_ack_after_commit(self):
  self.intent();e=self.packet('outcome',2,'attempt',self.b,'success',self.pay);a=self.r.accept(e);self.r=Receiver(self.rp);self.s=Sender(self.sp,'world','run');self.assertEqual(self.s.pending(),[e]);self.assertEqual(self.r.accept(e),a);self.s.acknowledge(a);self.assertEqual(self.s.pending(),[]);self.assertEqual(len(self.summary()['payment']),1)
 def test_sender_crash_before_delivery(self):
  e=self.packet('intent',1,'attempt',self.b);self.s=Sender(self.sp,'world','run');self.assertEqual(self.s.pending(),[e]);self.s.acknowledge(self.r.accept(e));self.assertEqual(self.summary()['payment'][0]['status'],'unknown')
 def test_crash_after_mutation_before_outcome_no_replay(self):
  self.intent();self.r=Receiver(self.rp);self.s=Sender(self.sp,'world','run');self.assertEqual(self.s.pending(),[]);self.assertEqual(self.summary()['payment'][0]['status'],'unknown')
 def test_conflicting_reuse(self):
  e=self.intent();e['binding']['target']='other';self.assertRaises(ValueError,self.r.accept,e);self.assertEqual(len(self.summary()['payment']),1)
 def test_gap_recovered(self):
  e=self.packet('intent',1,'attempt',self.b);f=self.packet('outcome',2,'attempt',self.b,'success',self.pay);self.assertRaises(ValueError,self.r.accept,f);self.r.accept(e);self.r.accept(f);self.assertEqual(self.summary()['payment'][0]['status'],'success')
 def test_bad_ack(self):
  e=self.packet('intent',1,'attempt',self.b);a=self.r.accept(e);a['digest']='bad';self.assertRaises(ValueError,self.s.acknowledge,a);self.assertEqual(self.s.pending(),[e])
 def test_scope_change_pending_unknown(self):
  self.intent();new=dict(self.scope,body=2);self.send('scope',at=2,s=new);self.assertEqual(self.summary()['payment'][0]['status'],'unknown');self.assertEqual(self.summary(new)['payment'],[]);e=self.packet('outcome',3,'attempt',self.b,'success',self.pay);self.assertRaises(ValueError,self.r.accept,e)
 def test_old_duplicate_after_scope_change(self):
  e=self.intent();self.send('scope',at=2,s=dict(self.scope,control=2));self.assertEqual(self.r.accept(e),ack(e))
 def test_other_actor_cannot_claim(self):
  self.intent();other=dict(self.scope,actor='b');self.send('scope',at=2,s=other);e=self.packet('outcome',3,'attempt',self.b,'success',self.pay,s=other);self.assertRaises(ValueError,self.r.accept,e)
 def test_replaced_component_not_same(self):
  self.intent();self.success();other=dict(self.b,incarnation='i2');self.assertEqual(self.summary(b=other)['payment'],[])
 def test_interrupted_is_not_use(self):
  b=dict(self.b,stage='use',expectedCost={});self.intent(b);self.send('outcome',2,'attempt',b,'interrupted',{});self.assertEqual(self.summary()['use'][0]['status'],'interrupted')
 def test_access_not_use(self):
  b=dict(self.b,stage='access',expectedCost={});self.intent(b);self.success(b,payload={'reached':True,'revision':3});self.assertEqual(self.summary()['access'][0]['status'],'success');self.assertEqual(self.summary()['use'],[])
 def test_measured_tool_use(self):
  b=dict(self.b,stage='use',expectedCost={});self.intent(b);p=dict(success=True,artifact='tool1',beforeIds=[],afterIds=['tool1'],cost={'wood':1},before={'wood':2},after={'wood':1});self.success(b,payload=p);self.assertEqual(self.summary()['use'][0]['status'],'success')
 def test_false_payment_rejected_before_queue(self):
  self.intent();bad=dict(self.pay,after={'wood':5});self.assertRaises(ValueError,self.packet,'outcome',2,'attempt',self.b,'success',bad);self.assertEqual(self.s.pending(),[])
 def test_double_payment_rejected(self):
  self.intent();self.success();self.intent(aid='again',at=3);e=self.packet('outcome',4,'again',self.b,'success',self.pay);self.assertRaises(ValueError,self.r.accept,e);self.assertEqual(self.summary()['payment'][1]['status'],'unknown')
 def test_cross_run_duplicate_payment_rejected(self):
  self.intent();self.success();self.r.close_run('world','run');self.r.register_run('world','next');s=Sender(self.sp,'world','next');sc=dict(self.scope,run='next');self.r.accept(s.append(sc,0,'scope'));self.r.accept(s.append(sc,1,'intent','b',self.b));e=s.append(sc,2,'outcome','b',self.b,'success',self.pay);self.assertRaises(ValueError,self.r.accept,e)
 def test_new_run_separation(self):
  self.intent();self.assertRaises(ValueError,self.r.register_run,'world','next');self.r.close_run('world','run');self.r.register_run('world','next');self.assertEqual(self.summary(dict(self.scope,run='next'))['payment'],[])
 def test_unknown_run(self):
  s=Sender(self.sp,'world','unknown');e=s.append(dict(self.scope,run='unknown'),0,'scope');self.assertRaises(ValueError,self.r.accept,e)
 def test_wrong_binding(self):
  self.intent();e=self.packet('outcome',2,'attempt',dict(self.b,target='other'),'success',self.pay);self.assertRaises(ValueError,self.r.accept,e)
 def test_tick_regression(self):self.intent();self.assertRaises(ValueError,self.packet,'intent',0,'second',self.b)
 def test_wrong_expected_cost(self):
  self.intent();bad=dict(cost={'wood':3},before={'wood':5},after={'wood':2},placed=True);self.assertRaises(ValueError,self.packet,'outcome',2,'attempt',self.b,'success',bad)
 def test_duplicate_concurrent(self):
  from concurrent.futures import ThreadPoolExecutor
  self.intent();e=self.packet('outcome',2,'attempt',self.b,'success',self.pay)
  with ThreadPoolExecutor(max_workers=4) as pool: result=list(pool.map(self.r.accept,[e]*4))
  self.assertEqual(result,[ack(e)]*4);self.assertEqual(len(self.summary()['payment']),1)
 def test_world_run_must_differ(self):self.assertRaises(ValueError,self.r.register_run,'same','same')
 def test_failed_commit_rolls_back(self):
  self.intent();e=self.packet('outcome',2,'attempt',self.b,'success',self.pay)
  with sqlite3.connect(self.rp) as c:c.execute("CREATE TRIGGER fail_event BEFORE INSERT ON events WHEN NEW.seq=3 BEGIN SELECT RAISE(ABORT,'fixture crash'); END")
  self.assertRaises(sqlite3.IntegrityError,self.r.accept,e);self.assertEqual(self.summary()['payment'][0]['status'],'unknown')
  with sqlite3.connect(self.rp) as c:c.execute('DROP TRIGGER fail_event')
  self.r.accept(e);self.assertEqual(self.summary()['payment'][0]['status'],'success')
if __name__=='__main__':unittest.main()
