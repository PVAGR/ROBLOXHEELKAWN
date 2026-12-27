"""HK281: execute actual host transition and motion observer in Lua 5.4.
Only geometry/physical command boundary and unrelated side effects are fixtures.
"""
import os, unittest
from pathlib import Path
from lua_test_harness import extract,run
from test253 import trans
ROOT=Path(__file__).parent
W=Path(os.environ.get('HK281_WORLD_SOURCE', ROOT/'host_candidate/HeelKawnWorld.luau')).read_text()
CODE=trans(extract(W,'function Survival.nextResourcePoint','function Survival.resourceApproach')+extract(W,'function Survival.observeTaskMotion','function Survival.executeLivingTask')+extract(W,'function Survival.routeStop','-- HK179 shared deterministic'))
PRE='''simTick=100;HKDiag={};local counts={};local deferred=0;local outcomes=0;local vec=setmetatable({},{__sub=function()return {Magnitude=0}end});local t={type='chop',resourceApproach={node={},choice=1,points={{},{},{}},began=60,started=70,deadline=120,progressPos=vec,progressTick=70,budgetAllowance=12,budgetAt=99}};local a=t.resourceApproach;local p={task=t,model={PrimaryPart={Position=vec}},humanoid={MoveTo=function()end},moveTarget={},navigationFailureTick=80,inventory={wood=3}};local m={task=t,tick=99,pos=vec,stationary=23,journeyStationary=47,stallSince=70,stallAttempted=true,travelTicks=70,stalledTravelTicks=47};p.motionSample=m;Survival={count=function(k)counts[k]=(counts[k] or 0)+1 end,recoverStalledTravel=function()return false end,deferResource=function()deferred=deferred+1 end,recordWorkOutcome=function()outcomes=outcomes+1 end};'''
class ResourcePoint(unittest.TestCase):
 def check(self,reason):
  run(PRE+CODE+f'''m.tick=100;Survival.nextResourcePoint(p,a,'{reason}');assert(a.choice==2 and a.began==60 and a.started==100 and not a.deadline and a.failureSeen==80);assert(not p.moveTarget);assert(m.stationary==0 and m.journeyStationary==0 and not m.stallSince and not m.stallAttempted,'old approach stall state leaked');assert(not a.budgetAllowance and not a.budgetAt);assert(m.travelTicks==70 and m.stalledTravelTicks==47 and p.inventory.wood==3);p.moveTarget={{}};simTick=101;assert(not Survival.observeTaskMotion(p,t));assert(p.task==t and deferred==0 and outcomes==0);''')
 def test_executor_no_progress(self): self.check('no_progress')
 def test_support_changed(self): self.check('support_changed')
 def test_no_contact(self): self.check('no_contact')
 def test_motion_observer_uses_real_transition(self):
  run(PRE+CODE+'''m.stationary=31;m.journeyStationary=31;assert(Survival.observeTaskMotion(p,t));assert(a.choice==2 and m.stationary==0 and m.journeyStationary==0 and not m.stallSince and not m.stallAttempted);assert(counts.resourceStandingAlternatives==1 and counts.resourcePointStalls==1);p.moveTarget={};for i=1,17 do simTick=100+i;assert(not Survival.observeTaskMotion(p,t));assert(p.task==t)end;assert(deferred==0 and outcomes==0)''')
 def test_fresh_command_not_abandoned_by_prior_point(self):
  run(PRE+CODE+'''m.tick=100;Survival.nextResourcePoint(p,a,"no_progress");simTick=101;p.moveTarget={};assert(not Survival.observeTaskMotion(p,t),"fresh command abandoned from prior point");assert(p.task==t and deferred==0 and outcomes==0)''')
 def test_exhausted_alternatives_still_fail(self):
  run(PRE+CODE+'''a.choice=3;m.stationary=31;m.journeyStationary=31;for i=0,16 do simTick=100+i;p.moveTarget={};Survival.observeTaskMotion(p,t)end;assert(p.task==nil and deferred==1 and outcomes==1 and a.choice==3 and p.inventory.wood==3)''')
 def test_unrelated_motion_sample_not_rewritten(self):
  run(PRE+CODE+'''m.task={};Survival.nextResourcePoint(p,a,'support_changed');assert(m.journeyStationary==47 and m.stallSince==70 and m.stationary==23)''')
if __name__=='__main__':unittest.main(verbosity=2)
