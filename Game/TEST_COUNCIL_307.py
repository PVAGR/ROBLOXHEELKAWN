"""Focused actual-source Lua adapter tests, not Roblox physics."""
import sys,unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent/'Merge_FirstLight/Tests'))
from portable import adapt,run
S=Path(__file__).resolve().parent/'Complete_Embedded_Source';W=(S/'ServerScriptService/HeelKawnWorld.luau').read_text();M=(S/'ServerStorage/HeelKawn/ResidentMind.luau').read_text()
def chunk(s,a,b):return s[s.index(a):s.index(b,s.index(a))]
class Tests(unittest.TestCase):
 def test_council_local_recovery_and_activity(self):
  run('table.clone=function(t)local r={} for k,v in pairs(t)do r[k]=v end return r end\nlocal M=(function()\n'+adapt(M)+'''\nend)()
local t={state={works={{},{},{},{},{trials={{kind="Works",trace="test",started=0,ends=300,count=0,target=4}}}}},R={letters={rows={}},census=function()return {}end},title=tostring}
for i=1,4 do M.advance(t,1,"Works",10+i,"p","chop") end
M.review(t,301)
assert(t.state.works[5].review.met and t.state.works[5].review.byActivity.chop==4)
assert(not M.workRecovery(t,1,"Works",301));assert(M.workRecovery(t,2,"Works",301,"test"))
assert(M.workObserved(t,2,"Works","test","p",1,"a","material",302))
assert(not M.workObserved(t,2,"Works","test","p",1,"a","ready",303))
assert(not M.workObserved(t,2,"Homes","test","p",1,"a","ready",303))
local r=M.workRecovery(t,2,"Works",303);assert(r.productive==0 and r.causes.material==1)
M.advance(t,2,"Works",304,"p","benchCraft");assert(r.productive==1)
assert(not M.workRecovery(t,2,"Works",1202))
''')
 def test_homes_shortfall_and_signed_plan(self):
  run('''table.clone=function(t)local r={} for k,v in pairs(t)do r[k]=v end return r end
game={GetService=function()return {GenerateGUID=function()return '12345678901234567890123456789012'end}end}
local M=(function()\n'''+adapt(M)+'''\nend)()
local t={state={works={{trials={{kind="Homes",trace="h",started=0,ends=300,count=0,target=2}}},{},{},{},{}}},R={letters={rows={}},census=function()return {}end},title=tostring}
M.review(t,301);assert(M.workRecovery(t,1,"Homes",301));assert(not M.workRecovery(t,2,"Homes",301))
local register={community="The Fork",homes=7,residents=4,workInvestigation={Homes={active=true,causes={adequate=1}}}}
local m={phase="report",village="concord",index=1,people={{}},turns={{priority="Homes",name="Oak",text="Homes",register=register}}}
assert(M.reply(m,{}).text:find("maintain existing dwellings",1,true))
register.workInvestigation.Homes.active=false;assert(not M.reply(m,{}).text:find("maintain existing dwellings",1,true))
''')
 def test_workshop_inspection_no_crafting_and_incarnation(self):
  f=chunk(W,'function Survival.workSurveyStep','function Survival.productionMaterial')
  run('''Survival={};simTick=10;local count=0;local cause;local contact=true;local c={id=1,incarnation="a",type="workbench",progress=1};Construction={getComponent=function()return c end};LandWorks={ray=function()return contact and {} end,hitComponentId=function()return 1 end}
HKDiag={town={index=function()return 1 end,mind={workRecovery=function()return {}end,workObserved=function(t,i,k,tr,p,id,inc,why)count=count+1;cause=why end}},benchMemory={see=function()end}}
function Survival.helpAutonomous()return true end;function Survival.approachFacility()return true end;function Survival.routeStop()end
'''+adapt(f)+'''
local p={identityKey="p",needs={hunger=1,energy=1},inventory={wood=0,stone=2,fiber=1}}
local t={componentId=1,componentIncarnation="a",workTrace="test"};p.task=t;Survival.workSurveyStep(p,t);assert(count==1 and cause=="material" and p.inventory.stone==2 and not p.task)
p.inventory.wood=1;p.task=t;Survival.workSurveyStep(p,t);assert(count==2 and cause=="ready")
c.incarnation="b";p.task=t;Survival.workSurveyStep(p,t);assert(count==2 and not p.task)
''')
 def test_home_observation_does_not_count_as_work(self):
  f=chunk(W,'function Survival.homeSurveyStep','-- Only locally verified')
  run('''Survival={};simTick=10;local cause;local count=0;HKDiag={town={index=function()return 1 end,mind={workObserved=function(t,i,k,tr,p,id,inc,why)count=count+1;cause=why end}}}
function Survival.helpAutonomous()return true end;function Survival.homeAssessmentSame()return true end;function Survival.homeAssessmentNear()return true end;function Survival.routeStop()end;function Survival.count()end;function Survival.observeHomeAssessment()return {accessible=true,needed=false}end
'''+adapt(f)+'''
local p={identityKey="p",model={},needs={hunger=1,energy=1},homeSite={}};local t={surveyBody=p.model,surveyEpoch=0,site={x=1,z=2},surveyDeadline=100,workTrace="test"};p.task=t
Survival.homeSurveyStep(p,t);assert(count==1 and cause=="adequate" and not p.task)
''')
if __name__=='__main__':unittest.main(verbosity=2)
