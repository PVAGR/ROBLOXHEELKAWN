import unittest,json,tempfile
from pathlib import Path
from lua_test_harness import run,extract,translate
from test253 import trans
from test243 import result
import test238 as old
import model_bridge as bridge
P=Path(__file__).parent
W=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
B=(P/'Complete_Embedded_Source/ServerStorage/HeelKawn/CreatorBoard.luau').read_text()
CLOCKS=extract(W,'function Survival.recentTravelProgress','-- Voluntary short local work continuation')
ALLOW=extract(W,'function Survival.buildStandingAllowance','function Survival.individualWorkApproach')
BUNDLE=extract(W,'function Survival.buildBundleCapacity','function Survival.finishSharedFoodTask')
BASE='''local counts={};Survival={count=function(k)counts[k]=(counts[k] or 0)+1 end,standingDeferred=function(p,t)return p.navigationState=='budget_wait' end};Config={CONSTRUCT_TASK_TIMEOUT=120};local t={type='construct'};local p={task=t,taskStart=0};local pos=setmetatable({},{__sub=function()return {Magnitude=0}end});local events={};p.sparkEvent=function(self,tick,kind,data)events[#events+1]={tick=tick,kind=kind,data=data}end;'''
class Phases(unittest.TestCase):
 def test_real_material_and_paid_phase_each_have_budget(self):
  run(BASE+CLOCKS+'''assert(Survival.constructionTimeExpired(p,t,121));Survival.beginBuildPhase(p,t,2,100);assert(not Survival.constructionTimeExpired(p,t,121));Survival.beginBuildPhase(p,t,2,180);assert(t.buildPhaseTick==100);assert(Survival.constructionTimeExpired(p,t,221));Survival.beginBuildPhase(p,t,3,210);assert(not Survival.constructionTimeExpired(p,t,230));assert(Survival.constructionTimeExpired(p,t,461));assert(p.taskStart==0 and counts.buildPhaseAdvance_2==1 and counts.buildPhaseAdvance_3==1)''')
 def test_phase_does_not_reset_for_replanning_or_other_task(self):
  run(BASE+CLOCKS+'''Survival.beginBuildPhase(p,t,2,100);Survival.beginBuildPhase(p,t,1,200);p.task={};Survival.beginBuildPhase(p,t,3,210);assert(t.buildPhase==2 and t.buildPhaseTick==100)''')
 def test_furnishing_watchdog_respects_bounded_actual_travel(self):
  run(BASE+CLOCKS+'''t.type='furnish';Survival.beginBuildPhase(p,t,2,60);t.workApproach={deadline=210,points={pos},index=1};p.directTravel={target=pos,physicalProgressTick=158};assert(not Survival.furnishingTimeExpired(p,t,160));assert(Survival.furnishingTimeExpired(p,t,170));p.directTravel.physicalProgressTick=210;assert(Survival.furnishingTimeExpired(p,t,211));assert(Survival.furnishingTimeExpired(p,t,361))''')
 def test_real_matching_queue_budget_bounded_once_per_tick(self):
  run(BASE+ALLOW+'''local a={deadline=100};p.navigation={target=pos,awaitingStanding={}};p.navigationState='budget_wait';for i=1,40 do simTick=i;Survival.buildStandingAllowance(p,t,a,pos);Survival.buildStandingAllowance(p,t,a,pos) end;assert(a.deadline==132 and t.buildWaitAllowance==32);t.buildWaitAllowance=0;p.navigation.awaitingStanding=nil;simTick=41;Survival.buildStandingAllowance(p,t,a,pos);assert(a.deadline==132)''')
 def test_unrelated_search_cannot_extend(self):
  run(BASE+ALLOW+'''local a={deadline=100};local far=setmetatable({},{__sub=function()return {Magnitude=10}end});p.navigation={target=far,awaitingStanding={}};p.navigationState='budget_wait';simTick=1;Survival.buildStandingAllowance(p,t,a,pos);assert(a.deadline==100 and not t.buildWaitAllowance)''')
 def test_timeout_event_contains_observed_phase_and_wait(self):
  run(BASE+CLOCKS+'''t.kind='bed';Survival.beginBuildPhase(p,t,2,100);p.motionSample={routeWaitTicks=7,stalledTravelTicks=14};simTick=195;Survival.buildDeadlineEvidence(p,t,'deadline');local d=events[1].data;assert(d.phase==2 and d.age==195 and d.phaseAge==95 and d.routeWait==7 and d.stationary==14 and d.reason=='deadline')''')
 def test_live_wiring(self):
  self.assertIn('Survival.beginBuildPhase(person,t,2,simTick)',W);self.assertIn('Survival.beginBuildPhase(person,t,3,simTick)',W);self.assertEqual(W.count('Survival.buildStandingAllowance(p,t,a,stand)'),3);self.assertIn('if not Survival.furnishingTimeExpired(p,t,simTick) then return false end',W)
class Materials(unittest.TestCase):
 def test_old_communal_sightings_not_new_build_funds(self):
  f=extract(W,'function Survival.constructionSupplyMemory','local function stockpileForActor')
  run('''Survival={};local memory={tick=20};local actor={inventory={wood=3}};Survival.believedSupply=function()return {wood=8},memory end;Survival.sharedFoodSource=function()return {},{} end;Survival.resourceDeferred=function()return false end;Survival.personalStoredEvidence=function()return {wood=2} end;'''+f+'''simTick=100;assert(Survival.planFunds(actor,'wood')==13);simTick=201;assert(Survival.planFunds(actor,'wood')==5);memory.tick=202;assert(Survival.planFunds(actor,'wood')==5);memory=nil;assert(Survival.planFunds(actor,'wood')==5)''')
 def test_preflight_joint_capacity_and_no_side_effects(self):
  person=(P/'Complete_Embedded_Source/ServerStorage/HeelKawn/Person.luau').read_text()
  f=trans(extract(person,'local stackLimits=','-- Individual tools are durable inventory entries'))
  run('''Person={};Survival={};Person.Reason={sortedKeys=function(t)local r={};for k in pairs(t)do r[#r+1]=k end;table.sort(r);return r end};table.clone=function(t)local r={};for k,v in pairs(t)do r[k]=v end;return r end;'''+f+BUNDLE+'''local p=setmetatable({inventory={wood=0,stone=0,berries=10,fiber=20,treeSeeds=20,berrySeeds=20,food=10}},{__index=Person});assert(p:slotsUsed()==5 and p:freeFor('wood')==10 and p:freeFor('stone')==10);local ok,k=Survival.buildBundleCapacity(p,{wood=4,stone=2});assert(not ok and k=='wood');assert(p.inventory.wood==0 and p.inventory.stone==0);p.inventory.food=0;assert(Survival.buildBundleCapacity(p,{wood=4,stone=2}));assert(p.inventory.wood==0 and p.inventory.stone==0)''')
 def test_impossible_bundle_does_not_start_remote_trip(self):
  run('''Survival={};HKDiag={genesis={shadowCall=function()end}};simTick=1;Person={Reason={sortedKeys=function(t)return {'wood'}end}};table.clone=function(t)return {wood=t.wood}end;Survival.stockQuantity=function(n)return type(n)=='number' and n>=0 end;Survival.count=function()end;Survival.fetchPersonalConstruction=function()error('unnecessary chest trip')end;Survival.sharedFoodSource=function()error('unnecessary stockpile trip')end;'''+BUNDLE+'''local t={};local p={inventory={wood=0},addItem=function()return 0 end};assert(Survival.fetchConstructionBundle(p,t,{wood=10})=='blocked');assert(t.materialFailure:find('Backpack') and p.inventory.wood==0)''')
class Board(unittest.TestCase):
 def test_measured_capacity_and_old_deadline_retained(self):
  run('local B=(function()\n'+trans(B)+'\nend)();'+'''local p={identityKey='A',fullName=function()return 'A' end,taskStart=10,task={type='furnish',buildPhase=2,buildPhaseTick=15},spark={events={{tick=1,kind='buildDeadlineObserved',data={phase=1}}}},motionSample={travelTicks=10,stalledTravelTicks=6,routeWaitTicks=4},slotCapacity=function()return 14 end,slotsUsed=function()return 8 end,freeFor=function(self,k)return k=='wood' and 20 or 0 end};for i=2,10 do p.spark.events[i]={tick=i,kind='ordinary',data={}} end;local r=B.snapshot(p,25,{});assert(r.movement.carrySlots==14 and r.movement.usedSlots==8 and r.movement.freeWood==20 and r.movement.taskAge==15 and r.movement.buildPhaseAge==10 and r.movement.stationaryTravelTicks==6 and r.personalEvents[1].kind=='buildDeadlineObserved')''')
class Letters(unittest.TestCase):
 def test_real_bridge_prompt_and_extended_body_unchanged(self):
  from test238 import Fake
  body='Dear Creator,\n\nI have been trying to finish my dwelling. '+('I still need to understand why my journey ended. '*23)
  self.assertGreater(len(body.encode()),900);self.assertLess(len(body.encode()),1450)
  # Use the real Backend response parser/budget and local fixture transport.
  requests=[]
  class Local(bridge.Backend):
   @classmethod
   def model_fingerprint(cls,model):return "fixture-digest"
   @classmethod
   def call(cls,path,request,timeout):
    requests.append(request);return result('ADVICE navigation\n'+body)[1]
  with tempfile.TemporaryDirectory() as d:
   p=old.packet();p['movement']={'carrySlots':14,'usedSlots':8,'freeWood':20,'buildPhase':2};m=bridge.ResidentMind(d,p);r=m.infer('letter',p,Local)
   self.assertEqual(r['text'],body);self.assertEqual(r['adviceTopic'],'navigation');system=requests[0]['messages'][0]['content'];self.assertIn('first-person voice',system);self.assertIn('addressed to the Creator, Richard',system);self.assertIn('Do not blame a lack of capacity',system);self.assertIn('timeout is an executor deadline',system);self.assertEqual(json.loads(requests[0]['messages'][1]['content'])['observation']['movement']['freeWood'],20)
if __name__=='__main__':unittest.main(verbosity=2)
