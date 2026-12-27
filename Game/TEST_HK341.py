import unittest,tempfile,json
from pathlib import Path
import local_checkpoint as cp,world_menu as wm,named_worlds as nw
def raw(tick=10):
 d={k:{} for k in cp.PHYSICAL};d.update(simTick=tick,time={'tick':tick},hostLineage={'schema':'heelkawn.host-context/1','world':'a'*32,'branch':'b'*32,'run':'c'*32,'checkpointTick':tick,'snapshotStorage':'available_not_verified','mutationJournal':'unavailable','origin':'fresh'},people={1:{'inventory':{'wood':4}}},construction={'components':{}},landWorks={'edits':{}})
 def wire(v):return {'rows':[[k,wire(v[k])] for k in sorted(v,key=lambda k:(isinstance(k,str),k))]} if isinstance(v,dict) else v
 r={'version':2,'checksumFormat':'typed-wire-v1','revision':1,'writer':'studio-fixture','savedAt':100,'wire':wire(d)};r['checksum']=cp.checksum(r);return json.dumps(r,separators=(',',':')).encode()

import studio_transport
from websockets.sync.client import connect
import threading

class Sessions(unittest.TestCase):
 def setUp(self):
  tmp=tempfile.TemporaryDirectory();self.addCleanup(tmp.cleanup)
  self.base=Path(tmp.name);self.menu=wm.WorldMenu(self.base,"a"*64)
 def req(self,op,**kwargs):
  return self.menu.call(dict(op='menu_'+op,token=self.menu.token,**kwargs))
 def test_restore_manage(self):
  self.req('select',run=None,mode='new',name='Forest')
  self.menu.store.commit(0,raw())
  path=self.base/'Forest'/'Resident_Minds';path.mkdir();(path/'ledger').write_bytes(b'kept')
  self.menu=wm.WorldMenu(self.base,"a"*64)
  self.assertEqual(self.req('info',name='Forest')['tick'],10)
  b=self.req('backup',name='Forest')['backup']
  self.req('rename',name='Forest',to='River')
  self.assertEqual(nw.validate(self.base/'River'),nw.validate(self.base/'Backups'/b))
  self.assertEqual((self.base/'Backups'/b/'Resident_Minds'/'ledger').read_bytes(),b'kept')
  with self.assertRaises(ValueError):self.req('delete',name='River')
  key=self.req('delete',name='River',confirm='River')['archive']
  self.assertEqual(nw.validate(self.base/'.Removed'/key)[4],raw())
  self.assertEqual(nw.names(self.base),[])
 def test_refuse(self):
  self.req('select',mode='new',name='Keep')
  for name in ['Keep','Backups','../x','',None]:
   with self.assertRaises(ValueError):self.req('delete',name=name,confirm=name)
  self.assertTrue((self.base/'Keep').exists())
 def test_socket_switch(self):
  with cp.start(None,self.menu.token,port=0,menu=self.menu) as server:
   worker=threading.Thread(target=server.serve_forever,daemon=True);worker.start()
   try:
    with connect('ws://127.0.0.1:'+str(server.socket.getsockname()[1]),compression=None) as ws:
     def call(op,run='a',**kw):
      ws.send(json.dumps(dict(id='1',token=self.menu.token,run=run,op=op,**kw)))
      return json.loads(ws.recv())['result']
     self.assertEqual(call('menu_list')['selected'],'')
     self.assertTrue(call('menu_select',mode='new',name='A')['selected'])
     self.assertEqual(call('load')['generation'],0)
     self.assertEqual(call('menu_list','b')['selected'],'')
     self.assertTrue(call('menu_rename','b',name='A',to='Forest')['renamed'])
     self.assertTrue(call('menu_select','b',mode='new',name='B')['selected'])
     self.assertIn('error',call('load'))
     self.assertIn('error',call('menu_list'))
     self.assertIn('error',call('begin',generation=0,bytes=10,tick=1))
     self.assertEqual(self.menu.folder.name,'B')
   finally:server.shutdown();worker.join(5)
