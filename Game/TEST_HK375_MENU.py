"""Exercise selection through the launcher against disposable directories."""
import json, sqlite3, tempfile, threading, unittest
from pathlib import Path
import local_checkpoint as cp
import named_worlds as worlds
from world_menu import WorldMenu, write_private_place


class BulkMenu(unittest.TestCase):
    def setUp(self):
        tmp=tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root=Path(tmp.name)
        self.menu=WorldMenu(self.root,'test')
        for name in ['First','Second','Third','Backups']:
            (self.root/name).mkdir()
            (self.root/name/'history').write_bytes(name.encode())
        self.call('menu_list')

    def call(self,op,**kwargs):
        return self.menu.call(dict(token='test',run='one',op=op,**kwargs))

    def delete(self,names):
        return self.call('menu_delete_many',confirm=len(names),names=names)

    def test_subset_and_archive(self):
        self.assertEqual(self.delete(['First','Third'])['removed'],['First','Third'])
        self.assertEqual(worlds.names(self.root),['Second'])
        self.assertEqual(sorted(p.read_bytes() for p in (self.root/'.Removed').glob('*/history')),[b'First',b'Third'])
        self.assertTrue((self.root/'Backups/history').exists())

    def test_all_pages_snapshot_over_socket(self):
        for i in range(42): (self.root/('Test'+str(i))).mkdir()
        with cp.start(None,self.menu.token,port=0,menu=self.menu) as server:
            from websockets.sync.client import connect
            worker=threading.Thread(target=server.serve_forever,daemon=True)
            worker.start()
            try:
                with connect('ws://127.0.0.1:'+str(server.socket.getsockname()[1]),compression=None) as ws:
                    def request(op,**kw):
                        ws.send(json.dumps(dict(id='1',token='test',run='one',op=op,**kw)))
                        return json.loads(ws.recv())['result']
                    rows=request('menu_list',page=2)
                    names=rows['names']
                    self.assertEqual((len(names),len(rows['worlds'])),(45,5))
                    (self.root/'AddedLater').mkdir()
                    for batch in [names[:40],names[40:]]:
                        result=request('menu_delete_many',names=batch,confirm=len(batch))
                        self.assertEqual(result,dict(removed=batch,failed=[]))
                    self.assertEqual(worlds.names(self.root),['AddedLater'])
            finally:
                server.shutdown()
                worker.join(5)

    def test_malformed_or_unconfirmed(self):
        for names in [[],['First','First'],['First','../x'],['First','Backups'],['First',1],['First']*41]:
            with self.assertRaises(ValueError): self.delete(names)
        with self.assertRaises(ValueError): self.call('menu_delete_many',names=['First'],confirm=True)
        self.assertFalse((self.root/'.Removed').exists())

    def test_protected_and_missing(self):
        hold=self.root/'First/Resident_Minds/HK276_inference_uncertain.json'
        hold.parent.mkdir()
        hold.touch()
        r=self.delete(['First','Missing','Second'])
        self.assertEqual(r['removed'],['Second'])
        self.assertEqual([item['name'] for item in r['failed']],['First','Missing'])
        self.assertTrue(hold.exists())

    def test_failed_move_keeps_original_and_allows_others(self):
        from unittest.mock import patch
        rename=Path.rename
        def move(path,target):
            if path.name=='First':
                raise PermissionError('open elsewhere')
            return rename(path,target)
        with patch.object(Path,'rename',move):
            result=self.delete(['First','Second'])
        self.assertEqual(result['removed'],['Second'])
        self.assertEqual(result['failed'][0]['name'],'First')
        self.assertEqual((self.root/'First/history').read_bytes(),b'First')

    def test_corrupt_load_then_archive(self):
        home=self.root/'First/My_World'
        home.mkdir()
        (home/'local.key').write_text('a'*64)
        (home/'world.sqlite3').write_bytes(b'corrupt')
        with self.assertRaises((ValueError,sqlite3.Error)):
            self.call('menu_select',mode='load',name='First')
        self.assertEqual(self.delete(['First','Second'])['removed'],['First','Second'])
        saved=next((self.root/'.Removed').glob('First-*/My_World/world.sqlite3'))
        self.assertEqual(saved.read_bytes(),b'corrupt')

    def test_active_and_retired(self):
        self.call('menu_select',mode='new',name='Current')
        with self.assertRaises(ValueError): self.delete(['Current','First'])
        self.menu.call(dict(token='test',op='menu_list',run='two'))
        with self.assertRaises(ValueError): self.delete(['First'])
        self.assertTrue((self.root/'Current').exists())
        self.assertTrue((self.root/'First').exists())

class FreshPlace(unittest.TestCase):
    def test_streamed_grid_round_trip_and_old_physics_removed(self):
        import base64, zlib, random
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            (root/'WideTerrain').mkdir()
            asset=root/'WideTerrain/Fresh371.zlib'
            grid=random.Random(4401).randbytes(786439)
            asset.write_bytes(zlib.compress(grid))
            text=('<BinaryString name="PhysicsGrid">old</BinaryString>'
                  '<BinaryString name="SmoothGrid">old</BinaryString>')
            place=root/'test.rbxlx'
            write_private_place(place,text,root)
            self.assertEqual(place.read_bytes(),
                b'<BinaryString name="SmoothGrid">'+base64.b64encode(grid)+b'</BinaryString>')
            asset.write_bytes(asset.read_bytes()[:-1])
            with self.assertRaises(ValueError):
                write_private_place(place,text,root)
