"""Source-excerpt tests: no native Studio, physics or Qwen inference."""
from pathlib import Path
import unittest
from lua_test_harness import run,extract,translate
W=Path('host_candidate/HeelKawnWorld.luau').read_text()
F=extract(W,'function Survival.renewalDesires','function Survival.cwPlan')
T=extract(W,'function Survival.taskFromDesire','-- Plan a backpack')
PRE='''simTick=100;local calls=0;local counts={};local target={};local p={needs={energy=.8,hunger=.8},inventory={berrySeeds=1,berries=2},settlementId='A',spark={projects={forestry={status='active'},shelter={status='active'}}}};local traits={ambition=.5,community=.5};local review=false;local available=true;local forestType='chop';local paused={};p.sparkProjectStatus=function(_,_,k)paused[k]=true end;p.sparkProject=function(self,_,k)self.spark.projects[k]={status="active"};return self.spark.projects[k] end;Survival={forestryPlan=function(_,r)calls=calls+1;review=r;if available then return {type=forestType,resourceTarget=target},'observed seed shortage' end end,believedSupply=function()return {food=2}end,count=function(k)counts[k]=(counts[k] or 0)+1 end,agriculturalActionKey=function()end};LandWorks={findBerrySite=function()return target end};'''
class Renewal(unittest.TestCase):
 def test_options_not_assignments(self):run(PRE+F+'''local o={{type='construct',weight=2}};Survival.renewalDesires(p,o,traits,false);assert(#o==3 and o[1].type=='construct' and o[2].forestryChoice and o[3].berryChoice and not p.task and not next(counts) and not LandWorks.forestryNext);assert(o[2].resourceTarget==target and o[2].weight>0)''')
 def test_body_needs_and_stalls(self):run(PRE+F+'''local o={};p.needs.hunger=.4;Survival.renewalDesires(p,o,traits);assert(#o==0 and calls==0);p.needs.hunger=.8;p.isChild=true;Survival.renewalDesires(p,o,traits);assert(#o==0 and calls==0);p.isChild=false;p.stallRetry={chop=101,sowBerry=101};Survival.renewalDesires(p,o,traits);assert(#o==0)''')
 def test_fresh_model_review_recomputes(self):run(PRE+F+'''local o={};p.berryPlantReview=200;Survival.renewalDesires(p,o,traits,true);assert(review and #o==2);available=false;o={};Survival.renewalDesires(p,o,traits,true);assert(#o==1 and o[1].berryChoice)''')
 def test_selected_only_counts_and_reservation(self):run(PRE+F+T+'''local o={};forestType='plantTree';Survival.renewalDesires(p,o,traits,false);assert(not LandWorks.forestryNext);local t=Survival.taskFromDesire(p,o[1]);assert(t.type=='plantTree' and t.weight==nil and counts.forestryTripsSelected==1 and LandWorks.forestryNext.A==120 and not paused.forestry and paused.shelter);Survival.taskFromDesire(p,o[2]);assert(counts.berryTripsSelected==1 and paused.forestry)''')
 def test_wiring(self):
  p=extract(W,'local function pickTask(person)','-- Phase 15: Autonomous Roaming');self.assertIn('Survival.renewalDesires(person,desires,p,modelReview)',p);self.assertNotIn('person.task=forestTask',p);self.assertLess(p.index('Survival.renewalDesires'),p.index('HKDiag.genesis.advice,person,desires'));self.assertNotIn('LandWorks.forestryNext[sid]=simTick+20',W)
if __name__=='__main__':unittest.main(verbosity=2)
