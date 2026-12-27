"""Exercise the actual bridge, exact entry ledger, and monitor together, with deterministic model replies."""
import tempfile,io,contextlib,json
from unittest.mock import patch
from pathlib import Path
import model_bridge as b
from test252 import packet,event,Fake
from TEST_VERIFY_294 import checkpoint,cp,v

class SimulatedOllama(b.Backend):
 @classmethod
 def model_fingerprint(cls,m):return 'fixture-digest'
 @classmethod
 def call(cls,path,payload,timeout):
  assert path=='/api/chat'
  msg=Fake().structured_response(None,None,None,None) if 'format' in payload else 'OBSERVATION\nDear Richard, our watch lacks wood.'
  return dict(message=dict(content=msg),done=True,model=b.MODEL,done_reason='stop')

with tempfile.TemporaryDirectory() as t:
 home=Path(t);(home/'My_World').mkdir()
 run='a'*32;root=home/'Resident_Minds'
 d={k:{} for k in cp.PHYSICAL}
 d.update(simTick=100,time={'tick':100},construction={'components':{}},accounts={'1':{k:{} for k in ('inventory','heritage','position','skills','needs')}},hostLineage=dict(schema='heelkawn.host-context/1',world='b'*32,branch='c'*32,run=run,checkpointTick=100,snapshotStorage='available_not_verified',mutationJournal='unavailable',origin='fresh'))
 d['riverCouncil']=dict(ids={1:1,2:2},edges={i:dict(a=i,b=i%3+1,last=80,left='Trade [Q]',right='Hold',status='trade') for i in (1,2,3)})
 rows={};d['creatorBoard']={'rows':rows}
 for i,k in enumerate(['founding','1','2'],1):
  p=packet();name='Person'+str(i);who='actor'+str(i)
  p.update(identity=who,name=name,worldSession=run)
  p['exactScope'].update(actor=who,run=run,world=run)
  d['people'][i]=dict(identityKey=who,name=name)
  if i>1:d['settlements'][i-1]=dict(name='Village '+k,members={1:name})
  mind=b.ResidentMind(root,p)
  act=mind.infer('action',b.validate('action',p),SimulatedOllama)
  seq=[event(act['proposal'],j,kind,10+j) for j,kind in enumerate(('bound','entered'),1)]
  for x in seq:x.update(scope=p['exactScope'],event=who+x['event'])
  if i<3:assert len(b.receipt_batch(root,seq)['acked'])==2
  for key in ['exactScope','exactOptions','exactExpires','candidates']:p.pop(key,None)
  p['tick']=50
  reply=mind.infer('letter',b.validate('letter',p),SimulatedOllama)
  rows[i]=dict(village=k,authorId=who,traceId=reply['traceId'],text=reply['text'],model=v.MODEL,contextDigest=reply['contextDigest'],observedTick=50)
 checkpoint(home,d)
 with patch.object(v,'health',return_value=run):
  with contextlib.redirect_stdout(io.StringIO()):assert not v.audit(home)[1]
  service=cp.Session(cp.Store(home/'My_World'/'world.sqlite3'),'test')
  before=service.call(dict(token='test',op='audit'))
  assert before['online'] and before['total']==3 and before['entered']==2 and before['missing']=='actor3' and before['letters']==3
  assert len(b.receipt_batch(root,seq)['acked'])==2
  after=service.call(dict(token='test',op='audit'))
  assert after['entered']==3 and not after['missing']
  print('PASS in-game verifier distinguishes proposed from entered for all three towns')
  with contextlib.redirect_stdout(io.StringIO()):assert v.audit(home)[1]
 import threading
 with patch.object(b,'SERVICE',b.Service(root,SimulatedOllama,'fixture-digest')), b.ThreadingHTTPServer(('127.0.0.1',0),b.Handler) as server:
  th=threading.Thread(target=server.serve_forever,daemon=True);th.start()
  try:
   port=server.server_address[1]
   with contextlib.redirect_stdout(io.StringIO()):
    assert not v.health(root,port)
    b.SERVICE.last_success_run=run
    assert v.health(root,port)==run
    assert not v.health(home,port)
    b.SERVICE.last_error='test failure'
    assert not v.health(root,port)
  finally:server.shutdown();th.join()
 print('PASS loopback HTTP health, matching installation, failed request and session checks.')
 print('PASS simulated responses through production ResidentMind, exact entry receipts, delivered letters and verifier. No live model used.')
