"""Actual HK282 source checks: Lua dispatcher prefix/Genesis adapter + SQLite lineage.
Fixtures are not native physics or model execution. Baseline paths via HK282_BASE.
"""
import os, json, hashlib, sqlite3, tempfile, unittest, importlib.util
from contextlib import closing
from pathlib import Path
from lua_test_harness import run,extract
import test252,test280,test281
from test253 import trans
import local_checkpoint as L
P=Path(__file__).parent
BASE=Path(os.environ.get('HK282_BASE',P))
if BASE!=P:
 spec=importlib.util.spec_from_file_location('baseline_checkpoint',BASE/'local_checkpoint.py');L=importlib.util.module_from_spec(spec);spec.loader.exec_module(L)
W=(BASE/'host_candidate/HeelKawnWorld.luau').read_text()
B=(BASE/'GenesisBrain.luau').read_text()
PRE=test252.PRE.replace(test252.B,B,1)
PREFIX=extract(W,'local function executeTask(person)',' if t.type=="wildlifeHunt"')+'\n dispatched=dispatched+1\nend\n'
# Actual dispatch prefix; simulation services after the dispatch boundary are stubbed.
DISPATCH='''local simTick=12;local dispatched=0;local HKDiag={genesis=B};local dark=false;local pocket=false;local expired=false;local routeStops=0
local Survival={refugeDeadline=function()return expired end,escapePocket=function()return pocket end,agriculturalActionKey=function()return nil end,illumination=function()return dark and 0 or 1 end,count=function()end,noteDarkWork=function()end,routeStop=function()routeStops=routeStops+1 end}
'''+PREFIX+'''Survival.releaseGroundSeat=function()end;Survival.socialReviewIdle=function()end;Survival.observeTaskMotion=function()return false end;Survival.finishTaskTransition=function(p,old)if old and old~=p.task then B.shadowCall('transition',p,old,simTick,'cleared',false)end end
'''+extract(W,'function Survival.executeLivingTask','function Survival.exhaustedStep')+'''local function count(kind)local r=B.shadowReport(true);local n=0;for _,e in ipairs(r.events)do if e.kind==kind then n=n+1 end end;return n end
'''
class Outcomes(unittest.TestCase):
 def test_real_dispatch_emits_entered_once(self):
  run(PRE+DISPATCH+'''begin();local t=bind(11);Survival.executeLivingTask(p);Survival.executeLivingTask(p);assert(dispatched==2 and count('executor_entered')==1 and B.stats.exactEntered==1)''')
 def test_dark_delay_no_entry_until_dispatch(self):
  run(PRE+DISPATCH+'''begin();local t=bind(11);dark=true;simTick=13;Survival.executeLivingTask(p);assert(dispatched==0 and count('executor_entered')==0 and not t.genesisExact.entered);dark=false;simTick=14;Survival.executeLivingTask(p);assert(dispatched==1 and count('executor_entered')==1 and t.genesisExact.entered)''')
 def test_recovery_bypass_no_entry(self):
  run(PRE+DISPATCH+'''begin();local t=bind(11);pocket=true;Survival.executeLivingTask(p);assert(dispatched==0 and count('executor_entered')==0 and not t.genesisExact.entered);pocket=false;expired=true;Survival.executeLivingTask(p);assert(dispatched==0 and count('executor_entered')==0)''')
 def test_invalid_body_no_shadow_entry_even_if_sample_called(self):
  run(PRE+DISPATCH+'''begin();local t=bind(11);p.bodyEpoch=1;B.shadowCall('sample',p,t,12);executeTask(p);assert(dispatched==0 and count('executor_entered')==0 and not p.task and routeStops==1);B.flushExact();cb();assert(#events==2 and events[1].kind=='bound' and events[2].kind=='interrupted')''')
 def test_pre_entry_observation_not_credited_to_exact_choice(self):
  run(PRE+DISPATCH+'''begin();local t=bind(11);B.receiptOutcome(p,t.type,false,12);assert(not t.genesisProposal.done and count('legacy_outcome')==0);executeTask(p);B.receiptOutcome(p,t.type,true,13);assert(t.genesisProposal.done and count('legacy_outcome')==1)''')
 def test_point_transition_retains_exact_binding_and_unknown_terminal(self):
  helper=trans(extract(W,'function Survival.nextResourcePoint','function Survival.resourceApproach'))
  run(PRE+DISPATCH+helper+'''begin();local t=bind(11);executeTask(p);local m=t.genesisExact;local a={choice=1,began=9};t.resourceApproach=a;p.motionSample={task=t,stationary=40,journeyStationary=47};Survival.nextResourcePoint(p,a,'no_contact');assert(p.task==t and t.genesisExact==m and m.entered and not m.terminal and a.choice==2 and not t.genesisProposal.done);assert(count('legacy_outcome')==0);B.shadowCall('transition',p,t,14,'undertaking cleared',false);B.flushExact();cb();assert(#events==3 and events[1].kind=='bound' and events[2].kind=='entered' and events[3].kind=='unknown')''')
 def test_shadow_sample_at_only_live_dispatch_boundary(self):
  self.assertEqual(W.count('HKDiag.genesis.shadowCall("sample",'),1)
  self.assertIn('HKDiag.genesis.shadowCall("sample",person,t,simTick)',PREFIX)
  self.assertGreater(PREFIX.index('shadowCall("sample"'),PREFIX.index('enterExact'))

def raw(tick=10,**line):
 d=test280.world(tick);d['hostLineage'].update(line);r=json.loads(test280.raw(tick));r['wire']=test280.wire(d);r['checksum']=L.checksum(r);return json.dumps(r,separators=(',',':')).encode()
def fork(tick=11,**extra):
 line=dict(branch='d'*32,run='e'*32,origin='fork',parentBranch='b'*32,parentRun='c'*32,restoredTick=10);line.update(extra);return raw(tick,**line)
class Lineage(unittest.TestCase):
 def setUp(self):
  self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup);self.path=Path(self.tmp.name)/'world.sqlite3';self.s=L.Store(self.path,create=True)
 def test_normal_same_run_and_exact_fork(self):
  self.assertEqual(self.s.commit(0,raw()),1);self.assertEqual(self.s.commit(1,fork()),2);self.assertEqual(self.s.commit(2,fork(12)),3);self.assertEqual(L.Store(self.path).load()[-1],fork(12))
 def test_lost_ack_same_bytes(self):
  self.s.commit(0,raw());self.s.commit(1,fork());self.assertEqual(self.s.commit(1,fork()),2);self.assertEqual(self.s.commit(2,fork()),2)
 def test_unrelated_parent_rejected(self):
  self.s.commit(0,raw());bad=fork(parentBranch='f'*32,parentRun='1'*32)
  with self.assertRaises(ValueError):self.s.commit(1,bad)
  self.assertEqual(self.s.load()[0],1)
 def test_stale_parent_tick_rejected(self):
  self.s.commit(0,raw());self.s.commit(1,raw(11))
  with self.assertRaises(ValueError):self.s.commit(2,fork(12))
  self.assertEqual(self.s.load()[1],11)
 def test_sibling_cannot_overwrite(self):
  self.s.commit(0,raw());self.s.commit(1,fork())
  with self.assertRaises(ValueError):self.s.commit(2,fork(12,branch='f'*32,run='1'*32))
 def test_same_run_changed_branch_rejected(self):
  self.s.commit(0,raw())
  with self.assertRaises(ValueError):self.s.commit(1,raw(11,branch='d'*32))
 def test_same_run_changed_restored_tick_rejected(self):
  self.s.commit(0,raw());self.s.commit(1,fork())
  with self.assertRaises(ValueError):self.s.commit(2,fork(12,restoredTick=9))
 def test_unrelated_fresh_run_rejected(self):
  self.s.commit(0,raw())
  with self.assertRaises(ValueError):self.s.commit(1,raw(11,branch='d'*32,run='e'*32))
 def test_empty_private_store_requires_fresh(self):
  with self.assertRaises(ValueError):self.s.commit(0,fork())
 def test_reopen_detects_validly_encoded_conflicting_history(self):
  self.s.commit(0,raw());bad=fork(parentBranch='f'*32,parentRun='1'*32)
  with closing(sqlite3.connect(self.path)) as c:
   c.execute('INSERT INTO checkpoints VALUES (?,?,?,?,?)',(2,11,'a'*32,hashlib.sha256(bad).hexdigest(),bad));c.commit()
  with self.assertRaises(ValueError):L.Store(self.path)
 def test_valid_second_fork_from_latest(self):
  self.s.commit(0,raw());self.s.commit(1,fork());v=fork(12,branch='f'*32,run='1'*32,parentBranch='d'*32,parentRun='e'*32,restoredTick=11);self.assertEqual(self.s.commit(2,v),3)
if __name__=='__main__':unittest.main(verbosity=2)
