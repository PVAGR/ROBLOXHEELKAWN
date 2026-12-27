"""Exercise real village project selection, report/barter and completion wiring.
Township/Roblox geometry is a controlled boundary, not native gameplay.
"""
import os, unittest
from pathlib import Path
from lua_test_harness import run,translate,extract
from TEST_HK357 import memory,src
from TEST_HK361 import BASE,EXCHANGE
W=Path(os.environ['HK362_BASELINE']).read_text() if 'HK362_BASELINE' in os.environ else src('HeelKawnWorld')
def part(a,b):return translate(extract(W,a,b))
FUN=part('function Survival.localBarterReady','-- One requested unit of worked leather')+part('function Survival.localBarterPrune','-- 118: a voluntary meeting')+part('function Survival.localBarterWaitStep','local function pickTask')+part('function Survival.exchangeStacks','function Survival.manualMaterialReady')+next(x for x in W.splitlines() if x.startswith('function Survival.stockQuantity'))+'\n'
FUN+=part('function Survival.socialTopic','function Survival.socialWait')+part('function Survival.taskFromDesire','-- Plan a backpack')
start='function Survival.noteVillageShelterSupply' if 'function Survival.noteVillageShelterSupply' in W else 'function Survival.planStep'
FUN+=part(start,'function doConstruct')
PERSON=translate(extract(src('Person'),'function Person:sparkState()','function Person:sparkOutcome'))
SETUP='''
Person.Reason={recordBlock=function()end};Survival.agriculturalActionKey=function()end
Survival.abilityResolved=function()end;Survival.reservePossessionPlan=function()end;Survival.prerequisiteGather=function()end;Survival.prerequisiteSearchOption=function()end
local function setConstructStatus()end
local function moveTo()end
HKDiag.genesis={outcome=function()end};local currentWeather='clear';local outcome='success';local calls=0
HKDiag.town={build=function(p,kind,style,size,tick,rejected)
 calls=calls+1;assert(kind=='House' and size==1)
 if outcome=='success' then assert(p.inventory.wood>=16);p.inventory.wood=p.inventory.wood-16;p.homeSite={x=4,z=5};return true,'installed',{{id=1},{id=2}} end
 return false,'All plots occupied'
end,mind={}}
-- Neither resident has a legacy shelter reservation. B chooses a real housing-supply desire.
b.shelterSite=nil;b.spark=nil;b.inventory.wood=14;b.reserve.wood=16;a.reserve.wood=16
local function chooseSupply()b.task=Survival.taskFromDesire(b,{type='chop',shelterSupply=true,weight=1});return b.spark and b.spark.projects.shelter end
local function villageReport()local q=chooseSupply();assert(q and q.nextStep and q.nextStep.kind=='village','selected housing supply has no project');converse();return q end
local function villageTrade()local q=villageReport();local o=issue();assert(accept(o));return q end
local function build() b.task={type='construct'};Survival.planStep(b,b.task,'House') end
'''
def check(body):run(memory()+BASE+EXCHANGE+PERSON+SETUP+FUN+body)
class Village(unittest.TestCase):
 def test_selected_prerequisite_creates_real_project_not_speculation(self):
  check("assert(not b.spark);local q=chooseSupply();assert(q and q.nextStep.cost.wood==16 and q.status=='active');assert(b.inventory.wood==14 and not b.homeSite);assert(chooseSupply()==q)")
 def test_current_village_report_not_legacy_site(self):
  check("local q=b:sparkProject(simTick,'shelter','Settle in the village');q.nextStep={kind='village',component='House',cost={wood=16}};converse();local e=a.spark.events[1];assert(e.data.report.shortage and e.data.report.shortage.wood==2 and e.data.report.projectId==q.id and not b.shelterSite)")
 def test_actual_exchange_funds_same_project_then_existing_builder(self):
  check("local q=villageTrade();assert(b.inventory.wood==16 and a.inventory.wood==18 and b.inventory.stone==11 and not b.homeSite);assert(q.status~='completed' and calls==0);local r=M.chroniclePage(nil,'talk1').rows;assert(#r==3);build();assert(b.homeSite and q.status=='completed' and calls==1 and b.inventory.wood==0);r=M.chroniclePage(nil,'talk1').rows;assert(#r==4 and r[1].kind=='village_home_after_exchange' and r[1].success and r[1].outcome:find('occupancy not yet established',1,true));M.importState(M.exportState());assert(#M.chroniclePage(nil,'talk1').rows==4)")
 def test_blocked_plot_no_fake_success(self):
  check("local q=villageTrade();outcome='blocked';build();assert(not b.homeSite and q.status=='paused' and b.inventory.wood==16 and #M.chroniclePage(nil,'talk1').rows==3)")
 def test_stale_or_changed_project_does_not_link(self):
  check("local q=villageTrade();q.status='abandoned';simTick=120;build();assert(b.homeSite and #M.chroniclePage(nil,'talk1').rows==3)")
 def test_home_funded_or_invalid_report_no_offer(self):
  check("villageReport();b.homeSite={};assert(not Survival.reportBarterOption(a,{}));b.homeSite=nil;b.inventory.wood=16;assert(not Survival.reportBarterOption(a,{}));b.inventory.wood=14;b.spark.projects.shelter.nextStep.cost.wood=24;assert(not Survival.reportBarterOption(a,{}))")
 def test_no_project_for_child_or_funded_person(self):
  check("b.isChild=true;assert(not chooseSupply());b.isChild=false;b.inventory.wood=16;assert(not chooseSupply());b.inventory.wood=14;b.homeSite={};assert(not chooseSupply())")
 def test_source_wiring_and_actual_minimum_cost(self):
  self.assertIn('supply.shelterSupply=true',W);self.assertIn('if d.shelterSupply then Survival.noteVillageShelterSupply(person) end',W);self.assertIn('local dims={{1,1,16}',src('Township'));self.assertIn('return true,T.R.towns[i].name.."   /   "..kind.." completed",rows',src('Township'))
if __name__=='__main__':unittest.main(verbosity=2)
