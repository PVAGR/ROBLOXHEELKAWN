"""Actual host excerpts and real Person project methods; no native engine."""
from pathlib import Path
import os, unittest
from lua_test_harness import run,extract
P=Path(__file__).parent
W=(P/('Review/HK287_BASE/HeelKawnWorld.luau' if os.getenv('HK288_BASELINE')=='1' else 'host_candidate/HeelKawnWorld.luau')).read_text()
PERSON=(P/'Complete_Embedded_Source/ServerStorage/HeelKawn/Person.luau').read_text()
PROJECT=extract(PERSON,'function Person:sparkProject(tick','function Person:sparkOutcome')
FOREST=extract(W,'function Survival.forestryPlan','function Survival.cwPlan')
TASK=extract(W,'function Survival.taskFromDesire','-- Plan a backpack')
PRE='''simTick=100;local counts={};local target={};local site={};local mature=nil;local seed=1;local tree=nil;local search=nil;local pool={wood=0,food=100};local obs={young=0,planted=0,wood=0};local events={};local p={needs={energy=.8,hunger=.8},inventory={treeSeeds=1,wood=0},settlementId='A',spark={projects={},nextProject=1}};local traits={ambition=.5,community=.5};Person={Reason={recordBlock=function()end}};p.sparkState=function(self)return self.spark end;p.sparkEvent=function(_,_,kind,data)events[#events+1]={kind=kind,data=data} end;p.freeFor=function()return 10 end;nearestTree=function()return tree end;Survival={settlementSupply=function()return pool,target end,believedSupply=function()return pool end,cwMember=function()end,reservePossessionPlan=function()end,prerequisiteSearchOption=function()return search end,count=function(k)counts[k]=(counts[k] or 0)+1 end,agriculturalActionKey=function()end,notePrerequisiteSearch=function()end};LandWorks={forest={},maxTrees=100,woodlandObservation=function()return obs,mature end,findPlantSite=function()return site end,findBerrySite=function()end};'''+PROJECT+'''p.sparkProject=Person.sparkProject;p.sparkProjectStatus=Person.sparkProjectStatus;'''
class RenewalCommit(unittest.TestCase):
 def check(self,s):run(PRE+FOREST+TASK+s)
 def test_proposal_no_project_or_event(self):self.check('local o={};Survival.renewalDesires(p,o,traits,false);assert(#o==1 and o[1].type=="plantTree");assert(p.spark.forestry.observation==obs and not p.spark.projects.forestry and #events==0 and p.spark.nextProject==1)')
 def test_selected_starts_project_and_cooldown(self):self.check('local o={};Survival.renewalDesires(p,o,traits,false);assert(not p.spark.projects.forestry);local t=Survival.taskFromDesire(p,o[1]);assert(t.type=="plantTree" and p.spark.projects.forestry.status=="active" and #events==1 and events[1].kind=="projectStarted" and LandWorks.forestryNext.A==120)')
 def test_rejected_option_does_not_pause_phantom_project(self):self.check('local o={};Survival.renewalDesires(p,o,traits,false);Survival.taskFromDesire(p,{type="roam"});assert(not p.spark.projects.forestry and #events==0)')
 def test_existing_paused_project_only_resumes_on_selection(self):self.check('local q=p:sparkProject(1,"forestry","existing");p:sparkProjectStatus(2,"forestry","paused","other work");local o={};Survival.renewalDesires(p,o,traits,false);assert(q.status=="paused" and not q.resumptions);Survival.taskFromDesire(p,o[1]);assert(q.status=="active" and q.resumptions==1 and p.spark.projects.forestry==q)')
 def test_mature_harvest_is_proposal(self):self.check('mature=target;local o={};Survival.renewalDesires(p,o,traits,false);assert(o[1].type=="chop" and o[1].forestry and not p.spark.projects.forestry);Survival.taskFromDesire(p,o[1]);assert(p.spark.projects.forestry.status=="active")')
 def test_no_seed_no_invented_failed_project(self):self.check('p.inventory.treeSeeds=0;local o={};Survival.renewalDesires(p,o,traits,false);assert(#o==0 and p.spark.forestry.barrier and not p.spark.projects.forestry and #events==0)')
 def test_real_existing_project_blocked(self):self.check('local q=p:sparkProject(1,"forestry","existing");p.inventory.treeSeeds=0;local o={};Survival.renewalDesires(p,o,traits,false);assert(#o==0 and q.status=="blocked" and q.failures==1)')
 def test_fresh_review_no_false_resumption(self):self.check('local q=p:sparkProject(1,"forestry","existing");p:sparkProjectStatus(2,"forestry","paused","other work");local o={};Survival.renewalDesires(p,o,traits,false);simTick=101;local fresh={};Survival.renewalDesires(p,fresh,traits,true);assert(#fresh==1 and fresh[1].target==o[1].target and q.status=="paused" and not q.resumptions)')
 def test_stale_barrier_clears_when_mature(self):self.check('p.spark.forestry={barrier="No seed",nextReview=0};mature=target;local o={};Survival.renewalDesires(p,o,traits,false);assert(#o==1 and not p.spark.forestry.barrier)')
class ReviewPriority(unittest.TestCase):
 def test_pack_guards_and_emergency(self):
  p=extract(W,'local function pickTask(person)','-- Phase 15: Autonomous Roaming');a=extract(p,'local packRecipe=','if packRecipe then');b=extract(p,'if full and (','local item');c=extract(p,'if '+('not modelReview and ' if 'if not modelReview and wantsPack and (inv.wood' in p else '')+'wantsPack and (inv.wood','lightOptions={}');
  pre='''local modelReview=true;local wantsPack=true;local full=true;local needs={hunger=.8};local inv={wood=0,fiber=0};local person={freeFor=function()return 0 end};local simTick=100;local calls=0;local Survival={packPlan=function()calls=calls+1;return true end};'''
  run(pre+a+'assert(not packRecipe and calls==0);modelReview=false;'+a+'assert(packRecipe and calls==1)')
  run(pre+'local function f() '+b+'return true end;return false end;assert(not f());needs.hunger=.4;assert(f());needs.hunger=.8;modelReview=false;assert(f())')
  self.assertEqual(c.count('if not modelReview and wantsPack'),2)
if __name__=='__main__':unittest.main(verbosity=2)
