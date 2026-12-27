from pathlib import Path
P=Path(__file__).resolve().parent
S=P/'Complete_Embedded_Source'
def edit(path, pairs):
 p=P/path;s=p.read_text()
 for a,b in pairs:
  assert s.count(a)==1,(path,a[:120],s.count(a));s=s.replace(a,b,1)
 p.write_text(s)
world='Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau'
config='Complete_Embedded_Source/ServerStorage/HeelKawn/Config.luau'
brain='Complete_Embedded_Source/ServerStorage/HeelKawn/GenesisBrain.luau'
edit(config,[('Config.STABILITY_DIAGNOSTIC = true','''Config.STABILITY_DIAGNOSTIC = true -- keep HK269 render and terrain-write guards
Config.CONTROLLED_PLAY = true -- local Studio-only recovery profile, not unrestricted production
Config.CONTROLLED_PLAY_SECONDS = 600''')])
edit(world,[('''if Config.STABILITY_DIAGNOSTIC then
 Workspace:SetAttribute("HeelKawnGenesisModel",false)
 Workspace:SetAttribute("HeelKawnStartup","Stability hold - collect crash evidence first")
 assert(game:GetService("RunService"):IsStudio() and Workspace:GetAttribute("HeelKawnApprovedDiagnostic269")==true,"HK269 stability hold: diagnostic launch not approved")
end''','''if Config.CONTROLLED_PLAY then
 assert(game:GetService("RunService"):IsStudio(),"HK272 is a local Studio-only recovery candidate")
 assert(Config.STABILITY_DIAGNOSTIC and Config.STUDIO_SAVE_TEST_NAMESPACE==nil,"HK272 requires reduced effects and isolated saves")
 assert(Workspace.Terrain:GetAttribute("HeelKawnSeed")==Config.WORLD_SEED and Workspace.Terrain:GetAttribute("HeelKawnTerrainRev")==7,"HK272 requires the unchanged packaged seed and terrain revision 7")
 Workspace:SetAttribute("HeelKawnControlledPlay",true)
 Workspace:SetAttribute("HeelKawnGenesisModel",true)
 Workspace:SetAttribute("HeelKawnTerrainMigrationDeferred",true)
elseif Config.STABILITY_DIAGNOSTIC then
 Workspace:SetAttribute("HeelKawnGenesisModel",false)
 Workspace:SetAttribute("HeelKawnStartup","Stability hold - collect crash evidence first")
 assert(game:GetService("RunService"):IsStudio() and Workspace:GetAttribute("HeelKawnApprovedDiagnostic269")==true,"HK269 stability hold: diagnostic launch not approved")
end'''),('version = "HK269-stability-diagnostic"','version = "HK272-controlled-recovery"'),('''if Workspace.Terrain:GetAttribute("HeelKawnSeed") ~= WorldGeo.getSeed()
	or Workspace.Terrain:GetAttribute("HeelKawnTerrainRev") ~= TERRAIN_REV then''','''if Config.CONTROLLED_PLAY then
 -- Verified at startup: keep revision 7 honest; the distant revision-12 regions are not generated.
 WorldMemory.log("HK272: using existing seed 4401 terrain revision 7; distant terrain upgrade deferred")
elseif Workspace.Terrain:GetAttribute("HeelKawnSeed") ~= WorldGeo.getSeed()
	or Workspace.Terrain:GetAttribute("HeelKawnTerrainRev") ~= TERRAIN_REV then'''),('''if not Config.STABILITY_DIAGNOSTIC then Celestial.init() end
WorldMemory.log("The old sun and moon are gone — the Sun Tree blazes on the eastern summit and the Moon Tree keeps silver watch in the west")''','''if not Config.STABILITY_DIAGNOSTIC then
 Celestial.init()
 WorldMemory.log("The old sun and moon are gone — the Sun Tree blazes on the eastern summit and the Moon Tree keeps silver watch in the west")
end'''),(''' local paused=false
 while true do
  repeat local physicsDt''',''' local paused=false
 local controlledStart=os.clock()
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
  end
  repeat local physicsDt'''),('''else savedData,didLoad,loadErr=WorldSave.loadOrNew(Config.SAVE_KEY) end''','''elseif Config.CONTROLLED_PLAY then savedData,didLoad,loadErr=nil,false,nil -- disposable recovery run
else savedData,didLoad,loadErr=WorldSave.loadOrNew(Config.SAVE_KEY) end'''),('''if not Config.RESIDENT_PREVIEW then
WorldSave.startAutoSave''','''if not Config.RESIDENT_PREVIEW and not Config.CONTROLLED_PLAY then
WorldSave.startAutoSave''')])
edit(brain,[('''and game:GetService('Workspace'):GetAttribute('HeelKawnStabilityDiagnostic')~=true
end''','''and (game:GetService('Workspace'):GetAttribute('HeelKawnStabilityDiagnostic')~=true or game:GetService('Workspace'):GetAttribute('HeelKawnControlledPlay')==true)
end''')])
# Explicit controlled-run context for model letters without inventing a resident observation.
edit('model_bridge.py', [('BUILD=268','BUILD=272'),('def serve(fp,on_ready=None,token=None,backend=Backend):','def serve(fp,on_ready=None,token=None,backend=Backend,stop_event=None):'),('''            server.serve_forever()
        finally:''','''            if stop_event is None:
                server.serve_forever()
            else:
                server.timeout=.5
                while not stop_event.is_set():server.handle_request()
        finally:''')])
edit('verify_release.py', [('MANIFEST_271.json','MANIFEST_272.json')])
