"""Actual Luau excerpt fixtures; no Roblox physics or real model execution."""
import os,unittest,zipfile
from pathlib import Path
from lua_test_harness import run,extract
from test253 import trans
P=Path(__file__).parent
W=(P/'host_candidate/HeelKawnWorld.luau').read_text()
if os.getenv('HK285_BASELINE')=='1':
 W=(P/'Review/HK284_BASE/HeelKawnWorld.luau').read_text()
PRE='''
local function pos(x,y,z) return setmetatable({X=x,Y=y,Z=z},{__sub=function(a,b)return {Magnitude=math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2)} end}) end
Vector3={new=pos};simTick=200;local point=pos(1.1,3,0);local now=pos(0,3,0);local c={id=1,incarnation='new',type='wall',position=pos(4,3,0),progress=.5,rotationY=0};local a={kind='place',type='wall',position=c.position,rotationY=0};local t={action=a};local p={task=t,model={PrimaryPart={Position=now}}};local moved,stopped,contact,arrival=0,0,false,false
HKDiag={genesis={shadowCall=function()end}};Survival={helpAutonomous=function()return true end,individualWorkContact=function()return contact end,placementContact=function()return contact end,bodyRadius=function()return 1 end,routeStop=function()stopped=stopped+1 end,workTravelBudget=function()return 40 end,buildStandingAllowance=function()end,moveToStanding=function(_,pt,r)assert(pt==point and r==.9);moved=moved+1;return false end,rememberPlacementFailure=function()end};Construction={geometryRevision=function()return 1 end,localGeometryKey=function()return 'local' end,workPoints=function()return {point} end,workStanding=function()return true end,navigationStandingArrival=function(_,pt,r)assert(pt==point and r==.9);return arrival end};
'''
class Approach(unittest.TestCase):
 def f(self,kind):
  if kind=='paid':return trans(extract(W,'function Survival.individualWorkApproach','-- Empty-volume placement contact'))
  return trans(extract(W,'function Survival.placementApproach','function Survival.cwAssist'))
 def check(self,kind,after,extra=''):
  call='Survival.individualWorkApproach(p,t,c,0)' if kind=='paid' else 'Survival.placementApproach(p,t,a,0)'
  run(PRE+self.f(kind)+extra+'\nlocal reached,why='+call+';'+after)
 def test_paid_near_not_arrived(self):self.check('paid','assert(not reached and not why and moved==1 and t.structuralApproach.index==1)')
 def test_placement_near_not_arrived(self):self.check('placement','assert(not reached and not why and moved==1 and t.placementApproach.index==1)')
 def test_contact_remains_required(self):self.check('paid','assert(not reached and moved==0 and t.structuralApproach.index==2)','arrival=true;')
 def test_paid_contact(self):self.check('paid','assert(reached and stopped==1 and moved==0)','contact=true;')
 def test_recycled_id_replans(self):self.check('paid','assert(t.structuralApproach.incarnation=="new" and moved==1)','t.structuralApproach={id=1,incarnation="old",revision=1,geometry="local",points={},index=1};')
class Workshop(unittest.TestCase):
 def test_deadline_progress_and_hard_bound(self):
  f=extract(W,'function Survival.workshopTimeExpired','function Survival.furnishingTimeExpired') if 'function Survival.workshopTimeExpired' in W else 'function Survival.workshopTimeExpired(p,t,tick)return tick-p.taskStart>180 end\n'
  run(PRE+'''local progress=false;local waiting=false;Survival.recentTravelProgress=function(_,pt) return progress and pt==point end;Survival.standingDeferred=function()return waiting end;'''+f+'''p.taskStart=0;assert(not Survival.workshopTimeExpired(p,t,180));assert(Survival.workshopTimeExpired(p,t,181));t.structuralApproach={points={point},index=1,deadline=260};progress=true;assert(not Survival.workshopTimeExpired(p,t,200));assert(Survival.workshopTimeExpired(p,t,261));progress=false;waiting=true;p.navigation={awaitingStanding=190,target=point};assert(not Survival.workshopTimeExpired(p,t,200));t.buildWaitAllowance=32;assert(Survival.workshopTimeExpired(p,t,200));t.workshopLastLaborTick=199;assert(not Survival.workshopTimeExpired(p,t,200));assert(Survival.workshopTimeExpired(p,t,202));t.workshopLastLaborTick=281;assert(Survival.workshopTimeExpired(p,t,281));''')
 def test_material_options(self):
  f=extract(W,'function Survival.workshopOption','function Survival.workshopPlacementAllowed')
  run(PRE+'''simTick=400;people={p};local q={x=0,y=3,z=0};Survival.workshop=q;local cost={wood=5};local funds={wood=2,stone=0};local available=true;local canSearch=true;local paid=nil;local searched=0;local gathers=0;local function nearestTree()return nil end;Survival.cwReady=function()return true end;Survival.cwSettlement=function()return 'founding' end;Survival.workshopState=function()return 1,paid end;Survival.paidWorkActor=function()return true end;Survival.workshopSteps=function()return {{kind='floor'}}end;Construction.getComponentType=function()return {cost=cost}end;Survival.planFunds=function(_,item)return funds[item] end;Survival.planFundsSnapshot=function()return funds end;Survival.snapshotFunds=function(f,item)return f[item] or 0 end;Person={Reason={sortedKeys=function(t)local r={};for k in pairs(t)do r[#r+1]=k end;table.sort(r);return r end}};Survival.prerequisiteGather=function(_,item)gathers=gathers+1;if available then return {type=item=='wood' and 'chop' or 'mine',item=item},true end;return nil,canSearch end;Survival.prerequisiteSearchOption=function(_,item)searched=searched+1;return {type='roam',seekResource=item,prerequisiteSearch=true}end;'''+f+'''local traits={community=.6};local a=Survival.workshopOption(p,traits);assert(a and a.type=='chop' and a.weight>1);available=false;a=Survival.workshopOption(p,traits);assert(a.type=='roam' and a.seekResource=='wood' and searched==1);canSearch=false;assert(not Survival.workshopOption(p,traits));funds.wood=5;assert(Survival.workshopOption(p,traits).type=='workshopBuild');cost.stone=2;available=true;assert(Survival.workshopOption(p,traits).type=='mine');paid={};assert(Survival.workshopOption(p,traits).type=='workshopBuild');''')
 def test_phase_resets_present_at_real_transitions(self):
  f=extract(W,'function Survival.workshopBuildStep','function Survival.workshopWorkPoint');self.assertIn('p.taskStart=simTick; t.buildWaitAt=nil; t.buildWaitAllowance=nil',f);self.assertIn('p.taskStart=simTick; t.structuralApproach=nil;',f);self.assertIn('if r.progress>before then t.workshopLastLaborTick=simTick end',f)
if __name__=='__main__':unittest.main(verbosity=2)
