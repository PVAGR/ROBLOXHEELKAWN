"""246 regression: production bridge with fixture model and actual adapted Luau modules."""
import json, hashlib, unittest, zipfile, tempfile, shutil, subprocess, sys
from pathlib import Path
from lua_test_harness import run, extract
from test243 import Inference,OllamaFixture,result
import test238 as old
import test244 as prev
import model_bridge as b
P=Path(__file__).resolve().parent
class Feedback(Inference):
 def test_pass_retried_with_explicit_nonempty_request(self):
  OllamaFixture.responses=[result('PASS'),result('LETTER\nNo new concern; check the next actual attempt.')];m=self.mind();r=m.infer('letter',old.packet(),self.backend)
  self.assertTrue(r['write']);self.assertEqual(r['text'],'No new concern; check the next actual attempt.');self.assertEqual(len(self.attempts(m)),2);self.assertIn('PASS',self.attempts(m)[0]['error']);self.assertIn('previous response',OllamaFixture.requests[1]['messages'][0]['content']);self.assertEqual(m.rows('SELECT status FROM traces')[0]['status'],'letter')
 def test_repeated_pass_is_failure_not_silence_or_fabrication(self):
  OllamaFixture.responses=[result('PASS'),result('PASS')];m=self.mind();self.assertRaises(ValueError,m.infer,'letter',old.packet(),self.backend);self.assertEqual(m.rows('SELECT status FROM traces')[0]['status'],'failed');self.assertEqual(len(self.attempts(m)),2)
 def test_no_silent_alternate_backend(self):
  m=self.mind();self.assertRaises(ValueError,m.infer,'letter',old.packet(),old.Fake({'write':False,'text':''}));self.assertEqual(m.rows('SELECT status FROM traces')[0]['status'],'failed')
 def test_action_advice_is_original_and_not_execution(self):
  OllamaFixture.responses=[result(json.dumps(old.PROPOSAL))];p=old.action();m=self.mind(p);r=m.infer('action',p,self.backend);self.assertEqual(r['advice'],old.PROPOSAL);self.assertEqual(r['traceId'],r['proposal']);row=m.rows('SELECT * FROM traces')[0];self.assertEqual(json.loads(row['raw']),r['advice']);self.assertIsNone(row['applied']);self.assertIsNone(row['outcome'])
 def test_current_advice_no_prior_prose(self):
  m=self.mind();m.infer('letter',old.packet(),old.Fake({'write':True,'text':'OLD MARKER'}));q=old.packet(tick=20);q['previousLetter']={'tick':10,'text':'OLD MARKER'};OllamaFixture.responses=[result('LETTER\nCurrent observation only.')];m.infer('letter',q,self.backend);sent=OllamaFixture.requests[-1]['messages'];self.assertNotIn('OLD MARKER',sent[1]['content']);self.assertIn('hunger=fullness',sent[0]['content']);self.assertIn('possible remedy',sent[0]['content'])
class World(unittest.TestCase):
 def test_board_retains_repeated_reports_and_rejects_empty(self):
  run(old.PRE+'''local p=person('a');local s=C.new();local r=C.begin(s,p,1,0);local response={write=true,text='Observed concern',model='qwen',traceId=string.rep('b',32),contextDigest=string.rep('c',64)};assert(C.finish(s,r,response,1,true));r=C.begin(s,p,2,50);assert(C.finish(s,r,response,51,true));assert(#s.rows==2 and s.rows[2].repeated and s.repeated==1);r=C.begin(s,p,3,100);assert(not C.finish(s,r,{write=false,text='',model='qwen'},101,true));assert(s.errors==1 and s.silence==0 and #s.rows==2);assert(C.restore(C.new(),C.export(s)))''')
 def test_proposal_history_actual_callback_and_outcomes(self):
  run(old.PRE+'''local s=C.new();local p=person('a');local opts={{type='mine',weight=10},{type='forage',weight=1}};local id=string.rep('b',32);local response={focus='forage',proposal=id,traceId=id,contextDigest=string.rep('c',64),model='qwen',advice={action='forage',goal='fruit',prediction='maybe berries',reflection='prior stone'}};B.proposalObserver=function(payload,result,village)assert(C.recordProposal(s,payload,result,village)) end;B.proposalStatus=function(id,status)C.proposalStatus(s,id,status)end;B.request=function()return response end;B.advice(p,opts,10,C,'clear');cb();assert(#s.proposals==1 and #s.rows==0 and s.proposals[1].text:find('maybe berries',1,true));assert(C.page(s,nil,'founding','proposals').total==1);assert(C.page(s,nil,'founding').total==0);assert(s.proposals[1].proposalStatus=='Generated; application not confirmed');local focus,proposal=B.advice(p,opts,11,C,'clear');assert(focus=='forage' and proposal==id);p.task={type='forage'};assert(B.attachDecision(p,p.task,proposal,focus,11));assert(s.proposals[1].proposalStatus:find('Applied'));B.outcome(p,'forage',true,12);assert(s.proposals[1].proposalStatus=='Observed success at tick 12');assert(not C.recordProposal(s,s.proposals[1].evidence,response,'founding'))''')
 def test_stale_proposal_visible_but_not_applied(self):
  run(old.PRE+'''local s=C.new();local p=person('a');local opts={{type='mine',weight=10},{type='forage',weight=1}};local id=string.rep('b',32);B.proposalObserver=function(payload,result,village)C.recordProposal(s,payload,result,village)end;B.proposalStatus=function(id,status)C.proposalStatus(s,id,status)end;B.request=function()return {focus='forage',proposal=id,traceId=id,contextDigest=string.rep('c',64),model='qwen',advice={action='forage',goal='fruit',prediction='maybe berries',reflection='prior stone'}}end;B.advice(p,opts,10,C,'clear');cb();assert(not B.advice(p,opts,11,C,'rain'));assert(#s.proposals==1 and s.proposals[1].proposalStatus:find('Not applied') and #B.receipts(p)==0)''')
 def test_proposal_bounds_separate_from_reports(self):
  run(old.PRE+'''local s=C.new();local p=person('a');for i=1,300 do local r={focus='mine',traceId=string.format('%032x',i),contextDigest=string.rep('c',64),model='qwen',advice={action='mine',goal='stone',prediction='maybe',reflection='observed'}};r.proposal=r.traceId;assert(C.recordProposal(s,C.snapshot(p,i,{}),r,'founding')) end;assert(#s.proposals==256 and s.proposalEvicted==44 and #s.rows==0);local pg=C.page(s,nil,'founding','proposals');assert(#pg.rows==8 and pg.rows[1].id==300 and pg.nextBefore==293);assert(C.page(s,293,'founding','proposals').rows[1].id==292);assert(C.page(s,nil,'other','proposals').total==0)''')
 def test_missing_meeting_feedback_explicit_no_fake_report(self):
  run(prev.MEETING_PRE+'''B.request=function()return reply('',false)end;assert(step(10));cb();assert(not step(11));assert(not s.meeting and not B.meetingActive and #s.rows==0 and s.status:find('feedback missing'))''')
 def test_readable_export(self):
  with tempfile.TemporaryDirectory() as d:
   p=Path(d);m=b.ResidentMind(p/'Resident_Minds',old.action());m.infer('action',old.action(),old.Fake(old.PROPOSAL));m.infer('letter',old.packet(),old.Fake({'write':True,'text':'Fixture report'}));shutil.copy(P/'EXPORT_ADVICE.py',p);subprocess.run([sys.executable,str(p/'EXPORT_ADVICE.py')],check=True,capture_output=True);text=(p/'RESIDENT_ADVICE.txt').read_text();self.assertIn('Gather fruit',text);self.assertIn('Fixture report',text);self.assertIn('Application tick: not confirmed',text)
 def test_manifest_and_only_intended_code_changes(self):
  m=json.loads((P/'MANIFEST_246.json').read_text());self.assertEqual(m['unchanged_scripts'],42);self.assertEqual(len(m['changed_scripts']),4);self.assertEqual(hashlib.sha256((P/'HeelKawn_246_Open_Advice.rbxlx').read_bytes()).hexdigest(),m['candidate_sha256']);run((P/'CreatorBoardUI.luau').read_text(),False)
  with zipfile.ZipFile(P.parent/'GPT_HEELKAWN_245_IMPLEMENTATION.zip') as z:
   for name in z.namelist():
    if name.startswith('Genesis_Source/') and name.endswith('.py'):self.assertEqual(z.read(name),(P/name).read_bytes())
   for k,h in m['source_sha256'].items():self.assertEqual(hashlib.sha256((P/'Complete_Embedded_Source'/(k+'.luau')).read_bytes()).hexdigest(),h)
   # No changes to physical, planning, construction or safety logic in the world script.
   w=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text();o=z.read('Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').decode()
   self.assertEqual(extract(w,'function Survival.effectiveSpeed(requested)','function Survival.motionSpeed(base)'),extract(o,'function Survival.effectiveSpeed(requested)','function Survival.motionSpeed(base)'))
if __name__=='__main__':unittest.main(verbosity=2)
