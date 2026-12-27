import json,tempfile,unittest
from pathlib import Path
from lua_test_harness import run,extract,translate
from test253 import PRE,MERGE,trans
from test258 import ev,obs
from project_reasoning import measured_storage
P=Path(__file__).parent;R=P/'Complete_Embedded_Source';W=(R/'ServerScriptService/HeelKawnWorld.luau').read_text();B=(R/'ServerStorage/HeelKawn/CreatorBoard.luau').read_text();S=(R/'ServerStorage/HeelKawn/Person.luau').read_text()
HOST=trans(extract(W,'function Survival.chestMeasurementCounts','function Survival.enqueueWildlife'))
PAYLOAD=trans(extract(W,'function Survival.payload','function Survival.acceptPayload'))
FIX= '''
simTick=10;local events={};local c={id=1,incarnation='chestA'};local box={revision=0,rows={{item='wood',amount=15,reservedBy='p',reservationIdentity='P'}}};local p={alive=true,identityKey='P',model={},bodyEpoch=1,controlEpoch=2,inventory={wood=12,tools={}},stackLimit=function()return 10 end,fullName=function()return 'P'end,sparkEvent=function(self,t,k,d)events[#events+1]={tick=t,kind=k,data=d}end};Survival.stockQuantity=function(n)return type(n)=='number' and n>=0 and n<math.huge and n%1==0 end;Survival.validItem=function(k)return k=='wood' or k=='tool:stone'end;Survival.chestAccess=function()return box,c end;Survival.chestDepositPolicy=function()return 'personal'end;Survival.cwKey=function()return 'P'end;Survival.personKey=function()return 'p'end;Survival.domesticChestOwner=function()return true end;Survival.chestRowAllowed=function()return true end;Survival.count=function()end;Survival.observeChestFood=function()end;Survival.sendChest=function()end;Survival.furnitureDepositAllowed=function()return true end;Survival.acceptPayload=function(p,q)local n=math.min(q.amount,3);p.inventory.wood=p.inventory.wood+n;return n end
'''
class Host(unittest.TestCase):
 def test_committed_deposit_and_partial_withdrawal(self):
  run(PRE+MERGE+PAYLOAD+HOST+FIX+'''assert(Survival.chestTransfer(p,1,'deposit','wood',12,nil,true));local a=events[1].data;assert(a.amount==12 and a.carriedBefore==12 and a.carriedAfter==0 and a.chestDelta==12 and a.revisionAfter==1 and a.stored==nil);assert(not Survival.chestTransfer(p,1,'withdraw','wood',0,1,nil,2));assert(#events==1);assert(Survival.chestTransfer(p,1,'withdraw','wood',1,1,nil,2));local b=events[2].data;assert(b.amount==2 and b.chestDelta==-2 and b.carriedAfter==2 and b.revisionAfter==2);assert(#events==2)''')
 def test_permission_and_failed_accept_emit_nothing(self):
  run(PRE+MERGE+PAYLOAD+HOST+FIX+'''Survival.chestRowAllowed=function()return false end;assert(not Survival.chestTransfer(p,1,'withdraw','wood',0,1,nil,2));Survival.chestRowAllowed=function()return true end;Survival.acceptPayload=function()return 0 end;assert(not Survival.chestTransfer(p,1,'withdraw','wood',0,1,nil,2));Survival.furnitureDepositAllowed=function()return false end;assert(not Survival.chestTransfer(p,1,'deposit','wood',1,nil,true));assert(#events==0 and box.revision==0 and p.inventory.wood==12)''')
 def test_artifact_identity_and_scope(self):
  run(PRE+MERGE+PAYLOAD+HOST+FIX+'''p.inventory.tools={{id='A',type='stone'},{id='B',type='stone'}};local b=Survival.captureChestMeasurement(p,c,box,'tool:stone','A');assert(b.carried==1 and b.stored==0);table.remove(p.inventory.tools,1);box.rows[#box.rows+1]={item='tool:stone',amount=1,artifact={id='A'}};box.revision=1;Survival.recordChestMeasurement(p,c,box,b,'deposit',1);assert(#events==1 and events[1].data.artifact=='A' and events[1].data.transferKind=='artifact');p.controlEpoch=3;Survival.recordChestMeasurement(p,c,box,b,'deposit',1);assert(#events==1);p.inventory.tools[#p.inventory.tools+1]={id='A',type='stone'};assert(not Survival.captureChestMeasurement(p,c,box,'tool:stone','A'))''')
 def test_unbalanced_measurement_abstains(self):
  run(PRE+MERGE+PAYLOAD+HOST+FIX+'''local b=Survival.captureChestMeasurement(p,c,box,'wood');p.inventory.wood=11;box.rows[1].amount=17;box.revision=1;Survival.recordChestMeasurement(p,c,box,b,'deposit',1);assert(#events==0);assert(not Survival.captureChestMeasurement(p,c,box,'carriedTorch'))''')
 def test_measurement_fault_does_not_block_transfer(self):
  run(PRE+MERGE+PAYLOAD+HOST+FIX+'''Survival.recordChestMeasurement=function()error('test')end;assert(Survival.chestTransfer(p,1,'deposit','wood',1,nil,true));assert(p.inventory.wood==11 and box.revision==1 and #events==0)''')
 def test_stamp_and_board(self):
  f=extract(S,'function Person:sparkState()','function Person:sparkObserve');run('local Person={hostObservationScope=function()return {run="R",branch="B"}end};'+f+'''local p=setmetatable({identityKey='P',fullName=function()return 'P'end},{__index=Person});p:sparkEvent(1,'physicalChestTransferObserved',{component=1,incarnation='abc',amount=1,carriedBefore=1,carriedAfter=0,chestDelta=1,revisionBefore=0,revisionAfter=1,bodyEpoch=1,controlEpoch=2,item='tool:stone',artifact='A',direction='deposit',transferKind='artifact'});local board=(function()\n'''+translate(B)+'''\nend)();local e=board.snapshot(p,1,{}).personalEvents[1];assert(e.hostRun=='R' and e.hostBranch=='B' and e.data.revisionAfter==1 and e.data.artifact=='A' and e.data.controlEpoch==2)''')
def chest(**changes):
 d=dict(component=1,incarnation='abc',item='wood',transferKind='stack',direction='withdraw',amount=2,carriedBefore=1,carriedAfter=3,chestDelta=-2,revisionBefore=4,revisionAfter=5);d.update(changes);return ev('physicalChestTransferObserved',d)
class Projection(unittest.TestCase):
 def test_paired_deltas(self):self.assertEqual(measured_storage(obs(chest()))[0]['amount'],2)
 def test_malformed(self):
  for k,v in [('amount',True),('chestDelta',2),('carriedAfter',5),('revisionAfter',7),('item','carriedTorch'),('artifact','X'),('direction','unknown')]:self.assertEqual(measured_storage(obs(chest(**{k:v}))),[])
 def test_artifact(self):
  d=chest(item='tool:stone',transferKind='artifact',artifact='X',amount=1,carriedBefore=0,carriedAfter=1,chestDelta=-1);self.assertEqual(measured_storage(obs(d))[0]['artifact'],'X');d['data']['carriedBefore']=1;d['data']['carriedAfter']=2;self.assertEqual(measured_storage(obs(d)),[])
 def test_duplicate_and_conflict(self):
  e=chest();self.assertEqual(len(measured_storage(obs(e,e))),1);f=chest(amount=1,carriedAfter=2,chestDelta=-1);self.assertEqual(measured_storage(obs(e,f))[0]['status'],'conflicting_observations')
 def test_scope_fence(self):
  e=chest();e['hostBranch']='d'*32;self.assertEqual(measured_storage(obs(e)),[]);e['hostRun']='e'*32;self.assertEqual(measured_storage(obs(e))[0]['scopeStatus'],'other_run_historical')
 def test_model_context(self):
  import model_bridge as b
  from test252 import Fake
  p=b.validate('action',obs(chest()));f=Fake()
  with tempfile.TemporaryDirectory() as d:b.ResidentMind(d,p).infer('action',p,f)
  ctx=json.loads(f.calls[0][0][-1]['content']);self.assertEqual(ctx['derivedEvidence']['measuredStorage'][0]['chestDelta'],-2)
if __name__=='__main__':unittest.main(verbosity=2)
