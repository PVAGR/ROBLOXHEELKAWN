-- HeelKawnAmbience (Phase 11.2): the world's voice. Ambient loops crossfade
-- with the day/night wheel and the weather the server reports; thunder arrives
-- in sync with the server's lightning roll; UI buttons speak when pressed.
-- All sounds live in a SoundGroup so players can tune ambience volume
-- through Roblox's own sound settings.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

-- F3.1.1 independent client startup witness. This runs before any sound setup.
-- If the main HUD fails, the player sees which prerequisite is missing.
task.defer(function()
 local pg=player:WaitForChild("PlayerGui",30)
 if not pg then warn("[HeelKawn] PlayerGui did not load"); return end
 local overlay=Instance.new("ScreenGui"); overlay.Name="HeelKawnClientStartup"; overlay.ResetOnSpawn=false; overlay.DisplayOrder=80; overlay.Parent=pg
 local status=Instance.new("TextLabel"); status.Size=UDim2.new(0.75,0,0,76); status.Position=UDim2.new(0.125,0,0,12); status.BackgroundColor3=Color3.fromRGB(24,27,31); status.TextColor3=Color3.fromRGB(240,240,240); status.TextSize=15; status.Font=Enum.Font.Gotham; status.TextWrapped=true; status.Parent=overlay
 local started=os.clock()
 while overlay.Parent do
  local hud=pg:FindFirstChild("HeelKawnPlayerUI")
  local char=player.Character; local hum=char and char:FindFirstChildOfClass("Humanoid"); local root=char and char:FindFirstChild("HumanoidRootPart")
  local phase=workspace:GetAttribute("HeelKawnStartup") or "Waiting for server"
  local join=player:GetAttribute("HeelKawnPlayerStartup") or "Waiting for registration"
  local cam=workspace.CurrentCamera
  if player:GetAttribute('HeelKawnResidentState')=='deceased' then overlay:Destroy(); return end
  if hud and hud:GetAttribute("HUDReady") and hud:GetAttribute("PlayerStateReady") and root and hum and cam and (cam.CameraSubject==hum or hud:GetAttribute("FreeObserverActive")) then overlay:Destroy(); return end
  local remoteReady=ReplicatedStorage:FindFirstChild("HeelKawnCivData") and ReplicatedStorage:FindFirstChild("HeelKawnPlayerAction")
  local detail=not remoteReady and "Waiting for server remotes" or not root and "Waiting for avatar" or not hud and "Waiting for HUD" or not hud:GetAttribute("HUDReady") and "HUD initializing" or not hud:GetAttribute("PlayerStateReady") and "Waiting for player state" or "Waiting for camera"
  status.Text="HeelKawn client: "..detail.."\nServer: "..tostring(phase).." | Player: "..tostring(join)..(os.clock()-started>20 and "\nIf this remains, copy the first red error from Studio Output (Client/Server)." or "")
  task.wait(0.5)
 end
end)


-- Canonical identity indicator: presentation only, no remote or gameplay authority.
task.defer(function()
 local pg=player:WaitForChild('PlayerGui',30); if not pg then return end
 local gui=Instance.new('ScreenGui'); gui.Name='HeelKawnResidentStatus'; gui.ResetOnSpawn=false; gui.DisplayOrder=81; gui.Parent=pg
 local label=Instance.new('TextLabel'); label.AnchorPoint=Vector2.new(.5,0); label.Position=UDim2.new(.5,0,0,92); label.Size=UDim2.new(.8,0,0,42); label.BackgroundColor3=Color3.fromRGB(24,27,31); label.BackgroundTransparency=.12; label.TextColor3=Color3.fromRGB(240,240,240); label.TextSize=14; label.Font=Enum.Font.Gotham; label.TextWrapped=true; label.Parent=gui
 local function refresh()
  gui.Enabled=workspace:GetAttribute('HeelKawnResidentPreview')==true
  local state=player:GetAttribute('HeelKawnResidentState'); local id=player:GetAttribute('HeelKawnPersonId') or 'unassigned'; local epoch=player:GetAttribute('HeelKawnResidentBodyEpoch') or '-'
  local fault=workspace:GetAttribute('HeelKawnStartupError')
  local text=state=='direct' and 'Direct control' or state=='autonomous' and 'Autonomous (observer)' or state=='deceased' and 'Life ended - historical identity retained' or state=='deathPending' and 'Death being recorded - control revoked' or state=='timeout' and 'Avatar not ready - identity retained' or 'Waiting for resident avatar'
  if type(fault)=='string' and #fault>0 then text='Resident experiment halted - see server Output' end
  label.Text='Resident '..tostring(id)..' | Body epoch '..tostring(epoch)..'\n'..text
 end
 for _,key in ipairs({'HeelKawnResidentState','HeelKawnPersonId','HeelKawnResidentBodyEpoch'}) do player:GetAttributeChangedSignal(key):Connect(refresh) end
 for _,key in ipairs({'HeelKawnResidentPreview','HeelKawnStartupError'}) do workspace:GetAttributeChangedSignal(key):Connect(refresh) end
 refresh()
end)

-- Tuning: volumes sit under gameplay so the world breathes, never shouts.
local VOL = {
	rain = 0.35,
	stormRain = 0.55,
	wind = 0.30,
	fogWind = 0.12,
	birds = 0.25,
	winterBirds = 0.08, -- winter silences most songbirds
	crickets = 0.22,
	thunder = 0.6,
	click = 0.35,
}
local FADE_SPEED = 0.6 -- exponential approach per second (frame-rate independent)

local group = Instance.new("SoundGroup")
group.Name = "HeelKawnAmbience"
group.Volume = 1
group.Parent = SoundService

-- HeelKawn's own comfort control supplements Roblox's master volume. The
-- server only persists a bounded preference; playback always remains local.
task.spawn(function()
	local comfortGui = player:WaitForChild("PlayerGui", 30)
	local comfortCore = comfortGui and comfortGui:WaitForChild("HeelKawnPlayerUI", 30)
	if not comfortCore then return end
	local function applyComfortVolume()
		local value = tonumber(comfortCore:GetAttribute("InterfaceSoundLevel"))
		group.Volume = math.clamp(value or 1, 0, 1)
	end
	comfortCore:GetAttributeChangedSignal("InterfaceSoundLevel"):Connect(applyComfortVolume)
	applyComfortVolume()
end)

local function makeLoop(id, name)
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = "rbxassetid://" .. id
	s.Looped = true
	s.Volume = 0
	s.SoundGroup = group
	s.Parent = SoundService
	return s
end

local rainLoop = makeLoop(9112857054, "AmbienceRain")
local windLoop = makeLoop(6438066124, "AmbienceWind")
local birdLoop = makeLoop(91349582274593, "AmbienceBirds")
local cricketLoop = makeLoop(9112764040, "AmbienceCrickets")

local thunderSound = Instance.new("Sound")
thunderSound.Name = "AmbienceThunder"
thunderSound.SoundId = "rbxassetid://9113169432"
thunderSound.Volume = VOL.thunder
thunderSound.SoundGroup = group
thunderSound.Parent = SoundService

local clickSound = Instance.new("Sound")
clickSound.Name = "UIClick"
clickSound.SoundId = "rbxassetid://88442833509532"
clickSound.Volume = VOL.click
clickSound.SoundGroup = group
clickSound.Parent = SoundService

-- Current world conditions, refreshed by the periodic state broadcast.
local weather = "clear"
local season = "Spring"
local dayPhase = 0.35

local civDataEvent = ReplicatedStorage:FindFirstChild("HeelKawnCivData")
if civDataEvent then
	civDataEvent.OnClientEvent:Connect(function(data)
		if type(data) ~= "table" then return end
		if type(data.weather) == "string" then weather = data.weather end
		if type(data.season) == "string" then season = data.season end
		if type(data.timeOfDay) == "number" then dayPhase = data.timeOfDay end
	end)
end

-- Thunder: the server rolls the bolt; each listener rolls their own delay
-- so the rumble arrives from a slightly different distance.
local ambienceEvent = ReplicatedStorage:FindFirstChild("HeelKawnAmbience")
if ambienceEvent then
	ambienceEvent.OnClientEvent:Connect(function(kind)
		if kind == "lightning" then
			task.delay(0.3 + math.random() * 1.2, function()
				thunderSound.PlaybackSpeed = 0.85 + math.random() * 0.3
				thunderSound:Play()
			end)
		end
	end)
end

-- Crossfade: every frame each loop eases toward its target volume.
local targets = { rain = 0, wind = 0, birds = 0, crickets = 0 }

local function computeTargets()
	-- Same sun curve the server uses: 1 at noon, 0 at midnight.
	local daylight = math.max(0, math.cos((dayPhase - 0.5) * math.pi * 2))
	local night = 1 - daylight

	targets.birds = (season == "Winter" and VOL.winterBirds or VOL.birds) * daylight
	targets.crickets = VOL.crickets * night

	if weather == "rain" then
		targets.rain = VOL.rain
		targets.wind = 0
	elseif weather == "storm" then
		targets.rain = VOL.stormRain
		targets.wind = VOL.wind
	elseif weather == "fog" then
		targets.rain = 0
		targets.wind = VOL.fogWind
	else
		targets.rain = 0
		targets.wind = 0
	end
end

RunService.Heartbeat:Connect(function(dt)
	computeTargets()
	local k = 1 - math.exp(-FADE_SPEED * dt)
	rainLoop.Volume += (targets.rain - rainLoop.Volume) * k
	windLoop.Volume += (targets.wind - windLoop.Volume) * k
	birdLoop.Volume += (targets.birds - birdLoop.Volume) * k
	cricketLoop.Volume += (targets.crickets - cricketLoop.Volume) * k
end)

-- Loops start silent; the crossfade raises whichever the world calls for.
rainLoop:Play()
windLoop:Play()
birdLoop:Play()
cricketLoop:Play()

-- UI clicks: hook every button in the player's GUI, including future ones.
local function hookButton(inst)
	if inst:IsA("TextButton") or inst:IsA("ImageButton") then
		inst.Activated:Connect(function()
			clickSound:Play()
		end)
	end
end

local playerGui = player:FindFirstChild("PlayerGui")
if not playerGui then
	playerGui = player:WaitForChild("PlayerGui", 10)
end
if playerGui then
	for _, d in playerGui:GetDescendants() do
		hookButton(d)
	end
	playerGui.DescendantAdded:Connect(hookButton)
end

-- F3.1 local precipitation: visible within the camera's immediate surroundings.
task.defer(function()
 local ws=game:GetService("Workspace")
 local run=game:GetService("RunService")
 local folder=Instance.new("Folder"); folder.Name="LocalPrecipitation"; folder.Parent=ws
 local drops={}; local elapsed=0; local wasActive=false; local params=RaycastParams.new(); params.FilterType=Enum.RaycastFilterType.Exclude; params.IgnoreWater=false
 local function hide(d) if d.part.Transparency~=1 then d.part.Transparency=1 end; d.life=0 end
 local function idle() if wasActive then for _,d in ipairs(drops) do hide(d) end; wasActive=false; elapsed=0 end end
 local connection
 local function update(dt)
  local gui=player:FindFirstChild("PlayerGui"); local hud=gui and gui:FindFirstChild("HeelKawnPlayerUI")
  if not hud or not hud:GetAttribute("PlayerStateReady") or not player.Character then idle(); return end
  local cam=ws.CurrentCamera; if not cam then idle(); return end
  local weather=ws:GetAttribute("HKWeather"); local snow=ws:GetAttribute("HKSeason")=="Winter"
  local active=weather=="rain" or weather=="storm"
  if not active then idle(); return end
  wasActive=true; elapsed+=dt; if elapsed<1/15 then return end; dt=math.min(elapsed,0.15); elapsed=0
  params.FilterDescendantsInstances={folder,player.Character}
  local count=weather=="storm" and 16 or 10
  for i=1,count do
   local d=drops[i]
   if not d then
    local part=Instance.new("Part"); part.Name="LocalPrecipitationDrop"; part.Anchored=true; part.CanCollide=false; part.CanTouch=false; part.CanQuery=false; part.CastShadow=false; part.Material=Enum.Material.Neon; part.Parent=folder
    d={part=part,life=0}; drops[i]=d
   end
   d.retry=math.max(0,(d.retry or 0)-dt)
   if d.life<=0 and d.retry<=0 then
    local pos=cam.CFrame.Position+Vector3.new(math.random(-24,24),math.random(8,28),math.random(-24,24))
    -- Do not render rainfall below roofs or underground.
    if ws:Raycast(pos,Vector3.new(0,300,0),params) then hide(d); d.retry=0.4+math.random()*0.4 else
     local hit=ws:Raycast(pos,Vector3.new(0,-55,0),params)
     d.pos=pos; d.floor=hit and hit.Position.Y or pos.Y-55; d.life=1; d.part.Size=snow and Vector3.new(0.13,0.13,0.13) or Vector3.new(0.045,1.25,0.045); d.part.Color=snow and Color3.fromRGB(237,244,255) or Color3.fromRGB(160,200,232); d.part.Transparency=snow and 0.18 or 0.42
    end
   end
   if d.life>0 then
    d.pos-=Vector3.new(0,(snow and 7 or 70)*dt,0); d.life-=dt
    if d.pos.Y<=d.floor+0.65 or (d.pos-cam.CFrame.Position).Magnitude>65 then hide(d) else d.part.Position=d.pos end
   end
  end
  for i=count+1,#drops do hide(drops[i]) end
 end
 connection=run.Heartbeat:Connect(function(dt)
  local ok,err=pcall(update,dt)
  if not ok then connection:Disconnect(); folder:Destroy(); warn("[HeelKawn] Optional precipitation disabled: "..tostring(err)) end
 end)
end)

-- 073: isolated preview relationship panel. It presents server choices only.
task.defer(function()
 local pg=player:WaitForChild('PlayerGui',30); if not pg then return end
 local gui=Instance.new('ScreenGui'); gui.Name='HeelKawnFriendship'; gui.ResetOnSpawn=false; gui.DisplayOrder=82; gui.Enabled=false; gui.Parent=pg
 local function button(parent,text,size,pos)
  local b=Instance.new('TextButton'); b.Size=size; b.Position=pos; b.Text=text; b.TextSize=14; b.TextWrapped=true; b.Font=Enum.Font.Gotham; b.BackgroundColor3=Color3.fromRGB(48,57,68); b.TextColor3=Color3.fromRGB(240,240,240); b.Parent=parent; return b
 end
 local toggle=button(gui,'Relationships',UDim2.fromOffset(146,38),UDim2.new(1,-156,.38,0))
 local panel=Instance.new('Frame'); panel.Name='RelationshipWindow'; panel.Active=true; panel.AnchorPoint=Vector2.new(1,.5); panel.Position=UDim2.new(1,-10,.5,0); panel.Size=UDim2.new(.85,0,.65,0); panel.BackgroundColor3=Color3.fromRGB(24,27,31); panel.Visible=false; panel.Parent=gui
 local constraint=Instance.new('UISizeConstraint'); constraint.MaxSize=Vector2.new(420,460); constraint.Parent=panel
 local heading=Instance.new('TextLabel'); heading.Size=UDim2.new(1,-110,0,42); heading.Text='Relationship decisions'; heading.Font=Enum.Font.GothamBold; heading.TextSize=16; heading.TextColor3=Color3.fromRGB(240,240,240); heading.BackgroundTransparency=1; heading.Parent=panel
 local close=button(panel,'Close',UDim2.fromOffset(96,36),UDim2.new(1,-102,0,3))
 local status=Instance.new('TextLabel'); status.Position=UDim2.fromOffset(8,45); status.Size=UDim2.new(1,-16,0,50); status.TextWrapped=true; status.TextSize=13; status.TextColor3=Color3.fromRGB(230,230,230); status.BackgroundTransparency=1; status.Parent=panel
 local scroll=Instance.new('ScrollingFrame'); scroll.Position=UDim2.fromOffset(8,100); scroll.Size=UDim2.new(1,-16,1,-108); scroll.BackgroundTransparency=1; scroll.ScrollBarThickness=6; scroll.CanvasSize=UDim2.new(); scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y; scroll.Parent=panel
 local layout=Instance.new('UIListLayout'); layout.Padding=UDim.new(0,5); layout.Parent=scroll
 local busy=false; local generation=0; local lastMessage=nil
 local function clear() for _,child in ipairs(scroll:GetChildren()) do if child:IsA('TextButton') then child:Destroy() end end end
 local function available()
  return workspace:GetAttribute('HeelKawnResidentPreview')==true and player:GetAttribute('HeelKawnResidentState')=='direct' and (workspace:GetAttribute('HeelKawnStartupError') or '')=='' and ReplicatedStorage:FindFirstChild('HeelKawnFriendship')
 end
 local refresh
 refresh=function()
  local remote=available(); if not remote or busy then return end
  busy=true; local g=generation; local ok,res=pcall(function()return remote:InvokeServer('view')end); busy=false
  if g~=generation or not available() then return end
  clear(); if not ok or type(res)~='table' or not res.ok then status.Text='Choices unavailable. Try again.'; return end
  toggle.Text=res.incoming>0 and ('Relationships ('..res.incoming..')') or 'Relationships'
  status.Text=lastMessage or (#res.choices==0 and 'No current choices. Approach another adult.' or 'Choose freely. Partnership is exclusive; neither agreement grants property, residence or parenthood.'); lastMessage=nil
  for _,choice in ipairs(res.choices) do
   local b=button(scroll,choice.label,UDim2.new(1,-8,0,48),UDim2.new())
   b.Activated:Connect(function()
    if busy or g~=generation or not panel.Visible or not available() then return end
    busy=true; clear(); local success,result=pcall(function()return remote:InvokeServer('choose',res.token,choice.index)end); busy=false
    if g~=generation or not available() then return end
    lastMessage=success and type(result)=='table' and (result.ok and ('Decision recorded: '..tostring(result.status)) or tostring(result.reason)) or 'Decision unavailable.'
    task.wait(.2); refresh()
   end)
  end
 end
 local function syncLauncher() toggle.Visible=not panel.Visible and not gui:GetAttribute('ManagedByInterface') end
 local function togglePanel() if available() then panel.Visible=not panel.Visible end end
 panel:GetPropertyChangedSignal('Visible'):Connect(function() syncLauncher();if panel.Visible then task.spawn(refresh) end end)
 gui:GetAttributeChangedSignal('ManagedByInterface'):Connect(syncLauncher)
 toggle.Activated:Connect(togglePanel)
 close.Activated:Connect(function() panel.Visible=false end)
 task.spawn(function() local nav=pg:WaitForChild('HeelKawnUINavigation',60);if nav then nav.Event:Connect(function(c) if c=='Relationships' then togglePanel() end end) end end)
 while gui.Parent do
  local enabled=available()~=nil and available()~=false
  if gui.Enabled~=enabled then generation=generation+1; gui.Enabled=enabled; panel.Visible=false; syncLauncher(); clear() end
  if enabled then refresh() end
  task.wait(3)
 end
end)
