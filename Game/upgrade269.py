from pathlib import Path
P=Path(__file__).resolve().parent
S=P/'Complete_Embedded_Source'
def patch(path, pairs):
 p=S/path;s=p.read_text()
 for a,b in pairs:
  assert s.count(a)==1,(path,a,s.count(a));s=s.replace(a,b,1)
 p.write_text(s)
config='ServerStorage/HeelKawn/Config.luau'
patch(config,[('local Config = {}','local Config = {}\n\n-- HK269: diagnostic hold, not a production play release.\nConfig.STABILITY_DIAGNOSTIC = true\nConfig.DISTANT_WEATHER_PARTICLES = false'),('Config.MAX_EMBODIED_SPEED = 2','Config.MAX_EMBODIED_SPEED = 1'),('Config.STUDIO_ACCELERATION_TRIAL_MAX = 16','Config.STUDIO_ACCELERATION_TRIAL_MAX = 1')])
w='ServerScriptService/HeelKawnWorld.luau'
patch(w,[('local Config = require(ServerStorage.HeelKawn.Config)','''local Config = require(ServerStorage.HeelKawn.Config)
-- This candidate must not launch an unrestricted simulation following a device hang.
Workspace:SetAttribute("HeelKawnStabilityDiagnostic",Config.STABILITY_DIAGNOSTIC==true)
if Config.STABILITY_DIAGNOSTIC then
 Workspace:SetAttribute("HeelKawnGenesisModel",false)
 Workspace:SetAttribute("HeelKawnStartup","Stability hold - collect crash evidence first")
 assert(game:GetService("RunService"):IsStudio() and Workspace:GetAttribute("HeelKawnApprovedDiagnostic269")==true,"HK269 stability hold: diagnostic launch not approved")
end'''),('version = "HK268-local-hearths"','version = "HK269-stability-diagnostic"'),('local genStats\n\tif sameSeed','''local genStats
 if Config.STABILITY_DIAGNOSTIC and Workspace:GetAttribute("HeelKawnApprovedTerrainMigration269")~=true then
  Workspace:SetAttribute("HeelKawnStartup","Stability hold - terrain migration not approved")
  error("HK269: existing terrain revision requires a separately approved migration; no terrain written")
 end
\tif sameSeed'''),('Celestial.init()\nWorldMemory.log','if not Config.STABILITY_DIAGNOSTIC then Celestial.init() end\nWorldMemory.log'),('if Workspace:GetAttribute("HeelKawnDecorSeed") ~= WorldGeo.getSeed() then','if not Config.STABILITY_DIAGNOSTIC and Workspace:GetAttribute("HeelKawnDecorSeed") ~= WorldGeo.getSeed() then'),('function LandWorks.write(x,y,z,material,occupancy)\n','function LandWorks.write(x,y,z,material,occupancy)\n assert(not (Config and Config.STABILITY_DIAGNOSTIC),"Terrain mutation paused in HK269 stability diagnostic")\n'),('function Trench.digAt(x,z)\n','function Trench.digAt(x,z)\n  if Config.STABILITY_DIAGNOSTIC then return nil,"Terrain work paused in stability diagnostic" end\n'),('function Trench.fillAt(x, z)\n','function Trench.fillAt(x, z)\n  if Config.STABILITY_DIAGNOSTIC then return nil,"Terrain work paused in stability diagnostic" end\n'),('function Trench.processFlow(weather)\n','function Trench.processFlow(weather)\n  if Config.STABILITY_DIAGNOSTIC then return end\n'),('function Survival.quarryOption(p)\n','function Survival.quarryOption(p)\n if Config and Config.STABILITY_DIAGNOSTIC then return nil end\n'),('function LandWorks.excavate(person,hit,selected)\n','function LandWorks.excavate(person,hit,selected)\n if Config and Config.STABILITY_DIAGNOSTIC then return false,"Terrain work paused in stability diagnostic" end\n'),('function LandWorks.backfill(person,hit,resource)\n','function LandWorks.backfill(person,hit,resource)\n if Config and Config.STABILITY_DIAGNOSTIC then return false,"Terrain work paused in stability diagnostic" end\n'),('function LandWorks.till(person,hit,selected)\n','function LandWorks.till(person,hit,selected)\n if Config and Config.STABILITY_DIAGNOSTIC then return false,"Terrain work paused in stability diagnostic" end\n'),('Footpaths.surface = function(vx,vz)\n','Footpaths.surface = function(vx,vz)\n if Config and Config.STABILITY_DIAGNOSTIC then return nil end\n'),('Footpaths.process = function()\n','Footpaths.process = function()\n if Config and Config.STABILITY_DIAGNOSTIC then return end\n'),('Footpaths.paint = function(key,saved)\n','Footpaths.paint = function(key,saved)\n if Config and Config.STABILITY_DIAGNOSTIC then return end\n'),('Construction.onCompleted=function(rec)\n','Construction.onCompleted=function(rec)\n if Config and Config.STABILITY_DIAGNOSTIC then return end -- no cosmetic floor voxel bursts\n'),('     LandWorks.rainStep(currentWeather,worldSeason)\n     local ok,err=pcall(LandWorks.moistureStep,currentWeather,worldSeason); if not ok then LandWorks.rainStats.errors+=1; LandWorks.rainStats.lastError=tostring(err):sub(1,180) end','''     if not Config.STABILITY_DIAGNOSTIC then
      LandWorks.rainStep(currentWeather,worldSeason)
      local ok,err=pcall(LandWorks.moistureStep,currentWeather,worldSeason); if not ok then LandWorks.rainStats.errors+=1; LandWorks.rainStats.lastError=tostring(err):sub(1,180) end
     end'''),('light.Shadows=true; light.Parent=a','light.Shadows=false; light.Parent=a'),('l.Shadows=true; l.Parent=a','l.Shadows=false; l.Parent=a')])
patch('ServerStorage/HeelKawn/EnvironmentAlignment.luau', [('ensureWeatherFX(parent or game:GetService("Workspace"))','if Config.DISTANT_WEATHER_PARTICLES and not Config.STABILITY_DIAGNOSTIC then ensureWeatherFX(parent or game:GetService("Workspace")) end'),('if waterTerrain.WaterWaveSize ~= waveSize then waterTerrain.WaterWaveSize = waveSize end\n\tif waterTerrain.WaterWaveSpeed ~= waveSpeed then waterTerrain.WaterWaveSpeed = waveSpeed end','''if not Config.STABILITY_DIAGNOSTIC then
  if waterTerrain.WaterWaveSize ~= waveSize then waterTerrain.WaterWaveSize = waveSize end
  if waterTerrain.WaterWaveSpeed ~= waveSpeed then waterTerrain.WaterWaveSpeed = waveSpeed end
 end'''),('applyTerrain(globalAlignment)\n\tapplyVegetation()','if not Config.STABILITY_DIAGNOSTIC then applyTerrain(globalAlignment); applyVegetation() end')])
# Isolate client rendering from server startup; diagnostic place deliberately does not start optional effects.
patch('StarterPlayer/StarterPlayerScripts/HeelKawnDreamVeil.luau',[('local player=Players.LocalPlayer\n','''local player=Players.LocalPlayer
-- HK269: the diagnostic place skips veil, cascade and animated lighting entirely.
-- Normal-mode code below is retained for later controlled requalification.
if Workspace:GetAttribute("HeelKawnStabilityDiagnostic")~=false then return end
'''),('RunService:BindToRenderStep("HeelKawnLocalLighting",Enum.RenderPriority.Camera.Value+1,function(dt)\n','''local lightBudget=0
RunService:BindToRenderStep("HeelKawnLocalLighting",Enum.RenderPriority.Camera.Value+1,function(dt)
 lightBudget+=dt; if lightBudget<.1 then return end;dt=math.min(lightBudget,.25);lightBudget=0
''')])
patch('StarterPlayer/StarterPlayerScripts/HeelKawnAmbience.luau',[(' local ws=game:GetService("Workspace")\n local run=game:GetService("RunService")\n local folder=Instance.new("Folder"); folder.Name="LocalPrecipitation"',' local ws=game:GetService("Workspace")\n if ws:GetAttribute("HeelKawnStabilityDiagnostic")~=false then return end\n local run=game:GetService("RunService")\n local folder=Instance.new("Folder"); folder.Name="LocalPrecipitation"'),('local count=weather=="storm" and 28 or 16','local count=weather=="storm" and 16 or 10')])
# Explicit guard in model selection in addition to the world startup attribute.
patch('ServerStorage/HeelKawn/GenesisBrain.luau',[("return game:GetService('RunService'):IsStudio() and #game:GetService('Players'):GetPlayers()==1 and game:GetService('Workspace'):GetAttribute('HeelKawnGenesisModel')~=false","return game:GetService('RunService'):IsStudio() and #game:GetService('Players'):GetPlayers()==1 and game:GetService('Workspace'):GetAttribute('HeelKawnGenesisModel')~=false and game:GetService('Workspace'):GetAttribute('HeelKawnStabilityDiagnostic')~=true")])
print('Source changes applied')
