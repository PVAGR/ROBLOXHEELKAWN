"""Test normal startup with recursive scanning and user profile lookup forbidden."""
from pathlib import Path
from unittest.mock import patch
from tempfile import TemporaryDirectory
import json, hashlib
import first_run_301 as start
import launch_unified as unified
import launch_heelkawn as launcher
import hearth,local_checkpoint as cp

def make(folder,n,tick):
 g=folder/'Game'
 (g/'My_World').mkdir(parents=True)
 (g/start.versions.PLACES[n]).touch()
 db=cp.Store(g/'My_World/world.sqlite3',create=True)
 if tick:
  def wire(v):
   return {'rows':[[k,wire(a)] for k,a in sorted(v.items())]} if isinstance(v,dict) else v
  world={k:{} for k in cp.PHYSICAL}
  world.update(construction={'components':{}},simTick=tick,time={'tick':tick},hostLineage={'schema':'heelkawn.host-context/1','world':'a'*32,'branch':'b'*32,'run':'c'*32,'checkpointTick':tick,'snapshotStorage':'available_not_verified','mutationJournal':'unavailable','origin':'fresh'})
  r=dict(version=2,checksumFormat='typed-wire-v1',revision=1,writer='test',savedAt=100,wire=wire(world))
  r['checksum']=cp.checksum(r)
  db.commit(0,json.dumps(r,separators=(',',':')).encode())
  (g/'Resident_Minds').mkdir()
  (g/'Resident_Minds/fixture.txt').write_text('resident')
 return g
def digest(g):return hashlib.sha256((g/'My_World/world.sqlite3').read_bytes()).hexdigest()
def fail(*a):raise AssertionError('unexpected scan or prompt')
with TemporaryDirectory() as tmp:
 folder=Path(tmp)
 old=make(folder/'GPT_HEELKAWN_300_IMPLEMENTATION',300,9856)
 empty=make(folder/'GPT_HEELKAWN_301_IMPLEMENTATION',301,0)
 original=digest(old)
 dest=folder/'GPT_HEELKAWN_302_IMPLEMENTATION'/'Game';dest.mkdir(parents=True)
 with patch('os.walk',fail),patch.object(Path,'home',fail):
  assert start.adopt(dest,choose=fail)==old
  assert start.adopt(dest,choose=fail) is None
 assert digest(old)==digest(dest)==original
 assert (dest/'Resident_Minds/fixture.txt').read_text()=='resident'
 print('PASS same-drive HK300 pickup with empty HK301, no profile lookup, no walk, no repeat import')
 next_dest=folder/'New world'/'Game';next_dest.mkdir(parents=True)
 renamed=make(folder/'Name with spaces',301,9971)
 with patch('builtins.input',return_value='"'+str(renamed.parent)+'"'):
  assert start.pick([])==renamed.parent
 with patch('builtins.input',return_value='F'):assert start.pick([]) is None
 with patch.object(launcher,'ROOT',next_dest),patch.object(launcher,'bridge_status',return_value=None),patch.object(launcher,'ensure_ollama',return_value={'models':[{'name':'qwen3.5:9b'}]}),patch.object(launcher.b,'installed_digest',return_value='test'),patch.object(launcher.b,'check_pin'),patch.object(launcher.b,'hold_path',return_value=next_dest/'mark'),patch.object(launcher.b,'serve',side_effect=lambda fp,on_ready:on_ready()),patch.object(launcher,'open_world') as opened,patch.object(hearth,'boot',side_effect=lambda r,s:hearth.prepare(r,s)[2]),patch.object(start,'adopt',fail):
  assert unified.main(['--use-world',str(renamed.parent)])==0
  opened.assert_called_once()
 assert digest(next_dest)==digest(renamed)
 assert (next_dest/'My_World/HeelKawn_PRIVATE.rbxlx').is_file()
 print('PASS direct folder import and simulated Studio opening in one launcher call')
