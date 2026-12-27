import unittest,zipfile,hashlib,json
from pathlib import Path
from lua_test_harness import run
from audit_settlement250 import read,floor_pairs
P=Path(__file__).resolve().parent;R=P/'Complete_Embedded_Source';C=(R/'ServerStorage/HeelKawn/Construction.luau').read_text();W=(R/'ServerScriptService/HeelKawnWorld.luau').read_text();U=(P/'CreatorBoardUI.luau').read_text()
def extract(s,a,b):return s[s.index(a):s.index(b,s.index(a))]
class Test250(unittest.TestCase):
 def test_real_floor_audit(self):
  f=extract(C,'function Construction.floorIntegrityAudit()','function Construction.getAllComponents()');overlap=extract(C,'local function boxesOverlap','-- True when two boxes are separated')
  pre='''local Construction={};local OVERLAP_TOLERANCE=.1;local function isFloor(t)return t=='floor'end;local function aabb(r)local p=r.position;return {minX=p.X-4,maxX=p.X+4,minY=p.Y-.25,maxY=p.Y+.25,minZ=p.Z-4,maxZ=p.Z+4}end
local function rec(id,x,y,z)return {id=id,type='floor',progress=1,position={X=x,Y=y,Z=z}}end
local components={rec(1,0,0,0),rec(2,0,.02,0),rec(3,8,0,0),rec(4,0,5,0)}
local function localRecords()return {[1]=components[1],[3]=components[3],[4]=components[4]}end
''';run(pre+overlap+f+'''local r=Construction.floorIntegrityAudit();assert(r.floorCount==4 and r.overlapPairs==1 and r.missingIndex==1 and r.pairs[1].a==1 and r.pairs[1].b==2 and not r.pairs[1].indexedTogether);assert(#components==4 and components[2].progress==1)''')
 def test_floor_cap(self):
  f=extract(C,'function Construction.floorIntegrityAudit()','function Construction.getAllComponents()');overlap=extract(C,'local function boxesOverlap','-- True when two boxes are separated');run('''local Construction={};local OVERLAP_TOLERANCE=.1;local function isFloor()return true end;local function aabb()return {minX=0,maxX=8,minY=0,maxY=.5,minZ=0,maxZ=8}end;local components={};for i=1,10 do components[i]={id=i,type='floor',position={X=0,Y=0,Z=0},progress=1} end;local function localRecords()return components end\n'''+overlap+f+'''local r=Construction.floorIntegrityAudit();assert(r.overlapPairs==45 and #r.pairs==24 and r.omittedPairs==21 and r.missingIndex==0)''')
 def test_recorded_evidence(self):
  f=extract(U,'local function evidenceSummary(e)','local function show(r)');run(f+'''local s=evidenceSummary({ownInventory={wood=0,fiber=4},needs={hunger=.78,energy=.5,warmth=.13},materialCosts={bed={wood=3,fiber=2}}});assert(s:find('wood 0 / 3',1,true) and s:find('fiber 4 / 2',1,true) and s:find('Food fullness 78%',1,true) and s:find('Stone not recorded',1,true));assert(evidenceSummary(nil)=='Recorded facts unavailable.')''')
 def test_ui_compiles(self):run(U,False);self.assertIn('ScrollingEnabled=true',U);self.assertIn('evidenceSummary(r.evidence)',U)
 def test_real_logs(self):
  for p in (P/'Evidence_250').glob('*.txt'):
   r=read(p);self.assertEqual(floor_pairs(r),[]);self.assertEqual(r['seed'],4401)
 def test_live_summary_actual_function(self):
  f=extract(W,'function HKDiag.integrationEvidence250()','if HKDiag.enabled then\n pcall(function()')
  run("""local HKDiag={version='test',genesis={shadowReport=function()return {enabled=true,retained=2,counts={generated=1},active={{}}}end}};local simTick=50;local WorldGeo={getSeed=function()return 4401 end};local WorldSave={getSaveInfo=function()return {available=false}end};local Construction={floorIntegrityAudit=function()return {floorCount=3,overlapPairs=0,missingIndex=0}end};local t={type='construct'};local people={{alive=true,identityKey='A',task=t,taskStart=40,needs={hunger=.5,energy=.8,warmth=.2},motionSample={task=t,stationary=4,travelTicks=7}},{alive=true,identityKey='B',needs={},motionSample={task={},stationary=99}},{alive=false}}\n"""+f+"""local e=HKDiag.integrationEvidence250();assert(e.tick==50 and e.shadow.activeCount==1 and #e.actors==2 and e.actors[1].motion.stationary==4 and e.actors[1].taskAge==10 and e.actors[2].motion==nil and e.actors[2].task=='none');assert(people[1].task==t)""")
 def test_world_wiring(self):self.assertIn('export.OnInvoke=HKDiag.integrationEvidence250',W);self.assertIn('pcall(HKDiag.integrationEvidence250)',W);self.assertIn('m.task==t',W)
 def test_manifest_and_preservation(self):
  m=json.loads((P/'MANIFEST_250.json').read_text());self.assertEqual(m['unchanged_scripts'],43);self.assertEqual(hashlib.sha256((P/'HeelKawn_250_Evidence_Integration.rbxlx').read_bytes()).hexdigest(),m['candidate_sha256'])
  for k,h in m['source_sha256'].items():self.assertEqual(hashlib.sha256((R/(k+'.luau')).read_bytes()).hexdigest(),h)
  preserved=json.loads((P/'PRESERVED_INTELLIGENCE_250.json').read_text());self.assertEqual(len(preserved),165)
  for n,h in preserved.items():self.assertEqual(hashlib.sha256((P/n).read_bytes()).hexdigest(),h)
 def test_ledger_readonly(self):
  import sqlite3,tempfile
  from AUDIT_RESIDENT_LEDGER_250 import audit
  with tempfile.TemporaryDirectory() as tmp:
   f=Path(tmp)/'session'/'actor.sqlite3';f.parent.mkdir()
   with sqlite3.connect(f) as c:
    c.executescript("CREATE TABLE resident_meta(identity,session); INSERT INTO resident_meta VALUES('A','S'); CREATE TABLE traces(id,kind,status,tick,applied,outcome); INSERT INTO traces VALUES('a','action','proposed',1,NULL,NULL),('b','action','proposed',2,3,NULL),('c','action','proposed',3,4,5); CREATE TABLE inference_attempts(trace,elapsed,error,metrics);")
    c.execute('INSERT INTO inference_attempts VALUES(?,?,?,?)',('a',2.5,'length',json.dumps({'done_reason':'length'})))
   before=f.read_bytes();r=audit(tmp);a=r['residents'][0];self.assertEqual(a['actions'],{'proposed':3,'applied':2,'outcomeReceived':1,'appliedWithoutOutcome':1,'notConfirmedApplied':1});self.assertEqual(a['inference']['action']['lengthStops'],1);self.assertEqual(a['inference']['action']['secondsP95'],2.5);self.assertEqual(before,f.read_bytes())
if __name__=='__main__':unittest.main(verbosity=2)
