import unittest, tempfile, subprocess, sys, os
from pathlib import Path
from unittest.mock import patch
from datetime import datetime,timezone
from lua_test_harness import run,extract
import COLLECT_CRASH_EVIDENCE as collector
P=Path(__file__).parent
S=P/'Complete_Embedded_Source'
W=(S/'ServerScriptService/HeelKawnWorld.luau').read_text()
class Stability(unittest.TestCase):
 def test_hold_precedes_runtime_modules_and_terrain(self):
  x=extract(W,'local Config = require','local Person = require');self.assertIn('HeelKawnApprovedDiagnostic269',x);self.assertIn('HeelKawnGenesisModel",false',x);self.assertIn('IsStudio()',x);self.assertLess(W.index('HeelKawnApprovedTerrainMigration269'),W.index('WorldGeo.generateTerrain(Workspace.Terrain'))
 def test_authority_write_refused(self):
  run('Config={STABILITY_DIAGNOSTIC=true};LandWorks={};Workspace={Terrain={WriteVoxels=function()error("must not write")end}};'+extract(W,'function LandWorks.write','-- Rainfall only')+'local ok,msg=pcall(LandWorks.write,0,0,0,"Rock",1);assert(not ok and msg:find("paused"))')
 def test_quarry_cut_fill_till_no_side_effects(self):
  # Diagnostic branches return before looking at a ray, inventory or terrain.
  for a,b in [('function LandWorks.excavate','function LandWorks.fillTarget'),('function LandWorks.backfill','function LandWorks.resizeTree'),('function LandWorks.till','function LandWorks.resizeBerry'),('function Survival.quarryOption','function Survival.quarryStep')]:
   f=extract(W,a,b);guard=f.splitlines()[:2];name=guard[0].split('(')[0].removeprefix('function ');run('Config={STABILITY_DIAGNOSTIC=true};LandWorks={};Survival={};'+'\n'.join(guard)+'\nerror("guard failed")\nend\nlocal a='+name+'();assert(not a)')
 def test_no_automatic_floor_and_path_writes(self):
  for a in ['Construction.onCompleted=function(rec)','Footpaths.surface = function(vx,vz)','Footpaths.process = function()','Footpaths.paint = function(key,saved)']:
   line=W[W.index(a):].splitlines()[:2];self.assertIn('STABILITY_DIAGNOSTIC',line[1]);self.assertIn('return',line[1])
 def test_global_weather_not_duplicated_and_lights(self):
  e=(S/'ServerStorage/HeelKawn/EnvironmentAlignment.luau').read_text();self.assertIn('if Config.DISTANT_WEATHER_PARTICLES and not Config.STABILITY_DIAGNOSTIC',e);self.assertNotIn('Shadows=true',W)
 def test_no_model_or_studio_launcher(self):
  for name in ['launch_heelkawn.py','model_bridge.py']:
   r=subprocess.run([sys.executable,str(P/name)],cwd=P,capture_output=True,timeout=10,text=True);self.assertEqual(r.returncode,0,r.stderr);self.assertIn('stability hold',r.stdout.lower())
  self.assertIn('COLLECT_CRASH_EVIDENCE.bat',(P/'START_HEELKAWN.bat').read_text());self.assertNotIn('launch_heelkawn.py',(P/'START_HEELKAWN.bat').read_text())
 def test_diagnostic_client_and_model_guards(self):
  for n in ['HeelKawnDreamVeil','HeelKawnAmbience']:
   self.assertIn('HeelKawnStabilityDiagnostic")~=false then return end',(S/'StarterPlayer/StarterPlayerScripts'/f'{n}.luau').read_text())
  b=(S/'ServerStorage/HeelKawn/GenesisBrain.luau').read_text();self.assertIn("GetAttribute('HeelKawnStabilityDiagnostic')~=true",b)
 def test_collector_filters_and_redacts(self):
  with tempfile.TemporaryDirectory() as d:
   p=Path(d)/'Studio.log';p.write_text('Unrelated private line\nDXGI 0x887A0006 C:\\Users\\Alice\\log token=secret https://example.com/path\n');r=collector.matched_logs(Path(d));self.assertIn('0x887A0006',r);self.assertNotIn('secret',r);self.assertNotIn('Alice',r);self.assertNotIn('https://',r);self.assertNotIn('Unrelated',r)
 def test_collector_read_only_command(self):
  with patch.object(collector.subprocess,'run') as s:
   s.return_value.stdout=b'GPU driver';s.return_value.stderr=b'';self.assertEqual(collector.powershell('Get-CimInstance Win32_VideoController'),'GPU driver');args,kw=s.call_args;self.assertEqual(args[0][0],'powershell.exe');self.assertEqual(kw['timeout'],30)
if __name__=='__main__':unittest.main()
