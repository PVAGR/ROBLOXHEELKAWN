from pathlib import Path
import tempfile, json,threading,sys,sqlite3
import hearth,local_checkpoint as cp
root=Path(__file__).resolve().parent
with tempfile.TemporaryDirectory() as tmp:
 folder=Path(tmp)
 store,token,p=hearth.prepare(folder,root/'HeelKawn_314_CommonGround.rbxlx')
 assert token in p.read_text(encoding='utf-8')
 assert hearth.prepare(folder,root/'HeelKawn_314_CommonGround.rbxlx')[1]==token
 server=cp.start(store,token,0)
 thread=threading.Thread(target=server.serve_forever,daemon=True);thread.start()
 from websockets.sync.client import connect
 with connect('ws://127.0.0.1:'+str(server.socket.getsockname()[1])) as ws:
  for key in ['bad',token]:
   ws.send(json.dumps(dict(op='load',token=key,id='1')))
   r=json.loads(ws.recv())['result']
   if key==token:assert r['generation']==0
   else:assert 'error' in r
 server.shutdown()
 print("PASS launcher staging, same key, real loopback WebSocket handshake, wrong-key refusal")
 path=store.path
 path.rename(path.with_suffix('.saved'))
 try:hearth.prepare(folder,root/'HeelKawn_314_CommonGround.rbxlx')
 except FileNotFoundError:pass
 else:raise AssertionError('Missing world replaced')
 print("PASS missing existing database cannot be replaced by launcher")

from unittest.mock import patch
import launch_heelkawn as launcher
def world(tick=10,world='a'*32):
 d={k:{} for k in cp.PHYSICAL};d.update(simTick=tick,time={'tick':tick},hostLineage={'schema':'heelkawn.host-context/1','world':world,'branch':'b'*32,'run':'c'*32,'checkpointTick':tick,'snapshotStorage':'available_not_verified','mutationJournal':'unavailable','origin':'fresh'},construction={'components':{1:{'id':1,'type':'bed','position':{1:2,2:3,3:4}}}},people={1:{'name':'Dawn','inventory':{'wood':4,'stone':0,7:'sparse'}}},landWorks={'edits':{1:{'x':-4,'material':'Ground'}}})
 return d

def wire(v):
 if not isinstance(v,dict):return v
 return {'rows':[[k,wire(v[k])] for k in sorted(v,key=lambda k:(isinstance(k,str),k))]}
def raw(tick=10,**kw):
 r={'version':2,'checksumFormat':'typed-wire-v1','revision':1,'writer':'studio-fixture','savedAt':100,'wire':wire(world(tick,**kw))};r['checksum']=cp.checksum(r);return json.dumps(r,ensure_ascii=False,separators=(',',':')).encode()

with tempfile.TemporaryDirectory() as td:
 base=Path(td)
 first=base/'Old Game';first.mkdir()
 second=base/'Clean Game';second.mkdir()
 (first/'HeelKawn_291_Hearth.rbxlx').touch()
 old=first/'My_World';old.mkdir()
 db=cp.Store(old/'world.sqlite3',create=True)
 payload=raw(12);db.commit(0,payload)
 (first/'Resident_Minds').mkdir()
 (first/'Resident_Minds'/'test.txt').write_text('test ledger marker')
 hearth.import291(second,first)
 assert cp.Store(second/'My_World'/'world.sqlite3').load()[4]==payload==db.load()[4]
 assert (second/'Resident_Minds'/'test.txt').read_text()=='test ledger marker'
 try:hearth.import291(second,first)
 except FileExistsError:pass
 else:raise AssertionError('overwrite')
 print("PASS HK291 copy import, resident folder, source intact, duplicate refused")
 fresh=base/'Fresh';fresh.mkdir()
 with patch.object(launcher,'ensure_ollama',return_value={'models':[{'name':'qwen3.5:9b'}]}),patch.object(launcher,'bridge_status',return_value=None),patch.object(launcher.b,'installed_digest',return_value='installed'),patch.object(launcher.b,'check_pin'),patch.object(launcher.b,'preflight',side_effect=AssertionError('startup inference')),patch.object(launcher.b,'hold_path',return_value=fresh/'hold'),patch.object(launcher.b,'serve',side_effect=lambda fp,on_ready:on_ready()),patch.object(launcher,'open_world') as opened,patch.object(hearth,'boot',side_effect=lambda r,s:hearth.prepare(r,s)[2]):
  before=launcher.WORLD
  try:launcher.main(fresh);opened.assert_called_once()
  finally:launcher.WORLD=before

 print("PASS staged launcher with simulated installed-model fingerprint and Studio open")

import RETURN_WORLD as rw
with tempfile.TemporaryDirectory() as td:
 base=Path(td)
 for release in (291,292,293,294,295,296,297,298,299,300):
  src=base/('Older Game '+str(release));src.mkdir()
  (src/rw.PLACES[release]).touch()
  (src/'My_World').mkdir()
  db=cp.Store(src/'My_World/world.sqlite3',create=True)
  db.commit(0,raw(8))
  dest=base/('New Game '+str(release));dest.mkdir()
  assert rw.findcopy(dest,release,[base])==src
  assert cp.Store(dest/'My_World/world.sqlite3').load()[4]==db.load()[4]
  try:rw.findcopy(dest,release,[base])
  except ValueError:pass
  else:raise AssertionError('overwrite')
  print('PASS discovery, copy and overwrite protection for',release)

import first_run_301 as startup
with tempfile.TemporaryDirectory() as td:
 base=Path(td)
 src=base/'HK300'/'Game'
 (src/'My_World').mkdir(parents=True)
 (src/rw.PLACES[300]).touch()
 old=cp.Store(src/'My_World/world.sqlite3',create=True)
 old.commit(0,raw(427))
 (src/'Resident_Minds').mkdir()
 (src/'Resident_Minds'/'ledger.txt').write_text('preserve')
 dest=base/'HK301'/'Game';dest.mkdir(parents=True)
 assert startup.adopt(dest,[base],lambda _:1/0)==src
 assert (dest/'Resident_Minds/ledger.txt').read_text()=='preserve'
 assert cp.Store(dest/'My_World/world.sqlite3').load()==old.load()
 assert startup.adopt(dest,[base],lambda _:1/0)==None
 duplicate=base/'second';duplicate.mkdir()
 import shutil
 shutil.copytree(src,duplicate/'Game')
 empty=base/'clean';empty.mkdir()
 def choose(rows):
  assert len(rows)==2
  return src
 assert startup.adopt(empty,[base],choose)==src
 print('PASS single-click copy from HK300, original intact, ledger preserved, repeat startup, ambiguous source selection')

with tempfile.TemporaryDirectory() as d:
 db=cp.Store(Path(d)/'world.sqlite3',create=True)
 session=cp.Session(db,'test')
 def call(op,**kw):return session.call(dict(op=op,token='test',**kw))
 payload=raw(88)
 def save():
  call('begin',generation=0,bytes=len(payload))
  call('write',offset=0,hex=payload.hex())
  return call('commit')
 with patch.object(db,'load',return_value=(1,88,None,None,b'wrong bytes')):
  try:save()
  except ValueError as e:assert 'readback' in str(e)
  else:raise AssertionError("false acknowledgment")
 assert save()==dict(generation=1,tick=88,readback=True,bytes=len(payload))
 assert call('fault',tick=89,detail="synthetic pause")['recorded']
 assert 'synthetic pause' in (Path(d)/'LAST_SIMULATION_ERROR.txt').read_text()
 assert db.load()[4]==payload
 print("PASS wrong readback refused, safe identical retry, separate crash diagnostic leaves last save intact")
