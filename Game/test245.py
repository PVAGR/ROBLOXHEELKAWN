"""Production excerpts, local mock transport, and archive preservation; no native Studio/Qwen."""
import hashlib,json,tempfile,unittest,zipfile
from pathlib import Path
from lxml import etree as E
from lua_test_harness import run,extract,translate
import model_bridge as b
import test238 as old
import test244 as prev
from test243 import Inference,OllamaFixture,result
P=Path(__file__).resolve().parent
W=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
PER=(P/'Complete_Embedded_Source/ServerStorage/HeelKawn/Person.luau').read_text()
class FocusInference(Inference):
 def test_500_fallback_then_letter(self):
  OllamaFixture.responses=[(500,{'error':'runner failed fixture'}),result('LETTER\nFixture')];m=self.mind();r=m.infer('letter',old.packet(),self.backend);self.assertEqual(r['text'],'Fixture');a=self.attempts(m);self.assertEqual(len(a),2);self.assertIn('runner failed fixture',a[0]['error']);self.assertFalse(OllamaFixture.requests[0]['think']);self.assertFalse(OllamaFixture.requests[1]['think']);self.assertGreater(OllamaFixture.requests[1]['options']['num_predict'],OllamaFixture.requests[0]['options']['num_predict'])
 def test_fast_action_first_pass_and_timing(self):
  OllamaFixture.responses=[result(json.dumps(old.PROPOSAL))];p=old.action();m=self.mind(p);r=m.infer('action',p,self.backend);self.assertEqual(r['focus'],'forage');self.assertEqual(len(OllamaFixture.requests),1);req=OllamaFixture.requests[0];self.assertFalse(req['think']);self.assertEqual(req['options']['num_predict'],512);self.assertEqual(req['model'],b.MODEL);self.assertGreaterEqual(self.attempts(m)[0]['elapsed'],0)
 def test_length_retry_has_larger_non_thinking_budget(self):
  OllamaFixture.responses=[result('LETTER\nIncomplete','length'),result('LETTER\nComplete new output')];r=self.mind().infer('letter',old.packet(),self.backend);self.assertEqual(r['text'],'Complete new output');self.assertEqual([q['options']['num_predict'] for q in OllamaFixture.requests],[1024,2048]);self.assertTrue(all(q['think'] is False for q in OllamaFixture.requests))
 def test_compact_action_keeps_current_observation_and_cost(self):
  m=self.mind();p={**old.action(),'materialCosts':{'chest':{'wood':4}},'ownInventory':{'wood':5}};b.validate('action',p);OllamaFixture.responses=[result(json.dumps(old.PROPOSAL))];r=m.infer('action',p,self.backend);sent=json.loads(OllamaFixture.requests[0]['messages'][1]['content']);self.assertEqual(sent['observation']['materialCosts'],p['materialCosts']);self.assertEqual(sent['observation']['ownInventory'],p['ownInventory']);self.assertIn('earlier observations',OllamaFixture.requests[0]['messages'][0]['content']);self.assertEqual(json.loads(m.rows('SELECT packet FROM traces')[0]['packet'])['observation'],p)
class Continuity(unittest.TestCase):
 def test_missing_accessible_classifier_and_legacy_retry(self):
  f=extract(W,'function Survival.abilityRetry(p,kind)','function Survival.abilityBlocked(p,kind,reason)')
  classifier=extract(PER,' function R.blocker(reason)',' function R.recordBlock(q,tick,reason)')
  run('local R={};'+classifier+'''\nassert(R.blocker('Missing accessible wood')=='missing_material');assert(R.blocker('Uneven terrain')=='unsuitable_terrain');simTick=20;local reopened=0;Survival={count=function(k)if k=='materialBlockerReopened' then reopened=reopened+1 end end};Construction={getComponentType=function(k)return k=='chest' and {cost={wood=4}} or nil end};Person={Reason={dependencySignature=function()return 'same' end}};local p={inventory={wood=3},spark={projects={chest={}},blockedCapabilities={chest={reason='Missing accessible wood',code='unclassified',retryTick=100,signature='same'}}},sparkState=function(self)return self.spark end};'''+f+'''\nassert(not Survival.abilityRetry(p,'chest'));assert(p.spark.blockedCapabilities.chest.code=='missing_material');p.inventory.wood=5;assert(Survival.abilityRetry(p,'chest'));assert(not p.spark.blockedCapabilities.chest and reopened==1 and p.spark.projects.chest.reconsideration.tick==20);assert(p.inventory.wood==5);p.spark.blockedCapabilities.chest={reason='No suitable furniture site',code='structural_conflict',retryTick=100};assert(not Survival.abilityRetry(p,'chest'))''')
 def test_cost_evidence_and_changed_blocker_letter_opportunity(self):
  run(old.PRE+'''local p=person('a');local s=C.new();p.spark.projects={chest={status='blocked',detail='Missing accessible wood'}};C.costProvider=function(kind)if kind=='chest' then return {wood=4} end end;local r=C.begin(s,p,10,0);assert(r.snapshot.materialCosts.chest.wood==4);assert(C.finish(s,r,{write=false,text='',model='qwen'},0,true));assert(not C.choose(s,{p},59));assert(not C.choose(s,{p},70));p.spark.projects.chest.detail='No suitable furniture site';assert(C.choose(s,{p},70)==p);assert(C.choose(s,{p},250)==p)''')
 def test_action_fairness_no_wait_for_absent_resident(self):
  run(old.PRE+'''local p=person('a');local q=person('b');local opts={{type='mine',weight=1},{type='forage',weight=1}};B.request=function()return {focus='mine',proposal=string.rep('b',32)}end;B.advice(p,opts,10,C,'clear');B.advice(q,opts,10,C,'clear');assert(B.stats.requested==1);cb();now=45;assert(B.pendingReview(p,12,'clear'));local a=B.advice(p,opts,12,C,'clear');assert(a=='mine');B.advice(q,opts,13,C,'clear');assert(B.stats.requested==2);cb();assert(B.pendingReview(q,14,'clear'));assert(not B.pendingReview(q,14,'rain'));assert(B.stats.received==2)''')
 def test_actual_fair_turn_defers_repeated_actor_for_recent_peer(self):
  run(old.PRE+'''local p=person('a');local q=person('b');local opts={{type='mine',weight=1},{type='forage',weight=1}};B.request=function()return {}end;B.advice(p,opts,1,C,'clear');now=46;B.advice(q,opts,100,C,'clear');cb();now=48;B.advice(p,opts,101,C,'clear');assert(B.stats.requested==1);B.advice(q,opts,101,C,'clear');assert(B.stats.requested==2);cb();now=100;B.advice(q,opts,200,C,'clear');assert(B.stats.requested==3)''')
 def test_meeting_priority_bounded_and_no_forced_response(self):
  run(prev.MEETING_PRE+'''assert(B.reserve('action'));assert(step(10));assert(not s.meeting and B.meetingWantedUntil==12);B.release();assert(not B.available('action'));assert(step(11));assert(s.meeting and B.meetingActive);B.request=function()return reply('',false)end;cb();assert(step(12));cb();assert(not step(13));assert(not B.meetingActive and not B.meetingWantedUntil and #s.rows==0)''')
 def test_computational_wait_not_counted_as_stalled_physics(self):
  run(prev.RecoveryTests().pre()+'''assert(not Survival.recoverStalledTravel(p,t,m,false,true,false));p.navigationState='budget_wait';p.navigation={awaitingStanding=true};simTick=300;assert(not Survival.recoverStalledTravel(p,t,m,false,false,true));assert(p.task==t and not p.failure);p.navigationState='retry_wait';p.navigation=nil;assert(not Survival.recoverStalledTravel(p,t,m,false,false,true));simTick=396;assert(Survival.recoverStalledTravel(p,t,m,false,false,true));assert(not p.task)''')
 def test_three_expired_tasks_backoff_real_function(self):
  f=extract(W,'function Survival.expireLivingTask(p)','-- ---- Social bonds & families')
  run(prev.RecoveryTests().pre()+'''\nConfig={CONSTRUCT_TASK_TIMEOUT=50};Survival.standingDeferred=function()return false end;Survival.progressingConstruction=function()return false end;Survival.finishTaskTransition=function()end;setConstructStatus=function()end;p.taskStart=0;'''+f+'''\nfor i=1,3 do p.task={type='construct'};p.taskStart=(i-1)*70;simTick=p.taskStart+51;assert(Survival.expireLivingTask(p));assert(not p.task) end;assert(p.journeyFailures.construct.count==3 and p.stallRetry.construct==simTick+160 and counts.repeatedJourneyReconsidered==1);p.task={type='construct'};p.taskStart=simTick;simTick=simTick+51;Survival.standingDeferred=function()return true end;assert(Survival.expireLivingTask(p));assert(p.journeyFailures.construct.count==3)''')
 def test_bounded_recall_preserves_all_outcomes_and_contrast(self):
  with tempfile.TemporaryDirectory() as root:
   m=b.ResidentMind(root,old.packet());j=m.judgment
   with m.db() as c:
    c.executemany('INSERT INTO gut_decisions(id,created,context,choice,rationale,expected) VALUES(?,?,?,?,?,?)',[(i,0,'wood forest work','chop','reason','expect') for i in range(1,701)])
    c.executemany('INSERT INTO gut_outcomes(decision,created,verdict,observation) VALUES(?,?,?,?)',[(i,0,'success' if i%2 else 'failure','observed') for i in range(1,701)])
   rows=j.packet('wood forest',4);self.assertEqual({r['verdict'] for r in rows},{'success','failure'});self.assertTrue(all(int(r['ref'].split(':')[1])>188 for r in rows));self.assertEqual(len(j.history()),700);self.assertEqual(j.get(1)['verdict'],'success')
 def test_manifest_preserves_world_genesis_and_safety(self):
  m=json.loads((P/'MANIFEST_245.json').read_text());self.assertEqual(m['unchanged_scripts'],41);self.assertEqual(len(m['changed_scripts']),5)
  for k,h in m['source_sha256'].items():self.assertEqual(hashlib.sha256((P/'Complete_Embedded_Source'/(k+'.luau')).read_bytes()).hexdigest(),h)
  xml=P/'HeelKawn_245_Continuity_Focus.rbxlx';self.assertEqual(hashlib.sha256(xml.read_bytes()).hexdigest(),m['candidate_sha256']);self.assertEqual(E.parse(str(xml)).xpath('//Item[@class="HttpService"]/Properties/bool[@name="HttpEnabled"]')[0].text,'true')
  with zipfile.ZipFile(P.parent/'GPT_HEELKAWN_244_IMPLEMENTATION.zip') as z:
   for name in z.namelist():
    if name.startswith('Genesis_Source/') and name.endswith('.py'):self.assertEqual(z.read(name),(P/name).read_bytes())
   original=z.read('Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').decode();self.assertEqual(extract(W,'function Survival.effectiveSpeed(requested)','function Survival.motionSpeed(base)'),extract(original,'function Survival.effectiveSpeed(requested)','function Survival.motionSpeed(base)'))
  self.assertIn('HKDiag.genesis.pendingReview(person,simTick,currentWeather)',W)
  run(extract((P/'Complete_Embedded_Source/StarterPlayer/StarterPlayerScripts/HeelKawnObserver.luau').read_text(),'local runtimeVal =','local modeVal ='),False)
if __name__=='__main__':unittest.main(verbosity=2)
