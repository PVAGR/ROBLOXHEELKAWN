import unittest,tempfile,subprocess,sys,json
from pathlib import Path
from unittest.mock import patch
import launch_heelkawn as launch
import prepare_native_277 as prep
import test276
from lua_test_harness import extract,run
P=Path(__file__).resolve().parent
S=P/'Complete_Embedded_Source'
W=(S/'ServerScriptService/HeelKawnWorld.luau').read_text()
G=(S/'ServerStorage/HeelKawn/GenesisBrain.luau').read_text()
U=(S/'StarterPlayer/StarterPlayerScripts/CreatorBoardUI.luau').read_text()
class Qualification(unittest.TestCase):
 def test_material_scope_rejects_changed_task_and_action_kind(self):
  run(test276.PRE+'''Survival.observeShelterStep(p,t,q,a,cost,'funded_travel');assert(Survival.currentShelterStep(p,simTick));t.type='roam';assert(not Survival.currentShelterStep(p,simTick));t.type='construct';a.kind='finish';assert(not Survival.currentShelterStep(p,simTick))''')
 def test_report_distinguishes_funded_paid_shortfall_and_history(self):
  f=extract(U,'local function evidenceSummary(e)','local function show(r)')
  run(f+'''local e={tick=3532,ownInventory={wood=13},projects={shelter={currentConstruction={observedTick=3532,component='grand_wall',funded=true,deficit={wood=0}},lastMaterialFailure={tick=3475,detail='Missing material'}}}};local s=evidenceSummary(e);assert(s:find('carried materials sufficient',1,true) and s:find('Historical material failure (tick 3475)',1,true) and s:find('access not established',1,true));local step=e.projects.shelter.currentConstruction;step.funded=false;step.deficit.wood=1;assert(evidenceSummary(e):find('carried deficit: wood 1',1,true));step.paid=true;assert(evidenceSummary(e):find('previously paid; no new cost',1,true));step.observedTick=3531;assert(not evidenceSummary(e):find('Observed shelter step',1,true))''')
 def test_default_launcher_stops_without_starting(self):
  for args in ([],['--bridge-only'],['--https'],['--development-qualification']):
   self.assertFalse(launch.qualification_cli_allowed(args));r=subprocess.run([sys.executable,str(P/'launch_heelkawn.py'),*args],capture_output=True,text=True,timeout=5);self.assertEqual(r.returncode,2);self.assertIn('no model or Studio was started',r.stdout)
  self.assertTrue(launch.qualification_cli_allowed(['--development-qualification','--bridge-only']))
 def test_existing_uncertain_bridge_refuses_reuse(self):
  b=launch.b;existing={'bridgeBuild':b.BUILD,'protocol':b.PROTOCOL,'ready':True,'exactDecision':True,'digest':'digest','model':b.MODEL,'inferenceTelemetry':{'uncertainHold':True}}
  with patch.object(launch,'verify',return_value=1),patch.object(launch,'ensure_ollama',return_value={'models':[]}),patch.object(b,'installed_digest',return_value='digest'),patch.object(b,'check_pin'),patch.object(launch,'bridge_status',return_value=existing),patch.object(launch,'open_world') as op,patch.object(sys,'argv',['launch_heelkawn.py','--bridge-only']):
   with self.assertRaisesRegex(RuntimeError,'uncertain inference'):launch.main()
   op.assert_not_called()
 def test_no_inference_gate_before_transport(self):
  f=extract(G,'function B.request(kind,snapshot)','local function signature(p)')
  run('''local B={};game={GetService=function(_,k)assert(k=='Workspace');return {GetAttribute=function(_,a)assert(a=='HeelKawnQualificationNoInference');return true end}end};'''+f+'''for _,k in ipairs({'letter','action','meeting','receipt'})do assert(B.request(k,{}).unavailable)end''')
 def test_matched_copy_generation_no_overwrite(self):
  source='before\n'+prep.ANCHOR+'\nafter';a=prep.variant(source,True);b=prep.variant(source,False)
  self.assertIn('HeelKawnQualificationNoInference", true',a);self.assertIn('HeelKawnQualificationNoInference", false',b);self.assertIn('HeelKawnGenesisDisabled", false',a);self.assertIn('HeelKawnCreatorBoardDisabled", true',a);self.assertIn('IsStudio()',a)
  with tempfile.TemporaryDirectory() as d:
   r=Path(d);(r/prep.WORLD).write_text(source);dest=r/'test'
   with patch.object(prep,'verify',return_value=1):
    out=prep.prepare(r,dest);self.assertEqual(len(out),2);self.assertEqual((r/prep.WORLD).read_text(),source)
    with self.assertRaises(FileExistsError):prep.prepare(r,dest)
 def test_terrain_telemetry_exposed_to_priority_report(self):
  self.assertIn('HKDiag.focusPage("1/5 World health",{runtimeVoxelCalls=LandWorks.writeTelemetry',W)
if __name__=='__main__':unittest.main(verbosity=2)
