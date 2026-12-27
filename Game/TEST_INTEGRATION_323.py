"""Actual local storage/transport and adapted frontier lifecycle checks. No native Roblox or Qwen."""
import os, tempfile, unittest, json, sqlite3, hashlib, threading, time
from pathlib import Path
from unittest.mock import patch
from contextlib import closing
import local_checkpoint as cp, named_worlds as worlds, launch_unified as ui, hearth
from TEST_EVOLUTION_306 import raw
from TEST_FRONTIER_320 import PRE, POST, adapt, run
ROOT=Path(__file__).resolve().parent
SRC=ROOT/'Complete_Embedded_Source/ServerStorage/HeelKawn/Frontier.luau'
class Integration(unittest.TestCase):
 def setUp(self):
  self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup);self.base=Path(self.tmp.name);self.slot=self.base/'Living';self.slot.mkdir();self.home=self.slot/'My_World';self.home.mkdir();self.token='a'*64;(self.home/'local.key').write_text(self.token);self.db=self.home/'world.sqlite3';self.store=cp.Store(self.db,create=True);self.store.commit(0,raw());self.minds=self.slot/'Resident_Minds';self.minds.mkdir();self.ledger=self.minds/'memory.sqlite3'
  with closing(sqlite3.connect(self.ledger)) as c:c.execute('create table knowledge (name text)');c.execute("insert into knowledge values ('Heat-tempered alloy')");c.commit()
 def test_primary_default_selects_existing_and_cancel(self):
  with patch.dict(os.environ,HEELKAWN_WORLD_ROOT=str(self.base)),patch.object(ui.launch,'main') as boot,patch.object(ui.launch,'verify',return_value=1),patch.object(ui,'reconcile',return_value=True),patch('builtins.input',side_effect=['#1','']):
   self.assertEqual(ui.main([]),0);boot.assert_called_once_with(self.slot,allow_existing=True,allow_tutor=True);self.assertEqual(ui.main([]),0);self.assertEqual(boot.call_count,1)
  self.assertEqual(worlds.names(self.base),['Living'])
 def test_explicit_fresh_and_new_only(self):
  with patch.dict(os.environ,HEELKAWN_WORLD_ROOT=str(self.base)),patch.object(ui.launch,'main') as boot,patch.object(ui.launch,'verify',return_value=1),patch.object(ui,'reconcile',return_value=True),patch('builtins.input',side_effect=['NEW Other']):
   self.assertEqual(ui.main([]),0);self.assertEqual(boot.call_args.args[0],self.base/'Other');self.assertFalse(boot.call_args.kwargs['allow_existing']);self.assertEqual(ui.main(['--fresh']),0);self.assertTrue(boot.call_args.args[0].name.startswith('Dev-'))
 def test_backup_from_primary_menu_and_import(self):
  with patch('builtins.input',side_effect=['BACKUP Living','#1']):self.assertEqual(ui.pick(self.base),('Living',False))
  target=next((self.base/'Backups').iterdir())
  with patch('builtins.input',side_effect=['RESTORE','#1','Recovered']):self.assertEqual(ui.pick(self.base),('Recovered',False))
  with patch('builtins.input',side_effect=['#1','Living']):
   with self.assertRaises(FileExistsError):ui.restore_pick(self.base)
  self.assertEqual(worlds.validate(self.base/'Recovered')[4],raw());self.assertEqual(worlds.history_manifest(self.minds),worlds.history_manifest(self.base/'Recovered/Resident_Minds'))
  with closing(sqlite3.connect(self.base/'Recovered/Resident_Minds/memory.sqlite3')) as c:self.assertEqual(c.execute('select name from knowledge').fetchone(),('Heat-tempered alloy',))
 def test_changed_history_rejected_before_publish(self):
  original=worlds.shutil.copytree
  def copy(src,dest):
   result=original(src,dest);(Path(src)/'new.txt').write_text('changed');return result
  with patch.object(worlds.shutil,'copytree',side_effect=copy):
   with self.assertRaisesRegex(ValueError,'resident history changed'):worlds.copy_closed(self.slot,self.base/'Copy')
  self.assertFalse((self.base/'Copy').exists());self.assertEqual(self.store.load()[4],raw())
 def test_checkpoint_reuses_validation_but_detects_tampering(self):
  with patch.object(cp,'inspect_details',wraps=cp.inspect_details) as check:
   self.store.load();self.store.load();self.assertEqual(check.call_count,0)
   self.store.commit(1,raw(11));self.store.load();self.assertEqual(check.call_count,1)
   with closing(sqlite3.connect(self.db)) as c:c.execute('update checkpoints set raw=? where generation=2',(raw(12),));c.commit()
   with self.assertRaises(ValueError):self.store.load()
 def test_restart_rejects_corrupt_history_and_keeps_generation(self):
  self.store.commit(1,raw(11));self.assertEqual(cp.Store(self.db).load()[:2],(2,11))
  with closing(sqlite3.connect(self.db)) as c:c.execute('update checkpoints set tick=99 where generation=2');c.commit()
  with self.assertRaises(ValueError):cp.Store(self.db)
 def test_two_independent_socket_sessions_commit_restore(self):
  from websockets.sync.client import connect
  def exchange(fn):
   server=cp.start(cp.Store(self.db),self.token,port=0);t=threading.Thread(target=server.serve_forever,daemon=True);t.start()
   try:
    with connect('ws://127.0.0.1:%d'%server.socket.getsockname()[1],compression=None) as ws:
     def call(op,**kw):
      ws.send(json.dumps(dict(id='test',token=self.token,op=op,**kw)));r=json.loads(ws.recv())['result'];self.assertNotIn('error',r);return r
     return fn(call)
   finally:server.shutdown();t.join(3);self.assertFalse(t.is_alive())
  def save(call):
   data=raw(12);self.assertEqual(call('load')['generation'],1);call('begin',bytes=len(data),generation=1);call('write',offset=0,hex=data.hex());self.assertEqual(call('commit')['generation'],2)
  exchange(save)
  def restore(call):
   row=call('load');self.assertEqual((row['generation'],row['tick']),(2,12));self.assertEqual(bytes.fromhex(call('read',offset=0)['hex']),raw(12))
  exchange(restore)
class Frontier(unittest.TestCase):
 def case(self,code):run(PRE+adapt(SRC.read_text())+POST+code)
 def test_restored_learning_no_false_credit_or_lost_history(self):self.case('''
 local resume=up(F.init,'resumeResident');local n=h.folk[1];n.activity='Learning';n.goal={x=1,y=2,z=3};n.lessonTeacher='old';n.lessonUntil=1100;n.modelWork={id='a',choice='learn:old',run='previous'};n.knowledge.old={tick=1};n.practice.old=8
 resume(n,1000);assert(not n.goal and not n.lessonTeacher and not n.lessonUntil and not n.modelWork and n.activity=='Considering next undertaking');assert(n.knowledge.old.tick==1 and n.practice.old==8 and n.lastModelOutcome.unknown and n.lastModelOutcome.run=='previous' and not n.lastModelOutcome.completed)
 ''')
 def test_restored_cargo_and_physical_goal_survive(self):self.case('''
 local resume=up(F.init,'resumeResident');local n=h.folk[1];n.activity='Delivering';n.cargo='food';n.load=2;n.goal={x=1,y=2,z=3};n.modelIntent={id='a',choice='practice',run='previous'};resume(n,1000);assert(n.cargo=='food' and n.load==2 and n.goal.x==1 and n.activity=='Delivering' and not n.modelIntent and n.lastModelOutcome.unknown)
 ''')
 def test_expired_model_intent_does_not_block_new_requests(self):self.case('''
 local expire=up(F.step,'expireIntent');local n=h.folk[1];n.modelIntent={id='a',choice='practice',run='current',expires=100};n.goal={x=1,y=2,z=3};expire(n,100);assert(n.modelIntent);expire(n,101);assert(not n.modelIntent and n.goal.x==1 and n.lastModelOutcome.stage=='expired before dispatch' and n.lastModelOutcome.completed==false)
 ''')
if __name__=='__main__':unittest.main(verbosity=2)
