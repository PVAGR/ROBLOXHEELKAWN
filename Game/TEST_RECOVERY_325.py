import tempfile,unittest,json,os,socket
from pathlib import Path
from unittest.mock import patch,Mock
import model_bridge as b, recovery_325 as r, session_bridge_325 as sb, launch_heelkawn as l
from websockets.sync.client import connect
import TEST_GEOGRAPHY_321 as geography
class Recovery(unittest.TestCase):
 def setUp(self):
  self.tmp=tempfile.TemporaryDirectory();self.addCleanup(self.tmp.cleanup);self.base=Path(self.tmp.name);self.root=self.base/'Old'/'Resident_Minds';self.root.mkdir(parents=True)
 def test_old_epoch_never_bypassed(self):
  b.claim_inference(self.root,'watch');p=b.hold_path(self.root)
  with patch.object(b,'hold_path',return_value=self.root/'HK276_inference_uncertain.json'),patch.object(r.os,'name','nt'),patch.object(r,'_prior_session',return_value='owner exited'),patch.object(r,'model_epoch_ended',return_value=False),patch.object(r,'legacy_clear',return_value=True):
   self.assertTrue(r.recover(self.base,['Old'],b));self.assertTrue(p.exists())
  with patch.object(b,'hold_path',return_value=self.root/'HK276_inference_uncertain.json'),patch.object(r.os,'name','nt'),patch.object(r,'_prior_session',return_value='owner exited'),patch.object(r,'model_epoch_ended',return_value=True),patch.object(r,'legacy_clear',return_value=True):
   self.assertEqual(r.recover(self.base,['Old'],b),[]);self.assertFalse(p.exists());self.assertEqual(len(list(self.root.glob('*.archived'))),1)
 def test_live_owner_never_archived(self):
  b.claim_inference(self.root,'watch')
  with patch.object(b,'hold_path',return_value=self.root/'HK276_inference_uncertain.json'),patch.object(r.os,'name','nt'),patch.object(r,'_prior_session',return_value=None),patch.object(r,'model_epoch_ended',return_value=True):self.assertTrue(r.recover(self.base,['Old'],b));self.assertTrue(b.hold_path(self.root).exists())
 def test_cross_world_hold_then_recovery(self):
  new=self.base/'New'/'Resident_Minds';new.mkdir(parents=True);s=b.Service(new,require_verified=True);s.external_hold=True
  with patch.object(sb,'recover',side_effect=[['old hold'],[]]),patch.object(l,'verify_model',return_value='digest') as probe,patch.object(b,'validate'):
   self.assertFalse(sb.refresh(s,self.base,l));self.assertTrue(s.submit('watch',{})['unavailable']);probe.assert_not_called()
   self.assertTrue(sb.refresh(s,self.base,l));self.assertTrue(s.connection_status()['modelReady']);probe.assert_called_once()
 def test_own_uncertain_requires_archive(self):
  b.claim_inference(self.root,'watch');s=b.Service(self.root,require_verified=True)
  with patch.object(sb,'recover',return_value=[]),patch.object(l,'verify_model') as probe:
   self.assertFalse(sb.refresh(s,self.base,l));probe.assert_not_called()
  def archive(*a,**kw):b.hold_path(self.root).rename(self.root/'archived');return []
  with patch.object(sb,'recover',side_effect=archive),patch.object(l,'verify_model',return_value='digest'):
   self.assertTrue(sb.refresh(s,self.base,l));self.assertFalse(s.uncertain)
 def test_idle_model_disconnect_and_reconnect(self):
  s=b.Service(self.root,verified_digest='digest',require_verified=True)
  with patch.object(sb,'recover',return_value=[]),patch.object(l,'verify_model',side_effect=[OSError('offline'),'digest']):
   self.assertFalse(sb.refresh(s,self.base,l));self.assertFalse(s.connection_status()['modelReady']);self.assertTrue(sb.refresh(s,self.base,l));self.assertTrue(s.connection_status()['modelReady'])
 def test_real_socket_deferred_and_selected(self):
  with sb.endpoints(b) as (proxy,http,wsport):
   self.assertNotEqual(http,wsport)
   with connect('ws://127.0.0.1:'+str(wsport),compression=None) as ws:
    def hello():ws.send(json.dumps({'id':'x','path':'hello','data':{}}));return json.loads(ws.recv())['result']
    self.assertFalse(hello()['modelReady']);proxy.service=b.Service(self.root,verified_digest='digest',require_verified=True);self.assertTrue(hello()['modelReady']);self.assertEqual(l.get('http://127.0.0.1:'+str(http)+'/health')['dataRootId'],b.data_root_id(self.root))
class Placement(unittest.TestCase):
 def test_central_profile_and_old_world(self):
  geography.Geography().range('''assert(G.layout(nil,false)==371);assert(G.layout({rangeProfile=321},true)==321);assert(G.layout({rangeProfile=325},true)==325);assert(G.layout({rangeProfile=371},true)==371);G.setExpanded(true,321);assert(G.height(-480,100,42)==42);G.setExpanded(true,325);assert(G.height(-480,100,42)>200);assert(G.height(610,250,42)>200);assert(G.height(0,-290,56)==56);assert(G.height(8,516,28)==28);assert(G.height(6700,0,390)==390);assert(G.height(0,-8620,90)==90)''')
 def test_reef_distribution(self):
  geography.Geography().range('''local rows=G.reefSites(2400,{{x=-6700,z=0,radius=1300},{x=6700,z=0,radius=1300}},{x=0,z=-8620,radius=1840});local west,east,north,outer=0,0,0,0;for _,r in ipairs(rows) do if r.x<-2700 and r.x>-5300 then west=west+1 end;if r.x>2700 and r.x<5300 then east=east+1 end;if r.z<-2700 and r.z>-6700 and math.abs(r.x)<1500 then north=north+1 end;if r.z<-8620 then outer=outer+1 end end;assert(west>40 and east>40 and north>50 and outer>20 and #rows<440)''')
 def test_actual_world_water_and_lanes(self):
  from TEST_AMARITH_317 import PREFIX
  from portable import geo,adapt,run
  from TEST_GEOGRAPHY_321 import H
  code=PREFIX+"\nCFrame={new=function()end,Angles=function()end}\nlocal R=(function()\n"+adapt((H/'GreatRange.luau').read_text())+"\nend)()\nrequire=function()return R end\nlocal W=(function()\n"+geo()+"\nend)()\n"
  run(code+'''W.init(4401,{worldSize=2400});R.setExpanded(true,325);local rows=R.reefSites(W.getWorldSize(),W.getCelestialMountains(),W.getDreamRegion());local west,east,north,outer=0,0,0,0;local count=0
for _,r in ipairs(rows) do local x,z=r.x,r.z;local clear=not W.amarithLane(x,z) and not(math.abs(x+4300)<260 and math.abs(z+920)<260);for k=0,7 do local a=k*math.pi/4;local xx,zz=x+math.cos(a)*42,z+math.sin(a)*42;if not W.isWater(xx,zz) or W.amarithLane(xx,zz) then clear=false;break end end;if clear and W.isWater(x,z) then count=count+1;if x<-2700 and x>-5300 then west=west+1 end;if x>2700 and x<5300 then east=east+1 end;if z<-2700 and z>-6700 and math.abs(x)<1500 then north=north+1 end;if z<-8620 then outer=outer+1 end end end
print("Eligible reef placements",count,west,east,north,outer);assert(count>220 and count<440 and west>35 and east>35 and north>35 and outer>15)''')
if __name__=='__main__':unittest.main(verbosity=2)
