"""247 tests of actual board module and bridge with fixture model, not native Roblox."""
import json, hashlib, unittest, zipfile, tempfile, subprocess, sys, shutil
from pathlib import Path
from lua_test_harness import run
from test243 import Inference,OllamaFixture,result
import test238 as old
import test244 as prev
import model_bridge as b
P=Path(__file__).resolve().parent
class Feedback(Inference):
 def test_significant_advice_exact_and_ledger(self):
  report='Five wood available; chest cost four. Test whether the blocked recipe can use personal inventory.'
  OllamaFixture.responses=[result('ADVICE materials\n'+report)]
  p={**old.packet(),'materialCosts':{'chest':{'wood':4}},'ownInventory':{'wood':5}}
  m=self.mind(p);r=m.infer('letter',p,self.backend)
  self.assertEqual(r['adviceTopic'],'materials');self.assertEqual(r['text'],report)
  self.assertEqual(json.loads(m.rows('SELECT raw FROM traces')[0]['raw'])['adviceTopic'],'materials')
  self.assertIn('specific possible remedy',OllamaFixture.requests[0]['messages'][0]['content'])
  self.assertEqual(self.attempts(m)[0]['raw'],'ADVICE materials\n'+report)
 def test_routine_observation_is_original_and_archived(self):
  OllamaFixture.responses=[result('OBSERVATION\nNo new issue observed.')];m=self.mind();r=m.infer('letter',old.packet(),self.backend)
  self.assertEqual(r['adviceTopic'],'observation');self.assertTrue(r['write']);self.assertEqual(m.rows('SELECT status FROM traces')[0]['status'],'letter')
 def test_invalid_topic_retry_not_fabrication(self):
  OllamaFixture.responses=[result('ADVICE invented\nProblem'),result('ADVICE terrain\nObserved uneven ground; test a leveler.')];m=self.mind();r=m.infer('letter',old.packet(),self.backend)
  self.assertEqual(r['adviceTopic'],'terrain');self.assertEqual(len(self.attempts(m)),2)
 def test_legacy_letter_remains_unclassified(self):
  OllamaFixture.responses=[result('LETTER\nA legacy report.')];r=self.mind().infer('letter',old.packet(),self.backend);self.assertNotIn('adviceTopic',r);self.assertEqual(r['text'],'A legacy report.')
 def test_meeting_does_not_accept_advice_envelope(self):
  self.assertRaises(ValueError,b.parse_report,'ADVICE navigation\ntest',True)
  self.assertEqual(b.parse_report('LETTER\nContribution',True),{'write':True,'text':'Contribution'})
 def test_pass_does_not_become_observation(self):
  OllamaFixture.responses=[result('PASS'),result('PASS')];m=self.mind();self.assertRaises(ValueError,m.infer,'letter',old.packet(),self.backend);self.assertEqual(m.rows('SELECT status FROM traces')[0]['status'],'failed')
class Board(unittest.TestCase):
 def test_issue_group_latest_and_all_reports_exact(self):
  run(old.PRE+'''local s=C.new();local a=person('a');local b=person('b');local function add(p,t,topic,txt)
 local r=C.begin(s,p,t,t*100);assert(C.finish(s,r,{write=true,text=txt,adviceTopic=topic,model='qwen'},t*100+1,true)) end
 add(a,1,'terrain','First slope');add(b,2,'terrain','Second slope');add(a,3,'observation','Routine');add(a,4,'storage','Chest problem');add(b,5,'terrain','Latest slope');
 local pg=C.page(s,nil,'founding','advice');assert(pg.total==2 and pg.reportCount==5 and pg.observations==1);assert(pg.rows[1].issueTopic=='terrain' and pg.rows[1].relatedCount==3 and pg.rows[1].text=='Latest slope');assert(pg.rows[2].text=='Chest problem');assert(#s.rows==5 and s.rows[1].text=='First slope' and s.rows[1].issueTopic==nil);assert(C.page(s,nil,'founding','letters').rows[3].text=='Routine');assert(C.page(s,nil,'other','advice').total==0);assert(C.page(s,nil,'founding','proposals').total==0);
 local restored=C.new();assert(C.restore(restored,C.export(s)));assert(C.page(restored,nil,'founding','advice').rows[1].relatedCount==3)''')
 def test_issue_group_pagination_legacy_meeting(self):
  run(old.PRE+'''local s=C.new();local p=person('a');local topics={'navigation','terrain','construction','materials','storage','food','shelter','forestry','gathering','coordination','tools','learning','economy','other'};for i,t in ipairs(topics) do local r=C.begin(s,p,i,i*100);assert(C.finish(s,r,{write=true,text=t,adviceTopic=t,model='qwen'},i*100,true)) end
 local r=C.begin(s,p,15,1500);assert(C.finish(s,r,{write=true,text='Legacy',model='qwen'},1500,true));r=C.begin(s,p,16,1600);r.snapshot.meeting={turns={}};assert(C.finish(s,r,{write=true,text='Meeting',model='qwen'},1600,true));local pg=C.page(s,nil,'founding','advice');assert(pg.total==16 and #pg.rows==8 and pg.rows[1].issueTopic=='meeting' and pg.rows[2].issueTopic=='unclassified');local q=C.page(s,pg.nextBefore,'founding','advice');assert(#q.rows==8 and q.rows[1].id==8 and q.nextBefore==nil)''')
 def test_routine_reports_do_not_spam_main_board(self):
  run(old.PRE+'''local s=C.new();local p=person('a');for i=1,90 do local r=C.begin(s,p,i,i*100);assert(C.finish(s,r,{write=true,text='No new issue',adviceTopic='observation',model='qwen'},i*100,true)) end;local q=C.page(s,nil,'founding','advice');assert(q.total==0 and #q.rows==0 and q.observations==90);assert(C.page(s,nil,'founding','letters').total==90)''')
 def test_bounded_report_cadence_and_changed_evidence(self):
  run(old.PRE+'''local p=person('a');local q=person('b');local s=C.new();p.spark.projects={chest={status='blocked',detail='No wood'}};local r=C.begin(s,p,1,0);assert(C.finish(s,r,{write=true,text='No wood',adviceTopic='materials',model='qwen'},1,true));assert(not C.choose(s,{p,q},74));assert(C.choose(s,{p,q},75)==q);assert(not C.choose(s,{p},179));p.spark.projects.chest.detail='No site';assert(not C.choose(s,{p},179));assert(C.choose(s,{p},180)==p);p.spark.projects.chest.detail='No wood';assert(not C.choose(s,{p},479));assert(C.choose(s,{p},480)==p)''')
 def test_world_and_ui_integrity(self):
  m=json.loads((P/'MANIFEST_247.json').read_text());self.assertEqual(m['unchanged_scripts'],42);self.assertEqual(hashlib.sha256((P/'HeelKawn_247_Development_Insights.rbxlx').read_bytes()).hexdigest(),m['candidate_sha256']);run((P/'CreatorBoardUI.luau').read_text(),False)
  with zipfile.ZipFile(P.parent/'GPT_HEELKAWN_246_IMPLEMENTATION.zip') as z:
   for name in z.namelist():
    if name.startswith('Genesis_Source/') and name.endswith('.py'):self.assertEqual(z.read(name),(P/name).read_bytes())
   for k,h in m['source_sha256'].items():self.assertEqual(hashlib.sha256((P/'Complete_Embedded_Source'/(k+'.luau')).read_bytes()).hexdigest(),h)
   w=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text();o=z.read('Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').decode();self.assertEqual(w,o.replace('HK246-open-advice','HK247-development-insights').replace('if mode~="proposals" then mode="letters" end','if mode~="proposals" and mode~="advice" then mode="letters" end'))
  ui=(P/'CreatorBoardUI.luau').read_text();self.assertIn('body.TextSize=34',ui);self.assertIn('local mode="advice"',ui);self.assertIn('AutomaticCanvasSize=Enum.AutomaticSize.Y',ui)
  interface=(P/'Complete_Embedded_Source/StarterPlayer/StarterPlayerScripts/HeelKawnInterface.luau').read_text();self.assertIn('if s then s.Scale=1 end',interface);self.assertNotIn('CreatorBoard={860,620}',interface)
 def test_readable_export_retains_classification(self):
  with tempfile.TemporaryDirectory() as d:
   p=Path(d);m=b.ResidentMind(p/'Resident_Minds',old.packet());m.infer('letter',old.packet(),old.Fake({'write':True,'text':'Fixture terrain','adviceTopic':'terrain'}));shutil.copy(P/'EXPORT_ADVICE.py',p);subprocess.run([sys.executable,str(p/'EXPORT_ADVICE.py')],check=True,capture_output=True);out=(p/'RESIDENT_ADVICE.txt').read_text();self.assertIn('Model-assigned topic: terrain',out);self.assertIn('Fixture terrain',out)
if __name__=='__main__':unittest.main(verbosity=2)
