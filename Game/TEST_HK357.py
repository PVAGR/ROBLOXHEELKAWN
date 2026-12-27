"""Source-connected regressions for the existing living-world observation and study paths.
Lua 5.4 adaptation, no Roblox physics/network simulation. Python 3 + system liblua5.4.
"""
from pathlib import Path
import unittest
from lua_test_harness import run,translate,extract
ROOT=Path(__file__).parent/'Complete_Embedded_Source'
def src(name): return next(ROOT.rglob(name+'.luau')).read_text(encoding='utf8')
STUB='''local sent={};local broadcast=0;local bus={FindFirstChild=function()return {FireAllClients=function()broadcast=broadcast+1 end,FireClient=function(_,p,msg)sent[#sent+1]={p,msg}end}end};game={GetService=function()return bus end};warn=function()end
'''
def memory(): return STUB+'\nlocal M=(function()\n'+translate(src('WorldMemory'))+'\nend)()\n'
PERSON='''local a={identityKey='a',fullName=function()return 'A' end,model={PrimaryPart={Position={X=1,Y=2,Z=3}}}};local b={identityKey='b',fullName=function()return 'B' end,model={PrimaryPart={Position={X=4,Y=5,Z=6}}}};local meeting={id='session:10:90001',componentId=90001,index=2,reporter=1,people={{identity='a',name='A',person=a},{identity='b',name='B',person=b}}}\n'''
class History(unittest.TestCase):
 def test_raw_log_fail_closed_and_delivery(self):
  run(memory()+'''local a={Parent=true};local b={Parent=true};M.log('private');M.flushLogs();assert(#sent==0 and broadcast==0);M.log('event');M.flushLogs({a});assert(#sent==1 and sent[1][1]==a and sent[1][2]:find('event',1,true) and broadcast==0);M.flushLogs({b});assert(#sent==1);M.log('gone');M.flushLogs({{Parent=false}});assert(#sent==1)''')
 def test_meeting_history_complete_real_origin_and_location(self):
  run(memory()+PERSON+'''M.recordMeeting('start',meeting,nil,10);local text=string.rep('A',900);M.recordMeeting('turn',meeting,{name='B',identity='b',text=text,origin='Resident',traceId='trace'},11);M.recordMeeting('report',meeting,'Observed river works need repair',12,{priority='Repairs',ballot={votes=2,total=2},traceId='report'});M.recordMeeting('end',meeting,'report received',13);local r=M.chroniclePage(nil,meeting.id).rows;assert(#r==4);assert(r[1].success==true and r[2].detail=='Observed river works need repair' and r[2].outcome:find('2 / 2',1,true));assert(r[3].said==text and r[3].actorIdentity=='b' and r[3].position.z==6 and r[3].outcome:find('Resident',1,true));assert(r[4].success==nil and #r[4].participants==2);M.importState(M.exportState());assert(#M.chroniclePage(nil,meeting.id).rows==4)''')
 def test_interrupted_meeting_is_not_success(self):
  run(memory()+PERSON+'''M.recordMeeting('start',meeting,nil,1);M.recordMeeting('retry',meeting,'retry',2);M.recordMeeting('end',meeting,'participant left',3);local r=M.chroniclePage(nil,meeting.id).rows;assert(#r==2 and r[1].success==false and r[1].outcome=='participant left' and r[2].success==nil)''')
 def test_participant_stable_identity(self):
  run(memory()+'''M.storeMemoryUnit({actor='A',actorIdentity='a',metadata={otherName='B',otherIdentity='b',said='I practiced timber',reply='Tell me more'}});local r=M.chroniclePage(nil,'timber').rows[1];assert(r.actorIdentity=='a' and r.otherIdentity=='b' and r.reply=='Tell me more')''')
 def test_decisions_bounded_do_not_evict_facts_and_persist(self):
  run(memory()+PERSON+'''M.storeMemoryUnit({description='Factual event'});for i=1,300 do M.recordDecision(a,{tick=i,selected='construct',reason='needs shelter'}) end;local r=M.decisionPage(nil,'shelter');assert(r.retained==240 and r.evicted==60 and r.oldest==61 and r.nextId==301 and #r.rows==30);assert(r.rows[1].success==nil and r.rows[1].actorIdentity=='a' and r.rows[1].tick==300);assert(M.getMemoryUnitCount()==1);local older=M.decisionPage(r.rows[30].id,'shelter');assert(older.rows[1].id==270);local save=M.exportState();M.importState(save);assert(M.decisionPage(nil,'').nextId==301);M.recordDecision(a,{tick=301,selected='rest',reason='tired'});assert(M.decisionPage(nil,'rest').rows[1].id==301);a.isPlayer=true;M.recordDecision(a,{tick=302,selected='none'});assert(M.decisionPage(nil,'').nextId==302);M.importState({});assert(M.decisionPage(nil,'').retained==0 and M.decisionPage(nil,'').nextId==1)''')
 def test_existing_fact_pagination(self):
  run(memory()+'''for i=1,5100 do M.storeMemoryUnit({tick=i,description='x'}) end;local r=M.chroniclePage(nil,'');assert(r.retained==5000 and r.evicted==100 and r.oldest==101 and #r.rows==30 and r.rows[1].id==5100 and r.more);local next=M.chroniclePage(r.rows[30].id,'');assert(next.rows[1].id==5070)''')
 def test_authorization_wiring(self):
  h=src('HeelKawnWorld');w=src('WorldMemory');c=src('Conclave');ui=src('Chronicle')
  self.assertNotIn('logEvent:FireAllClients',w);self.assertIn('p.observerMode and (game:GetService("RunService"):IsStudio()',h);self.assertIn('WorldMemory.flushLogs(recipients)',h)
  self.assertIn('action=="chroniclePage" or action=="decisionPage"',h);self.assertIn('WorldMemory.recordDecision(person,person.observedDecision)',h);self.assertIn('WorldMemory.recordMeeting(k,m,data,tick,row)',c);self.assertIn('WorldMemory.recordMeeting(k,m,data,tick)',c)
  self.assertIn('selectedRow~=r or not authorized()',ui);self.assertIn('focusRequestId+=1;selectedRow=nil',ui);self.assertIn('filter=r.attempt',ui)
  run(translate(ui),False)
 def test_mode_remote_created_only_if_missing(self):
  run('''local created=0;local bus={FindFirstChild=function(_,k)if k~='HeelKawnMode' then return {} end end};game={GetService=function()return bus end};Instance={new=function(k)created=created+1;return {} end}\nlocal M=(function()\n'''+translate(src('WorldMemory'))+'\nend)()\nassert(created==1)')
class Learning(unittest.TestCase):
 def test_stale_witness_defers_but_fresh_contact_reopens_choice(self):
  f=extract(src('HeelKawnWorld'),'function Survival.studyDesires(p,desires,traits)','function Survival.studyAttempt(')
  run('''local simTick=100;local teacher=nil;local seen=0;local Survival={studyReady=function()return true end,studyReviewWitnesses=function(_,s)return s.intent end,studyTeacher=function()return teacher end,count=function(k)if k=='lessonDeferredNoNewContact' then seen=seen+1 end end};local w={teacher='old',teacherIdentity='b',tick=90,position={x=1,y=2,z=3},method='conversation_report'};local i={teacher='old',teacherIdentity='b',technique='axe',status='paused',since=90};local p={spark={study={intent=i,witnesses={axe=w}}}};local d={}\n'''+f+'''\nSurvival.studyDesires(p,d,{curiosity=.5});assert(#d==1);d={};w.searchExhaustedTick=90;Survival.studyDesires(p,d,{});assert(#d==0 and seen==1 and i.status=='paused');teacher={};Survival.studyDesires(p,d,{});assert(#d==1);teacher=nil;d={};w.tick=100;Survival.studyDesires(p,d,{});assert(#d==1);w.teacherIdentity='different';d={};Survival.studyDesires(p,d,{});assert(#d==0)''')
 def test_executor_marks_only_matching_witness(self):
  f=extract(src('HeelKawnWorld'),' local teacher=Survival.studyTeacher(p,i.teacher,i.teacherIdentity)',' if not Survival.studyReady(teacher)')
  run('''local simTick=100;local p={};local i={teacherIdentity='b',technique='axe',since=90};local w={teacherIdentity='b',tick=90,position={x=1,y=2,z=3}};local s={witnesses={axe=w}};local t={searched=true,searchTick=90};local Survival={studyTeacher=function()return nil end,studyPause=function(_,_,why)assert(why=='teacher_not_perceived')end};local a={};local move=function()error('must not repeat stale journey')end;local Vector3={new=function()return {}end}\nlocal function step()\n'''+f+'''\nend;step();assert(w.searchExhaustedTick==90);w.teacherIdentity='c';w.searchExhaustedTick=nil;step();assert(w.searchExhaustedTick==nil)''')
if __name__=='__main__':unittest.main(verbosity=2)
