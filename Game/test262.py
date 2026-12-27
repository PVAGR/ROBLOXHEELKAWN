"""Exercise actual modified planning, fetch and exact-option source excerpts."""
import unittest
from pathlib import Path
from lua_test_harness import run,extract
from test253 import PRE,MEMSTUB,MEM,FETCH
from test252 import PRE as BPRE
P=Path(__file__).parent
W=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
PLANS=extract(W,'function Survival.furnishingSupplyOption','function Survival.furnishingDesires')
STUB='''
local home={x=0,z=0,hx=12,hz=10}
local p={homeSite=home,model={PrimaryPart={Position={X=0,Z=0}}},inventory={wood=3},identityKey='P',spark={},sparkState=function(self)return self.spark end,freeFor=function(self,k)return k=='wood' and 7 or 0 end}
local pos=setmetatable({X=1,Z=1},{__sub=function()return {Magnitude=2}end})
local c={id=1,type='chest',incarnation='A',progress=.5,position=pos,payer='P'}
local rows={};local funds={wood=3};local gathered,search,withdraw,covered,group,conflict,blocked,authorized=nil,nil,nil,true,nil,false,false,true
local gatherCalls=0;local evaluations=0
Person.Reason={sortedKeys=function(t)local r={};for k in pairs(t)do r[#r+1]=k end;table.sort(r);return r end}
Construction={getComponent=function(id)return id==1 and c end,getNearXZ=function()return rows end,validIncarnation=function(i)return type(i)=='string' end,personalPlacement=function(p,c)return c.payer==p.identityKey end,getComponentType=function(kind)return {cost={wood=kind=='chest' and 4 or 5}} end}
ConstructionMind={evaluateSite=function()evaluations=evaluations+1;return {coverage=covered and 1 or 0,floor=1,walls=1,walkArea=200}end}
Survival.homeAssessmentNear=function()return true end;Survival.abilityRetry=function()return true end
Survival.chestScope=function(c,i)return c and c.type=='chest' and c.incarnation==i end;Survival.chestGroup=function()return group,conflict end
Survival.furnishingWorkAllowed=function()return authorized end;Survival.facilityDeferred=function()return blocked end
Survival.prefabHasKit=function()return false end;Survival.planFunds=function(p,k)return funds[k] or 0 end
Survival.reservePossessionPlan=function()return withdraw end
Survival.ownedChestSurvey=function()return nil end;Survival.communalMaterialOption=function()return nil end;Survival.communalSurveyOption=function()return nil end
Survival.prerequisiteGather=function(p,k)gatherCalls=gatherCalls+1;return gathered end
Survival.prerequisiteSearchOption=function()return search end
local function option()return Survival.domesticFacilityOption(p,'chest',{industriousness=.5},{})end
'''
class Residential(unittest.TestCase):
 def test_paid_remembered_chest_resumes_without_second_recipe(self):
  run(PRE+STUB+PLANS+'''p.spark.storageId=1;p.spark.storageIncarnation='A';covered=false;local d=option();assert(d.type=='furnish' and d.componentId==1 and d.componentIncarnation=='A' and d.intentKind=='chest' and d.domesticFacility and evaluations==0 and p.inventory.wood==3)''')
 def test_paid_complete_no_duplicate(self):
  run(PRE+STUB+PLANS+'''p.spark.storageId=1;p.spark.storageIncarnation='A';c.progress=1;assert(not option());assert(gatherCalls==0)''')
 def test_pending_in_house_and_deferred(self):
  run(PRE+STUB+PLANS+'''rows={c};assert(option().componentId==1);blocked=true;assert(not option());blocked=false;authorized=false;assert(not option())''')
 def test_wrong_owner_group_and_stale_id_not_resumed(self):
  run(PRE+STUB+PLANS+'''p.spark.storageId=1;p.spark.storageIncarnation='A';rows={c};c.payer='Q';assert(not option());c.payer='P';group={};assert(not option());group=nil;conflict=true;assert(not option());conflict=false;rows={};p.spark.storageIncarnation='old';assert(not option())''')
 def test_new_chest_missing_wood_gathers_or_searches(self):
  run(PRE+STUB+PLANS+'''gathered={type='chop'};local d=option();assert(d.type=='chop' and d.prerequisiteItem=='wood' and d.intentKind=='chest' and d.domesticSupply);gathered=nil;search={type='roam',seekResource='wood'};d=option();assert(d.type=='roam' and d.intentKind=='chest');withdraw={type='personalStorage',direction='withdraw',item='wood'};assert(option().type=='personalStorage');assert(p.inventory.wood==3)''')
 def test_funded_chest_and_unusable_home(self):
  run(PRE+STUB+PLANS+'''funds.wood=4;local d=option();assert(d.type=='furnish' and not d.componentId and d.domesticFacility);covered=false;assert(not option());assert(gatherCalls==0)''')
 def test_skip_unavailable_first_prerequisite(self):
  run(PRE+STUB+PLANS+'''gathered={type='chop'};local d=Survival.furnishingSupplyOption(p,{fiber=2,wood=4},'bed','rest',.5);assert(d.prerequisiteItem=='wood' and d.intentKind=='bed')''')
 def test_failed_chest_retries_other_rows_and_defers_empty(self):
  run(PRE+MEMSTUB+MEM+FETCH+'''Person.Reason={sortedKeys=function()return {'wood'}end};local t={type='furnish',kind='workbench'};p.task=t;local calls=0;local box={revision=5,rows={{item='wood',amount=0},{item='wood',amount=7}}};Survival.routeStop=function()end;Survival.approachFacility=function()return true end;Survival.chestAccess=function()return box end;Survival.observeChestFood=function()end;Survival.chestRowAllowed=function()return true end;Survival.count=function()end;Survival.deferReserveFood=function(_,t)p.spark.chestFood[tostring(t.componentId)].retryAfter=simTick+40 end;Survival.chestTransfer=function(_,id,direction,item,rev,row,_,need)calls=calls+1;if row==1 then return false end;p.inventory.wood=p.inventory.wood+need;box.rows[row].amount=box.rows[row].amount-need;return true end
assert(Survival.fetchPersonalConstruction(p,t,{wood=4})=='travelling' and calls==2 and p.inventory.wood==4);p.inventory.wood=3;Survival.chestTransfer=function()return false end;assert(Survival.fetchPersonalConstruction(p,t,{wood=4})=='travelling');assert(not t.personalMaterialChest and p.spark.chestFood['1'].retryAfter==140);assert(Survival.personalChestMemories(p)[1].component.id==2)''')
class Exact(unittest.TestCase):
 def test_opposite_storage_actions_are_visible_to_model(self):
  run(BPRE+'''opts={{type='personalStorage',componentId=1,componentIncarnation='A',direction='withdraw',item='wood',targetQuantity=4,intentKind='workbench',weight=5},{type='personalStorage',componentId=1,componentIncarnation='A',direction='deposit',item='stone',amount=3,weight=3}};B.request=function(kind,payload)assert(#payload.exactOptions==2);local a,b=payload.exactOptions[1],payload.exactOptions[2];assert(a.detail:find('direction=withdraw',1,true) and a.detail:find('item=wood',1,true) and a.detail:find('targetQuantity=4',1,true));assert(b.detail:find('direction=deposit',1,true) and b.detail:find('item=stone',1,true) and b.detail:find('amount=3',1,true));return {focus='personalStorage',proposal=id,exactToken=a.token}end;assert(not B.advice(p,opts,10,C,'clear'));cb();local d=B.advice(p,opts,11,C,'clear');assert(d==opts[1] and d.item=='wood')''')
 def test_fiber_option_identifies_intended_material(self):
  run(BPRE+'''opts={{type='chop',commissionFiber=true,prerequisiteItem='fiber',intentKind='bed',weight=5}};B.request=function(kind,payload)local a=payload.exactOptions[1];assert(a.detail:find('prerequisiteItem=fiber',1,true) and a.detail:find('gather=fiber',1,true));return {focus='chop',proposal=id,exactToken=a.token}end;assert(not B.advice(p,opts,10,C,'clear'));cb();assert(B.advice(p,opts,11,C,'clear')==opts[1])''')
 def test_actual_planner_wiring(self):
  self.assertIn('Survival.furnishingSupplyOption(person,def.cost,kind,reason,weight*.65)',W)
  self.assertIn('Survival.furnishingSupplyOption(p,def.cost,"chest"',W)
if __name__=='__main__':unittest.main(verbosity=2)
