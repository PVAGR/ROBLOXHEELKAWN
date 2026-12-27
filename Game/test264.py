import json,tempfile,unittest
from pathlib import Path
from lua_test_harness import run,extract
from test253 import trans,PRE,MEMSTUB,MEM,FETCH
import model_bridge as b
from test238 import packet
from test243 import result
P=Path(__file__).parent
W=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
B=(P/'Complete_Embedded_Source/ServerStorage/HeelKawn/CreatorBoard.luau').read_text()
def f(a,z):return trans(extract(W,a,z))
SURFACE=f('function LandWorks.writeObserved','function LandWorks.write(x')+f('Footpaths.surface = function','-- Sample actual ground travel')
CREDIT=f('function Footpaths.credit','function Footpaths.sample')
PATH='''Footpaths={cells={},traffic={},trafficCount=0};Config={FOOTPATH_CELL_SIZE=8,FOOTPATH_TRAFFIC_THRESHOLD=12,FOOTPATH_MAX_CELLS=400};simTick=100;world={};local V={};V.__index=V;function V.__add(a,b)return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end;function V.__sub(a,b)return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end;function V.__mul(a,b)return Vector3.new(a.X*b,a.Y*b,a.Z*b)end;Vector3={new=function(x,y,z)return setmetatable({X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z)},V)end};local mat='Grass';local occ=.73;local writes=0;local building=false;local steep=false;local route=true;Enum={Material={Ground='Ground',Grass='Grass',LeafyGrass='LeafyGrass'}};LandWorks={edits={},fills={},rainCells={},key=function(x,y,z)return x..','..y..','..z end,region=function(x,y,z)return {x=x,y=y,z=z}end,read=function()return mat,occ end};Workspace={Terrain={WriteVoxels=function(self,reg,res,m,o)assert(res==4 and o[1][1][1]==occ);mat=m[1][1][1];writes=writes+1 end}};Construction={hasComponentsNearXZ=function()return building end,directTravelClear=function()return route end};groundPos=function(x,z)return Vector3.new(x,steep and x or 10,z)end;Instance={new=function(kind)assert(kind=='Part');return {Destroy=function(self)self.Parent=nil end}end};Survival={count=function()end};'''
class Paths(unittest.TestCase):
 def test_grass_material_only_and_occupancy_preserved(self):
  run(PATH+SURFACE+'''local row=Footpaths.surface(0,0);assert(row.changed and row.original=='Grass' and mat=='Ground' and writes==1 and occ==.73);local second=Footpaths.surface(0,0);assert(not second.changed and writes==1)''')
 def test_no_water_rock_edited_fill_or_building(self):
  run(PATH+SURFACE+'''for _,v in ipairs({'Water','Rock','Sand'}) do mat=v;assert(not Footpaths.surface(0,0)) end;mat='Grass';building=true;assert(not Footpaths.surface(0,0));building=false;steep=true;assert(not Footpaths.surface(0,0));steep=false;LandWorks.edits['0,2,0']=true;assert(not Footpaths.surface(0,0));LandWorks.edits={};LandWorks.fills['0,2,0']=true;assert(not Footpaths.surface(0,0));assert(writes==0)''')
 def test_votes_select_narrow_route_and_invisible_marker(self):
  run(PATH+SURFACE+'''Footpaths.subTraffic={['0,0']={['0,0']=12,['1,0']=9,['1,1']=2}};local seen={};Footpaths.surface=function(x,z)seen[#seen+1]=x..','..z;return {x=x,y=2,z=z,changed=false}end;Footpaths.paint('0,0');assert(#seen==2 and seen[1]=='0,0' and seen[2]=='1,0');local p=Footpaths.cells['0,0'];assert(p.Transparency==1 and not p.CanCollide and not p.CanQuery and not p.CanTouch and p.Name=='FootpathCellMarker');assert(#Footpaths.paintInfo['0,0']==2)''')
 def test_cleanup_restores_only_unchanged_surface(self):
  run(PATH+SURFACE+'''Footpaths.paint('0,0');assert(mat=='Ground' and writes==1);Footpaths.erase('0,0');assert(mat=='Grass' and writes==2 and not Footpaths.cells['0,0']);Footpaths.paint('0,0');occ=.5;Footpaths.erase('0,0');assert(mat=='Ground' and writes==3)''')
 def test_ground_chord_has_subcell_direction_and_no_teleport(self):
  run(PATH+CREDIT+'''local a,b=Footpaths.segmentCells(Vector3.new(1,13,2),Vector3.new(7,13,2));assert(#a==1 and a[1]=='0,0' and b['0,0']['1,0']);assert(not Footpaths.segmentCells(Vector3.new(1,13,2),Vector3.new(30,13,2)));route=false;assert(not Footpaths.segmentCells(Vector3.new(1,13,2),Vector3.new(7,13,2)));route=true;building=true;assert(not Footpaths.segmentCells(Vector3.new(1,13,2),Vector3.new(7,13,2)))''')
 def test_traffic_threshold_and_failed_paint_cooldown(self):
  run(PATH+SURFACE+CREDIT+'''local tried=0;Footpaths.paint=function()tried=tried+1 end;for i=1,20 do Footpaths.credit('0,0',{['1,0']=true}) end;assert(tried==1 and Footpaths.traffic['0,0']==12);simTick=179;Footpaths.credit('0,0',{});assert(tried==1);simTick=180;Footpaths.credit('0,0',{});assert(tried==2)''')
 def test_no_visible_cylinder_and_save_compatible(self):
  self.assertNotIn('Enum.PartType.Cylinder',SURFACE);self.assertIn('Footpaths.paint(fp.cellX .. "," .. fp.cellZ,fp.voxels)',W);self.assertIn('voxels=voxels',W)
BASE='''Survival={};Person={Reason={sortedKeys=function(t)local r={};for k in pairs(t)do r[#r+1]=k end;table.sort(r);return r end,observeSupply=function()end}};table.clone=function(t)local r={};for k,v in pairs(t)do r[k]=v end;return r end;local counts={};Survival.count=function(k,n)counts[k]=(counts[k] or 0)+(n or 1)end;Survival.stockQuantity=function(n)return type(n)=='number' and n>=0 and n%1==0 end;local node={Position={X=1,Y=2,Z=3}};local pool={wood=2,stone=0};local contact=true;local recent=true;local attempts=0;local now=100;simTick=100;local t={};local p={inventory={wood=1,stone=0,fiber=0},task=t,freeFor=function(self,k)return 10-self.inventory[k]end,addItem=function(self,k,n)local a=math.min(n,self:freeFor(k));self.inventory[k]=self.inventory[k]+a;return a end};local events={};p.sparkEvent=function(self,tick,kind,data)events[#events+1]=data end;Survival.sharedFoodSource=function()return pool,node,'founding' end;Survival.sharedFoodContact=function()return contact end;Survival.resourceDeferred=function()return false end;Survival.believedSupply=function()return pool,recent and {tick=100} or nil end;Survival.resourceApproach=function()attempts=attempts+1;return false end;Survival.fetchPersonalConstruction=function()return nil end;Survival.routeStop=function()end;Survival.cwWithdraw=function()end;LandWorks={record=function()end};HKDiag={genesis={shadowCall=function()end}};'''
COLLECT=f('function Survival.collectProjectMaterials','local function playerDeliver')
BUNDLE=f('function Survival.availableConstructionSlice','function Survival.finishSharedFoodTask')
COM=f('function Survival.communalMaterialOption','function Survival.prerequisiteGather')
class Supplies(unittest.TestCase):
 def test_partial_stock_commit_conserves_and_does_not_claim_build_ready(self):
  run(BASE+COLLECT+BUNDLE+'''assert(Survival.fetchConstructionBundle(p,t,{wood=4,fiber=2})=='blocked');assert(p.inventory.wood==3 and pool.wood==0 and p.inventory.fiber==0 and counts.constructionPartialSupplyTrips==1);assert(Survival.fetchConstructionBundle(p,t,{wood=4,fiber=2})=='blocked' and p.inventory.wood==3);pool.wood=1;p.inventory.fiber=2;assert(Survival.fetchConstructionBundle(p,t,{wood=4,fiber=2})=='ready' and p.inventory.wood==4 and pool.wood==0)''')
 def test_fresh_empty_supply_not_repeated_or_remote(self):
  run(BASE+COLLECT+BUNDLE+'''contact=false;pool.wood=0;assert(Survival.fetchConstructionBundle(p,t,{wood=4})=='blocked' and attempts==0 and p.inventory.wood==1);recent=false;assert(Survival.fetchConstructionBundle(p,t,{wood=4})=='travelling' and attempts==1 and p.inventory.wood==1);pool.wood=6;recent=true;assert(Survival.fetchConstructionBundle(p,t,{wood=4})=='travelling' and attempts==2 and pool.wood==6)''')
 def test_partial_slice_invalid_does_not_mutate(self):
  run(BASE+COLLECT+BUNDLE+'''pool.fiber=-1;assert(not Survival.availableConstructionSlice(p,pool,{wood=4,fiber=2}));assert(p.inventory.wood==1 and pool.wood==2)''')
 def test_direct_shared_material_option_and_physical_commit(self):
  run(BASE+COLLECT+COM+'''local o=Survival.communalMaterialOption(p,'wood',4);assert(o and o.direction=='withdraw' and o.supplySettlement=='founding' and o.targetQuantity==4);contact=false;assert(not Survival.collectCommunalMaterial(p,o,pool,node,'founding') and p.inventory.wood==1 and pool.wood==2);contact=true;assert(not Survival.collectCommunalMaterial(p,o,pool,node,'different'));assert(Survival.collectCommunalMaterial(p,o,pool,node,'founding'));assert(p.inventory.wood==3 and pool.wood==0 and events[1].amount==2 and events[1].beforeStored==2 and events[1].afterStored==0);assert(not Survival.collectCommunalMaterial(p,o,pool,node,'founding'));assert(not Survival.communalMaterialOption(p,'fiber',3))''')
 def test_owned_chest_survey_bound_identity_stale_and_retry(self):
  run(PRE+MEMSTUB+f('function Survival.ownedChestSurvey','function Survival.personalChestMemories')+'''p.sparkState=function(self)return self.spark end;p.spark.storageId=5;p.spark.storageIncarnation='e';p.spark.chestFood['5']=nil;assert(Survival.ownedChestSurvey(p)==c5);p.spark.storageIncarnation='stale';assert(not Survival.ownedChestSurvey(p));p.spark.storageIncarnation='e';p.ownedChestSurveyRetry={id=5,incarnation='e',untilTick=140};assert(not Survival.ownedChestSurvey(p));simTick=141;assert(Survival.ownedChestSurvey(p)==c5);p.spark.chestFood['5']={incarnation='e',tick=140};assert(not Survival.ownedChestSurvey(p));simTick=260;assert(Survival.ownedChestSurvey(p)==c5);c5.owner='Q';assert(not Survival.ownedChestSurvey(p))''')
 def test_bound_far_chest_memory_only_not_unrelated(self):
  run(PRE+MEMSTUB+MEM+'''assert(Survival.personalStoredEvidence(p).wood==10);p.spark.storageId=5;p.spark.storageIncarnation='e';assert(Survival.personalStoredEvidence(p).wood==110);p.spark.storageIncarnation='old';assert(Survival.personalStoredEvidence(p).wood==10);assert(Survival.personalStoredEvidence(p,true).wood==110)''')
 def test_roof_reserve_not_stored_as_surplus(self):
  run(PRE+f('function Survival.surplus','-- Capacity is a belief')+'''Survival.deliveryReserve=function()return {wood=10}end;Survival.unpaidFurnitureCost=function()return nil end;Survival.chestStackLimit=function()return 20 end;local p={inventory={wood=10}};assert(not Survival.surplus(p));p.inventory.wood=12;local item,amount=Survival.surplus(p);assert(item=='wood' and amount==2)''')
 def test_mature_planted_memory_no_remote_yield_or_random_sapling(self):
  run('''simTick=600;Survival={resourceDeferred=function()return false end,count=function()end};local v={};v.__sub=function(a,b)return {Magnitude=math.abs(a.x-b.x)}end;local function pos(x)return setmetatable({x=x,X=x,Y=0,Z=0},v)end;local a={Name='PlantedTree1',Parent=true,Position=pos(70),Wood={Value=0}};a.FindFirstChild=function(self,k)return self[k]end;local p={model={GetPivot=function()return {Position=pos(0)}end},sparkKnown=function()return nil end,sparkState=function(self)return self.spark end,spark={forestry={trees={{id=1,expectedMatureTick=500}}}},sparkObserve=function()error('remote observation')end};'''+f('function SparkResource','local function nearestBush')+'''assert(SparkResource(p,{a},'wood','Wood',false,false)==a);p.spark.forestry.trees[1].expectedMatureTick=800;assert(not SparkResource(p,{a},'wood','Wood',false,false));p.spark.forestry.trees[1].expectedMatureTick=500;a.Position=pos(130);assert(not SparkResource(p,{a},'wood','Wood',false,false))''')
class Letters(unittest.TestCase):
 def test_validated_actual_observation_and_prompt(self):
  p=packet(tick=200);p['ownInventory']={'wood':1};p['storedInventory']={'wood':3};p['materialCosts']={'workbench':{'wood':4}};p['supplyMemory']={'observedTick':150,'wood':7,'stone':0,'food':5};requests=[]
  class Local(b.Backend):
   @classmethod
   def model_fingerprint(cls,model):return 'fixture-digest'
   @classmethod
   def call(cls,path,request,timeout):requests.append(request);return result('ADVICE materials\nDear Richard, I observed timber in communal storage.')[1]
  with tempfile.TemporaryDirectory() as d:
   p=b.validate('letter',p);r=b.ResidentMind(d,p).infer('letter',p,Local);self.assertEqual(r['adviceTopic'],'materials');prompt=json.loads(requests[0]['messages'][1]['content']);self.assertEqual(prompt['observation']['supplyMemory']['wood'],7);m=prompt['derivedEvidence']['affordability']['workbench']['materials']['wood'];self.assertEqual(m['communalAgeTicks'],50);self.assertEqual(m['shortAfterRememberedStorage'],0);self.assertIn('world-wide scarcity',requests[0]['messages'][0]['content'])
 def test_invalid_or_future_supply_rejected(self):
  p=packet(tick=20)
  for m in ({'observedTick':21,'wood':1,'stone':0,'food':0},{'observedTick':1,'wood':-1,'stone':0,'food':0},{'observedTick':1,'wood':True,'stone':0,'food':0}):
   p['supplyMemory']=m
   with self.assertRaises(ValueError):b.validate('letter',p)
 def test_shelter_next_step_cost_and_remembered_storage_in_board(self):
  run('local B=(function()\n'+trans(B)+'\nend)();'+"""B.storedProvider=function(p,all)assert(all);return {wood=9}end;local p={identityKey='A',fullName=function()return 'A' end,spark={projects={shelter={status='active',nextStep={kind='place',component='roof',cost={wood=10}}}}}};local r=B.snapshot(p,25,{});assert(r.materialCosts.shelter.wood==10 and r.materialCosts.shelter.stone==nil and r.projects.shelter.nextStep.component=='roof' and r.storedInventory.wood==9)""")
 def test_active_wiring(self):
  self.assertIn('supplyMemory=supply',B);self.assertIn('HKDiag.creatorBoard.supplyProvider=function',W);self.assertIn('Survival.collectCommunalMaterial(person,t,pool,node,id)',W);self.assertIn('Survival.communalMaterialOption(person,item,need)',W)
if __name__=='__main__':unittest.main(verbosity=2)
