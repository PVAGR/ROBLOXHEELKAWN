"""Targeted offline checks for HK274. No Roblox, Ollama or GPU workload."""
import json, tempfile, time, unittest, sys
from pathlib import Path
from unittest.mock import patch, Mock
import model_bridge as b
import launch_heelkawn as launch
from lua_test_harness import extract,run
from test252 import packet
P=Path(__file__).parent; S=P/'Complete_Embedded_Source'; W=(S/'ServerScriptService/HeelKawnWorld.luau').read_text(); G=(S/'ServerStorage/HeelKawn/WorldGeo.luau').read_text(); C=(S/'ServerStorage/HeelKawn/Celestial.luau').read_text()
class Restoration(unittest.TestCase):
 def test_actual_migration_uses_only_original_regions_and_stamps_after_success(self):
  f=extract(W,'local TERRAIN_REV = 12','Workspace:SetAttribute("HeelKawnStartup", "Creating landscape resources")')
  pre='''local terrain={attr={HeelKawnSeed=4401,HeelKawnTerrainRev=7}};function terrain:GetAttribute(k)return self.attr[k]end;function terrain:SetAttribute(k,v)self.attr[k]=v end;local Workspace={Terrain=terrain,SetAttribute=function()end};local calls=0;local Celestial={init=function()assert(terrain.attr.HeelKawnTerrainRev==12);calls=calls+1 end};local WorldMemory={log=function()end};local regions={1,2,3};local WorldGeo={getSeed=function()return 4401 end,getUpgradeRegions=function(rev)assert(rev==7);return regions end,getGenerationRegions=function()error('must not rebuild mainland')end,generateTerrain=function(t,underground,r,clear)assert(t==terrain and underground==false and r==regions and not clear and t.attr.HeelKawnTerrainRev==7);calls=calls+1;return {seed=4401,landPercent=40,peakHeight=400}end};local function boot()\n'''
  run(pre+f+'''\nend;boot();assert(calls==2 and terrain.attr.HeelKawnTerrainRev==12);boot();assert(calls==3)''')
 def test_failed_migration_does_not_stamp_or_raise_trees(self):
  f=extract(W,'local TERRAIN_REV = 12','Workspace:SetAttribute("HeelKawnStartup", "Creating landscape resources")')
  run('''local rev=7;local terrain={GetAttribute=function(_,k)return k=='HeelKawnSeed' and 4401 or rev end,SetAttribute=function(_,k,v)if k=='HeelKawnTerrainRev'then rev=v end end};local Workspace={Terrain=terrain,SetAttribute=function()end};local Celestial={init=function()error('unexpected')end};local WorldGeo={getSeed=function()return 4401 end,getUpgradeRegions=function()return {} end,generateTerrain=function()error('write failed')end};local WorldMemory={log=function()end};local ok,e=pcall(function()\n'''+f+'''\nend);assert(not ok and rev==7 and e:find('write failed'))''')
 def test_original_region_function_covers_three_remote_lands(self):
  const=extract(G,'local CELESTIAL_PEAK_Y','-- ============================================================')
  dream=extract(G,'local DREAM_CENTER','local DREAM_LIFT')
  f=extract(G,'function WorldGeo.getUpgradeRegions','function WorldGeo.getGenerationRegions')
  run('local state={worldSize=1024};local WorldGeo={};'+const+dream+f+'''local r=WorldGeo.getUpgradeRegions(7);local function covered(x,z)for _,v in ipairs(r)do if x>=v.x0 and x<=v.x1 and z>=v.z0 and z<=v.z1 then return true end end end;assert(covered(3350,0) and covered(-3350,0) and covered(0,-4310));assert(not covered(0,0));assert(#r==6);assert(r[1].clearTop and r[2].clearTop and r[3].clearTop)''')
 def test_celestial_and_dream_wiring(self):
  self.assertIn('buildTree(m.tree, m.x, m.z, m.peakY, folder)',C);self.assertIn('buildDreamSanctuary()',C);self.assertIn('ArtTrees.SetPhase(trees.sun and trees.sun.model,trees.moon and trees.moon.model,daylight)',C);self.assertIn('Celestial.update(EnvironmentAlignment.getDayPhase())',W);self.assertNotIn('CONTROLLED_PLAY',W);self.assertNotIn('STABILITY_DIAGNOSTIC',W);self.assertIn('WorldSave.loadOrNew(Config.SAVE_KEY)',W)
 def test_mouse_wheel_no_longer_changes_slot(self):
  ui=(S/'StarterPlayer/StarterPlayerScripts/HeelKawnPlayerUI.luau').read_text();self.assertNotIn('Enum.UserInputType.MouseWheel',ui);self.assertIn('cycleSlot(-1)',ui);self.assertIn('cycleSlot(1)',ui);self.assertIn('selectSlot(',ui)
 def test_scheduler_crosses_previous_limit(self):
  f=extract(W,' local heartbeat=game:GetService("RunService").Heartbeat','  HKDiag.reviewPhysicsAuthority(people)')
  run('''local now=0;local iterations=0;os.clock=function()return now end;Config={TICK=.4};local hb={Wait=function()now=now+.4;return .4 end};game={GetService=function()return {Heartbeat=hb}end};Survival={navigationFrameSample=function()end};people={};local function scheduler()\n'''+f+'''iterations=iterations+1;nextFrame=now+.4;if iterations==4501 then break end end end;scheduler();assert(iterations==4501 and now>1800)''')
 def test_visual_budget_without_content_lock(self):
  cfg=(S/'ServerStorage/HeelKawn/Config.luau').read_text();self.assertIn('Config.DISTANT_WEATHER_PARTICLES = false',cfg);self.assertIn('Config.SKIP_FLOOR_COSMETIC_PAINT = true',cfg);self.assertNotIn('Config.STABILITY_DIAGNOSTIC',cfg);self.assertNotIn('Terrain work paused in stability diagnostic',W);self.assertIn('function Survival.quarryOption(p)',W);self.assertIn('Footpaths.paintBudget=1',W)
class Inference(unittest.TestCase):
 def test_auto_placement_and_local_model(self):
  self.assertEqual(b.Backend.base,'http://127.0.0.1:11434');self.assertEqual(b.MODEL,'qwen3.5:9b')
  with patch.object(b.LocalModel,'call',return_value={'model':b.MODEL}) as parent:
   b.Backend.call('/api/chat',{'model':b.MODEL,'options':{'num_ctx':8192}},timeout=20)
   path,payload,timeout=parent.call_args.args;self.assertEqual(path,'/api/chat');self.assertEqual(payload['options'],{'num_ctx':8192});self.assertNotIn('num_gpu',payload['options']);self.assertNotIn('num_thread',payload['options']);self.assertEqual(payload['keep_alive'],'5m')
 def test_timeout_is_job_failure_not_session_failure(self):
  with tempfile.TemporaryDirectory() as td:
   service=b.Service(root=Path(td),backend=object());p=packet()
   def result(job):
    deadline=time.monotonic()+2
    while time.monotonic()<deadline:
     r=service.poll(job)
     if not r.get('pending'):return r
     time.sleep(.005)
    self.fail('worker did not finish')
   with patch.object(b.ResidentMind,'infer',side_effect=TimeoutError('timed out')):
    j=service.submit('action',p)['job'];self.assertTrue(result(j)['unavailable']);self.assertIsNone(service.active);self.assertEqual(service.submit('action',p),{'busy':True})
   service.retry_after=0
   with patch.object(b.ResidentMind,'infer',return_value={'traceId':'fixture','exactToken':'o1'}):
    j=service.submit('action',p)['job'];self.assertEqual(result(j)['exactToken'],'o1');self.assertIsNone(service.active);self.assertIsNone(service.last_error)
 def test_one_click_normal_launcher(self):
  order=[]
  with patch.object(launch,'verify',return_value=1),patch.object(launch,'ensure_ollama',return_value={'models':[{'name':b.MODEL}]}),patch.object(b,'installed_digest',return_value='digest'),patch.object(b,'check_pin'),patch.object(launch,'bridge_status',return_value=None),patch.object(b,'preflight',return_value='digest'),patch.object(launch,'open_world',side_effect=lambda:order.append('opened')),patch.object(b,'serve',side_effect=lambda fp,on_ready: (order.append('bound'),on_ready())),patch.object(sys,'argv',['launch_heelkawn.py']),patch('builtins.input',side_effect=AssertionError('unexpected prompt')):
   launch.main()
  self.assertEqual(order,['bound','opened']);self.assertNotIn('controlled_launch.py',(P/'START_HEELKAWN.bat').read_text())
if __name__=='__main__':unittest.main(verbosity=2)
