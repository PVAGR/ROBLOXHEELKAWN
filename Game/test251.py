import unittest,hashlib,json,zipfile
from pathlib import Path
from lua_test_harness import run
P=Path(__file__).parent;R=P/'Complete_Embedded_Source';C=(R/'ServerStorage/HeelKawn/Construction.luau').read_text();W=(R/'ServerScriptService/HeelKawnWorld.luau').read_text()
def extract(s,a,b):return s[s.index(a):s.index(b,s.index(a))]
J=extract(C,'Construction.revisionEvidenceEnabled=false','local function indexKeys')
E=extract(W,'function Survival.standingEvidence(r,why)','function Survival.standingRemove(r,why)')
PRE='''local Construction={};local Survival={standingWork={}};local HKDiag={routeEvidenceEnabled=true};local simTick=50;local deps={1,0,0,0};function Survival.standingDependencies()return table.unpack(deps)end
'''+J+E+'''
Construction.revisionEvidenceEnabled=true
local row={actor={identityKey='A'},lane='execution',caller='test',task={type='construct'},created=20,rev=0,terrain=0,doors=0,collider=0,radius=1,bodyEpoch=1,controlEpoch=2,a={X=0,Y=3,Z=0},b={X=5,Y=3,Z=5},job={total=64,sampledBounds={minX=-10,maxX=10,minZ=-10,maxZ=10}}}
local function box(x) return {minX=x,maxX=x+2,minZ=0,maxZ=2} end
'''
class Tests(unittest.TestCase):
 def test_distant(self):run(PRE+'''Construction.recordRevisionEvidence('construction',1,'add',{id=9},box(100));Survival.standingEvidence(row,'geometry_changed');local e=Survival.standingWork.evidence;assert(e.geometry.outsideSample==1 and e.recent[1].changes[1].id==9 and e.recent[1].work==64)''')
 def test_local(self):run(PRE+'''Construction.recordRevisionEvidence('construction',1,'complete',{},box(3));Survival.standingEvidence(row,'geometry_changed');assert(Survival.standingWork.evidence.geometry.intersects==1)''')
 def test_missing(self):run(PRE+'''Survival.standingEvidence(row,'geometry_changed');assert(Survival.standingWork.evidence.geometry.unknown==1 and Survival.standingWork.evidence.recent[1].missing==1)''')
 def test_door_and_terrain(self):run(PRE+'''deps={0,1,1,0};Construction.recordRevisionEvidence('terrain',1,'voxel',nil,box(100));Construction.recordRevisionEvidence('doors',1,'door_state',{id=6},box(1));Survival.standingEvidence(row,'geometry_changed');local e=Survival.standingWork.evidence;assert(e.geometry.intersects==1 and #e.recent[1].changes==2)''')
 def test_ring_and_disabled(self):run(PRE+'''for i=1,200 do Construction.recordRevisionEvidence('construction',i,'add',nil,box(100))end;local r,m=Construction.revisionEvidenceBetween('construction',0,200);assert(#r==128 and m==72);for i=1,70 do Survival.standingEvidence(row,'expired')end;local e=Survival.standingWork.evidence;assert(e.cancelled==70 and #e.recent==64 and e.omitted==6);HKDiag.routeEvidenceEnabled=false;Survival.standingEvidence(row,'expired');assert(e.cancelled==70)''')
 def test_admission_consumption(self):run(PRE+'''Survival.standingEvidence(row,'admitted');Survival.standingEvidence(row,'consumed');local e=Survival.standingWork.evidence;assert(e.admitted==1 and e.consumed==1 and e.cancelled==0)''')
 def test_bounds(self):run(PRE+'''local j={};local m={diagnosticJob=j};Construction.observeStandingFootprint(m,0,4,2,6);Construction.observeStandingFootprint(m,-2,3,5,9);assert(j.sampledBounds.minX==-2 and j.sampledBounds.maxX==4 and j.sampledBounds.maxZ==9)''')
 def test_exact_options(self):
  src=(P/'Review/HK250E/ExactOptionCandidate.luau').read_text();run('local M=(function()\n'+src+'''\nend)();local s={world='w',run='r',actor='a',body=1,control=0};local a={action='construct',target='A',incarnation='1',preconditions='wood:3'};local b={action='construct',target='B',incarnation='1',preconditions='wood:3'};local n=0;local reg,offers=M.freeze(s,{a,b},1,10,function()n=n+1;return tostring(n)end);offers[1].target='B';assert(M.resolve(reg,'1',s,3,{a,b})==a);assert(M.resolve(reg,'1',s,3,{b})==nil);assert(M.resolve(reg,'1',s,11,{a})==nil);s.body=2;assert(M.resolve(reg,'1',s,3,{a})==nil);s.body=1;assert(M.resolve(reg,'1',s,3,{a,a})==nil);assert(M.resolve(reg,'fake',s,3,{a})==nil);a.preconditions='wood:0';assert(M.resolve(reg,'1',s,3,{a})==nil)''')
 def test_baseline_validity_exact(self):
  self.assertEqual(hashlib.sha256(extract(W,'function Survival.standingRowValid(r)','-- HK251: cancellation').encode()).hexdigest(),'184b6c4df8835495fb7bf0ba33284c1ba6aff91d2f9443d2bcba3d052bc1dfb7')
 def test_manifest(self):
  m=json.loads((P/'MANIFEST_251.json').read_text());self.assertEqual(m['unchanged_scripts'],44)
  for k,v in m['source_sha256'].items():self.assertEqual(hashlib.sha256((R/(k+'.luau')).read_bytes()).hexdigest(),v)
  self.assertEqual(hashlib.sha256((P/'HeelKawn_251_Executor_Evidence.rbxlx').read_bytes()).hexdigest(),m['candidate_sha256'])
  for k,v in json.loads((P/'PRESERVED_INTELLIGENCE_250.json').read_text()).items():self.assertEqual(hashlib.sha256((P/k).read_bytes()).hexdigest(),v)
 def test_rates_missing_and_accounting(self):
  from ANALYZE_ROUTE_251 import summarize
  a=summarize({'admitted':10,'cancelled':3,'consumed':5,'active':2,'stats':{'invalidated':2},'geometry':{'outsideSample':1,'unknown':1},'motion':{'samples':20,'commanded':10,'commandedWithoutSampledDisplacement':4}})
  self.assertTrue(a['accounting_balanced']);self.assertEqual(a['outside_sample_fraction_of_geometry_invalidations'],.5);self.assertEqual(a['command_samples_without_displacement_fraction'],.4);self.assertIsNone(summarize({})['cancellations_per_admission'])
 def test_hooks(self):
  for text in ['Survival.standingEvidence(row,"admitted")','Survival.standingEvidence(r,why or "consumed")','r.sampledBounds=r.job.sampledBounds','HeelKawnRouteEvidence251','constructionPhases=HKDiag.constructionEvidence251']:self.assertIn(text,W)
if __name__=='__main__':unittest.main(verbosity=2)
