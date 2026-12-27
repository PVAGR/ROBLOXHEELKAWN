"""Focused actual-source regression tests, Lua 5.4 adapter, not native gameplay."""
import os,sys,unittest,zipfile
from pathlib import Path
R=Path(__file__).resolve().parent
sys.path.insert(0,str(R/'Merge_FirstLight/Tests'))
from portable import adapt,run
S=R/'Complete_Embedded_Source'
def get(name):
 rel=('ServerScriptService/' if name=='HeelKawnWorld' else 'ServerStorage/HeelKawn/')+name+'.luau'
 if os.getenv('HK309_BASELINE'):
  with zipfile.ZipFile(os.environ['HK309_BASELINE']) as z:return z.read('Game/Complete_Embedded_Source/'+rel).decode()
 return (S/rel).read_text()
def chunk(s,a,b):return s[s.index(a):s.index(b,s.index(a))]
class Tests(unittest.TestCase):
 def test_field_reinspection_and_local_shortfall(self):
  run('table.clone=function(t)local r={} for k,v in pairs(t)do r[k]=v end return r end\nlocal M=(function()\n'+adapt(get('ResidentMind'))+'''\nend)()
local t={state={works={{},{},{},{},{trials={{kind="Fields",trace="a",started=0,ends=300,count=0,target=4}}}}},R={letters={rows={}},census=function()return {}end},title=tostring}
for i=1,4 do M.advance(t,1,"Fields",i,"p","gardenTend") end
M.review(t,301);assert(not M.fieldRecovery(t,1,301));local a=assert(M.fieldRecovery(t,2,301,"a"));assert(not M.fieldRecovery(t,4,301))
assert(M.fieldObserved(t,2,"a","p",1,"a","seed",302));assert(not M.fieldObserved(t,2,"a","p",1,"a","ready",303));assert(M.fieldObserved(t,2,"a","p",1,"a","ready",602));assert(a.causes.seed==0 and a.causes.ready==1 and a.productive==0)
M.advance(t,2,"Fields",603,"p","gardenTend");assert(a.productive==1)
''')
 def test_existing_residents_before_new_births(self):
  s=get('DeepRoad');a=s.rindex('return D');s=s[:a]+'D.test={canPlan=canPlan,planChild=planChild}\n'+s[a:]
  run((R/'Merge_FirstLight/Tests/engine.lua').read_text()+'\nlocal D=(function()\n'+adapt(s)+'''\nend)()
local function resident(i)return {index=i,name="p"..i,identityKey="p"..i,soul={name="p"..i,adult=true,children={},parents={},line={},nature=i,practice={0,0,0,0},contacts={{opinion=0},{opinion=0},{opinion=0}},memory={},next=0,retry=0,journeys=0,cargo=0,salt=0}}end
local p,q=resident(1),resident(2);p.soul.partner=2;q.soul.partner=1;D.people={p,q};D.state={folk={p.soul,q.soul},food=20,salt=6,fruit=0,garden=0,trust=2,log={},ward={lots={{index=1,stage=3,kind="raiseHome"},{index=2,stage=3,kind="raiseHome"}},expected=0,history={},customs={{count=0,voices=0,witnesses={}},{count=0,voices=0,witnesses={}},{count=0,voices=0,witnesses={}},{count=0,voices=0,witnesses={}}}}};D.counts={};D.lots={};D.now=10
D.river={towns={{name="Fork",pool={food=0,stone=0}},{name="Ford",pool={food=5,stone=0}},{name="Ember",pool={food=5,stone=0}}}}
assert(D.housing().vacant==2 and D.housing().unhoused==2);assert(not D.test.canPlan(p.soul,10));assert(not D.test.planChild(p,10));assert(D.state.food==20)
p.soul.trip={kind="settleHome",house=1};assert(D.housing().moving==1 and D.housing().vacant==1);assert(not D.test.canPlan(q.soul,10))
D.state.ward.lots[3]={index=3,stage=3,kind="raiseHome"};assert(D.test.canPlan(q.soul,10))
D.state.ward.lots[3].due=100;assert(not D.test.canPlan(q.soul,10));assert(D.housing().reserved==1)
''')
 def test_no_lodges_counted_as_houses(self):
  f=chunk(get('Stewardship'),'local function active','function S.job')+chunk(get('Stewardship'),'function S.brief','function S.crop')
  run('''local S={};local t={state={works={{}},buildings={{town=1,roof=1,kind="House"},{town=1,roof=2,kind="Lodge"},{town=1,roof=3,kind="Workshop"},{town=1,roof=4,kind="House"}}},index=function()return 1 end,title=tostring,R={census=function()return {{},{}}end,towns={{pool={food=10}}}},C={getComponent=function(id)return id~=4 and {} or nil end,getAllComponents=function()return {}end}}
'''+adapt(f)+'''\nlocal a=S.brief({},10,true);assert(a.homes==1 and a.workshops==1 and a.residents==2)''')
 def test_delivery_full_store_and_reserves(self):
  f=chunk(get('HeelKawnWorld'),'function Survival.deliveryAvailable','function Survival.commitDelivery')
  run('''Survival={};simTick=200;local p={inventory={wood=20,stone=2,berries=9}};local pool={wood=240,stone=240,food=101};local seen={tick=190};local deferred=false;local reserve={wood=0,stone=0}
function Survival.deliveryReserve()return {wood=reserve.wood,stone=reserve.stone}end
function Survival.sharedFoodSource()return pool,{}end
function Survival.resourceDeferred()return deferred end
function Survival.believedSupply()return pool,seen end
function Survival.stockCapacityFor()return 240 end
'''+adapt(f)+'''
assert(not Survival.deliveryWorthReview(p));pool.wood=239;assert(Survival.deliveryWorthReview(p));reserve.wood=20;assert(not Survival.deliveryWorthReview(p));reserve.wood=0;p.lastFullDelivery=190;assert(not Survival.deliveryWorthReview(p));p.lastFullDelivery=nil;deferred=true;assert(not Survival.deliveryWorthReview(p));deferred=false;pool.wood=240;seen.tick=1;assert(Survival.deliveryWorthReview(p));assert(p.inventory.wood==20 and pool.wood==240)
''')
 def test_workshop_followthrough_for_existing_tools(self):
  f=chunk(get('HeelKawnWorld'),'function Survival.workSurveyOption','function Survival.workSurveyStep')
  run('''Survival={};simTick=20;local c={id=1,incarnation="a"};local seen={cause="ready",tick=10};HKDiag={town={index=function()return 1 end,mind={workRecovery=function()return {trace="t",observations={["p:1:a"]=seen}}end}}}
function Survival.helpAutonomous()return true end;function Survival.productionStation()return c end
local p={identityKey="p",inventory={},needs={hunger=1,energy=1},hasTool=function()return true end};local need=true
function Survival.toolCareOption(p,traits,b)assert(b==c);if need then return {type="repairTool",componentId=1,componentIncarnation="a",weight=.5}end end
'''+adapt(f)+'''\nlocal a=assert(Survival.workSurveyOption(p,{}));assert(a.type=="repairTool" and a.weight>=1.1);need=false;assert(not Survival.workSurveyOption(p,{}));seen.cause="route";need=true;assert(not Survival.workSurveyOption(p,{}))''')
 def test_production_checks_local_supply_before_gathering(self):
  f=chunk(get('HeelKawnWorld'),'function Survival.productionMaterial','function Survival.commerceMealTarget')
  run('''Survival={};local p={inventory={wood=0,stone=2,fiber=1}};local survey=true
function Survival.reservePossessionPlan()end;function Survival.ownedChestSurvey()end;function Survival.communalMaterialOption()end
function Survival.communalSurveyOption(p,item)if survey and item=="wood" then return {type="storageApproach",supplyReview=true}end end
function Survival.prerequisiteGather(p,item)return {type="chop"},true end
'''+adapt(f)+'''\nlocal a=assert(Survival.productionMaterial(p,{wood=1,stone=2,fiber=1},"tool",1,false));assert(a.type=="storageApproach" and a.productionCost.wood==1 and a.supplyReview);survey=false;assert(Survival.productionMaterial(p,{wood=1},"tool",1,false).type=="chop")''')
if __name__=='__main__':unittest.main(verbosity=2)
