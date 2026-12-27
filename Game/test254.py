import unittest,copy,hashlib,json,zipfile
from pathlib import Path
from lua_test_harness import run,extract
from test253 import PRE,trans
from test253f import typed,packet
from project_reasoning import validate_project,typed_projection,transfer_evidence
P=Path(__file__).resolve().parent
W=(P/'host_candidate/HeelKawnWorld.luau').read_text()
B=(P/'host_candidate/CreatorBoard.luau').read_text()
FITS=extract(W,'function Survival.domesticFurnishingFits','function Survival.placeFurnishing')
BUDGET=extract(W,'function Survival.projectBudgetEvidence','HKDiag.creatorBoard.projectEvidenceProvider')
STORE=trans(extract(W,'function Survival.storageJourneyDeadline','function Survival.forestryPlan'))
STORAGE_STUB='''
simTick=100
local c={id=1,incarnation='a',progress=1}
local box={revision=5,rows={{item='wood',amount=1}}}
local events={};local near=true;local allowed=true;local owned=true;local attempts=0
local p={inventory={wood=3},spark={},taskStart=99,sparkState=function(self)return self.spark end,freeFor=function()return 1 end,slotsUsed=function()return 1 end,slotCapacity=function()return 4 end,sparkEvent=function(self,t,k,d)events[#events+1]={kind=k,data=d}end}
local t={type='personalStorage',componentId=1,componentIncarnation='a',supplyReserve=true,direction='withdraw',item='wood',targetQuantity=4,intentProjectId=7,genesisProposal={id='p'}};p.task=t
Construction={getComponent=function()return c end}
Survival={cwMember=function()return nil end,chestScope=function(_,inc)return inc=='a'end,domesticChestOwner=function()return owned end,groupChest=function()return false end,approachFacility=function()return near end,chestAccess=function()assert(near);return box end,observeChestFood=function()end,chestRowAllowed=function()return allowed end,personKey=function()return 'P'end,routeStop=function()end,count=function()end,abilityResolved=function()end,deferReserveFood=function()end}
Survival.chestTransfer=function(_,id,dir,item,rev,row,_,limit)
 attempts=attempts+1;assert(id==1 and dir=='withdraw' and item=='wood' and rev==box.revision and limit==1)
 local r=box.rows[row];p.inventory.wood=p.inventory.wood+1;r.amount=r.amount-1;table.remove(box.rows,row);box.revision=box.revision+1;return true
end
'''
FIT_STUB='''
local home={x=0,z=0,hx=5,hz=5};local p={homeSite=home};local t={domesticFacility=true,domesticSite=home,kind='chest'};local floor=true;local cover=true
Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z}end};Survival={homeAssessmentSame=function(a,b)return a==b end}
Construction={getComponentType=function()return {size={X=4,Y=2,Z=2}}end,floorAt=function(v,y)assert(v.Y==y);if type(floor)=='function' then return floor(v) end;return floor end,getOverheadCover=function(v,y)if type(cover)=='function' then return cover(v) end;return cover end}
'''
class Host(unittest.TestCase):
 def test_exact_ordinary_storage_receipt(self):
  run(STORAGE_STUB+STORE+'''Survival.personalStorage(p,t);assert(p.inventory.wood==4 and #box.rows==0 and p.task==nil and attempts==1);local r=events[1];assert(r.kind=='projectMaterialReceipt' and r.data.projectId==7 and r.data.proposal=='p' and r.data.beforeCarried==3 and r.data.afterCarried==4 and r.data.beforeStored==1 and r.data.afterStored==0 and r.data.requested==1 and r.data.revisionBefore==5 and r.data.revisionAfter==6)''')
 def test_no_remote_receipt(self):
  run(STORAGE_STUB+STORE+'''near=false;Survival.personalStorage(p,t);assert(p.task==t and attempts==0 and #events==0 and p.inventory.wood==3)''')
 def test_refused_owner_or_row_no_receipt(self):
  run(STORAGE_STUB+STORE+'''allowed=false;Survival.personalStorage(p,t);assert(attempts==0 and #events==0 and p.inventory.wood==3);p.task=t;owned=false;Survival.personalStorage(p,t);assert(attempts==0 and #events==0 and p.task==nil)''')
 def test_heuristic_no_fake_exact_receipt(self):
  run(STORAGE_STUB+STORE+'''t.genesisProposal=nil;Survival.personalStorage(p,t);assert(attempts==1 and events[1].kind=='storageUsed' and #events==1)''')
 def test_acquisition_project_budget(self):
  run(PRE+'''Survival={stockQuantity=function(n)return type(n)=='number' and n>=0 and n%1==0 end,personalChestMemories=function()return {}end,prefabHasKit=function()return false end};HKDiag={genesis={session=function()return 'run'end}};Construction={getComponentType=function()return {cost={wood=4}}end};local p={identityKey='actor',freeFor=function()return 1 end,spark={projects={workbench={id=7,status='active'}}},furnishGoal={kind='workbench',projectId=7},task={type='chop',intentProjectKind='workbench',intentProjectId=7}};'''+BUDGET+'''local x=Survival.projectBudgetEvidence(p,10);assert(x.project=='7' and x.remainingCost.wood==4 and x.freeUnits.wood==1);p.task.type='personalStorage';p.task.supplyReserve=true;p.task.direction='withdraw';assert(Survival.projectBudgetEvidence(p,10).remainingCost.wood==4);p.task.direction='deposit';assert(not Survival.projectBudgetEvidence(p,10));p.task.direction='withdraw';p.furnishGoal.componentId=1;assert(not Survival.projectBudgetEvidence(p,10));p.furnishGoal.componentId=nil;p.furnishGoal.projectId=8;assert(not Survival.projectBudgetEvidence(p,10))''')
 def test_residential_footprint_bounds_and_rotation(self):
  run(FIT_STUB+FITS+'''assert(Survival.domesticFurnishingFits(p,t,Vector3.new(0,2,0),0));assert(not Survival.domesticFurnishingFits(p,t,Vector3.new(3.1,2,0),0));assert(Survival.domesticFurnishingFits(p,t,Vector3.new(3.1,2,0),90));assert(not Survival.domesticFurnishingFits(p,t,Vector3.new(0,2,3.1),90))''')
 def test_residential_support_cover_and_changed_home(self):
  run(FIT_STUB+FITS+'''local pos=Vector3.new(0,2,0);floor=function(v)return v.X<0 end;assert(not Survival.domesticFurnishingFits(p,t,pos,0));floor=true;cover=function(v)return v.Z<0 end;assert(not Survival.domesticFurnishingFits(p,t,pos,0));cover=true;p.homeSite={};assert(not Survival.domesticFurnishingFits(p,t,pos,0));t.domesticFacility=false;assert(Survival.domesticFurnishingFits(p,t,pos,0))''')
 def test_domestic_native_path_and_storage_link(self):
  self.assertIn('and Survival.domesticFurnishingFits(person,t,pos,rot) then',W)
  self.assertIn('if not Survival.domesticFurnishingFits(person,t,t.site,t.rotation or 0) then',W)
  self.assertIn('person.task=storageTask.intentKind and Survival.taskFromDesire(person,storageTask) or storageTask',W)
  # Build identity is verified separately by the release manifest; this test checks domestic wiring.
 def test_snapshot_keeps_two_older_receipts_and_recent_order(self):
  run('local B=(function()\n'+trans(B)+'\nend)();local events={};for i=1,12 do events[i]={tick=i,kind=(i<=4 or i==10) and "projectMaterialReceipt" or "ordinary",data={n=i}} end;local p={identityKey="A",fullName=function()return "A" end,spark={events=events}};local r=B.snapshot(p,12,{}).personalEvents;assert(#r==8 and r[1].tick==3 and r[2].tick==4 and r[3].tick==7 and r[6].tick==10 and r[8].tick==12)')
class Bridge(unittest.TestCase):
 def test_empty_roblox_table_storage_normalized(self):
  p=packet();x=typed(p);x['storage']={};self.assertEqual(validate_project(p,x)['storage'],[]);self.assertIsNone(typed_projection(p,x)['budget']['wood']['remembered'])
  x['storage']={'fake':1}
  with self.assertRaises(ValueError):validate_project(p,x)
 def test_partial_row_not_false_completion(self):
  self.assertEqual(transfer_evidence({'carried':1,'stored':1},{'carried':2,'stored':0},3,3),{'status':'partial_transfer','units':1})
if __name__=='__main__':unittest.main(verbosity=2)
