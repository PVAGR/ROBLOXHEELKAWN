import copy,unittest
from pathlib import Path
from lua_test_harness import run,extract,translate
from test257j import modern,context
from test255h import output
from project_reasoning import measured_use
P=Path(__file__).parent;R=P/'Complete_Embedded_Source';W=(R/'ServerScriptService/HeelKawnWorld.luau').read_text();B=(R/'ServerStorage/HeelKawn/CreatorBoard.luau').read_text();S=(R/'ServerStorage/HeelKawn/Person.luau').read_text()
BED=extract(W,'function Survival.bedMeasurementScope','function Survival.bedPurposeResult')
MINE=extract(W,'function Survival.recordMiningMeasurement','function Survival.craftFieldTool')
PRE='''local simTick=10;local Survival={count=function()end};local events={};local p={alive=true,identityKey='A',bodyEpoch=2,controlEpoch=3,model={},needs={energy=.5},inventory={stone=1},sparkEvent=function(self,t,k,d)events[#events+1]={tick=t,kind=k,data=d}end};'''
class Host(unittest.TestCase):
 def test_bed_measurement_once_and_no_project_required(self):
  run(PRE+BED+'''local s={id=5,incarnation='abc',body=p.model,actor='A',bodyEpoch=2,controlEpoch=3,began=6,steps=4,energyBefore=.5,recovered=.5};p.needs.energy=1;Survival.recordBedMeasurement(p,s,true,'done');Survival.recordBedMeasurement(p,s,false,'duplicate');assert(#events==1 and events[1].data.completed and events[1].data.steps==4 and events[1].data.projectId==nil)''')
 def test_bed_scope_invalidated(self):
  run(PRE+BED+'''for _,k in ipairs({'actor','body','bodyEpoch','controlEpoch'}) do local s={id=5,body=p.model,actor='A',bodyEpoch=2,controlEpoch=3};s[k]='changed';Survival.recordBedMeasurement(p,s,false,'changed');assert(s.measurementRecorded) end;assert(#events==0)''')
 def test_interruption_measured(self):
  run(PRE+BED+'''local s={id=5,incarnation='abc',body=p.model,actor='A',bodyEpoch=2,controlEpoch=3,began=6,steps=2,energyBefore=.3,recovered=.25};Survival.recordBedMeasurement(p,s,false,'hunger');assert(#events==1 and events[1].data.completed==false and events[1].data.recovered==.25)''')
 def test_committed_mining_and_sampling(self):
  run(PRE+MINE+'''p.freeFor=function()return 10 end;p.addItem=function(self,k,n)self.inventory[k]=self.inventory[k]+n;return n end;Survival.wearArtifact=function(_,t)t.durability=t.durability-1 end;Survival.workbenchPurposeMine=function()end;Survival.toolStudyObserve=function()end;Survival.miningInitiativeObserve=function()end;local node={Name='rock',Stone={Value=10}};local tool={id='x',type='woodPickaxe',durability=5};assert(Survival.commitNodeMine(p,node,tool,.05,1)==2);assert(#events==1 and events[1].data.stockAfter==8 and events[1].data.carriedAfter==3 and events[1].data.durabilityAfter==4);assert(Survival.commitNodeMine(p,node,tool,.05,1)==2 and #events==1);simTick=35;assert(Survival.commitNodeMine(p,node,tool,.05,1)==2 and #events==2);p.freeFor=function()return 0 end;assert(Survival.commitNodeMine(p,node,tool,.05,1)==0 and #events==2)''')
 def test_malformed_mining_not_emitted(self):
  run(PRE+MINE+'''local node={Name='rock',Stone={Value=8}};local tool={id='x',type='woodPickaxe',durability=4};Survival.recordMiningMeasurement(p,node,tool,2,0,10,.6,5);assert(#events==0)''')
 def test_board_preserves_arrays_and_measurements(self):
  run('local B=(function()\n'+translate(B)+'\nend)()\n'+'''local p={identityKey='A',fullName=function()return 'A'end,spark={events={{tick=1,kind='physicalBenchOutputObserved',data={artifactsBefore={'a','b'},artifactsAfter={'a','b','c'},paid={wood=2},before={wood=3},after={wood=1}}},{tick=2,kind='physicalMiningObserved',data={artifact='c',toolType='stone',source='rock',amount=2,carriedBefore=0,carriedAfter=2,stockBefore=4,stockAfter=2,energyBefore=.5,energyAfter=.4,durabilityBefore=4,durabilityAfter=3,bodyEpoch=1,controlEpoch=2}}}}};local snap=B.snapshot(p,2,{});local a=snap.personalEvents[1].data;assert(#a.artifactsBefore==2 and #a.artifactsAfter==3 and a.artifactsAfter[3]=='c' and a.paid.wood==2);local b=snap.personalEvents[2].data;assert(b.controlEpoch==2 and b.bodyEpoch==1 and b.durabilityAfter==3 and b.carriedBefore==0)''')
 def test_person_stamps_both(self):
  f=extract(S,'function Person:sparkState()','function Person:sparkObserve');run('local Person={hostObservationScope=function()return {run="R",branch="B"}end};'+f+'''local p=setmetatable({},{__index=Person});p:sparkEvent(1,'physicalBedRestObserved',{});p:sparkEvent(2,'physicalMiningObserved',{});assert(p.spark.events[1].hostRun=='R' and p.spark.events[2].hostBranch=='B')''')
 def test_live_call_sites(self):
  self.assertIn('pcall(Survival.recordMiningMeasurement,p,node,tool,amount,before,stock,energy,durability,capacity,mult)',W);self.assertIn('pcall(Survival.recordBedMeasurement,person,session,true',W);self.assertIn('pcall(Survival.recordBedMeasurement,p,session,false',W);self.assertIn('not Survival.bedMeasurementScope(person,session)',W)
def ev(kind,data):return dict(kind=kind,tick=10,hostRun='a'*32,hostBranch='c'*32,data={**data,'bodyEpoch':0,'controlEpoch':0})
def bed():return ev('physicalBedRestObserved',dict(component=1,incarnation='abc',began=5,steps=5,energyBefore=.4,energyAfter=1,recovered=.6,completed=True))
def mine():return ev('physicalMiningObserved',dict(artifact='x',toolType='stone',source='rock',amount=3,carriedBefore=1,carriedAfter=4,stockBefore=8,stockAfter=5,energyBefore=.8,energyAfter=.7,durabilityBefore=5,durabilityAfter=4))
def obs(*events):p=modern();p['personalEvents']=list(events);return p
class Projection(unittest.TestCase):
 def test_bed_and_mining_separate(self):
  rows=measured_use(obs(bed(),mine()));self.assertEqual([r['stage'] for r in rows],['mining_use','bed_rest']);self.assertEqual(rows[0]['relativeProductivity'],'unknown');self.assertEqual(rows[1]['status'],'completed')
 def test_bad_arithmetic(self):
  for key,val in [('carriedAfter',3),('stockAfter',4),('durabilityAfter',5),('energyAfter',.9),('amount',True)]:
   e=mine();e['data'][key]=val;self.assertEqual(measured_use(obs(e)),[])
 def test_bad_bed_measurements(self):
  for key,val in [('steps',0),('energyAfter',.8),('recovered',.9),('began',11),('completed','true')]:
   e=bed();e['data'][key]=val;self.assertEqual(measured_use(obs(e)),[])
 def test_scope_and_interruption(self):
  e=bed();e['data'].update(completed=False,energyAfter=.7);self.assertEqual(measured_use(obs(e))[0]['status'],'interrupted');e['hostRun']='e'*32;self.assertEqual(measured_use(obs(e)),[]);e['hostBranch']='d'*32;self.assertEqual(measured_use(obs(e))[0]['scopeStatus'],'other_run_historical')
 def test_duplicates_and_epoch(self):
  e=mine();e['data']['bodyEpoch']=99;rows=measured_use(obs(e,e));self.assertEqual(len(rows),1);self.assertEqual(rows[0]['epochRelation'],'historical_or_unknown')
 def test_live_bridge_model_input(self):
  import json,tempfile,model_bridge as b
  from test252 import Fake
  p=b.validate('action',obs(bed(),mine()));f=Fake()
  with tempfile.TemporaryDirectory() as d:b.ResidentMind(d,p).infer('action',p,f)
  ctx=json.loads(f.calls[0][0][-1]['content']);self.assertEqual({r['stage'] for r in ctx['derivedEvidence']['measuredUse']},{'bed_rest','mining_use'})
if __name__=='__main__':unittest.main(verbosity=2)
