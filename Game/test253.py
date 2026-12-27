import unittest,re,json,tempfile
from pathlib import Path
from lua_test_harness import run,extract
import model_bridge as b
from test252 import Fake,packet
P=Path(__file__).parent
W=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
U=(P/'CreatorBoardUI.luau').read_text()
def part(a,z):return extract(W,a,z)
def trans(s):
 return re.sub(r'([A-Za-z_]\w*(?:\.\w+|\[[^\]\n]+\])*)\s*([+-])=\s*',lambda m:m[1]+' = '+m[1]+' '+m[2]+' ',s)
PRE='''Survival={chestSlots=24};Person={isStackItem=function(k)return k=='wood' or k=='fiber' or k=='food' end};table.clone=function(t)local r={};for k,v in pairs(t)do r[k]=v end;return r end
'''
MERGE=trans(part('function Survival.chestStackLimit','function Survival.chestDepositPolicy'))
MEM=trans(part('function Survival.personalChestMemories','HKDiag.creatorBoard.storedProvider'))
FETCH=trans(part('function Survival.fetchPersonalConstruction','function Survival.fetchConstructionBundle'))
MEMSTUB='''
simTick=100
local vec={};vec.__sub=function(a,b)return {Magnitude=math.abs(a.x-b.x)}end
local function pos(x)return setmetatable({x=x},vec)end
local c1={id=1,incarnation='a',progress=1,position=pos(3),owner='P'}
local c2={id=2,incarnation='b',progress=1,position=pos(4),owner='P'}
local c3={id=3,incarnation='c',progress=1,position=pos(5),owner='Q'}
local c4={id=4,incarnation='d',progress=1,position=pos(6),owner='P',group=true}
local c5={id=5,incarnation='e',progress=1,position=pos(70),owner='P'}
Construction={getComponent=function(id)return ({c1,c2,c3,c4,c5})[id]end}
Survival.chestScope=function(c,token)return c and c.incarnation==token end
Survival.domesticChestOwner=function(p,c)return c.progress>=1 and c.owner==p.id end
Survival.chestGroup=function(c)return c.group,nil end
Survival.facilityDeferred=function(p,c)return c.deferred end
Survival.stockQuantity=function(n)return type(n)=='number' and n>=0 and n%1==0 end
local p={id='P',model={PrimaryPart={Position=pos(0)}},spark={chestFood={['1']={id=1,incarnation='a',materials={wood=7}},['2']={id=2,incarnation='b',materials={wood=3}},['3']={id=3,incarnation='c',materials={wood=100}},['4']={id=4,incarnation='d',materials={wood=100}},['5']={id=5,incarnation='e',materials={wood=100}}}},inventory={wood=3},freeFor=function()return 10 end,sparkEvent=function()end}
'''
class Chest(unittest.TestCase):
 def test_doubled_limit_and_slot_count(self):
  self.assertIn('Survival.chestSlots=24',W);run(PRE+MERGE+"local p={stackLimit=function(_,k)return k=='wood' and 10 or nil end};assert(Survival.chestStackLimit(p,'wood')==20);assert(Survival.chestStackLimit(p,'tool:stone')==nil)")
 def test_plan_merge_and_remainder_conserved(self):
  run(PRE+MERGE+"local a={item='wood',amount=15,reservationIdentity='P'};local b={item='wood',amount=2,reservationIdentity='Q'};local box={rows={a,b}};local m,r=Survival.chestDepositPlan(box,{item='wood',amount=12,reservationIdentity='P'},20);assert(#m==1 and m[1].row==a and m[1].amount==5 and r==7 and a.amount==15 and b.amount==2)")
 def test_full_chest_merge_and_refusal_without_mutation(self):
  run(PRE+MERGE+"local a={item='wood',amount=19,reservationIdentity='P'};local box={rows={a}};for i=2,24 do box.rows[i]={item='wood',amount=20,reservationIdentity='P'} end;local m,r=Survival.chestDepositPlan(box,{item='wood',amount=1,reservationIdentity='P'},20);assert(#m==1 and r==0);assert(not Survival.chestDepositPlan(box,{item='wood',amount=2,reservationIdentity='P'},20));assert(a.amount==19 and #box.rows==24)")
 def test_scope_and_artifact_never_merged(self):
  run(PRE+MERGE+"local a={item='wood',sharedGroup='A',sharedContributor='P',sharedIncarnation='x'};local b=table.clone(a);b.sharedContributor='Q';assert(not Survival.chestMergeCompatible(a,b));b=table.clone(a);b.sharedIncarnation='y';assert(not Survival.chestMergeCompatible(a,b));b=table.clone(a);b.artifact={id='x'};assert(not Survival.chestMergeCompatible(a,b));assert(not Survival.chestMergeCompatible({item='tool:stone'},{item='tool:stone'}))")
 def test_actual_transfer_conserves_and_rejects_stale(self):
  transfer=trans(part('function Survival.chestTransfer','function Survival.enqueueWildlife'))
  payload=trans(part('function Survival.payload','function Survival.acceptPayload'))
  run(PRE+MERGE+payload+part('function Survival.unpaidFurnitureCost','function Survival.deliveryReserve')+transfer+'''local c={id=1,incarnation='a'};local box={revision=0,rows={{item='wood',amount=15,reservedBy='p',reservationIdentity='P'}}};local p={inventory={wood=12},stackLimit=function()return 10 end,fullName=function()return 'P'end};Survival.stockQuantity=function(n)return type(n)=="number" and n>=0 and n%1==0 end;Survival.validItem=function(k)return k=='wood'end;Survival.chestAccess=function()return box,c end;Survival.chestDepositPolicy=function()return 'personal'end;Survival.cwKey=function()return 'P'end;Survival.personKey=function()return 'p'end;Survival.domesticChestOwner=function()return true end;Survival.chestRowAllowed=function()return true end;Survival.count=function()end;Survival.observeChestFood=function()end;Survival.sendChest=function()end;Survival.acceptPayload=function(p,q)local n=math.min(q.amount,3);p.inventory.wood=p.inventory.wood+n;return n end
assert(Survival.chestTransfer(p,1,'deposit','wood',12,nil,true));assert(p.inventory.wood==0 and #box.rows==2 and box.rows[1].amount==20 and box.rows[2].amount==7 and box.revision==1);assert(not Survival.chestTransfer(p,1,'withdraw','wood',0,1,nil,2));assert(p.inventory.wood==0 and box.rows[1].amount==20);assert(Survival.chestTransfer(p,1,'withdraw','wood',1,1,nil,2));assert(p.inventory.wood==2 and box.rows[1].amount==18 and box.rows[2].amount==7 and box.revision==2);assert(p.inventory.wood+box.rows[1].amount+box.rows[2].amount==27)''')
 def test_owned_memory_revalidated(self):
  run(PRE+MEMSTUB+MEM+"assert(Survival.personalStoredEvidence(p).wood==10);c2.incarnation='replaced';assert(Survival.personalStoredEvidence(p).wood==7);p.spark.chestFood['1'].retryAfter=101;assert(Survival.personalStoredEvidence(p).wood==nil)")
 def test_fetch_keeps_task_and_does_not_transfer_remotely(self):
  run(PRE+MEMSTUB+MEM+FETCH+'''Person.Reason={sortedKeys=function()return {'wood'}end};local t={type='furnish',kind='workbench'};p.task=t;local near=false;local calls=0;local box={revision=5,rows={{item='wood',amount=7}}};Survival.routeStop=function()end;Survival.approachFacility=function()return near end;Survival.chestAccess=function()assert(near);return box end;Survival.observeChestFood=function()end;Survival.chestRowAllowed=function()return true end;Survival.count=function()end;Survival.chestTransfer=function(_,id,direction,item,rev,row,_,need)assert(id==1 and direction=='withdraw' and item=='wood' and rev==5 and row==1 and need==1);p.inventory.wood=p.inventory.wood+need;box.rows[1].amount=box.rows[1].amount-need;calls=calls+1;return true end
assert(Survival.fetchPersonalConstruction(p,t,{wood=4})=='travelling' and calls==0 and p.inventory.wood==3);near=true;assert(Survival.fetchPersonalConstruction(p,t,{wood=4})=='travelling' and calls==1 and p.inventory.wood==4 and box.rows[1].amount==6 and p.task==t)''')
 def test_fetch_rechecks_owner(self):
  run(PRE+MEMSTUB+MEM+FETCH+'''Person.Reason={sortedKeys=function()return {'wood'}end};local t={type='furnish',personalMaterialChest={id=1,incarnation='a'}};p.task=t;c1.owner='Q';Survival.routeStop=function()end;Survival.approachFacility=function()error('must not approach')end;assert(Survival.fetchPersonalConstruction(p,t,{wood=4})==nil and not t.personalMaterialChest)''')
 def test_native_wiring_and_copy(self):
  self.assertIn('Survival.fetchPersonalConstruction(p,t,cost)',W);self.assertIn('HKDiag.creatorBoard.storedProvider=Survival.personalStoredEvidence',W);self.assertIn('copyBody:CaptureFocus()',U);self.assertIn('copyBody.SelectionStart=1',U);self.assertIn('copyBody.TextEditable=true',U);run(trans(U),False)
 def test_bridge_separate_carried_and_storage(self):
  q=packet();q['storedInventory']={'wood':2};q=b.validate('action',q);f=Fake()
  with tempfile.TemporaryDirectory() as d:b.ResidentMind(d,q).infer('action',q,f)
  ctx=json.loads(f.calls[0][0][-1]['content']);r=ctx['derivedEvidence']['affordability']['bed'];self.assertEqual(r['status'],'insufficient_carried');self.assertEqual(r['materials']['wood']['rememberedPersonalChest'],2);self.assertEqual(r['materials']['wood']['shortAfterRememberedStorage'],0)
 def test_invalid_stored_or_empty_serialization(self):
  for v in ({'wood':-1},{'wood':1.5},['wood']):
   q=packet();q['storedInventory']=v
   with self.assertRaises(ValueError):b.validate('action',q)
  q=packet();q['storedInventory']=[];self.assertEqual(b.validate('action',q)['storedInventory'],{})
if __name__=='__main__':unittest.main(verbosity=2)
