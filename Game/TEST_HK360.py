"""Source-connected reported meal integration; controlled contact, not native Roblox."""
import os,unittest
from pathlib import Path
from lua_test_harness import run,extract,translate
from TEST_HK357 import memory,src
W=Path(os.environ['HK360_BASELINE']).read_text() if 'HK360_BASELINE' in os.environ else src('HeelKawnWorld')
def section(a,b): return translate(extract(W,a,b))
FUN=section('function Survival.helpLiving','function Survival.helpContact')+section('function Survival.helpDesires','function Survival.careProvisionReady')+section('function Survival.helpOfferValid','function Survival.manualMealOffer')+section('function Survival.considerMealOffer','-- Furniture is chosen')+section('function Survival.selectElective','function Survival.taskFromDesire')+section('function Survival.hungerStep','-- Where this person')
if 'function Survival.reportMealEvidence' in W: FUN+=section('function Survival.reportMealEvidence','function Survival.helpDesires')
PERSON=translate(extract(src('Person'),'function Person:sparkState()','function Person:sparkObserve'))
TOPIC=section('function Survival.socialTopic','function Survival.socialWait')
BASE='''local simTick=100; WorldMemory=M; local contact=true;local roll=0;local counts={};local trust=60
math.clamp=function(x,a,b)return math.max(a,math.min(x,b))end
local Config={EAT_HUNGER=.4,MEAL_HUNGER_GAIN=.9,NPC_HELP_RANGE=35,NPC_HELP_CHANCE=.5}; local Person={Reason={random=function()return roll end,personOwner=function(p)return p.identityKey end},relationshipFor=function()return {trust=trust}end}; local playerPeople={};local p,b
local Survival={count=function(k)counts[k]=(counts[k] or 0)+1 end,helpContact=function()return contact end,careHungry=function()return false end,careParent=function()return false end,helpHousehold=function()return false end,careHelpCurrent=function()return true end,studyVisible=function()return contact end,routeStop=function()end,agricultureKey=function(x)return x.identityKey end,personKey=function(x)return x.identityKey end,taskFromDesire=function(_,d)return d end,finishTaskTransition=function()end,socialLive=function(o)return not o.outcome end,socialFinishOffer=function(o,r)o.outcome=r;return true end,gatheringConversation=function()return false end,practiceExchange=function()end}
Survival.helpEligible=function(a,c)return Survival.helpHungry(c)end
local function getNearbyPeople(a,r)return {b}end
local function resident(key,h,food,berries)return setmetatable({identityKey=key,name='same name',alive=true,model={Parent=true,PrimaryPart={Position={X=1,Y=2,Z=3}}},humanoid={Health=100},needs={hunger=h,energy=.9,warmth=.9},inventory={food=food,berries=berries},fullName=function(x)return x.name end,addMemory=function()end,addChat=function()end},{__index=Person})end
p=resident('a',.9,2,0);b=resident('b',.6,0,0)
local function report(t,attempt) p:sparkEvent(t,'socialConversation',{other=b.identityKey,topicKind='condition',report={need='hunger',value=.6,tick=t},attempt=attempt or 'meeting1'})end
local function selectReport()local d={};Survival.helpDesires(p,d,{});assert(#d==1 and d[1].reportMeal=='meeting1','reported need did not reach actual help selection');return d[1]end
local function issue()p.task=selectReport();assert(Survival.helpOffer(p,b,p.task));return b.helpOffer end
'''
def check(body):run(memory()+BASE+PERSON+FUN+TOPIC+body)
class Meal(unittest.TestCase):
 def test_report_enters_existing_help_menu(self):
  check("report(95);local t=selectReport();assert(t.target==b and t.reportTick==95 and p.inventory.food==2 and not b.helpOffer and b.needs.hunger==.6)")
 def test_real_conversation_to_consent_and_conserved_meal(self):
  check('''local o={id='meeting1',a={actor=b},b={actor=p}};local t={type='socialRespond',offer=o};p.task=t;assert(Survival.socialRespond(p,t));assert(p.spark.events[1].data.report.need=='hunger');assert(p.inventory.food==2 and b.needs.hunger==.6);local offer=issue();assert(p.inventory.food==2 and b.needs.hunger==.6 and offer.status=='pending');assert(Survival.hungerStep(b,true));assert(p.inventory.food==1 and b.needs.hunger==1 and offer.status=='completed' and not b.helpOffer and not p.task);assert(not Survival.considerMealOffer(b));assert(counts.actualHelpRations==1 and counts.reportedMeal_completed==1);local rows=M.chroniclePage(nil,'meeting1').rows;assert(#rows==2 and rows[1].kind=='reported_meal_outcome' and rows[1].success and rows[2].kind=='social_conversation');M.importState(M.exportState());assert(#M.chroniclePage(nil,'meeting1').rows==2)''')
 def test_refusal_does_not_transfer_and_prevents_same_report_replay(self):
  check("report(95);local o=issue();roll=1;assert(not Survival.considerMealOffer(b));assert(o.status=='declined' and p.inventory.food==2 and b.needs.hunger==.6);simTick=130;assert(not Survival.reportMealOption(p,{}));report(130,'new');assert(Survival.reportMealOption(p,{}).reportMeal=='new');assert(M.chroniclePage(nil,'meeting1').rows[1].outcome=='declined')")
 def test_stale_remote_or_resolved_need_is_not_actionable(self):
  check("report(95);contact=false;assert(not Survival.reportMealOption(p,{}));contact=true;b.needs.hunger=.8;assert(not Survival.reportMealOption(p,{}));b.needs.hunger=.6;simTick=246;assert(not Survival.reportMealOption(p,{}));simTick=94;assert(not Survival.reportMealOption(p,{}))")
 def test_reserve_and_recipient_identity_bound(self):
  check("report(95);p.inventory.food=1;assert(not Survival.reportMealOption(p,{}));p.inventory.berries=2;local o=issue();assert(o.item=='berries');b.bodyEpoch=1;assert(not Survival.considerMealOffer(b));assert(p.inventory.berries==2 and o.status=='withdrawn')")
 def test_changed_stock_or_trust_withdraws_pending_offer(self):
  check("report(95);local o=issue();p.inventory.food=1;assert(not Survival.considerMealOffer(b));assert(o.status=='withdrawn' and p.inventory.food==1 and b.needs.hunger==.6);simTick=130;p.inventory.food=3;report(130,'new');trust=20;assert(not Survival.reportMealOption(p,{}))")
 def test_free_boundary_choice_can_decline_without_offer(self):
  check("report(95);roll=1;assert(not Survival.reportMealReview(p,{}));assert(not p.task and not b.helpOffer and p.inventory.food==2);simTick=115;roll=0;local t=Survival.reportMealReview(p,{});assert(t and t.type=='help' and counts.reportedMealSelected==1)")
 def test_dispatch_never_pursues_lost_contact(self):
  check("report(95);p.task=selectReport();contact=false;doHelp(p);assert(not p.task and not b.helpOffer and p.inventory.food==2)")
 def test_generic_emergency_aid_still_available(self):
  check("b.needs.hunger=.2;local d={};Survival.helpDesires(p,d,{});assert(#d==1 and d[1].target==b and not d[1].reportMeal);p.task=d[1];assert(Survival.helpOffer(p,b,p.task));assert(Survival.considerMealOffer(b));assert(p.inventory.food==1 and b.needs.hunger==1 and not counts.reportedMeal_completed)")
 def test_actual_hunger_dispatch_can_refuse_above_eating_threshold(self):
  check("report(95);local o=issue();roll=1;assert(not Survival.hungerStep(b,true));assert(o.status=='declined' and p.inventory.food==2 and b.needs.hunger==.6)")
 def test_pending_offer_not_persisted_as_success(self):
  check("report(95);issue();M.importState(M.exportState());assert(#M.chroniclePage(nil,'meeting1').rows==0 and p.inventory.food==2 and b.needs.hunger==.6)")
if __name__=='__main__':unittest.main(verbosity=2)
