import unittest, threading, contextlib
from unittest.mock import Mock,patch
from pathlib import Path
from lua_test_harness import extract,run
import controlled_launch as L
import test272 as old
P=Path(__file__).parent;S=P/'Complete_Embedded_Source';W=(S/'ServerScriptService/HeelKawnWorld.luau').read_text()
class Continuous(unittest.TestCase):
 def test_actual_scheduler_prefix_crosses_old_limit(self):
  # Run the exact loop prefix, replacing the downstream full engine tick with a test counter.
  # The former 600s return would prevent reaching the assertion at 1800s.
  f=extract(W,' local heartbeat=game:GetService("RunService").Heartbeat','  HKDiag.reviewPhysicsAuthority(people)')
  run('''local now=0;local samples=0;local iterations=0;os.clock=function()return now end;Config={TICK=.4,CONTROLLED_PLAY=true,CONTROLLED_PLAY_SECONDS=600};local hb={Wait=function()now=now+.4;return .4 end};game={GetService=function()return {Heartbeat=hb}end};Survival={navigationFrameSample=function()samples=samples+1 end};people={};local function scheduler()
'''+f+'''iterations=iterations+1;nextFrame=now+.4;if iterations==4501 then break end
end
end
scheduler();assert(iterations==4501 and now>1800 and samples>=4501)''')
 def test_actual_fault_protection_kept(self):
  f=extract(W,'function HKDiag.schedulerFault(err)','Workspace:SetAttribute("HeelKawnStartup", "Starting simulation")')
  run('''local n=0;local a={};Workspace={SetAttribute=function(_,k,v)a[k]=v end};warn=function()end;simTick=1600;HKDiag={};Survival={routeStop=function()n=n+1 end};people={{alive=true},{alive=true,isPlayer=true}};'''+f+'''HKDiag.schedulerFault('real fault');assert(n==1 and Survival.clockFault and Survival.committedSpeed==0 and a.HeelKawnStartupError=='real fault')''')
  self.assertIn('local ok,err=xpcall(processTick,debug.traceback)',W);self.assertIn('if speed<=0 then',W)
 def test_no_fixed_session_cap_in_current_sources(self):
  self.assertNotIn('CONTROLLED_PLAY_SECONDS',W);self.assertNotIn('CONTROLLED_PLAY_SECONDS',(S/'ServerStorage/HeelKawn/Config.luau').read_text());self.assertNotIn('Recovery session ended',W)
 def test_player_allowed_at_both_preflights(self):
  L.assert_idle({L.PLAYER});L.assert_idle({L.PLAYER,L.RUNNER},before_model=False)
  for names in ({L.STUDIO},{L.RUNNER}):
   with self.assertRaises(RuntimeError):L.assert_idle(names)
  with self.assertRaises(RuntimeError):L.assert_idle({L.STUDIO,L.PLAYER},before_model=False)
 def test_player_opened_mid_session_never_ends_bridge(self):
  stop=threading.Event();seq=iter([{L.STUDIO},{L.STUDIO,L.PLAYER},{L.STUDIO,L.PLAYER},{L.STUDIO},{L.PLAYER}]);samples=[]
  def names():
   row=next(seq);samples.append(row);return row
  L.monitor(stop,names=names,wait=lambda _:False)
  self.assertTrue(stop.is_set());self.assertEqual(len(samples),5);self.assertEqual(samples[-1],{L.PLAYER})
 def test_failed_cpu_still_ends_owned_session(self):
  stop=threading.Event();L.monitor(stop,names=lambda:{L.STUDIO,L.PLAYER},healthy=lambda:False);self.assertTrue(stop.is_set())
 def test_one_click_launch_with_player_and_cleanup(self):
  order=[];session=Mock();session.failed=False;session.process=Mock();session.process.poll.return_value=None;backend=object()
  @contextlib.contextmanager
  def qualify():
   order.append('qualified');yield backend,'digest';order.append('cleanup')
  session.qualified=qualify
  def serve(fp,**kw):
   self.assertEqual(fp,'digest');self.assertIs(kw['backend'],backend);order.append('bound');kw['on_ready']();kw['stop_event'].set()
  with patch.object(L,'verify'),patch.object(L,'bridge_status',return_value=None),patch.object(L,'locate_ollama',return_value='ollama.exe'),patch.object(L,'WORLD',P/'HeelKawn_273_Continuous_Play.rbxlx'),patch.object(L.threading,'Thread'),patch('builtins.input',side_effect=AssertionError('unexpected prompt')):
   self.assertTrue(L.launch(names=lambda:{L.PLAYER},session_factory=lambda _:session,serve=serve,opener=lambda _:order.append('opened')))
  self.assertEqual(order,['qualified','bound','opened','cleanup'])
 def test_preflight_failure_never_launches(self):
  session=Mock();session.qualified.side_effect=RuntimeError('not CPU');opener=Mock();serve=Mock()
  with patch.object(L,'verify'),patch.object(L,'bridge_status',return_value=None),patch.object(L,'locate_ollama',return_value='ollama.exe'),patch.object(L,'WORLD',P/'HeelKawn_273_Continuous_Play.rbxlx'):
   with self.assertRaises(RuntimeError):L.launch(names=lambda:{L.PLAYER},session_factory=lambda _:session,serve=serve,opener=opener)
  opener.assert_not_called();serve.assert_not_called()
if __name__=='__main__':unittest.main(verbosity=2)
