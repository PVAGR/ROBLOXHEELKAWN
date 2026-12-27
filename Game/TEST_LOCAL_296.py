from pathlib import Path
import tempfile, json,threading,sys,sqlite3
import hearth,local_checkpoint as cp
root=Path(__file__).resolve().parent
with tempfile.TemporaryDirectory() as tmp:
 folder=Path(tmp)
 store,token,p=hearth.prepare(folder,root/'HeelKawn_296_LanternWard.rbxlx')
 assert token in p.read_text(encoding='utf-8')
 assert hearth.prepare(folder,root/'HeelKawn_296_LanternWard.rbxlx')[1]==token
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
 try:hearth.prepare(folder,root/'HeelKawn_296_LanternWard.rbxlx')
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
 with patch.object(launcher,'ROOT',second),patch.object(launcher,'ensure_ollama',return_value={'models':[{'name':'qwen3.5:9b'}]}),patch.object(launcher,'bridge_status',return_value=None),patch.object(launcher.b,'installed_digest',return_value='installed'),patch.object(launcher.b,'check_pin'),patch.object(launcher.b,'preflight',side_effect=AssertionError('startup inference')),patch.object(launcher.b,'hold_path',return_value=second/'hold'),patch.object(launcher.b,'serve',side_effect=lambda fp,on_ready:on_ready()),patch.object(launcher,'open_world') as opened,patch.object(hearth,'boot',side_effect=lambda r,s:hearth.prepare(r,s)[2]):
  before=launcher.WORLD
  try:launcher.main();opened.assert_called_once()
  finally:launcher.WORLD=before
 print("PASS staged launcher with simulated installed-model fingerprint and Studio open")

import RETURN_WORLD as rw
with tempfile.TemporaryDirectory() as td:
 base=Path(td)
 for release in (291,292,293,294,295):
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
