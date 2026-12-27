"""Source-connected workshop tests. Roblox geometry/contact are controlled boundaries."""
import unittest
from lua_test_harness import run,extract,translate
from TEST_HK357 import src
W=src('HeelKawnWorld');T=src('Township')
S='''local T={}; local credits=0; local S={advance=function()credits=credits+1 end};local function index()return 1 end
local function v(x,y,z)return setmetatable({X=x,Y=y,Z=z},{__sub=function(a,b)return {Magnitude=math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2)}end})end
table.clone=function(t)local out={} for k,n in pairs(t)do out[k]=n end return out end
local site={x=0,z=0,groundY=0,hx=8,hz=8};local stand=v(1,3,0);local p={alive=true,identityKey='A',model={PrimaryPart={Position=stand}}};local function row(i,k,y) return {id=i,type=k,position=v(0,y,0),incarnation='life'..i,progress=1,payment={payer='A'}} end
local rows={row(1,'floor',0),row(2,'roof',7),row(3,'workbench',1)};local f,r=1,2;local c=rows[3];T.state={buildings={},works={{spares=0}}};T.C={getComponent=function(i)return rows[i]end,floorAt=function()return f end,getOverheadCover=function()return r end,validIncarnation=function(x)return type(x)=='string'end,isFloor=function(x)return x=='floor'end,isRoof=function(x)return x=='roof'end};
'''
F=extract(T,'function T.modularSpace','function T.bench(i)')
class Workshop(unittest.TestCase):
 def test_registration_requires_paid_finished_bench_and_geometry(self):
  run(S+F+'''c.progress=.5;assert(not T.registerModularWorkshop(p,site,c,stand,1));c.progress=1;r=nil;assert(not T.registerModularWorkshop(p,site,c,stand,1));r=2;rows[2].payment.payer='B';assert(not T.registerModularWorkshop(p,site,c,stand,1));rows[2].payment.payer='A';assert(T.registerModularWorkshop(p,site,c,stand,1));assert(#T.state.buildings==1 and credits==1);assert(T.modularBench(T.state.buildings[1])==c)''')
 def test_stale_incarnation_and_replacement(self):
  run(S+F+'''assert(T.registerModularWorkshop(p,site,c,stand,1));local q=T.state.buildings[1];assert(T.registerModularWorkshop(p,site,c,stand,2));assert(credits==1);rows[2].incarnation='replacement';assert(not T.modularBench(q));assert(T.registerModularWorkshop(p,site,c,stand,3));assert(#T.state.buildings==1 and credits==2 and q.roofLife=='replacement');rows[3].incarnation='replacementbench';assert(not T.modularBench(q));assert(T.registerModularWorkshop(p,site,c,stand,4));assert(#T.state.buildings==1 and q.benchLife=='replacementbench')''')
 def test_actual_use_requires_current_physical_contact(self):
  run(S+F+extract(T,'function T.workshopUse','function T.fabricate')+'''assert(T.registerModularWorkshop(p,site,c,stand,1));assert(not T.workshopUse(p,c,'craft',7,2,2));assert(T.workshopUse(p,c,'craft',1,2,2));assert(T.state.buildings[1].uses==1);p.model.PrimaryPart.Position=v(100,3,0);assert(not T.workshopUse(p,c,'craft',1,2,3));assert(T.state.buildings[1].uses==1)''')
 def test_legacy_autonomous_installer_rejects(self):
  f=extract(T,'function T.build','local kitVisual={}')
  run('local T={}\n'+f+'''local p={alive=true,model={PrimaryPart={}},isPlayer=false};assert(not T.build(p,'Workshop',1,1,1));assert(not T.build(p,'House',1,1,1))''')
 def test_workshop_selection_actual_cost(self):
  f=extract(W,'function Survival.workshopOption','function Survival.workshopPlacementAllowed');run('''local simTick=300;local HKDiag={town={hasWorkshop=function()return false end}};local Survival={cwReady=function()return true end,prerequisiteGather=function(p,k)return {type='gather',item=k}end};local p={inventory={},model={PrimaryPart={}}};\n'''+f+'''assert(Survival.workshopOption(p,{community=.8}).type=='workshopBuild');p.spark={projects={workshop={nextStep={cost={stone=2}}}}};assert(Survival.workshopOption(p,{community=.8}).item=='stone');p.inventory.stone=2;assert(Survival.workshopOption(p,{community=.8}).type=='workshopBuild')''')
 def test_workshop_executor_wiring_and_parse(self):
  self.assertNotIn('Survival.planStep(p,t,"Workshop")',W)
  self.assertIn('doConstruct(p)',extract(W,'function Survival.workshopBuildStep','function Survival.workshopWorkPoint'))
  self.assertIn('projectKind=workshop and "workshop" or "shelter"',W)
  run(translate(extract(W,'function Survival.workshopBenchPlan','function Survival.modularFinish')),False)
  self.assertNotIn('p.inventory[k]=0',extract(T,'function T.init','function T.step'))
 def test_actual_modular_executor_retains_distinct_home(self):
  from TEST_HK363 import check
  check("""local home={x=50,z=50,hx=8,hz=8,groundY=0};p.homeSite=home;p.shelterSite=home;q.site=site;p.task={type='workshopBuild'};p.sparkProject=function(_,_,kind)assert(kind=='workshop');q.status='active';return q end;p.sparkProjectStatus=function(_,_,kind,status)assert(kind=='workshop');q.status=status end;doConstruct(p);assert(paid==1 and p.homeSite==home and p.shelterSite==home);doConstruct(p);assert(rows[1].progress==.5 and paid==1);doConstruct(p);assert(rows[1].progress==1 and paid==1 and q.status=='paused' and p.homeSite==home and p.shelterSite==home)""")
if __name__=='__main__':unittest.main(verbosity=2)
