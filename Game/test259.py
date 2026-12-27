import json,tempfile,unittest
from pathlib import Path
from lua_test_harness import run,extract,translate
from test253 import trans
from test258 import PRE,MINE,ev,obs,mine
from test255 import OBS_STUB,OBS
from test255h import output
from project_reasoning import comparable_mining,measured_use,measured_pile_tools,physical_observations
P=Path(__file__).parent;R=P/'Complete_Embedded_Source';W=(R/'ServerScriptService/HeelKawnWorld.luau').read_text();B=(R/'ServerStorage/HeelKawn/CreatorBoard.luau').read_text();S=(R/'ServerStorage/HeelKawn/Person.luau').read_text()
MINE_FIX='''p.freeFor=function()return 10 end;p.addItem=function(self,k,n)self.inventory[k]=self.inventory[k]+n;return n end;Survival.wearArtifact=function(_,t)t.durability=t.durability-1 end;Survival.workbenchPurposeMine=function()end;Survival.toolStudyObserve=function()end;Survival.miningInitiativeObserve=function()end;local node={Name='rock',Stone={Value=10}};local tool={id='x',type='woodPickaxe',durability=5};'''
COOK=extract(W,'function Survival.recordCookingMeasurement','function Survival.mealDesires')
COOK_FIX='''local c={id=1,incarnation='abc',type='hearth',progress=1,position={}};p.humanoid={Health=100};p.model.PrimaryPart={Position=setmetatable({Y=4},{__sub=function()return {Magnitude=1}end})};p.inventory={wood=3,berries=2,food=0};Construction={validIncarnation=function(v)return v=='abc'end,floorAt=function()return nil end,getComponentType=function()return nil end};Survival.stockQuantity=function(n)return type(n)=='number' and n>=0 and n%1==0 end;Survival.workStation=function()return c end;Survival.craftStack=function(p,item,cost)for k,n in pairs(cost)do if p.inventory[k]<n then return false,'short'end end;for k,n in pairs(cost)do p.inventory[k]=p.inventory[k]-n end;p.inventory.food=p.inventory.food+1;return true end;p.sparkState=function()return {}end;p.fullName=function()return 'A'end;Survival.recordFacilityUse=function()end;LandWorks={record=function()end};'''
PILE=trans(extract(W,'function Survival.pileToolCounts','function Survival.salvageInventory'))+trans(extract(W,'function Survival.pickup(person,id)','function Survival.give(person,target'))
PILE_FIX='''p.inventory.tools={{id='T',type='woodPickaxe',durability=5}};local vec=setmetatable({X=0,Y=0,Z=0},{__sub=function()return {Magnitude=0}end});p.model.PrimaryPart={Position=vec};p.fullName=function()return 'A'end;Survival.piles={};Survival.nextPile=1;Survival.stockQuantity=function(n)return type(n)=='number' and n>=0 and n%1==0 end;Survival.payload=function()local t=p.inventory.tools[1];if not t then return nil,'missing'end;return {item='tool:woodPickaxe',artifact=t,amount=1,durability=t.durability},1 end;Survival.takePayload=function(_,_,i)table.remove(p.inventory.tools,i)end;Survival.ensurePileVisual=function(r)r.part={Parent=true,Position=vec,Destroy=function()end,SetAttribute=function()end};return true end;Survival.acceptPayload=function(person,r)table.insert(person.inventory.tools,r.artifact);return 1 end;Survival.bodyRadius=function()return 1 end;groundPos=function()return vec end;Construction={facilityStanding=function()return true end};LandWorks={reach=12,ray=function()return {Instance=Survival.piles[1].part}end,record=function()end};'''
class Host(unittest.TestCase):
 def test_hand_and_tool_actual_commits(self):
  run(PRE+MINE+MINE_FIX+'''assert(Survival.commitNodeMine(p,node,nil,0,1)==1);assert(Survival.commitNodeMine(p,node,tool,.05,1)==2);local h,t=events[1].data,events[2].data;assert(h.mode=='hand' and h.artifact==nil and h.energyBefore==h.energyAfter and h.stockAfter==9);assert(t.mode=='tool' and t.nodeIncarnation==h.nodeIncarnation and t.capacityBefore==10 and t.stockAfter==7 and t.durabilityAfter==4);assert(p.inventory.stone==4)''')
 def test_same_name_different_node(self):
  run(PRE+MINE+MINE_FIX+'''local n={Name='rock',Stone={Value=10}};Survival.commitNodeMine(p,node,nil,0,1);Survival.commitNodeMine(p,n,tool,.05,1);assert(events[1].data.nodeIncarnation~=events[2].data.nodeIncarnation)''')
 def test_rejected_commit_and_partial_capacity(self):
  run(PRE+MINE+MINE_FIX+'''p.freeFor=function()return 1 end;assert(Survival.commitNodeMine(p,node,tool,.05,1)==1 and events[1].data.capacityBefore==1);p.addItem=function()return 0 end;assert(Survival.commitNodeMine(p,node,nil,0,1)==0 and #events==1 and node.Stone.Value==9)''')
 def test_cook_commit_and_refusal(self):
  run(PRE+COOK+COOK_FIX+'''assert(Survival.cookMeal(p,1));local d=events[1].data;assert(d.before.wood==3 and d.after.wood==2 and d.after.berries==1 and d.after.food==1 and math.abs(d.energyBefore-d.energyAfter-.025)<1e-8);p.inventory.wood=0;assert(not Survival.cookMeal(p,1));assert(#events==1 and p.inventory.food==1)''')
 def test_cook_bad_delta_abstains(self):
  run(PRE+COOK+COOK_FIX+'''Survival.recordCookingMeasurement(p,c,false,{wood=4,berries=3,food=0},.525);assert(#events==0)''')
 def test_tool_drop_pickup_actual_functions(self):
  run(PRE+PILE+PILE_FIX+'''assert(Survival.drop(p,'tool:woodPickaxe',1,'T'));assert(#p.inventory.tools==0 and Survival.piles[1].amount==1);assert(events[1].data.direction=='drop' and events[1].data.carriedAfter==0);simTick=11;assert(Survival.pickup(p,1));assert(#p.inventory.tools==1 and #Survival.piles==0 and p.inventory.tools[1].id=='T');assert(events[2].data.direction=='pickup' and events[2].data.pileAfter==0 and events[2].data.artifact=='T')''')
 def test_tool_pickup_refusal_and_scope(self):
  run(PRE+PILE+PILE_FIX+'''assert(Survival.drop(p,'tool:woodPickaxe',1,'T'));local r=Survival.piles[1];Survival.acceptPayload=function()return 0 end;assert(not Survival.pickup(p,1) and #events==1 and r.amount==1);local b=Survival.capturePileTool(p,r);p.controlEpoch=9;r.amount=0;p.inventory.tools={r.artifact};Survival.recordPileTool(p,r,b,'pickup',1);assert(#events==1)''')
 def test_paid_output_provenance(self):
  run(OBS_STUB+OBS+'''components[1]={id=1,type='workbench',incarnation='inc',progress=1};local t={id='new',type='hafted',lastWorkshop=1,created=simTick,creatorKey='A'};p.bodyEpoch=2;p.controlEpoch=4;p.inventory.tools={t};p.inventory.wood=0;assert(Survival.recordPhysicalBenchOutput(p,1,'inc',t,{wood=4},{wood=4},{}));local d=events[1].data;assert(d.bodyEpoch==2 and d.controlEpoch==4 and d.artifactCreator=='A' and d.artifactCreated==simTick)''')
 def test_board_retains_opposite_sample(self):
  run('local B=(function()\n'+translate(B)+'\nend)()\n'+'''local e={};local function sample(mode,tick)return {tick=tick,kind='physicalMiningObserved',hostRun='R',hostBranch='B',data={mode=mode,nodeIncarnation='n',multiplier=1,pack='none',bodyEpoch=2,controlEpoch=3}}end;e[1]=sample('hand',1);for i=2,10 do e[i]={tick=i,kind='physicalBedRestObserved',data={}}end;e[11]=sample('tool',11);local p={identityKey='A',fullName=function()return 'A'end,spark={events=e}};local a=B.snapshot(p,11,{}).personalEvents;assert(#a==8 and a[1].tick==1 and a[8].tick==11)''')
 def test_scope_stamps_new_kinds(self):
  f=extract(S,'function Person:sparkState()','function Person:sparkObserve');run('local Person={hostObservationScope=function()return {run="R",branch="B"}end};'+f+'''local p=setmetatable({},{__index=Person});p:sparkEvent(1,'physicalCookingObserved',{});p:sparkEvent(2,'physicalPileToolObserved',{});assert(p.spark.events[1].hostRun=='R' and p.spark.events[2].hostBranch=='B')''')
def sample(mode='hand',tick=5,**changes):
 d=dict(source='rock',nodeIncarnation='node:1',pack='none',multiplier=1,capacityBefore=10,mode=mode,amount=1 if mode=='hand' else 2,carriedBefore=0,stockBefore=10,energyBefore=.8,energyAfter=.8 if mode=='hand' else .75)
 d.update(carriedAfter=d['amount'],stockAfter=10-d['amount'])
 if mode=='tool':d.update(artifact='X',toolType='woodPickaxe',durabilityBefore=5,durabilityAfter=4)
 d.update(changes);e=ev('physicalMiningObserved',d);e['tick']=tick;return e
def cook(**changes):
 d=dict(component=1,incarnation='abc',kitchen=False,before={'wood':3,'berries':2,'food':0},after={'wood':2,'berries':1,'food':1},energyBefore=.8,energyAfter=.775);d.update(changes);return ev('physicalCookingObserved',d)
def pile(**changes):
 d=dict(pile=1,item='tool:woodPickaxe',artifact='X',direction='drop',amount=1,carriedBefore=1,carriedAfter=0,pileBefore=0,pileAfter=1);d.update(changes);return ev('physicalPileToolObserved',d)
class Projection(unittest.TestCase):
 def test_comparable_yield_separate_energy(self):
  r=comparable_mining(obs(sample(),sample('tool',9)))[0];self.assertEqual((r['handAmount'],r['toolAmount'],r['yieldDifference'],r['toolDurabilitySpent']),(1,2,1,1));self.assertAlmostEqual(r['toolCommitEnergySpent'],.05);self.assertEqual(r['workbenchLink'],'unverified')
 def test_reject_different_node_pack_epoch_or_run(self):
  for key,value in [('nodeIncarnation','node:2'),('pack','miner'),('controlEpoch',2),('bodyEpoch',2)]:
   t=sample('tool');t['data'][key]=value;self.assertEqual(comparable_mining(obs(sample(),t)),[],key)
  t=sample('tool');t['hostRun']='e'*32;t['hostBranch']='d'*32;self.assertEqual(comparable_mining(obs(sample(),t)),[])
 def test_capacity_and_stock_and_energy_not_comparable(self):
  for changes in [dict(capacityBefore=2),dict(stockBefore=2,stockAfter=0),dict(energyBefore=.4,energyAfter=.35)]:self.assertEqual(comparable_mining(obs(sample(),sample('tool',9,**changes))),[])
 def test_invalid_hand_and_yield(self):
  for changes in [dict(artifact='X'),dict(energyAfter=.7),dict(amount=2,carriedAfter=2,stockAfter=8),dict(multiplier=True)]:self.assertEqual(measured_use(obs(sample(**changes))),[])
 def test_conflict_and_dedup(self):
  h=sample();t=sample('tool',9);self.assertEqual(len(comparable_mining(obs(h,h,t,t))),1);other=sample('tool',9,artifact='Y');self.assertEqual(comparable_mining(obs(h,t,other)),[])
 def test_cook_arithmetic_and_not_nutrition(self):
  r=measured_use(obs(cook()))[0];self.assertEqual(r['nutritionEffect'],'unknown_not_consumed');self.assertEqual(r['produced'],{'food':1});self.assertEqual(measured_use(obs(cook(after={'wood':3,'berries':1,'food':1}))),[])
 def test_pile_arithmetic_and_conflict(self):
  a=pile();self.assertEqual(measured_pile_tools(obs(a,a))[0]['direction'],'drop');self.assertEqual(measured_pile_tools(obs(pile(pileAfter=2))),[]);self.assertEqual(measured_pile_tools(obs(a,pile(artifact='Y'))),[])
 def test_bench_provenance_fences(self):
  e=output(tick=7);e['data'].update(artifactsBefore=[],artifactsAfter=['tool1'],artifactCreator='actor',artifactCreated=7,bodyEpoch=0,controlEpoch=0);r=physical_observations(obs(e))[0];self.assertEqual(r['custodyContinuity'],'unknown');e['data']['artifactCreator']='someone else';self.assertEqual(physical_observations(obs(e)),[])
 def test_bridge_live_model_context(self):
  import model_bridge as b
  from test252 import Fake
  p=b.validate('action',obs(sample(),sample('tool',9),cook(),pile()));f=Fake()
  with tempfile.TemporaryDirectory() as d:b.ResidentMind(d,p).infer('action',p,f)
  ctx=json.loads(f.calls[0][0][-1]['content'])['derivedEvidence'];self.assertEqual(ctx['comparableMining'][0]['yieldDifference'],1);self.assertEqual(ctx['measuredPileTools'][0]['artifact'],'X');self.assertIn('meal_preparation',{r['stage'] for r in ctx['measuredUse']})
if __name__=='__main__':unittest.main(verbosity=2)
