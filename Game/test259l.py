import copy,json,tempfile,unittest
from pathlib import Path
from lua_test_harness import run,extract,translate
from test253 import trans
from test258 import ev,obs
from project_reasoning import measured_life_events
P=Path(__file__).parent;R=P/'Complete_Embedded_Source';W=(R/'ServerScriptService/HeelKawnWorld.luau').read_text();B=(R/'ServerStorage/HeelKawn/CreatorBoard.luau').read_text();S=(R/'ServerStorage/HeelKawn/Person.luau').read_text()
SCOPE=trans(extract(W,'function Survival.experienceScope(p)','function Survival.repair(person'))
REPAIR=trans(extract(W,'function Survival.repairSpec','function Survival.enqueueRepair'))
GIFT=trans(extract(W,'function Survival.transferToolCount','function Survival.enqueueGift'))
ARTISAN=trans(extract(W,'function Survival.artisanTransfer','function Survival.artisanReserve'))
EAT=trans(extract(W,'function Survival.captureEating','local function playerRestore'))
SHARED=trans(extract(W,'function Survival.eatSharedFood','function Survival.sharedFoodStep'))
BASE='''local simTick=10;local Survival={count=function()end,stockQuantity=function(x)return type(x)=='number' and x>=0 and x<1e12 and x%1==0 end};local Config={MEAL_HUNGER_GAIN=.9,MEAL_ENERGY_GAIN=.25,EAT_HUNGER=.7};table.clone=function(t)local x={};for k,v in pairs(t)do x[k]=v end;return x end
local function actor(id)local p={identityKey=id,alive=true,model={},bodyEpoch=1,controlEpoch=2,inventory={food=3,berries=2,stone=3,tools={}},needs={hunger=.4,energy=.8},events={}};p.sparkEvent=function(self,t,k,d)table.insert(self.events,{kind=k,data=d})end;p.fullName=function()return id end;p.ensureArtifact=function()end;p.slotsUsed=function(self)return #self.inventory.tools+self.inventory.food end;p.slotCapacity=function()return 20 end;return p end
local a,b=actor('A'),actor('B');local t={id='X',type='stone',durability=5,maxDurability=100,repairs=1,technique='stone'};a.inventory.tools={t};Survival.personKey=function(p)return p.identityKey end;Survival.cwKey=Survival.personKey;SurvivalBerryLabel=function(i)return i end;LandWorks={record=function()end};
'''
GIFT_FIX='''local vec=setmetatable({},{__sub=function()return {Magnitude=1}end});a.model.PrimaryPart={Position=vec};b.model.PrimaryPart={Position=vec};getNearbyPeople=function()return {b}end;LandWorks.ray=function()return {Instance={IsDescendantOf=function(_,m)return m==b.model end}}end;Survival.payload=function(p)return {artifact=t,item='tool:stone',amount=1},1 end;Survival.takePayload=function(p,_,i)table.remove(p.inventory.tools,i)end;Survival.acceptPayload=function(p,pl)table.insert(p.inventory.tools,pl.artifact);return 1 end;Survival.artifactReceived=function()end;'''
ART_FIX='''local order={artifactId='X',technique='stone',paymentFood=2,id='order'};Survival.artisanReady=function()return true end;Survival.helpContact=function()return true end;Survival.artisanCommitmentValid=function()return true end;Survival.artisanSpec=function()return {kind='stone'}end;Survival.artisanFoodSurplus=function()return true end;Survival.artisanFinish=function()end;Survival.artisanRememberMarket=function()end;a.artisanState=function()return {}end;b.artisanState=function()return {}end;b.hasTool=function()return false end;b.rememberArtisanFulfillment=function()end;'''
class Host(unittest.TestCase):
 def test_gift_actual_commit(self):
  run(BASE+SCOPE+GIFT+GIFT_FIX+'''assert(Survival.give(a,{},'tool:stone',1,'X'));assert(#a.inventory.tools==0 and #b.inventory.tools==1);local x,y=a.events[1].data,b.events[1].data;assert(x.sequence==y.sequence and x.peer=='B' and y.peer=='A' and x.carriedAfter==0 and y.carriedAfter==1 and x.pairedDelta==1 and y.pairedDelta==-1)''')
 def test_gift_refused_no_evidence(self):
  run(BASE+SCOPE+GIFT+GIFT_FIX+'''Survival.acceptPayload=function()return 0 end;assert(not Survival.give(a,{},'tool:stone',1,'X'));assert(#a.events==0 and #b.events==0 and #a.inventory.tools==1)''')
 def test_gift_scope_or_duplicate_abstains(self):
  run(BASE+SCOPE+GIFT+GIFT_FIX+'''local p={artifact=t,item='tool:stone',amount=1};local s=Survival.capturePersonTool(a,b,p,'direct_gift',0);a.inventory.tools={};b.inventory.tools={t};b.controlEpoch=3;Survival.recordPersonTool(a,b,s,1);assert(#a.events==0 and #b.events==0);a.inventory.tools={t};assert(not Survival.capturePersonTool(a,b,p,'direct_gift',0))''')
 def test_gift_one_callback_failure_other_still_records(self):
  run(BASE+SCOPE+GIFT+GIFT_FIX+'''a.sparkEvent=function()error('unavailable')end;assert(Survival.give(a,{},'tool:stone',1,'X'));assert(#b.events==1 and #b.inventory.tools==1 and #a.inventory.tools==0)''')
 def test_paid_artisan_actual_commit(self):
  run(BASE+SCOPE+GIFT+GIFT_FIX+ARTISAN+ART_FIX+'''assert(Survival.artisanTransfer(a,b,order));assert(a.inventory.food==5 and b.inventory.food==1 and #a.inventory.tools==0 and #b.inventory.tools==1);assert(a.events[1].data.paymentFood==2 and b.events[1].data.method=='artisan_delivery')''')
 def test_artisan_payment_refusal(self):
  run(BASE+SCOPE+GIFT+GIFT_FIX+ARTISAN+ART_FIX+'''Survival.artisanFoodSurplus=function()return false end;assert(not Survival.artisanTransfer(a,b,order));assert(a.inventory.food==3 and b.inventory.food==3 and #a.events==0 and #b.events==0)''')
 def test_repair_actual_commit_and_no_second_full_repair(self):
  run(BASE+REPAIR+'''local bench={id=1,incarnation='bench'};Survival.fieldRecipes={};Survival.workStation=function()return bench end;Survival.stationContact=function()return true end;Survival.recordFacilityUse=function()end;assert(Survival.repair(a,'stone','X',1));assert(t.durability==100 and a.inventory.stone==2);local r=a.events[1].data;assert(r.paid.stone==1 and r.before.stone==3 and r.after.stone==2 and r.repairsAfter==2 and r.durabilityBefore==5);assert(not Survival.repair(a,'stone','X',1));assert(#a.events==1)''')
 def test_repair_no_material(self):
  run(BASE+REPAIR+'''Survival.fieldRecipes={};Survival.workStation=function()return {id=1,incarnation='bench'}end;Survival.stationContact=function()return true end;a.inventory.stone=0;assert(not Survival.repair(a,'stone','X'));assert(t.durability==5 and #a.events==0)''')
 def test_carried_meal_actual_commit_and_saturation(self):
  run(BASE+SCOPE+EAT+'''assert(Survival.playerEat(a,'food'));local d=a.events[1].data;assert(a.inventory.food==2 and d.hungerAfter==1 and d.energyAfter==1 and d.inputBefore==3 and d.inputAfter==2);assert(not Survival.playerEat(a,'food'));assert(#a.events==1)''')
 def test_berry_meal_actual_commit(self):
  run(BASE+SCOPE+EAT+'''assert(Survival.playerEat(a,'berries'));assert(a.inventory.berries==1 and a.events[1].data.hungerAfter==.75 and math.abs(a.events[1].data.energyAfter-.88)<1e-8)''')
 def test_shared_food_commit_and_contact_refusal(self):
  run(BASE+SCOPE+EAT+SHARED+'''local pool={food=2};local node={Position={X=1,Y=2,Z=3}};Person={Reason={observeSupply=function()end}};Survival.sharedFoodSource=function()return pool,node,'v' end;Survival.sharedFoodContact=function()return false end;Survival.finishSharedFoodTask=function()end;WorldMemory={record=function()end};assert(not Survival.eatSharedFood(a));assert(#a.events==0);Survival.sharedFoodContact=function()return true end;assert(Survival.eatSharedFood(a));assert(pool.food==1 and a.inventory.food==3 and a.events[1].data.source=='shared_stock' and a.events[1].data.hungerAfter==.75)''')
 def test_measurement_failure_preserves_eating(self):
  run(BASE+SCOPE+EAT+'''Survival.recordEating=function()error('test')end;assert(Survival.playerEat(a,'food'));assert(a.inventory.food==2 and #a.events==0 and a.needs.hunger==1)''')
 def test_board_and_scope(self):
  f=extract(S,'function Person:sparkState()','function Person:sparkObserve');run('local Person={hostObservationScope=function()return {run="R",branch="B"}end};'+f+'''local p=setmetatable({identityKey='P',fullName=function()return 'P'end},{__index=Person});p:sparkEvent(1,'physicalRepairObserved',{sequence=1,artifact='X',paid={stone=1},before={stone=2},after={stone=1},bodyEpoch=1,controlEpoch=2});p:sparkEvent(2,'physicalEatingObserved',{sequence=2,item='food'});p:sparkEvent(3,'physicalPersonToolObserved',{sequence=3,peer='Q'});local board=(function()\n'''+translate(B)+'''\nend)();local e=board.snapshot(p,3,{}).personalEvents;assert(#e==3 and e[1].data.paid.stone==1 and e[1].hostRun=='R' and e[2].data.item=='food' and e[3].data.peer=='Q')''')
def gift(**d):return ev('physicalPersonToolObserved',dict(sequence=1,artifact='X',toolType='stone',peer='B',method='direct_gift',direction='give',carriedBefore=1,carriedAfter=0,pairedDelta=1,paymentFood=0,**d))
def meal(**d):
 v=dict(sequence=2,item='food',source='carried',amount=1,inputBefore=3,inputAfter=2,hungerBefore=.4,hungerAfter=1,energyBefore=.8,energyAfter=1);v.update(d);return ev('physicalEatingObserved',v)
def repair(**d):
 v=dict(sequence=3,artifact='X',toolType='stone',component=1,incarnation='bench',paid={'stone':1},before={'stone':3},after={'stone':2},durabilityBefore=5,durabilityAfter=100,maxDurability=100,repairsBefore=1,repairsAfter=2,energyBefore=.8,energyAfter=.775);v.update(d);return ev('physicalRepairObserved',v)
class Projection(unittest.TestCase):
 def test_three_stages(self):self.assertEqual([x['stage'] for x in measured_life_events(obs(gift(),meal(),repair()))],['paid_repair','food_consumption','person_tool_transfer'])
 def test_duplicate_and_conflicting_event(self):
  a=meal();b=meal(inputAfter=1);self.assertEqual(len(measured_life_events(obs(a,a))),1);self.assertEqual(measured_life_events(obs(a,b)),[])
 def test_invalid_gift(self):
  for key,value in [('paymentFood',1),('pairedDelta',0),('carriedBefore',True),('peer','actor')]:
   g=gift();g['data'][key]=value;self.assertEqual(measured_life_events(obs(g)),[],key)
 def test_invalid_repair(self):
  for changes in [dict(after={'stone':1}),dict(durabilityAfter=99),dict(energyAfter=.7),dict(repairsAfter=1)]:self.assertEqual(measured_life_events(obs(repair(**changes))),[])
 def test_invalid_eating_and_shared_formula(self):
  self.assertEqual(measured_life_events(obs(meal(hungerAfter=.9))),[]);self.assertEqual(measured_life_events(obs(meal(inputAfter=3))),[]);self.assertEqual(measured_life_events(obs(meal(source='shared_stock'))),[]);self.assertEqual(measured_life_events(obs(meal(source='shared_stock',hungerAfter=.75,energyAfter=.88)))[0]['stage'],'food_consumption')
 def test_historical_scope(self):
  a=meal();a['hostRun']='e'*32;self.assertEqual(measured_life_events(obs(a)),[]);a['hostBranch']='d'*32;self.assertEqual(measured_life_events(obs(a))[0]['scopeStatus'],'other_run_historical')
 def test_fake_backend_context_and_guidance(self):
  import model_bridge as bridge
  from test252 import Fake
  p=bridge.validate('action',obs(gift(),meal(),repair()));f=Fake()
  with tempfile.TemporaryDirectory() as d:bridge.ResidentMind(d,p).infer('action',p,f)
  messages=f.calls[0][0];ctx=json.loads(messages[-1]['content'])['derivedEvidence'];self.assertEqual(len(ctx['measuredLifeEvents']),3);self.assertIn('Choose freely',messages[0]['content'])
if __name__=='__main__':unittest.main(verbosity=2)
