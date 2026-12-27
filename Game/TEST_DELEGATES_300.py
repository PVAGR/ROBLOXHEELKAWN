"""Production validation, prompt and trace checks using a deterministic local transport."""
import model_bridge as bridge
from pathlib import Path
from copy import deepcopy
import tempfile,json
roster=[dict(identity=n,name=n) for n in ('River','Sun','Ember')]+[dict(identity='varkesh:Orri',name='Orri')]
class Transport(bridge.Backend):
 @classmethod
 def model_fingerprint(cls,m):return 'test-transport'
 @classmethod
 def call(cls,path,payload,timeout):
  obs=json.loads(payload['messages'][-1]['content'])['observation']
  m=obs['meeting']
  assert m['participants']==roster
  if m['phase']=='report':assert len(m['turns'])==4 and obs['identity']=='River'
  return {'message':{'content':'LETTER\nTest statement from '+obs['identity']+' in '+m['phase']},'done':True,'model':bridge.MODEL,'done_reason':'stop'}
def make(i,prior):
 packet=dict(worldSession='a'*32,**roster[i%4],tick=22+i,ownInventory={},needs={},meeting=dict(id='session:22:90005',phase='report' if i==4 else 'turn',participants=roster,turns=deepcopy(prior),componentId=90005))
 if i==3:
  packet['hall']=dict(people='Varkesh',contacts=[{}, {}, {}],memory=[],pantry=2,grove=1,garden=1,salt=2,trust=1)
 return bridge.validate('letter',packet)
with tempfile.TemporaryDirectory() as d:
 home=Path(d)/'Resident_Minds'
 prior=[]
 for i in range(5):
  p=make(i,prior)
  answer=bridge.ResidentMind(home,p).infer('letter',p,Transport)
  assert answer['write'] and answer['text'].startswith('Test statement')
  if i!=4:prior.append(dict(**roster[i],tick=p['tick'],text=answer['text'],traceId=answer['traceId'],contextDigest=answer['contextDigest']))
 print('PASS four distinct actor ledgers, including Orri, each turn and the chair report passed transport validation')
 prior[-1]['text']='altered'
 p=make(4,prior)
 try:bridge.ResidentMind(home,p).infer('letter',p,Transport)
 except ValueError as e:assert 'turn content mismatch' in str(e)
 else:raise AssertionError('edited exchange accepted')
 print('PASS altered testimony rejected before model dispatch')
