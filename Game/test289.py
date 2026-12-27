"""Focused HK289 source tests; Lua 5.4 excerpts and Python, not native Roblox."""
import unittest,os,copy
from pathlib import Path
from lua_test_harness import run,extract
from test253 import trans
from test263 import BASE
from test276 import CLONE
import model_bridge as bridge
P=Path(__file__).parent
R=P/'Review/HK288_BASE' if os.getenv('HK289_BASELINE')=='1' else P
W=(R/'host_candidate/HeelKawnWorld.luau').read_text()
M=(R/'Complete_Embedded_Source/ServerStorage/HeelKawn/ConstructionMind.luau').read_text()
PERSON=(R/'Complete_Embedded_Source/ServerStorage/HeelKawn/Person.luau').read_text()
BOARD=(R/'Complete_Embedded_Source/ServerStorage/HeelKawn/CreatorBoard.luau').read_text()
class Recovery(unittest.TestCase):
 def test_resumption_clears_old_failure_not_history(self):
  f=extract(PERSON,'function Person:sparkProject(tick','function Person:sparkOutcome')
  run('''Person={Reason={recordBlock=function(q,t,r)q.blocker={tick=t,detail=r,code='missing_material'}end}};local p={spark={projects={},nextProject=1},sparkState=function(self)return self.spark end,sparkEvent=function()end};'''+f+'''p.sparkProject=Person.sparkProject;p.sparkProjectStatus=Person.sparkProjectStatus;local q=p:sparkProject(1,'shelter','home');p:sparkProjectStatus(2,'shelter','blocked','Missing material');p:sparkProject(3,'shelter','home');assert(q.status=='active' and not q.detail and not q.blocker and q.lastMaterialFailure.tick==2 and q.lastBlocker.tick==2);p:sparkProjectStatus(4,'shelter','paused','Construction phase timed out');p:sparkProject(5,'shelter','home');assert(not q.detail and q.lastAttemptDetail=='Construction phase timed out' and q.lastMaterialFailure.tick==2);''')
 def test_current_pause_not_stale_blocker(self):
  f=extract(PERSON,'function Person:sparkProject(tick','function Person:sparkOutcome')
  run('''Person={Reason={recordBlock=function(q,t,r)q.blocker={tick=t,detail=r,code='missing_material'}end}};local p={spark={projects={},nextProject=1},sparkState=function(self)return self.spark end,sparkEvent=function()end};'''+f+'''p.sparkProject=Person.sparkProject;p.sparkProjectStatus=Person.sparkProjectStatus;local q=p:sparkProject(1,'shelter','home');p:sparkProjectStatus(2,'shelter','blocked','Missing material');p:sparkProjectStatus(3,'shelter','paused','Survival needs');assert(q.detail=='Survival needs' and not q.blocker and q.lastMaterialFailure.tick==2);''')
 def test_wait_credit_is_phase_scoped_and_bounded(self):
  f=extract(W,'function Survival.recentTravelProgress','-- Voluntary short local work continuation')
  run(BASE+f+'''t.buildWaitAllowance=10;Survival.beginBuildPhase(p,t,2,100);t.buildWaitAllowance=30;assert(not Survival.constructionTimeExpired(p,t,240));assert(Survival.constructionTimeExpired(p,t,241));Survival.beginBuildPhase(p,t,3,240);assert(Survival.constructionTimeExpired(p,t,361));t.buildWaitAllowance=500;assert(Survival.constructionTimeExpired(p,t,461));''')
 def test_storage_uses_own_facility_deadline_only(self):
  f=extract(W,'function Survival.storageJourneyDeadline','function Survival.personalStorage')
  run('''Survival={};simTick=200;local p={taskStart=0};local c={id=1,incarnation='a'};local t={approach={id=1,incarnation='a',deadline=230}};'''+f+'''assert(Survival.storageJourneyDeadline(p,t,c)==230);t.approach.incarnation='b';assert(Survival.storageJourneyDeadline(p,t,c)==100);t.approach.incarnation='a';t.approach.deadline=900;assert(Survival.storageJourneyDeadline(p,t,c)==350);t.supplyReserve=true;t.approach=nil;assert(Survival.storageJourneyDeadline(p,t,c)==180);''')
 def test_survey_rotates_bounded_ring_window(self):
  f=extract(M,'-- Candidate offsets:','    local evaluated=0')
  run('''local function survey(surveyPass)\n'''+f+'''return offsets end;local a,b=survey(0),survey(1);assert(#a==#b and a[1][1]==b[1][1] and a[1][2]==b[1][2]);assert(a[2][1]~=b[2][1] or a[2][2]~=b[2][2]);local seen={};for _,v in ipairs(a)do seen[v[1]..':'..v[2]]=true end;for _,v in ipairs(b)do assert(seen[v[1]..':'..v[2]])end;''')
 def test_compact_alternative_retains_original_goal(self):
  f=extract(W,'function Survival.imagineShelter','-- 105: consider all outstanding prerequisites')
  run(trans(CLONE+'''simTick=100;local o={desiredArea=384,status='imagined'};local p={inventory={},traits={},sparkState=function()return {places={}}end};local q={};local anchor={X=0,Z=0};local calls={};local selected;Person={Reason={habitationOutcome=function()return o end,dependencySignature=function()return 'x'end,chooseApproach=function(rows)for _,r in ipairs(rows)do if r.feasibility~='rejected'then return r end end end,imagine=function(spec,belief,desired)assert(desired==384 and spec.site.neededArea==384);return {kind=spec.kind,site=spec.site,feasibility='observed_geometry'}end,evidence=function()end}};Construction={getNearXZ=function()return {}end};ConstructionMind={initialHabitationArea=function()return 384 end,assess=function(_,_,_,_,_,_,grid,area,_,pass)calls[#calls+1]={grid,area,pass};if area==256 then return {best={hx=8,hz=8,neededArea=256}} end;return {reason='wet or uneven terrain',barriers={['wet or uneven terrain']=1}}end,describeApproach=function(site,kind)return {site=site,kind=kind}end};Survival={believedSupply=function()return {}end,count=function()end};Config={ADAPTIVE_CREATION=false};'''+f+'''local s=Survival.imagineShelter(p,anchor,1,function()return true end,q);assert(s and s.neededArea==384 and o.desiredArea==384 and #calls==3 and o.siteSurveyPass==1);'''))
 def test_pending_recipe_snapshot_not_full_house(self):
  run(CLONE+'local B=(function()\n'+trans(BOARD)+'\nend)();'+'''local p={identityKey='A',fullName=function()return 'A'end,spark={projects={shelter={id=1,status='blocked',imagination={pendingStep={kind='tall_wall',cost={wood=5}}}}}},inventory={wood=8}};local r=B.snapshot(p,100,{});assert(r.materialCosts.shelter.wood==5 and r.projects.shelter.nextStep.component=='tall_wall' and r.projects.shelter.nextStep.kind=='planned_unpaid');''')
 def test_funded_builder_not_sent_to_surplus_storage(self):
  f=extract(W,'function Survival.storagePlan',' local g,m=Survival.cwMember(p)')
  run('''simTick=100;local p={needs={hunger=.8,energy=.8},inventory={wood=8,berries=4},slotsUsed=function()return 13 end,slotCapacity=function()return 14 end,sparkState=function()return {projects={shelter={status='blocked',imagination={pendingCost={wood=5}}}}}end};Survival={surplus=function()return 'fiber',4 end,buildBundleCapacity=function()return true end,stockQuantity=function(n)return type(n)=='number' and n>=0 end};Construction={};'''+f+'''return 'storage' end;assert(Survival.storagePlan(p)==nil);p.inventory.wood=4;assert(Survival.storagePlan(p)=='storage');''')
 def test_prompt_preserves_real_deficit_and_original_trace(self):
  q={'status':'blocked','detail':'Missing material for planned component','blocker':{'code':'missing_material','tick':2},'lastMaterialFailure':{'tick':1}}
  p={'observation':{'projects':{'shelter':q},'ownInventory':{'wood':8},'materialCosts':{'shelter':{'wood':5}}},'derivedEvidence':{'currentShelterStep':{'historicalFailure':{'tick':1}}}}
  before=copy.deepcopy(p);r=bridge.report_current_project_context(p);self.assertEqual(p,before);self.assertNotIn('detail',r['observation']['projects']['shelter']);self.assertNotIn('historicalFailure',r['derivedEvidence']['currentShelterStep']);p['observation']['ownInventory']['wood']=2;self.assertIn('detail',bridge.report_current_project_context(p)['observation']['projects']['shelter']);q['detail']='Cannot reach planned placement';self.assertIn('detail',bridge.report_current_project_context(p)['observation']['projects']['shelter'])
 def test_route_admission_older_waiter_wins_without_exceeding_budget(self):
  f=extract(W,'function Survival.routeAdmission','function Survival.navigationTarget')
  run('''Survival={};local function actor(id)return {identityKey=id,navigation={},task={},alive=true}end;local a,b,c,d=actor('a'),actor('b'),actor('c'),actor('d');'''+f+'''assert(Survival.routeAdmission(a,a.navigation,1,true));assert(Survival.routeAdmission(b,b.navigation,1,true));assert(not Survival.routeAdmission(c,c.navigation,1,true));assert(not Survival.routeAdmission(d,d.navigation,1,true));assert(not Survival.routeAdmission(a,a.navigation,2,true));assert(Survival.routeAdmission(c,c.navigation,2,true));assert(Survival.routeAdmission(d,d.navigation,2,true));assert(Survival.routeBudget==2);assert(not Survival.routeAdmission(b,b.navigation,2,true));c.navigation={};d.navigation={};assert(Survival.routeAdmission(a,a.navigation,3,true));assert(Survival.routeAdmission(b,b.navigation,3,true));''')
 def test_workshop_participant_can_consider_own_known_station(self):
  f=extract(W,'function Survival.productionStation','function Survival.productionMaterial')
  run('''local function v(x)return setmetatable({X=x,Z=0},{__sub=function(a,b)return {Magnitude=math.abs(a.X-b.X)}end})end;local p={identityKey='A',model={PrimaryPart={Position=v(0)}},sparkState=function()return {projects={}}end};local c={id=29,incarnation='a',position=v(40),type='workbench',progress=1};local w={rows={[1]={worker='A'},[6]={id=29,incarnation='a'}}};Survival={workshop=w,facilityDeferred=function()return false end,productionCover=function()return true end,workshopRecord=function(_,i)if i==6 then return c end end,count=function()end};Construction={validIncarnation=function()return true end,getNearXZ=function()return {}end};'''+f+'''assert(Survival.productionStation(p,'workbench',60)==c);assert(not Survival.productionStation(p,'workbench',30));p.identityKey='B';assert(not Survival.productionStation(p,'workbench',60));''')
if __name__=='__main__':unittest.main(verbosity=2)
