from pathlib import Path
import shutil, sys
P=Path(__file__).resolve().parent
B=Path(sys.argv[1]).resolve() # extracted HK268 release directory
S=Path('Complete_Embedded_Source')
# HK268 was the last fully enabled host. Preserve every physical/intelligence mechanic from it.
for f in (B/S).rglob('*.luau'):
    rel=f.relative_to(B); shutil.copyfile(f,P/rel)
for f in ('model_bridge.py','launch_heelkawn.py','START_HEELKAWN.bat','RECONNECT_CURRENT_WORLD.bat','verify_release.py'):
    shutil.copyfile(B/f,P/f)
def edit(path,changes):
    p=P/path; s=p.read_text()
    for a,b in changes:
        assert s.count(a)==1,(path,a[:120],s.count(a));s=s.replace(a,b,1)
    p.write_text(s)
W=S/'ServerScriptService/HeelKawnWorld.luau'
edit(W,[('HK268-local-hearths','HK274-restored-world'),('light.Shadows=true; light.Parent=a','light.Shadows=false; light.Parent=a'),('l.Shadows=true; l.Parent=a','l.Shadows=false; l.Parent=a'),('local TERRAIN_REV = 12','local TERRAIN_REV = 12\n-- Restore the original region migration; do not mislabel revision 7 as revision 12.\nWorkspace:SetAttribute("HeelKawnStartup", "Restoring sacred islands and Dreamland terrain")'),('Construction.onCompleted=function(rec)\n if not Construction.isFloor(rec.type) then return end','Construction.onCompleted=function(rec)\n -- Cosmetic grass repaint can issue dozens of voxel writes in one completion.\n -- Keep actual paid geometry and all other terrain work; omit this cosmetic burst.\n if not Construction.isFloor(rec.type) then return end\n if Config.SKIP_FLOOR_COSMETIC_PAINT then return end')])
edit(S/'ServerStorage/HeelKawn/Config.luau',[('local Config = {}','local Config = {}\n-- Keep workload reductions separate from world content and physical mechanics.\nConfig.DISTANT_WEATHER_PARTICLES = false\nConfig.SKIP_FLOOR_COSMETIC_PAINT = true')])
edit(S/'ServerStorage/HeelKawn/EnvironmentAlignment.luau',[('ensureWeatherFX(parent or game:GetService("Workspace"))','if Config.DISTANT_WEATHER_PARTICLES then ensureWeatherFX(parent or game:GetService("Workspace")) end')])
edit(S/'StarterPlayer/StarterPlayerScripts/HeelKawnAmbience.luau',[('local count=weather=="storm" and 28 or 16','local count=weather=="storm" and 16 or 10')])
edit(S/'StarterPlayer/StarterPlayerScripts/HeelKawnDreamVeil.luau',[('RunService:BindToRenderStep("HeelKawnLocalLighting",Enum.RenderPriority.Camera.Value+1,function(dt)','local lightBudget=0\nRunService:BindToRenderStep("HeelKawnLocalLighting",Enum.RenderPriority.Camera.Value+1,function(dt)\n lightBudget+=dt; if lightBudget<.1 then return end;dt=math.min(lightBudget,.25);lightBudget=0')])
edit(S/'StarterPlayer/StarterPlayerScripts/HeelKawnPlayerUI.luau',[(' UserInputService.InputChanged:Connect(function(input,processed)\n  if not processed and not pack.Visible and not builder.Visible and not craft.Visible and not possessions.commerce.pane.Visible and not screenGui:GetAttribute("InterfaceModal") and input.UserInputType==Enum.UserInputType.MouseWheel then\n   if input.Position.Z>0 then cycleSlot(-1) elseif input.Position.Z<0 then cycleSlot(1) end\n  end\n end)',' -- Mouse wheel belongs to camera zoom and scrollable panels. Hotbar uses 1-8, clicks or gamepad.')])
# Retain full GPU auto-placement; no GPU/CPU environment overrides. A transient request failure does not kill Ollama or bridge.
edit(Path('model_bridge.py'),[('BUILD=268','BUILD=274'),("payload={**payload,'keep_alive':'30m'}","payload={**payload,'keep_alive':'5m'}"),('self.verified_digest=verified_digest;self.last_error=None','self.verified_digest=verified_digest;self.last_error=None;self.retry_after=0.0'),("            if self.active:return {'busy':True}\n            now=time.monotonic();", "            if self.active or time.monotonic()<self.retry_after:return {'busy':True}\n            now=time.monotonic();"),("                self.last_error=safe_error(e);r={'unavailable':True,'error':self.last_error};print(kind,'unavailable:',self.last_error,f'| {time.monotonic()-started:.1f}s',flush=True)\n            with self.lock:self.jobs[job]['result']=r;self.active=None", "                self.last_error=safe_error(e);r={'unavailable':True,'error':self.last_error};print(kind,'unavailable:',self.last_error,f'| {time.monotonic()-started:.1f}s',flush=True)\n            with self.lock:\n                if r.get('unavailable'):\n                    # Do not immediately resubmit work after a transport/runner error.\n                    # The normal Ollama server owns its runner; never terminate it here.\n                    self.retry_after=time.monotonic()+30\n                self.jobs[job]['result']=r;self.active=None")])
edit(Path('launch_heelkawn.py'),[('HeelKawn_268_Local_Hearths.rbxlx','HeelKawn_274_Restored_World.rbxlx'),('    print(f"Release integrity verified: {verify()} files",flush=True)','    print(f"Release integrity verified: {verify()} files",flush=True)\n    print("HK274: restored world; local Ollama automatic GPU/CPU placement. Save other work: prior graphics hangs remain a risk.",flush=True)')])
edit(Path('verify_release.py'),[('MANIFEST_268.json','MANIFEST_274.json')])
# Historical recovery launcher remains source-only; normal paths use the original launcher.
# Keep external relay disabled, since this is a local/offline release.
