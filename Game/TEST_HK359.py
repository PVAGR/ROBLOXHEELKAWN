"""Actual-source conversation, remembered cooldown, and provenance checks. Lua adaptation, not native Roblox."""
import unittest,os
from pathlib import Path
from lua_test_harness import run,translate,extract
from TEST_HK357 import memory,src
base=os.environ.get('HK359_BASELINE')
W=(Path(base)/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text() if base else src('HeelKawnWorld')
TOPIC=translate(extract(W,'function Survival.socialTopic','function Survival.socialRespond'))
RESPONSE=translate(extract(W,'function Survival.socialRespond','function Survival.socialWait'))
SETUP='''local simTick=100;local Survival={};local p={identityKey='p',spark={projects={shelter={id=7,status='blocked',lastTick=95,blocker={detail='Missing timber'}}}},needs={hunger=.65,energy=.9,warmth=.8}};'''
class Social(unittest.TestCase):
 def test_project_comes_from_actual_personal_record(self):
  run(SETUP+TOPIC+'''local msg,_,_,kind,e=Survival.socialTopic(p);assert(kind=='project' and msg:find('Missing timber',1,true) and e.projectId==7 and e.tick==95 and e.status=='blocked');p.spark.projects.shelter.status='completed';msg=Survival.socialTopic(p);assert(msg:find('completed',1,true) and not msg:find('Missing timber',1,true))''')
 def test_no_future_or_stale_project_is_presented(self):
  run(SETUP+TOPIC+'''p.spark.projects.shelter.lastTick=101;local _,_,_,kind,e=Survival.socialTopic(p);assert(kind=='condition' and e.need=='hunger');simTick=1100;p.needs.hunger=.9;local _,_,_,k=Survival.socialTopic(p);assert(k=='ordinary')''')
 def test_topic_rotation_keeps_existing_practice_and_art(self):
  run(SETUP+TOPIC+'''p.inventory={tools={{personalName='Star',id='t',namedByIdentity='p',namedTick=60}}};p.craftKnowledge={axe={successes=1,lastSuccessfulTick=90}};local kinds={};p.spark.conversationTopics={};for i=1,5 do local _,_,_,k=Survival.socialTopic(p);assert(not kinds[k]);kinds[k]=true;p.spark.conversationTopics[k]=simTick;simTick=simTick+1 end;assert(kinds.artistic and kinds.practice and kinds.project and kinds.condition and kinds.ordinary)''')
 def test_tie_order_and_bounded_detail(self):
  run(SETUP+TOPIC+'''p.spark.projects.alpha={id=8,status='blocked',lastTick=95,detail=string.rep('X',2000)};local msg,_,_,k,e=Survival.socialTopic(p);assert(k=='project' and e.projectId==8 and #msg<320)''')
 def test_trust_change_consumes_offer_without_false_conversation(self):
  run('''local simTick=100;local a={};local p={};local o={a={actor=a},b={actor=p}};local t={type='socialRespond',offer=o};p.task=t;local ended=0;local Survival={socialLive=function()return true end,socialFinishOffer=function(x,r)assert(x==o and r=='trust_changed');ended=ended+1 end};local Person={relationshipFor=function()return {trust=20}end};'''+RESPONSE+'''assert(not Survival.socialRespond(p,t));assert(ended==1)''')
 def test_actual_reciprocal_exchange_records_heard_fact_and_not_completion(self):
  run(memory()+'''local simTick=100;local WorldMemory=M;local a={identityKey='a',fullName=function()return 'A'end,model={PrimaryPart={Position={X=1,Y=2,Z=3}}},spark={projects={shelter={id=7,status='blocked',lastTick=95,detail='Missing timber'}}},needs={hunger=.9}};local p={identityKey='p',fullName=function()return 'P'end,spark={},needs={energy=.4}};local o={id='offer1',a={actor=a},b={actor=p}};local t={type='socialRespond',offer=o};p.task=t;local rels={[a]={trust=50},[p]={trust=50}};local Person={relationshipFor=function(x)return rels[x] end};local Survival={socialLive=function(x)return not x.outcome end,socialFinishOffer=function(x,r)x.outcome=r;return true end,count=function()end,gatheringConversation=function()return false end,practiceExchange=function()end};local Config={};for _,x in ipairs({a,p})do x.sparkState=function(y)return y.spark end;x.addChat=function()end;x.sparkEvent=function(y,t,k,e)y.heard=e end end;'''+TOPIC+RESPONSE+'''assert(Survival.socialRespond(p,t));assert(p.heard.heard:find('Missing timber',1,true) and p.heard.report.projectId==7 and p.heard.attempt=='offer1');assert(a.heard.report.need=='energy');assert(not Survival.socialRespond(p,t));M.importState(M.exportState());local rows=M.chroniclePage(nil,'offer1').rows;assert(#rows==1 and rows[1].said:find('Missing timber',1,true) and rows[1].outcome:find('no agreement',1,true));local r=M.queryMemory({type='social_conversation'})[1];assert(r.metadata.topicEvidence.projectId==7 and r.metadata.replyEvidence.need=='energy')''')
 def test_manual_instruction_cooldown(self):
  f=extract(W,'function Survival.studyRequestAllowed','function Survival.studyWitnessAvailable')
  run('''local simTick=100;local Survival={};'''+f+'''local w={teacherIdentity='a',retry=120};local s={intent={technique='axe',teacherIdentity='a',retry=125}};assert(not Survival.studyRequestAllowed(s,'axe',w));w.retry=0;assert(not Survival.studyRequestAllowed(s,'axe',w));w.teacherIdentity='b';assert(Survival.studyRequestAllowed(s,'axe',w));w.teacherIdentity='a';simTick=125;assert(Survival.studyRequestAllowed(s,'axe',w));w.retry=130;s.intent=nil;assert(not Survival.studyRequestAllowed(s,'axe',w))''')
if __name__=='__main__':unittest.main(verbosity=2)
