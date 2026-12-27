import unittest
from test259l import BASE,SCOPE,W,B,S,obs,ev,repair
from test259 import sample
from test253 import trans
from lua_test_harness import run,extract,translate
from project_reasoning import measured_life_events,comparable_mining,current_tool_context
WEAR=trans(extract(W,'function Survival.wearArtifact','-- Tyarohan:'))
class More(unittest.TestCase):
 def test_exhaustion_commit_once(self):
  run(BASE+SCOPE+WEAR+'''Survival.repairSpec=function()return 100 end;t.uses=4;t.durability=1;Survival.wearArtifact(a,t);assert(t.durability==0 and t.uses==5 and #a.inventory.tools==1 and #a.events==1 and a.events[1].data.usesAfter==5);Survival.wearArtifact(a,t);assert(#a.events==1)''')
 def test_exhaustion_reject_wrong_artifact(self):
  run(BASE+SCOPE+WEAR+'''Survival.repairSpec=function()return 100 end;t.uses=4;t.durability=1;a.inventory.tools={};Survival.wearArtifact(a,t);assert(#a.events==0 and t.durability==0)''')
 def test_projection_exhaustion(self):
  e=ev('physicalToolExhaustedObserved',dict(sequence=4,artifact='X',toolType='stone',durabilityBefore=1,durabilityAfter=0,maxDurability=100,usesBefore=4,usesAfter=5));self.assertEqual(measured_life_events(obs(e))[0]['stage'],'tool_exhaustion');e['data']['usesAfter']=6;self.assertEqual(measured_life_events(obs(e)),[])
 def test_current_tool_context(self):
  p=obs(repair(),sample(),sample('tool',9));p['tools']=[dict(artifact='X',type='stone',durability=40,maxDurability=100)];p['ownInventory']={'stone':1};r=current_tool_context(p,measured_life_events(p),comparable_mining(p))[0];self.assertEqual(r['observedDurability'],40);self.assertTrue(r['carriedCoversPastRepairInputs']);self.assertNotIn('pastMatchedCommits',r);p['tools'][0]['type']='woodPickaxe';r=current_tool_context(p,measured_life_events(p),comparable_mining(p))[0];self.assertEqual(r['pastMatchedCommits']['toolAmount'],2);self.assertNotIn('pastRepair',r);p['tools']*=2;self.assertEqual(current_tool_context(p,measured_life_events(p),comparable_mining(p)),[])
 def test_board_includes_own_exact_tool_identity(self):
  run('local B=(function()\n'+translate(B)+'\nend)()\n'+'''local p={identityKey='A',fullName=function()return 'A'end,inventory={tools={{id='X',type='stone',durability=10,maxDurability=100}}}};local t=B.snapshot(p,10,{}).tools[1];assert(t.artifact=='X' and t.durability==10)''')
if __name__=='__main__':unittest.main(verbosity=2)
