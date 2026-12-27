"""Focused actual-source tests with Lua 5.4 adaptation and SQLite; no native engine."""
import sys,tempfile,json,unittest,os
from pathlib import Path
from unittest.mock import patch
sys.path.insert(0,str(Path(__file__).resolve().parent/'Merge_FirstLight/Tests'))
from portable import adapt,run
import named_worlds as worlds, local_checkpoint as cp, hearth, launch_unified as launch, model_bridge as bridge
S=Path(__file__).resolve().parent/'Complete_Embedded_Source'; W=(S/'ServerScriptService/HeelKawnWorld.luau').read_text(); H=S/'ServerStorage/HeelKawn'
def chunk(s,a,b):return s[s.index(a):s.index(b,s.index(a))]
def raw(tick=10):
 d={k:{} for k in cp.PHYSICAL};d.update(simTick=tick,time={'tick':tick},hostLineage={'schema':'heelkawn.host-context/1','world':'a'*32,'branch':'b'*32,'run':'c'*32,'checkpointTick':tick,'snapshotStorage':'available_not_verified','mutationJournal':'unavailable','origin':'fresh'},people={1:{'inventory':{'wood':4}}},construction={'components':{}},landWorks={'edits':{}})
 def wire(v):return {'rows':[[k,wire(v[k])] for k in sorted(v,key=lambda k:(isinstance(k,str),k))]} if isinstance(v,dict) else v
 r={'version':2,'checksumFormat':'typed-wire-v1','revision':1,'writer':'studio-fixture','savedAt':100,'wire':wire(d)};r['checksum']=cp.checksum(r);return json.dumps(r,separators=(',',':')).encode()
class Tests(unittest.TestCase):
 def test_named_world_restart_backup_import_and_no_overwrite(self):
  with tempfile.TemporaryDirectory() as tmp:
   base=Path(tmp);p=worlds.slot(base,'First');p.mkdir();home=p/'My_World';home.mkdir();(home/'local.key').write_text('1'*64)
   store=cp.Store(home/'world.sqlite3',create=True);store.commit(0,raw());(p/'Resident_Minds').mkdir();(p/'Resident_Minds'/'notes.txt').write_text('identity history')
   with worlds.lock(base):
    with self.assertRaises(RuntimeError):
     with worlds.lock(base):pass
    target,state=worlds.backup(base,'First');self.assertEqual(state,(1,10));self.assertEqual(worlds.validate(target)[4],raw())
    worlds.copy_closed(target,base/'Recovered');self.assertEqual(worlds.validate(base/'Recovered')[4],raw())
    self.assertEqual((base/'Recovered/Resident_Minds/notes.txt').read_text(),'identity history')
    with self.assertRaises(FileExistsError):worlds.copy_closed(target,p)
   with patch.dict(os.environ,{'HEELKAWN_WORLD_ROOT':str(base)}),patch.object(launch.launch,'main') as start:
    self.assertEqual(launch.main(['--world','First']),0);start.assert_called_once_with(p,allow_existing=True,allow_tutor=True)
    self.assertEqual(launch.main(['--new','First']),1)
    self.assertEqual(worlds.validate(p)[4],raw())
    bridge.hold_path(p/'Resident_Minds').write_text('uncertain')
    self.assertEqual(launch.main(['--world','Recovered']),0);start.assert_called_with(base/'Recovered',allow_existing=True,allow_tutor=False)
 def test_missing_save_refuses(self):
  with tempfile.TemporaryDirectory() as tmp:
   p=Path(tmp);(p/'My_World').mkdir();(p/'My_World/local.key').write_text('a'*64)
   with self.assertRaises(FileNotFoundError):worlds.validate(p)
   self.assertFalse((p/'My_World/world.sqlite3').exists())
   with self.assertRaises(ValueError):worlds.slot(p,'../escape')
 def test_field_investigation_and_productive_separation(self):
  run('table.clone=function(t)local r={} for k,v in pairs(t)do r[k]=v end return r end\nlocal script={Parent={Guilds={}}};local Vector3={new=function()end};local CFrame={new=function()end};local Color3={fromRGB=function()end};local guild=(function()\n'+adapt((H/'Guilds.luau').read_text())+'\nend)();local require=function(module)assert(module==script.Parent.Guilds);return guild end\nlocal M=(function()\n'+adapt((H/'ResidentMind.luau').read_text())+'''\nend)()
local t={state={works={{},{},{},{},{trials={{kind="Fields",trace="test",started=0,ends=300,count=2,target=4}}}}},R={letters={rows={}},census=function()return {}end},title=tostring}
M.review(t,301)
assert(M.fieldRecovery(t,1,301,"test") and not M.fieldRecovery(t,4,301))
assert(M.fieldObserved(t,1,"test","p",1,"a","seed",302))
assert(not M.fieldObserved(t,1,"test","p",1,"a","seed",303))
local r=M.fieldRecovery(t,1,303);assert(r.causes.seed==1 and r.productive==0)
M.advance(t,1,"Fields",304,"p");assert(r.productive==1)
assert(not M.fieldObserved(t,1,"other","p",2,"b","seed",305))
assert(not M.fieldRecovery(t,1,1202))
''')
 def test_field_contact_diagnosis(self):
  f=chunk(W,'function Survival.fieldDiagnosis','function Survival.gardenAdvance')
  run('''Survival={gardens={}};simTick=20;local a={};local count=0;local permitted=true;local contact=true;local seed=false
HKDiag={town={index=function()return 1 end,mind={fieldRecovery=function()return {}end,fieldObserved=function(t,i,tr,actor,id,inc,cause) count=count+1;assert(cause==a.fieldDiagnosisCause)end}}}
function Survival.gardenContact(p,c)return contact,c end
function Survival.gardenSoil()return {nutrients=.8}end
function Survival.observeGardenSoil()return a end
function Survival.gardenTendAllowed()return permitted end
function Survival.gardenSeedStock()return seed end
function Survival.gardenAccessRefused()end
function Survival.count()end
'''+adapt(f)+'''
local p={identityKey="p",freeFor=function()return 10 end};local c={id=1,incarnation="a"}
assert(Survival.fieldDiagnosis(p,c,"test") and a.fieldDiagnosisCause=="seed")
seed=true;assert(Survival.fieldDiagnosis(p,c,"test") and a.fieldDiagnosisCause=="ready")
permitted=false;assert(Survival.fieldDiagnosis(p,c,"test") and a.fieldDiagnosisCause=="permission")
contact=false;assert(not Survival.fieldDiagnosis(p,c,"test") and count==3)
''')
 def test_negative_memory_and_plausible_trial(self):
  f=chunk(W,'function Survival.rememberMaterialTrial','function Survival.experiment(person')+chunk(W,'function Survival.adultExperimentChoice','function Survival.adultExperimentPlan')
  run('''Survival={adultMixes={{wood=1,stone=1,fiber=0},{wood=0,stone=2,fiber=0}},recipes={}};simTick=100;Config={CRAFT_RETRY_TICKS=10};math.clamp=function(x,a,b)return math.max(a,math.min(b,x))end
local s={experiments={}};local p={skills={tooling=1},inventory={wood=10,stone=10,fiber=10},sparkState=function()return s end,knowsTechnique=function()return false end};function Survival.count()end
'''+adapt(f)+'''
Survival.rememberMaterialTrial(p,Survival.adultMixes[1],false,1,false,"no_useful_combination")
Survival.rememberMaterialTrial(p,Survival.adultMixes[2],false,1,false,"plausible_trial_no_result")
simTick=1000;p.skills.tooling=5;s.materialEvidence["1:1:0"]=nil
assert(not Survival.adultExperimentChoice(p,1,{}));assert(Survival.adultExperimentChoice(p,2,{}))
''')
 def test_exchange_unknown_practiced_technique(self):
  f=chunk(W,'function Survival.practiceExchange','function Survival.gatheringPracticeReport')
  run('''Survival={};simTick=100;local reports=0
function Survival.socialContact()return true end;function Survival.studyReady()return true end;function Survival.teachable()return true end;function Survival.count()end
function Survival.practiceReport(l,t,id)assert(id=="new");reports=reports+1;return true end
local l={knowsTechnique=function(self,id)return id=="known"end};local t={knowsTechnique=function()return true end,craftKnowledge={known={successes=3,lastSuccessfulTick=99},new={successes=1,lastSuccessfulTick=50,method="discovery"},untested={successes=0,lastSuccessfulTick=100}}}
'''+adapt(f)+'''
assert(Survival.practiceExchange(l,t,"contact",false) and reports==1)
Survival.socialContact=function()return false end;assert(not Survival.practiceExchange(l,t,"contact",false) and reports==1)
''')
 def test_safe_freshness_requires_current_conditions(self):
  source=(H/'GenesisBrain.luau').read_text()
  f=chunk(source,'local function signature','local function validId')+chunk(source,'function B.pendingReview','function B.advice')
  run('''local B={};local advisory={};local now=10;os.clock=function()return now end
local function finite(x)return type(x)=="number" and x==x end
'''+adapt(f)+'''
local p={identityKey="p",model={},needs={hunger=.79,energy=.79,warmth=.79}}
advisory[p]={focus="gardenTend",identity="p",epoch=0,bodyEpoch=0,body=p.model,tick=1,started=1,completed=9,signature=signature(p),needs={hunger=.79,energy=.79,warmth=.79},weather="Clear"}
p.needs.hunger=.81;assert(B.pendingReview(p,2,"Clear"))
p.needs.energy=.4;assert(not B.pendingReview(p,2,"Clear"))
p.needs.energy=.79;assert(not B.pendingReview(p,2,"Rain"))
p.controlEpoch=1;assert(not B.pendingReview(p,2,"Clear"))
''')
 def test_scoped_facility_failure_does_not_block_alternatives(self):
  f=chunk(W,'function Survival.facilityDeferred','function Survival.facilityFailed')
  run('''Survival={stallTravelKinds={gardenTend=true}};simTick=10;local state={accessFailures={["1"]={incarnation="old",retryAfter=100}}}
local p={task={type="gardenTend"},sparkState=function()return state end};function Survival.count()end
'''+adapt(f)+'''
assert(not Survival.facilityDeferred(p,{id=1,incarnation="new"}));assert(state.accessFailures["1"]==nil)
Survival.noteJourneyFailure(p,"no_progress",true);assert(not p.stallRetry and p.task.stallFailureNoted)
''')
 def test_lesson_offer_binds_unknown_intent(self):
  f=chunk(W,'function Survival.studyDesires','function Survival.studyAttempt')+chunk(W,'function Survival.studyStep',' local a=Survival.studyAttempt(p,t,i)')+'end\n'
  run('''Survival={};simTick=100;local intent={technique="haftedTool",teacherIdentity="teacher",witnessTick=95,status="considering"}
local p={spark={study={witnesses={haftedTool={method="conversation_report",tick=95,teacherIdentity="teacher"}},intent=intent}}}
function Survival.studyReady()return true end;function Survival.studyReviewWitnesses()return intent end;function Survival.count()end;function Survival.studyState()return p.spark.study end
function Survival.studyCloseAttempt(p,t,outcome)assert(outcome=="intent_changed")end
function Survival.studyTeacher()return {} end
'''+adapt(f)+'''
local options={};Survival.studyDesires(p,options,{curiosity=.5});local t=options[1];assert(t.lessonTechnique=="haftedTool" and t.lessonTeacher=="teacher" and t.lessonWitnessTick==95 and t.weight>.8)
p.task=t;intent.technique="pack";Survival.studyStep(p,t);assert(not p.task)
''')
 def test_township_workshop_distinct_physical_use(self):
  f=chunk((H/'Township.luau').read_text(),'function T.workshopUse','function T.hasWorkshop')
  run('''local q={kind="Workshop",x=0,z=0,w=8,h=8};local floor={type="grand_floor",progress=1,position={X=0,Z=0}};local roof={type="grand_roof",progress=1,position={X=0,Z=0}};local T={state={buildings={q}},C={getComponent=function(id)return id==1 and floor or id==2 and roof or nil end}}
'''+adapt(f)+'''
local p={identityKey="p"};local c={type="workbench",id=3,incarnation="b",progress=1,position={X=1,Z=1}}
assert(T.workshopUse(p,c,"craft",1,2,10) and q.uses==1)
assert(not T.workshopUse(p,c,"craft",1,nil,11));c.position.X=20;assert(not T.workshopUse(p,c,"craft",1,2,11) and q.uses==1)
''')
 def test_bridge_rejection_log(self):
  with tempfile.TemporaryDirectory() as tmp:
   service=bridge.Service(root=Path(tmp))
   with self.assertRaises(ValueError):service.submit('action',{})
   self.assertTrue(service.status()['failureCounts']);self.assertIn('validation',(Path(tmp)/'Bridge_Failures_306.jsonl').read_text())
if __name__=='__main__':unittest.main(verbosity=2)
