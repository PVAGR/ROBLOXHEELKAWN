"""Actual Lua source excerpts and bridge projection, no native engine/model."""
import os,unittest
from pathlib import Path
from lua_test_harness import run,extract
from test253 import trans
import test252,test276,model_bridge as b
P=Path(__file__).parent;R=P/'Review/HK283_BASE' if os.getenv('HK284_BASELINE')=='1' else P
W=(R/'host_candidate/HeelKawnWorld.luau').read_text();G=(R/'GenesisBrain.luau').read_text();C=(R/'Complete_Embedded_Source/ServerStorage/HeelKawn/CreatorBoard.luau').read_text()
PRE=test252.PRE.replace(test252.B,G,1)
FUND=extract(W,'function Survival.planFundsSnapshot' if 'function Survival.planFundsSnapshot' in W else 'function Survival.planFunds','local function stockpileForActor')
RESET=extract(W,'function Survival.resetPendingConstructionMaterials','function Survival.imaginationNeed') if 'function Survival.resetPendingConstructionMaterials' in W else ''
PLAN=extract(W,'-- PLAN: the single best next component toward the goal','\n\tif not action then\n        if planTrace and planTrace.obstructedPlacement')
ADAPT=extract(W,'function Survival.adaptiveContext','function Survival.imagineShelter')
PLAN_PRE=test276.CLONE+'''math.clamp=function(x,a,b)return math.max(a,math.min(b,x))end;simTick=100;local reads=0;local pool={wood=2,stone=3};local stored={wood=4};local accessible=true;local deferred=false;Survival={constructionSupplyMemory=function()return pool end,sharedFoodSource=function()return nil,accessible and {} or nil end,resourceDeferred=function()return deferred end,personalStoredEvidence=function()reads=reads+1;return stored end,workAllowed=function()return true end,placementFilter=function()return function()return true end end,count=function()end};local person={name='A',inventory={wood=3,stone=1},needs={energy=.8},freeFor=function()return 8 end,sparkPreference=function()return 1 end};local t={site={}};local project={nextStep={component="old"}};local imagination={pendingCost={wood=10},pendingStep={kind='old_wall'},currentPrerequisite='materials for old_wall',obstacle='Missing material',dependencies={materials={status='pending'},terrain={status='pending'}}};local HKDiag={enabled=false};local Construction={getComponentType=function()return {cost={stone=7}}end};local ConstructionMind={};local function plan()\n'''
class Planning(unittest.TestCase):
 def plan(self,mock,checks,extra=''):
  run(trans(PLAN_PRE.replace('local function plan()\n',FUND+RESET+ADAPT+'\nlocal function plan()\n')+PLAN+'\nend\n'+extra+mock+'\nplan()\n'+checks))
 def test_one_snapshot_and_superseded_hypothesis(self):
  self.plan('ConstructionMind.planNextAction=function(_,_,can,_,_,_,ctx)assert(ctx.funds.wood==9 and ctx.funds.stone==4);for i=1,40 do assert(can({wood=9,stone=4}) and not can({wood=10})) end;return nil,{rejected={overlap=3}}end','assert(reads==1 and not imagination.pendingCost and not imagination.pendingStep and not imagination.dependencies.materials and not imagination.currentPrerequisite and not imagination.obstacle and imagination.dependencies.terrain and not t.action and person.inventory.wood==3)')
 def test_fresh_hypothesis_replaces_old(self):
  self.plan('ConstructionMind.planNextAction=function(_,_,can,_,_,_,ctx)if ctx.funds then assert(not can({stone=7}));return nil,{rejected={unaffordable=1}} end;return {kind="place",type="stone_wall",position={X=1,Y=2,Z=3},rotationY=0}end','assert(imagination.pendingCost.stone==7 and not imagination.pendingCost.wood and imagination.pendingStep.kind=="stone_wall" and imagination.dependencies.materials.cost.stone==7 and imagination.currentPrerequisite=="materials for stone_wall" and not t.action)')
 def test_inaccessible_pool_excluded(self):
  self.plan('ConstructionMind.planNextAction=function(_,_,can,_,_,_,ctx)assert(ctx.funds.wood==7 and ctx.funds.stone==1 and not can({wood=8}));return nil,{}end','assert(reads==1 and not imagination.pendingCost and pool.wood==2)', 'deferred=true;')
 def test_retained_action_not_replanned(self):
  self.plan('ConstructionMind.planNextAction=function()error("should not replan")end','assert(reads==0 and t.action.type=="paid_wall" and imagination.pendingCost.wood==10)','t.action={type="paid_wall"};')
class Offers(unittest.TestCase):
 def check(self,changed=False):
  run(PRE+'''opts={};for i=1,15 do opts[i]={type='construct',kind='wall',componentId=i,weight=40-i}end;opts[16]={type='mine',resource='stone',weight=2};opts[17]={type='roam',weight=1};opts[18]={type='chop',resource='wood',weight=3};B.request=function(kind,payload)offered=payload;assert(#payload.exactOptions==12);local fam={};local token;local last=math.huge;for _,v in ipairs(payload.exactOptions)do assert(v.priority<=last);last=v.priority;fam[v.action]=true;if v.action=='mine'then token=v.token end end;assert(fam.construct and fam.mine and fam.roam and fam.chop and token);assert(payload.exactOptions[1].priority==39);return {focus='mine',proposal=id,exactToken=token}end;assert(not B.advice(p,opts,10,C,'clear'));cb();assert(B.pendingReview(p,11,'clear'));'''+('opts[16].resource="iron";assert(not B.advice(p,opts,11,C,"clear"));assert(B.stats.discarded==1)' if changed else 'local choice,proposal=B.advice(p,opts,11,C,"clear");assert(choice==opts[16] and proposal==id)'))
 def test_distinct_families_and_exact_selection(self):self.check()
 def test_changed_choice_rejected(self):self.check(True)
class Social(unittest.TestCase):
 def test_discretionary_invite_deferred_not_consumed(self):
  f=extract(W,'function Survival.socialReviewOpportunity','function Survival.socialReviewIdle');run('''simTick=10;local p={};local choice={type='socialInvite'};local counts={};Survival={socialOption=function()return choice end,count=function(k)counts[k]=true end,selectElective=function(o)return o[1]end,taskFromDesire=function(_,o)return o end};'''+f+'''assert(not Survival.socialReviewOpportunity(p,{},true) and p.socialBoundaryReviewAfter==nil and counts.genesisInvitationReviewDeferred);assert(Survival.socialReviewOpportunity(p,{},false)==choice and p.socialBoundaryReviewAfter==30);simTick=40;choice={type='socialRespond'};assert(Survival.socialReviewOpportunity(p,{},true)==choice)''')
class Accounting(unittest.TestCase):
 def test_sparse_known_stack_prioritized_and_malformed_unknown(self):
  run(test276.CLONE+'local B=(function()\n'+trans(C)+'\nend)()\n'+'''local p={identityKey='a',fullName=function()return 'A' end,spark={projects={workbench={status='active'}}},inventory={wood=3,fiber=1.5}};for i=1,60 do p.inventory['a'..i]=1 end;B.costProvider=function()return {wood=4,stone=2,fiber=2,unknown=1}end;B.stackItemProvider=function(k)return k~='unknown'end;local r=B.snapshot(p,10,{}).ownInventory;local n=0;for _ in pairs(r)do n=n+1 end;assert(r.wood==3 and r.stone==0 and r.fiber==nil and r.unknown==nil and n==48 and p.inventory.stone==nil and p.inventory.fiber==1.5)''')
 def test_funded_pending_not_travel(self):
  f=extract(W,'function Survival.shelterStepKey','function Survival.fetchConstructionBundle');run(test276.PRE.replace(test276.HELP,f,1)+'''p.inventory.wood=7;Survival.observeShelterStep(p,t,q,a,cost,'fetching_materials');p.inventory.wood=8;local r=Survival.currentShelterStep(p,simTick);assert(r.funded and r.phase=='funded_pending' and r.access=='unknown' and r.placement=='unknown');p.inventory.wood=6;assert(Survival.currentShelterStep(p,simTick).phase=='material_shortfall')''')
 def test_bridge_funded_pending(self):
  p=test276.live_packet();r=p['projects']['shelter']['currentConstruction'];r['phase']='fetching_materials';fn=b.current_shelter_evidence
  if R!=P:
   ns={'check_text':b.check_text};exec(extract((R/'model_bridge.py').read_text(),'def current_shelter_evidence','def validate(kind,p)'),ns);fn=ns['current_shelter_evidence']
  self.assertEqual(fn(p)['current']['phase'],'funded_pending');r['phase']='funded_pending';self.assertEqual(fn(p)['current']['access'],'unknown')
if __name__=='__main__':unittest.main(verbosity=2)
