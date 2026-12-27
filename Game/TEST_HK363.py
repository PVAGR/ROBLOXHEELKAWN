"""Source-connected HK363 fixtures. Geometry, Roblox contact and engine payment are controlled boundaries."""
import unittest, os, zipfile
from pathlib import Path
from lua_test_harness import run, translate, extract
from TEST_HK357 import src
W=src('HeelKawnWorld'); M=src('ConstructionMind'); T=src('Township')
FUN=translate(extract(W,'function Survival.paidWorkActor','-- Explicit communal workshop commission'))+translate(extract(W,'function Survival.modularSiteAllowed','function Survival.appendElectiveOptions'))
SETUP='''
local simTick=100;local currentWeather='clear';local function noop()end
local function yes()return true end
local function clone(t)local x={} for k,v in pairs(t)do x[k]=v end return x end
table.clone=clone
local Config={EAT_HUNGER=.4,CONSTRUCT_PROGRESS_PER_TICK=.5}
local site={x=0,z=0,hx=8,hz=8,groundY=0};local pos={X=0,Y=0,Z=0}
local q={id=1,status='active',components={},materials={},imagination={progress={components=0}}}
local p={identityKey='A',alive=true,needs={hunger=.9,energy=.9},inventory={wood=4},task={type='construct'},shelterSite=site,model={PrimaryPart={Position=pos}}}
p.sparkProject=function()q.status='active';return q end;p.sparkProjectStatus=function(_,_,_,status)q.status=status end;p.sparkPreference=function()return 1 end;p.gainSkill=noop;p.fullName=function()return 'A' end
local contact=true;local paid=0;local complete=false;local adopt=true;local rows={};local group=nil;local member=nil;local plans=0;local records=0
local Construction={isFloor=function(k)return k=='wide_floor'end,isRoof=function(k)return k=='wide_roof'end,getNearXZ=function()return rows end,validIncarnation=function(x)return x=='valid'end,copyInvestmentReceipt=function(r)return r end,getComponent=function(id)return rows[id]end,getComponentType=function()return {cost={wood=4}}end}
Construction.placeComponent=function(actor,kind,position,rotation,opts)assert(contact and actor.inventory.wood>=4);actor.inventory.wood=actor.inventory.wood-4;paid=paid+1;rows[1]={id=1,incarnation='valid',type=kind,position=position,progress=0,payment={payer=actor.identityKey,personal={wood=4},communal={}}};return {success=true,id=1}end
Construction.advanceProgress=function(id,n,actor)assert(contact and rows[id].payment.payer==actor.identityKey);rows[id].progress=math.min(1,rows[id].progress+n);if rows[id].progress==1 then complete=true end;return {success=true,progress=rows[id].progress}end
local ConstructionMind={initialHabitationArea=function()return 256 end,isResidence=function(ev)return ev and ev.ok end,evaluateSite=function()return {ok=complete,coverage=1,walkArea=256}end,planNextAction=function(id,s,afford,trace,pref,allowed)plans=plans+1;if rows[1] and rows[1].progress<1 and allowed(rows[1]) then return {kind='finish',componentId=1,workIncarnation=rows[1].incarnation},{} end;if afford and not afford({wood=4})then return nil,{} end;return {kind='place',type='wide_floor',position=pos,rotationY=0},{} end}
local Person={Reason={habitationOutcome=function()return q.imagination end,evidence=noop}}
local Survival={helpAutonomous=yes,routeStop=noop,residenceFootprintValid=yes,plotBuildAllowed=yes,cwMember=function()return group,member end,plotOverlap=function(a,b)return a==b end,residenceExactSite=function(a,b)return a.x==b.x and a.z==b.z end,canAdoptHome=function()return adopt end,resetPendingConstructionMaterials=function(o)o.pendingCost=nil end,abilityResolved=noop,count=noop,homeAssessmentNear=yes,planFundsSnapshot=function()return p.inventory end,adaptiveContext=function()return {}end,snapshotFunds=function(f,k)return f[k]or 0 end,buildBundleCapacity=yes,observeShelterStep=noop,beginBuildPhase=noop,individualWorkApproach=yes,individualWorkContact=function()return contact end,continueConstructionSession=function()return false end,fetchConstructionBundle=function(actor,t,cost)return actor.inventory.wood>=cost.wood and 'ready' or 'blocked'end,placementApproach=yes,placementContact=function()return contact end,rememberPlacementFailure=noop,cwClearStep=noop,cwConstruction=noop,cwPublishStep=noop,cwSite=noop}
local function setConstructStatus()end;local function shelterStandardOf()return {}end;local function householdSizeOf()return 1 end
local HKDiag={genesis={outcome=noop}};local LandWorks={record=function()records=records+1 end};local WorldMemory={storeMemoryUnit=noop}
'''
def check(body):run(SETUP+FUN+body)
def planner(s):
 f=extract(s,'local best = candidates[1]','\nend',)
 return '''local Construction={isFloor=function()return false end};local function decide(funded,hasBest,kind)
local candidates=hasBest and {{kind=kind or 'place',type='wide_floor',gain=.01,costUnits=4}} or {};local current={coverage=0};local region={hx=8,hz=8};local adaptive={type='grand_roof',adaptive={key='bay',score=100}};local adaptiveCost={wood=8};local context={};local trace={};local function reject()end;local function canAfford()return funded end
'''+f+'''\nend\n'''
class Architecture(unittest.TestCase):
 def test_preferred_unaffordable_does_not_erase_legal_alternative(self):
  run(planner(M)+"assert(decide(false,true).type=='wide_floor');assert(decide(true,true).type=='grand_roof');assert(not decide(false,false));assert(decide(false,true,'finish').kind=='finish')")
 def test_original_defect_reproduced(self):
  old=os.environ.get('HK363_PREVIOUS_ZIP');
  if not old:self.skipTest('Set HK363_PREVIOUS_ZIP to original consolidated HK362 archive')
  with zipfile.ZipFile(old) as z: old_m=z.read('ROBLOXHEELKAWN/Game/Complete_Embedded_Source/ServerStorage/HeelKawn/ConstructionMind.luau').decode()
  run(planner(old_m)+"assert(not decide(false,true),'original swallowed alternative')")
 def test_individual_component_paid_once_and_work_separate(self):
  check("doConstruct(p);assert(p.inventory.wood==0 and paid==1 and rows[1].progress==0 and not p.homeSite);doConstruct(p);assert(rows[1].progress==.5 and paid==1 and not p.homeSite);doConstruct(p);assert(rows[1].progress==1 and paid==1 and records==1 and p.homeSite and q.status=='completed')")
 def test_no_contact_no_payment(self):
  check("contact=false;doConstruct(p);assert(paid==0 and p.inventory.wood==4 and not p.homeSite);contact=true;doConstruct(p);assert(paid==1)")
 def test_actual_shortfall_retained(self):
  check("p.inventory.wood=1;doConstruct(p);assert(paid==0 and q.status=='blocked' and q.nextStep.cost.wood==4 and q.imagination.pendingCost.wood==4 and not p.homeSite)")
 def test_resume_paid_incarnation_after_interruption(self):
  check("doConstruct(p);p.task={type='construct'};p.constructWorkId=nil;p.constructWorkIncarnation=nil;doConstruct(p);assert(paid==1 and rows[1].progress==.5);doConstruct(p);assert(paid==1 and q.status=='completed')")
 def test_foreign_investment_not_overwritten(self):
  check("rows[1]={id=1,incarnation='valid',type='wide_floor',position=pos,progress=0,payment={payer='B',personal={wood=4},communal={}}};doConstruct(p);assert(q.status=='blocked' and paid==0 and plans==0 and rows[1].progress==0)")
 def test_cannot_adopt_without_authority(self):
  check("complete=true;adopt=false;assert(not Survival.modularFinish(p,p.task,q,q.imagination,site,{ok=true}));assert(not p.homeSite and q.status~='completed')")
 def test_group_must_be_accepted_and_cannot_take_private_home(self):
  check("p.task.cwGroup='G';doConstruct(p);assert(not p.task and paid==0);p.task={type='construct',cwGroup='G'};group={id='G',project={site=site}};member={role='builder',identityKey='A'};p.homeSite=site;doConstruct(p);assert(paid==0 and q.status=='blocked' and p.homeSite==site)")
 def test_civic_personal_selection(self):
  f=translate(extract(W,'function Survival.selectElective','function Survival.taskFromDesire')+extract(W,'function Survival.considerCivic','local function pickTask'))
  run('''local Survival={};local roll=0;local Person={Reason={random=function()return roll end,personOwner=function()return 'A'end}};math.clamp=function(x,l,h)return math.max(l,math.min(h,x))end\n'''+f+"local p={needs={energy=.8}};assert(Survival.considerCivic(p,{}));roll=.99;assert(not Survival.considerCivic(p,{}))")
 def test_legacy_restore_and_vocation_guards(self):
  f=extract(T,'   if not saved and newWorld then','  end\n end\n for _,q')
  run('''local saved=nil;local newWorld=false;local i=1;local p={profession='Miner',homeSite={},inventory={wood=7},model={PivotTo=function()error('must not move restored inhabitant')end}};local r={census=function()return {p}end};local function check()\n'''+f+"\nend;check();assert(p.homeSite and p.inventory.wood==7 and p.profession=='Miner')")
  self.assertNotIn('workforce[role]',T);self.assertNotIn('p.profession=best',T)
 def test_active_paths_no_whole_house_or_lodge(self):
  self.assertNotIn('Survival.planStep(p,t,"House")',W);f=extract(W,'function Survival.executeFurnishing','function Survival.toolCareStep');self.assertNotIn('town.build',f);self.assertIn('Survival.placeFurnishing(person,t)',f);self.assertIn('t.componentIncarnation=rec.incarnation',f)
if __name__=='__main__':unittest.main(verbosity=2)
