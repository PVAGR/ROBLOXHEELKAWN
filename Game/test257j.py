"""Actual source excerpts and local SQLite/bridge checks; no Roblox or Qwen."""
import copy, json, sqlite3, tempfile, unittest
from pathlib import Path
from lua_test_harness import run,extract,translate
from test252 import packet
from test255h import obs, output
from model_bridge import validate,ResidentMind
from host_provenance import bind_run, validate_host
from project_reasoning import physical_observations, physical_stage_comparison
P=Path(__file__).parent; R=P/'Complete_Embedded_Source'; B=(R/'ServerStorage/HeelKawn/GenesisBrain.luau').read_text(); W=(R/'ServerScriptService/HeelKawnWorld.luau').read_text(); PERSON=(R/'ServerStorage/HeelKawn/Person.luau').read_text(); BOARD=(R/'ServerStorage/HeelKawn/CreatorBoard.luau').read_text()
H=extract(B,'function B.session()','function B.available(kind)')
PRE='''local B={stats={}};local sessionId;local count=0
local http={GenerateGUID=function()count=count+1;return string.format('%032x',count) end};game={GetService=function()return http end};table.clone=function(x)local out={};for k,v in pairs(x)do out[k]=v end;return out end
local function freshModule()local B={};local sessionId
'''+H+'''\nreturn B end\n'''

def context(run='a'*32,world='b'*32,branch='c'*32,**kw):
 return dict(schema='heelkawn.host-context/1',world=world,branch=branch,run=run,origin='fresh',snapshotStorage='unavailable',mutationJournal='unavailable',**kw)

def modern():
 p=packet();p['hostContext']=context();return p

class Host(unittest.TestCase):
 def test_fresh_host_and_detached_copy(self):
  run(PRE+'''local a=freshModule();local c=a.beginHost(nil,false);assert(c.origin=='fresh' and c.snapshotStorage=='unavailable' and c.mutationJournal=='unavailable' and c.run==a.session() and c.world~=c.branch);c.run='bad';assert(a.hostContext().run==a.session());local p={worldSession=a.session(),tick=0,hostContext={bad=true}};local o=a.hostObservation(p);assert(o.hostContext.run==a.session() and p.hostContext.bad);assert(not a.hostObservation({worldSession='bad',tick=0}));assert(not pcall(a.beginHost,nil,false))''')
 def test_two_restored_copies_fork_and_no_run_reuse(self):
  run(PRE+'''local a=freshModule();local c=a.beginHost(nil,false);local snap={simTick=50,hostLineage=a.hostCheckpoint(50)};local b=freshModule();local d=b.beginHost(snap,false);local e=freshModule().beginHost(snap,true);assert(d.world==c.world and e.world==c.world and d.origin=='fork' and e.origin=='fork' and d.parentBranch==c.branch and e.parentRun==c.run and d.restoredTick==50);assert(d.branch~=e.branch and d.run~=e.run and d.run~=c.run and e.snapshotStorage=='available_not_verified');assert(not b.hostObservation({worldSession=b.session(),tick=49}));assert(b.hostCheckpoint(51).checkpointTick==51);assert(snap.hostLineage.run==c.run)''')
 def test_legacy_checkpoint_no_fabricated_parent(self):
  run(PRE+'''local a=freshModule();local c=a.beginHost({simTick=80},false);assert(c.origin=='legacy_restore' and c.restoredTick==80 and c.parentRun==nil and c.parentBranch==nil);assert(not a.hostObservation({worldSession=c.run,tick=79}));assert(a.hostObservation({worldSession=c.run,tick=80}));assert(a.hostCheckpoint(81).restoredTick==80)''')
 def test_invalid_checkpoint_rejected_before_context(self):
  run(PRE+'''local a=freshModule();a.beginHost(nil,false);local c=a.hostCheckpoint(10);for _,key in ipairs({'world','branch','run','checkpointTick','mutationJournal'}) do local q=table.clone(c);q[key]='bad';local b=freshModule();assert(not pcall(b.beginHost,{simTick=10,hostLineage=q},false));assert(b.hostContext()==nil) end;assert(not pcall(freshModule().beginHost,{simTick=11,hostLineage=c},false));assert(not pcall(freshModule().beginHost,nil,nil))''')
 def test_acks_only_current_batch_and_lost_reply(self):
  fn=extract(B,'function B.flushExact()','function B.enterExact')
  run('''local B={stats={}};local exactQueue={};local exactSync=false;task={spawn=function(f)f()end};for i=1,22 do exactQueue[i]={event='e'..i} end
'''+fn+'''\nB.request=function(_,batch)assert(#batch==20);return {acked={'e1','e1','e22',false,'bogus'}} end;B.flushExact();assert(#exactQueue==21 and exactQueue[1].event=='e2' and exactQueue[21].event=='e22' and B.stats.exactAcked==1);B.request=function()error('lost reply')end;B.flushExact();assert(#exactQueue==21 and not exactSync);B.request=function(_,batch)return {acked={batch[1].event}}end;B.flushExact();assert(#exactQueue==20 and exactQueue[1].event=='e3')''')
 def test_real_event_stamp_and_board_projection(self):
  f=extract(PERSON,'function Person:sparkState()','function Person:sparkObserve')
  run(PRE+'''local a=freshModule();local c=a.beginHost(nil,false);local Person={hostObservationScope=a.hostContext};'''+f+'''\nlocal p=setmetatable({identityKey='A',fullName=function()return 'A' end},{__index=Person});p:sparkEvent(1,'physicalAccessObserved',{component=1});p:sparkEvent(2,'ordinary',{value=1});assert(p.spark.events[1].hostRun==c.run and p.spark.events[1].hostBranch==c.branch and not p.spark.events[2].hostRun);local board=(function()\n'''+translate(BOARD)+'''\nend)();local snap=board.snapshot(p,2,{});assert(snap.personalEvents[1].hostRun==c.run and snap.personalEvents[1].hostBranch==c.branch and not snap.personalEvents[2].hostRun)''')
 def test_live_wiring_and_no_v2_receiver(self):
  self.assertLess(W.index('HKDiag.genesis.beginHost(didLoad'),W.index('pcall(deserializeWorld,savedData)'))
  self.assertIn('snapshot.hostLineage=HKDiag.genesis.hostCheckpoint(simTick)',W)
  self.assertIn('Person.hostObservationScope=HKDiag.genesis.hostContext',W)
  self.assertIn("if kind~='receipt' then snapshot=B.hostObservation(snapshot)",B)
  self.assertIn('probe.Name="HeelKawnHostProvenance257J"',W)
  self.assertNotIn('durable_evidence', (P/'model_bridge.py').read_text())

class Bridge(unittest.TestCase):
 def test_accept_and_reject_forged_durability(self):
  p=modern();self.assertEqual(validate('action',p)['hostContext'],p['hostContext'])
  for field,val in [('mutationJournal','durable'),('snapshotStorage','verified'),('run','d'*32),('branch','b'*32),('checkpointTick',10),('origin','bogus')]:
   q=copy.deepcopy(p);q['hostContext'][field]=val
   with self.assertRaises(ValueError):validate('action',q)
 def test_fork_and_tick_bounds(self):
  p=modern();p['hostContext'].update(origin='fork',parentBranch='d'*32,parentRun='e'*32,restoredTick=10);validate('action',p)
  for k,v in [('restoredTick',11),('restoredTick',True),('parentRun','c'*32),('parentBranch','e'*32)]:
   q=copy.deepcopy(p);q['hostContext'][k]=v
   with self.assertRaises(ValueError):validate('action',q)
 def test_registry_fence_across_actors_and_restart(self):
  with tempfile.TemporaryDirectory() as d:
   p=modern();ResidentMind(d,p);q=copy.deepcopy(p);q['identity']='other';q['exactScope']['actor']='other';ResidentMind(d,q)
   q['hostContext']['branch']='d'*32
   with self.assertRaises(ValueError):ResidentMind(d,q)
   del q['hostContext']
   with self.assertRaises(ValueError):ResidentMind(d,q)
   with sqlite3.connect(Path(d)/'Host_Run_Provenance_257J.sqlite3') as c:self.assertEqual(c.execute('SELECT count(*) FROM host_runs').fetchone()[0],1)
 def test_legacy_then_modern_scope_not_silently_rebound(self):
  with tempfile.TemporaryDirectory() as d:
   bind_run(d,packet())
   with self.assertRaises(ValueError):bind_run(d,modern())
 def test_new_run_is_independent(self):
  with tempfile.TemporaryDirectory() as d:
   p=modern();a=ResidentMind(d,p);q=copy.deepcopy(p);q['worldSession']='e'*32;q['exactScope'].update(world='e'*32,run='e'*32);q['hostContext'].update(run='e'*32,branch='d'*32,origin='fork',parentBranch='c'*32,parentRun='a'*32,restoredTick=10);b=ResidentMind(d,q);self.assertNotEqual(a.path,b.path)
 def test_current_and_ancestor_artifact_never_joined(self):
  p=obs(output());p['hostContext']=context();p['worldSession']='a'*32
  a=copy.deepcopy(p['personalEvents'][0]);b=copy.deepcopy(a);legacy=copy.deepcopy(a)
  a.update(hostRun='a'*32,hostBranch='c'*32);b.update(hostRun='e'*32,hostBranch='d'*32);p['personalEvents']=[legacy,b,a]
  rows=physical_stage_comparison(p);self.assertEqual({r['scopeStatus'] for r in rows},{'unknown_legacy','other_run_historical','current_run'});self.assertTrue(all(r['stageEvidence']['paid_tool_output']['status']=='host_reported' for r in rows))
 def test_invalid_or_inconsistent_event_scope_withheld(self):
  p=obs(output());p['hostContext']=context();p['worldSession']='a'*32
  for patch in [dict(hostRun='a'*32,hostBranch='e'*32),dict(hostRun='e'*32,hostBranch='c'*32),dict(hostRun='a'*32),dict(hostRun='bad',hostBranch='c'*32)]:
   ev=output();ev.update(patch);p['personalEvents']=[ev];self.assertEqual(physical_observations(p),[])
if __name__=='__main__':unittest.main(verbosity=2)
