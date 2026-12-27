"""Live host excerpts with controlled dependencies; not native physics."""
import unittest
from test255 import HOLD_STUB,HOLD,Physical
from test253 import trans,part
from lua_test_harness import run
class Debit(unittest.TestCase):
 def test_competing_and_surplus(self):
  run(HOLD_STUB+HOLD+'''assert(not Survival.furnitureSpendAllowed(p,{wood=2},'bed','place',100));p.inventory.wood=6;assert(Survival.furnitureSpendAllowed(p,{wood=2},'bed','place',100));assert(p.inventory.wood==6)''')
 def test_exact_selected_payment(self):
  run(HOLD_STUB+HOLD+'''p.inventory.wood=4;p.task={type='furnish',kind='workbench',intentProjectId=7,intentProjectKind='workbench'};assert(Survival.furnitureSpendAllowed(p,{wood=4},'workbench','place',100));p.task.type='roam';assert(not Survival.furnitureSpendAllowed(p,{wood=4},'workbench','place',100));p.task.type='prefabFurniture';assert(Survival.furnitureSpendAllowed(p,{wood=4},'workbench','kit',100))''')
 def test_release_and_critical_needs(self):
  run(HOLD_STUB+HOLD+'''p.needs.hunger=.1;assert(Survival.furnitureSpendAllowed(p,{wood=2},'bed','place',100));p.needs.hunger=.8;p.isPlayer=true;assert(Survival.furnitureSpendAllowed(p,{wood=2},'bed','place',100));p.observerMode=true;assert(not Survival.furnitureSpendAllowed(p,{wood=2},'bed','place',100));q.status='completed';assert(Survival.furnitureSpendAllowed(p,{wood=2},'bed','place',100))''')
 def test_actual_placement_debit_guard(self):
  run(Physical().core()+'''Construction.onAuthorizePlacementDebit=function()return false,'hold' end;local r=Construction.placeComponent(p,'workbench',{},0,{});assert(not r.success and r.reason=='hold' and p.inventory.wood==4 and payments==0 and #events==0 and componentCount==0);p.inventory.kit_workbench=1;r=Construction.placeComponent(p,'workbench',{},0,{prepared=true});assert(not r.success and p.inventory.kit_workbench==1 and #events==0);Construction.onAuthorizePlacementDebit=function()return true end;r=Construction.placeComponent(p,'workbench',{},0,{});assert(r.success and p.inventory.wood==0 and payments==1 and #events==1)''')
 def test_guard_exception_retains_materials(self):
  run(Physical().core()+'''Construction.onAuthorizePlacementDebit=function()error('failure')end;local r=Construction.placeComponent(p,'workbench',{},0,{});assert(not r.success and p.inventory.wood==4 and payments==0 and #events==0 and componentCount==0)''')
 def test_real_kit_craft_guard_and_rollback(self):
  f=trans(part('function Survival.craftStack','Survival.fieldRecipes='))
  run(HOLD_STUB+HOLD+f+'''Survival.portableKind=function(item)return item:sub(5)end;p.addItem=function(self,k,n)self.inventory[k]=(self.inventory[k] or 0)+n;return n end;Survival.count=function()end;assert(not Survival.craftStack(p,'kit_bed',{wood=2}));assert(p.inventory.wood==3);p.inventory.wood=4;p.task={type='prefabFurniture',kind='workbench',intentProjectId=7,intentProjectKind='workbench'};assert(Survival.craftStack(p,'kit_workbench',{wood=4}));assert(p.inventory.wood==0 and p.inventory.kit_workbench==1)''')
if __name__=='__main__':unittest.main()
