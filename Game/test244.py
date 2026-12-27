"""Run actual portable source paths; no native Roblox or real Qwen available here."""
import unittest, tempfile, json, hashlib, zipfile
from pathlib import Path
from lxml import etree as E
from lua_test_harness import run, extract, translate
import model_bridge as b
import test238 as old
from test243 import Inference, OllamaFixture, result
P=Path(__file__).resolve().parent
W=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
C=(P/'CreatorBoard.luau').read_text()
PRE=old.PRE
MEETING_PRE=PRE+'''local s=C.new();local a=person('a');local b=person('b');a.task={type='gatheringVisit'};b.task={type='gatheringVisit'}
local rows={{person=a,task=a.task,identity='a',name='a',componentId=5,incarnation='hall',village='founding'},{person=b,task=b.task,identity='b',name='b',componentId=5,incarnation='hall',village='founding'}}
local events={};local function emit(k,m,d) events[#events+1]={k=k,d=d} end
local function valid(x,m)return x.person.alive and x.task==x.person.task and x.componentId==m.componentId end
local function step(t,attendees)return C.meetingStep(s,attendees or rows,t,B,'clear',valid,emit)end
local function reply(text,write)return {write=write,text=text,model='qwen3.5:9b',traceId=string.rep('b',32),contextDigest=string.rep('c',64)}end
'''
class BoardTests(unittest.TestCase):
 def test_full_meeting_two_contributors_report_original_words(self):
  run(MEETING_PRE+'''local i=0;B.request=function(k,p)i=i+1;assert(k=='letter');assert(#p.meeting.participants==2)
 if i==1 then assert(p.identity=='a' and #p.meeting.turns==0);return reply('Concern A',true) end
 if i==2 then assert(p.identity=='b' and p.meeting.turns[1].text=='Concern A');return reply('Different view',true) end
 assert(p.identity=='a' and p.meeting.phase=='report' and #p.meeting.turns==2);return reply('  Unresolved concern; different proposal.  ',true) end
 assert(step(10) and #s.rows==0 and not B.available('action'));cb();assert(step(11));cb();assert(step(12));cb();assert(not step(13));assert(#s.rows==1 and s.rows[1].text=='  Unresolved concern; different proposal.  ' and #s.rows[1].evidence.meeting.turns==2 and s.rows[1].observedTick==12 and not s.meeting and not B.meetingActive and a.task.meetingDone and b.task.meetingDone);assert(events[1].k=='start' and events[2].k=='turn' and events[3].k=='turn' and events[4].k=='report' and events[5].k=='end');assert(C.restore(C.new(),C.export(s)))''')
 def test_no_meeting_with_one_person_or_separate_sites(self):
  run(MEETING_PRE+'''assert(not step(10,{rows[1]}));rows[2].componentId=6;assert(not step(11));assert(not s.meeting and #s.rows==0)''')
 def test_departure_discards_unheard_turn_and_unlocks(self):
  run(MEETING_PRE+'''B.request=function()return reply('Unheard',true)end;assert(step(10));b.task=nil;assert(not step(11));assert(not s.meeting and not B.meetingActive);cb();assert(#s.rows==0 and #events==2 and events[2].k=='end' and B.available('action'))''')
 def test_expiry_discards_late_response(self):
  run(MEETING_PRE+'''B.request=function()return reply('Late',true)end;assert(step(10));now=241;assert(not step(11));cb();assert(#s.rows==0 and not B.meetingActive)''')
 def test_silence_no_fabrication(self):
  run(MEETING_PRE+'''B.request=function()return reply('',false)end;assert(step(10));cb();assert(step(11));cb();assert(not step(12));assert(#s.rows==0 and #events==2 and not B.meetingActive)''')
 def test_reporter_can_decline_and_other_may_write(self):
  run(MEETING_PRE+'''local i=0;B.request=function(k,p)i=i+1;if i<=2 then return reply(p.identity,true) elseif i==3 then assert(p.identity=='a');return reply('',false) else assert(p.identity=='b' and p.meeting.phase=='report');return reply('Report by B',true) end end;assert(step(10));cb();assert(step(11));cb();assert(step(12));cb();assert(step(13));assert(step(14));cb();assert(not step(15));assert(#s.rows==1 and s.rows[1].authorId=='b')''')
 def test_repeat_exact_letter_not_reposted(self):
  run(PRE+'''local p=person('p');local s=C.new();local r=C.begin(s,p,10,0);local response={write=true,text='Exact repeated letter',model='qwen'};assert(C.finish(s,r,response,0,true));r=C.begin(s,p,20,130);assert(C.finish(s,r,response,130,true));assert(#s.rows==1 and C.page(s,nil).repeated==1)''')
 def test_snapshot_real_blocker_and_all_inventory_fields(self):
  run(PRE+'''local p=person('p');p.spark.projects={shelter={reason='Improve home',detail='Uneven terrain',status='blocked',blocker={reason='Uneven terrain',code='terrain'},failures=3}};p.spark.terrainPreparation={stage='prepare',remainingCuts=2,requiredMaterials={wood=3}};p.inventory={wood=0,food=2,tools={{type='woodLeveler',durability=11,maxDurability=60}}};for i=1,25 do p.inventory['item'..i]=i end
 local v=C.snapshot(p,10,{{authorId='p',observedTick=2,text='stale prose'}});assert(v.projects.shelter.detail=='Uneven terrain' and v.projects.shelter.purpose=='Improve home' and v.projects.shelter.blocker.code=='terrain' and v.ownInventory.wood==0 and v.ownInventory.item25==25 and v.tools[1].type=='woodLeveler' and v.terrainPreparation.remainingCuts==2 and v.previousLetter.text==nil)''')
class BridgeTests(unittest.TestCase):
 def setUp(self): self.temp=tempfile.TemporaryDirectory();self.addCleanup(self.temp.cleanup);self.root=self.temp.name
 def packet(self,id='a',phase='turn',turns=None,tick=10):
  return {**old.packet(id,tick),'meeting':{'id':'m1','phase':phase,'componentId':5,'participants':[{'identity':'a','name':'a'},{'identity':'b','name':'b'}],'turns':turns or []}}
 def infer(self,p,text):
  b.validate('letter',p);backend=old.Fake({'write':bool(text),'text':text});r=b.ResidentMind(self.root,p).infer('letter',p,backend);return r,backend
 def turn(self,id,text,tick,prior):
  p=self.packet(id,turns=prior,tick=tick);r,_=self.infer(p,text);return {'identity':id,'name':id,'text':text,'traceId':r['traceId'],'contextDigest':r['contextDigest'],'tick':tick}
 def test_meeting_real_trace_and_sequential_shared_contribution(self):
  a=self.turn('a','A observed a blocker',10,[]);bb=self.turn('b','B disagrees',11,[a]);p=self.packet('a','report',[a,bb],12);r,f=self.infer(p,'Unresolved: differing views.');self.assertEqual(r['text'],'Unresolved: differing views.');msgs=f.calls[0][0];self.assertIn('preserve disagreements',msgs[0]['content']);self.assertEqual(json.loads(msgs[1]['content'])['observation']['meeting']['turns'],[a,bb]);self.assertEqual(b.ResidentMind(self.root,p).rows('SELECT status FROM traces ORDER BY tick')[-1]['status'],'meeting_report')
 def test_forged_turn_rejected(self):
  a=self.turn('a','Real',10,[]);p=self.packet('b',turns=[{**a,'text':'Forged'}],tick=11);self.assertRaises(ValueError,self.infer,p,'reply')
 def test_no_single_speaker_report_or_duplicate_turn(self):
  a=self.turn('a','Real',10,[]);self.assertRaises(ValueError,b.validate,'letter',self.packet('a','report',[a],11));self.assertRaises(ValueError,b.validate,'letter',self.packet('a',turns=[a],tick=11))
 def test_no_old_prose_and_correct_need_polarity(self):
  p=old.packet();m=b.ResidentMind(self.root,p);m.infer('letter',p,old.Fake({'write':True,'text':'OUTDATED COPY MARKER'}));q={**old.packet(tick=20),'previousLetter':{'tick':10,'text':'OUTDATED COPY MARKER'}};f=old.Fake({'write':False,'text':''});m.infer('letter',q,f);messages=f.calls[0][0];self.assertIn('hunger=fullness',messages[0]['content']);self.assertIn('1 is satisfied',messages[0]['content']);self.assertNotIn('OUTDATED COPY MARKER',messages[1]['content']);self.assertIn('unresolved',messages[0]['content'])
 def test_empty_lua_turn_object_normalized(self):
  p=self.packet();p['meeting']['turns']={};b.validate('letter',p);self.assertEqual(p['meeting']['turns'],[])
class MeetingTransport(unittest.TestCase):
 def test_websocket_meeting_roundtrip(self):
  import threading,time
  from http.server import ThreadingHTTPServer
  from studio_transport import start
  from websockets.sync.client import connect
  with tempfile.TemporaryDirectory() as root:
   OllamaFixture.requests=[];OllamaFixture.responses=[result('LETTER\nFirst fixture concern'),result('LETTER\nSecond fixture concern'),result('LETTER\nTwo distinct concerns remain.')]
   http=ThreadingHTTPServer(('127.0.0.1',0),OllamaFixture);threading.Thread(target=http.serve_forever,daemon=True).start();self.addCleanup(http.server_close);self.addCleanup(http.shutdown)
   backend=type('FixtureBackend',(b.Backend,),{'base':'http://127.0.0.1:'+str(http.server_port)})
   server=start(b.Service(root,backend,'fixture-digest'),0);self.addCleanup(server.shutdown)
   with connect('ws://127.0.0.1:'+str(server.socket.getsockname()[1]),proxy=None) as ws:
    def post(path,data):
     ws.send(json.dumps({'id':'fixture','path':path,'data':data}));return json.loads(ws.recv(timeout=3))['result']
    def call(identity,phase,tick,turns):
     packet={**old.packet(identity,tick),'meeting':{'id':'transport-meeting','phase':phase,'componentId':5,'participants':[{'identity':'a','name':'a'},{'identity':'b','name':'b'}],'turns':turns}}
     job=post('submit',{'kind':'letter','record':packet})
     for _ in range(150):
      r=post('poll',job)
      if not r.get('pending'):return r
      time.sleep(.02)
     self.fail('fixture timed out')
    def turn(identity,tick,prior):
     r=call(identity,'turn',tick,prior);return {'identity':identity,'name':identity,'text':r['text'],'traceId':r['traceId'],'contextDigest':r['contextDigest'],'tick':tick}
    a=turn('a',10,[]);bb=turn('b',11,[a]);r=call('a','report',12,[a,bb]);self.assertEqual(r['text'],'Two distinct concerns remain.');self.assertEqual(len(OllamaFixture.requests),3);self.assertIn('First fixture concern',OllamaFixture.requests[1]['messages'][1]['content'])
class RecoveryTests(unittest.TestCase):
 def pre(self):return '''Survival={count=function(k)counts[k]=(counts[k] or 0)+1 end};counts={};simTick=0;local p={task={type='construct'},spark={},sparkState=function(self)return self.spark end,sparkEvent=function(self,t,k,d)self.event=d end,sparkProjectStatus=function(self,t,k,status,r)self.projectStatus=status end};local t=p.task;local m={};Survival.routeStop=function(x)x.stopped=true end;Survival.recordWorkOutcome=function(p,k,success,stage)p.failure=not success end;Survival.deferReserveFood=function()end;Survival.deferResource=function()end;Survival.deferFurnishingSite=function()end;Survival.abilityBlocked=function()end;Survival.rememberPlacementTimeout=function()end;Construction={getComponent=function()return nil end};\n'''+extract(W,'Survival.stallTravelKinds=','function Survival.observeTaskMotion(p,t)')+extract(W,'function Survival.noteJourneyFailure(p,reason)','function Survival.facilityFailed(p,c,reason)')
 def test_no_progress_releases_task_and_defers(self):run(self.pre()+'''assert(not Survival.recoverStalledTravel(p,t,m,false,true,false));simTick=95;assert(not Survival.recoverStalledTravel(p,t,m,false,false,true));simTick=96;assert(Survival.recoverStalledTravel(p,t,m,false,false,true));assert(not p.task and p.stopped and p.failure and p.projectStatus=='paused' and p.stallRetry.construct==256 and p.spark.lastStallRecovery.tick==96)''')
 def test_moving_rest_and_critical_food_not_canceled(self):run(self.pre()+'''assert(not Survival.recoverStalledTravel(p,t,m,false,true,false));simTick=80;assert(not Survival.recoverStalledTravel(p,t,m,true,true,false));simTick=130;assert(not Survival.recoverStalledTravel(p,t,m,false,true,false));t.type='bedRest';simTick=300;assert(not Survival.recoverStalledTravel(p,t,m,false,true,false));t.type='personalStorage';t.foodReserve=true;assert(not Survival.recoverStalledTravel(p,t,m,false,true,false));assert(p.task==t)''')
 def test_repeated_observed_failure_backoff_not_per_tick(self):run(self.pre()+'''Survival.noteJourneyFailure(p,'no_progress');Survival.noteJourneyFailure(p,'no_progress');assert(p.journeyFailures.construct.count==1);for i=1,2 do simTick=simTick+50;p.task={type='construct'};Survival.noteJourneyFailure(p,'no_progress')end;assert(p.journeyFailures.construct.count==3 and p.stallRetry.construct==260 and p.stallOrdinaryUntil==180 and counts.repeatedJourneyReconsidered==1)''')
 def test_hall_one_paid_component_guard_and_provenance(self):
  for part in [('function Survival.gatheringFunds(p,kind)','function Survival.gatheringExperience(p)'),('function Survival.gatheringExperience(p)','function Survival.gatheringVisitStep(p,t)'),('function Survival.gatheringVisitStep(p,t)','-- 131:'),('function HKDiag.meetingAttendees()','function HKDiag.schedulerFault(err)')]:run(translate(extract(W,*part)),False)
  self.assertIn('kind=="gathering_hall" and 8 or 4',W);self.assertIn('#Construction.getByType(kind)>0',W);self.assertIn('Survival.gatheringSiteValid(actor,pos,kind)',W);self.assertIn('Construction.placeComponent(p,t.kind,t.site',W);self.assertIn('Construction.advanceProgress(c.id,0.25)',W);self.assertIn('Survival.stationContact(p,c,c.type,7)',extract(W,'function HKDiag.meetingValid','function HKDiag.meetingEvent'));self.assertIn('Survival.prepareSite(person,t,anchor,acceptSite,barrier)',W)
 def test_hall_cost_reserve_and_duplicate_guard(self):
  prefix="""Survival={groupSupplyReserve=function()return 5 end};Construction={getByType=function()return {1} end};local p={inventory={wood=12}};"""
  run(prefix+extract(W,'function Survival.gatheringFunds(p,kind)','function Survival.gatheringExperience(p)')+extract(W,'function Survival.gatheringSiteValid(p,pos,kind)','function Survival.gatheringOption(p')+"""assert(not Survival.gatheringFunds(p,'gathering_hall'));p.inventory.wood=13;assert(Survival.gatheringFunds(p,'gathering_hall'));assert(not Survival.gatheringSiteValid(p,nil,'gathering_hall'));p.settlementId='other';assert(not Survival.gatheringSiteValid(p,nil,'gathering_hall'))""")
 def test_manifest_xml_and_ui(self):
  m=json.loads((P/'MANIFEST_244.json').read_text());self.assertEqual(m['unchanged_scripts'],40);self.assertEqual(len(m['changed_scripts']),6)
  for k,h in m['source_sha256'].items():self.assertEqual(hashlib.sha256((P/'Complete_Embedded_Source'/(k+'.luau')).read_bytes()).hexdigest(),h)
  xml=P/'HeelKawn_244_Village_Deliberation.rbxlx';self.assertEqual(hashlib.sha256(xml.read_bytes()).hexdigest(),m['candidate_sha256']);self.assertEqual(E.parse(str(xml)).xpath('//Item[@class="HttpService"]/Properties/bool[@name="HttpEnabled"]')[0].text,'true');run((P/'CreatorBoardUI.luau').read_text(),False)
if __name__=='__main__':unittest.main(verbosity=2)
