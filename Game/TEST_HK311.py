"""Focused source fixtures; no Roblox, Windows or Qwen native execution."""
import os,sys,tempfile,unittest
from pathlib import Path
from unittest.mock import patch
import launch_unified as u
sys.path.insert(0,'Merge_FirstLight/Tests')
from portable import H,C,W,adapt,run
class Tests(unittest.TestCase):
 def test_fresh_default_and_explicit_resume(self):
  with tempfile.TemporaryDirectory() as d,patch.object(u.worlds,'root',return_value=Path(d)),patch.object(u.launch,'main') as start,patch('builtins.input',side_effect=AssertionError('unexpected prompt')):
   self.assertEqual(u.main([]),0);self.assertEqual(u.main([]),0)
   a,b=[x.args[0] for x in start.call_args_list];self.assertNotEqual(a,b);self.assertTrue(a.is_dir() and b.is_dir());self.assertFalse(start.call_args.kwargs['allow_existing'])
   with patch.object(u.worlds,'validate',return_value=(1,100,None)):
    self.assertEqual(u.main(['--world',a.name]),0);self.assertTrue(start.call_args.kwargs['allow_existing'])
   self.assertEqual(u.main(['--new','Named']),0);self.assertTrue((Path(d)/'Named').is_dir())
 def test_bare_new(self):
  with tempfile.TemporaryDirectory() as d,patch.object(u.worlds,'root',return_value=Path(d)),patch.object(u.launch,'main') as start,patch('builtins.input',return_value='NEW'):
   self.assertEqual(u.main(['--choose']),0);self.assertTrue(start.call_args.args[0].name.startswith('Dev-'))
 def test_living_policy(self):
  run('local L=(function()\n'+adapt((H/'LivingFocus.luau').read_text())+'\nend)()\n'+'''assert(L.seasonWeight('Summer','Fields',0,5)==1);assert(L.seasonWeight('Autumn','Fields',1,5)>1);assert(L.seasonWeight('Winter','Fields',50,5)==1);assert(L.seasonWeight('Autumn','Repairs',50,5)>1)
assert(not L.retryChanged({revision=2,terrain=1},2,1,{}));assert(L.retryChanged({revision=2,terrain=1},3,1,{}));assert(L.retryChanged({revision=2,terrain=1},2,2,{}));assert(L.activity({task={type='chop'},observedDecision={selected='mine',reason='old'}})=='Gathering timber');assert(L.activity({task={type='chop'},navigationState='budget_wait'}):find('waiting'))''')
 def test_recovery_retains_evidence(self):
  run('local M=(function()\n'+adapt((H/'ResidentMind.luau').read_text())+'\nend)()\n'+'''local a=M.recoveryAfter(nil,'first',100);a.causes.route=2;a.productive=1;local b=M.recoveryAfter(a,'second',400);assert(a==b and b.trace=='first' and b.latestTrial=='second' and b.causes.route==2 and b.productive==1 and b.ends==1300);local c=M.recoveryAfter(b,'third',2000);assert(c~=b and c.trace=='third' and c.productive==0)''')
 def test_guide_evidence(self):
  run('local P=(function()\n'+adapt((C/'InterfacePolicy.luau').read_text())+'\nend)()\n'+'''local steps={};for _,s in ipairs(P.STEPS) do steps[s.id]=s end;assert(steps.met and steps.horse and steps.bed and steps.council);assert(not P.milestone(steps.horse,{horseTamed=false}));assert(P.milestone(steps.horse,{horseTamed=true}));assert(P.milestone(steps.met,{met=0}));assert(not P.milestone(steps.bed,{placed=2}));assert(P.milestone(steps.council,{council=9}))''')
 def test_consequential_gate(self):
  s=(H/'GenesisBrain.luau').read_text();f=s[s.index('local consequential='):s.index('local function exactEligible')];run('B={}\n'+adapt(f)+'''\nassert(not B.consequential({type='roam'}));assert(not B.consequential({type='chop'}));assert(B.consequential({type='workshopSurvey'}));assert(B.consequential({type='chop',productionCost={wood=1}}));assert(B.consequential({type='familyDecision'}))''')
 def test_plan_approach_not_completed(self):
  s=W.read_text();f=s[s.index('function Survival.planStep'):s.index('function doConstruct')];run("""Survival={};simTick=100;local gp={X=10,Z=20};local calls=0;local moved=0;local p={identityKey='A',inventory={wood=16},task={type='construct'}}
HKDiag={town={build=function(_,kind,style,size,tick,rejected) calls=calls+1;assert(kind=='House' and type(rejected)=='table');return false,'Approach planned plot',gp end}}
function moveTo(actor,target,range) assert(actor==p and target==gp and range==2.5);moved=moved+1 end
function Survival.routeStop()end
"""+adapt(f)+"""
Survival.planStep(p,p.task,'House');assert(p.task and moved==1 and calls==1 and p.task.planStarted==100);simTick=105;p.navigationFailureTick=105;Survival.planStep(p,p.task,'House');assert(p.task and p.task.planRejected['10:20'] and moved==1)""")
if __name__=='__main__':unittest.main(verbosity=2)
