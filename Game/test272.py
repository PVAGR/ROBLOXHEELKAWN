import unittest, threading, contextlib, tempfile, json
from unittest.mock import patch, Mock
from pathlib import Path
from lua_test_harness import run,extract
import controlled_launch as L
import model_bridge as B
P=Path(__file__).parent;S=P/'Complete_Embedded_Source'
W=(S/'ServerScriptService/HeelKawnWorld.luau').read_text();G=(S/'ServerStorage/HeelKawn/GenesisBrain.luau').read_text()
class Recovery(unittest.TestCase):
 def test_exact_packaged_revision_and_no_migration(self):
  f=extract(W,'local TERRAIN_REV = 12','Workspace:SetAttribute("HeelKawnStartup", "Raising the celestial trees")')
  run('Config={CONTROLLED_PLAY=true};Workspace={Terrain={GetAttribute=function()error("unexpected migration")end}};WorldGeo={generateTerrain=function()error("must not write")end};WorldMemory={log=function()end};'+f)
  self.assertIn('Workspace.Terrain:GetAttribute("HeelKawnTerrainRev")==7',W);self.assertIn('Workspace.Terrain:GetAttribute("HeelKawnSeed")==Config.WORLD_SEED',W)
 def test_controlled_guard_requires_studio_and_same_seed(self):
  f=extract(W,'Workspace:SetAttribute("HeelKawnStabilityDiagnostic"','assert(not (Config.RESIDENT_PREVIEW')
  pre='Config={CONTROLLED_PLAY=true,STABILITY_DIAGNOSTIC=true,WORLD_SEED=4401};local attrs={};local studio=true;local seed=4401;local rev=7;Workspace={SetAttribute=function(_,k,v)attrs[k]=v end,Terrain={GetAttribute=function(_,k)if k=="HeelKawnSeed" then return seed else return rev end end}};game={GetService=function()return {IsStudio=function()return studio end}end};local function launch()\n'
  run(pre+f+'\nend\nlaunch();assert(attrs.HeelKawnControlledPlay and attrs.HeelKawnGenesisModel);studio=false;assert(not pcall(launch));studio=true;seed=99;assert(not pcall(launch));seed=4401;rev=12;assert(not pcall(launch))')
 def test_model_gate_remains_studio_solo_and_explicit(self):
  f=extract(G,'function B.enabled()','-- Only the launcher')
  run("local studio=true;local n=1;local attrs={HeelKawnStabilityDiagnostic=true,HeelKawnControlledPlay=true,HeelKawnGenesisModel=true};B={};game={GetService=function(_,k)if k=='RunService' then return {IsStudio=function()return studio end} elseif k=='Players' then return {GetPlayers=function()local a={};for i=1,n do a[i]=i end;return a end} else return {GetAttribute=function(_,k)return attrs[k]end}end end};"+f+"assert(B.enabled());attrs.HeelKawnGenesisModel=false;assert(not B.enabled());attrs.HeelKawnGenesisModel=true;n=2;assert(not B.enabled());n=1;studio=false;assert(not B.enabled());studio=true;attrs.HeelKawnControlledPlay=nil;assert(not B.enabled())")
 def test_session_limit_stops_actual_autonomous_commands(self):
  f=extract(W,'  if Config.CONTROLLED_PLAY and os.clock()-controlledStart','  repeat local physicsDt')
  run('local now=600;os.clock=function()return now end;local controlledStart=0;Config={CONTROLLED_PLAY=true,CONTROLLED_PLAY_SECONDS=600};local a={};Workspace={SetAttribute=function(_,k,v)a[k]=v end};local n=0;Survival={routeStop=function()n=n+1 end};people={{alive=true},{alive=true,isPlayer=true},{alive=true,isPlayer=true,observerMode=true}};local function check()\n'+f+'\nend\nnow=599;check();assert(n==0);now=600;check();assert(n==2 and Survival.clockFault and Survival.committedSpeed==0 and a.HeelKawnGenesisModel==false and a.HeelKawnCreatorBoardDisabled==true)')
 def test_no_save_or_terrain_reactivation(self):
  self.assertIn('elseif Config.CONTROLLED_PLAY then savedData,didLoad,loadErr=nil,false,nil',W);self.assertIn('if not Config.RESIDENT_PREVIEW and not Config.CONTROLLED_PLAY then\nWorldSave.startAutoSave',W)
  self.assertIn('Config.STABILITY_DIAGNOSTIC = true',(S/'ServerStorage/HeelKawn/Config.luau').read_text());self.assertIn('temporarily disabled in this controlled run',B.PURPOSE)
 def test_process_gate_and_parser(self):
  names=L.process_names('"RobloxPlayerBeta.exe","123","Console","1","10 K"\n"ollama.exe","12","Console","1","1 K"');self.assertIn(L.PLAYER,names)
  for n in (L.PLAYER,L.STUDIO,L.RUNNER):
   with self.assertRaises(RuntimeError):L.assert_idle({n})
  L.assert_idle({'ollama.exe'});L.assert_idle({L.RUNNER},before_model=False)
 def test_decline_does_not_launch(self):
  with patch.object(L,'verify') as verify,patch.object(L,'locate_ollama') as locate:
   self.assertFalse(L.launch(confirm=lambda _:''));verify.assert_not_called();locate.assert_not_called()
 def test_preflight_precedes_world_and_cleanup(self):
  order=[];backend=object();session=Mock();session.failed=False;session.process=Mock();session.process.poll.return_value=None
  @contextlib.contextmanager
  def qualify():
   order.append('qualified');yield backend,'digest';order.append('cleanup')
  session.qualified=qualify
  def serve(fp,**kw):
   self.assertEqual(fp,'digest');self.assertIs(kw['backend'],backend);order.append('bound');kw['on_ready']();kw['stop_event'].set()
  with patch.object(L,'verify',return_value=1),patch.object(L,'bridge_status',return_value=None),patch.object(L,'locate_ollama',return_value='ollama.exe'),patch.object(L,'WORLD',P/'HeelKawn_272_Controlled_Recovery.rbxlx'),patch.object(L.threading,'Thread'):
   self.assertTrue(L.launch(names=lambda:set(),session_factory=lambda _:session,serve=serve,opener=lambda _:order.append('opened'),confirm=lambda _:'PLAY'))
  self.assertEqual(order,['qualified','bound','opened','cleanup'])
 def test_failed_preflight_never_opens_world(self):
  session=Mock();session.qualified.side_effect=RuntimeError('CPU not verified');opener=Mock();serve=Mock()
  with patch.object(L,'verify'),patch.object(L,'bridge_status',return_value=None),patch.object(L,'locate_ollama',return_value='ollama.exe'),patch.object(L,'WORLD',P/'HeelKawn_272_Controlled_Recovery.rbxlx'):
   with self.assertRaises(RuntimeError):L.launch(names=lambda:set(),session_factory=lambda _:session,serve=serve,opener=opener,confirm=lambda _:'PLAY')
  opener.assert_not_called();serve.assert_not_called()
 def test_monitor_stops_on_exit_or_separate_player_or_failed_cpu(self):
  for seq,healthy in [([{L.STUDIO},set()],True),([{L.PLAYER}],True),([],False)]:
   stop=threading.Event();it=iter(seq);L.monitor(stop,names=lambda:next(it),wait=lambda _:False,healthy=lambda:healthy);self.assertTrue(stop.is_set())
if __name__=='__main__':unittest.main(verbosity=2)
