import unittest,tempfile,json,copy,hashlib
from pathlib import Path
import model_bridge as b
from project_reasoning import *
from test252 import packet,Fake,event
from test253 import PRE,MEMSTUB,trans
from lua_test_harness import run,extract

class Budget(unittest.TestCase):
 def test_sequential_competition(self):
  costs={'garden':{'wood':2},'bench':{'wood':4},'bed':{'wood':3,'fiber':2}}
  r=sequential(costs,{'wood':3,'fiber':2},['garden','bench']);self.assertEqual(r['steps'][1]['short']['wood'],3);self.assertEqual(r['remaining']['wood'],1)
  self.assertEqual(sequential(costs,{'wood':3},['bed'])['steps'][0]['status'],'unknown')
  self.assertEqual(sequential(costs,{'wood':3,'fiber':0},['bed'])['steps'][0]['status'],'short')
 def test_three_plus_one_is_not_payment(self):
  r=budget({'wood':4},{'wood':3},{'wood':0},{'wood':1},{'wood':1})['wood'];self.assertEqual((r['shortCarried'],r['shortAfterRemembered'],r['singleTripCapacityShort']),(1,0,0))
 def test_reserved_and_capacity(self):
  r=budget({'wood':4},{'wood':3},{'wood':2},{'wood':5},{'wood':1})['wood'];self.assertEqual((r['uncommittedCarried'],r['shortUncommitted'],r['singleTripCapacityShort']),(1,3,2))
  self.assertIsNone(budget({'wood':4},{'wood':3},{},{'wood':1},{'wood':0})['wood']['uncommittedCarried'])
 def test_legacy_overlap(self):
  p={'ownInventory':{'wood':3},'materialCosts':{'bed':{'wood':3,'fiber':2},'garden':{'wood':2},'workbench':{'wood':4}}};r=legacy_projection(p)['competition'][0];self.assertEqual((r['allNominalCost'],r['shortIfAll']),(9,6))
 def test_no_mutation_and_no_double_spend(self):
  c={'a':{'wood':2},'b':{'wood':2}};inv={'wood':3};before=copy.deepcopy(inv);self.assertEqual(sequential(c,inv,['a','b'])['steps'][1]['status'],'short');self.assertEqual(inv,before)
 def test_transfer_conservation_and_full_bag(self):
  before={'carried':3,'stored':5};after={'carried':4,'stored':4};self.assertEqual(transfer_evidence(before,after,1,1),{'status':'exact_transfer','units':1});self.assertEqual(transfer_evidence(before,after,1,0)['status'],'contradiction');self.assertEqual(transfer_evidence(before,before,1,0)['status'],'no_transfer');self.assertEqual(transfer_evidence(before,{'carried':4,'stored':5},1,1)['status'],'contradiction')
 def test_retry_does_not_conflate_operations(self):
  x={'operation':'plant','target':'a','incarnation':'b','revision':4,'approach':'north'};self.assertFalse(retry_justified(x,dict(x)));self.assertTrue(retry_justified(x,{**x,'approach':'south'}));self.assertFalse(retry_justified(x,{'operation':'harvest'}))

def typed(p):
 return {'version':1,'project':'42','scope':p['exactScope'],'tick':p['tick'],'status':'active','remainingCost':{'wood':4},'reservedOther':{'wood':0},'freeUnits':{'wood':1},'storage':[{'target':'A','incarnation':'x','revision':1,'observedTick':p['tick'],'permission':'owned','amounts':{'wood':1}}]}
class Typed(unittest.TestCase):
 def test_stale_contested_excluded(self):
  p=packet();p['ownInventory']['wood']=3;x=typed(p);x['storage'] += [{**x['storage'][0],'target':'B','permission':'contested','amounts':{'wood':100}},{**x['storage'][0],'target':'C','observedTick':p['tick']-1,'amounts':{'wood':100}}];r=typed_projection(p,x);self.assertEqual(r['excludedStorageObservations'],2);self.assertEqual(r['budget']['wood']['remembered'],1)
 def test_stale_only_unknown(self):
  p=packet();x=typed(p);x['storage'][0]['observedTick']-=1;self.assertIsNone(typed_projection(p,x)['budget']['wood']['remembered'])
 def test_wrong_scope_duplicate_and_future(self):
  p=packet()
  for mutate in (lambda x:x['scope'].update(actor='other'),lambda x:x['storage'].append(dict(x['storage'][0])),lambda x:x['storage'][0].update(observedTick=11)):
   x=typed(copy.deepcopy(p));mutate(x)
   with self.assertRaises(ValueError):validate_project(p,x)
 def test_paused_no_active_projection(self):
  p=packet();x=typed(p);x['status']='paused';self.assertNotIn('budget',typed_projection(p,x))
 def test_active_bridge_typed_and_legacy(self):
  p=packet();p['projectEvidence']=typed(p);p['materialCosts']['bench']={'wood':4};f=Fake()
  with tempfile.TemporaryDirectory() as d:b.ResidentMind(d,p).infer('action',b.validate('action',p),f)
  ctx=json.loads(f.calls[0][0][-1]['content'])['derivedEvidence'];self.assertEqual(ctx['activeProject']['project'],'42');self.assertEqual(ctx['competingBudgets']['competition'][0]['allNominalCost'],7)
 def test_exact_history_live_bridge_scope_and_unknown(self):
  p=packet();f=Fake()
  with tempfile.TemporaryDirectory() as d:
   m=b.ResidentMind(d,p);r=m.infer('action',p,f);pid=r['proposal'];self.assertEqual(len(b.receipt_batch(d,[event(pid,1,'bound',11),event(pid,2,'entered',12),event(pid,3,'unknown',13)])['acked']),3)
   p['tick']=14;m.infer('action',p,f);h=json.loads(f.calls[-1][0][-1]['content'])['derivedEvidence']['exactHistory'];self.assertEqual(h[0]['state'],'unknown');self.assertEqual(h[0]['ref'],pid)
   p['exactScope']['body']=1;m.infer('action',p,f);self.assertEqual(json.loads(f.calls[-1][0][-1]['content'])['derivedEvidence']['exactHistory'],[])

 def test_measured_receipt_in_live_prompt(self):
  p=packet();f=Fake()
  with tempfile.TemporaryDirectory() as d:
   m=b.ResidentMind(d,p);pid=m.infer('action',p,f)['proposal'];b.receipt_batch(d,[event(pid,1,'bound',11),event(pid,2,'entered',12)])
   p['tick']=14;data={'projectId':7,'proposal':pid,'chest':1,'incarnation':'A','item':'wood','beforeCarried':3,'afterCarried':4,'beforeStored':7,'afterStored':6,'requested':1,'revisionBefore':5,'revisionAfter':6};p['personalEvents']=[{'kind':'projectMaterialReceipt','tick':13,'data':data}];m.infer('action',p,f);r=json.loads(f.calls[-1][0][-1]['content'])['derivedEvidence']['projectTransfers'];self.assertEqual((r[0]['status'],r[0]['units']),('exact_transfer',1));data['afterStored']=7;m.infer('action',p,f);self.assertEqual(json.loads(f.calls[-1][0][-1]['content'])['derivedEvidence']['projectTransfers'][0]['status'],'contradiction')

class Host(unittest.TestCase):
 def test_project_link_actual_task_function(self):
  w=Path('host_candidate/HeelKawnWorld.luau').read_text();f=trans(extract(w,'function Survival.taskFromDesire','-- Plan a backpack'))
  run('''simTick=100;Survival={agriculturalActionKey=function()end,count=function()end};local q={id=7,status='active'};local p={spark={projects={workbench=q}},sparkState=function(self)return self.spark end,sparkProject=function()return q end,sparkProjectStatus=function()end};'''+f+'''local t=Survival.taskFromDesire(p,{type='chop',intentKind='workbench',intentReason='tools',weight=1});assert(t.intentProjectId==7 and t.intentProjectKind=='workbench' and t.type=='chop' and p.furnishGoal.projectId==7);local t2=Survival.taskFromDesire(p,{type='roam',weight=1});assert(t2.intentProjectId==nil)''')
 def test_actual_budget_provider_paid_kit_raw(self):
  w=Path('host_candidate/HeelKawnWorld.luau').read_text();f=extract(w,'function Survival.projectBudgetEvidence','function Survival.placeFurnishing')
  run(PRE+'''Survival={stockQuantity=function(n)return type(n)=='number' and n>=0 and n%1==0 end,personalChestMemories=function()return {}end,furnishingPrepared=function(p)return p.kit end};HKDiag={creatorBoard={},genesis={session=function()return 'run'end}};Construction={getComponentType=function()return {cost={wood=4}}end,getComponent=function()return {incarnation='a',type='workbench'}end};local p={identityKey='actor',freeFor=function()return 1 end,spark={projects={workbench={id=7,status='active'}}},task={type='furnish',kind='workbench',intentProjectKind='workbench',intentProjectId=7}};'''+f+'''local x=Survival.projectBudgetEvidence(p,10);assert(x.remainingCost.wood==4 and x.freeUnits.wood==1 and next(x.reservedOther)==nil);p.kit=true;x=Survival.projectBudgetEvidence(p,10);assert(x.remainingCost.kit_workbench==1 and x.remainingCost.wood==nil);p.task.componentId=1;p.task.componentIncarnation='a';x=Survival.projectBudgetEvidence(p,10);assert(next(x.remainingCost)==nil);p.task.componentIncarnation='wrong';assert(not Survival.projectBudgetEvidence(p,10))''')
 def test_board_wiring_and_syntax(self):
  c=Path('host_candidate/CreatorBoard.luau').read_text();self.assertIn('projectEvidence=B.projectEvidenceProvider',c);run(trans(c),False)
 def test_actual_material_receipt(self):
  w=Path('host_candidate/HeelKawnWorld.luau').read_text();mem=trans(extract(w,'function Survival.personalChestMemories','HKDiag.creatorBoard.storedProvider'));fetch=trans(extract(w,'function Survival.fetchPersonalConstruction','function Survival.fetchConstructionBundle'))
  run(PRE+MEMSTUB+mem+fetch+'''Person.Reason={sortedKeys=function()return {'wood'}end};local t={type='furnish',kind='workbench',intentProjectId=7,genesisProposal={id='p'}};p.task=t;local box={revision=5,rows={{item='wood',amount=7}}};local seen; p.sparkEvent=function(self,tick,kind,data)if kind=='projectMaterialReceipt' then seen=data end end;Survival.routeStop=function()end;Survival.approachFacility=function()return true end;Survival.chestAccess=function()return box end;Survival.observeChestFood=function()end;Survival.chestRowAllowed=function()return true end;Survival.count=function()end;Survival.chestTransfer=function(_,id,direction,item,rev,row,_,need)p.inventory.wood=p.inventory.wood+need;box.rows[row].amount=box.rows[row].amount-need;box.revision=box.revision+1;return true end;assert(Survival.fetchPersonalConstruction(p,t,{wood=4})=='travelling');assert(seen.projectId==7 and seen.proposal=='p' and seen.beforeCarried==3 and seen.afterCarried==4 and seen.beforeStored==7 and seen.afterStored==6 and seen.revisionBefore==5 and seen.revisionAfter==6 and p.task==t)''')
if __name__=='__main__':unittest.main(verbosity=2)
