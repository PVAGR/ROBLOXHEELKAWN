from pathlib import Path
P=Path(__file__).resolve().parent
def edit(file, pairs):
 p=P/file;s=p.read_text()
 for a,b in pairs:
  assert s.count(a)==1,(file,a[:100],s.count(a));s=s.replace(a,b,1)
 p.write_text(s)
edit('Complete_Embedded_Source/ServerStorage/HeelKawn/Config.luau',[
 ('-- HK269: diagnostic hold, not a production play release.','-- HK273: continuous local play, retaining the reduced graphics profile.'),
 ('Config.CONTROLLED_PLAY = true -- local Studio-only recovery profile, not unrestricted production\nConfig.CONTROLLED_PLAY_SECONDS = 600','Config.CONTROLLED_PLAY = true -- local Studio-only, reduced effects; no session duration limit')])
edit('Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau',[
 ('HK272 is a local Studio-only recovery candidate','HK273 is a local Studio-only recovery candidate'),('HK272 requires reduced effects and isolated saves','HK273 requires reduced effects and isolated saves'),('HK272 requires the unchanged packaged seed and terrain revision 7','HK273 requires the unchanged packaged seed and terrain revision 7'),('HK272-controlled-recovery','HK273-continuous-play'),('HK272: using existing seed','HK273: using existing seed'),
 (''' local controlledStart=os.clock()
 while true do
  if Config.CONTROLLED_PLAY and os.clock()-controlledStart>=Config.CONTROLLED_PLAY_SECONDS then
   -- This is a session limit, not a graphics watchdog. The Creator must close Studio.
   Workspace:SetAttribute("HeelKawnGenesisModel",false)
   Workspace:SetAttribute("HeelKawnCreatorBoardDisabled",true)
   Workspace:SetAttribute("HeelKawnStartup","Recovery session ended - stop Play and close Studio")
   Survival.clockFault=true;Survival.committedSpeed=0
   for _,p in ipairs(people) do
    if p.alive and (not p.isPlayer or p.observerMode) then pcall(Survival.routeStop,p) end
   end
   return
  end''',''' -- Normal continuous session: elapsed wall time alone must never halt residents.
 -- Actual scheduler, physics and user-pause safeguards below remain authoritative.
 while true do''')])
edit('controlled_launch.py',[
 ('HK272 local-only launcher','HK273 local-only launcher'),('HeelKawn_272_Controlled_Recovery.rbxlx','HeelKawn_273_Continuous_Play.rbxlx'),
 ('conflicting=names & ({STUDIO,PLAYER,RUNNER} if before_model else {STUDIO,PLAYER})','''# A separate Roblox Player is not an ownership conflict; do not terminate or block it.
    conflicting=names & ({STUDIO,RUNNER} if before_model else {STUDIO})'''),
 ('''        if PLAYER in active:
            print('Separate Roblox Player detected; ending HeelKawn intelligence. Stop Play and close Studio.',flush=True);break
''',''),
 ('''def launch(*, names=running, session_factory=ManagedCPU, serve=bridge.serve, opener=None, confirm=input):
    print('HK272 controlled recovery: unchanged local Qwen, reduced rendering, no terrain changes. This is not a crash-proof release.',flush=True)
    if confirm('Save other work first. Type PLAY to start a single controlled session: ').strip()!='PLAY':
        print('Cancelled. Nothing launched.',flush=True);return False''','''def launch(*, names=running, session_factory=ManagedCPU, serve=bridge.serve, opener=None):
    print('HK273: continuous local play, CPU-only Qwen, reduced rendering. No session timer. Save other work; native graphics stability is not guaranteed.',flush=True)'''),
 ('''    assert_idle(names())
    if bridge_status()''','''    active=names()
    assert_idle(active)
    if PLAYER in active:
        print('Roblox Player is open. Continuing; simultaneous graphics workload may increase crash risk.',flush=True)
    if bridge_status()'''),
 ('''Press Play once. Simulation stops after 10 minutes; close Studio then. Stop immediately on any display problem.''','''Press Play in Studio as usual. Simulation has no fixed time limit. Keep this window open; stop if display problems occur.''')])
edit('model_bridge.py',[('BUILD=272','BUILD=273')])
edit('verify_release.py',[('MANIFEST_272.json','MANIFEST_273.json')])
