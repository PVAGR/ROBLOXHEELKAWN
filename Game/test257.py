"""Actual source excerpts and bridge validation. Not native Roblox physics."""
import unittest, math, random, copy
from pathlib import Path
from lua_test_harness import run, extract
from test255 import OBS_STUB,OBS
from test255h import obs, output
from project_reasoning import physical_stage_comparison,physical_observations
P=Path(__file__).parent;R=P/'Complete_Embedded_Source'
C=(R/'ServerStorage/HeelKawn/Construction.luau').read_text();W=(R/'ServerScriptService/HeelKawnWorld.luau').read_text()
J=extract(C,'Construction.revisionEvidenceEnabled=false','local function indexKeys')
VALID=extract(W,'function Survival.standingRowValid(r)','-- HK251: cancellation')
PRE='''local CELL,NAV_QUERY_PAD,STANDING_HORIZON=16,12,28
local Construction={};local Survival={standingWork={stats={}},count=function()end,bodyRadius=function(p)return p.radius end};local simTick=50;local deps={1,0,0,0};function Survival.standingDependencies()return table.unpack(deps)end
'''+J+VALID+'''
Construction.revisionEvidenceEnabled=true
local zero={X=0,Y=3,Z=0,Magnitude=0};setmetatable(zero,{__sub=function()return {Magnitude=0}end})
local root={Position=zero};local body={PrimaryPart=root};local owner={};local task={};local p={alive=true,model=body,bodyEpoch=1,controlEpoch=2,radius=1,navigation=owner,task=task};local r={actor=p,lane='execution',owner=owner,task=task,root=root,body=body,bodyEpoch=1,controlEpoch=2,radius=1,a=zero,b={X=10,Y=3,Z=0},rev=0,terrain=0,doors=0,collider=0,lastPoll=49,created=40,job={total=32,sampledBounds={minX=0,maxX=5,minZ=0,maxZ=5}}}
local function box(x,z) return {minX=x,maxX=x+1,minZ=z or 0,maxZ=(z or 0)+1} end
local function change(serial,x,z,op) Construction.recordRevisionEvidence('construction',serial,op or 'add',nil,box(x,z)) end
'''
class Routes(unittest.TestCase):
 def test_distant_live_row_keeps_job_and_watermark(self):
  run(PRE+'''local job=r.job;change(1,100);assert(Survival.standingRowValid(r));assert(r.rev==1 and r.job==job and r.job.total==32);assert(Survival.standingWork.stats.retainedDistantConstruction==1);assert(Survival.standingRowValid(r));assert(Survival.standingWork.stats.retainedDistantConstruction==1);deps[1]=2;change(2,-100);assert(Survival.standingRowValid(r) and r.rev==2)''')
 def test_near_future_unsampled_domain(self):
  run(PRE+'''change(1,30);local valid,reason=Survival.standingRowValid(r);assert(not valid and reason=='geometry_changed' and r.rev==0)''')
 def test_boundary_and_negative_cells(self):
  run(PRE+'''local a={X=-16,Z=-1};local b=Construction.standingSearchBounds(a);assert(b.minX==-64 and b.maxX==32 and b.minZ==-48 and b.maxZ==48);change(1,32);assert(not Construction.standingConstructionUnchanged(a,0,1));change(1,32.01);assert(Construction.standingConstructionUnchanged(a,0,1))''')
 def test_missing_truncated_and_reset_journal(self):
  run(PRE+'''assert(not Survival.standingRowValid(r));for i=1,130 do change(i,100) end;assert(not Construction.standingConstructionUnchanged(zero,0,130));assert(Construction.standingConstructionUnchanged(zero,2,130));Construction.revisionEvidence={};assert(not Construction.standingConstructionUnchanged(zero,129,130));assert(not Construction.standingConstructionUnchanged(zero,2,1))''')
 def test_terrain_door_collider_always_cancel(self):
  run(PRE+'''change(1,100);for i=2,4 do deps[i]=1;local valid,reason=Survival.standingRowValid(r);assert(not valid and reason=='geometry_changed' and r.rev==0);deps[i]=0 end''')
 def test_actor_goal_and_expiry_preserved(self):
  run(PRE+'''change(1,100);p.bodyEpoch=2;local ok,why=Survival.standingRowValid(r);assert(not ok and why=='actor_changed');p.bodyEpoch=1;p.task={};ok,why=Survival.standingRowValid(r);assert(not ok and why=='journey_changed');p.task=task;r.created=-120;ok,why=Survival.standingRowValid(r);assert(not ok and why=='expired' and r.rev==0);r.created=40;r.done=true;assert(Survival.standingRowValid(r));assert(r.rev==1)''')
 def test_all_mutation_types_and_unknown(self):
  run(PRE+'''change(1,100,0,'remove');change(2,100,0,'add');change(3,100,0,'complete');assert(Construction.standingConstructionUnchanged(zero,0,3));change(4,100,0,'unrecognized');assert(not Construction.standingConstructionUnchanged(zero,0,4));Construction.recordRevisionEvidence('construction',4,'add',nil,nil);assert(not Construction.standingConstructionUnchanged(zero,0,4));Construction.recordRevisionEvidence('construction',4,'add',nil,{minX=100,maxX=99,minZ=0,maxZ=1});assert(not Construction.standingConstructionUnchanged(zero,0,4));Construction.revisionEvidenceEnabled=false;assert(not Construction.standingConstructionUnchanged(zero,0,3))''')
 def test_entire_query_cell_envelope_property(self):
  rng=random.Random(257);cases=[]
  for _ in range(300):
   x,z=rng.uniform(-200,200),rng.uniform(-200,200);theta=rng.random()*math.tau;length=rng.random()*28;bx,bz=x+length*math.cos(theta),z+length*math.sin(theta);theta=rng.random()*math.tau;length=rng.random()*28;cx,cz=x+length*math.cos(theta),z+length*math.sin(theta)
   q=[math.floor((min(bx,cx)-12)/16)*16,(math.floor((max(bx,cx)+12)/16)+1)*16,math.floor((min(bz,cz)-12)/16)*16,(math.floor((max(bz,cz)+12)/16)+1)*16]
   cases.append('{'+','.join(map(repr,[x,z,*q]))+'}')
  run(PRE+'for _,v in ipairs({'+','.join(cases)+'''}) do local b=Construction.standingSearchBounds({X=v[1],Z=v[2]});assert(b.minX<=v[3] and b.maxX>=v[4] and b.minZ<=v[5] and b.maxZ>=v[6]) end''')
 def test_wiring_and_constant_contract(self):
  self.assertIn('local CELL,NAV_QUERY_PAD,STANDING_HORIZON=16,12,28',C)
  self.assertIn('localRecords(query,NAV_QUERY_PAD)',extract(C,'function Construction.navigationBoxes','-- Only retreat'))
  route=extract(C,'local function standingRoute','-- Search-local cache');self.assertIn('navDist(a,target)>STANDING_HORIZON',route);self.assertIn('<=STANDING_HORIZON^2',route)
  self.assertIn('Construction.revisionEvidenceEnabled=true',W)
  self.assertIn('local valid,why=Survival.standingRowValid(row)',W)
  self.assertIn('local valid,why=Survival.standingRowValid(r)',W)
  self.assertIn('nextPoint=Construction.navigationStandingAdvance(pos,point,radius)',W)
  self.assertIn('r.rev=rev -- only after',VALID)
  self.assertIn('Construction.revisionEvidence={}',extract(C,'function Construction.importState','-- ---- Initialization'))
class Artifacts(unittest.TestCase):
 def test_real_membership_and_new_artifact(self):
  run(OBS_STUB+OBS+'''components[1]={id=1,type='workbench',incarnation='inc',progress=1};local old={id='old'};local new={id='new',type='hafted',lastWorkshop=1};p.inventory.tools={old};local prior=Survival.artifactMembership(p);p.inventory.tools[2]=new;p.inventory.wood=0;assert(Survival.recordPhysicalBenchOutput(p,1,'inc',new,{wood=4},{wood=4},prior));local d=events[1].data;assert(#d.artifactsBefore==1 and d.artifactsBefore[1]=='old' and #d.artifactsAfter==2 and d.artifactsAfter[1]=='new' and d.artifactsAfter[2]=='old');assert(d.paid.wood==4)''')
 def test_existing_duplicate_missing_and_changed_membership(self):
  run(OBS_STUB+OBS+'''components[1]={id=1,type='workbench',incarnation='inc',progress=1};local old={id='old'};local new={id='new',type='hafted',lastWorkshop=1};p.inventory.tools={old,new};p.inventory.wood=0;for _,prior in ipairs({{'new'},{'replaced'},{'old','old'},{}}) do assert(not Survival.recordPhysicalBenchOutput(p,1,'inc',new,{wood=4},{wood=4},prior)) end;assert(not Survival.recordPhysicalBenchOutput(p,1,'inc',new,{wood=4},{wood=4},nil));p.inventory.tools={old,new,new};assert(not Survival.artifactMembership(p));assert(#events==0)''')
 def test_bridge_new_and_legacy_separate(self):
  e=output();self.assertEqual(physical_observations(obs(e))[0]['artifactMembership'],'unknown_legacy');e['data'].update(artifactsBefore=['old'],artifactsAfter=['old','tool1']);self.assertEqual(physical_stage_comparison(obs(e))[0]['stageEvidence']['paid_tool_output']['artifactMembership'],'new_member_arithmetic_checked');e['data'].update(artifactsBefore={},artifactsAfter=['tool1']);self.assertEqual(physical_observations(obs(e))[0]['artifactMembership'],'new_member_arithmetic_checked')
 def test_bridge_invalid_transition_not_promoted(self):
  for a,b in [(['tool1'],['tool1']),(['old'],['tool1']),(['old','old'],['old','tool1']),([],['tool1','tool1']),(['old'],['old','tool1','extra']),({'a':1},['tool1']),([1],['tool1',1])]:
   e=output();e['data'].update(artifactsBefore=a,artifactsAfter=b);self.assertEqual(physical_observations(obs(e)),[])
 def test_capture_before_debit_and_after_insert(self):
  exp=extract(W,'function Survival.experiment(person','function Survival.recordWorkOutcome') if 'function Survival.recordWorkOutcome' in W[W.index('function Survival.experiment(person'):] else W[W.index('function Survival.experiment(person'):]
  self.assertLess(exp.index('local artifactsBefore='),exp.index('inv[item]=paidBefore[item]-ingredients[item]'))
  self.assertLess(exp.index('table.insert(inv.tools,tool)'),exp.index('pcall(Survival.recordPhysicalBenchOutput'))
if __name__=='__main__':unittest.main(verbosity=2)
