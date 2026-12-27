"""Source-connected local barter tests, not native physics or full simulation."""
import os,unittest
from pathlib import Path
from lua_test_harness import run,extract,translate
from TEST_HK357 import memory,src
W=Path(os.environ['HK361_BASELINE']).read_text() if 'HK361_BASELINE' in os.environ else src('HeelKawnWorld')
def section(a,b):return translate(extract(W,a,b))
FUN=section('function Survival.localBarterReady','-- One requested unit of worked leather')+section('function Survival.localBarterPrune','-- 118: a voluntary meeting')+section('function Survival.localBarterWaitStep','local function pickTask')+section('function Survival.exchangeStacks','function Survival.manualMaterialReady')
FUN+=next(x for x in W.splitlines() if x.startswith('function Survival.stockQuantity'))+'\n'
TOPIC=section('function Survival.socialTopic','function Survival.socialWait')
PERSON=translate(extract(src('Person'),'function Person:sparkState()','function Person:sparkObserve'))
BASE='''local simTick=100;local WorldMemory=M;local contact=true;local trust=50;local counts={};local peers={};local a,b,c
local Person={isStackItem=function(k)return k=='wood' or k=='stone' or k=='berries'end,relationshipFor=function()return {trust=trust}end};local Config={}
table.clone=function(t)local x={}for k,v in pairs(t)do x[k]=v end return x end
local Survival={localBarterOffers={},count=function(k)counts[k]=(counts[k] or 0)+1 end,artisanReady=function(p)return p.alive and not p.isChild and not p.isPlayer end,helpContact=function()return contact end,personKey=function(p)return p.identityKey end,groupSupplyReserve=function(p,k)return p.reserve[k] or 0 end,leatherSupplyOption=function()end,leatherRequestOption=function()end,animalMaterialTradePair=function()end,routeStop=function()end,socialLive=function(o)return not o.outcome end,socialFinishOffer=function(o,r)o.outcome=r;return true end,gatheringConversation=function()return false end,practiceExchange=function()end}
Survival.artisanPeer=function(p,key)for _,x in ipairs(peers)do if x~=p and x.identityKey==key then return x end end end
local function getNearbyPeople(p,r)return peers end
local LandWorks={record=function()end};local HKDiag={wildlifeMaterials={isMaterial=function()return false end}}
local function resident(key,wood,stone,berries,reserve)return setmetatable({identityKey=key,alive=true,model={PrimaryPart={Position={X=1,Y=2,Z=3}}},needs={hunger=.9,energy=.9},inventory={wood=wood,stone=stone,berries=berries},reserve=reserve,fullName=function()return 'same name'end,freeFor=function(p,k)return (p.cap or 100)-(p.inventory[k] or 0)end,addChat=function()end,addMemory=function()end},{__index=Person})end
a=resident('a',20,0,10,{wood=8,stone=6,berries=10});b=resident('b',1,12,10,{wood=8,stone=6,berries=10});c=resident('0',1,12,10,{wood=8,stone=6,berries=10});peers={a,c,b}
b.shelterSite={};b.spark={events={},projects={shelter={id=4,status='blocked',lastTick=95,nextStep={cost={wood=5}}}}}
local function converse()local o={id='talk1',a={actor=b},b={actor=a}};a.task={type='socialRespond',offer=o};assert(Survival.socialRespond(a,a.task))end
local function report(t,attempt) a:sparkEvent(t,'socialConversation',{other='b',topicKind='project',report={projectKind='shelter',projectId=4,status='blocked',shortage={wood=4}},attempt=attempt or 'talk1'})end
local function selected()local t=Survival.localBarterOption(a,{});assert(t and t.reportAttempt=='talk1' and t.recipient=='b','report not routed to the existing targeted exchange');return t end
local function issue()a.task=selected();Survival.localBarterOfferStep(a,a.task);assert(a.task and a.task.type=='localBarterWait');return a.task.offer end
local function accept(o)b.task=Survival.localBarterOption(b,{});assert(b.task and b.task.type=='localBarterResponse' and b.task.offer==o);return Survival.localBarterCommit(b,b.task)end
'''
EXCHANGE='local HKDiagDummy=nil; HKDiag.materialExchange=(function()\n'+src('LocalMaterialExchange')+'\nend)()\n'
def check(body):run(memory()+BASE+EXCHANGE+PERSON+FUN+TOPIC+body)
class Exchange(unittest.TestCase):
 def test_real_report_quantifies_shortage(self):
  check("converse();local e=a.spark.events[1];assert(e.data.report.shortage and e.data.report.shortage.wood==4 and e.data.heard:find('4 wood',1,true),'actual conversation lacks shortage evidence');assert(b.inventory.wood==1 and not Survival.localBarterOffers.a)")
 def test_report_prioritizes_actual_peer_not_generic_peer(self):
  check('report(95);selected();assert(a.inventory.wood==20 and b.inventory.wood==1)')
 def test_actual_conversation_to_independent_exchange(self):
  check("converse();local o=issue();assert(a.inventory.wood==20 and b.inventory.wood==1 and a.inventory.stone==0 and b.inventory.stone==12);assert(accept(o));assert(a.inventory.wood==18 and b.inventory.wood==3 and a.inventory.stone==1 and b.inventory.stone==11 and c.inventory.wood==1);assert(not Survival.localBarterCommit(b,b.task));assert(b.spark.projects.shelter.status=='blocked');local rows=M.chroniclePage(nil,'talk1').rows;assert(#rows==3 and rows[1].success and rows[1].kind=='reported_barter_completed');M.importState(M.exportState());assert(#M.chroniclePage(nil,'talk1').rows==3)")
 def test_refusal_by_nonselection_and_expiry(self):
  check("report(95);local o=issue();simTick=116;Survival.localBarterWaitStep(a,a.task);assert(not a.task and not Survival.localBarterOffers.a and a.inventory.wood==20 and b.inventory.wood==1);assert(not Survival.reportBarterOption(a,{}));assert(M.chroniclePage(nil,'talk1').rows[1].outcome=='ended');simTick=140;report(140,'new');assert(Survival.reportBarterOption(a,{}).reportAttempt=='new')")
 def test_need_resolved_or_project_changed_before_commit(self):
  check("report(95);local o=issue();b.inventory.wood=5;assert(not Survival.localBarterLive(o));b.inventory.wood=1;b.spark.projects.shelter.id=5;assert(not Survival.localBarterLive(o));Survival.localBarterPrune();assert(not Survival.localBarterOffers.a and a.inventory.wood==20)")
 def test_trust_contact_body_control_and_reserve_rechecked(self):
  check("report(95);local o=issue();trust=20;assert(not Survival.localBarterLive(o));trust=50;contact=false;assert(not Survival.localBarterLive(o));contact=true;b.bodyEpoch=1;assert(not Survival.localBarterLive(o));b.bodyEpoch=0;b.controlEpoch=1;assert(not Survival.localBarterLive(o));b.controlEpoch=0;a.inventory.wood=9;assert(not Survival.localBarterLive(o));assert(a.inventory.stone==0)")
 def test_capacity_and_no_uncompensated_transfer(self):
  check("report(95);local o=issue();b.cap=2;assert(not Survival.localBarterLive(o));b.cap=100;b.inventory.stone=6;assert(not Survival.localBarterLive(o));assert(a.inventory.wood==20 and b.inventory.wood==1)")
 def test_stale_and_newer_report_without_shortage(self):
  check("report(95);simTick=246;assert(not Survival.reportBarterOption(a,{}));simTick=100;report(101);assert(not Survival.reportBarterOption(a,{}));report(99);a:sparkEvent(100,'socialConversation',{other='b',topicKind='project',report={projectKind='shelter',projectId=4,status='completed'},attempt='resolved'});assert(not Survival.reportBarterOption(a,{}))")
 def test_offer_bound_to_issuer_wait(self):
  check("report(95);local o=issue();a.task={type='roam'};assert(not Survival.localBarterLive(o));Survival.localBarterPrune();assert(not Survival.localBarterOffers.a and b.inventory.wood==1)")
 def test_generic_barter_unchanged(self):
  check("local t=Survival.localBarterOption(a,{});assert(t and not t.reportAttempt and t.recipient=='0');a.task=t;Survival.localBarterOfferStep(a,t);local o=a.task.offer;c.task=Survival.localBarterOption(c,{});assert(c.task.offer==o and Survival.localBarterCommit(c,c.task));assert(c.inventory.wood==3 and a.inventory.stone==1 and M.getMemoryUnitCount()==0)")
if __name__=='__main__':unittest.main(verbosity=2)
