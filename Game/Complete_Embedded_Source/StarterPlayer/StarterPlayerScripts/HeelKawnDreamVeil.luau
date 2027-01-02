-- The Veil and the sole client lighting renderer. No server Lighting writes.
local Players=game:GetService("Players")
local Lighting=game:GetService("Lighting")
local Workspace=game:GetService("Workspace")
local RunService=game:GetService("RunService")
local player=Players.LocalPlayer
local function smooth(a,b,t)
 t=math.clamp((t-a)/(b-a),0,1); return t*t*(3-2*t)
end
-- Pure camera-zone evaluation; the server independently enforces physical entry.
local function veilTargets(d,allowed,veilD)
 local core=allowed and (.06+.94*(1-smooth(1.20,1.30,d))) or .06
 local ring=smooth(1.08,1.23,d)*(1-smooth(1.38,1.54,d))
 local cloud=allowed and ring or math.max(ring,1-smooth(1.10,1.35,d))
 -- Amarith's unique atmosphere starts inside the veil radius returned by
 -- WorldGeo.getDreamRegion(), not from a separate hardcoded world position.
 local dream=allowed and (1-smooth(.72,.82,veilD or d*2/3)) or 0
 return core,cloud,dream
end
-- Fog is based on geography, not hazard severity or the secret channel.
-- Height fade lets a high observer inspect the map without removing sailor fog.
local function voyageTarget(x,y,z,sea,half,sun,moon,r,dream)
 local altitude=1-smooth(85,260,y-sea)
 local function islandField(p)
  if not p then return 0 end
  local dx,dz=x-p.X,z-p.Z;local d=math.sqrt(dx*dx+dz*dz)
  local ring=smooth(r*.92,r+65,d)*(1-smooth(r+280,r+430,d))
  local sign=p.X>0 and 1 or -1;local inward=sign*x
  local trip=smooth(half*.85,half+125,inward)*(1-smooth(math.abs(p.X)-r-120,math.abs(p.X)-r+35,inward))*(1-smooth(680,1000,math.abs(z-p.Z)))
  return math.max(ring,trip)
 end
 local north=0
 if dream then
  local dx,dz=x-dream.x,z-dream.z;local rr=math.sqrt(dx*dx+dz*dz)/dream.r
  local ring=smooth(1.06,1.18,rr)*(1-smooth(1.49,1.65,rr))
  local trip=smooth(half*.85,half+120,-z)*(1-smooth(850,1300,math.abs(dx)))*smooth(dream.r*1.12,dream.r*1.32,dz)
  north=math.max(ring,trip)
 end
 return math.clamp(math.max(islandField(sun),islandField(moon),north)*altitude,0,1)
end
local old=Workspace:FindFirstChild("HeelKawnDreamVeilLocal")
if old then old:Destroy() end
local fogFolder=Instance.new("Folder"); fogFolder.Name="HeelKawnDreamVeilLocal"; fogFolder.Parent=Workspace
local emitters={}
local walls={}
local geometry=nil
local showFog=false
local fogRefresh=0
local function refreshGeometry()
 local x=Workspace:GetAttribute("HeelKawnDreamX")
 local z=Workspace:GetAttribute("HeelKawnDreamZ")
 local r=Workspace:GetAttribute("HeelKawnDreamR")
 local veil=Workspace:GetAttribute("HeelKawnDreamVeilR") or (type(r)=="number" and r*1.5 or nil)
 local sea=Workspace:GetAttribute("HeelKawnDreamSea") or 40
 if type(x)~="number" or type(z)~="number" or type(r)~="number" or r<=0 then return end
 if geometry and geometry.x==x and geometry.z==z and geometry.r==r and geometry.veil==veil and geometry.sea==sea then return end
 geometry={x=x,z=z,r=r,veil=veil,sea=sea}
 fogFolder:ClearAllChildren(); table.clear(emitters); table.clear(walls); showFog=false
 -- A tall offshore annulus: the land and interior are NOT fog-filled.
 -- Solid-looking visual core is client-only and non-collidable. Soft clouds
 -- hide the seams; the server ward, not this cosmetic curtain, controls entry.
 local count=96;local radius=r*1.31
 for i=1,count do
  local angle=(i-1)*math.pi*2/count
  local center=Vector3.new(x+math.cos(angle)*radius,sea+390,z+math.sin(angle)*radius)
  local wall=Instance.new("Part");wall.Name="VeilMistCore";wall.Anchored=true;wall.CanCollide=false;wall.CanQuery=false;wall.CanTouch=false;wall.CastShadow=false
  wall.Size=Vector3.new(2*radius*math.tan(math.pi/count)+4,900,34)
  wall.CFrame=CFrame.lookAt(center,Vector3.new(x,center.Y,z));wall.Material=Enum.Material.SmoothPlastic;wall.Color=Color3.fromRGB(190,209,222);wall.Transparency=.06;wall.Parent=fogFolder
  walls[#walls+1]=wall
  for layer=1,3 do
   local anchor=Instance.new("Part");anchor.Name="VeilCloudAnchor";anchor.Size=Vector3.new(1,1,1)
   anchor.Position=Vector3.new(x+math.cos(angle)*(radius+(layer==2 and -22 or 22)),sea+25+(layer-1)*83,z+math.sin(angle)*(radius+(layer==2 and -22 or 22)))
   anchor.Anchored=true;anchor.Transparency=1;anchor.CanCollide=false;anchor.CanQuery=false;anchor.CanTouch=false;anchor.CastShadow=false;anchor.Parent=fogFolder
   local e=Instance.new("ParticleEmitter");e.Name="DenseVeil";e.Texture="rbxasset://textures/particles/smoke_main.dds"
   e.Color=ColorSequence.new(Color3.fromRGB(216,230,239));e.LightEmission=.06;e.LightInfluence=.1;e.Lifetime=NumberRange.new(9,15);e.Speed=NumberRange.new(.7,2);e.SpreadAngle=Vector2.new(45,45);e.Rotation=NumberRange.new(0,360);e.RotSpeed=NumberRange.new(-1,1)
   e.Rate=.55;e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,60),NumberSequenceKeypoint.new(.45,90),NumberSequenceKeypoint.new(1,100)})
   e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.18,.30),NumberSequenceKeypoint.new(.75,.5),NumberSequenceKeypoint.new(1,1)})
   e.Enabled=false;e.Parent=anchor;emitters[#emitters+1]=e
  end
 end
end
for _,name in ipairs({"HeelKawnDreamX","HeelKawnDreamZ","HeelKawnDreamR","HeelKawnDreamVeilR","HeelKawnDreamSea"}) do
 Workspace:GetAttributeChangedSignal(name):Connect(refreshGeometry)
end
refreshGeometry()
local function effect(name,className)
 local prior=Lighting:FindFirstChild(name)
 if prior then prior:Destroy() end
 local e=Instance.new(className or "ColorCorrectionEffect"); e.Name=name; e.Parent=Lighting; return e
end
-- The place ships static sun rays and bloom that would stack on the ones below. Mute them locally.
for _,name in ipairs({"SunRays","Bloom"}) do
 local static=Lighting:FindFirstChild(name)
 if static and static:IsA("PostEffect") then static.Enabled=false end
end
-- Calmer, clearer water with visible depth (client presentation only).
Workspace.Terrain.WaterTransparency=0.4; Workspace.Terrain.WaterWaveSize=0.18; Workspace.Terrain.WaterWaveSpeed=9
local grade=effect("HeelKawnDreamLight","ColorCorrectionEffect")
local sunRays=effect("HeelKawnSunRays","SunRaysEffect")
sunRays.Intensity=0; sunRays.Spread=0.65
local naturalBloom=effect("HeelKawnNaturalBloom","BloomEffect")
naturalBloom.Intensity=0.14; naturalBloom.Size=20; naturalBloom.Threshold=1.75
local naturalDof=effect("HeelKawnNaturalDOF","DepthOfFieldEffect")
naturalDof.FarIntensity=0.12; naturalDof.FocusDistance=90; naturalDof.InFocusRadius=110; naturalDof.NearIntensity=0
local clouds=Workspace.Terrain:FindFirstChildOfClass("Clouds")
local createdClouds=false
if not clouds then
 clouds=Instance.new("Clouds"); clouds.Name="HeelKawnClouds"; clouds.Cover=0.35; clouds.Density=0.45; clouds.Parent=Workspace.Terrain; createdClouds=true
end
local atmosphere=Lighting:FindFirstChildOfClass("Atmosphere")
if not atmosphere then atmosphere=Instance.new("Atmosphere"); atmosphere.Parent=Lighting end
local fogBlend,dreamBlend,seaBlend=0,0,0
 local seaFogMode=false
 local groundCheck=0
 local onLand=false
 local terrainOnly=RaycastParams.new();terrainOnly.FilterType=Enum.RaycastFilterType.Include;terrainOnly.FilterDescendantsInstances={Workspace.Terrain};terrainOnly.IgnoreWater=false
local clock=Lighting.ClockTime
local brightness=Lighting.Brightness
local fogColor=Lighting.FogColor
local density=atmosphere.Density
local haze=atmosphere.Haze
local glare=atmosphere.Glare
local ambient=Lighting.Ambient
local outdoor=Lighting.OutdoorAmbient
local fogStart=Lighting.FogStart
local fogEnd=Lighting.FogEnd
local function lerp(a,b,t) return a+(b-a)*t end
-- Match Celestial.update + ArtTrees.SetPhase; never introduce another clock.
local function lunarRadiance(hour,position,moonCenter)
 local solar=math.clamp((math.cos((hour/24-.5)*math.pi*2)+.15)/.30,0,1)
 local moon=1-solar*solar*(3-2*solar)
 local near=0
 if position and typeof(moonCenter)=="Vector3" then
  local dx,dz=position.X-moonCenter.X,position.Z-moonCenter.Z
  near=1-smooth(400,1750,math.sqrt(dx*dx+dz*dz))
 end
 return moon,near
end
local waterReflectance=Workspace.Terrain.WaterReflectance
local baseWaterReflectance=waterReflectance
local function angleLerp(a,b,t) return (a+((b-a+12)%24-12)*t)%24 end
Lighting.GlobalShadows=true; Lighting.ShadowSoftness=0.18
Lighting.EnvironmentDiffuseScale=1; Lighting.EnvironmentSpecularScale=1
Lighting.ColorShift_Top=Color3.fromRGB(255,236,200); Lighting.ColorShift_Bottom=Color3.fromRGB(78,98,118)
local lightBudget=0
RunService:BindToRenderStep("HeelKawnLocalLighting",Enum.RenderPriority.Camera.Value+1,function(dt)
 lightBudget+=dt; if lightBudget<.1 then return end;dt=math.min(lightBudget,.25);lightBudget=0
 local step=1-math.exp(-math.min(dt,0.1)*2.3)
 local cloudTarget,dreamTarget,seaTarget=0,0,0
 local camera=Workspace.CurrentCamera
 if geometry and camera then
  local pos=camera.CFrame.Position
  local half=Workspace:GetAttribute("HeelKawnSeaMainlandHalf")
  local r=Workspace:GetAttribute("HeelKawnSeaIslandRadius")
  if type(half)=="number" and type(r)=="number" then
   seaTarget=voyageTarget(pos.X,pos.Y,pos.Z,geometry.sea,half,Workspace:GetAttribute("HeelKawnSeaSun"),Workspace:GetAttribute("HeelKawnSeaMoon"),r,geometry)
   -- Sample only terrain, not rocks, boats or scenery; a sailor remains in fog.
   groundCheck=groundCheck+dt
   if groundCheck>.20 then
    groundCheck=0;local hit=Workspace:Raycast(Vector3.new(pos.X,math.max(pos.Y+10,geometry.sea+100),pos.Z),Vector3.new(0,-math.max(180,pos.Y-geometry.sea+180),0),terrainOnly)
    onLand=hit~=nil and hit.Material~=Enum.Material.Water and hit.Position.Y>geometry.sea+2
   end
   if onLand then seaTarget=0 end
  end
  local dx,dz=pos.X-geometry.x,pos.Z-geometry.z
  local distance=math.sqrt(dx*dx+dz*dz)
  local d=distance/geometry.r
  local veilDistance=distance/math.max(1,geometry.veil or geometry.r*1.5)
  local bestowed=player:GetAttribute("HeelKawnBestowed")==true
  local observer=player:GetAttribute("HeelKawnObserverMode")==true and camera.CameraType==Enum.CameraType.Scriptable
  local allowed=bestowed or observer
  local targetShow=d>1.10 and d<2.5
  fogRefresh+=dt
  if targetShow~=showFog or (targetShow and fogRefresh>=.25) then
   showFog=targetShow; fogRefresh=0
   -- Localize cloud emission around the camera; the opaque veil remains intact.
   for _,e in ipairs(emitters) do
    local near=showFog and (e.Parent.Position-pos).Magnitude<420
    if e.Enabled~=near then e.Enabled=near; if not near then e:Clear() end end
   end
  end
  -- Fade the opaque core as the permitted camera crosses its inner edge.
  -- Ordinary cameras cannot expose the realm merely by zooming past the wall.
  local core
  core,cloudTarget,dreamTarget=veilTargets(d,allowed,veilDistance)
  for _,w in ipairs(walls) do if math.abs(w.Transparency-core)>.015 then w.Transparency=core end end
 end
 fogBlend=lerp(fogBlend,cloudTarget,step); dreamBlend=lerp(dreamBlend,dreamTarget,step)
 seaBlend=lerp(seaBlend,seaTarget*(1-dreamTarget),step)
 -- Atmosphere masks legacy FogEnd. Suspend it locally only for maritime/veil fog,
 -- with hysteresis and the existing continuous blend to prevent repeated switches.
 local depthMode=math.max(seaBlend,fogBlend)
 if not seaFogMode and depthMode>.14 then seaFogMode=true;atmosphere.Parent=nil
 elseif seaFogMode and depthMode<.045 then seaFogMode=false;atmosphere.Parent=Lighting end
 local worldClock=Workspace:GetAttribute("HeelKawnVisualClock") or 12
 local weather=Workspace:GetAttribute("HeelKawnVisualWeather") or "clear"
 local day=math.clamp(math.max(0,math.cos((worldClock/24-0.5)*math.pi*2))*1.8,0,1)
 local dim=weather=="storm" and 0.62 or weather=="rain" and 0.78 or weather=="fog" and 0.85 or 1
 local wet=weather=="fog" or weather=="storm" or weather=="rain"
 local wetFactor=weather=="storm" and 1 or weather=="rain" and 0.7 or weather=="fog" and 0.85 or 0
 local golden=day>0.02 and math.exp(-((day-0.35)/0.28)^2)*(1-wetFactor) or 0
 local targetClock=worldClock
 local clockDelta=((targetClock-clock+12)%24-12)
 clock=(clock+math.clamp(clockDelta*step,-3*dt,3*dt))%24
 -- Moonlight reaches the mainland and sea; a broader soft halo near the
 -- moon island reinforces the fixed local lights. Day values are unchanged.
 local moon,near=lunarRadiance(worldClock,camera and camera.CFrame.Position,Workspace:GetAttribute("HeelKawnSeaMoon"))
 local localMoon=moon*near*(1-.65*depthMode)
 local lunarWeather=lerp(.76,1,dim)
 local moonFill=moon*lunarWeather
 local nightAmbient=Color3.fromRGB(70,78,101):Lerp(Color3.fromRGB(64,77,104),moonFill):Lerp(Color3.fromRGB(87,108,143),localMoon*.72)
 local nightOutdoor=Color3.fromRGB(85,98,121):Lerp(Color3.fromRGB(108,132,174),moonFill):Lerp(Color3.fromRGB(145,175,213),localMoon*.75)
 -- Distinct Amarith atmosphere: pale turquoise light, periwinkle ambient
 -- shadow and violet night fill, while terrain material colors stay global
 -- and natural (EnvironmentAlignment.applyTerrain is never overridden here).
 local dreamAmbient=Color3.fromRGB(143,169,172):Lerp(Color3.fromRGB(122,143,185),moonFill)
 local dreamOutdoor=Color3.fromRGB(187,199,195):Lerp(Color3.fromRGB(154,172,209),moonFill)
 brightness=lerp(brightness,lerp((0.86+1.54*day+.52*moon+.24*localMoon)*dim,(0.91+1.77*day+.16*moon),dreamBlend),step)
 ambient=ambient:Lerp(nightAmbient:Lerp(Color3.fromRGB(68,76,92),day*dim):Lerp(dreamAmbient,dreamBlend),step)
 outdoor=outdoor:Lerp(nightOutdoor:Lerp(Color3.fromRGB(126,132,142),day*dim):Lerp(dreamOutdoor,dreamBlend),step)
 -- The existing water shader handles reflections; no artificial glowing slabs.
 local targetReflectance=lerp(baseWaterReflectance,math.max(baseWaterReflectance,.64),moonFill)
 waterReflectance=lerp(waterReflectance,targetReflectance,step)
 if math.abs(Workspace.Terrain.WaterReflectance-waterReflectance)>.002 then Workspace.Terrain.WaterReflectance=waterReflectance end
 local baseFog=Color3.fromRGB(48,59,80):Lerp(Color3.fromRGB(198,211,224),day)
 local seaColor=Color3.fromRGB(73,91,111):Lerp(Color3.fromRGB(188,211,224),day)
 fogColor=fogColor:Lerp(baseFog:Lerp(Color3.fromRGB(213,231,228),dreamBlend):Lerp(seaColor,seaBlend):Lerp(Color3.fromRGB(218,229,237),fogBlend),step)
 density=lerp(density,lerp(lerp(wet and 0.36 or 0.26,0.12,dreamBlend),0.75,fogBlend),step)
 haze=lerp(haze,lerp(lerp(wet and 1.9 or 1.45,0.35,dreamBlend),4.2,fogBlend)+0.45*golden,step)
 glare=lerp(glare,lerp(wet and 0 or (0.22*day+0.18*golden),0.20,dreamBlend)*(1-fogBlend),step)
 local baseEnd=weather=="fog" and 230 or weather=="storm" and 420 or weather=="rain" and 800 or 100000
 local seaEnd=weather=="storm" and 115 or weather=="rain" and 155 or 210
 local targetEnd=math.exp(lerp(lerp(lerp(math.log(baseEnd),math.log(100000),dreamBlend),math.log(seaEnd),seaBlend),math.log(65),fogBlend))
 fogEnd=math.exp(lerp(math.log(math.max(1,fogEnd)),math.log(targetEnd),step)); fogStart=lerp(fogStart,lerp(lerp(wet and 20 or 100,18,seaBlend),0,fogBlend),step)
 local solarTop=Color3.fromRGB(255,236,198):Lerp(Color3.fromRGB(255,204,148),golden)
 Lighting.ColorShift_Top=Color3.fromRGB(120,148,196):Lerp(solarTop,day*dim):Lerp(Color3.fromRGB(164,214,207),dreamBlend)
 Lighting.ColorShift_Bottom=Color3.fromRGB(48,60,82):Lerp(Color3.fromRGB(82,102,120),day):Lerp(Color3.fromRGB(108,110,170),dreamBlend)
 Lighting.ExposureCompensation=0.02+0.03*day+0.02*golden; Lighting.ClockTime=clock; Lighting.Brightness=brightness; Lighting.Ambient=ambient; Lighting.OutdoorAmbient=outdoor
 Lighting.FogColor=fogColor; Lighting.FogStart=math.min(fogStart,fogEnd-1); Lighting.FogEnd=fogEnd
 atmosphere.Density=density; atmosphere.Haze=haze; atmosphere.Color=fogColor
 atmosphere.Offset=lerp(atmosphere.Offset,lerp(0.08+0.14*golden+0.22*wetFactor,0.05,dreamBlend),step)
 atmosphere.Decay=Color3.fromRGB(120,140,160):Lerp(Color3.fromRGB(218,168,128),golden*0.5):Lerp(Color3.fromRGB(125,151,171),dreamBlend):Lerp(Color3.fromRGB(205,215,224),fogBlend); atmosphere.Glare=glare
 sunRays.Intensity=lerp(sunRays.Intensity,(0.055*day+0.045*golden)*(1-wetFactor)*(1-fogBlend),step)
 naturalBloom.Intensity=lerp(naturalBloom.Intensity,0.12+0.05*golden+0.04*dreamBlend,step)
 local obs=player:GetAttribute("HeelKawnObserverMode")==true
 naturalDof.FarIntensity=lerp(naturalDof.FarIntensity,obs and 0.04 or (0.07*(1-0.5*fogBlend)),step)
 if clouds and clouds.Parent then
  local targetCover=weather=="storm" and 0.92 or weather=="rain" and 0.72 or weather=="fog" and 0.65 or 0.35
  local targetCloudDensity=weather=="storm" and 0.95 or weather=="rain" and 0.78 or weather=="fog" and 0.68 or 0.45
  clouds.Cover=lerp(clouds.Cover,lerp(targetCover,0.28,dreamBlend),step)
  clouds.Density=lerp(clouds.Density,targetCloudDensity,step)
  local dayCloud=Color3.fromRGB(246,248,252):Lerp(Color3.fromRGB(255,216,178),golden*0.75)
  local nightCloud=Color3.fromRGB(64,74,96):Lerp(Color3.fromRGB(96,112,142),moonFill*0.6)
  clouds.Color=nightCloud:Lerp(dayCloud,day):Lerp(Color3.fromRGB(160,172,188),wetFactor*0.7):Lerp(Color3.fromRGB(214,234,232),dreamBlend*0.45)
 end
 grade.Brightness=0.05*dreamBlend-0.035*fogBlend; grade.Contrast=0.12+0.04*dreamBlend-0.08*fogBlend
 grade.Saturation=0.03+0.15*dreamBlend-0.5*fogBlend-0.12*seaBlend
 grade.TintColor=Color3.fromRGB(255,249,238):Lerp(Color3.fromRGB(212,226,255),moonFill*0.35*(1-dreamBlend)):Lerp(Color3.fromRGB(202,222,255),dreamBlend):Lerp(Color3.fromRGB(228,235,240),fogBlend)
end)
-- 041: animate moving whitewater along the server-generated cascade, locally only.
local flowFolder=Instance.new('Folder');flowFolder.Name='HeelKawnCascadeFlowLocal';flowFolder.Parent=Workspace
local flowParts={};local flowSegments={};local flowLength=0;local flowRealm=nil;local flowRefresh=0;local flowTime=0;local flowBudget=0;local flowTries=0
local function refreshFlow(realm)
 flowSegments={};flowLength=0;flowRealm=realm
 if not realm then return end
 local sheets={}
 for _,p in ipairs(realm:GetDescendants())do
  if p.Name=='WaterSheet' and p:IsA('BasePart') then
   local index,a,b=p:GetAttribute('FlowIndex'),p:GetAttribute('FlowA'),p:GetAttribute('FlowB')
   if type(index)=='number' and typeof(a)=='Vector3' and typeof(b)=='Vector3' and (b-a).Magnitude>.01 then sheets[#sheets+1]={index=index,a=a,b=b} end
  end
 end
 table.sort(sheets,function(a,b)return a.index<b.index end)
 if #sheets~=realm:GetAttribute('WaterfallSectionCount') then return end
 -- A partially streamed path is not animated until all adjacent sections exist.
 for i,s in ipairs(sheets)do if s.index~=i then return end end
 for _,s in ipairs(sheets)do
  local len=(s.b-s.a).Magnitude;flowSegments[#flowSegments+1]={a=s.a,b=s.b,start=flowLength,len=len};flowLength=flowLength+len
 end
 if #flowSegments==0 then return end
 if #flowParts==0 then for i=1,36 do
  local q=Instance.new('Part');q.Name='FlowingWhitewater';q.Anchored=true;q.CanCollide=false;q.CanTouch=false;q.CanQuery=false;q.CastShadow=false;q.Material=Enum.Material.SmoothPlastic;q.Color=Color3.fromRGB(220,243,244);q.Transparency=1;q.Size=Vector3.new(.7,.08,2);q.Parent=flowFolder;flowParts[i]=q
 end end
end
RunService:BindToRenderStep('HeelKawnCascadeFlow',Enum.RenderPriority.Camera.Value+2,function(dt)
 flowTime=flowTime+dt;flowRefresh=flowRefresh+dt;flowBudget+=dt
 if flowBudget<.05 then return end;flowBudget=0
 local realm=Workspace:FindFirstChild('HeelKawnDreamland');local cam=Workspace.CurrentCamera
 if realm~=flowRealm or (flowLength==0 and flowRefresh>2 and flowTries<10) then flowRefresh=0;flowTries+=1;refreshFlow(realm) end
 local near=cam and flowLength>0 and (cam.CFrame.Position-flowSegments[1].a).Magnitude<1400
 for i,q in ipairs(flowParts)do
  if near then
   local d=(flowTime*(18+i%4*2)+i*flowLength/#flowParts)%flowLength
   local s=flowSegments[#flowSegments];for _,v in ipairs(flowSegments)do if d<v.start+v.len then s=v;break end end
   local dir=(s.b-s.a).Unit;local side=Vector3.new(0,1,0):Cross(-dir).Unit;local normal=(-dir):Cross(side).Unit
   local p=s.a+(s.b-s.a)*math.clamp((d-s.start)/s.len,0,1)+side*((i%7-3)*2.1)+normal*.38
   local len=math.min(4.5,s.len*.8);q.Size=Vector3.new(.45+(i%3)*.25,.08,len);q.CFrame=CFrame.fromMatrix(p,side,normal,-dir);q.Transparency=.32+(i%4)*.10
  elseif q.Transparency~=1 then q.Transparency=1 end
 end
end)
script.Destroying:Connect(function() RunService:UnbindFromRenderStep('HeelKawnCascadeFlow');flowFolder:Destroy() end)
script.Destroying:Connect(function() RunService:UnbindFromRenderStep("HeelKawnLocalLighting"); fogFolder:Destroy(); grade:Destroy(); sunRays:Destroy(); naturalBloom:Destroy(); naturalDof:Destroy(); if createdClouds and clouds and clouds.Parent then clouds:Destroy() end; if seaFogMode and not atmosphere.Parent then atmosphere.Parent=Lighting end end)
