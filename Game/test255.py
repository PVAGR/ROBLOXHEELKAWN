"""Host mutation excerpts, controlled dependencies; no Roblox simulation or real Qwen."""
import unittest,tempfile,json,copy
from pathlib import Path
from lua_test_harness import run,extract
from test253 import trans,PRE,part,MERGE
from test252 import Fake,packet
import model_bridge as bridge
from project_reasoning import physical_observations
P=Path(__file__).parent
W=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
C=(P/'Complete_Embedded_Source/ServerStorage/HeelKawn/Construction.luau').read_text()
B=(P/'CreatorBoard.luau').read_text()
HOLD=extract(W,'function Survival.unpaidFurnitureCost','function Survival.deliveryReserve')
OBS=extract(W,'function Survival.artifactMembership','Construction.onPaidPlacement=Survival.placementObservation')
ACCESS=extract(W,'function Survival.recordPhysicalAccess','function Survival.approachFacility')
PLACE=trans(extract(C,'function Construction.placeComponent','-- Personal material expenditure'))
ADV=trans(extract(C,'function Construction.advanceProgress','-- Connects two components'))
PAY=extract(C,'function Construction.paymentEvidence','-- Bounded transaction evidence')
HOLD_STUB='''simTick=100; Survival={stockQuantity=function(n)return type(n)=='number' and n>=0 and n%1==0 end,prefabHasKit=function(p,k)return (p.inventory['kit_'..k] or 0)>0 end};local rec={id=3,incarnation='A',type='workbench',paid=true};Construction={getComponentType=function(k)return k=='workbench' and {cost={wood=4}} or nil end,getComponent=function()return rec end,personalPlacement=function(_,c)return c.paid end};local q={id=7,status='active'};local p={inventory={wood=3},needs={hunger=.8,energy=.8,warmth=.8},furnishGoal={kind='workbench',projectId=7,since=80},spark={projects={workbench=q}}};'''
OBS_STUB='''simTick=50;local events={};local counters={};local p={identityKey='A',inventory={wood=4,stone=2,fiber=1,tools={}},sparkEvent=function(_,tick,kind,data)events[#events+1]={tick=tick,kind=kind,data=data}end};Survival={stockQuantity=function(n)return type(n)=='number' and n>=0 and n%1==0 end,count=function(k)counters[k]=(counters[k] or 0)+1 end};local components={};local revision=0;Construction={getComponent=function(id)return components[id] end,geometryRevision=function()return revision end,validIncarnation=function(x)return x=='inc' end,personalPlacement=function(actor,r)return r.payment and r.payment.payer==actor.identityKey and next(r.payment.personal)~=nil and next(r.payment.communal)==nil end};'''
MUTATION_STUB='''local nextId=1;local componentCount=0;local MAX_COMPONENTS=50;local componentTypes={workbench={cost={wood=4},durability=100}};local can=true;local render=true;local consumeOk=true;local refresh=true;local destroys=0;local payments=0;local guard=true;local resourceProvider={canConsume=function(cost,a)return a.inventory.wood>=cost.wood end,consume=function(cost,a)if not consumeOk then return false end; a.inventory.wood=a.inventory.wood-cost.wood;payments=payments+1;return {personal={wood=cost.wood},communal={}}end};Construction.validatePlacement=function()return can,'invalid' end;Construction.placementGuard=function()return guard,'guard' end;Construction.newIncarnation=function()return 'inc'end;Construction.recordInvestment=function()end;local function buildVisual()if render then return {Parent=true} end end;local function destroyVisual()destroys=destroys+1 end;local function indexAdd()componentCount=componentCount+1;revision=revision+1 end;local function refreshVisual()if not refresh then error('refresh')end end;math.clamp=function(n,a,b)return math.max(a,math.min(b,n))end;warn=function()end;'''
class Hold(unittest.TestCase):
 def test_short_project_protects_carried_and_acquired_units(self):
  run(HOLD_STUB+HOLD+'''assert(Survival.unpaidFurnitureCost(p,100).wood==4);assert(not Survival.furnitureDepositAllowed(p,'wood',1,100));p.inventory.wood=4;assert(not Survival.furnitureDepositAllowed(p,'wood',1,100));p.inventory.wood=6;assert(Survival.furnitureDepositAllowed(p,'wood',2,100));assert(not Survival.furnitureDepositAllowed(p,'wood',3,100))''')
 def test_kit_and_paid_component_not_raw_reserve(self):
  run(HOLD_STUB+HOLD+'''p.inventory.kit_workbench=1;assert(Survival.unpaidFurnitureCost(p,100).kit_workbench==1 and Survival.furnitureDepositAllowed(p,'wood',3,100));assert(not Survival.furnitureDepositAllowed(p,'kit_workbench',1,100));p.furnishGoal.componentId=3;p.furnishGoal.componentIncarnation='A';assert(next(Survival.unpaidFurnitureCost(p,100))==nil);rec.paid=false;assert(Survival.unpaidFurnitureCost(p,100)==nil)''')
 def test_release_and_urgent_override(self):
  run(HOLD_STUB+HOLD+'''p.task={intentProjectId=8,intentProjectKind='bed'};assert(Survival.unpaidFurnitureCost(p,100)==nil);p.task=nil;q.status='completed';assert(Survival.unpaidFurnitureCost(p,100)==nil);q.status='active';assert(Survival.unpaidFurnitureCost(p,800)==nil);p.needs.hunger=.1;assert(Survival.furnitureDepositAllowed(p,'wood',3,100));p.needs.hunger=.8;p.isPlayer=true;assert(Survival.furnitureDepositAllowed(p,'wood',3,100))''')
 def test_actual_deposit_refuses_before_debit(self):
  payload=trans(part('function Survival.payload','function Survival.acceptPayload'))
  transfer=trans(part('function Survival.chestTransfer','function Survival.enqueueWildlife'))
  run(PRE+HOLD_STUB+HOLD+'''Survival.chestSlots=24;'''+MERGE+payload+transfer+'''local c={id=1,incarnation='A'};local box={revision=0,rows={}};p.stackLimit=function()return 10 end;p.fullName=function()return 'A'end;Survival.validItem=function(k)return k=='wood'end;Survival.chestAccess=function()return box,c end;Survival.chestDepositPolicy=function()return 'personal'end;Survival.cwKey=function()return 'A'end;Survival.personKey=function()return 'A'end;Survival.domesticChestOwner=function()return true end;Survival.count=function()end;Survival.observeChestFood=function()end;Survival.sendChest=function()end;assert(not Survival.chestTransfer(p,1,'deposit','wood',1,nil,true));assert(p.inventory.wood==3 and #box.rows==0 and box.revision==0);p.inventory.wood=5;assert(Survival.chestTransfer(p,1,'deposit','wood',1,nil,true));assert(p.inventory.wood==4 and box.rows[1].amount==1 and box.revision==1)''')
 def test_stale_furnishing_rejected_before_constructor(self):
  f=extract(W,'function Survival.placeFurnishing','-- 136: distinct processed material')
  run(HOLD_STUB+f+'''local t={kind='workbench',intentProjectKind='workbench',intentProjectId=7};p.task={};assert(not Survival.placeFurnishing(p,t).success);p.task=t;q.status='paused';assert(not Survival.placeFurnishing(p,t).success);q.status='active';t.intentProjectId=8;assert(not Survival.placeFurnishing(p,t).success)''')
class Physical(unittest.TestCase):
 def core(self):return OBS_STUB+MUTATION_STUB+PAY+OBS+PLACE+ADV+'''Construction.onPaidPlacement=Survival.placementObservation;Construction.onWorkCompleted=Survival.geometryObservation;'''
 def test_real_placement_and_work_only_emit_actual_stages(self):
  run(self.core()+'''local r=Construction.placeComponent(p,'workbench',{},0,{tick=50});assert(r.success and p.inventory.wood==0 and payments==1 and #events==1);assert(events[1].kind=='physicalPaymentObserved' and events[1].data.before.wood==4 and events[1].data.after.wood==0);assert(Construction.advanceProgress(r.id,.5,p,51).success and #events==1);assert(Construction.advanceProgress(r.id,.5,p,52).success and #events==2 and events[2].kind=='physicalGeometryObserved');assert(Construction.advanceProgress(r.id,.5,p,53).success and #events==2 and payments==1)''')
 def test_refused_placement_and_render_rollback_emit_nothing(self):
  run(self.core()+'''guard=false;assert(not Construction.placeComponent(p,'workbench',{},0,{}).success);guard=true;render=false;assert(not Construction.placeComponent(p,'workbench',{},0,{}).success);render=true;consumeOk=false;assert(not Construction.placeComponent(p,'workbench',{},0,{}).success);assert(p.inventory.wood==4 and #events==0 and componentCount==0 and payments==0)''')
 def test_prepared_kit_no_raw_double_charge(self):
  run(self.core()+'''p.inventory.kit_workbench=1;local r=Construction.placeComponent(p,'workbench',{},0,{prepared=true,initialProgress=1,tick=50});assert(r.success and p.inventory.wood==4 and p.inventory.kit_workbench==0 and payments==0 and #events==2);assert(events[1].data.paid.kit_workbench==1 and events[2].kind=='physicalGeometryObserved')''')
 def test_failed_visual_progress_no_completion_event(self):
  run(self.core()+'''local r=Construction.placeComponent(p,'workbench',{},0,{});refresh=false;assert(not Construction.advanceProgress(r.id,1,p,51).success and components[r.id].progress==0 and #events==1)''')
 def test_ambiguous_payment_and_output_refused(self):
  run(OBS_STUB+OBS+'''local rec={id=1,type='workbench',incarnation='inc',progress=1,payment={payer='A',personal={wood=4},communal={}}};components[1]=rec;assert(not Survival.placementObservation(p,rec,{wood=4},{wood=4}));p.inventory.wood=0;rec.payment.communal.wood=1;assert(not Survival.placementObservation(p,rec,{wood=4},{wood=4}));local t={id='new',type='hafted',lastWorkshop=1};p.inventory.tools={t};p.inventory.stone=0;p.inventory.fiber=0;assert(Survival.recordPhysicalBenchOutput(p,1,'inc',t,{wood=1,stone=2,fiber=1},{wood=1,stone=2,fiber=1},{}));assert(events[1].data.artifact=='new');assert(not Survival.recordPhysicalBenchOutput(p,1,'old',t,{wood=1},{wood=1}));p.inventory.tools={};assert(not Survival.recordPhysicalBenchOutput(p,1,'inc',t,{wood=1},{wood=1}));assert(#events==1)''')
 def test_access_once_per_verified_approach(self):
  run(OBS_STUB+ACCESS+'''local c={id=1,incarnation='inc',type='workbench'};local t={type='benchCraft'};local a={id=1,incarnation='old'};Survival.recordPhysicalAccess(p,t,c,a);assert(#events==0);a.incarnation='inc';Survival.recordPhysicalAccess(p,t,c,a);Survival.recordPhysicalAccess(p,t,c,a);assert(#events==1 and events[1].kind=='physicalAccessObserved')''')
 def test_live_hook_order(self):
  self.assertEqual(W.count('pcall(Survival.recordPhysicalAccess,p,t,c,a)'),2)
  self.assertIn('pcall(Survival.recordPhysicalBenchOutput,person,stationId,stationIncarnation,tool,ingredients,paidBefore,artifactsBefore)',W)
  self.assertLess(C.index('indexAdd(record)',C.index('function Construction.placeComponent')),C.index('pcall(Construction.onPaidPlacement'))
  self.assertIn('Construction.onPaidPlacement=Survival.placementObservation',W)
  self.assertIn('Construction.onWorkCompleted=Survival.geometryObservation',W)
  self.assertIn('physicalBenchOutputObserved',B)
class Bridge(unittest.TestCase):
 def event(self):return {'tick':9,'kind':'physicalPaymentObserved','data':{'component':1,'incarnation':'inc','kind':'workbench','paid':{'wood':4},'before':{'wood':5},'after':{'wood':1},'prepared':False}}
 def test_arithmetic_stage_projection(self):
  p=packet();e=self.event();p['personalEvents']=[e,copy.deepcopy(e)];r=physical_observations(p);self.assertEqual(len(r),1);self.assertEqual(r[0]['paid'],{'wood':4});self.assertEqual(r[0]['stage'],'placement_payment');e['data']['after']['wood']=2;self.assertEqual(len(physical_observations(p)),1);p['personalEvents']=[e];self.assertEqual(physical_observations(p),[])
 def test_geometry_and_access_not_use(self):
  p=packet();p['personalEvents']=[{'tick':8,'kind':'physicalGeometryObserved','data':{'component':1,'incarnation':'inc','kind':'workbench','beforeProgress':.5,'afterProgress':1,'geometryRevision':3}},{'tick':9,'kind':'physicalAccessObserved','data':{'component':1,'incarnation':'inc','kind':'workbench','geometryRevision':3,'activity':'benchCraft'}}];self.assertEqual([r['stage'] for r in physical_observations(p)],['access_at_observation','geometry_completed']);p['personalEvents'][0]['data']['afterProgress']=.8;self.assertEqual(len(physical_observations(p)),1)
 def test_live_inference_has_physical_and_tradeoff_evidence(self):
  from test253f import typed
  p=packet();p['personalEvents']=[self.event()];p['projectEvidence']=typed(p);p['materialCosts']['bench']={'wood':4};f=Fake()
  with tempfile.TemporaryDirectory() as d:bridge.ResidentMind(d,p).infer('action',bridge.validate('action',p),f)
  ctx=json.loads(f.calls[-1][0][-1]['content'])['derivedEvidence'];self.assertEqual(ctx['physicalConstruction'][0]['stage'],'placement_payment');self.assertIn('tradeoffs',ctx['activeProject'])
if __name__=='__main__':unittest.main(verbosity=2)
