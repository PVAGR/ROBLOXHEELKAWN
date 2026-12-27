import json,os,tempfile,threading,unittest
from pathlib import Path
from unittest.mock import patch
from contextlib import closing
import sqlite3
import local_checkpoint as cp,named_worlds as worlds,world_menu as wm,launch_unified as ui
from TEST_EVOLUTION_306 import raw
from websockets.sync.client import connect

class MenuTests(unittest.TestCase):
 def setUp(self):
  self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup);self.base=Path(self.tmp.name)
  self.slot=self.base/'OldWorld';self.home=self.slot/'My_World';self.home.mkdir(parents=True);(self.home/'local.key').write_text('a'*64)
  self.store=cp.Store(self.home/'world.sqlite3',create=True);self.store.commit(0,raw());self.minds=self.slot/'Resident_Minds';self.minds.mkdir();(self.minds/'history.txt').write_text('old memory')
  self.menu=wm.WorldMenu(self.base,'b'*64)
 def call(self,op,**kw):return self.menu.call(dict(op=op,token='b'*64,**kw))
 def test_list_read_only(self):
  before=(self.home/'world.sqlite3').read_bytes();r=self.call('menu_list');self.assertEqual(r['worlds'][0]['tick'],10);self.assertEqual(r['selected'],'');self.assertIsNone(self.menu.store);self.assertEqual(before,(self.home/'world.sqlite3').read_bytes())
 def test_new_never_overwrites_and_retries_idempotent(self):
  for name in ['OldWorld','oldworld','../escape','Backups']:
   with self.assertRaises((ValueError,FileExistsError)):self.call('menu_select',mode='new',name=name)
  self.assertEqual(self.call('menu_select',mode='new',name='NewWorld')['name'],'NewWorld');self.assertEqual(self.call('menu_select',mode='new',name='NewWorld')['name'],'NewWorld');self.assertEqual(self.menu.store.load()[0],0)
  with self.assertRaises(ValueError):self.call('menu_select',mode='load',name='OldWorld')
  self.assertEqual(self.store.load()[4],raw());self.assertEqual((self.minds/'history.txt').read_text(),'old memory')
 def test_unnamed_new(self):
  name=self.call('menu_select',mode='new',name='')['name'];self.assertTrue(name.startswith('World-'));self.assertEqual(self.call('menu_select',mode='new',name='')['name'],name);self.assertEqual(len(worlds.names(self.base)),2)
 def test_corrupt_save_refused(self):
  (self.home/'local.key').write_text('bad')
  with self.assertRaises(ValueError):self.call('menu_select',mode='load',name='OldWorld')
  self.assertFalse(self.menu.ready.is_set());self.assertIsNone(self.menu.store)
 def test_real_socket_load_and_auth(self):
  with cp.start(None,'b'*64,port=0,menu=self.menu) as server:
   t=threading.Thread(target=server.serve_forever,daemon=True);t.start()
   try:
    with connect('ws://127.0.0.1:%s'%server.socket.getsockname()[1],compression=None) as ws:
     def call(op,token='b'*64,**kw):
      ws.send(json.dumps(dict(id='1',op=op,token=token,**kw)));return json.loads(ws.recv())['result']
     self.assertIn('error',call('load'));self.assertIn('error',call('menu_list',token='c'*64));self.assertEqual(call('menu_list')['worlds'][0]['name'],'OldWorld')
     self.assertTrue(call('menu_select',mode='load',name='OldWorld')['selected']);self.assertEqual(call('load')['generation'],1);self.assertEqual(bytes.fromhex(call('read',offset=0)['hex']),raw())
     self.assertIn('error',call('menu_select',mode='new',name='Other'))
    self.assertEqual((self.home/'local.key').read_text(),'a'*64)
   finally:server.shutdown();t.join(5)
 def test_default_launcher_no_console_prompt(self):
  with patch.dict(os.environ,HEELKAWN_WORLD_ROOT=str(self.base)),patch.object(ui.launch,'verify',return_value=1),patch.object(ui,'reconcile',return_value=True),patch.object(wm,'run') as run,patch('builtins.input',side_effect=AssertionError('console prompt')):
   self.assertEqual(ui.main([]),0);run.assert_called_once_with(self.base,ui.launch,allow_tutor=True)
  self.assertEqual(worlds.names(self.base),['OldWorld'])
 def test_launch_neutral_then_bind(self):
  from unittest.mock import Mock
  import re,session_bridge_325 as sb,model_bridge as b
  seen=[]
  def opened(path):
   text=path.read_text();self.assertIn('Config.LOCAL_WORLD_MENU = true',text);self.assertIn('Config.HK304_TUTOR = true',text)
   token=re.search(r'Config.LOCAL_CHECKPOINT_TOKEN = "([a-f0-9]{64})"',text)[1]
   save=int(re.search(r'ws://localhost:(\d+)/sounds',text)[1]);actor=next(int(p) for p in re.findall(r"ws://localhost:(\d+)'",text) if int(p)!=save);http=int(re.search(r'http://127.0.0.1:(\d+)',text)[1])
   self.assertEqual(len({save,actor,http}),3);self.assertTrue(all(p not in (8766,8767,8768) for p in (save,actor,http)))
   with connect('ws://127.0.0.1:%s'%actor,compression=None) as ws:
    ws.send(json.dumps(dict(id='1',path='hello',data={})));self.assertFalse(json.loads(ws.recv())['result']['modelReady'])
   self.assertEqual(worlds.names(self.base),['OldWorld'])
   with connect('ws://127.0.0.1:%s'%save,compression=None) as ws:
    ws.send(json.dumps(dict(id='1',op='menu_select',token=token,mode='load',name='OldWorld')));self.assertTrue(json.loads(ws.recv())['result']['selected'])
  def refresh(service,base,launch):
   seen.append(service.root);raise KeyboardInterrupt
  with patch.object(sb,'legacy_clear',return_value=True),patch.object(sb,'refresh',side_effect=refresh),patch.object(ui.launch,'open_world',side_effect=opened),patch.object(b,'DATA',self.minds):
   with self.assertRaises(KeyboardInterrupt):wm.run(self.base,ui.launch,True)
  self.assertEqual(seen,[self.minds]);self.assertEqual(self.store.load()[4],raw())
if __name__=='__main__':unittest.main(verbosity=2)
