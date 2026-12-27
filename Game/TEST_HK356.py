"""Offline regressions against the shipped source. No Roblox or real saves used."""
import json, tempfile, unittest, threading, sqlite3
from pathlib import Path
from unittest.mock import patch
from contextlib import closing
import local_checkpoint as cp, named_worlds as nw, world_menu as wm
from TEST_HK341 import raw
from websockets.sync.client import connect
from lua_test_harness import run as lua

class WorldSlots(unittest.TestCase):
    def setUp(self):
        tmp=tempfile.TemporaryDirectory(); self.addCleanup(tmp.cleanup)
        self.base=Path(tmp.name); self.menu=wm.WorldMenu(self.base,'a'*64)
    def req(self,op,**kw):return self.menu.call(dict(op='menu_'+op,token=self.menu.token,**kw))
    def create(self,name='Forest'):
        self.req('select',mode='new',name=name); self.menu.store.commit(0,raw()); self.menu=wm.WorldMenu(self.base,'a'*64)
        p=self.base/name; (p/'Resident_Minds').mkdir(); (p/'Resident_Minds'/'history').write_bytes(b'keep')
        return p
    def test_corrupt_save_removable_and_archived_exactly(self):
        p=self.create(); db=p/'My_World/world.sqlite3'; db.write_bytes(b'broken but preserved'); key=(p/'My_World/local.key').read_bytes()
        row=self.req('list')['worlds'][0]; self.assertIn('problem',row)
        with self.assertRaises((ValueError,sqlite3.Error)):self.req('select',mode='load',name='Forest')
        self.assertIsNone(self.menu.store)
        with self.assertRaises(ValueError):self.req('delete',name='Forest',confirm='wrong')
        result=self.req('delete',name='Forest',confirm='Forest'); archive=self.base/'.Removed'/result['archive']
        self.assertFalse(p.exists()); self.assertEqual(self.req('list')['worlds'],[])
        self.assertEqual((archive/'My_World/world.sqlite3').read_bytes(),b'broken but preserved'); self.assertEqual((archive/'My_World/local.key').read_bytes(),key); self.assertEqual((archive/'Resident_Minds/history').read_bytes(),b'keep')
    def test_missing_database_or_key_can_be_removed(self):
        p=self.create(); (p/'My_World/world.sqlite3').unlink(); self.assertIn('missing',self.req('list')['worlds'][0]['problem'])
        self.assertTrue(self.req('delete',name='Forest',confirm='Forest')['deleted'])
        p=self.create('Second'); (p/'My_World/local.key').unlink(); self.assertIn('missing',self.req('list')['worlds'][0]['problem']); self.assertTrue(self.req('delete',name='Second',confirm='Second')['deleted'])
    def test_pending_hold_never_moved(self):
        p=self.create(); marker=p/'Resident_Minds/HK276_inference_uncertain.json'; marker.write_bytes(b'evidence'); (p/'My_World/local.key').write_text('bad')
        with self.assertRaisesRegex(ValueError,'Pending Qwen'):self.req('delete',name='Forest',confirm='Forest')
        self.assertEqual(marker.read_bytes(),b'evidence'); self.assertFalse((self.base/'.Removed').exists())
    def test_title_recovery_hook_must_preserve_evidence(self):
        p=self.create(); marker=p/'Resident_Minds/HK276_inference_uncertain.json'; marker.write_bytes(b'evidence')
        calls=[]
        def hold(name):calls.append(name)
        self.menu.recover_pending=hold
        with self.assertRaisesRegex(ValueError,'Pending Qwen'):self.req('delete',name='Forest',confirm='Forest')
        self.assertEqual(calls,['Forest']); self.assertEqual(marker.read_bytes(),b'evidence')
        # Simulate only the already-tested proof-based recovery's successful archival.
        def recovered(name):marker.rename(marker.with_name('uncertain.archived'))
        self.menu.recover_pending=recovered
        r=self.req('delete',name='Forest',confirm='Forest'); self.assertEqual((self.base/'.Removed'/r['archive']/'Resident_Minds/uncertain.archived').read_bytes(),b'evidence')
    def test_retired_bridge_cannot_refresh(self):
        import session_bridge_325 as sb,model_bridge as b,launch_heelkawn as l
        svc=b.Service(self.base/'Resident_Minds',require_verified=True);svc.retired=True;svc.external_hold=True
        with patch.object(sb,'recover') as recovery:
            self.assertFalse(sb.refresh(svc,self.base,l));recovery.assert_not_called();self.assertTrue(svc.external_hold)
    def test_linked_archive_and_save_refused(self):
        p=self.create(); dest=self.base/'outside'; dest.mkdir(); (self.base/'.Removed').symlink_to(dest,target_is_directory=True)
        with self.assertRaisesRegex(ValueError,'Linked archive'):self.req('delete',name='Forest',confirm='Forest')
        self.assertTrue(p.is_dir()); self.assertEqual(list(dest.iterdir()),[])
        (self.base/'.Removed').unlink(); (p/'My_World/local.key').unlink(); (p/'My_World/local.key').symlink_to(dest/'missing')
        with self.assertRaisesRegex(ValueError,'Linked save'):self.req('delete',name='Forest',confirm='Forest')
    def test_rename_permission_failure_preserves_slot(self):
        p=self.create()
        with patch.object(Path,'rename',side_effect=PermissionError('busy')):
            with self.assertRaisesRegex(ValueError,'nothing was deleted'):self.req('delete',name='Forest',confirm='Forest')
        self.assertEqual(nw.validate(p)[4],raw())
    def test_stale_unselected_play_cannot_reclaim_menu(self):
        self.req('list',run='first'); self.req('list',run='second')
        with self.assertRaisesRegex(ValueError,'ended'):self.req('list',run='first')
        self.assertEqual(self.menu.run,'second')
    def test_socket_reload_and_delete_preserves_checkpoint(self):
        p=self.create()
        with cp.start(None,self.menu.token,port=0,menu=self.menu) as server:
            worker=threading.Thread(target=server.serve_forever,daemon=True);worker.start()
            try:
                with connect('ws://127.0.0.1:'+str(server.socket.getsockname()[1]),compression=None) as ws:
                    def call(op,run='one',**kw):
                        ws.send(json.dumps(dict(id='x',token=self.menu.token,run=run,op=op,**kw)));return json.loads(ws.recv())['result']
                    self.assertEqual(call('menu_list')['worlds'][0]['tick'],10)
                    self.assertTrue(call('menu_select',mode='load',name='Forest')['selected'])
                    self.assertEqual(call('load')['generation'],1)
                    self.assertEqual(bytes.fromhex(call('read',offset=0)['hex']),raw())
                    self.assertIn('error',call('menu_delete',name='Forest',confirm='Forest'))
                    self.assertEqual(call('menu_list','two')['selected'],'')
                    self.assertIn('error',call('load'))
                    r=call('menu_delete','two',name='Forest',confirm='Forest'); self.assertTrue(r['deleted']); self.assertFalse(p.exists())
                    a=self.base/'.Removed'/r['archive']; self.assertEqual(nw.validate(a)[4],raw());self.assertEqual((a/'Resident_Minds/history').read_bytes(),b'keep')
            finally:server.shutdown();worker.join(5)

HOST=(Path(__file__).parent/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text(encoding='utf8')
SITE=HOST[HOST.index('   local function chooseWorldTreeSite()'):HOST.index('   local center,entry,entryAngle,entryDeckY,scenicOnly=chooseWorldTreeSite()')]
PREFIX='''
local radius,scale,segments,turns=675,84,120,2
local baseClear=225
local function near(a,b,r)return (a.X-b.X)^2+(a.Z-b.Z)^2<r*r end
local function point(x,z,y)return {X=x,Z=z,Y=y or 40} end
local trees,bushes,stones={},{},{}
local task={wait=function()end}
local HKDiag={town={centers={}}}
local Construction={hasComponentsNearXZ=function()return false end}
local function groundPos(x,z)return point(x,z)end
'''
class WorldTree(unittest.TestCase):
    def test_flat_site_uses_real_radius(self):
        lua(PREFIX+SITE+'''local p,g,a,h,scenic=chooseWorldTreeSite();assert(p.X==0 and p.Z==0 and not scenic);assert(math.abs(g.X-760)<.01 and h==42)''')
    def test_developed_central_area_searches_beyond_old_candidates(self):
        lua(PREFIX+'''Construction.hasComponentsNearXZ=function(x,z,r)return r>=300 and x*x+z*z<600^2 end\n'''+SITE+'''local p,g,a,h,scenic=chooseWorldTreeSite();assert(p and not scenic and p.X*p.X+p.Z*p.Z>=600^2);assert(math.abs((g.X-p.X)^2+(g.Z-p.Z)^2-760^2)<.01)''')
    def test_no_safe_approach_has_nonphysical_fallback(self):
        lua(PREFIX+'''Construction.hasComponentsNearXZ=function(x,z,r)return r==18 end\n'''+SITE+'''local p,g,a,h,scenic=chooseWorldTreeSite();assert(p and scenic and g==nil and h==nil)''')
    def test_no_safe_center_does_not_force_landmark(self):
        lua(PREFIX+'''Construction.hasComponentsNearXZ=function()return true end\n'''+SITE+'''local p=chooseWorldTreeSite();assert(p==nil)''')
    def test_full_and_scenic_wiring(self):
        self.assertIn('tree.ModelStreamingMode=Enum.ModelStreamingMode.Persistent',HOST)
        self.assertLess(HOST.index('if scenicOnly then'),HOST.index('cylinder(landmark,"TrunkCore"'))
        self.assertIn('Saved-world launcher connection unavailable',HOST)
if __name__=='__main__':unittest.main(verbosity=2)
