"""The verifier must reject missing attempt logs, stale runs, swapped mail, absent votes and corruption."""
import VERIFY_WORLD as v
from pathlib import Path
import tempfile,json,sqlite3,io,contextlib
from unittest.mock import patch
import local_checkpoint as cp

def wire(t):
 if not isinstance(t,dict):return t
 return {'rows':[[k,wire(x)] for k,x in sorted(t.items())]}

def checkpoint(home,d):
 env=dict(version=2,checksumFormat='typed-wire-v1',revision=1,writer='synthetic',savedAt=10,wire=wire(d))
 env['checksum']=cp.checksum(env)
 p=home/'My_World'/'world.sqlite3'
 fresh=not p.exists()
 db=cp.Store(p,create=fresh)
 db.commit(db.load()[0],json.dumps(env,separators=(',',':')).encode())

def test():
 with tempfile.TemporaryDirectory() as t:
  home=Path(t);(home/'My_World').mkdir()
  run='a'*32;root=home/'Resident_Minds'/run;root.mkdir(parents=True)
  d={k:{} for k in cp.PHYSICAL}
  d.update(simTick=100,time={'tick':100},construction={'components':{}},accounts={'1':{k:{} for k in ('inventory','heritage','position','skills','needs')}},hostLineage=dict(schema='heelkawn.host-context/1',world='b'*32,branch='c'*32,run=run,checkpointTick=100,snapshotStorage='available_not_verified',mutationJournal='unavailable',origin='fresh'))
  d['riverCouncil']=dict(ids={1:1,2:2},edges={i:dict(a=i,b=i%3+1,last=80,left='vote',right='vote',status='trade') for i in (1,2,3)})
  rows={};d['creatorBoard']={'rows':rows}
  for i,k in enumerate(['founding','1','2'],1):
   who='actor'+str(i);name='resident'+str(i);digest='d'*64
   d['people'][i]=dict(identityKey=who,name=name)
   if i>1:d['settlements'][i-1]=dict(name='Village '+k,members={1:name})
   rows[i]=dict(village=k,authorId=who,traceId='l',text='fixture '+who,model=v.MODEL,contextDigest=digest,observedTick=72,adviceTopic='tools')
   path=root/(v.fingerprint(who)+'.sqlite3')
   with contextlib.closing(sqlite3.connect(path)) as c:
    c.executescript('CREATE TABLE traces (id,kind,tick,status,raw,applied,digest,model);CREATE TABLE inference_attempts(trace,error,raw);CREATE TABLE resident_meta(identity,session);')
    c.execute('INSERT INTO resident_meta VALUES(?,?)',(who,run))
    c.executemany('INSERT INTO traces VALUES(?,?,?,?,?,?,?,?)',[('a','action',65,'proposed','{"action":"mine"}',70,digest,v.MODEL),('l','letter',72,'letter',json.dumps(dict(text=rows[i]['text'])),None,digest,v.MODEL)])
    c.executemany("INSERT INTO inference_attempts VALUES(?,NULL,'fixture')",[('a',),('l',)])
    c.commit()
  def audit(current=run):
   with patch.object(v,'health',return_value=current),contextlib.redirect_stdout(io.StringIO()):return v.audit(home)[1]
  checkpoint(home,d);assert audit() and not audit('e'*32)
  rows[3]['text']='wrong';checkpoint(home,d);assert not audit()
  rows[3]['text']='fixture actor3'
  for e in d['riverCouncil']['edges'].values():e['left']=e['right']=''
  checkpoint(home,d);assert not audit()
  for e in d['riverCouncil']['edges'].values():e['left']=e['right']='vote'
  checkpoint(home,d);assert audit()
  with contextlib.closing(sqlite3.connect(path)) as c:
   c.execute('UPDATE traces SET applied=NULL');c.commit();assert not audit()
   c.execute('UPDATE traces SET applied=70');c.execute('DELETE FROM inference_attempts');c.commit();assert not audit()
  with contextlib.closing(sqlite3.connect(home/'My_World/world.sqlite3')) as db:
   db.execute("UPDATE checkpoints SET digest='bad'");db.commit()
  try:audit()
  except ValueError:pass
  else:raise AssertionError('corruption accepted')
  print('PASS synthetic positive and negative checks for 3 villages, delivery, session, applied action, inference, votes, and bad save digest')
if __name__=='__main__':test()
