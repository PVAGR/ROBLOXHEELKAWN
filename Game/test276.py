"""Joint-review checks against actual staged excerpts. No native graphics or Qwen."""
import json, pathlib, tempfile, threading, time, unittest, urllib.error
from unittest.mock import patch, Mock, MagicMock
import model_bridge as b
from lua_test_harness import extract,run
from test253 import trans
from test252 import packet,Fake
import test255
from test261 import context
from experience_context import pack
P=pathlib.Path(__file__).parent
W=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
G=(P/'Complete_Embedded_Source/ServerStorage/HeelKawn/GenesisBrain.luau').read_text()
C=(P/'Complete_Embedded_Source/ServerStorage/HeelKawn/CreatorBoard.luau').read_text()
HELP=extract(W,'function Survival.shelterStepKey','function Survival.fetchConstructionBundle')
FETCH=trans(extract(W,'function Survival.fetchConstructionBundle','function Survival.finishSharedFoodTask'))
CLONE='table.clone=function(t)local r={};for k,v in pairs(t)do r[k]=v end;return r end;'
PRE=CLONE+'''simTick=3532;HKDiag={creatorBoard={},genesis={shadowCall=function()end}};Survival={stockQuantity=function(n)return type(n)=='number' and n>=0 and n<math.huge and n%1==0 end};local cost={wood=8};local comp={id=1,incarnation='inc',type='grand_wall',progress=.5};Construction={getComponentType=function()return {cost=cost}end,getComponent=function()return comp end};local q={id=7,status='active',detail='Missing material for planned component',lastBlocker={code='missing_material',detail='Missing material for planned component',tick=3475}};local a={kind='place',type='grand_wall',position={X=2,Y=4,Z=6},rotationY=0};local t={type='construct',action=a};local events={};local p={identityKey='A',bodyEpoch=1,controlEpoch=2,inventory={wood=13},spark={projects={shelter=q}},task=t,sparkState=function(self)return self.spark end,sparkEvent=function(_,tick,kind,data)events[#events+1]={tick=tick,kind=kind,data=data}end};local group={id='g'};local member={role='builder'};Survival.cwMember=function()return group,member end;Survival.buildBundleCapacity=function()return false,'wood' end;Survival.count=function()end;'''+HELP+FETCH
class Material(unittest.TestCase):
 def test_three_native_funded_examples(self):
  for have,need,kind in ((13,8,'grand_wall'),(9,8,'grand_wall'),(10,5,'wide_floor')):
   with self.subTest(have=have):run(PRE+f'''p.inventory.wood={have};cost.wood={need};a.type='{kind}';assert(Survival.fetchConstructionBundle(p,t,cost)=='ready');Survival.observeShelterStep(p,t,q,a,cost,'funded_travel');local r=Survival.currentShelterStep(p,simTick);assert(r and r.funded and r.deficit.wood==0 and r.required.wood=={need} and r.access=='unknown');assert(q.detail==nil and q.lastMaterialFailure.tick==3475 and #events==1 and p.inventory.wood=={have});Survival.observeShelterStep(p,t,q,a,cost,'funded_travel');assert(#events==1)''')
 def test_exact_equality_and_later_debit(self):
  run(PRE+'''p.inventory.wood=8;assert(Survival.fetchConstructionBundle(p,t,cost)=='ready');Survival.observeShelterStep(p,t,q,a,cost,'funded_travel');p.inventory.wood=7;local r=Survival.currentShelterStep(p,3533);assert(r and r.phase=='material_shortfall' and r.deficit.wood==1 and not r.funded)''')
 def test_one_short_and_storage_not_carried(self):
  run(PRE+'''p.inventory.wood=7;p.storedInventory={wood=100};assert(Survival.fetchConstructionBundle(p,t,cost)=='blocked');Survival.observeShelterStep(p,t,q,a,cost,'fetching_materials');local r=Survival.currentShelterStep(p,simTick);assert(r.deficit.wood==1 and not r.funded and q.detail and #events==0)''')
 def test_change_recipe_position_or_scope_invalidates(self):
  run(PRE+'''Survival.observeShelterStep(p,t,q,a,cost,'funded_travel');cost.wood=9;assert(not Survival.currentShelterStep(p,simTick));cost.wood=8;a.position.X=3;assert(not Survival.currentShelterStep(p,simTick));a.position.X=2;p.controlEpoch=3;assert(not Survival.currentShelterStep(p,simTick));p.controlEpoch=2;p.bodyEpoch=2;assert(not Survival.currentShelterStep(p,simTick));p.bodyEpoch=1;t.action={};assert(not Survival.currentShelterStep(p,simTick));t.action=a;q.id=8;assert(not Survival.currentShelterStep(p,simTick));q.id=7;p.task=nil;assert(not Survival.currentShelterStep(p,simTick))''')
 def test_group_incompatible(self):
  run(PRE+'''t.cwGroup='other';assert(not Survival.observeShelterStep(p,t,q,a,cost,'funded_travel'));assert(q.detail and #events==0);t.cwGroup='g';member.role='timber';assert(not Survival.observeShelterStep(p,t,q,a,cost,'funded_travel'));member.role='builder';assert(Survival.observeShelterStep(p,t,q,a,cost,'funded_travel'));group.id='changed';assert(not Survival.currentShelterStep(p,simTick))''')
 def test_capacity_collision_and_access_not_erased(self):
  for reason,code in [('Backpack cannot fit remaining wood','missing_material'),('Cannot reach planned placement','unreachable'),('Technical construction capacity reached','technical_capacity'),('overlap','structural_conflict'),('ownership','ownership')]:
   run(PRE+f'''q.detail={json.dumps(reason)};q.blocker={{detail=q.detail,code='{code}',tick=3500}};Survival.observeShelterStep(p,t,q,a,cost,'funded_travel');assert(q.detail=={json.dumps(reason)} and q.blocker and #events==0 and Survival.currentShelterStep(p,simTick).access=='unknown')''')
 def test_paid_finish_zero_new_cost_and_replaced_component(self):
  run(PRE+'''p.inventory.wood=0;t.workId=1;t.workIncarnation='inc';t.action=nil;assert(Survival.observeShelterStep(p,t,q,comp,{},'paid_work'));local r=Survival.currentShelterStep(p,simTick);assert(r.paid and r.funded and next(r.required)==nil and r.placement=='previously_paid_component');comp.incarnation='new';assert(not Survival.currentShelterStep(p,simTick))''')
 def test_interrupted_work_and_future_tick(self):
  run(PRE+'''Survival.observeShelterStep(p,t,q,a,cost,'funded_travel');assert(not Survival.currentShelterStep(p,simTick-1));q.status='paused';assert(not Survival.currentShelterStep(p,simTick));q.status='active';p.task={type='restGround'};assert(not Survival.currentShelterStep(p,simTick))''')
 def test_real_fetch_then_actual_place_no_duplicate_debit(self):
  # Existing Construction commit is executed with a controlled engine/resource fixture.
  run(test255.Physical().core()+CLONE+'''HKDiag={creatorBoard={},genesis={shadowCall=function()end}};local q={id=7,status='active',detail='Missing material'};p.spark={projects={shelter=q}};p.sparkState=function(self)return self.spark end;local action={type='workbench',kind='place',position={X=1,Y=2,Z=3},rotationY=0};local t={type='construct',action=action};p.task=t;Construction.getComponentType=function(k)return componentTypes[k]end;'''+HELP+FETCH+'''assert(Survival.fetchConstructionBundle(p,t,{wood=4})=='ready');Survival.observeShelterStep(p,t,q,action,{wood=4},'funded_travel');assert(payments==0);guard=false;assert(not Construction.placeComponent(p,'workbench',{},0,{}).success and payments==0);guard=true;local r=Construction.placeComponent(p,'workbench',{},0,{tick=simTick});assert(r.success and payments==1 and p.inventory.wood==0);t.workId=r.id;t.workIncarnation='inc';t.action=nil;Survival.observeShelterStep(p,t,q,components[r.id],{},'paid_work');assert(Survival.currentShelterStep(p,simTick).paid);assert(Construction.advanceProgress(r.id,1,p,51).success and payments==1);assert(not Survival.currentShelterStep(p,51))''')
 def test_host_wiring(self):
  self.assertIn('Survival.observeShelterStep(person,t,project,action,def.cost,status=="ready"',W);self.assertIn('Survival.observeShelterStep(person,t,project,comp,{},"paid_work")',W);self.assertIn('projects.shelter.currentConstruction=current',C);self.assertIn('currentConstruction=Survival.currentShelterStep(p,simTick)',W)

def live_packet():
 p=packet();p.update(activity='construct',ownInventory={'wood':8},materialCosts={'shelter':{'wood':8}})
 p['projects']={'shelter':{'id':7,'status':'active','lastMaterialFailure':{'code':'missing_material','detail':'Missing material','tick':5},'currentConstruction':{'projectId':7,'stepKey':'grand_wall:2:4:6:0','component':'grand_wall','phase':'funded_travel','observedTick':10,'phaseTick':9,'paid':False,'required':{'wood':8},'carried':{'wood':8},'deficit':{'wood':0},'funded':True,'access':'unknown','placement':'unknown'}}}
 return p
class Projection(unittest.TestCase):
 def test_current_and_historical_separate(self):
  p=live_packet();r=b.current_shelter_evidence(p);self.assertEqual(r['current']['deficit'],{'wood':0});self.assertEqual(r['historicalFailure']['tick'],5);self.assertEqual(r['historicalFailure']['priorStepIdentity'],'unknown')
 def test_wrong_inventory_tick_phase_cost_or_project_ignored(self):
  for mut in (lambda p:p['ownInventory'].update(wood=7),lambda p:p['projects']['shelter']['currentConstruction'].update(observedTick=9),lambda p:p.update(activity='restGround'),lambda p:p['materialCosts']['shelter'].update(wood=9),lambda p:p['projects']['shelter'].update(id=8),lambda p:p['projects']['shelter']['currentConstruction'].update(paid=True)):
   p=live_packet();mut(p);self.assertNotIn('current',b.current_shelter_evidence(p))
 def test_bridge_prompt_and_audit(self):
  p=live_packet();f=Fake()
  with tempfile.TemporaryDirectory() as d:
   m=b.ResidentMind(d,b.validate('action',p));m.infer('action',p,f);sent=json.loads(f.calls[0][0][-1]['content']);self.assertEqual(sent['derivedEvidence']['currentShelterStep']['current']['deficit'],{'wood':0});saved=json.loads(m.rows('SELECT packet FROM traces')[0]['packet']);self.assertEqual(saved['observation'],p)
 def test_crowded_prompt_protects_step(self):
  p=live_packet();p['personalEvents']=[{'kind':'x','data':{'text':'a'*10000}}];r=b.current_shelter_evidence(p);sent=pack(context(p,{'currentShelterStep':r} ),p,'action',budget=5000);self.assertEqual(sent['derivedEvidence']['currentShelterStep'],r)
class Fairness(unittest.TestCase):
 def test_oldest_recent_demand_not_first_actor(self):
  f=extract(G,'function B.fairTurn','function B.session')
  run('local B={};local demand={};local a={alive=true,identityKey="A"};local z={alive=true,identityKey="Z"};'+f+'''assert(B.fairTurn(z,1));assert(not B.fairTurn(a,2));assert(B.fairTurn(z,2));demand[z]=nil;assert(B.fairTurn(a,2));assert(not B.fairTurn(z,3));assert(B.fairTurn(z,8));a.alive=false;assert(B.fairTurn(z,9))''')
 def test_deterministic_tie_and_absent_expiry(self):
  f=extract(G,'function B.fairTurn','function B.session');run('local B={};local demand={};local a={alive=true,identityKey="A"};local z={alive=true,identityKey="Z"};'+f+'''assert(B.fairTurn(z,1));assert(B.fairTurn(a,1));assert(not B.fairTurn(z,1));assert(B.fairTurn(z,7))''')
class Terrain(unittest.TestCase):
 def test_two_cosmetic_calls_distinct_physical_revision_and_failed_call(self):
  f=extract(W,'function LandWorks.writeObserved','-- Rainfall only modifies');run('''simTick=1;local fail=false;local calls=0;Workspace={Terrain={WriteVoxels=function(_,region,scale,mat,occ)calls=calls+1;if fail then error('write refused')end;assert(scale==4 and occ[1][1][1]==.75)end}};LandWorks={region=function()return {}end};HKDiag={routeEvidenceEnabled=false};'''+f+'''LandWorks.writeObserved('path_paint',1,2,3,'Ground',.75);LandWorks.writeObserved('path_paint',2,2,3,'Ground',.75);assert(not LandWorks.terrainRevision);LandWorks.write(1,2,3,'Rock',.75);assert(LandWorks.terrainRevision==1);fail=true;assert(not pcall(LandWorks.write,1,2,3,'Rock',.75));assert(LandWorks.terrainRevision==1);local r=LandWorks.writeTelemetry;assert(r.totalCalls==4 and r.completed==3 and r.failed==1 and r.peakCallsPerTick==4 and r.byKind.path_paint.calls==2 and r.byKind.physical.failed==1);simTick=2;fail=false;LandWorks.writeObserved('path_erase',1,2,3,'Grass',.75);assert(r.tickCalls==1 and r.peakCallsPerTick==4 and calls==5)''')
 def test_all_runtime_write_sites_counted(self):
  self.assertEqual(W.count('Workspace.Terrain:WriteVoxels('),1);self.assertIn('LandWorks.writeObserved("path_paint"',W);self.assertIn('LandWorks.writeObserved("path_erase"',W);self.assertIn('runtimeVoxelCalls=LandWorks.writeTelemetry',W)
class Inference(unittest.TestCase):
 def wait(self,s,job):
  end=time.monotonic()+3
  while time.monotonic()<end:
   r=s.poll(job)
   if not r.get('pending'):return r
   time.sleep(.005)
  self.fail('worker timeout')
 def test_transport_timeout_no_automatic_retry(self):
  with patch.object(b.LocalModel,'call',side_effect=TimeoutError('socket timeout')) as m:
   with self.assertRaises(b.InferenceUncertain):b.Backend.resident_response('action',[{'content':'x'},{'content':'{}'}],{},Mock())
   self.assertEqual(m.call_count,1)
 def test_http_failure_no_retry(self):
  import io
  e=urllib.error.HTTPError('http://127.0.0.1:11434/api/chat',503,'busy',{},io.BytesIO(b'{}'))
  with patch.object(b.LocalModel,'call',side_effect=e) as m:
   with self.assertRaises(b.InferenceUncertain):b.Backend.resident_response('action',[{'content':'x'},{'content':'{}'}],{},Mock())
   self.assertEqual(m.call_count,1)
 def test_persisted_hold_blocks_next_job_and_restart(self):
  with tempfile.TemporaryDirectory() as d:
   s=b.Service(d,object());p=packet()
   with patch.object(b.ResidentMind,'infer',side_effect=b.InferenceUncertain('socket timed out')) as m:
    self.assertTrue(self.wait(s,s.submit('action',p)['job'])['unavailable']);s.retry_after=0;self.assertTrue(s.submit('action',p)['unavailable']);self.assertEqual(m.call_count,1);self.assertTrue(b.hold_path(d).exists());self.assertTrue(b.Service(d,object()).submit('action',p)['unavailable']);self.assertTrue(s.status()['uncertainHold'])
 def test_completed_parse_error_is_not_uncertain(self):
  with tempfile.TemporaryDirectory() as d:
   s=b.Service(d,object());p=packet()
   with patch.object(b.ResidentMind,'infer',side_effect=ValueError('invalid completed JSON')):self.wait(s,s.submit('action',p)['job'])
   self.assertFalse(s.status()['uncertainHold']);self.assertFalse(b.hold_path(d).exists());self.assertEqual(s.submit('action',p),{'busy':True});s.retry_after=0
   with patch.object(b.ResidentMind,'infer',return_value={'traceId':'x'}):self.assertEqual(self.wait(s,s.submit('action',p)['job'])['traceId'],'x')
 def test_single_active_no_queue_and_telemetry(self):
  with tempfile.TemporaryDirectory() as d:
   s=b.Service(d,object());p=packet();gate=threading.Event()
   def wait(*a):gate.wait(2);return {'traceId':'x'}
   with patch.object(b.ResidentMind,'infer',side_effect=wait):
    j=s.submit('action',p)['job'];self.assertEqual(s.submit('action',p),{'busy':True});r=s.status();self.assertEqual(r['queueDepth'],0);self.assertEqual(r['activeKind'],'action');self.assertEqual(r['busyRefusals'],1);gate.set();self.wait(s,j)
   self.assertEqual(s.status()['lastJob']['traceId'],'x');self.assertIsNone(s.status()['activeKind'])
 def test_residency_missing_not_zero(self):
  with patch.object(b.urllib.request,'build_opener',side_effect=OSError('offline')):self.assertFalse(b.runner_residency()['available'])
  op=MagicMock();op.open.return_value.__enter__.return_value.read.return_value=b'{"models":[{"name":"qwen3.5:9b","size":100,"size_vram":30}]}'
  with patch.object(b.urllib.request,'build_opener',return_value=op):self.assertEqual(b.runner_residency()['models'][0]['size_vram'],30)
 def test_cpu_profile_only_explicit(self):
  with patch.dict(b.os.environ,{},clear=True):self.assertEqual(b.gpu_layers(),12)
  with patch.dict(b.os.environ,{'HK276_DEV_CPU_ISOLATION':'1'}):self.assertEqual(b.gpu_layers(),0)
if __name__=='__main__':unittest.main(verbosity=2)
