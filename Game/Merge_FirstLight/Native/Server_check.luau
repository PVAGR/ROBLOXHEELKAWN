-- Optional Command Bar check. Use the server view in Studio Play after joining.
-- Reads replicated attributes and instance metadata. No grants, teleports, imports or writes.
do
 local rs=game:GetService("RunService")
 assert(rs:IsStudio() and rs:IsRunning() and rs:IsServer(),"Switch to Server during Studio Play")
 assert(workspace:GetAttribute("HeelKawnBuild")=="HK286","Open the HK286 place and wait for startup")
 local function sample()
  local stats={}
  for _,k in ipairs({"Build","Startup","StartupError","CompletedTick","LiveTick","RuntimeStatus","TerrainPath","RegionProgress",
    "SessionOnly","GenesisModel","ModelWork","LocalChoices","BenchTools","WorkshopUses","CloseSteps","CloseStepErrors",
    "ComponentCount","MainWood","MainStone","ActionsReady","EffectiveSpeed","SchedulerPulse"}) do
   stats[k]=workspace:GetAttribute("HeelKawn"..k)
  end
  stats.seed=workspace.Terrain:GetAttribute("HeelKawnSeed")
  stats.terrainRevision=workspace.Terrain:GetAttribute("HeelKawnTerrainRev")
  stats.players={}
  for _,p in ipairs(game:GetService("Players"):GetPlayers()) do
   local char=p.Character
   local root=char and char:FindFirstChild("HumanoidRootPart")
   local hum=char and char:FindFirstChildOfClass("Humanoid")
   table.insert(stats.players,{phase=p:GetAttribute("HeelKawnPlayerStartup"),ready=p:GetAttribute("HeelKawnClientReady"),
    observer=p:GetAttribute("HeelKawnObserverMode"),living=hum~=nil and hum.Health>0,hasRoot=root~=nil,craftSteps=p:GetAttribute("HeelKawnCraftSteps")})
  end
  print("[HK286 SERVER] "..game:GetService("HttpService"):JSONEncode(stats))
  return stats
 end
 local a=sample()
 assert(a.SessionOnly==true and a.GenesisModel==false,"Unexpected session profile")
 if a.Startup=="Running" then
  assert(a.terrainRevision==12 and a.seed==4401 and a.ActionsReady==true,"Incomplete startup")
  task.wait(16)
  local b=sample()
  if b.Startup~="Running" or (b.StartupError or "")~="" then warn("Check the first error in Output")
  elseif (b.CompletedTick or 0)<=(a.CompletedTick or 0) then warn("No newer completed-tick sample. Check speed, pause state and the scheduler pulse.")
  else print("[HK286] Server advanced between samples.") end
 else warn("Wait until the world and player have joined. Check Output if startup has stopped.") end
end
