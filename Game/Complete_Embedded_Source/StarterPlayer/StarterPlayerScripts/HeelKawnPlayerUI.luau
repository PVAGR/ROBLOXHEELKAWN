-- HeelKawn Player UI
-- Local posture layer. The server owns travel, needs, attacks and collision.
-- Rebuild offsets from the original unit-scale rig as young animals grow.
task.defer(function()
 local folder
 local rigs={}
 local nextScan=0
 local last=0
 game:GetService("RunService").RenderStepped:Connect(function()
  local now=os.clock()
  local camera=workspace.CurrentCamera
  if not camera or now-last<1/30 then return end
  local dt=math.min(.12,now-last)
  last=now
  if now>=nextScan then
   nextScan=now+.8
   local world=workspace:FindFirstChild("HeelKawnWorld")
   folder=world and world:FindFirstChild("Wildlife")
   for model in pairs(rigs) do if not folder or model.Parent~=folder then rigs[model]=nil end end
   if not folder then return end
   for _,model in ipairs(folder:GetChildren()) do
    local id=model:GetAttribute("WildlifeId")
    if id and model:IsA("Model") and model.PrimaryPart then
     local rig=rigs[model] or {phase=id*2.39996,pitch=0}
     rig.parts={}
     for _,part in ipairs(model:GetChildren()) do
      local rest=part:GetAttribute("RestPose")
      if rest then rig.parts[part]=rest end
     end
     rigs[model]=rig
    end
   end
  end
  for model,rig in pairs(rigs) do
   local body=model.PrimaryPart
   if not body or not model.Parent then continue end
   local base=body.CFrame
   if (camera.CFrame.Position-base.Position).Magnitude>155 then continue end
   local _,visible=camera:WorldToViewportPoint(base.Position)
   if not visible then continue end
   local mode=model:GetAttribute("Behavior")
   local deer=model:GetAttribute("Species")=="Deer"
   local eating=mode=="Drink" or mode=="Graze"
   local fast=mode=="Hunt" or mode=="Flee"
   local t=now+rig.phase
   local target=eating and ((deer and -82 or -76)+3*math.sin(t*3.6))
    or mode=="Rest" and -14 or mode=="Hunt" and -10 or 0
   rig.pitch+=(target-rig.pitch)*(1-math.exp(-dt*(fast and 10 or 5)))
   local scale=model:GetScale()
   local neck=CFrame.new(0,0,-.9*scale)
   local yaw=math.rad((fast and 2 or eating and 5 or 13)*math.sin(t*1.25))
   local head=base*neck*CFrame.Angles(0,yaw,0)*CFrame.Angles(math.rad(rig.pitch+1.5*math.sin(t*2)),0,0)*neck:Inverse()
   local tail=base*CFrame.new(0,.15*scale,1.36*scale)
    *CFrame.Angles(math.rad(mode=="Flee" and -36 or 0),math.rad((fast and 10 or 18)*math.sin(t*2.9)),0)
    *CFrame.new(0,-.15*scale,-1.36*scale)
   for part,rest in pairs(rig.parts) do
    if part.Parent==model then
     part.CFrame=(part.Name=="Tail" and tail or head)*CFrame.new(rest.Position*scale)*rest.Rotation
    end
   end
  end
 end)
end)
-- Shows needs bars, inventory, alignment, action buttons, and mode toggle.
-- Receives playerState updates from the server via HeelKawnCivData.
-- Sends actions to the server via HeelKawnPlayerAction.

task.defer(function() require(game:GetService("ReplicatedStorage").Shared:WaitForChild("HeelKawnHeartwood")).start() end)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local InterfacePolicy = require(script.Parent:WaitForChild("InterfacePolicy"))

local player = Players.LocalPlayer

-- Wait for the remotes without blocking any independent startup status GUI.
local civDataEvent = ReplicatedStorage:WaitForChild("HeelKawnCivData")
local playerActionEvent = ReplicatedStorage:WaitForChild("HeelKawnPlayerAction")

-- ================= COLORS =================
local COL_BG = Color3.fromRGB(15, 15, 20)
local COL_PANEL = Color3.fromRGB(20, 20, 28)
local COL_ACCENT = Color3.fromRGB(255, 200, 80)
local COL_TEXT = Color3.fromRGB(220, 220, 235)
local COL_TEXT_DIM = Color3.fromRGB(140, 150, 170)
local COL_WARMTH = Color3.fromRGB(220, 100, 80)
local COL_ALIGN_GOOD = Color3.fromRGB(100, 220, 100)
local COL_ALIGN_BAD = Color3.fromRGB(220, 80, 80)
local COL_BTN = Color3.fromRGB(40, 40, 55)
local COL_BTN_OBSERVER = Color3.fromRGB(60, 40, 80)

-- ================= SCREEN GUI =================
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "HeelKawnPlayerUI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = false
screenGui.DisplayOrder = 10
screenGui:SetAttribute("HUDReady",false)
screenGui:SetAttribute("PlayerStateReady",false)
screenGui:SetAttribute("FreeObserverActive",false)
screenGui.Parent = player:WaitForChild("PlayerGui")
do
 local n=Instance.new("BindableEvent");n.Name="HeelKawnUINavigation";n.Parent=screenGui.Parent
 screenGui:SetAttribute("InterfaceModal",false);screenGui:SetAttribute("ActivePanel","")
end
-- Restore the ordinary Roblox camera on the first usable rig or respawn.
-- This never takes the camera away from deliberate free observation.
task.defer(function()
 local function attach(character)
  if not character then return end
  local humanoid=character:WaitForChild("Humanoid",15)
  local root=character:WaitForChild("HumanoidRootPart",15)
  if player.Character~=character or not humanoid or not root or not character.Parent then return end
  for _=1,20 do
   if player.Character~=character or screenGui:GetAttribute("FreeObserverActive") then return end
   local cam=workspace.CurrentCamera
   if cam then
    local wrong=cam.CameraSubject~=humanoid
    if wrong or cam.CameraType~=Enum.CameraType.Custom then cam.CameraType=Enum.CameraType.Custom; cam.CameraSubject=humanoid end
    if (cam.CFrame.Position-root.Position).Magnitude>160 then
     cam.CFrame=CFrame.lookAt(root.Position+Vector3.new(0,8,14),root.Position+Vector3.new(0,2,0)); cam.Focus=CFrame.new(root.Position)
    end
    return
   end
   task.wait(0.25)
  end
 end
 player.CharacterAdded:Connect(function(character) task.spawn(attach,character) end)
 workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() if player.Character then task.spawn(attach,player.Character) end end)
 if player.Character then task.spawn(attach,player.Character) end
end)

-- ================= UI SCALE (adjustable) =================
local uiScale = Instance.new("UIScale")
uiScale.Scale = 1.0
uiScale.Parent = screenGui

-- ================= NEEDS PANEL (bottom-left) =================
local needsPanel = Instance.new("Frame")
needsPanel.Name = "NeedsPanel"
needsPanel.Size = UDim2.new(0, 200, 0, 134)
needsPanel.Position = UDim2.new(0, 10, 1, -120)
needsPanel.BackgroundColor3 = COL_PANEL
needsPanel.BackgroundTransparency = 0.05
needsPanel.BorderSizePixel = 0
needsPanel.Parent = screenGui

do
local needsCorner = Instance.new("UICorner")
needsCorner.CornerRadius = UDim.new(0, 8)
needsCorner.Parent = needsPanel
end

do
local needsTitle = Instance.new("TextLabel")
needsTitle.Size = UDim2.new(1, -10, 0, 18)
needsTitle.Position = UDim2.new(0, 8, 0, 4)
needsTitle.BackgroundTransparency = 1
needsTitle.Text = "NEEDS"
needsTitle.TextColor3 = COL_ACCENT
needsTitle.Font = Enum.Font.GothamBold
needsTitle.TextSize = 11
needsTitle.TextXAlignment = Enum.TextXAlignment.Left
needsTitle.Parent = needsPanel
end

local function makeBar(parent, y, label, color)
	local barFrame = Instance.new("Frame")
	barFrame.Size = UDim2.new(1, -16, 0, 20)
	barFrame.Position = UDim2.new(0, 8, 0, y)
	barFrame.BackgroundTransparency = 1
	barFrame.Parent = parent

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0, 50, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = label
	lbl.TextColor3 = COL_TEXT_DIM
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 10
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = barFrame

	local bg = Instance.new("Frame")
	bg.Size = UDim2.new(1, -55, 0, 12)
	bg.Position = UDim2.new(0, 52, 0, 4)
	bg.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
	bg.BorderSizePixel = 0
	bg.Parent = barFrame

	local bgCorner = Instance.new("UICorner")
	bgCorner.CornerRadius = UDim.new(0, 4)
	bgCorner.Parent = bg

	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = color
	fill.BorderSizePixel = 0
	fill.Parent = bg

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 4)
	fillCorner.Parent = fill

	return fill
end

local hungerBar = makeBar(needsPanel, 26, "Hunger", Color3.fromRGB(200, 120, 60))
local energyBar = makeBar(needsPanel, 50, "Energy", Color3.fromRGB(80, 180, 220))
local warmthBar = makeBar(needsPanel, 74, "Warmth", COL_WARMTH)
local stressBar = makeBar(needsPanel, 98, "Stress", Color3.fromRGB(200, 120, 200))

-- ================= IDENTITY + ALIGNMENT (top-left) =================
local identityPanel = Instance.new("Frame")
identityPanel.Name = "IdentityPanel"
identityPanel.Size = UDim2.new(0, 200, 0, 76)
identityPanel.Position = UDim2.new(0, 10, 0, 10)
identityPanel.BackgroundColor3 = COL_PANEL
identityPanel.BackgroundTransparency = 0.05
identityPanel.BorderSizePixel = 0
identityPanel.Parent = screenGui

do
local identityCorner = Instance.new("UICorner")
identityCorner.CornerRadius = UDim.new(0, 8)
identityCorner.Parent = identityPanel
end

local nameLbl = Instance.new("TextLabel")
nameLbl.Size = UDim2.new(1, -10, 0, 18)
nameLbl.Position = UDim2.new(0, 8, 0, 4)
nameLbl.BackgroundTransparency = 1
nameLbl.Text = "Loading..."
nameLbl.TextColor3 = COL_TEXT
nameLbl.Font = Enum.Font.GothamBold
nameLbl.TextSize = 12
nameLbl.TextXAlignment = Enum.TextXAlignment.Left
nameLbl.Parent = identityPanel

local alignLbl = Instance.new("TextLabel")
alignLbl.Size = UDim2.new(0, 60, 0, 16)
alignLbl.Position = UDim2.new(0, 8, 0, 26)
alignLbl.BackgroundTransparency = 1
alignLbl.Text = "Asha: 0"
alignLbl.TextColor3 = COL_ALIGN_GOOD
alignLbl.Font = Enum.Font.Gotham
alignLbl.TextSize = 11
alignLbl.TextXAlignment = Enum.TextXAlignment.Left
alignLbl.Parent = identityPanel

local alignBarBg = Instance.new("Frame")
alignBarBg.Size = UDim2.new(1, -76, 0, 8)
alignBarBg.Position = UDim2.new(0, 68, 0, 30)
alignBarBg.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
alignBarBg.BorderSizePixel = 0
alignBarBg.Parent = identityPanel

local alignBarCorner = Instance.new("UICorner")
alignBarCorner.CornerRadius = UDim.new(0, 4)
alignBarCorner.Parent = alignBarBg

local alignBarFill = Instance.new("Frame")
alignBarFill.Size = UDim2.new(0.5, 0, 1, 0)
alignBarFill.BackgroundColor3 = COL_ALIGN_GOOD
alignBarFill.BorderSizePixel = 0
alignBarFill.Parent = alignBarBg

do
local alignFillCorner = Instance.new("UICorner")
alignFillCorner.CornerRadius = UDim.new(0, 4)
alignFillCorner.Parent = alignBarFill
end
local psychLbl = Instance.new("TextLabel")
psychLbl.Size = UDim2.new(1, -10, 0, 16)
psychLbl.Position = UDim2.new(0, 8, 0, 44)
psychLbl.BackgroundTransparency = 1
psychLbl.Text = "Mind: Stable"
psychLbl.TextColor3 = COL_TEXT_DIM
psychLbl.Font = Enum.Font.Gotham
psychLbl.TextSize = 10
psychLbl.TextXAlignment = Enum.TextXAlignment.Left
psychLbl.Parent = identityPanel
-- ================= TRUST PANEL (top-left, below identity) =================
local trustPanel = Instance.new("Frame")
trustPanel.Name = "TrustPanel"
trustPanel.Size = UDim2.new(0, 200, 0, 150)
trustPanel.Position = UDim2.new(0, 10, 0, 96)
trustPanel.BackgroundColor3 = COL_PANEL
trustPanel.BackgroundTransparency = 0.05
trustPanel.BorderSizePixel = 0
trustPanel.Parent = screenGui
do
local trustCorner = Instance.new("UICorner")
trustCorner.CornerRadius = UDim.new(0, 8)
trustCorner.Parent = trustPanel
local trustTitle = Instance.new("TextLabel")
trustTitle.Size = UDim2.new(1, -10, 0, 18)
trustTitle.Position = UDim2.new(0, 8, 0, 4)
trustTitle.BackgroundTransparency = 1
trustTitle.Text = "TRUST"
trustTitle.TextColor3 = COL_ACCENT
trustTitle.Font = Enum.Font.GothamBold
trustTitle.TextSize = 11
trustTitle.TextXAlignment = Enum.TextXAlignment.Left
trustTitle.Parent = trustPanel
end
local trustRows = {}
local function makeTrustRow(y)
	local row = {}
	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(0, 70, 0, 16)
	nameLbl.Position = UDim2.new(0, 8, 0, y)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = "-"
	nameLbl.TextColor3 = COL_TEXT
	nameLbl.Font = Enum.Font.Gotham
	nameLbl.TextSize = 10
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
	nameLbl.Parent = trustPanel
	local bg = Instance.new("Frame")
	bg.Size = UDim2.new(1, -86, 0, 10)
	bg.Position = UDim2.new(0, 78, 0, y + 3)
	bg.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
	bg.BorderSizePixel = 0
	bg.Parent = trustPanel
	local bgCorner = Instance.new("UICorner")
	bgCorner.CornerRadius = UDim.new(0, 3)
	bgCorner.Parent = bg
	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(0.5, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(150, 160, 200)
	fill.BorderSizePixel = 0
	fill.Parent = bg
	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 3)
	fillCorner.Parent = fill
	row.nameLbl = nameLbl
	row.fill = fill
	return row
end
for i = 1, 5 do
	trustRows[i] = makeTrustRow(24 + (i - 1) * 22)
end
local function updateTrusts(trusts)
	if type(trusts) ~= "table" then return end
	for i = 1, 5 do
		local row = trustRows[i]
		local rel = trusts[i]
		if rel then
			row.nameLbl.Text = rel.name
			local t = math.clamp(rel.trust or 50, 0, 100) / 100
			row.fill.Size = UDim2.new(t, 0, 1, 0)
			if t >= 0.7 then
				row.fill.BackgroundColor3 = Color3.fromRGB(100, 220, 160)
			elseif t <= 0.3 then
				row.fill.BackgroundColor3 = Color3.fromRGB(220, 80, 80)
			else
				row.fill.BackgroundColor3 = Color3.fromRGB(150, 160, 200)
			end
		else
			row.nameLbl.Text = "-"
			row.fill.Size = UDim2.new(0, 0, 1, 0)
		end
	end
end

-- ================= CLAN PANEL (top-left, below trust) =================
-- Phase 11 register relief: showToast is shared by many later sections, so it
-- stays top-level; the rest of this section is wrapped in a do-block.
local showToast = nil -- forward declaration; assigned after the toast frame exists
local updateClanUI -- forward-declared; assigned inside the do-block below
do
local clanPanel = Instance.new("Frame")
clanPanel.Name = "ClanPanel"
clanPanel.Size = UDim2.new(0, 200, 0, 168)
clanPanel.Position = UDim2.new(0, 10, 0, 256)
clanPanel.BackgroundColor3 = COL_PANEL
clanPanel.BackgroundTransparency = 0.05
clanPanel.BorderSizePixel = 0
clanPanel.Visible = false
clanPanel.Parent = screenGui
do
local clanCorner = Instance.new("UICorner")
clanCorner.CornerRadius = UDim.new(0, 8)
clanCorner.Parent = clanPanel
end
local clanTitle = Instance.new("TextLabel")
clanTitle.Size = UDim2.new(1, -10, 0, 18)
clanTitle.Position = UDim2.new(0, 8, 0, 4)
clanTitle.BackgroundTransparency = 1
clanTitle.Text = "CLAN"
clanTitle.TextColor3 = COL_ACCENT
clanTitle.Font = Enum.Font.GothamBold
clanTitle.TextSize = 11
clanTitle.TextXAlignment = Enum.TextXAlignment.Left
clanTitle.Parent = clanPanel
local clanRoleLbl = Instance.new("TextLabel")
clanRoleLbl.Size = UDim2.new(0, 80, 0, 18)
clanRoleLbl.Position = UDim2.new(1, -8, 0, 4)
clanRoleLbl.BackgroundTransparency = 1
clanRoleLbl.Text = ""
clanRoleLbl.TextColor3 = COL_TEXT_DIM
clanRoleLbl.Font = Enum.Font.GothamBold
clanRoleLbl.TextSize = 10
clanRoleLbl.TextXAlignment = Enum.TextXAlignment.Right
clanRoleLbl.Parent = clanPanel
local clanInfoLbl = Instance.new("TextLabel")
clanInfoLbl.Size = UDim2.new(1, -16, 0, 14)
clanInfoLbl.Position = UDim2.new(0, 8, 0, 24)
clanInfoLbl.BackgroundTransparency = 1
clanInfoLbl.Text = ""
clanInfoLbl.TextColor3 = COL_TEXT
clanInfoLbl.Font = Enum.Font.Gotham
clanInfoLbl.TextSize = 10
clanInfoLbl.TextXAlignment = Enum.TextXAlignment.Left
clanInfoLbl.Parent = clanPanel
do
local clanTrustLbl = Instance.new("TextLabel")
clanTrustLbl.Size = UDim2.new(1, -16, 0, 14)
clanTrustLbl.Position = UDim2.new(0, 8, 0, 40)
clanTrustLbl.BackgroundTransparency = 1
clanTrustLbl.Text = ""
clanTrustLbl.TextColor3 = COL_TEXT_DIM
clanTrustLbl.Font = Enum.Font.Gotham
clanTrustLbl.TextSize = 10
clanTrustLbl.TextXAlignment = Enum.TextXAlignment.Left
clanTrustLbl.Parent = clanPanel
local clanStockTitle = Instance.new("TextLabel")
clanStockTitle.Size = UDim2.new(1, -16, 0, 14)
clanStockTitle.Position = UDim2.new(0, 8, 0, 58)
clanStockTitle.BackgroundTransparency = 1
clanStockTitle.Text = "Clan Stockpile"
clanStockTitle.TextColor3 = COL_ACCENT
clanStockTitle.Font = Enum.Font.GothamBold
clanStockTitle.TextSize = 10
clanStockTitle.TextXAlignment = Enum.TextXAlignment.Left
clanStockTitle.Parent = clanPanel
end
local clanStockLabels = {}
local clanStockItems = { "wood", "stone", "food", "berries" }
for i, key in ipairs(clanStockItems) do
	local row = Instance.new("TextLabel")
	row.Size = UDim2.new(1, -16, 0, 14)
	row.Position = UDim2.new(0, 8, 0, 72 + (i - 1) * 14)
	row.BackgroundTransparency = 1
	row.Text = key .. ": 0"
	row.TextColor3 = COL_TEXT
	row.Font = Enum.Font.Gotham
	row.TextSize = 10
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.Parent = clanPanel
	clanStockLabels[key] = row
end
local clanCooldownLbl = Instance.new("TextLabel")
clanCooldownLbl.Size = UDim2.new(1, -16, 0, 14)
clanCooldownLbl.Position = UDim2.new(0, 8, 0, 130)
clanCooldownLbl.BackgroundTransparency = 1
clanCooldownLbl.Text = ""
clanCooldownLbl.TextColor3 = COL_TEXT_DIM
clanCooldownLbl.Font = Enum.Font.Gotham
clanCooldownLbl.TextSize = 10
clanCooldownLbl.TextXAlignment = Enum.TextXAlignment.Left
clanCooldownLbl.Parent = clanPanel
local clanContribLbl = Instance.new("TextLabel")
clanContribLbl.Size = UDim2.new(1, -16, 0, 14)
clanContribLbl.Position = UDim2.new(0, 8, 0, 146)
clanContribLbl.BackgroundTransparency = 1
clanContribLbl.Text = ""
clanContribLbl.TextColor3 = COL_TEXT_DIM
clanContribLbl.Font = Enum.Font.Gotham
clanContribLbl.TextSize = 10
clanContribLbl.TextXAlignment = Enum.TextXAlignment.Left
clanContribLbl.Parent = clanPanel
-- ================= CLAN DECISION PANEL (leader only) =================
local clanDecisionPanel = Instance.new("Frame")
clanDecisionPanel.Name = "ClanDecisionPanel"
clanDecisionPanel.Size = UDim2.new(0, 200, 0, 44)
clanDecisionPanel.Position = UDim2.new(0, 10, 0, 434)
clanDecisionPanel.BackgroundColor3 = COL_PANEL
clanDecisionPanel.BackgroundTransparency = 0.05
clanDecisionPanel.BorderSizePixel = 0
clanDecisionPanel.Visible = false
clanDecisionPanel.Parent = screenGui
do
local clanDecisionCorner = Instance.new("UICorner")
clanDecisionCorner.CornerRadius = UDim.new(0, 8)
clanDecisionCorner.Parent = clanDecisionPanel
local clanDecisionLayout = Instance.new("UIListLayout")
clanDecisionLayout.FillDirection = Enum.FillDirection.Horizontal
clanDecisionLayout.Padding = UDim.new(0, 4)
clanDecisionLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
clanDecisionLayout.VerticalAlignment = Enum.VerticalAlignment.Center
clanDecisionLayout.Parent = clanDecisionPanel
end
local function makeClanDecisionButton(text, decision)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 60, 0, 32)
	btn.BackgroundColor3 = COL_BTN
	btn.Text = text
	btn.TextColor3 = COL_TEXT
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 10
	btn.BorderSizePixel = 0
	btn.Parent = clanDecisionPanel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = btn
	btn.MouseButton1Click:Connect(function()
		playerActionEvent:FireServer("playerAction", "clanDecision", decision)
	end)
	return btn
end
makeClanDecisionButton("Share", "share")
makeClanDecisionButton("Defend", "defend")
makeClanDecisionButton("Build", "build")
-- Cascading Consequences (Phase 4.5): track role and standing transitions so
-- the player FEELS the cascade when trust crosses a threshold.
local lastClanRole = nil
updateClanUI = function(data)
	if not data.clan then
		clanPanel.Visible = false
		clanDecisionPanel.Visible = false
		lastClanRole = nil
		return
	end
	clanPanel.Visible = true
	clanTitle.Text = "CLAN · " .. data.clan
	clanRoleLbl.Text = string.upper(data.clanRole or "member")
	clanInfoLbl.Text = "Members: " .. tostring(data.clanMembers or 0) .. " · Trust: " .. tostring(data.clanTrust or 0)
	clanContribLbl.Text = "Contributions: " .. tostring(data.clanContributions or 0)
	local sp = data.clanStockpile or {}
	for _, key in ipairs(clanStockItems) do
		clanStockLabels[key].Text = key .. ": " .. tostring(sp[key] or 0)
	end
	local cd = data.clanDecisionCooldown or 0
	if cd > 0 then
		clanCooldownLbl.Text = "Decision cooldown: " .. cd .. " ticks"
		clanCooldownLbl.TextColor3 = Color3.fromRGB(220, 160, 80)
	else
		clanCooldownLbl.Text = "Decision ready"
		clanCooldownLbl.TextColor3 = Color3.fromRGB(100, 220, 160)
	end
	clanDecisionPanel.Visible = data.clanRole == "leader"
	-- Cascading Consequences (Phase 4.5): authority is a delegated charge —
	-- when the clan's trust crosses a role threshold, the fall (or the
	-- redemption) is announced.
	local role = data.clanRole or "member"
	if lastClanRole and role ~= lastClanRole then
		local rank = { member = 1, elder = 2, leader = 3 }
		if (rank[role] or 1) < (rank[lastClanRole] or 1) then
			showToast("The clan no longer trusts you — stripped of " .. lastClanRole .. " standing", Color3.fromRGB(220, 120, 100))
		else
			showToast("The clan has raised you to " .. role, Color3.fromRGB(220, 200, 100))
		end
	end
	lastClanRole = role
end
end -- end clan do-block
-- ================= COMMUNITY PANEL (Phase 4.4) =================
-- Phase 11 register relief: wrapped in a do-block like the clan section above.
local updateCommunityUI -- forward-declared; assigned inside the do-block below
do
local communityPanel = Instance.new("Frame")
communityPanel.Name = "CommunityPanel"
communityPanel.Size = UDim2.new(0, 200, 0, 150)
communityPanel.Position = UDim2.new(0, 10, 0, 488)
communityPanel.BackgroundColor3 = COL_PANEL
communityPanel.BackgroundTransparency = 0.05
communityPanel.BorderSizePixel = 0
communityPanel.Visible = false
communityPanel.Parent = screenGui
do
local communityCorner = Instance.new("UICorner")
communityCorner.CornerRadius = UDim.new(0, 8)
communityCorner.Parent = communityPanel
local communityTitle = Instance.new("TextLabel")
communityTitle.Size = UDim2.new(1, -10, 0, 18)
communityTitle.Position = UDim2.new(0, 8, 0, 4)
communityTitle.BackgroundTransparency = 1
communityTitle.Text = "COMMUNITY"
communityTitle.TextColor3 = COL_ACCENT
communityTitle.Font = Enum.Font.GothamBold
communityTitle.TextSize = 11
communityTitle.TextXAlignment = Enum.TextXAlignment.Left
communityTitle.Parent = communityPanel
end
local communityRoleLbl = Instance.new("TextLabel")
communityRoleLbl.Size = UDim2.new(0, 80, 0, 18)
communityRoleLbl.Position = UDim2.new(1, -8, 0, 4)
communityRoleLbl.BackgroundTransparency = 1
communityRoleLbl.Text = ""
communityRoleLbl.TextColor3 = COL_TEXT_DIM
communityRoleLbl.Font = Enum.Font.GothamBold
communityRoleLbl.TextSize = 10
communityRoleLbl.TextXAlignment = Enum.TextXAlignment.Right
communityRoleLbl.Parent = communityPanel
local communityTrustLbl = Instance.new("TextLabel")
communityTrustLbl.Size = UDim2.new(1, -16, 0, 14)
communityTrustLbl.Position = UDim2.new(0, 8, 0, 24)
communityTrustLbl.BackgroundTransparency = 1
communityTrustLbl.Text = ""
communityTrustLbl.TextColor3 = COL_TEXT
communityTrustLbl.Font = Enum.Font.Gotham
communityTrustLbl.TextSize = 10
communityTrustLbl.TextXAlignment = Enum.TextXAlignment.Left
communityTrustLbl.Parent = communityPanel
do
local communityLawsTitle = Instance.new("TextLabel")
communityLawsTitle.Size = UDim2.new(1, -16, 0, 14)
communityLawsTitle.Position = UDim2.new(0, 8, 0, 42)
communityLawsTitle.BackgroundTransparency = 1
communityLawsTitle.Text = "Laws"
communityLawsTitle.TextColor3 = COL_ACCENT
communityLawsTitle.Font = Enum.Font.GothamBold
communityLawsTitle.TextSize = 10
communityLawsTitle.TextXAlignment = Enum.TextXAlignment.Left
communityLawsTitle.Parent = communityPanel
end
local communityLawLabels = {}
local communityLawItems = {
	{ key = "noHoarding", label = "No Hoarding" },
	{ key = "shareFood", label = "Share Food" },
	{ key = "buildPriority", label = "Build Priority" },
}
for i, item in ipairs(communityLawItems) do
	local row = Instance.new("TextLabel")
	row.Size = UDim2.new(1, -16, 0, 14)
	row.Position = UDim2.new(0, 8, 0, 58 + (i - 1) * 16)
	row.BackgroundTransparency = 1
	row.Text = ""
	row.TextColor3 = COL_TEXT_DIM
	row.Font = Enum.Font.Gotham
	row.TextSize = 10
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.Parent = communityPanel
	communityLawLabels[item.key] = row
end
local communityCooldownLbl = Instance.new("TextLabel")
communityCooldownLbl.Size = UDim2.new(1, -16, 0, 14)
communityCooldownLbl.Position = UDim2.new(0, 8, 0, 108)
communityCooldownLbl.BackgroundTransparency = 1
communityCooldownLbl.Text = ""
communityCooldownLbl.TextColor3 = COL_TEXT_DIM
communityCooldownLbl.Font = Enum.Font.Gotham
communityCooldownLbl.TextSize = 10
communityCooldownLbl.TextXAlignment = Enum.TextXAlignment.Left
communityCooldownLbl.Parent = communityPanel
local communityDecisionsLbl = Instance.new("TextLabel")
communityDecisionsLbl.Size = UDim2.new(1, -16, 0, 14)
communityDecisionsLbl.Position = UDim2.new(0, 8, 0, 124)
communityDecisionsLbl.BackgroundTransparency = 1
communityDecisionsLbl.Text = ""
communityDecisionsLbl.TextColor3 = COL_TEXT_DIM
communityDecisionsLbl.Font = Enum.Font.Gotham
communityDecisionsLbl.TextSize = 10
communityDecisionsLbl.TextXAlignment = Enum.TextXAlignment.Left
communityDecisionsLbl.Parent = communityPanel
-- Steward actions: welfare decisions + law toggles
local communityActionPanel = Instance.new("Frame")
communityActionPanel.Name = "CommunityActionPanel"
communityActionPanel.Size = UDim2.new(0, 200, 0, 88)
communityActionPanel.Position = UDim2.new(0, 10, 0, 648)
communityActionPanel.BackgroundColor3 = COL_PANEL
communityActionPanel.BackgroundTransparency = 0.05
communityActionPanel.BorderSizePixel = 0
communityActionPanel.Visible = false
communityActionPanel.Parent = screenGui
do
local communityActionCorner = Instance.new("UICorner")
communityActionCorner.CornerRadius = UDim.new(0, 8)
communityActionCorner.Parent = communityActionPanel
local communityActionLayout = Instance.new("UIListLayout")
communityActionLayout.FillDirection = Enum.FillDirection.Horizontal
communityActionLayout.Padding = UDim.new(0, 4)
communityActionLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
communityActionLayout.VerticalAlignment = Enum.VerticalAlignment.Center
communityActionLayout.Parent = communityActionPanel
end
local function makeCommunityDecisionButton(text, decision)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 60, 0, 24)
	btn.BackgroundColor3 = COL_BTN
	btn.Text = text
	btn.TextColor3 = COL_TEXT
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 10
	btn.BorderSizePixel = 0
	btn.Parent = communityActionPanel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = btn
	btn.MouseButton1Click:Connect(function()
		playerActionEvent:FireServer("playerAction", "communityDecision", decision)
	end)
	return btn
end
makeCommunityDecisionButton("Feed", "feed")
makeCommunityDecisionButton("Defend", "defend")
makeCommunityDecisionButton("Build", "build")
local function makeCommunityLawButton(text, law)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 60, 0, 24)
	btn.BackgroundColor3 = COL_BTN
	btn.Text = text
	btn.TextColor3 = COL_TEXT
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 10
	btn.BorderSizePixel = 0
	btn.Parent = communityActionPanel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = btn
	btn.MouseButton1Click:Connect(function()
		playerActionEvent:FireServer("playerAction", "communityLaw", law)
	end)
	return btn
end
makeCommunityLawButton("No Hoard", "noHoarding")
makeCommunityLawButton("Share", "shareFood")
makeCommunityLawButton("Build", "buildPriority")
local lastCommunityRole = nil
local lastStanding = nil
updateCommunityUI = function(data)
	communityPanel.Visible = true
	communityRoleLbl.Text = string.upper(data.communityRole or "citizen")
	communityTrustLbl.Text = "Trust: " .. tostring(data.communityTrust or 0) .. "  (" .. tostring(data.standing or "None") .. ")"
	-- Cascading Consequences (Phase 4.5): the community's verdict colors the
	-- trust line; the public record of failures and revoked authority is
	-- shown on the decisions line below.
	local standing = data.standing or "None"
	if standing == "Distrusted" or standing == "Outcast" or standing == "Exiled" then
		communityTrustLbl.TextColor3 = Color3.fromRGB(220, 120, 100)
	elseif standing == "Respected" then
		communityTrustLbl.TextColor3 = Color3.fromRGB(220, 200, 100)
	else
		communityTrustLbl.TextColor3 = COL_TEXT
	end
	local laws = data.communityLaws or {}
	for _, item in ipairs(communityLawItems) do
		local on = laws[item.key] == true
		communityLawLabels[item.key].Text = item.label .. ": " .. (on and "ON" or "off")
		communityLawLabels[item.key].TextColor3 = on and Color3.fromRGB(100, 220, 160) or COL_TEXT_DIM
	end
	local cd = data.communityDecisionCooldown or 0
	local lc = data.communityLawCooldown or 0
	if cd > 0 or lc > 0 then
		communityCooldownLbl.Text = "Cooldowns: D" .. cd .. " L" .. lc
		communityCooldownLbl.TextColor3 = Color3.fromRGB(220, 160, 80)
	else
		communityCooldownLbl.Text = "Decisions ready"
		communityCooldownLbl.TextColor3 = Color3.fromRGB(100, 220, 160)
	end
	communityDecisionsLbl.Text = "Decisions: " .. tostring(data.communityDecisions or 0) .. "  |  Failures: " .. tostring(data.dutyFailures or 0) .. "  |  Authority lost: " .. tostring(data.lostAuthority or 0)
	communityActionPanel.Visible = data.communityRole == "steward"
	-- Cascading Consequences (Phase 4.5): the community's verdict is public.
	-- Losing stewardship — or falling into disrepute — is announced, and so
	-- is redemption.
	local newCommunityRole = data.communityRole or "citizen"
	if lastCommunityRole and newCommunityRole ~= lastCommunityRole then
		if lastCommunityRole == "steward" then
			showToast("The community no longer trusts you — stewardship revoked", Color3.fromRGB(220, 120, 100))
		elseif newCommunityRole == "steward" then
			showToast("The community has entrusted you as steward", Color3.fromRGB(220, 200, 100))
		end
	end
	lastCommunityRole = newCommunityRole
	if lastStanding and standing ~= lastStanding then
		if standing == "Exiled" or standing == "Outcast" then
			showToast("The community's verdict: " .. standing, Color3.fromRGB(220, 120, 100))
		elseif standing == "Distrusted" then
			showToast("The community's trust in you is fading: Distrusted", Color3.fromRGB(220, 120, 100))
		elseif standing == "Respected" and lastStanding ~= "None" then
			showToast("The community respects you", Color3.fromRGB(220, 200, 100))
		end
	end
	lastStanding = standing
end
end -- end community do-block

-- ================= FRASHOKERETI PANEL (top-center) =================
local frashPanel = Instance.new("Frame")
frashPanel.Name = "FrashokeretiPanel"
frashPanel.Size = UDim2.new(0, 260, 0, 44)
frashPanel.Position = UDim2.new(0.5, -130, 0, 10)
frashPanel.BackgroundColor3 = COL_PANEL
frashPanel.BackgroundTransparency = 0.05
frashPanel.BorderSizePixel = 0
frashPanel.Parent = screenGui

do
local frashCorner = Instance.new("UICorner")
frashCorner.CornerRadius = UDim.new(0, 8)
frashCorner.Parent = frashPanel
end

local frashTitle = Instance.new("TextLabel")
frashTitle.Size = UDim2.new(0, 110, 0, 18)
frashTitle.Position = UDim2.new(0, 8, 0, 4)
frashTitle.BackgroundTransparency = 1
frashTitle.Text = "FRASHOKERETI"
frashTitle.TextColor3 = COL_ACCENT
frashTitle.Font = Enum.Font.GothamBold
frashTitle.TextSize = 11
frashTitle.TextXAlignment = Enum.TextXAlignment.Left
frashTitle.Parent = frashPanel

local frashPctLbl = Instance.new("TextLabel")
frashPctLbl.Size = UDim2.new(0, 60, 0, 18)
frashPctLbl.Position = UDim2.new(1, -8, 0, 4)
frashPctLbl.BackgroundTransparency = 1
frashPctLbl.Text = "0%"
frashPctLbl.TextColor3 = COL_TEXT_DIM
frashPctLbl.Font = Enum.Font.GothamBold
frashPctLbl.TextSize = 11
frashPctLbl.TextXAlignment = Enum.TextXAlignment.Right
frashPctLbl.Parent = frashPanel

local frashBarBg = Instance.new("Frame")
frashBarBg.Size = UDim2.new(1, -16, 0, 10)
frashBarBg.Position = UDim2.new(0, 8, 0, 26)
frashBarBg.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
frashBarBg.BorderSizePixel = 0
frashBarBg.Parent = frashPanel

local frashBarCorner = Instance.new("UICorner")
frashBarCorner.CornerRadius = UDim.new(0, 5)
frashBarCorner.Parent = frashBarBg

local frashBarFill = Instance.new("Frame")
frashBarFill.Size = UDim2.new(0, 0, 1, 0)
frashBarFill.BackgroundColor3 = COL_ACCENT
frashBarFill.BorderSizePixel = 0
frashBarFill.Parent = frashBarBg

do
local frashFillCorner = Instance.new("UICorner")
frashFillCorner.CornerRadius = UDim.new(0, 5)
frashFillCorner.Parent = frashBarFill
end

-- ================= INVENTORY PANEL (bottom-right) =================
local invPanel = Instance.new("Frame")
invPanel.Name = "InventoryPanel"
invPanel.Size = UDim2.new(0, 160, 0, 110)
invPanel.Position = UDim2.new(1, -170, 1, -120)
invPanel.BackgroundColor3 = COL_PANEL
invPanel.BackgroundTransparency = 0.05
invPanel.BorderSizePixel = 0
invPanel.Parent = screenGui

do
local invCorner = Instance.new("UICorner")
invCorner.CornerRadius = UDim.new(0, 8)
invCorner.Parent = invPanel
end

do
local invTitle = Instance.new("TextLabel")
invTitle.Size = UDim2.new(1, -10, 0, 18)
invTitle.Position = UDim2.new(0, 8, 0, 4)
invTitle.BackgroundTransparency = 1
invTitle.Text = "INVENTORY"
invTitle.TextColor3 = COL_ACCENT
invTitle.Font = Enum.Font.GothamBold
invTitle.TextSize = 11
invTitle.TextXAlignment = Enum.TextXAlignment.Left
invTitle.Parent = invPanel
end

local invLabels = {}
local invItems = { "wood", "stone", "berries", "food", "tools" }
local invIcons = { wood = "🪵", stone = "🪨", berries = "🫐", food = "🍲", tools = "🔧" }
for i, key in ipairs(invItems) do
	local row = Instance.new("TextLabel")
	row.Size = UDim2.new(1, -10, 0, 16)
	row.Position = UDim2.new(0, 8, 0, 24 + (i - 1) * 16)
	row.BackgroundTransparency = 1
	row.Text = (invIcons[key] or "") .. " " .. key .. ": 0"
	row.TextColor3 = COL_TEXT
	row.Font = Enum.Font.Gotham
	row.TextSize = 11
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.Parent = invPanel
	invLabels[key] = row
end

-- ================= ACTION BAR (bottom-center) =================
local actionBar = Instance.new("Frame")
actionBar.Name = "ActionBar"
actionBar.Size = UDim2.new(0, 880, 0, 38)
actionBar.Position = UDim2.new(0.5, -440, 1, -50)
actionBar.BackgroundColor3 = COL_PANEL
actionBar.BackgroundTransparency = 0.05
actionBar.BorderSizePixel = 0
actionBar.Parent = screenGui

do
local actionCorner = Instance.new("UICorner")
actionCorner.CornerRadius = UDim.new(0, 8)
actionCorner.Parent = actionBar
end

do
local actionLayout = Instance.new("UIListLayout")
actionLayout.FillDirection = Enum.FillDirection.Horizontal
actionLayout.Padding = UDim.new(0, 4)
actionLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
actionLayout.VerticalAlignment = Enum.VerticalAlignment.Center
actionLayout.Parent = actionBar
end

local function makeActionButton(text, actionType, color)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 48, 0, 28)
	btn.BackgroundColor3 = color or COL_BTN
	btn.Text = text
	btn.TextColor3 = COL_TEXT
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 10
	btn.BorderSizePixel = 0
	btn.Parent = actionBar

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = btn

	btn.MouseButton1Click:Connect(function()
		playerActionEvent:FireServer("playerAction", actionType)
	end)

	return btn
end

makeActionButton("Forage", "forage", Color3.fromRGB(50, 80, 50))
makeActionButton("Chop", "chop", Color3.fromRGB(60, 70, 40))
makeActionButton("Mine", "mine", Color3.fromRGB(70, 60, 40))
makeActionButton("Craft", "craft", Color3.fromRGB(50, 50, 70))
makeActionButton("Deliver", "deliver", Color3.fromRGB(40, 60, 70))
makeActionButton("Build", "build", Color3.fromRGB(60, 50, 40))
makeActionButton("Warm", "warm", Color3.fromRGB(80, 50, 40))
makeActionButton("Eat", "eat", Color3.fromRGB(60, 50, 50))
makeActionButton("Restore", "restore", Color3.fromRGB(50, 90, 60))
makeActionButton("Contribute", "contribute", Color3.fromRGB(70, 60, 50))
makeActionButton("Plant", "plant", Color3.fromRGB(80, 100, 50))
makeActionButton("Harvest", "harvest", Color3.fromRGB(100, 80, 40))
makeActionButton("Dig", "digTrench", Color3.fromRGB(110, 90, 55))
makeActionButton("Fill", "fillTrench", Color3.fromRGB(80, 95, 60))

-- Phase 8.2: Trade button (toggles trade panel, doesn't fire action directly)
local tradeBtn = Instance.new("TextButton")
tradeBtn.Size = UDim2.new(0, 48, 0, 28)
tradeBtn.BackgroundColor3 = Color3.fromRGB(80, 60, 30)
tradeBtn.Text = "Trade"
tradeBtn.TextColor3 = COL_TEXT
tradeBtn.Font = Enum.Font.GothamBold
tradeBtn.TextSize = 10
tradeBtn.BorderSizePixel = 0
tradeBtn.Parent = actionBar
do
local tradeBtnCorner = Instance.new("UICorner")
tradeBtnCorner.CornerRadius = UDim.new(0, 4)
tradeBtnCorner.Parent = tradeBtn
end
local tradePanel -- A9 fix: declared before first use
tradeBtn.MouseButton1Click:Connect(function()
	tradePanel.Visible = not tradePanel.Visible
end)

-- Phase 8.3: Guard button (fires guard action directly)
local guardBtn = Instance.new("TextButton")
guardBtn.Size = UDim2.new(0, 48, 0, 28)
guardBtn.BackgroundColor3 = Color3.fromRGB(60, 40, 40)
guardBtn.Text = "Guard"
guardBtn.TextColor3 = COL_TEXT
guardBtn.Font = Enum.Font.GothamBold
guardBtn.TextSize = 10
guardBtn.BorderSizePixel = 0
guardBtn.Parent = actionBar
do
local guardBtnCorner = Instance.new("UICorner")
guardBtnCorner.CornerRadius = UDim.new(0, 4)
guardBtnCorner.Parent = guardBtn
end
guardBtn.MouseButton1Click:Connect(function()
	playerActionEvent:FireServer("playerAction", "guard")
end)

-- Phase 8.4: Ritual button (toggles ritual panel)
local ritualBtn = Instance.new("TextButton")
ritualBtn.Size = UDim2.new(0, 48, 0, 28)
ritualBtn.BackgroundColor3 = Color3.fromRGB(50, 45, 60)
ritualBtn.Text = "Ritual"
ritualBtn.TextColor3 = COL_TEXT
ritualBtn.Font = Enum.Font.GothamBold
ritualBtn.TextSize = 10
ritualBtn.BorderSizePixel = 0
ritualBtn.Parent = actionBar
do
local ritualBtnCorner = Instance.new("UICorner")
ritualBtnCorner.CornerRadius = UDim.new(0, 4)
ritualBtnCorner.Parent = ritualBtn
end
ritualBtn.Visible = false  -- hidden until Shrine is built

-- ================= FARM STATUS PANEL (Phase 8.1, above action bar) =================
local farmPanel = Instance.new("Frame")
farmPanel.Name = "FarmPanel"
farmPanel.Size = UDim2.new(0, 720, 0, 24)
farmPanel.Position = UDim2.new(0.5, -360, 1, -78)
farmPanel.BackgroundColor3 = COL_PANEL
farmPanel.BackgroundTransparency = 0.05
farmPanel.BorderSizePixel = 0
farmPanel.Visible = false
farmPanel.Parent = screenGui

do
local farmCorner = Instance.new("UICorner")
farmCorner.CornerRadius = UDim.new(0, 8)
farmCorner.Parent = farmPanel
end

do
local farmTitle = Instance.new("TextLabel")
farmTitle.Size = UDim2.new(0, 50, 1, 0)
farmTitle.Position = UDim2.new(0, 8, 0, 0)
farmTitle.BackgroundTransparency = 1
farmTitle.Text = "FARM"
farmTitle.TextColor3 = COL_ACCENT
farmTitle.Font = Enum.Font.GothamBold
farmTitle.TextSize = 10
farmTitle.TextXAlignment = Enum.TextXAlignment.Left
farmTitle.Parent = farmPanel
end

local farmPlotsContainer = Instance.new("Frame")
farmPlotsContainer.Size = UDim2.new(1, -65, 1, 0)
farmPlotsContainer.Position = UDim2.new(0, 58, 0, 0)
farmPlotsContainer.BackgroundTransparency = 1
farmPlotsContainer.Parent = farmPanel

local farmPlotsLayout = Instance.new("UIListLayout")
farmPlotsLayout.FillDirection = Enum.FillDirection.Horizontal
farmPlotsLayout.Padding = UDim.new(0, 8)
farmPlotsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
farmPlotsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
farmPlotsLayout.Parent = farmPlotsContainer

local farmPlotLabels = {}
for i = 1, 4 do
	local plotFrame = Instance.new("Frame")
	plotFrame.Size = UDim2.new(0, 160, 0, 20)
	plotFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
	plotFrame.BorderSizePixel = 0
	plotFrame.Parent = farmPlotsContainer

	local plotCorner = Instance.new("UICorner")
	plotCorner.CornerRadius = UDim.new(0, 4)
	plotCorner.Parent = plotFrame

	local plotLbl = Instance.new("TextLabel")
	plotLbl.Size = UDim2.new(1, -8, 1, 0)
	plotLbl.Position = UDim2.new(0, 4, 0, 0)
	plotLbl.BackgroundTransparency = 1
	plotLbl.Text = "Plot " .. i .. ": Empty"
	plotLbl.TextColor3 = COL_TEXT_DIM
	plotLbl.Font = Enum.Font.Gotham
	plotLbl.TextSize = 9
	plotLbl.TextXAlignment = Enum.TextXAlignment.Left
	plotLbl.Parent = plotFrame

	farmPlotLabels[i] = { frame = plotFrame, label = plotLbl }
end

-- ================= TRUST ACTIONS PANEL (Phase 5, right side) =================
-- Trust Economy, Delegation, and Agreements. Spend trust as currency, delegate
-- tasks to NPCs, and make/break formal agreements with witnesses.
local trustActionsPanel = Instance.new("Frame")
trustActionsPanel.Name = "TrustActionsPanel"
trustActionsPanel.Size = UDim2.new(0, 200, 0, 240)
trustActionsPanel.Position = UDim2.new(1, -210, 1, -370)
trustActionsPanel.BackgroundColor3 = COL_PANEL
trustActionsPanel.BackgroundTransparency = 0.05
trustActionsPanel.BorderSizePixel = 0
trustActionsPanel.Visible = false
trustActionsPanel.Parent = screenGui

do
local taCorner = Instance.new("UICorner")
taCorner.CornerRadius = UDim.new(0, 8)
taCorner.Parent = trustActionsPanel
end

do
local taTitle = Instance.new("TextLabel")
taTitle.Size = UDim2.new(1, -10, 0, 18)
taTitle.Position = UDim2.new(0, 8, 0, 4)
taTitle.BackgroundTransparency = 1
taTitle.Text = "TRUST ACTIONS"
taTitle.TextColor3 = COL_ACCENT
taTitle.Font = Enum.Font.GothamBold
taTitle.TextSize = 11
taTitle.TextXAlignment = Enum.TextXAlignment.Left
taTitle.Parent = trustActionsPanel
end

-- State variables for target selection
local taSelectedTarget = nil
local taTrustsList = {}
local taTargetIdx = 1
local taResTypes = {"wood", "berries", "stone", "food"}
local taResIdx = 1

-- Target selector
local taTargetLbl = Instance.new("TextLabel")
taTargetLbl.Size = UDim2.new(1, -60, 0, 16)
taTargetLbl.Position = UDim2.new(0, 30, 0, 24)
taTargetLbl.BackgroundTransparency = 1
taTargetLbl.Text = "Target: None"
taTargetLbl.TextColor3 = COL_TEXT
taTargetLbl.Font = Enum.Font.Gotham
taTargetLbl.TextSize = 10
taTargetLbl.TextXAlignment = Enum.TextXAlignment.Left
taTargetLbl.Parent = trustActionsPanel

local taPrevBtn = Instance.new("TextButton")
taPrevBtn.Size = UDim2.new(0, 22, 0, 16)
taPrevBtn.Position = UDim2.new(0, 6, 0, 24)
taPrevBtn.BackgroundColor3 = COL_BTN
taPrevBtn.Text = "◀"
taPrevBtn.TextColor3 = COL_TEXT
taPrevBtn.Font = Enum.Font.GothamBold
taPrevBtn.TextSize = 10
taPrevBtn.BorderSizePixel = 0
taPrevBtn.Parent = trustActionsPanel
do
local taPrevCorner = Instance.new("UICorner")
taPrevCorner.CornerRadius = UDim.new(0, 3)
taPrevCorner.Parent = taPrevBtn
end

local taNextBtn = Instance.new("TextButton")
taNextBtn.Size = UDim2.new(0, 22, 0, 16)
taNextBtn.Position = UDim2.new(1, -28, 0, 24)
taNextBtn.BackgroundColor3 = COL_BTN
taNextBtn.Text = "▶"
taNextBtn.TextColor3 = COL_TEXT
taNextBtn.Font = Enum.Font.GothamBold
taNextBtn.TextSize = 10
taNextBtn.BorderSizePixel = 0
taNextBtn.Parent = trustActionsPanel
do
local taNextCorner = Instance.new("UICorner")
taNextCorner.CornerRadius = UDim.new(0, 3)
taNextCorner.Parent = taNextBtn
end

-- Resource type cycler (clickable)
local taResLbl = Instance.new("TextButton")
taResLbl.Size = UDim2.new(1, -10, 0, 16)
taResLbl.Position = UDim2.new(0, 8, 0, 42)
taResLbl.BackgroundTransparency = 1
taResLbl.Text = "Resource: wood  (click to change)"
taResLbl.TextColor3 = COL_TEXT_DIM
taResLbl.Font = Enum.Font.Gotham
taResLbl.TextSize = 10
taResLbl.TextXAlignment = Enum.TextXAlignment.Left
taResLbl.Parent = trustActionsPanel

-- Section label helper
local function makeSectionLabel(text, yPos)
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -10, 0, 14)
	lbl.Position = UDim2.new(0, 8, 0, yPos)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.TextColor3 = COL_ACCENT
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 9
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = trustActionsPanel
	return lbl
end

-- Action button helper
local function makeTrustBtn(text, xPos, yPos, w, color)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, w, 0, 22)
	btn.Position = UDim2.new(0, xPos, 0, yPos)
	btn.BackgroundColor3 = color or COL_BTN
	btn.Text = text
	btn.TextColor3 = COL_TEXT
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 9
	btn.BorderSizePixel = 0
	btn.Parent = trustActionsPanel
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 4)
	c.Parent = btn
	return btn
end

makeSectionLabel("Economy", 62)
local btnReqRes = makeTrustBtn("Request", 8, 78, 58, Color3.fromRGB(50, 60, 80))
local btnReqInfo = makeTrustBtn("Info", 72, 78, 58, Color3.fromRGB(50, 60, 80))
local btnReqAssist = makeTrustBtn("Assist", 136, 78, 58, Color3.fromRGB(50, 60, 80))

makeSectionLabel("Delegate", 104)
local btnDelGather = makeTrustBtn("Gather", 8, 120, 44, Color3.fromRGB(60, 70, 50))
local btnDelBuild = makeTrustBtn("Build", 56, 120, 44, Color3.fromRGB(60, 70, 50))
local btnDelScout = makeTrustBtn("Scout", 104, 120, 44, Color3.fromRGB(60, 70, 50))
local btnDelDefend = makeTrustBtn("Defend", 152, 120, 44, Color3.fromRGB(60, 70, 50))

makeSectionLabel("Agreements", 146)
local btnAgAid = makeTrustBtn("Aid", 8, 162, 58, Color3.fromRGB(70, 50, 60))
local btnAgTrade = makeTrustBtn("Trade", 72, 162, 58, Color3.fromRGB(70, 50, 60))
local btnAgGuard = makeTrustBtn("Guard", 136, 162, 58, Color3.fromRGB(70, 50, 60))
local btnAgBreak = makeTrustBtn("Break Agreement", 8, 188, 184, Color3.fromRGB(80, 40, 40))

-- Status label
local taStatusLbl = Instance.new("TextLabel")
taStatusLbl.Size = UDim2.new(1, -10, 0, 16)
taStatusLbl.Position = UDim2.new(0, 8, 0, 214)
taStatusLbl.BackgroundTransparency = 1
taStatusLbl.Text = "Ready"
taStatusLbl.TextColor3 = COL_TEXT_DIM
taStatusLbl.Font = Enum.Font.Gotham
taStatusLbl.TextSize = 9
taStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
taStatusLbl.Parent = trustActionsPanel

-- ================= PHASE 8.2: TRADE PANEL =================
tradePanel = Instance.new("Frame")
tradePanel.Name = "TradePanel"
tradePanel.Size = UDim2.new(0, 200, 0, 170)
tradePanel.Position = UDim2.new(1, -420, 1, -250)
tradePanel.BackgroundColor3 = COL_PANEL
tradePanel.BackgroundTransparency = 0.05
tradePanel.BorderSizePixel = 0
tradePanel.Visible = false
tradePanel.Parent = screenGui

do
local tradeCorner = Instance.new("UICorner")
tradeCorner.CornerRadius = UDim.new(0, 8)
tradeCorner.Parent = tradePanel
end

do
local tradeTitle = Instance.new("TextLabel")
tradeTitle.Size = UDim2.new(1, -10, 0, 18)
tradeTitle.Position = UDim2.new(0, 8, 0, 4)
tradeTitle.BackgroundTransparency = 1
tradeTitle.Text = "MARKET TRADE"
tradeTitle.TextColor3 = COL_ACCENT
tradeTitle.Font = Enum.Font.GothamBold
tradeTitle.TextSize = 11
tradeTitle.TextXAlignment = Enum.TextXAlignment.Left
tradeTitle.Parent = tradePanel
end

-- Trade option button helper
local function makeTradeBtn(text, yPos, color)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -16, 0, 24)
	btn.Position = UDim2.new(0, 8, 0, yPos)
	btn.BackgroundColor3 = color or COL_BTN
	btn.Text = text
	btn.TextColor3 = COL_TEXT
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 10
	btn.BorderSizePixel = 0
	btn.Parent = tradePanel
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 4)
	c.Parent = btn
	return btn
end

do
local btnWoodFood = makeTradeBtn("2 Wood → 1 Food", 28, Color3.fromRGB(60, 70, 40))
local btnStoneFood = makeTradeBtn("2 Stone → 1 Food", 56, Color3.fromRGB(70, 60, 40))
local btnStoneWood = makeTradeBtn("1 Stone → 1 Wood", 84, Color3.fromRGB(60, 50, 50))
local btnFoodWood = makeTradeBtn("2 Food → 1 Wood", 112, Color3.fromRGB(50, 60, 50))

btnWoodFood.MouseButton1Click:Connect(function() playerActionEvent:FireServer("playerAction", "trade", "wood", "food") end)
btnStoneFood.MouseButton1Click:Connect(function() playerActionEvent:FireServer("playerAction", "trade", "stone", "food") end)
btnStoneWood.MouseButton1Click:Connect(function() playerActionEvent:FireServer("playerAction", "trade", "stone", "wood") end)
btnFoodWood.MouseButton1Click:Connect(function() playerActionEvent:FireServer("playerAction", "trade", "food", "wood") end)
end

local tradeStatusLbl = Instance.new("TextLabel")
tradeStatusLbl.Size = UDim2.new(1, -10, 0, 16)
tradeStatusLbl.Position = UDim2.new(0, 8, 0, 144)
tradeStatusLbl.BackgroundTransparency = 1
tradeStatusLbl.Text = "Market not built"
tradeStatusLbl.TextColor3 = COL_TEXT_DIM
tradeStatusLbl.Font = Enum.Font.Gotham
tradeStatusLbl.TextSize = 9
tradeStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
tradeStatusLbl.Parent = tradePanel

-- ================= PHASE 8.3: CONFLICT PANEL =================
local conflictPanel = Instance.new("Frame")
conflictPanel.Name = "ConflictPanel"
conflictPanel.Size = UDim2.new(0, 200, 0, 120)
conflictPanel.Position = UDim2.new(1, -420, 1, -430)
conflictPanel.BackgroundColor3 = COL_PANEL
conflictPanel.BackgroundTransparency = 0.05
conflictPanel.BorderSizePixel = 0
conflictPanel.Visible = true
conflictPanel.Parent = screenGui

do
local conflictCorner = Instance.new("UICorner")
conflictCorner.CornerRadius = UDim.new(0, 8)
conflictCorner.Parent = conflictPanel
end

do
local conflictTitle = Instance.new("TextLabel")
conflictTitle.Size = UDim2.new(1, -10, 0, 18)
conflictTitle.Position = UDim2.new(0, 8, 0, 4)
conflictTitle.BackgroundTransparency = 1
conflictTitle.Text = "CONFLICT"
conflictTitle.TextColor3 = COL_ACCENT
conflictTitle.Font = Enum.Font.GothamBold
conflictTitle.TextSize = 11
conflictTitle.TextXAlignment = Enum.TextXAlignment.Left
conflictTitle.Parent = conflictPanel
end

local conflictGuardLbl = Instance.new("TextLabel")
conflictGuardLbl.Size = UDim2.new(1, -16, 0, 16)
conflictGuardLbl.Position = UDim2.new(0, 8, 0, 24)
conflictGuardLbl.BackgroundTransparency = 1
conflictGuardLbl.Text = "Guard: Inactive"
conflictGuardLbl.TextColor3 = COL_TEXT_DIM
conflictGuardLbl.Font = Enum.Font.Gotham
conflictGuardLbl.TextSize = 10
conflictGuardLbl.TextXAlignment = Enum.TextXAlignment.Left
conflictGuardLbl.Parent = conflictPanel

local conflictCooldownLbl = Instance.new("TextLabel")
conflictCooldownLbl.Size = UDim2.new(1, -16, 0, 16)
conflictCooldownLbl.Position = UDim2.new(0, 8, 0, 42)
conflictCooldownLbl.BackgroundTransparency = 1
conflictCooldownLbl.Text = "Guard ready"
conflictCooldownLbl.TextColor3 = Color3.fromRGB(100, 220, 160)
conflictCooldownLbl.Font = Enum.Font.Gotham
conflictCooldownLbl.TextSize = 10
conflictCooldownLbl.TextXAlignment = Enum.TextXAlignment.Left
conflictCooldownLbl.Parent = conflictPanel

local conflictWatchtowerLbl = Instance.new("TextLabel")
conflictWatchtowerLbl.Size = UDim2.new(1, -16, 0, 16)
conflictWatchtowerLbl.Position = UDim2.new(0, 8, 0, 60)
conflictWatchtowerLbl.BackgroundTransparency = 1
conflictWatchtowerLbl.Text = "Watchtower: Not built"
conflictWatchtowerLbl.TextColor3 = COL_TEXT_DIM
conflictWatchtowerLbl.Font = Enum.Font.Gotham
conflictWatchtowerLbl.TextSize = 10
conflictWatchtowerLbl.TextXAlignment = Enum.TextXAlignment.Left
conflictWatchtowerLbl.Parent = conflictPanel

local conflictRaidLbl = Instance.new("TextLabel")
conflictRaidLbl.Size = UDim2.new(1, -16, 0, 16)
conflictRaidLbl.Position = UDim2.new(0, 8, 0, 78)
conflictRaidLbl.BackgroundTransparency = 1
conflictRaidLbl.Text = "No raids yet"
conflictRaidLbl.TextColor3 = COL_TEXT_DIM
conflictRaidLbl.Font = Enum.Font.Gotham
conflictRaidLbl.TextSize = 10
conflictRaidLbl.TextXAlignment = Enum.TextXAlignment.Left
conflictRaidLbl.Parent = conflictPanel

local conflictThreatLbl = Instance.new("TextLabel")
conflictThreatLbl.Size = UDim2.new(1, -16, 0, 16)
conflictThreatLbl.Position = UDim2.new(0, 8, 0, 96)
conflictThreatLbl.BackgroundTransparency = 1
conflictThreatLbl.Text = "Threat: Low"
conflictThreatLbl.TextColor3 = Color3.fromRGB(100, 220, 160)
conflictThreatLbl.Font = Enum.Font.Gotham
conflictThreatLbl.TextSize = 10
conflictThreatLbl.TextXAlignment = Enum.TextXAlignment.Left
conflictThreatLbl.Parent = conflictPanel

-- Track last raid info for display
local lastRaidInfo = nil

-- ================= PHASE 8.4: RITUAL PANEL =================
local ritualPanel = Instance.new("Frame")
ritualPanel.Name = "RitualPanel"
ritualPanel.Size = UDim2.new(0, 200, 0, 160)
ritualPanel.Position = UDim2.new(1, -630, 1, -430)
ritualPanel.BackgroundColor3 = COL_PANEL
ritualPanel.BackgroundTransparency = 0.05
ritualPanel.BorderSizePixel = 0
ritualPanel.Visible = false
ritualPanel.Parent = screenGui
do
local ritualPanelCorner = Instance.new("UICorner")
ritualPanelCorner.CornerRadius = UDim.new(0, 8)
ritualPanelCorner.Parent = ritualPanel
end

do
local ritualTitle = Instance.new("TextLabel")
ritualTitle.Size = UDim2.new(1, -10, 0, 18)
ritualTitle.Position = UDim2.new(0, 8, 0, 4)
ritualTitle.BackgroundTransparency = 1
ritualTitle.Text = "RITUALS"
ritualTitle.TextColor3 = COL_ACCENT
ritualTitle.Font = Enum.Font.GothamBold
ritualTitle.TextSize = 11
ritualTitle.TextXAlignment = Enum.TextXAlignment.Left
ritualTitle.Parent = ritualPanel
end

local ritualShrineLbl = Instance.new("TextLabel")
ritualShrineLbl.Size = UDim2.new(1, -16, 0, 16)
ritualShrineLbl.Position = UDim2.new(0, 8, 0, 24)
ritualShrineLbl.BackgroundTransparency = 1
ritualShrineLbl.Text = "Shrine: Not built"
ritualShrineLbl.TextColor3 = COL_TEXT_DIM
ritualShrineLbl.Font = Enum.Font.Gotham
ritualShrineLbl.TextSize = 10
ritualShrineLbl.TextXAlignment = Enum.TextXAlignment.Left
ritualShrineLbl.Parent = ritualPanel

local ritualCooldownLbl = Instance.new("TextLabel")
ritualCooldownLbl.Size = UDim2.new(1, -16, 0, 16)
ritualCooldownLbl.Position = UDim2.new(0, 8, 0, 42)
ritualCooldownLbl.BackgroundTransparency = 1
ritualCooldownLbl.Text = "Ritual ready"
ritualCooldownLbl.TextColor3 = Color3.fromRGB(100, 220, 160)
ritualCooldownLbl.Font = Enum.Font.Gotham
ritualCooldownLbl.TextSize = 10
ritualCooldownLbl.TextXAlignment = Enum.TextXAlignment.Left
ritualCooldownLbl.Parent = ritualPanel

local ritualProtectLbl = Instance.new("TextLabel")
ritualProtectLbl.Size = UDim2.new(1, -16, 0, 16)
ritualProtectLbl.Position = UDim2.new(0, 8, 0, 60)
ritualProtectLbl.BackgroundTransparency = 1
ritualProtectLbl.Text = "Protection: Inactive"
ritualProtectLbl.TextColor3 = COL_TEXT_DIM
ritualProtectLbl.Font = Enum.Font.Gotham
ritualProtectLbl.TextSize = 10
ritualProtectLbl.TextXAlignment = Enum.TextXAlignment.Left
ritualProtectLbl.Parent = ritualPanel

-- Ritual type buttons
local ritualTypes = {"blessing", "harvest", "protection", "unity"}
local ritualBtns = {}
for idx, rtype in ipairs(ritualTypes) do
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -16, 0, 18)
	btn.Position = UDim2.new(0, 8, 0, 78 + (idx - 1) * 20)
	btn.BackgroundColor3 = Color3.fromRGB(60, 55, 70)
	btn.Text = string.upper(string.sub(rtype, 1, 1)) .. string.sub(rtype, 2)
	btn.TextColor3 = COL_TEXT
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 10
	btn.BorderSizePixel = 0
	btn.Parent = ritualPanel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = btn
	btn.MouseButton1Click:Connect(function()
		playerActionEvent:FireServer("playerAction", "ritual", rtype)
	end)
	ritualBtns[rtype] = btn
end

ritualBtn.MouseButton1Click:Connect(function()
	ritualPanel.Visible = not ritualPanel.Visible
end)

-- Target selection logic
local function updateTargetDisplay()
	if #taTrustsList == 0 then
		taSelectedTarget = nil
		taTargetLbl.Text = "Target: None"
		return
	end
	if taTargetIdx > #taTrustsList then taTargetIdx = 1 end
	if taTargetIdx < 1 then taTargetIdx = #taTrustsList end
	taSelectedTarget = taTrustsList[taTargetIdx].targetKey or taTrustsList[taTargetIdx].name
	taTargetLbl.Text = "Target: " .. taTrustsList[taTargetIdx].name
end

taPrevBtn.MouseButton1Click:Connect(function()
	taTargetIdx -= 1
	updateTargetDisplay()
end)
taNextBtn.MouseButton1Click:Connect(function()
	taTargetIdx += 1
	updateTargetDisplay()
end)
taResLbl.MouseButton1Click:Connect(function()
	taResIdx = taResIdx % #taResTypes + 1
	taResLbl.Text = "Resource: " .. taResTypes[taResIdx] .. "  (click to change)"
end)

-- Fire trust action with selected target
local function fireTrustAction(actionType, ...)
	if not taSelectedTarget then
		showToast("Select a target first", Color3.fromRGB(220, 160, 80))
		return
	end
	playerActionEvent:FireServer("playerAction", actionType, taSelectedTarget, ...)
end

btnReqRes.MouseButton1Click:Connect(function() fireTrustAction("requestResource", taResTypes[taResIdx]) end)
btnReqInfo.MouseButton1Click:Connect(function() fireTrustAction("requestInfo") end)
btnReqAssist.MouseButton1Click:Connect(function() fireTrustAction("requestAssist") end)
btnDelGather.MouseButton1Click:Connect(function() fireTrustAction("delegateTask", "gather") end)
btnDelBuild.MouseButton1Click:Connect(function() fireTrustAction("delegateTask", "build") end)
btnDelScout.MouseButton1Click:Connect(function() fireTrustAction("delegateTask", "scout") end)
btnDelDefend.MouseButton1Click:Connect(function() fireTrustAction("delegateTask", "defend") end)
btnAgAid.MouseButton1Click:Connect(function() fireTrustAction("makeAgreement", "mutualAid") end)
btnAgTrade.MouseButton1Click:Connect(function() fireTrustAction("makeAgreement", "tradePact") end)
btnAgGuard.MouseButton1Click:Connect(function() fireTrustAction("makeAgreement", "protection") end)
btnAgBreak.MouseButton1Click:Connect(function() fireTrustAction("breakAgreement") end)

-- ================= ASHAVAN PROGRESSION PANEL (Phase 6) =================
local progPanel = Instance.new("Frame")
progPanel.Name = "ProgressionPanel"
progPanel.Size = UDim2.new(0, 200, 0, 150)
progPanel.Position = UDim2.new(0, 10, 0, 748)
progPanel.BackgroundColor3 = COL_PANEL
progPanel.BackgroundTransparency = 0.05
progPanel.BorderSizePixel = 0
progPanel.Visible = false
progPanel.Parent = screenGui
do
local progCorner = Instance.new("UICorner")
progCorner.CornerRadius = UDim.new(0, 8)
progCorner.Parent = progPanel
local progTitle = Instance.new("TextLabel")
progTitle.Size = UDim2.new(0, 120, 0, 18)
progTitle.Position = UDim2.new(0, 8, 0, 4)
progTitle.BackgroundTransparency = 1
progTitle.Text = "ASHAVAN PATH"
progTitle.TextColor3 = COL_ACCENT
progTitle.Font = Enum.Font.GothamBold
progTitle.TextSize = 11
progTitle.TextXAlignment = Enum.TextXAlignment.Left
progTitle.Parent = progPanel
end
local progRankLbl = Instance.new("TextLabel")
progRankLbl.Size = UDim2.new(0, 70, 0, 18)
progRankLbl.Position = UDim2.new(1, -8, 0, 4)
progRankLbl.BackgroundTransparency = 1
progRankLbl.Text = "Seeker"
progRankLbl.TextColor3 = COL_TEXT_DIM
progRankLbl.Font = Enum.Font.GothamBold
progRankLbl.TextSize = 10
progRankLbl.TextXAlignment = Enum.TextXAlignment.Right
progRankLbl.Parent = progPanel
local progThoughtsLbl = Instance.new("TextLabel")
progThoughtsLbl.Size = UDim2.new(1, -16, 0, 14)
progThoughtsLbl.Position = UDim2.new(0, 8, 0, 24)
progThoughtsLbl.BackgroundTransparency = 1
progThoughtsLbl.Text = "Thoughts: 0"
progThoughtsLbl.TextColor3 = COL_TEXT
progThoughtsLbl.Font = Enum.Font.Gotham
progThoughtsLbl.TextSize = 10
progThoughtsLbl.TextXAlignment = Enum.TextXAlignment.Left
progThoughtsLbl.Parent = progPanel
local progWordsLbl = Instance.new("TextLabel")
progWordsLbl.Size = UDim2.new(1, -16, 0, 14)
progWordsLbl.Position = UDim2.new(0, 8, 0, 38)
progWordsLbl.BackgroundTransparency = 1
progWordsLbl.Text = "Words: 0"
progWordsLbl.TextColor3 = COL_TEXT
progWordsLbl.Font = Enum.Font.Gotham
progWordsLbl.TextSize = 10
progWordsLbl.TextXAlignment = Enum.TextXAlignment.Left
progWordsLbl.Parent = progPanel
local progDeedsLbl = Instance.new("TextLabel")
progDeedsLbl.Size = UDim2.new(1, -16, 0, 14)
progDeedsLbl.Position = UDim2.new(0, 8, 0, 52)
progDeedsLbl.BackgroundTransparency = 1
progDeedsLbl.Text = "Deeds: 0"
progDeedsLbl.TextColor3 = COL_TEXT
progDeedsLbl.Font = Enum.Font.Gotham
progDeedsLbl.TextSize = 10
progDeedsLbl.TextXAlignment = Enum.TextXAlignment.Left
progDeedsLbl.Parent = progPanel
local progTotalLbl = Instance.new("TextLabel")
progTotalLbl.Size = UDim2.new(1, -16, 0, 14)
progTotalLbl.Position = UDim2.new(0, 8, 0, 68)
progTotalLbl.BackgroundTransparency = 1
progTotalLbl.Text = "Total: 0"
progTotalLbl.TextColor3 = COL_ACCENT
progTotalLbl.Font = Enum.Font.GothamBold
progTotalLbl.TextSize = 10
progTotalLbl.TextXAlignment = Enum.TextXAlignment.Left
progTotalLbl.Parent = progPanel
local progCooldownLbl = Instance.new("TextLabel")
progCooldownLbl.Size = UDim2.new(1, -16, 0, 14)
progCooldownLbl.Position = UDim2.new(0, 8, 0, 84)
progCooldownLbl.BackgroundTransparency = 1
progCooldownLbl.Text = ""
progCooldownLbl.TextColor3 = COL_TEXT_DIM
progCooldownLbl.Font = Enum.Font.Gotham
progCooldownLbl.TextSize = 9
progCooldownLbl.TextXAlignment = Enum.TextXAlignment.Left
progCooldownLbl.Parent = progPanel
-- Threefold Path action buttons
local function makeProgBtn(text, xPos, yPos, w, actionType)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, w, 0, 22)
	btn.Position = UDim2.new(0, xPos, 0, yPos)
	btn.BackgroundColor3 = COL_BTN
	btn.Text = text
	btn.TextColor3 = COL_TEXT
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 9
	btn.BorderSizePixel = 0
	btn.Parent = progPanel
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 4)
	c.Parent = btn
	btn.MouseButton1Click:Connect(function()
		playerActionEvent:FireServer("playerAction", actionType)
	end)
	return btn
end
makeProgBtn("Contemplate", 8, 102, 92, "contemplate")
makeProgBtn("Teach", 104, 102, 88, "teach")
makeProgBtn("Mediate", 8, 126, 92, "mediate")
makeProgBtn("Share Food", 104, 126, 88, "shareFood")

-- ================= MODE TOGGLE (top-right) =================
local modeBtn = Instance.new("TextButton")
modeBtn.Name = "ModeToggle"
modeBtn.Size = UDim2.fromOffset(195, 34)
modeBtn.AnchorPoint=Vector2.new(0.5,0)
modeBtn.Position = UDim2.new(0.75,0,0,8)
modeBtn.BackgroundColor3 = COL_BTN
modeBtn.Text = "Player | Simulate [F]"
modeBtn.TextColor3 = COL_TEXT
modeBtn.Font = Enum.Font.GothamBold
modeBtn.TextSize = 14
modeBtn.BorderSizePixel = 0
do
 local modeGui=Instance.new("ScreenGui"); modeGui.Name="HeelKawnModeSwitch"; modeGui.ResetOnSpawn=false; modeGui.DisplayOrder=12; modeGui.Parent=screenGui.Parent
 modeBtn.Parent=modeGui
end

do
local modeCorner = Instance.new("UICorner")
modeCorner.CornerRadius = UDim.new(0, 8)
modeCorner.Parent = modeBtn
end

modeBtn.MouseButton1Click:Connect(function()
	playerActionEvent:FireServer("toggleMode")
end)

-- Detached observation is optional and cannot block the core HUD.
task.defer(function()
 local modeGui=modeBtn.Parent
 local group=Instance.new("Frame"); group.Name="ModeControls"; group.Size=UDim2.fromOffset(195,70); group.AnchorPoint=Vector2.new(0,1); group.Position=UDim2.new(0,16,1,-218); group.BackgroundTransparency=1; group.Visible=false; group.Parent=modeGui
 modeBtn.Parent=group; modeBtn.AnchorPoint=Vector2.zero; modeBtn.Position=UDim2.fromOffset(0,0)
 local fly=Instance.new("TextButton"); fly.Name="DetachedObserver"; fly.Position=UDim2.fromOffset(0,38); fly.Size=UDim2.fromOffset(195,30); fly.Text="Free observer [V]"; fly.Font=Enum.Font.GothamBold; fly.TextSize=13; fly.BackgroundColor3=COL_BTN_OBSERVER; fly.TextColor3=COL_TEXT; fly.BorderSizePixel=0; fly.Parent=group
 local detail=Instance.new("Frame"); detail.Name="LiveInspector"; detail.AnchorPoint=Vector2.new(1,1); detail.Position=UDim2.new(1,-12,1,-96); detail.Size=UDim2.new(0,310,0.53,0); detail.BackgroundColor3=COL_BG; detail.BackgroundTransparency=0.08; detail.Visible=false; detail.Parent=modeGui
 local constraint=Instance.new("UISizeConstraint"); constraint.MaxSize=Vector2.new(310,420); constraint.MinSize=Vector2.new(230,165); constraint.Parent=detail
 local title=Instance.new("TextLabel"); title.Size=UDim2.new(1,-36,0,44); title.Position=UDim2.fromOffset(8,0); title.TextWrapped=true; title.TextSize=14; title.Font=Enum.Font.GothamBold; title.TextColor3=COL_ACCENT; title.BackgroundTransparency=1; title.TextXAlignment=Enum.TextXAlignment.Left; title.Text="World inspection"; title.Parent=detail
 local close=Instance.new("TextButton"); close.Size=UDim2.fromOffset(28,28); close.Position=UDim2.new(1,-30,0,4); close.BackgroundColor3=COL_BTN; close.TextColor3=COL_TEXT; close.Text="X"; close.Parent=detail
 local scroll=Instance.new("ScrollingFrame"); scroll.Size=UDim2.new(1,-12,1,-73); scroll.Position=UDim2.fromOffset(6,44); scroll.BackgroundTransparency=1; scroll.BorderSizePixel=0; scroll.ScrollBarThickness=5; scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y; scroll.CanvasSize=UDim2.new(); scroll.Parent=detail
 local body=Instance.new("TextLabel"); body.Size=UDim2.new(1,-10,0,0); body.AutomaticSize=Enum.AutomaticSize.Y; body.BackgroundTransparency=1; body.TextColor3=COL_TEXT; body.Font=Enum.Font.Gotham; body.TextSize=13; body.TextWrapped=true; body.TextXAlignment=Enum.TextXAlignment.Left; body.TextYAlignment=Enum.TextYAlignment.Top; body.Parent=scroll
 local stamp=Instance.new("TextLabel"); stamp.Position=UDim2.new(0,8,1,-25); stamp.Size=UDim2.new(1,-16,0,22); stamp.BackgroundTransparency=1; stamp.TextColor3=COL_TEXT_DIM; stamp.TextSize=11; stamp.TextXAlignment=Enum.TextXAlignment.Left; stamp.Text="Select an object"; stamp.Parent=detail
 local selection=nil; local lastRequest=0
 local historyTarget,historyKey
 local links=Instance.new("Frame")
 links.Parent=detail;links.BackgroundTransparency=1;links.Visible=false
 links.Size=UDim2.fromOffset(144,24);links.Position=UDim2.new(1,-150,1,-27)
 for index,name in ipairs({"Events","Decisions"}) do
  local link=Instance.new("TextButton")
  link.Text=name;link.Font=Enum.Font.GothamBold;link.TextSize=11
  link.Size=UDim2.fromOffset(70,23);link.Position=UDim2.fromOffset(73*(index-1),0)
  link.TextColor3=COL_TEXT;link.BackgroundColor3=COL_BTN;link.Parent=links
  link.Activated:Connect(function()
   if not selection or selection~=historyTarget or not historyKey then return end
   local chronicle=screenGui.Parent:FindFirstChild("HeelKawnChronicle")
   local open=chronicle and chronicle:FindFirstChild("InspectHistory")
   if open then open:Fire(historyKey,index==2) end
  end)
 end
 stamp:GetPropertyChangedSignal("Text"):Connect(function()
  if not selection or selection~=historyTarget then links.Visible=false end
 end)
 local showDecision=false; local decisionBubble=nil
  local thoughtToggle=Instance.new("TextButton"); thoughtToggle.Size=UDim2.fromOffset(195,27); thoughtToggle.Position=UDim2.fromOffset(0,-30); thoughtToggle.BackgroundColor3=COL_BTN_OBSERVER; thoughtToggle.TextColor3=COL_TEXT; thoughtToggle.TextSize=12; thoughtToggle.Text="Thought bubbles: off"; thoughtToggle.Parent=group
  local function clearDecisionBubble() if decisionBubble then decisionBubble:Destroy(); decisionBubble=nil end end
  thoughtToggle.Activated:Connect(function() showDecision=not showDecision; thoughtToggle.Text=showDecision and "Thought bubbles: on" or "Thought bubbles: off"; if not showDecision then clearDecisionBubble() end end)
 local function displayDecision(data)
  if not showDecision or player:GetAttribute("HeelKawnObserverMode")~=true or type(data.decision)~="table" or typeof(data.decisionModel)~="Instance" then clearDecisionBubble();return end
  local head=data.decisionModel:FindFirstChild("Head"); if not head or not head:IsA("BasePart") then clearDecisionBubble();return end
  if not decisionBubble or decisionBubble.Adornee~=head then
    clearDecisionBubble(); local bubble=Instance.new("BillboardGui"); bubble.Name="ObservedDecision"; bubble.Adornee=head; bubble.Size=UDim2.fromOffset(270,110); bubble.StudsOffset=Vector3.new(0,5.5,0); bubble.MaxDistance=90; bubble.AlwaysOnTop=true; bubble.Parent=player.PlayerGui
   local label=Instance.new("TextLabel");label.Name="Decision";label.Size=UDim2.fromScale(1,1);label.BackgroundColor3=COL_BG;label.BackgroundTransparency=.12;label.TextColor3=COL_TEXT;label.TextSize=13;label.TextWrapped=true;label.Parent=bubble;decisionBubble=bubble
  end
  decisionBubble.Decision.Text="Last decision · tick "..tostring(data.decision.tick).."\n"..tostring(data.decision.selected).." — "..tostring(data.decision.reason)
  local aim=data.decision.intention
  if type(aim)=="table" then
   local extra=""
   if type(aim.goal)=="string" and aim.goal~="" then extra=extra.."\nLast model goal: "..aim.goal end
   if type(aim.prediction)=="string" and aim.prediction~="" then extra=extra.." — expecting "..aim.prediction end
   if extra~="" then decisionBubble.Decision.Text=decisionBubble.Decision.Text..extra end
  end
 end

 local function requestInspection()
  if selection and selection.Parent then lastRequest=os.clock(); playerActionEvent:FireServer("inspectObject",selection) end
 end
 close.Activated:Connect(function() selection=nil; scroll.CanvasPosition=Vector2.zero; detail.Visible=false; clearDecisionBubble() end)
 civDataEvent.OnClientEvent:Connect(function(data)
  if type(data)=="table" and data.type=="inspectObject" and data.target==selection and detail.Visible then
   if scroll:GetAttribute("InspectionTargetChanged") then scroll.CanvasPosition=Vector2.zero; scroll:SetAttribute("InspectionTargetChanged",false) end
   historyTarget=selection;historyKey=data.identity
   links.Visible=type(historyKey)=="string" and #historyKey>0 and #historyKey<=79
   title.Text=tostring(data.title); body.Text=tostring(data.text); stamp.Text="Tick "..tostring(data.tick); displayDecision(data)
  end
 end)
 local free,simulating,pending=false,false,false
 local yaw,pitch=0,0; local pos=Vector3.zero; local look=false; local controls
 local CAS=game:GetService("ContextActionService")
 local function syncControls()
  if simulating then
   CAS:BindActionAtPriority("HeelKawnSimMove",function() return Enum.ContextActionResult.Sink end,false,Enum.ContextActionPriority.High.Value+50,Enum.KeyCode.W,Enum.KeyCode.A,Enum.KeyCode.S,Enum.KeyCode.D,Enum.KeyCode.Up,Enum.KeyCode.Down,Enum.KeyCode.Left,Enum.KeyCode.Right,Enum.KeyCode.Space,Enum.KeyCode.Thumbstick1)
  else CAS:UnbindAction("HeelKawnSimMove") end
  if controls then pcall(function() if simulating then controls:Disable() else controls:Enable() end end) end
 end
 -- PlayerModule may be absent or change API. Never wait for it on the HUD thread.
 task.spawn(function()
  local scripts=player:FindFirstChild("PlayerScripts")
  local module=scripts and scripts:FindFirstChild("PlayerModule")
  if module then
   pcall(function() local pm=require(module); if type(pm)=="table" and type(pm.GetControls)=="function" then controls=pm:GetControls() end end)
   if controls and simulating then syncControls() end
  end
 end)
 local watchingAssembly=false
 local veilFollow=nil
 local veilLatest=nil
 local function exit()
  watchingAssembly=false;veilFollow=nil
  playerActionEvent:FireServer("observerStream")
  clearDecisionBubble(); free=false; screenGui:SetAttribute("FreeObserverActive",false); look=false; pending=false; selection=nil; detail.Visible=false; fly.Text="Free observer [V]"; UserInputService.MouseBehavior=Enum.MouseBehavior.Default
  local cam=workspace.CurrentCamera; if cam then cam.CameraType=Enum.CameraType.Custom; local hum=player.Character and player.Character:FindFirstChildOfClass("Humanoid"); if hum then cam.CameraSubject=hum end end
 end
 local function enter()
  if not simulating then return end
  local cam=workspace.CurrentCamera; if not cam then return end
  pos=cam.CFrame.Position; local p,y=cam.CFrame:ToOrientation(); pitch,yaw=p,y; free=true; screenGui:SetAttribute("FreeObserverActive",true); pending=false; cam.CameraType=Enum.CameraType.Scriptable; fly.Text="Follow character [V]"; selection=nil; title.Text="World inspection"; body.Text="WASD fly | Q/E down/up\nRight mouse: look | Shift: fast\nClick an inhabitant, building or resource to pin its live information."; stamp.Text="Select an object"; detail.Visible=true
 end
 local eventFocus=Instance.new("BindableEvent"); eventFocus.Name="HeelKawnChronicleFocus"; eventFocus.Parent=player:WaitForChild("PlayerGui")
 eventFocus.Event:Connect(function(target,place,underground,traveller)
  if not simulating or typeof(target)~="Vector3" then return end
  if not free then enter() end
  if not free then return end
  watchingAssembly=traveller==true
  veilFollow=type(traveller)=="number" and traveller or nil
  veilLatest=target
  if type(place)=="string" then
   local delta=underground=="chamber" and Vector3.new(9,8,12) or underground and Vector3.new(0,3,-6) or Vector3.new(0,27,34)
   local shot=CFrame.lookAt(target+delta,target)
   pos=shot.Position;pitch,yaw=shot:ToOrientation()
   selection=nil;clearDecisionBubble();title.Text=place
   body.Text="WASD to move    •    Q / E to change height. Hold the right mouse button to look around."
   stamp.Text="Observer camera";detail.Visible=true
   playerActionEvent:FireServer("observerStream",pos)
   return
  end
  local cf=CFrame.lookAt(target+Vector3.new(0,18,24),target)
  pos=cf.Position; pitch,yaw=cf:ToOrientation(); selection=nil; clearDecisionBubble(); title.Text="Historical location"; body.Text="Recorded event location, not the current position of its participants."; stamp.Text="Chronicle focus"; detail.Visible=true
 end)
 local function toggle()
  if pending then return end
  if free then exit() elseif simulating then enter() else
   pending=true; playerActionEvent:FireServer("setControlMode","observer")
   task.delay(5,function() if pending then pending=false; title.Text="Simulation not ready"; body.Text="Try again when the world is running."; detail.Visible=true end end)
  end
 end
 -- Read-only World Overview, available during authorized simulation/observation.
 local worldPanel=Instance.new("Frame"); worldPanel.Name="WorldOverview"; worldPanel.Size=UDim2.new(0.88,0,0.76,0); worldPanel.AnchorPoint=Vector2.new(0.5,0.5); worldPanel.Position=UDim2.fromScale(0.5,0.5); worldPanel.BackgroundColor3=COL_BG; worldPanel.Visible=false; worldPanel.ZIndex=15; worldPanel.Parent=screenGui
 local limit=Instance.new("UISizeConstraint"); limit.MaxSize=Vector2.new(780,650); limit.MinSize=Vector2.new(280,230); limit.Parent=worldPanel
 local function button(parent,text,x,y)
  local b=Instance.new("TextButton"); b.Text=text; b.Font=Enum.Font.GothamBold; b.TextSize=13; b.TextColor3=COL_TEXT; b.BackgroundColor3=COL_BTN; b.BorderSizePixel=0; b.Position=x; b.Size=y; b.ZIndex=16; b.Parent=parent; return b
 end
 group.Size=UDim2.fromOffset(195,104)
 local UIS=game:GetService("UserInputService")
 local tipPanel=Instance.new("Frame"); tipPanel.BackgroundColor3=Color3.fromRGB(14,24,28); tipPanel.BorderSizePixel=0; tipPanel.Size=UDim2.fromOffset(250,54); tipPanel.AutomaticSize=Enum.AutomaticSize.Y; tipPanel.Visible=false; tipPanel.Active=false; tipPanel.ZIndex=95; tipPanel.Parent=screenGui
 local tipCorner=Instance.new("UICorner"); tipCorner.CornerRadius=UDim.new(0,7); tipCorner.Parent=tipPanel
 local tipStroke=Instance.new("UIStroke"); tipStroke.Thickness=1; tipStroke.Color=COL_ACCENT; tipStroke.Transparency=0.4; tipStroke.Parent=tipPanel
 local tipPad=Instance.new("UIPadding"); tipPad.PaddingLeft=UDim.new(0,8); tipPad.PaddingRight=UDim.new(0,8); tipPad.PaddingTop=UDim.new(0,6); tipPad.PaddingBottom=UDim.new(0,6); tipPad.Parent=tipPanel
 local tipLayout=Instance.new("UIListLayout"); tipLayout.Padding=UDim.new(0,2); tipLayout.SortOrder=Enum.SortOrder.LayoutOrder; tipLayout.Parent=tipPanel
 local tipHead=Instance.new("TextLabel"); tipHead.BackgroundTransparency=1; tipHead.Size=UDim2.new(1,0,0,16); tipHead.AutomaticSize=Enum.AutomaticSize.Y; tipHead.Font=Enum.Font.GothamBold; tipHead.TextSize=12; tipHead.TextColor3=COL_ACCENT; tipHead.TextXAlignment=Enum.TextXAlignment.Left; tipHead.TextWrapped=true; tipHead.ZIndex=96; tipHead.LayoutOrder=1; tipHead.Parent=tipPanel
 local tipDesc=Instance.new("TextLabel"); tipDesc.BackgroundTransparency=1; tipDesc.Size=UDim2.new(1,0,0,14); tipDesc.AutomaticSize=Enum.AutomaticSize.Y; tipDesc.Font=Enum.Font.Gotham; tipDesc.TextSize=11; tipDesc.TextColor3=COL_TEXT; tipDesc.TextXAlignment=Enum.TextXAlignment.Left; tipDesc.TextWrapped=true; tipDesc.ZIndex=96; tipDesc.LayoutOrder=2; tipDesc.Parent=tipPanel
 local tipOwner=nil
 local function placeOverviewTip()
  if not tipOwner or not tipPanel.Visible then return end
  local m=UIS:GetMouseLocation()
  local v=screenGui.AbsoluteSize
  local w=math.max(200,tipPanel.AbsoluteSize.X)
  local h=math.max(40,tipPanel.AbsoluteSize.Y)
  tipPanel.Position=UDim2.fromOffset(math.clamp(m.X+12,6,math.max(6,v.X-w-6)),math.clamp(m.Y+14,6,math.max(6,v.Y-h-6)))
 end
 local function addOverviewTip(el,title,body)
  el.MouseEnter:Connect(function() tipOwner=el; tipHead.Text=title; tipDesc.Text=body; tipPanel.Visible=true; placeOverviewTip() end)
  el.MouseMoved:Connect(function() if tipOwner==el then placeOverviewTip() end end)
  el.MouseLeave:Connect(function() if tipOwner==el then tipOwner=nil; tipPanel.Visible=false end end)
 end
 local worldToggle=button(group,"World overview",UDim2.fromOffset(0,72),UDim2.fromOffset(195,30)); worldToggle.Name="WorldOverviewToggle"; worldToggle.Visible=false
 addOverviewTip(worldToggle,"World Overview","Browse World Tree landmarks, settlements, groups, residents, history, and wildlife.")
 local header=Instance.new("TextLabel"); header.BackgroundTransparency=1; header.Text="WORLD OVERVIEW"; header.Font=Enum.Font.GothamBold; header.TextColor3=COL_ACCENT; header.TextSize=16; header.Position=UDim2.fromOffset(12,0); header.Size=UDim2.new(1,-50,0,34); header.TextXAlignment=Enum.TextXAlignment.Left; header.ZIndex=16; header.Parent=worldPanel
 local closer=button(worldPanel,"X",UDim2.new(1,-36,0,4),UDim2.fromOffset(30,28)); closer.Activated:Connect(function() worldPanel.Visible=false end)
 local tabs={"World","Settlements","Groups","People","History","Wildlife"}; local tab="World"; local data=nil; local tabButtons={}
 local overviewSession=0
 local function requestOverview() playerActionEvent:FireServer("worldOverview",overviewSession) end
 local search=Instance.new("TextBox"); search.PlaceholderText="Find name, job, task or group"; search.Text=""; search.ClearTextOnFocus=false; search.Font=Enum.Font.Gotham; search.TextSize=13; search.TextColor3=COL_TEXT; search.BackgroundColor3=COL_BTN; search.Position=UDim2.fromOffset(10,104); search.Size=UDim2.new(1,-20,0,27); search.ZIndex=16; search.Visible=false; search.Parent=worldPanel
 local list=Instance.new("ScrollingFrame"); list.Position=UDim2.fromOffset(10,136); list.Size=UDim2.new(1,-20,1,-146); list.BackgroundTransparency=1; list.BorderSizePixel=0; list.ScrollBarThickness=6; list.AutomaticCanvasSize=Enum.AutomaticSize.Y; list.CanvasSize=UDim2.new(); list.ZIndex=16; list.Parent=worldPanel
 local layout=Instance.new("UIListLayout"); layout.Padding=UDim.new(0,5); layout.Parent=list
 local function row(text,action)
  local b=Instance.new(action and "TextButton" or "TextLabel"); b.Text=tostring(text); b.TextWrapped=true; b.TextXAlignment=Enum.TextXAlignment.Left; b.TextYAlignment=Enum.TextYAlignment.Center; b.Font=Enum.Font.Gotham; b.TextSize=14; b.TextColor3=COL_TEXT; b.BackgroundColor3=COL_BTN; b.BackgroundTransparency=action and 0 or 0.5; b.BorderSizePixel=0; b.Size=UDim2.new(1,-8,0,44); b.AutomaticSize=Enum.AutomaticSize.Y; b.ZIndex=17; b.Parent=list
  local pad=Instance.new("UIPadding"); pad.PaddingLeft=UDim.new(0,8); pad.PaddingRight=UDim.new(0,8); pad.PaddingTop=UDim.new(0,6); pad.PaddingBottom=UDim.new(0,6); pad.Parent=b
  if action then b.Activated:Connect(action) end
 end
 local function locate(point,node)
  if typeof(point)~="Vector3" or not simulating then return end
  if not free then enter() end; if not free then return end
  pos=point+Vector3.new(0,18,25); pitch=-0.55; yaw=0; worldPanel.Visible=false
  if node and node.Parent then if selection~=node then scroll:SetAttribute("InspectionTargetChanged",true) end; selection=node; clearDecisionBubble(); detail.Visible=true; requestInspection() end
 end
 local function refresh()
  for _,child in ipairs(list:GetChildren()) do if child~=layout then child:Destroy() end end
  search.Visible=tab=="People"
  local listTop=search.Visible and 136 or 104
  list.Position=UDim2.fromOffset(10,listTop); list.Size=UDim2.new(1,-20,1,-listTop-10)
  for name,b in pairs(tabButtons) do b.BackgroundColor3=name==tab and COL_ACCENT or COL_BTN; b.TextColor3=name==tab and COL_BG or COL_TEXT end
  if not data then row("Waiting for authorized observer data..."); return end
  header.Text="WORLD OVERVIEW | tick "..tostring(data.tick)
  if tab=="World" then
   local treeBase=workspace:GetAttribute("HKWorldTreePosition")
   local treeTop=workspace:GetAttribute("HKWorldTreeSummit")
   local treeStatus=workspace:GetAttribute("HKWorldTreeStatus")
   if typeof(treeBase)=="Vector3" and typeof(treeTop)=="Vector3" then
    local avenue=workspace:GetAttribute("HKRootAvenue")
    local plaza=workspace:GetAttribute("HKRootPlaza")
    local function viewpoint(label,eye,aim)
     row(label,function()
      if not simulating then return end
      watchingAssembly=false;veilFollow=nil;selection=nil
      locate(treeBase)
      if not free then return end
      pos=eye;pitch,yaw=CFrame.lookAt(eye,aim):ToOrientation()
      title.Text=label;body.Text=tostring(treeStatus or "Landmark");stamp.Text="Observer camera"
      playerActionEvent:FireServer("observerStream",pos)
     end)
    end
    local height=treeTop.Y-treeBase.Y
    local axis=avenue or Vector3.new(.6,0,.8)
    viewpoint("World Tree  /  full crown",treeBase+axis*height*1.19+Vector3.new(-axis.Z,0,axis.X)*height*.385+Vector3.yAxis*height*.09,treeBase+Vector3.yAxis*height*.594)
    if avenue and plaza then
     local side=Vector3.new(-axis.Z,0,axis.X)
     local court=workspace:GetAttribute("HKSanctuaryCenter")
     if court then
      viewpoint("Root Sanctuary  /  fountain",court+axis*66+Vector3.yAxis*23,court+Vector3.yAxis*5)
      viewpoint("Root Sanctuary  /  market",court+axis*47+side*6+Vector3.yAxis*6,court+axis*65+side*19+Vector3.yAxis*4)
      viewpoint("Root Sanctuary  /  workshops",court+axis*48+side*57+Vector3.yAxis*7,court+axis*79+side*69+Vector3.yAxis*6)
     end
     viewpoint("Root grove  /  first steps",plaza+axis*154-side*31+Vector3.yAxis*7,plaza+axis*148+side*42+Vector3.yAxis*11)
     for level=1,6 do
      local landing=plaza+Vector3.yAxis*(treeTop.Y-plaza.Y)*(level/6)
      viewpoint(level==6 and "Heartwood  /  summit" or "Heartwood  /  floor "..level,landing+axis*123-side*35+Vector3.yAxis*9,landing+axis*152+side*19+Vector3.yAxis*7)
     end
    end
   elseif treeStatus then row("World Tree: "..tostring(treeStatus)) end
   local stages={"court","timber frame","roofed hall","roundtable"}
   for _,district in ipairs(data.assemblies or {}) do
    if (district.stage or 0)>0 then row(district.name.."  /  "..(stages[district.stage] or "assembly site"),function()
     if not simulating then return end
     watchingAssembly=false;veilFollow=nil;selection=nil
     locate(district.position)
     if not free then return end
     pos=district.position+Vector3.new(39,24,48)
     pitch,yaw=CFrame.lookAt(pos,district.position+Vector3.yAxis*9):ToOrientation()
     playerActionEvent:FireServer("observerStream",pos)
     title.Text=district.name;body.Text="Assembly court";stamp.Text="Observer camera"
    end) end
   end
   if workspace:GetAttribute("HKChartArea") then
    local function coast(z)
     if not simulating then return end
     watchingAssembly=false;veilFollow=nil;selection=nil
     locate(Vector3.new(1112,225,z+184))
     if free then
      pitch=-.49
      title.Text=z<0 and "Northern sea" or "Southern sea"
      body.Text="Outer islands stream around the camera. Fly with WASD and Q / E."
      stamp.Text="Observer camera"
      playerActionEvent:FireServer("observerStream",pos)
     end
    end
    row("View northern islands   /   snow and slate",function()coast(-12564)end)
    row("View southern islands   /   basalt and forest",function()coast(3400)end)
   end
   row(string.format("Year %s | %s | Day %s | %02d:%02d",data.year,data.season,data.day,math.floor(data.clock),math.floor(data.clock%1*60)))
   row("Living population: "..data.living.." | autonomous: "..data.autonomous.." | player-associated: "..data.playerAssociated)
   row("Births: "..data.births.." | Deaths: "..data.deaths.." | Components: "..data.components)
   row("Settlements: "..#data.settlements.." | Clans: "..#data.clans.." | Recorded work groups: "..#data.groups)
   if data.habitation then local h=data.habitation; row("Large architecture: "..h.largeCompleted.." / "..h.largePieces.." completed pieces | ground leveled: "..h.levelingCells.." cells | autonomous preparation: "..h.npcPreparation); row("Facility records: "..h.beds.." beds, "..h.workbenches.." workbenches, "..h.chests.." chests, "..h.gardens.." gardens | planted trees: "..h.woodland) end
   if data.habitation and data.habitation.observedUses then local h=data.habitation; row("Actual facility use: "..h.observedUses.." | covered: "..h.coveredUses.." | workshop: "..h.coveredWork.." | worn travel cells: "..h.paths) end
   if data.wildlife then local w=data.wildlife; row(string.format("Wildlife: %d deer · %d wolves",w.deer,w.wolves),function() tab="Wildlife"; list.CanvasPosition=Vector2.zero; refresh() end) end
   row("Commonwealth governance: not yet implemented. Legacy clan roles are separate.")
  elseif tab=="Wildlife" then
   local w=data.wildlife
   if not w then row("Wildlife records are not available yet."); return end
   if w.fault then row(w.fault) end
   row(string.format("Population  |  %d deer  ·  %d wolves\n%d juveniles  ·  %d thirsty  ·  %d hungry",w.deer,w.wolves,w.juveniles or 0,w.thirsty or 0,w.hungry or 0))
   row(string.format("Life history  |  %d births  ·  %d deaths",w.births,w.deaths))
   row(tostring(w.origin or "Current session").."\n"..(w.persistence and "World checkpoints include wildlife" or "Live session — storage unavailable or isolated"))
   row(string.format("Hunting  |  %d kills  ·  %d food recovered\n%d carcasses available  ·  %d harvested",w.hunts or 0,w.foodYield or 0,w.carcasses or 0,w.harvested or 0))
   row(string.format("Forage  |  %d tracked patches  ·  %d depleted\nPredator kills this session: %d",w.foragePatches or 0,w.depleted or 0,w.predationKills or 0))
   local function summary(values)
    local result={}; for name,count in pairs(values or {}) do result[#result+1]=name..": "..count end
    table.sort(result); return table.concat(result,"  ·  ")
   end
   row(string.format("Player activity this session: %d strikes · %d food recovered · %d observations",w.playerStrikes or 0,w.playerHarvests or 0,w.observations or 0))
   row(string.format("Materials: %d hides recovered · %d leather made · %d backpacks · %d exchanges",w.hidesRecovered or 0,w.leatherProduced or 0,w.leatherPacks or 0,w.materialBarters or 0))
   row("Player material exchanges: "..tostring(w.manualMaterialBarters or 0))
   if type(w.leatherOrders)=="table" then
    local o=w.leatherOrders
    row(string.format("Leather production orders | %d active\n%d requested · %d accepted · %d produced · %d delivered · %d cancelled",o.active or 0,o.requested or 0,o.accepted or 0,o.produced or 0,o.delivered or 0,o.cancelled or 0))
    row(string.format("Player commissions | %d requested · %d delivered · %d ended",o.manualRequested or 0,o.manualDelivered or 0,o.manualCancelled or 0))
    if (o.retained or 0)>0 then row("Undelivered goods retained by producers: "..o.retained) end
    for _,r in ipairs(o.rows or {}) do
     local stage=({requested="Awaiting response",accepted="Heading to workbench",working="Processing hide",produced="Delivering leather"})[r.stage] or "Unavailable"
     row(string.format("%s → %s\n%s | 1 leather for 2 stone · %d ticks left",r.buyer,r.producer,stage,r.remaining or 0))
    end
   end
   local behavior=summary(w.modes); if behavior~="" then row("Current behavior\n"..behavior) end
   local habitat=summary(w.habitats); if habitat~="" then row("Observed habitat\n"..habitat) end
   if w.huntProtected then row("Adult deer reserve protected — hunting paused") end
   if #(w.records or {})==0 then row("No living wildlife in the recorded population.") end
   for _,a in ipairs(w.records or {}) do
    row(string.format("%s #%d  ·  %s  ·  %s\n%s  |  %s\nEnergy %d%%  ·  Water %d%%  ·  Age %ds",a.kind,a.id,a.sex,a.age<90 and "Juvenile" or "Adult",a.mode or "Unobserved",a.habitat or "Unknown",a.energy,a.hydration,a.age),function()
     if typeof(a.position)=="Vector3" then locate(a.position,a.node) end
    end)
   end
  elseif tab=="Settlements" then
   local trade=data.tradeActivity
   if trade then
    row("CARAVAN ACTIVITY | sampled recent world actions")
    row(string.format("Personal barter: %d | Steward-approved barter: %d | Gifts: %d",trade.personal,trade.communal,trade.gifts))
    for _,e in ipairs(trade.recent) do
     local payment=e.payment~="" and string.format(" | payment %.1f %s",e.paymentAmount,e.payment) or ""
     row(string.format("Tick %s | %s | %s\n%.1f %s | site %s%s",tostring(e.tick),e.actor,e.kind,e.amount,e.resource,e.destination,payment))
    end
    if #trade.recent==0 then row("No caravan events in the sampled history yet.") end
   end
   local cooperation=data.cooperation
   if cooperation then
    row("Observed intersettlement cooperation | recent 160 world actions")
    for _,link in ipairs(cooperation.links) do
     row(string.format("%s to %s | %d communal exchanges | last tick %s",link.origin,link.destination,link.count,tostring(link.lastTick)))
    end
    if #cooperation.links==0 then row("No attributable intersettlement communal exchanges in this sample.") end
    if cooperation.unattributed>0 then row("Communal exchanges with missing settlement attribution: "..cooperation.unattributed) end
    row("Recorded exchanges indicate cooperation, not alliances or treaties.")
   end
   if #data.settlements==0 then row("No settlements recorded.") end
   if (data.unassigned or 0)>0 then row("Residents without a matching settlement record: "..data.unassigned) end
   for _,s in ipairs(data.settlements) do
    row(s.name.." | Population "..s.population.." | Locate",function() locate(s.position) end)
    row("Communal stock (not production rate): wood "..s.wood.." | stone "..s.stone.." | food "..s.food)
    local exchange=s.exchange
    if exchange then
     local needs,offers={},{}
     for _,resource in ipairs({"wood","stone","food"}) do
      local need=exchange.needs[resource] or 0; local offer=exchange.offers[resource] or 0
      if need>0 then needs[#needs+1]=string.format("%s %.1f",resource,need) end
      if offer>0 then offers[#offers+1]=string.format("%s %.1f",resource,offer) end
     end
     row("Estimated reserve gaps: "..(#needs>0 and table.concat(needs," | ") or "None").."\nAbove reserve: "..(#offers>0 and table.concat(offers," | ") or "None"))
     for _,p in ipairs(exchange.prospects) do
      row(string.format("Potential supplier: %s | %s %.1f | %.0f studs straight-line",p.name,p.resource,p.amount,p.distance))
     end
     if data.exchangeScanLimited then row("Supplier scan skipped: settlement limit exceeded.") end
     if #exchange.prospects>0 then row("Prospects only; travel, consent and exchange terms are unverified.") end
    end
    local governance=s.governance or {stewards=0,eligible=0,names={}}
    row(string.format("Recorded stewards: %d | meeting current trust threshold: %d",governance.stewards,governance.eligible))
    if #governance.names>0 then row("Stewards (sample): "..table.concat(governance.names,", ")) end
    row("Stewardship is not territorial sovereignty or a diplomatic treaty.")
    local trend=s.stockTrend
    if trend then
     row(string.format("Observed net change over %d simulation ticks: wood %+.1f | stone %+.1f | food %+.1f | population %+d",trend.ticks,trend.wood,trend.stone,trend.food,trend.population))
    else row("Stock trend: awaiting a later observation.") end
    local ages=s.ages or {}; row("Age bands: under 18: "..(ages.under18 or 0).." | 18+: "..(ages.adult or 0).." | unknown: "..(ages.unknown or 0).."\nAutonomous: "..(s.autonomous or 0).." | player-associated: "..(s.playerAssociated or 0))
    local jobs={}; for name,count in pairs(s.professions or {}) do jobs[#jobs+1]={name=name,count=count} end
    table.sort(jobs,function(a,b) if a.count==b.count then return a.name<b.name end return a.count>b.count end)
    local labels={}; for _,j in ipairs(jobs) do labels[#labels+1]=j.name..": "..j.count end
    row("Recorded professions: "..(#labels>0 and table.concat(labels," | ") or "None"))
    local members=s.members or {}; row("Residents ("..#members.." of "..s.population.."): "..(#members>0 and table.concat(members,", ") or "None"))
   end
  elseif tab=="Groups" then
   if #data.groups==0 then row("No voluntary work groups recorded yet.") end
   for _,g in ipairs(data.groups) do local n=g.needs or {}; row(g.id.." | "..g.status.."\n"..g.purpose.." | Project: "..g.project..(g.followup and " | "..g.followup or "")..(g.obstacle and "\nObstacle: "..tostring(g.obstacle) or "").."\n"..table.concat(g.members,", ").."\nOutstanding buffers: wood "..tostring(n.wood or 0)..", stone "..tostring(n.stone or 0)..", food "..tostring(n.food or 0)) end
   for _,c in ipairs(data.clans) do row("Clan: "..c.name.." | Recorded members: "..c.members.." | Founder: "..c.founder) end
  elseif tab=="People" then
   table.sort(data.people,function(a,b) return a.name<b.name end)
   local matches=0
   for _,p in ipairs(data.people) do if InterfacePolicy.residentMatches(p,search.Text) then matches+=1; row(p.name.." | Age "..tostring(p.age).." | "..tostring(p.profession).."\n"..p.task.." | Health "..tostring(p.health or "?").."% | "..tostring(p.group or "Independent").." "..tostring(p.role or "")..(p.family and " | Family: "..p.family or "")..(p.partner and " | Partner: "..p.partner or ""),function() locate(p.position,p.node) end) end end
   if matches==0 then row("No matching residents. Try another name, job or group.") end
  else
   if #data.history==0 then row("No significant recent events in the sampled history.") end
   for _,line in ipairs(data.history) do row(line) end
  end
 end
 local tabTips={
  World="Jump to World Tree crown, Root Sanctuary, Heartwood floors, and assembly sites.",
  Settlements="View village stockpiles, stewards, population age bands, and professions.",
  Groups="Inspect active voluntary work groups, shared projects, and clans.",
  People="Search residents by name, job, or group; click any person to fly to them.",
  History="Read significant recent events from the sampled world history.",
  Wildlife="Check deer and wolf populations, births, deaths, and habitats."
 }
 for i,name in ipairs(tabs) do local b=button(worldPanel,name,UDim2.new((i-1)%3/3,3,0,36+math.floor((i-1)/3)*32),UDim2.new(1/3,-6,0,30)); tabButtons[name]=b; addOverviewTip(b,name,tabTips[name]); b.Activated:Connect(function() tab=name; list.CanvasPosition=Vector2.zero; refresh() end) end
 search:GetPropertyChangedSignal("Text"):Connect(function() list.CanvasPosition=Vector2.zero; refresh() end)
 local function toggleWorld()
  if not simulating then screenGui.Parent.HeelKawnUINavigation:Fire("WorldUnavailable");return end
  worldPanel.Visible=not worldPanel.Visible;if worldPanel.Visible then overviewSession+=1; data=nil; header.Text="WORLD OVERVIEW"; list.CanvasPosition=Vector2.zero; refresh();requestOverview() end
 end
 worldToggle.Activated:Connect(toggleWorld)
 screenGui.Parent.HeelKawnUINavigation.Event:Connect(function(command)
  if command=="World" then toggleWorld() elseif command=="Inspector" then detail.Visible=not detail.Visible;if detail.Visible and not selection then title.Text="World inspection";body.Text="Use Free camera in observer mode and select an object.";stamp.Text="Select an object" end elseif command=="FreeObserver" then toggle() elseif command=="DecisionBubbles" then showDecision=not showDecision;thoughtToggle.Text=showDecision and "Thought bubbles on" or "Thought bubbles off";if not showDecision then clearDecisionBubble() end end
 end)
 civDataEvent.OnClientEvent:Connect(function(d) if type(d)=="table" and InterfacePolicy.acceptOverview(simulating,worldPanel.Visible,d.type) and InterfacePolicy.matchesOverviewRequest(overviewSession,d.requestId) then data=d; refresh() end end)
 task.spawn(function() while worldPanel.Parent do task.wait(3); worldToggle.Visible=simulating and not screenGui:GetAttribute("HUDHidden"); if not simulating or screenGui:GetAttribute("HUDHidden") then worldPanel.Visible=false; data=nil elseif worldPanel.Visible then requestOverview() end end end)
 fly.Activated:Connect(toggle)
 civDataEvent.OnClientEvent:Connect(function(d)
  if type(d)=="table" and (d.type=="modeChange" or d.type=="playerState") and d.mode then
   local was=simulating; simulating=d.mode=="observer"
   if was~=simulating then syncControls() end
   if simulating then
    if pending or player:GetAttribute("HKOpenCamera")==true then
     player:SetAttribute("HKOpenCamera",false)
     enter()
     if free and player.Character and player.Character.PrimaryPart then
      local dest=player.Character.PrimaryPart.Position
      local cf=CFrame.lookAt(dest+Vector3.new(0,25,36),dest)
      pos=cf.Position;pitch,yaw=cf:ToOrientation()
     end
    end
   else worldPanel.Visible=false; data=nil; if free then exit() end end
  end
 end)
 player.CharacterAdded:Connect(function() if free then exit() end end)
 UserInputService.InputBegan:Connect(function(input,processed)
  if UserInputService:GetFocusedTextBox() then return end
  if input.KeyCode==Enum.KeyCode.V and not processed then toggle() end
  if free and not processed and InterfacePolicy.observerCanMove(false,worldPanel.Visible,screenGui:GetAttribute("InterfaceModal"),screenGui:GetAttribute("ActivePanel")) and input.UserInputType==Enum.UserInputType.MouseButton2 then look=true; UserInputService.MouseBehavior=Enum.MouseBehavior.LockCurrentPosition end
  if free and not processed and InterfacePolicy.observerCanMove(false,worldPanel.Visible,screenGui:GetAttribute("InterfaceModal"),screenGui:GetAttribute("ActivePanel")) and input.UserInputType==Enum.UserInputType.MouseButton1 then
   local pointer=UserInputService:GetMouseLocation(); local overUI=false
   for _,gui in ipairs(player.PlayerGui:GetGuiObjectsAtPosition(pointer.X,pointer.Y)) do
    if gui:IsDescendantOf(detail) or gui:IsDescendantOf(group) or gui:IsA("GuiButton") or gui:IsA("ScrollingFrame") then overUI=true; break end
   end
   if not overUI then
    local node=player:GetMouse().Target
    if node and node:GetAttribute("CreatorBoardVillage") then return end
    if selection~=node then scroll:SetAttribute("InspectionTargetChanged",true) end; selection=node; clearDecisionBubble(); detail.Visible=true; scroll.CanvasPosition=Vector2.zero
    if node then title.Text=node.Name; body.Text="Reading live record..."; stamp.Text="Selected"; requestInspection()
    else title.Text="No object selected"; body.Text="Click an inhabitant, building or resource."; stamp.Text="" end
   end
  end
 end)
 UserInputService.InputEnded:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton2 and look then look=false; UserInputService.MouseBehavior=Enum.MouseBehavior.Default end end)
 UserInputService.InputChanged:Connect(function(input) if free and look and input.UserInputType==Enum.UserInputType.MouseMovement then yaw-=input.Delta.X*0.003; pitch=math.clamp(pitch-input.Delta.Y*0.003,-1.5,1.5) end end)
 player:GetAttributeChangedSignal("HeelKawnObserverMode"):Connect(function() if player:GetAttribute("HeelKawnObserverMode")~=true then clearDecisionBubble() end end)
 local streamBusy,streamAt,streamPos=false,-10,nil
 local focusAt=-10
 game:GetService("RunService").RenderStepped:Connect(function(dt)
  if not free then return end; local cam=workspace.CurrentCamera; if not cam then return end
  if selection and detail.Visible then
   if not selection.Parent then selection=nil; clearDecisionBubble(); stamp.Text="Object no longer exists"; body.Text="This record is no longer available."
   elseif os.clock()-lastRequest>=1 then requestInspection() end
  end
  if look and not InterfacePolicy.observerCanMove(UserInputService:GetFocusedTextBox()~=nil,worldPanel.Visible,screenGui:GetAttribute("InterfaceModal"),screenGui:GetAttribute("ActivePanel")) then look=false; UserInputService.MouseBehavior=Enum.MouseBehavior.Default end
  local cf=CFrame.fromOrientation(pitch,yaw,0); local dir=Vector3.zero
  if InterfacePolicy.observerCanMove(UserInputService:GetFocusedTextBox()~=nil,worldPanel.Visible,screenGui:GetAttribute("InterfaceModal"),screenGui:GetAttribute("ActivePanel")) then
   local function down(k) return UserInputService:IsKeyDown(k) and 1 or 0 end
   dir=cf.LookVector*(down(Enum.KeyCode.W)-down(Enum.KeyCode.S))+cf.RightVector*(down(Enum.KeyCode.D)-down(Enum.KeyCode.A))+Vector3.yAxis*(down(Enum.KeyCode.E)-down(Enum.KeyCode.Q))
  end
  local boosted=UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
  if veilFollow then
   local mark=workspace:GetAttribute("HKKeeperAt"..veilFollow) or veilLatest
   if look or dir.Magnitude>0 or not mark or workspace:GetAttribute("HKTitle") then
    veilFollow=nil;stamp.Text="Free observer"
   else
    local dst=mark+(mark.Y<37 and Vector3.new(4,3,6) or Vector3.new(10,7,17))
    pos=(dst-pos).Magnitude>54 and dst or pos:Lerp(dst,1-math.exp(-math.min(dt,.18)*13))
    local delta=mark-pos
    if delta.Magnitude>.1 then
     local shot=CFrame.lookAt(pos,mark)
     pitch,yaw=shot:ToOrientation();cf=CFrame.fromOrientation(pitch,yaw,0)
    end
    stamp.Text="Following keeper   ·   WASD to release"
   end
  end
  if watchingAssembly then
   local mark=workspace:GetAttribute("HKCouncilFocus")
   if look or dir.Magnitude>0 or not mark or workspace:GetAttribute("HKTitle") then
    watchingAssembly=false;stamp.Text="Free observer";body.Text="Choose Follow council to rejoin the travellers."
   else
    local phase=workspace:GetAttribute("HKCouncilStage")
    local offset=phase=="table" and Vector3.new(7,7.5,11) or phase=="writing" and Vector3.new(-5,4,6) or mark.Y<39 and Vector3.new(3,3,5) or Vector3.new(9,7,12)
    local destination=mark+offset
    pos=pos:Lerp(destination,1-math.exp(-math.min(dt,.2)*9))
    local direction=mark+pos-destination
    local shot=CFrame.lookAt(pos,direction)
    pitch,yaw=shot:ToOrientation();cf=CFrame.fromOrientation(pitch,yaw,0)
    title.Text=workspace:GetAttribute("HKCouncilName") or "Council"
    body.Text=workspace:GetAttribute("HKCouncilSpeech") or "The assembly is travelling."
    stamp.Text="Following   /   WASD to release"
   end
  end
  if dir.Magnitude>0 then pos+=dir.Unit*math.min(dt,0.1)*(boosted and 850 or 85) end
  -- Persistent extra focus follows the authorized observer; prefetch ahead when moving.
  if os.clock()-focusAt>.45 then
   focusAt=os.clock();playerActionEvent:FireServer("observerStream",pos)
  end
  -- Streaming follows the body by default. Request a bounded camera-area load.
  -- HK355: also load on ARRIVAL and every few seconds while parked, so an observer who "flies to"
  -- a distant island sees it stream in without nudging the camera (the old check only fired on >140-stud movement).
  local arrived=not streamPos or (pos-streamPos).Magnitude>140
  local parkedRefresh=streamPos~=nil and streamAt>-1e8 and os.clock()-streamAt>3 and (pos-streamPos).Magnitude<140
  if not streamBusy and os.clock()-streamAt>1.5 and (arrived or parkedRefresh or not streamPos) then
   streamBusy=true; streamAt=os.clock(); streamPos=pos
   local target=pos+(dir.Magnitude>0 and dir.Unit*(boosted and 400 or 85) or Vector3.zero)
   task.spawn(function() pcall(function() player:RequestStreamAroundAsync(target,2) end); streamBusy=false end)
  end
  cam.CameraType=Enum.CameraType.Scriptable; cam.CFrame=CFrame.new(pos)*cf; cam.Focus=CFrame.new(pos+cf.LookVector*20)
 end)
end)
-- ================= WEATHER INDICATOR (Phase 8.5) =================
local updateWeatherDisplay -- Phase 11.1: wrapped in a do-block to free UI local registers

do
	local weatherPanel = Instance.new("Frame")
	weatherPanel.Name = "WeatherPanel"
	weatherPanel.Size = UDim2.new(0, 130, 0, 28)
	weatherPanel.Position = UDim2.new(1, -130, 0, 42)
	weatherPanel.BackgroundColor3 = COL_PANEL
	weatherPanel.BackgroundTransparency = 0.05
	weatherPanel.BorderSizePixel = 0
	weatherPanel.Parent = screenGui

	local weatherCorner = Instance.new("UICorner")
	weatherCorner.CornerRadius = UDim.new(0, 8)
	weatherCorner.Parent = weatherPanel

	local weatherIcon = Instance.new("TextLabel")
	weatherIcon.Size = UDim2.new(0, 24, 0, 28)
	weatherIcon.Position = UDim2.new(0, 4, 0, 0)
	weatherIcon.BackgroundTransparency = 1
	weatherIcon.Text = "☼"
	weatherIcon.TextColor3 = COL_ACCENT
	weatherIcon.Font = Enum.Font.GothamBold
	weatherIcon.TextSize = 14
	weatherIcon.Parent = weatherPanel

	local weatherLbl = Instance.new("TextLabel")
	weatherLbl.Size = UDim2.new(1, -30, 0, 28)
	weatherLbl.Position = UDim2.new(0, 28, 0, 0)
	weatherLbl.BackgroundTransparency = 1
	weatherLbl.Text = "Clear Skies"
	weatherLbl.TextColor3 = COL_TEXT
	weatherLbl.TextXAlignment = Enum.TextXAlignment.Left
	weatherLbl.Font = Enum.Font.GothamBold
	weatherLbl.TextSize = 11
	weatherLbl.Parent = weatherPanel

	local WEATHER_DISPLAY = {
		clear = { icon = "☼", label = "Clear Skies", color = Color3.fromRGB(255, 220, 100) },
		rain = { icon = "☂", label = "Rain", color = Color3.fromRGB(100, 180, 240) },
		storm = { icon = "⚡", label = "Storm", color = Color3.fromRGB(200, 100, 220) },
		fog = { icon = "≈", label = "Fog", color = Color3.fromRGB(160, 170, 190) },
		drought = { icon = "☀", label = "Drought", color = Color3.fromRGB(240, 140, 60) },
	}

	updateWeatherDisplay = function(w)
		local info = WEATHER_DISPLAY[w] or WEATHER_DISPLAY.clear
		weatherIcon.Text = info.icon
		weatherIcon.TextColor3 = info.color
		weatherLbl.Text = info.label
		weatherLbl.TextColor3 = info.color
	end
end

-- ================= TIME OF DAY (Phase 11.1) =================
-- A small clock beside the weather panel: the world now has a real sun.
-- Wrapped in a do-block so the construction locals free their registers
-- (the UI script is near Luau's 200-local limit).
local updateTimeDisplay

do
	local clockPanel = Instance.new("Frame")
	clockPanel.Name = "ClockPanel"
	clockPanel.Size = UDim2.new(0, 130, 0, 28)
	clockPanel.Position = UDim2.new(1, -264, 0, 42)
	clockPanel.BackgroundColor3 = COL_PANEL
	clockPanel.BackgroundTransparency = 0.05
	clockPanel.BorderSizePixel = 0
	clockPanel.Parent = screenGui

	local clockCorner = Instance.new("UICorner")
	clockCorner.CornerRadius = UDim.new(0, 8)
	clockCorner.Parent = clockPanel

	local clockIcon = Instance.new("TextLabel")
	clockIcon.Size = UDim2.new(0, 24, 0, 28)
	clockIcon.Position = UDim2.new(0, 4, 0, 0)
	clockIcon.BackgroundTransparency = 1
	clockIcon.Text = "☀"
	clockIcon.TextColor3 = COL_ACCENT
	clockIcon.Font = Enum.Font.GothamBold
	clockIcon.TextSize = 14
	clockIcon.Parent = clockPanel

	local clockLbl = Instance.new("TextLabel")
	clockLbl.Size = UDim2.new(1, -30, 0, 28)
	clockLbl.Position = UDim2.new(0, 28, 0, 0)
	clockLbl.BackgroundTransparency = 1
	clockLbl.Text = "--:--"
	clockLbl.TextColor3 = COL_TEXT
	clockLbl.TextXAlignment = Enum.TextXAlignment.Left
	clockLbl.Font = Enum.Font.GothamBold
	clockLbl.TextSize = 11
	clockLbl.Parent = clockPanel

	updateTimeDisplay = function(phase)
		if type(phase) ~= "number" then return end
		local hours = phase * 24
		local h = math.floor(hours)
		local m = math.floor((hours - h) * 60)
		local h12 = h % 12
		if h12 == 0 then h12 = 12 end
		local ampm = h >= 12 and "PM" or "AM"
		clockLbl.Text = string.format("%d:%02d %s", h12, m, ampm)
		if h >= 6 and h < 18 then
			clockIcon.Text = "☀"
			clockIcon.TextColor3 = Color3.fromRGB(255, 220, 100)
		else
			clockIcon.Text = "☾"
			clockIcon.TextColor3 = Color3.fromRGB(150, 170, 240)
		end
	end
end

-- ================= KNOWLEDGE & INNOVATION (Phase 9) =================
local updateKnowledgeDisplay -- Phase 11.1: wrapped in a do-block to free UI local registers

do
	local knowledgePanel = Instance.new("Frame")
	knowledgePanel.Name = "KnowledgePanel"
	knowledgePanel.Size = UDim2.new(0, 130, 0, 28)
	knowledgePanel.Position = UDim2.new(1, -130, 0, 74)
	knowledgePanel.BackgroundColor3 = COL_PANEL
	knowledgePanel.BackgroundTransparency = 0.05
	knowledgePanel.BorderSizePixel = 0
	knowledgePanel.Parent = screenGui

	local knowledgeCorner = Instance.new("UICorner")
	knowledgeCorner.CornerRadius = UDim.new(0, 8)
	knowledgeCorner.Parent = knowledgePanel

	local knowledgeIcon = Instance.new("TextLabel")
	knowledgeIcon.Size = UDim2.new(0, 24, 0, 28)
	knowledgeIcon.Position = UDim2.new(0, 4, 0, 0)
	knowledgeIcon.BackgroundTransparency = 1
	knowledgeIcon.Text = "✦"
	knowledgeIcon.TextColor3 = Color3.fromRGB(180, 140, 255)
	knowledgeIcon.Font = Enum.Font.GothamBold
	knowledgeIcon.TextSize = 14
	knowledgeIcon.Parent = knowledgePanel

	local knowledgeLbl = Instance.new("TextLabel")
	knowledgeLbl.Size = UDim2.new(1, -30, 0, 28)
	knowledgeLbl.Position = UDim2.new(0, 28, 0, 0)
	knowledgeLbl.BackgroundTransparency = 1
	knowledgeLbl.Text = "0 KP | 0 Innovations"
	knowledgeLbl.TextColor3 = COL_TEXT
	knowledgeLbl.TextXAlignment = Enum.TextXAlignment.Left
	knowledgeLbl.Font = Enum.Font.GothamBold
	knowledgeLbl.TextSize = 11
	knowledgeLbl.Parent = knowledgePanel

	updateKnowledgeDisplay = function(kp, innovations)
		local count = 0
		if innovations then count = #innovations end
		knowledgeLbl.Text = string.format("%d KP | %d Innov", kp or 0, count)
	end
end

-- ================= QUESTS / CALLINGS (Phase 9) =================
-- Active community callings generated by the world's narrative engine.
-- The server broadcasts the live list (with progress) every 2 seconds and
-- fires immediate "questEvent" notifications when callings begin, are
-- fulfilled, or go unanswered.
local questPanel = Instance.new("Frame")
questPanel.Name = "QuestPanel"
questPanel.Size = UDim2.new(0, 220, 0, 196)
questPanel.Position = UDim2.new(1, -230, 0, 106)
questPanel.BackgroundColor3 = COL_PANEL
questPanel.BackgroundTransparency = 0.05
questPanel.BorderSizePixel = 0
questPanel.Visible = false
questPanel.Parent = screenGui

do
local questCorner = Instance.new("UICorner")
questCorner.CornerRadius = UDim.new(0, 8)
questCorner.Parent = questPanel
end

do
local questTitle = Instance.new("TextLabel")
questTitle.Size = UDim2.new(1, 0, 0, 18)
questTitle.Position = UDim2.new(0, 0, 0, 2)
questTitle.BackgroundTransparency = 1
questTitle.Text = "✧ CALLINGS (J)"
questTitle.TextColor3 = Color3.fromRGB(255, 210, 120)
questTitle.Font = Enum.Font.GothamBold
questTitle.TextSize = 11
questTitle.Parent = questPanel
end

local questSlots = {}
for i = 1, 3 do
	local slot = Instance.new("Frame")
	slot.Name = "QuestSlot" .. i
	slot.Size = UDim2.new(1, -12, 0, 54)
	slot.Position = UDim2.new(0, 6, 0, 20 + (i - 1) * 58)
	slot.BackgroundColor3 = COL_BG
	slot.BackgroundTransparency = 0.35
	slot.BorderSizePixel = 0
	slot.Visible = false
	slot.Parent = questPanel

	local slotCorner = Instance.new("UICorner")
	slotCorner.CornerRadius = UDim.new(0, 4)
	slotCorner.Parent = slot

	local slotText = Instance.new("TextLabel")
	slotText.Size = UDim2.new(1, -8, 0, 30)
	slotText.Position = UDim2.new(0, 4, 0, 2)
	slotText.BackgroundTransparency = 1
	slotText.Text = ""
	slotText.TextColor3 = COL_TEXT
	slotText.TextWrapped = true
	slotText.TextYAlignment = Enum.TextYAlignment.Top
	slotText.Font = Enum.Font.Gotham
	slotText.TextSize = 10
	slotText.Parent = slot

	local slotBarBg = Instance.new("Frame")
	slotBarBg.Size = UDim2.new(1, -8, 0, 8)
	slotBarBg.Position = UDim2.new(0, 4, 0, 36)
	slotBarBg.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
	slotBarBg.BorderSizePixel = 0
	slotBarBg.Parent = slot

	local slotBarCorner = Instance.new("UICorner")
	slotBarCorner.CornerRadius = UDim.new(0, 2)
	slotBarCorner.Parent = slotBarBg

	local slotBarFill = Instance.new("Frame")
	slotBarFill.Size = UDim2.new(0, 0, 1, 0)
	slotBarFill.BackgroundColor3 = Color3.fromRGB(255, 210, 120)
	slotBarFill.BorderSizePixel = 0
	slotBarFill.Parent = slotBarBg

	local slotFillCorner = Instance.new("UICorner")
	slotFillCorner.CornerRadius = UDim.new(0, 2)
	slotFillCorner.Parent = slotBarFill

	local slotStatus = Instance.new("TextLabel")
	slotStatus.Size = UDim2.new(1, -8, 0, 12)
	slotStatus.Position = UDim2.new(0, 4, 0, 42)
	slotStatus.BackgroundTransparency = 1
	slotStatus.Text = ""
	slotStatus.TextColor3 = COL_TEXT_DIM
	slotStatus.TextXAlignment = Enum.TextXAlignment.Left
	slotStatus.Font = Enum.Font.Gotham
	slotStatus.TextSize = 9
	slotStatus.Parent = slot

	questSlots[i] = { frame = slot, text = slotText, fill = slotBarFill, status = slotStatus }
end

local QUEST_THEME_COLORS = {
	survival = Color3.fromRGB(240, 160, 90),
	growth = Color3.fromRGB(120, 220, 140),
	conflict = Color3.fromRGB(230, 110, 110),
	harmony = Color3.fromRGB(150, 210, 255),
	discovery = Color3.fromRGB(200, 160, 255),
}

local questPanelHidden = false

local function updateQuestUI(quests)
	if type(quests) ~= "table" then return end
	local count = math.min(#quests, 3)
	for i = 1, 3 do
		local slot = questSlots[i]
		if i <= count then
			local q = quests[i]
			slot.frame.Visible = true
			slot.text.Text = q.text or "?"
			slot.fill.BackgroundColor3 = QUEST_THEME_COLORS[q.theme] or COL_ACCENT
			local pct = math.clamp(q.progress or 0, 0, 1)
			slot.fill.Size = UDim2.new(pct, 0, 1, 0)
			-- 10 ticks per in-game day (Config.TICKS_PER_DAY)
			local daysLeft = math.ceil((q.ticksLeft or 0) / 10)
			slot.status.Text = (q.theme or "?") .. " · " .. math.floor(pct * 100) .. "% · " .. daysLeft .. "d left"
			slot.status.TextColor3 = daysLeft <= 2 and Color3.fromRGB(220, 160, 80) or COL_TEXT_DIM
		else
			slot.frame.Visible = false
		end
	end
	questPanel.Visible = count > 0 and not questPanelHidden
end

-- ================= TOAST NOTIFICATION =================
local toast = Instance.new("TextLabel")
toast.Name = "Toast"
toast.Size = UDim2.new(0, 540, 0, 60)
 toast.TextWrapped=true
toast.Position = UDim2.new(0.5, -270, 0, 80)
toast.BackgroundColor3 = COL_BG
toast.BackgroundTransparency = 0.1
toast.Text = ""
toast.TextColor3 = COL_TEXT
toast.Font = Enum.Font.GothamBold
toast.TextSize = 15
toast.BorderSizePixel = 0
toast.Visible = false
toast.Parent = screenGui

do
local toastCorner = Instance.new("UICorner")
toastCorner.CornerRadius = UDim.new(0, 6)
toastCorner.Parent = toast
end

local toastTween = nil
do
 local notices=Instance.new("Frame"); notices.Name="NoticeStack"; notices.AnchorPoint=Vector2.new(1,0); notices.Position=UDim2.new(1,-12,0,150); notices.Size=UDim2.fromOffset(280,260); notices.BackgroundTransparency=1; notices.ZIndex=44; notices.Parent=screenGui
 local layout=Instance.new("UIListLayout"); layout.Padding=UDim.new(0,4); layout.SortOrder=Enum.SortOrder.LayoutOrder; layout.Parent=notices
 local serial=0
 showToast=function(text,color)
  text=tostring(text or ""); if text=="" then return end
  for _,child in ipairs(notices:GetChildren()) do if child:IsA("TextButton") and child:GetAttribute("NoticeText")==text then
   local count=InterfacePolicy.noticeRepeat(child:GetAttribute("RepeatCount"))
   child:SetAttribute("RepeatCount",count); child.Text=InterfacePolicy.noticeText(text,count)
   child:SetAttribute("Expires",os.clock()+6); return
  end end
  local entries={}; for _,child in ipairs(notices:GetChildren()) do if child:IsA("TextButton") then table.insert(entries,child) end end
  table.sort(entries,function(a,b) return a.LayoutOrder<b.LayoutOrder end); if #entries>=3 then entries[1]:Destroy() end
  serial+=1; local n=Instance.new("TextButton"); n.Size=UDim2.new(1,0,0,32); n.BackgroundColor3=COL_BG; n.BackgroundTransparency=0.16; n.TextColor3=color or COL_TEXT; n.Font=Enum.Font.GothamMedium; n.TextSize=13; n.TextTruncate=Enum.TextTruncate.AtEnd; n.TextWrapped=false; n.Text=text; n.LayoutOrder=serial; n.ZIndex=45; n.BorderSizePixel=0; n:SetAttribute("NoticeText",text); n:SetAttribute("RepeatCount",1); n:SetAttribute("Expires",os.clock()+6); n.Parent=notices
  local corner=Instance.new("UICorner"); corner.CornerRadius=UDim.new(0,5); corner.Parent=n
  local hovering,expanded=false,false
  n.MouseEnter:Connect(function() hovering=true end); n.MouseLeave:Connect(function() hovering=false; n:SetAttribute("Expires",os.clock()+3) end)
  n.Activated:Connect(function() expanded=not expanded; for _,other in ipairs(notices:GetChildren()) do if other~=n and other:IsA("TextButton") and other.Size.Y.Offset>32 then other:SetAttribute("CollapseRequested",true) end end; n.TextWrapped=expanded; n.TextTruncate=expanded and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd; n.Size=UDim2.new(1,0,0,expanded and 86 or 32); n:SetAttribute("Expires",os.clock()+8) end)
  n:GetAttributeChangedSignal("CollapseRequested"):Connect(function()
   if not n:GetAttribute("CollapseRequested") then return end
   expanded=false; n.TextWrapped=false; n.TextTruncate=Enum.TextTruncate.AtEnd; n.Size=UDim2.new(1,0,0,32)
   n:SetAttribute("CollapseRequested",false)
  end)
  n.MouseButton2Click:Connect(function() n:Destroy() end)
  task.spawn(function() while n.Parent do if not hovering and os.clock()>=(n:GetAttribute("Expires") or 0) then n:Destroy(); break end; task.wait(0.3) end end)
 end
end

-- ================= STARVING WARNING =================
local starvingWarn = Instance.new("TextLabel")
starvingWarn.Name = "StarvingWarn"
starvingWarn.Size = UDim2.new(0, 200, 0, 24)
starvingWarn.Position = UDim2.new(0.5, -100, 0, 120)
starvingWarn.BackgroundColor3 = Color3.fromRGB(80, 20, 20)
starvingWarn.BackgroundTransparency = 0.2
starvingWarn.Text = "⚠ STARVING!"
starvingWarn.TextColor3 = Color3.fromRGB(255, 200, 100)
starvingWarn.Font = Enum.Font.GothamBold
starvingWarn.TextSize = 13
starvingWarn.BorderSizePixel = 0
starvingWarn.Visible = false
starvingWarn.Parent = screenGui

do
local starvingCorner = Instance.new("UICorner")
starvingCorner.CornerRadius = UDim.new(0, 4)
starvingCorner.Parent = starvingWarn
end

-- ================= STATE =================
local currentMode = "active"
local lastState = nil

-- ================= FRASHOKERETI UPDATE =================
local function updateFrashokereti(f)
	if type(f) ~= "table" then return end
	local pct = math.min(f.progress or 0, 1)
	frashBarFill.Size = UDim2.new(pct, 0, 1, 0)
	frashPctLbl.Text = math.floor(pct * 100) .. "%"
	if f.achieved then
		frashTitle.Text = "FRASHOKERETI ✦"
		frashBarFill.BackgroundColor3 = Color3.fromRGB(255, 220, 120)
		frashPctLbl.TextColor3 = Color3.fromRGB(255, 220, 120)
	else
		frashTitle.Text = "FRASHOKERETI"
		frashBarFill.BackgroundColor3 = COL_ACCENT
		frashPctLbl.TextColor3 = COL_TEXT_DIM
	end
end

-- ================= FRASHOKERETI CINEMATIC (Phase 10) =================
-- A golden light washes over the screen when the endgame is achieved.
local frashOverlay = Instance.new("Frame")
frashOverlay.Name = "FrashokeretiOverlay"
frashOverlay.Size = UDim2.new(1, 0, 1, 0)
frashOverlay.BackgroundColor3 = Color3.fromRGB(255, 220, 130)
frashOverlay.BackgroundTransparency = 1
frashOverlay.BorderSizePixel = 0
frashOverlay.ZIndex = 50
frashOverlay.Visible = false
frashOverlay.Parent = screenGui

local frashOverlayText = Instance.new("TextLabel")
frashOverlayText.Size = UDim2.new(1, 0, 0, 60)
frashOverlayText.Position = UDim2.new(0, 0, 0.4, 0)
frashOverlayText.BackgroundTransparency = 1
frashOverlayText.Text = "✦ FRASHOKERETI ✦"
frashOverlayText.TextColor3 = Color3.fromRGB(255, 240, 180)
frashOverlayText.Font = Enum.Font.GothamBold
frashOverlayText.TextSize = 42
frashOverlayText.TextTransparency = 1
frashOverlayText.ZIndex = 51
frashOverlayText.Parent = frashOverlay

local frashOverlaySub = Instance.new("TextLabel")
frashOverlaySub.Size = UDim2.new(1, 0, 0, 24)
frashOverlaySub.Position = UDim2.new(0, 0, 0.4, 70)
frashOverlaySub.BackgroundTransparency = 1
frashOverlaySub.Text = "The world is made anew — Asha triumphs, Druj dissolves"
frashOverlaySub.TextColor3 = Color3.fromRGB(255, 230, 160)
frashOverlaySub.Font = Enum.Font.Gotham
frashOverlaySub.TextSize = 16
frashOverlaySub.TextTransparency = 1
frashOverlaySub.ZIndex = 51
frashOverlaySub.Parent = frashOverlay

local frashCinematicPlayed = false
local function playFrashokeretiCinematic()
	if frashCinematicPlayed then return end
	frashCinematicPlayed = true
	frashOverlay.Visible = true
	local fadeIn = TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(frashOverlay, fadeIn, { BackgroundTransparency = 0.55 }):Play()
	TweenService:Create(frashOverlayText, fadeIn, { TextTransparency = 0 }):Play()
	TweenService:Create(frashOverlaySub, fadeIn, { TextTransparency = 0 }):Play()
	task.delay(5, function()
		local fadeOut = TweenInfo.new(2.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local o1 = TweenService:Create(frashOverlay, fadeOut, { BackgroundTransparency = 1 })
		o1:Play()
		TweenService:Create(frashOverlayText, fadeOut, { TextTransparency = 1 }):Play()
		TweenService:Create(frashOverlaySub, fadeOut, { TextTransparency = 1 }):Play()
		o1.Completed:Wait()
		frashOverlay.Visible = false
	end)
end

-- ================= TRUST ACTIONS UPDATE (Phase 5) =================
local function updateTrustActions(data)
	-- Update the trusts list for target selection
	if data.trusts then
		taTrustsList = data.trusts
		updateTargetDisplay()
	end
	-- Show the panel when we have trusts
	trustActionsPanel.Visible = #taTrustsList > 0
	-- Update status with cooldowns and active counts
	local parts = {}
	local ec = data.trustEconomyCooldown or 0
	local dc = data.delegationCooldown or 0
	local ac = data.agreementCooldown or 0
	if ec > 0 then table.insert(parts, "Economy:" .. ec) end
	if dc > 0 then table.insert(parts, "Del:" .. dc) end
	if ac > 0 then table.insert(parts, "Agr:" .. ac) end
	local activeDel = data.activeDelegations or 0
	local activeAgr = data.agreements and #data.agreements or 0
	table.insert(parts, "Active: D" .. activeDel .. " A" .. activeAgr)
	if data.delegationsSent then
		table.insert(parts, "Sent:" .. data.delegationsSent .. " Won:" .. (data.delegationSuccesses or 0))
	end
	if data.agreementsMade then
		table.insert(parts, "Made:" .. data.agreementsMade .. " Broken:" .. (data.agreementsBroken or 0))
	end
	taStatusLbl.Text = table.concat(parts, " | ")
	if ec > 0 or dc > 0 or ac > 0 then
		taStatusLbl.TextColor3 = Color3.fromRGB(220, 160, 80)
	else
		taStatusLbl.TextColor3 = Color3.fromRGB(100, 220, 160)
	end
end

-- ================= ASHAVAN PROGRESSION UPDATE (Phase 6) =================
local lastRank = nil
local function updateProgression(data)
	if not data.progression then
		progPanel.Visible = false
		return
	end
	progPanel.Visible = true
	local prog = data.progression
	progThoughtsLbl.Text = "Thoughts: " .. tostring(prog.thoughts or 0)
	progWordsLbl.Text = "Words: " .. tostring(prog.words or 0)
	progDeedsLbl.Text = "Deeds: " .. tostring(prog.deeds or 0)
	local total = data.totalProgression or 0
	progTotalLbl.Text = "Total: " .. total
	local rank = data.ashavanRank or "Seeker"
	progRankLbl.Text = rank
	-- Color the rank by tier
	local rankColors = {
		Seeker = COL_TEXT_DIM,
		Practitioner = Color3.fromRGB(180, 200, 220),
		Adherent = Color3.fromRGB(150, 220, 180),
		Devotee = Color3.fromRGB(220, 200, 100),
		Ashavan = Color3.fromRGB(255, 220, 120),
	}
	progRankLbl.TextColor3 = rankColors[rank] or COL_TEXT_DIM
	-- Cooldowns
	local parts = {}
	local cc = data.contemplationCooldown or 0
	local tc = data.teachCooldown or 0
	local mc = data.mediateCooldown or 0
	if cc > 0 then table.insert(parts, "Con:" .. cc) end
	if tc > 0 then table.insert(parts, "Teach:" .. tc) end
	if mc > 0 then table.insert(parts, "Med:" .. mc) end
	if #parts > 0 then
		progCooldownLbl.Text = table.concat(parts, " | ")
		progCooldownLbl.TextColor3 = Color3.fromRGB(220, 160, 80)
	else
		progCooldownLbl.Text = "Actions ready"
		progCooldownLbl.TextColor3 = Color3.fromRGB(100, 220, 160)
	end
	-- Rank-up toast
	if lastRank and rank ~= lastRank then
		local rankOrder = { Seeker = 1, Practitioner = 2, Adherent = 3, Devotee = 4, Ashavan = 5 }
		if (rankOrder[rank] or 1) > (rankOrder[lastRank] or 1) then
			showToast("Ashavan rank ascended: " .. rank, Color3.fromRGB(255, 220, 120))
		end
	end
	lastRank = rank
end

-- ================= EVENT HANDERS =================
civDataEvent.OnClientEvent:Connect(function(data)
	if type(data) ~= "table" then return end

	if data.type == "playerState" then
		lastState = data

		-- Update needs bars
		if data.needs then
			hungerBar.Size = UDim2.new(data.needs.hunger or 0, 0, 1, 0)
			energyBar.Size = UDim2.new(data.needs.energy or 0, 0, 1, 0)
			warmthBar.Size = UDim2.new(data.needs.warmth or 0, 0, 1, 0)
		end

		-- Update identity
		if data.fullName then
			nameLbl.Text = data.fullName .. " · " .. (data.profession or "?")
		end

		-- Update alignment
		if data.alignment then
			local a = data.alignment
			alignLbl.Text = "Asha: " .. tostring(a)
			local pct = math.clamp((a + 100) / 200, 0, 1)
			alignBarFill.Size = UDim2.new(pct, 0, 1, 0)
			if a >= 0 then
				alignBarFill.BackgroundColor3 = COL_ALIGN_GOOD
				alignLbl.TextColor3 = COL_ALIGN_GOOD
			else
				alignBarFill.BackgroundColor3 = COL_ALIGN_BAD
				alignLbl.TextColor3 = COL_ALIGN_BAD
			end
		end

		-- Update Frashokereti progress
		if data.frashokereti then
			updateFrashokereti(data.frashokereti)
		end
		-- Update stress (Individual Sovereignty)
		if data.stress then
			stressBar.Size = UDim2.new(math.clamp(data.stress / 100, 0, 1), 0, 1, 0)
		end
		-- Update psych state (affliction/virtue)
		if data.psychState then
			local ps = data.psychState
			if ps.kind == "affliction" then
				psychLbl.Text = "⚠ " .. ps.name
				psychLbl.TextColor3 = Color3.fromRGB(220, 100, 100)
			else
				psychLbl.Text = "✦ " .. ps.name
				psychLbl.TextColor3 = Color3.fromRGB(100, 220, 160)
			end
		else
			psychLbl.Text = "Mind: Stable"
			psychLbl.TextColor3 = COL_TEXT_DIM
		end

		-- Update trust relationships
		if data.trusts then
			updateTrusts(data.trusts)
		end
		-- Update clan sovereignty (Phase 4.3)
		updateClanUI(data)
		-- Update community sovereignty (Phase 4.4)
		updateCommunityUI(data)
		-- Update trust actions (Phase 5: Trust Economy & Delegation)
		updateTrustActions(data)
		-- Update Ashavan Progression (Phase 6: Threefold Path)
		updateProgression(data)
		-- Update inventory
		if data.inventory then
			local inv = data.inventory
			if invLabels.wood then invLabels.wood.Text = (invIcons.wood or "") .. " wood: " .. tostring(inv.wood or 0) end
			if invLabels.stone then invLabels.stone.Text = (invIcons.stone or "") .. " stone: " .. tostring(inv.stone or 0) end
			if invLabels.berries then invLabels.berries.Text = (invIcons.berries or "") .. " berries: " .. tostring(inv.berries or 0) end
			if invLabels.food then invLabels.food.Text = (invIcons.food or "") .. " food: " .. tostring(inv.food or 0) end
			if invLabels.tools then invLabels.tools.Text = (invIcons.tools or "") .. " tools: " .. tostring(#(inv.tools or {})) end
		end

		-- Phase 8.1: Update farm plot status
		if data.farmBuilt and data.farmPlots then
			farmPanel.Visible = true
			local stageNames = { [0] = "Empty", "Sprout", "Growing", "Ready!" }
			local stageColors = {
				[0] = Color3.fromRGB(60, 60, 60),
				Color3.fromRGB(100, 140, 60),
				Color3.fromRGB(80, 120, 50),
				Color3.fromRGB(200, 180, 50),
			}
			local stageTextColors = {
				[0] = COL_TEXT_DIM,
				Color3.fromRGB(180, 220, 100),
				Color3.fromRGB(120, 180, 60),
				Color3.fromRGB(255, 220, 80),
			}
			for _, plotData in ipairs(data.farmPlots) do
				local idx = plotData.index
				local lbl = farmPlotLabels[idx]
				if lbl then
					local g = plotData.growth or 0
					lbl.label.Text = "Plot " .. idx .. ": " .. stageNames[g]
					lbl.frame.BackgroundColor3 = stageColors[g]
					lbl.label.TextColor3 = stageTextColors[g]
				end
			end
		else
			farmPanel.Visible = false
		end

		-- Phase 8.2: Update market/trade status
		if data.marketBuilt then
			tradePanel.Visible = true; tradeBtn.Visible = true
			if data.tradeCooldown and data.tradeCooldown < 10 then
				tradeStatusLbl.Text = "Cooldown: " .. (10 - math.floor(data.tradeCooldown)) .. "s"
				tradeStatusLbl.TextColor3 = COL_TEXT_DIM
			else
				tradeStatusLbl.Text = "Ready to trade"
				tradeStatusLbl.TextColor3 = Color3.fromRGB(100, 220, 100)
			end
		else
			tradeBtn.Visible = false
			tradePanel.Visible = false
			tradeStatusLbl.Text = "Market not built"
		end

		-- Phase 8.3: Update conflict/guard status
		if data.guardActive then
			conflictGuardLbl.Text = "Guard: ON DUTY"
			conflictGuardLbl.TextColor3 = Color3.fromRGB(100, 220, 160)
			guardBtn.BackgroundColor3 = Color3.fromRGB(40, 80, 40)
		else
			conflictGuardLbl.Text = "Guard: Inactive"
			conflictGuardLbl.TextColor3 = COL_TEXT_DIM
			guardBtn.BackgroundColor3 = Color3.fromRGB(60, 40, 40)
		end
		local gcd = data.guardCooldown or 0
		if gcd > 0 and gcd < 20 then
			conflictCooldownLbl.Text = "Guard cooldown: " .. (20 - math.floor(gcd)) .. " ticks"
			conflictCooldownLbl.TextColor3 = Color3.fromRGB(220, 160, 80)
		else
			conflictCooldownLbl.Text = "Guard ready"
			conflictCooldownLbl.TextColor3 = Color3.fromRGB(100, 220, 160)
		end
		if data.watchtowerBuilt then
			conflictWatchtowerLbl.Text = "Watchtower: Built"
			conflictWatchtowerLbl.TextColor3 = Color3.fromRGB(100, 220, 160)
		else
			conflictWatchtowerLbl.Text = "Watchtower: Not built"
			conflictWatchtowerLbl.TextColor3 = COL_TEXT_DIM
		end

		-- Phase 8.4: Update ritual status
		if data.shrineBuilt then
			ritualPanel.Visible = true; ritualShrineLbl.Text = "Shrine: Built"
			ritualShrineLbl.TextColor3 = Color3.fromRGB(100, 220, 160)
			ritualBtn.Visible = true
		else
			ritualShrineLbl.Text = "Shrine: Not built"
			ritualShrineLbl.TextColor3 = COL_TEXT_DIM
			ritualBtn.Visible = false
			ritualPanel.Visible = false
		end
		local rcd = data.ritualCooldown or 0
		if rcd > 0 and rcd < 30 then
			ritualCooldownLbl.Text = "Ritual cooldown: " .. (30 - math.floor(rcd)) .. " ticks"
			ritualCooldownLbl.TextColor3 = Color3.fromRGB(220, 160, 80)
		else
			ritualCooldownLbl.Text = "Ritual ready"
			ritualCooldownLbl.TextColor3 = Color3.fromRGB(100, 220, 160)
		end
		if data.ritualProtectionActive then
			ritualProtectLbl.Text = "Protection: ACTIVE"
			ritualProtectLbl.TextColor3 = Color3.fromRGB(140, 200, 255)
		else
			ritualProtectLbl.Text = "Protection: Inactive"
			ritualProtectLbl.TextColor3 = COL_TEXT_DIM
		end
		local align = data.alignment or 0
		if align <= -20 then
			conflictThreatLbl.Text = "Threat: CRITICAL"
			conflictThreatLbl.TextColor3 = Color3.fromRGB(220, 60, 60)
		elseif align <= -10 then
			conflictThreatLbl.Text = "Threat: High"
			conflictThreatLbl.TextColor3 = Color3.fromRGB(220, 120, 60)
		elseif align < 0 then
			conflictThreatLbl.Text = "Threat: Moderate"
			conflictThreatLbl.TextColor3 = Color3.fromRGB(220, 180, 80)
		else
			conflictThreatLbl.Text = "Threat: Low"
			conflictThreatLbl.TextColor3 = Color3.fromRGB(100, 220, 160)
		end

		-- Update mode
		if data.mode then
			currentMode = data.mode
			if data.mode == "observer" then
				modeBtn.Text = "Simulating | Play [F]"
				modeBtn.BackgroundColor3 = COL_BTN_OBSERVER
			else
				modeBtn.Text = "Player | Simulate [F]"
				modeBtn.BackgroundColor3 = COL_BTN
			end
		end

		-- Starving warning
		starvingWarn.Visible = data.starving == true

	elseif data.type == "quests" then
		-- Phase 9: active community callings with live progress
		updateQuestUI(data.quests)

	elseif data.type == "questEvent" then
		-- Phase 9: quest lifecycle notifications
		if data.status == "new" then
			showToast("✧ A new calling: " .. (data.text or ""), Color3.fromRGB(255, 210, 120))
		elseif data.status == "completed" then
			showToast("✧ A calling is fulfilled: " .. (data.text or ""), Color3.fromRGB(120, 230, 150))
		elseif data.status == "expired" then
			showToast("A calling goes unanswered: " .. (data.text or ""), Color3.fromRGB(200, 160, 100))
		end

	elseif data.type == "worldEvent" then
		-- Phase 9: dynamic world event notification
		local eventColors = {
			festival = Color3.fromRGB(255, 200, 100),
			harvest = Color3.fromRGB(140, 220, 100),
			inspiration = Color3.fromRGB(180, 160, 255),
			discovery = Color3.fromRGB(120, 200, 255),
			migrants = Color3.fromRGB(150, 220, 180),
			wanderer = Color3.fromRGB(200, 170, 255),
			blight = Color3.fromRGB(220, 90, 90),
			drought = Color3.fromRGB(230, 150, 70),
		}
		showToast("✦ " .. (data.desc or "Something stirs in the world..."), eventColors[data.eventType] or COL_ACCENT)

	elseif data.type == "frashokereti" then
		updateFrashokereti(data)

	elseif data.type == "frashokeretiAchieved" then
		-- Phase 10: the endgame — a golden renewal washes over the world
		updateFrashokereti({ progress = 1, achieved = true })
		playFrashokeretiCinematic()
		showToast("✦ FRASHOKERETI ✦ The world is made anew — Asha triumphs, Druj dissolves", Color3.fromRGB(255, 230, 150))

	elseif data.type == "actionResult" then
        -- Frequent fieldwork feedback lives in the persistent contextual prompt,
        -- not a large overlay that hides the terrain while the mouse is held.
        if data.action~="worldTool" and data.action~="interact" and data.action~="gear" and data.action~="sprint" and data.action~="dropResource" and data.action~="chestTransfer" and data.action~="giveResource" and data.action~="experiment" then
		 if data.success then showToast("✓ " .. (data.message or "Done"), Color3.fromRGB(100, 220, 100))
		 else showToast("✗ " .. (data.message or "Failed"), Color3.fromRGB(220, 100, 100)) end
        end

	elseif data.type == "raid" then
		-- Phase 8.3: Raid notification
		local severity = data.severity or 1
		local severityLabel = "Raid!"
		if severity >= 0.8 then
			severityLabel = "RAID! Major attack!"
		elseif severity >= 0.5 then
			severityLabel = "Raid! Raiders strike the settlement!"
		end
		local msg = severityLabel .. " Lost: " .. (data.woodStolen or 0) .. "W " .. (data.foodStolen or 0) .. "F " .. (data.stoneStolen or 0) .. "S"
		if data.guards and data.guards > 0 then
			msg = msg .. " (" .. data.guards .. " guard(s) on duty)"
		end
		showToast(msg, Color3.fromRGB(220, 80, 60))
		lastRaidInfo = {
			wood = data.woodStolen or 0,
			food = data.foodStolen or 0,
			stone = data.stoneStolen or 0,
			guards = data.guards or 0,
			severity = severity,
		}
		conflictRaidLbl.Text = "Last raid: -W" .. lastRaidInfo.wood .. "/F" .. lastRaidInfo.food .. "/S" .. lastRaidInfo.stone
		conflictRaidLbl.TextColor3 = Color3.fromRGB(220, 120, 80)

	elseif data.type == "ritual" then
		-- Phase 8.4: Ritual performed notification
		local rtype = data.ritualType or "unknown"
		local labels = {
			blessing = "Blessing",
			harvest = "Harvest Rite",
			protection = "Protection Ward",
			unity = "Unity Ceremony",
		}
		local label = labels[rtype] or rtype
		showToast(data.performer .. " performed a " .. label, Color3.fromRGB(180, 160, 255))

	elseif data.type == "modeChange" then
		currentMode = data.mode or "active"
		if currentMode == "observer" then
			modeBtn.Text = "Simulating | Play [F]"
			modeBtn.BackgroundColor3 = COL_BTN_OBSERVER
			showToast("Observer mode: AI controls your HeelKawnian", Color3.fromRGB(180, 140, 220))
		else
			modeBtn.Text = "Player | Simulate [F]"
			modeBtn.BackgroundColor3 = COL_BTN
			showToast("Active mode: You control your HeelKawnian", Color3.fromRGB(100, 220, 180))
		end
	elseif data.type == "gameMode" then
		-- Game Modes (Phase 11.4): world difficulty preset changed by the server owner
		showToast("World mode: " .. (data.name or data.mode or "Settlement"), Color3.fromRGB(255, 200, 80))
	elseif data.type == "weather" then
		updateWeatherDisplay(data.weather)
	elseif data.type == "stormDamage" then
		showToast("Storm damages settlement: -" .. (data.wood or 0) .. " wood, -" .. (data.food or 0) .. " food", Color3.fromRGB(200, 100, 220))
	elseif data.weather then
		-- Main state update includes weather
		updateWeatherDisplay(data.weather)
		if data.timeOfDay then
			updateTimeDisplay(data.timeOfDay)
		end
		if data.knowledgePoints then
			updateKnowledgeDisplay(data.knowledgePoints, data.unlockedInnovations)
		end
		if data.quests then
			updateQuestUI(data.quests)
		end
	end
end)

-- ================= KEYBOARD SHORTCUTS =================
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or UserInputService:GetFocusedTextBox() then return end

	if input.KeyCode == Enum.KeyCode.F then
		screenGui.Parent.HeelKawnUINavigation:Fire("Close")
		playerActionEvent:FireServer("toggleMode")
	end
	if input.KeyCode == Enum.KeyCode.T then
		screenGui.Parent.HeelKawnUINavigation:Fire("Journal:Social")
	end
	if input.KeyCode == Enum.KeyCode.Y then
		screenGui.Parent.HeelKawnUINavigation:Fire("Journal:Market")
	end
	if input.KeyCode == Enum.KeyCode.G then
		screenGui.Parent.HeelKawnUINavigation:Fire("Journal:Conflict")
	end
	if input.KeyCode == Enum.KeyCode.R then
		screenGui.Parent.HeelKawnUINavigation:Fire("Journal:Ritual")
	end
	if input.KeyCode == Enum.KeyCode.J then
		screenGui.Parent.HeelKawnUINavigation:Fire("Journal:Callings")
	end
end)

task.defer(function()
 local status=Instance.new("TextLabel"); status.Name="HeelKawnStartupStatus"; status.Size=UDim2.fromOffset(390,56); status.AnchorPoint=Vector2.new(0.5,0); status.Position=UDim2.new(0.5,0,0,108); status.BackgroundColor3=COL_BG; status.BackgroundTransparency=0.15; status.TextColor3=COL_TEXT; status.TextWrapped=true; status.Font=Enum.Font.Gotham; status.TextSize=14; status.Parent=screenGui
 local function refresh()
  local phase=workspace:GetAttribute("HeelKawnStartup") or "Connecting to server"
  local err=workspace:GetAttribute("HeelKawnStartupError") or ""
  status.Visible=phase~="Running" or err~=""
  status.Text="HeelKawn: "..phase..(err~="" and ("\n"..string.sub(err,1,180)) or "")
 end
 workspace:GetAttributeChangedSignal("HeelKawnStartup"):Connect(refresh)
 workspace:GetAttributeChangedSignal("HeelKawnStartupError"):Connect(refresh); refresh()
end)
-- S2.0: survival HUD lives in a separate function scope.
task.defer(function()
 local mouse=player:GetMouse()
 mouse.TargetFilter=player.Character
 player.CharacterAdded:Connect(function(character) mouse.TargetFilter=character end)
 local dark=Color3.fromRGB(17,36,37); local cell=Color3.fromRGB(39,62,57); local gold=Color3.fromRGB(239,193,116)
 local cream=Color3.fromRGB(230,230,219); local muted=Color3.fromRGB(163,174,166)
 local items={{"rawhide","Rawhide",10},{"leather","Worked leather",10},{"dressedStone","Dressed stone",10},{"kit_wooden_step","Wooden step block",5},{"kit_tall_wall","Hall wall 8x12",5},{"kit_tall_door","Hall doorway 8x12",5},{"kit_tall_post","Hall post 12 high",5},{"kit_tall_roof","Hall roof 8x8",5},{"tyarohan","Tyarohan flower",10},{"tyarohanSeeds","Tyarohan seed",20},{"tyarohanRemedy","Tyarohan remedy",5},{"kit_grand_floor","Floor 16x16",5},{"kit_grand_foundation","Foundation 16x16",5},{"kit_grand_stone_foundation","Stone foundation 16x16",5},{"kit_grand_wall","Wall 16x12",5},{"kit_grand_roof","Roof 16x16",5},{"kit_grand_door","Door wall 16x12",5},{"kit_grand_post","Post 12 high",5},{"kit_grand_beam","Beam 16 long",5},{"kit_door_wall","Door wall",5},{"kit_wide_floor","Wide floor",5},{"kit_wide_foundation","Wide wood foundation",5},{"kit_wide_stone_foundation","Wide stone foundation",5},{"kit_full_wall","Full wall",5},{"kit_wide_roof","Wide roof",5},{"kit_wooden_foundation","Wood foundation",5},{"kit_stone_foundation","Stone foundation",5},{"kit_wooden_floor","Wood floor",5},{"kit_wooden_post","Wood post",5},{"kit_wooden_wall","Wood wall",5},{"kit_wooden_wall_upper","Upper wall",5},{"kit_wooden_beam","Wood beam",5},{"kit_roof_section","Roof section",5},{"kit_roof_tile","Square roof",5},{"kit_wooden_plank","Wood plank",5},{"kit_rope_binding","Binding",5},{"kit_workbench","Workbench",5},{"kit_hearth","Cooking hearth",5},{"kit_bed","Bed",5},{"kit_garden_bed","Garden bed",5},{"kit_chest","Chest",5},{"kit_well","Well head",5},{"water","Water",10},{"crystal","Mineral crystal",10},{"wood","Wood",10},{"stone","Stone",10},{"berries","Red berries",10},{"sunlightBerries","Golden sunlight berries",10},{"lunarBerries","Silver lunar berries",10},{"food","Prepared food",10},{"treeSeeds","Tree seeds",20},{"berrySeeds","Red berry bush seeds",20},{"tikiKit","Standing torch kit",5},{"brazierKit","Brazier kit",3},{"earth","Earth",10},{"fiber","Bark fiber",20},{"torch","Torch",5},{"basicPack","Basic backpack",1},{"minerPack","Miner backpack",1},{"farmerPack","Farmer backpack",1},{"hk_waterskin","Wayfarer Waterskin",3},{"hk_traveler_bedroll","Traveler Bedroll",2},{"hk_seed_satchel","Seedkeeper Satchel",3},{"hk_herbalist_mortar","Herbalist Mortar",2},{"hk_fishing_creel","Riverfolk Fishing Creel",3},{"hk_ironwood_hatchet","Ironwood Hatchet",1},{"hk_miner_pick","Miner Pick",1},{"hk_weaver_frame","Weaver Frame",1},{"hk_potter_wheel","Potter Wheel",1},{"hk_hearthsmith_forge","Hearthsmith Forge",1},{"hk_merchant_balance","Merchant Balance",1},{"hk_accord_scroll","Accord Scroll",2},{"hk_frontier_compass","Frontier Compass",1},{"hk_chronicle_journal","Living Chronicle Journal",1},{"hk_council_signet","Council Signet",1},{"hk_suryael_sunshard","Suryael Sunshard",1},{"hk_chandrael_moon_vessel","Chandrael Moon Vessel",1},{"hk_amarith_witness_feather","Amarith Witness Feather",1},{"hk_veil_wayfinder","Veil Wayfinder",1},{"hk_echo_memory_prism","Echo Memory Prism",1},{"hk_bedroll","Bedroll",2},{"hk_bread","Bread",4},{"hk_campfire","Campfire",2},{"hk_clay_pot","Clay pot",4},{"hk_hand_cart","Hand cart",1},{"hk_harvest_basket","Harvest basket",3},{"hk_heartwood_staff","Heartwood staff",1},{"hk_herb_bundle","Herb bundle",4},{"hk_stone_axe","Stone axe",1},{"hk_stone_pickaxe","Stone pickaxe",1},{"hk_sunmoon_lantern","Sun/Moon lantern",3},{"hk_taur_coin","Taur coin",10},{"hk_water_bucket","Water bucket",3},{"hk_water_gourd","Water gourd",4},{"hk_amber_lantern","Amber lantern",5},{"hk_oak_barrel","Oak barrel",2},{"hk_trade_crate","Trade crate",2},{"hk_travel_chest","Travel chest",3}}

 local cropReleaseToken=nil
 local inv={}; local used,capacity=0,6; local lit=1; local selected=1; local assigned={"hands","empty","empty","empty","empty","empty","empty","empty"}; local angle=0; local armed=nil; local observing=false; local result=""; local lastAction=0
 local function rounded(obj,n) local r=Instance.new("UICorner"); r.CornerRadius=UDim.new(0,n or 6); r.Parent=obj end
 local function frame(name,parent,x,y,w,h)
  local f=Instance.new("Frame"); f.Name=name; f.Position=UDim2.fromOffset(x,y); f.Size=UDim2.fromOffset(w,h); f.BackgroundColor3=dark; f.BackgroundTransparency=0.05; f.BorderSizePixel=0; f.Parent=parent; rounded(f,8)
  if w>=400 and h>=40 then
   local rim=Instance.new("UIStroke");rim.Color=Color3.fromRGB(141,158,122);rim.Transparency=.52;rim.Parent=f
  end
  return f
 end
 local function label(parent,txt,x,y,w,h,sz)
  local l=Instance.new("TextLabel"); l.Position=UDim2.fromOffset(x,y); l.Size=UDim2.fromOffset(w,h); l.BackgroundTransparency=1; l.Text=txt; l.TextColor3=cream; l.Font=Enum.Font.Gotham; l.TextSize=math.max(14,sz or 16); l.TextWrapped=true; l.Parent=parent; return l
 end
 local function button(parent,txt,x,y,w,h,fn)
  local b=Instance.new("TextButton"); b.Position=UDim2.fromOffset(x,y); b.Size=UDim2.fromOffset(w,h); b.BackgroundColor3=cell; b.TextColor3=cream; b.Font=Enum.Font.GothamMedium; b.TextSize=15; b.TextWrapped=true; b.Text=txt; b.BorderSizePixel=0; b.Parent=parent; rounded(b); b.Activated:Connect(fn); return b
 end
 -- Contextual, noninteractive tooltip layer. Keep the cursor and clicks on the original control.
 local tipGui=Instance.new("ScreenGui"); tipGui.Name="HeelKawnTooltips"; tipGui.IgnoreGuiInset=true; tipGui.ResetOnSpawn=false; tipGui.DisplayOrder=40; tipGui.Parent=screenGui.Parent
 local tip=frame("ItemTip",tipGui,0,0,340,116); tip.BackgroundTransparency=0; tip.Visible=false; tip.Active=false
 local tipTitle=label(tip,"",12,7,316,25,17); tipTitle.TextColor3=gold; tipTitle.TextXAlignment=Enum.TextXAlignment.Left
 local tipBody=label(tip,"",12,32,316,77,15); tipBody.TextXAlignment=Enum.TextXAlignment.Left; tipBody.TextYAlignment=Enum.TextYAlignment.Top
 local hoverOwner=nil; local hoverText=nil
 local function hideTip() hoverOwner=nil; hoverText=nil; tip.Visible=false end
 local function attachTip(buttonObj,describe)
  buttonObj.MouseEnter:Connect(function() hoverOwner=buttonObj; hoverText=describe end)
  buttonObj.MouseLeave:Connect(function() if hoverOwner==buttonObj then hideTip() end end)
  buttonObj.Destroying:Connect(function() if hoverOwner==buttonObj then hideTip() end end)
 end
 local function updateTip()
  if not hoverOwner or not hoverOwner.Parent or not screenGui.Enabled then hideTip(); return end
  local node=hoverOwner
  while node and node~=screenGui do if node:IsA("GuiObject") and not node.Visible then hideTip(); return end; node=node.Parent end
  if node~=screenGui then hideTip(); return end
  local p=UserInputService:GetMouseLocation(); local pos=hoverOwner.AbsolutePosition+game:GetService("GuiService"):GetGuiInset(); local sz=hoverOwner.AbsoluteSize
  if p.X<pos.X or p.Y<pos.Y or p.X>pos.X+sz.X or p.Y>pos.Y+sz.Y then hideTip(); return end
  local camera=workspace.CurrentCamera; if not camera then hideTip(); return end
  local view=camera.ViewportSize; local tw=math.min(340,math.max(120,view.X-16)); local th=132
  tip.Size=UDim2.fromOffset(tw,th); tipTitle.Size=UDim2.fromOffset(tw-24,25); tipBody.Size=UDim2.fromOffset(tw-24,94)
  local x=p.X+16; if x+tw>view.X-8 then x=p.X-tw-16 end
  local y=p.Y+20; if y+th>view.Y-8 then y=p.Y-th-12 end
  tip.Position=UDim2.fromOffset(math.clamp(x,8,math.max(8,view.X-tw-8)),math.clamp(y,8,math.max(8,view.Y-th-8)))
  local name,body=hoverText(); tipTitle.Text=name; tipBody.Text=body; tip.Visible=true
 end
 local itemDescriptions={sunlightBerries="Golden berries native to the Sun Tree island. Restores food and energy.",lunarBerries="Silver berries native to the Moon Tree island. Restores food and energy.",tyarohan="A luminous violet-blue night flower. Its petals can be ground at a workbench.",tyarohanSeeds="Sow in fertile exposed soil. Blooms at night.",tyarohanRemedy="Prepared Tyarohan. Select and click to consume, then rest in a bed. That which gives itself so another may rise.",hands="Interact with resources, furniture and people. Aim at an object and press E.",tool="Stone tools allow mining and rock excavation. Tools wear down with use.",wood="Timber for construction, tools, fuel and crafting.",stone="Build foundations, make stone tools or create a longer-lasting brazier.",berries="Eat to restore food. Harvesting also yields berry seeds for garden beds.",food="Food restores hunger. Select and click to eat.",treeSeeds="Plant in suitable exposed soil to grow a timber-producing tree.",berrySeeds="Plant on suitable exposed soil by selecting the seed in your hotbar and clicking. Or sow in a completed garden bed with E.",tikiKit="A crafted standing torch. Select in your hotbar, then aim and place.",brazierKit="A crafted brazier. Select in your hotbar, then place it on level ground.",earth="Recovered soil. Select and click an exposed terrain face to add a new cell, or restore an excavation.",fiber="Bark fiber for backpacks, beds and hafted tools.",torch="Portable light. Select and click to light or stow it. Fuel is limited."}
 local toolDescriptions={ ["Door wall"]="Full-height wall with a hinged door. Snap to a floor edge or adjacent wall. Aim and press E to open or close.", ["Square roof"]="A four-stud roof tile that matches wooden floors. Snap onto a completed wall or post with standing headroom.", ["Well head"]="Build beside an excavated vertical shaft that reaches real surveyed underground water. Finish and press E to draw water.",
 ["Upper wall"]="A two-stud wall extension. Snap on top of a standard wall to support a roof with adult headroom.",
  ["Floor (8x8)"]="An 8 x 8 wooden walking surface. Place on level terrain or supports.", ["Wall (full height)"]="An 8-stud wide, 6-stud tall wall that meets the roof directly.", ["Roof (8x8)"]="A broad roof panel supported by full walls or posts. Leave an entrance.", ["Post"]="A vertical 6-stud timber support for beams and roofs.", ["Wall"]="A 4-stud wooden barrier for enclosure and weather protection. Leave room for an entrance.", ["Beam"]="A horizontal 6-stud timber support spanning other components.", ["Roof"]="Overhead protection from weather. Needs supports and enough standing clearance.", ["Foundation"]="A stone base on terrain that supports other components.", ["Plank"]="A small timber surface for detail work. Not a load-bearing support in this build.", ["Binding"]="A lashing for attaching to a completed component. Structural strength is still simplified.", ["Work / finish"]="Aim at an unfinished component and click to advance its construction. Repeat until complete.", ["Excavate"]="Dig a terrain cell. Shovel speeds soil work; pickaxe mines rock. E gathers trees and bushes.", ["Backfill"]="Place a new earth cell against solid terrain, or restore a previous excavation.", ["Plant tree"]="Use a seed on clear soil. The sapling grows and later provides timber.", ["Tiki torch"]="Craft a standing torch kit from 3 wood in Craft items. Place the kit, then refuel with wood when extinguished.", ["Brazier"]="Craft a brazier kit using 3 stone and 1 wood. Place the kit for longer-lasting fire and warmth.", ["Refuel light"]="Aim at a standing light and use wood to replenish its fuel.", ["Remove own"]="Remove a component you own, subject to support and server validation.", ["Workbench"]="Craft into inventory, select and place it on suitable ground or a completed base. Press E for crafting and tool repair.", ["Bed"]="Rest over several ticks to restore energy, using a small amount of food. Reach the bed and press E.", ["Garden bed"]="Finish, sow a berry seed, wait for the crop, then harvest with E."}
 task.spawn(function() for _=1,10 do local ok=pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false) end); if ok then break end; task.wait(0.5) end end)
 local bar=frame("SurvivalHotbar",screenGui,0,0,636,58); bar.AnchorPoint=Vector2.new(0.5,1); bar.Position=UDim2.new(0.5,0,1,-12)
 local info=label(bar,"E  Interact     I  Pack     C  Craft     B  Plans     N  Field book     H  Guide",8,2,620,17,11); info.TextColor3=muted
 local hud=frame("SurvivalNeeds",screenGui,0,0,636,42); hud.AnchorPoint=Vector2.new(0,1); hud.Position=UDim2.new(0,16,1,-70)
 local meters={}
 for i,entry in ipairs({{"Health",Color3.fromRGB(180,76,74)},{"Energy",Color3.fromRGB(208,173,73)},{"Food",Color3.fromRGB(99,164,96)},{"Warmth",Color3.fromRGB(202,124,65)}}) do
  local x=8+(i-1)*157
  local text=label(hud,entry[1],x,4,149,17,12); text.TextXAlignment=Enum.TextXAlignment.Left
  local track=frame(entry[1].."Track",hud,x,25,149,9); track.BackgroundColor3=cell
  local fill=frame("Fill",track,0,0,149,9); fill.BackgroundColor3=entry[2]; fill.BackgroundTransparency=0
  meters[i]={text=text,fill=fill,name=entry[1]}
 end
 local function meter(i,value) local m=meters[i]; value=math.clamp(value or 0,0,1); m.fill.Size=UDim2.new(value,0,1,0); m.text.Text=m.name.."  "..math.floor(value*100).."%";m.text.TextColor3=value<.2 and Color3.fromRGB(244,142,105) or cream end
 local prompt=label(screenGui,"",0,0,600,80,14); prompt.Name="InteractionPrompt"; prompt.AnchorPoint=Vector2.new(0.5,1); prompt.Position=UDim2.new(0.5,0,1,-128); prompt.TextStrokeTransparency=0.35
 local slots={}; local pack=frame("PersonalPack",screenGui,0,0,528,440); pack.AnchorPoint=Vector2.new(0.5,0.5); pack.Position=UDim2.fromScale(0.5,0.48); pack.Visible=false; pack.Active=true; pack.ZIndex=30
 local heading=label(pack,"PERSONAL INVENTORY",14,8,263,28,19); heading.TextColor3=gold; heading.TextXAlignment=Enum.TextXAlignment.Left
 do
  local panel=frame("TaurLedger",pack,10,40,508,392)
  panel.ZIndex=65;panel.Active=true;panel.Visible=false
  local title=label(panel,"Sanctuary receipts",12,6,482,26,17)
  title.ZIndex=66;title.TextColor3=gold;title.Size=UDim2.fromOffset(368,26)
  local updatePrices=button(panel,"Refresh",395,6,100,26,function() playerActionEvent:FireServer("sanctuaryWallet") end)
  updatePrices.ZIndex=68
  local rows=Instance.new("ScrollingFrame")
  rows.Size=UDim2.fromOffset(482,342);rows.Position=UDim2.fromOffset(13,38);rows.ZIndex=66
  rows.BackgroundTransparency=1;rows.ScrollBarThickness=5;rows.CanvasSize=UDim2.new()
  rows.AutomaticCanvasSize=Enum.AutomaticSize.Y;rows.Parent=panel
  local content=label(rows,"",0,0,470,0,14)
  content.ZIndex=67;content.AutomaticSize=Enum.AutomaticSize.Y;content.TextXAlignment=Enum.TextXAlignment.Left
  local wallet=button(pack,"Taur",280,8,144,28,function()
   panel.Visible=not panel.Visible
   if panel.Visible then playerActionEvent:FireServer("sanctuaryWallet") end
  end)
  wallet.ZIndex=38;wallet.TextColor3=gold;wallet.Visible=false
  local toast=label(screenGui,"",0,0,420,52,16)
  toast.Name="TaurReceipt";toast.AnchorPoint=Vector2.new(.5,0);toast.Position=UDim2.fromScale(.5,.2)
  toast.BackgroundColor3=cell;toast.BackgroundTransparency=.06;toast.Visible=false;toast.ZIndex=70;rounded(toast)
  local serial=0
  local function hide()
   panel.Visible=false;wallet.Visible=false;toast.Visible=false;content.Text="";wallet.Text="Taur"
  end
  player:GetAttributeChangedSignal("HeelKawnObserverMode"):Connect(hide)
  pack:GetPropertyChangedSignal("Visible"):Connect(function() if not pack.Visible then panel.Visible=false end end)
  civDataEvent.OnClientEvent:Connect(function(data)
   if type(data)~="table" then return end
   if player:GetAttribute("HeelKawnObserverMode")==true then hide();return end
   if data.type=="playerState" then
    if type(data.sanctuaryBalance)=="number" then
     wallet.Visible=true;wallet.Text=tostring(data.sanctuaryBalance).." Taur  /  Log"
    end
    return
   end
   if data.type~="sanctuaryWallet" then return end
   wallet.Visible=true;wallet.Text=tostring(data.balance).." Taur  /  Log"
   title.Text=data.balance.." Taur    /    "..data.stored.." wood stored"
   title.TextColor3=data.mismatch and Color3.fromRGB(255,155,123) or gold
   local text={}
   if data.market then table.insert(text,data.market.."\n") end
   if data.order then table.insert(text,data.order.."\n") end
   for _,row in ipairs(data.receipts or {}) do
    table.insert(text,string.format("Tick %d    %s    %s    %d Taur remaining",row.tick,row.place,string.format("%+d Taur",row.delta),row.balance))
    table.insert(text,row.summary.."    "..row.goods.."\n")
   end
   content.Text=#text>0 and table.concat(text,"\n") or "No receipts yet. Sell wood, stone, berries or fiber at the market to earn Taur."
   rows.CanvasPosition=Vector2.zero
   if data.message then
    serial+=1;local token=serial
    toast.Text=data.message.."\nBalance   "..data.balance.." Taur";toast.Visible=true
    task.delay(3,function() if serial==token then toast.Visible=false end end)
   end
  end)
 end
 local cap=label(pack,"Pockets | 0 / 6 slots",14,40,500,24,14); cap.TextXAlignment=Enum.TextXAlignment.Left
 local scroll=Instance.new("ScrollingFrame"); scroll.Size=UDim2.fromOffset(500,196); scroll.Position=UDim2.fromOffset(14,70); scroll.BackgroundTransparency=1; scroll.BorderSizePixel=0; scroll.ScrollBarThickness=4; scroll.CanvasSize=UDim2.new(); scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y; scroll.ScrollingDirection=Enum.ScrollingDirection.Y; scroll.Parent=pack
 local layout=Instance.new("UIGridLayout"); layout.CellSize=UDim2.fromOffset(94,58); layout.CellPadding=UDim2.fromOffset(5,5); layout.SortOrder=Enum.SortOrder.LayoutOrder; layout.Parent=scroll
 local possessions={counts={},seen=false,drag=nil,chest=nil,packRows={},manualEmpty={},manualBindings={},waiting={}}
 local function act(action,...)
  if workspace:GetAttribute("HeelKawnActionsReady")~=true then return end
  if action=="experiment" and (player:GetAttribute("HeelKawnCraftSteps") or 0)>0 then return end
  if observing and not (action=="sprint" and select(1,...)==false) then return end
  local a=table.pack(...); local i,r
  if action=="dropResource" then i,r=1,3 elseif action=="giveResource" then i,r=2,4 elseif action=="chestTransfer" and a[2]=="deposit" then i,r=3,5 end
  if i and type(a[i])=="string" then local base,id=a[i]:match("^(tool:[^|]+)|(.+)$"); if base then a[i]=base; a[r]=id; a.n=math.max(a.n,r) end end
  if action=="repair" and type(a[1])=="string" then local base,id=a[1]:match("^([^|]+)|(.+)$"); if base then a[1]=base; a[2]=id; a.n=math.max(a.n,2) end end
  playerActionEvent:FireServer("playerAction",action,table.unpack(a,1,a.n))
 end
 local function gear(recipe) act("gear",recipe) end
 possessions.chestPane=frame("ChestPane",pack,14,270,500,145); possessions.chestPane.Visible=false; possessions.chestPane.ZIndex=35
 possessions.chestTitle=label(possessions.chestPane,"SHARED CHEST",4,0,310,24,14); possessions.chestTitle.TextColor3=gold; possessions.chestTitle.TextTruncate=Enum.TextTruncate.AtEnd
 possessions.depositButton=button(possessions.chestPane,"Deposit selected",318,0,178,24,function() possessions.depositSelected() end); possessions.depositButton.ZIndex=36
 possessions.chestScroll=Instance.new("ScrollingFrame"); possessions.chestScroll.Size=UDim2.fromOffset(490,112); possessions.chestScroll.Position=UDim2.fromOffset(4,27); possessions.chestScroll.BackgroundTransparency=1; possessions.chestScroll.ScrollBarThickness=4; possessions.chestScroll.AutomaticCanvasSize=Enum.AutomaticSize.Y; possessions.chestScroll.CanvasSize=UDim2.new(); possessions.chestScroll.Parent=possessions.chestPane
 possessions.chestGrid=Instance.new("UIGridLayout"); possessions.chestGrid.CellSize=UDim2.fromOffset(94,50); possessions.chestGrid.CellPadding=UDim2.fromOffset(4,4); possessions.chestGrid.Parent=possessions.chestScroll
 possessions.instructions=label(pack,"Select an item or drag to a hotbar slot. Mouse: drag outside to drop; Shift-drag to give. Touch: use the explicit Drop button. I/U closes.",14,274,500,65,14); possessions.instructions.TextColor3=muted
 possessions.dropButton=button(pack,"Drop selected stack",14,350,240,36,function() act("dropResource",assigned[selected],1000) end)
 possessions.clearButton=button(pack,"Clear selected hotbar slot",268,350,246,36,function() if not observing and selected>1 then possessions.manualEmpty[assigned[selected]]=true; possessions.manualBindings[assigned[selected]]=nil; possessions.waiting[assigned[selected]]=nil; assigned[selected]="empty"; possessions.dirty=true end end)
 possessions.repairButton=button(pack,"Repair selected tool (workbench)",14,389,500,24,function()
  local key=assigned[selected]; if key:sub(1,5)=="tool:" then act("repair",key:sub(6)) else possessions.feedback.Text="Select a tool first" end
 end)
 possessions.feedback=label(pack,"",14,415,500,23,14); possessions.feedback.TextColor3=gold

 local fieldNames={stoneSpear="Hunting spear",stoneAxe="Stone axe",stoneSickle="Stone sickle",woodLeveler="Ground leveler",woodShovel="Wooden shovel",woodPickaxe="Wooden pickaxe",woodHoe="Wooden hoe / plow",stoneShovel="Stone shovel",stonePickaxe="Stone pickaxe",stoneHoe="Stone hoe / plow",stone="Stone tool",hafted="Hafted tool"}
 local function toolKey(t) return "tool:"..tostring(t.type or "stone")..(t.id and ("|"..t.id) or "") end
 function possessions.toolRecord(key) for _,t in ipairs(inv.tools or {}) do if toolKey(t)==key then return t end end end
 function possessions.toolMode(token) local kind=token:match("^([^|]+)|") or token; return kind=="stoneSpear" and "wildlife" or (kind=="stoneAxe" or kind=="stoneSickle") and "vegetation" or (kind=="woodLeveler" and "level" or (kind:find("Hoe",1,true) and "till" or "excavate")) end
 possessions.condition=label(bar,"",8,-31,620,18,12); possessions.condition.Visible=false
 possessions.conditionTrack=frame("EquipmentCondition",bar,8,-11,620,5); possessions.conditionTrack.Visible=false
 possessions.conditionFill=frame("Fill",possessions.conditionTrack,0,0,620,5); possessions.conditionFill.BackgroundColor3=Color3.fromRGB(120,184,122)
 function possessions.conditionRefresh()
  local key=assigned[selected]; local t=possessions.toolRecord(key); local value,max,name
  if t then value=t.durability or 0; max=t.maxDurability or math.max(1,value); name=fieldNames[t.type] or t.type
  elseif key=="carriedTorch" then value=inv.torchFuel or 0; max=2700; name=possessions.torchBurning and "Torch burning" or "Torch equipped / stowed (fuel)"
  elseif key=="torch" and (inv.torch or 0)>0 then value=2700; max=2700; name="Unlit torch (fuel)" end
  local visible=value~=nil and not observing; possessions.condition.Visible=visible; possessions.conditionTrack.Visible=visible
  if visible then local ratio=math.clamp(value/math.max(1,max),0,1); possessions.condition.Text=name.." | "..math.floor(value).." / "..max.." | "..math.floor(ratio*100).."%"; possessions.conditionFill.Size=UDim2.new(ratio,0,1,0) end
 end
 local function amount(key)
  if key=="hands" then return 1 elseif key=="empty" or key=="tool" then return 0
  elseif type(key)=="string" and key:sub(1,9)=="rootball:" then for _,r in ipairs(inv.rootballs or {}) do if "rootball:"..r.identity==key then return 1 end end; return 0
  elseif type(key)=="string" and key:sub(1,5)=="tool:" then local n=0; for _,t in ipairs(inv.tools or {}) do if toolKey(t)==key then n+=1 end end; return n
  elseif key=="torch" then return inv.torch or 0 elseif key=="carriedTorch" then return (inv.torchFuel or 0)>0 and 1 or 0
  elseif key=="food" then return inv.food or 0 end
  return inv[key] or 0
 end
 for _,row in ipairs(items) do if row[1]:sub(1,4)=="kit_" then itemDescriptions[row[1]]="Legacy component retained from your save. Village plans accept matching furniture kits." end end
 itemDescriptions.rawhide="Recovered alongside food when there is carrying space. Work at a completed workbench with 1 wood."
 itemDescriptions.leather="Worked hide. Two leather and two wood make a backpack at a completed workbench. Can be stored or exchanged."
 itemDescriptions.tanHide="Work 1 rawhide and 1 wood into 1 leather at a completed workbench."
 itemDescriptions.leatherPack="Use 2 leather and 2 wood at a completed workbench to make a basic backpack. Equip it for 14 slots."
 itemDescriptions.basicPack="Wear a basic backpack for 14 inventory slots. Assign and click to equip."
 itemDescriptions.minerPack="14 slots; triple stone and earth stack sizes; lower excavation fatigue and more stone per node. Equip to use."
 itemDescriptions.farmerPack="14 slots; triple seed and food stack sizes; increased garden harvest and faster cultivated berry growth. Equip to use."
 toolDescriptions["Upgrade stone"]="Aim at your completed wooden structural piece. Replace its material with stone without moving it; costs twice the original timber cost in stone (minimum 2)."
 toolDescriptions["Wood foundation"]="Wooden base, supports walls and floors; 2 wood. Stone foundation is stronger."
 toolDescriptions["Stone foundation"]="Stone base with more durability; 2 stone."
 toolDescriptions["Sow red berry"]="Plant a red berry seed on exposed fertile soil. Tilled soil and the farmer backpack improve growth."
 toolDescriptions["Till soil"]="Prepare fertile soil with a hoe or legacy stone tool; faster crop establishment."
 toolDescriptions["Survey water"]="Use mining experience and a stone tool to survey a ground column for buried water."
 toolDescriptions["Place rock"]="Add a stone voxel onto a visible solid terrain face using one stone."
 toolDescriptions["Chest"]="Shared physical storage with 12 stack slots. Place the crafted chest, press E, then drag possessions into it or click stored items to withdraw."
 toolDescriptions["Backfill"]="Place an earth voxel onto visible solid terrain using one carried earth."
 for id,name in pairs(fieldNames) do itemDescriptions["tool:"..id]=name..". Select and click terrain to use; E always interacts. Wears with successful work."; itemDescriptions[id]=name..". Craft into inventory; stone upgrades need a visible completed workbench and matching wooden tool." end
 itemDescriptions["tool:stoneSpear"]="Select this spear and click a nearby mature deer to hunt. E observes animals; E recovers fallen deer. Each strike wears the tool; the adult deer reserve is protected."
 itemDescriptions.stoneSpear="Craft a durable hunting spear. Use it only on mature deer within reach; recover food separately."
 itemDescriptions["tool:stoneAxe"]="Click tree to harvest wood. Click again when depleted to fell it and recover material. E harvests without removing."
 itemDescriptions["tool:stoneSickle"]="Click bush to harvest berries. Click again when depleted to remove it. Alt-click uproots the living bush for relocation. E harvests without removing."
 local function titleFor(key) if key=="hands" then return "Hands" elseif key=="empty" then return "Empty" elseif key=="carriedTorch" then return "Fueled torch" elseif key=="tool" then return "Tool" elseif key:sub(1,9)=="rootball:" then return "Berry rootball" elseif key:sub(1,5)=="tool:" then return fieldNames[key:sub(6):match("^[^|]+") or ""] or "Tool" end; for _,row in ipairs(items) do if row[1]==key then return row[2] end end; return key end
 -- Prefer newly acquired items, never replace an occupied manual binding.
 function possessions.sync()
  local keys={}; local present={}
  local function add(key) if not present[key] and amount(key)>0 then present[key]=true; table.insert(keys,key) end end
  for _,t in ipairs(inv.tools or {}) do add(toolKey(t)) end
  for _,r in ipairs(inv.rootballs or {}) do local key="rootball:"..r.identity; itemDescriptions[key]="Living berry bush "..r.identity..". Select and click fertile soil to replant."; add(key) end
  for _,item in ipairs(items) do add(item[1]) end; add("carriedTorch")
  for i=2,8 do
   local key=assigned[i]
   if not present[key] then
    local upgraded=key=="torch" and "carriedTorch" or nil
    local artifact=key:match("^tool:[^|]+|(.+)$"); if artifact then for _,tool in ipairs(inv.tools or {}) do if tool.id==artifact then upgraded=toolKey(tool); break end end end
    if upgraded and present[upgraded] and not table.find(assigned,upgraded) then assigned[i]=upgraded; possessions.manualBindings[upgraded]=possessions.manualBindings[key]; possessions.manualBindings[key]=nil; if selected==i then armed=nil; possessions.dirty=true end
    elseif key~="empty" then assigned[i]="empty"; if selected==i then armed=nil end end
   end
  end
  local function priority(key) return key:sub(1,9)=="rootball:" or key:sub(1,4)=="kit_" or key:sub(1,5)=="tool:" or key=="tikiKit" or key=="brazierKit" or key=="torch" or key=="carriedTorch" or key=="basicPack" or key=="minerPack" or key=="farmerPack" end
  for _,key in ipairs(keys) do
   local fresh=not possessions.seen or amount(key)>(possessions.counts[key] or 0)
   if fresh then possessions.manualEmpty[key]=nil end
   if (fresh or possessions.waiting[key]) and not table.find(assigned,key) and not possessions.manualEmpty[key] then
    local open
    for i=2,8 do if assigned[i]=="empty" then open=i; break end end
    if not open and fresh and priority(key) then
     for i=8,2,-1 do if i~=selected and not priority(assigned[i]) and not possessions.manualBindings[assigned[i]] then open=i; break end end
    end
    if open then assigned[open]=key; possessions.waiting[key]=nil else possessions.waiting[key]=true end
   elseif table.find(assigned,key) then possessions.waiting[key]=nil end
  end
  for key in pairs(possessions.waiting) do if not present[key] then possessions.waiting[key]=nil end end
  possessions.counts={}; for _,key in ipairs(keys) do possessions.counts[key]=amount(key) end; possessions.seen=true
 end
 function possessions.observeInventory(nextInv)
 if not possessions.noticeReady then possessions.noticeReady=true; return end
 local received={}
 for _,row in ipairs(items) do local delta=(nextInv[row[1]] or 0)-(inv[row[1]] or 0); if delta>0 then table.insert(received,"+"..delta.." "..row[2]) end end
 local old,new,oldCounts,newCounts={},{},{},{}; for _,t in ipairs(inv.tools or {}) do oldCounts[t.type]=(oldCounts[t.type] or 0)+1 end; for _,t in ipairs(nextInv.tools or {}) do newCounts[t.type]=(newCounts[t.type] or 0)+1 end; for k,n in pairs(newCounts) do if n>(oldCounts[k] or 0) then table.insert(received,"+"..(n-(oldCounts[k] or 0)).." "..(fieldNames[k] or k)) end end; for _,t in ipairs(inv.tools or {}) do local k=t.type; old[k]=(old[k] or 0)+((t.durability or 0)<=0 and 1 or 0) end
 for _,t in ipairs(nextInv.tools or {}) do local k=t.type; new[k]=(new[k] or 0)+((t.durability or 0)<=0 and 1 or 0) end
 for k,n in pairs(new) do if n>(old[k] or 0) then showToast((fieldNames[k] or k).." worn out — repair at a workbench",Color3.fromRGB(235,154,88)) end end
 if #received>0 then showToast(table.concat(received,"  |  "),Color3.fromRGB(151,213,151)) end
end
 function possessions.refreshDeposit()
  local chest=possessions.chest
  if not chest then return end
  local key=assigned[selected]; local n=amount(key)
  local status=InterfacePolicy.depositStatus(key,n,chest.depositPolicy,#chest.rows,chest.capacity)
  local b=possessions.depositButton
  b.Text=status=="ready" and "Deposit selected" or status=="full" and "Chest full" or status=="restricted" and "Deposits restricted" or "Select an item"
  b.AutoButtonColor=status=="ready"
  b.TextColor3=status=="ready" and cream or muted
  possessions.chestTitle.Text="CHEST #"..chest.id.." | "..#chest.rows.." / "..chest.capacity..(status=="ready" and (" | "..titleFor(key)) or "")
 end
 local function refreshBar()
  if possessions.hearthLoaded and not observing then
   local layout=table.concat(assigned,";").."#"..selected
   if layout~=possessions.barSent then
    possessions.barSent=layout
    playerActionEvent:FireServer("hearthBar",table.clone(assigned),selected)
   end
  end
  for i,b in ipairs(slots) do
   local key=assigned[i]; local n=amount(key); b.BackgroundColor3=i==selected and Color3.fromRGB(75,105,73) or cell
   local mark=b:FindFirstChild("Selected")
   if not mark then mark=Instance.new("Frame");mark.Name="Selected";mark.Size=UDim2.new(1,-14,0,2);mark.Position=UDim2.new(0,7,1,-3);mark.BorderSizePixel=0;mark.BackgroundColor3=gold;mark.Parent=b end
   mark.Visible=i==selected
   b.Text=tostring(i).."  "..(n>0 and (key=="berrySeeds" and "Berry seeds" or (key=="tikiKit" and "Tiki kit" or titleFor(key))) or "Empty").."\n"..(n>0 and key~="hands" and (key=="carriedTorch" and (possessions.torchBurning and "Lit " or "Fuel ")..tostring(inv.torchFuel or 0) or tostring(n)) or "")
   b.TextColor3=n>0 and cream or muted
  end
  possessions.conditionRefresh()
  possessions.refreshDeposit()
  cap.Text=(inv.backpack and ((inv.packKind or "basic").." backpack") or "Pockets").."  |  "..used.." / "..capacity.." slots"..(used>capacity and "  (overloaded)" or "")
 end
 local function selectSlot(i) if observing then return end; selected=i; armed=nil;  result=""; local key=assigned[i]; if amount(key)>0 then
 if key:sub(1,4)=="kit_" then armed={titleFor(key).." / Z rotate","build",key:sub(5)}
 elseif key:sub(1,9)=="rootball:" then armed={"Replant berry bush","plantRootball",key}
 elseif key:sub(1,5)=="tool:" then local id=key:sub(6); armed={titleFor(key),possessions.toolMode(id),id}
 elseif key=="tool" then armed={"Earthwork / mining","excavate","tool"}
 elseif key=="stone" then armed={"Place rock","backfill","stone"}
 else if key=="tikiKit" then armed={"Standing torch","tiki"} elseif key=="brazierKit" then armed={"Brazier","brazier"} elseif key=="berrySeeds" then armed={"Sow red berry","plantBerry"} elseif key=="treeSeeds" then armed={"Plant tree","plant"} elseif key=="earth" then armed={"Place earth","backfill","earth"} end end end; refreshBar() end
 for i=1,8 do local index=i; slots[i]=button(bar,"",8+(i-1)*78,5,73,47,function() selectSlot(index) end); slots[i].InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then possessions.begin(input,{key=assigned[index],slot=index,button=slots[index],amount=1000}) end end); attachTip(slots[i],function() local key=assigned[index]; return titleFor(key), (itemDescriptions[key] or "Select this item.").." Available: "..amount(key) end) end
 local packSignature=""
 local function refreshPack()
  local signature=tostring(inv.packKind)..":"..tostring(used)..":"..tostring(capacity)..":"..tostring(inv.torchEquipped)..":"..math.floor((inv.torchFuel or 0)/10)
  for _,item in ipairs(items) do signature=signature..":"..tostring(inv[item[1]] or 0) end
  for _,t in ipairs(inv.tools or {}) do signature=signature..":"..tostring(t.type)..":"..tostring(t.durability)..":"..tostring(t.id or "legacy")..":"..tostring(t.personalName or "") end
  for _,r in ipairs(inv.rootballs or {}) do signature=signature..":rootball:"..r.identity end
  if signature==packSignature then return end; packSignature=signature
  for _,child in ipairs(scroll:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
  local rows={}
  for _,item in ipairs(items) do
   local n=inv[item[1]] or 0; local limit=item[3]; if inv.backpack and ((inv.packKind=="miner" and (item[1]=="stone" or item[1]=="earth")) or (inv.packKind=="farmer" and (item[1]=="berries" or item[1]=="food" or item[1]=="treeSeeds" or item[1]=="berrySeeds"))) then limit*=3 end; while n>0 do local take=math.min(n,limit); table.insert(rows,{item[1],item[2].."\n"..take,take}); n-=take end
  end
  for _,t in ipairs(inv.tools or {}) do table.insert(rows,{toolKey(t),(t.personalName or titleFor(toolKey(t))).."\n"..math.floor(t.durability or 0).."/"..tostring(t.maxDurability or "?").." durability",1,t.id or t.durability,t}) end
  for _,r in ipairs(inv.rootballs or {}) do table.insert(rows,{"rootball:"..r.identity,"Living berry bush\n"..r.identity,1}) end
  if (inv.torchFuel or 0)>0 then table.insert(rows,{"carriedTorch",(possessions.torchBurning and "Lit torch" or (inv.torchEquipped and "Equipped torch (unlit)" or "Stowed torch")).."\nFuel "..inv.torchFuel,1}) end
  for i=1,math.min(100,math.max(capacity,#rows)) do
   local row=rows[i]; local b=button(scroll,row and row[2] or "",0,0,94,58,function() if row then possessions.clickKey(row[1]) end end); if row then b.InputBegan:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then possessions.begin(input,{key=row[1],button=b,amount=row[3],durability=row[4]}) end end) end; b.LayoutOrder=i; if not row then b.BackgroundColor3=Color3.fromRGB(29,32,31) else attachTip(b,function() return titleFor(row[1]),(itemDescriptions[row[1]] or "Personal possession.")..(row[5] and (" | Name: "..tostring(row[5].personalName or "Unnamed").." | Maker: "..tostring(row[5].creator or "Unknown").." | ID: "..tostring(row[5].id or "Legacy").." | Repairs: "..tostring(row[5].repairs or 0)) or "").." Tap or click to select; drag to a hotbar slot. Mouse dragging can also drop items." end) end
  end
 end
 scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
  if possessions.drag and possessions.drag.touch and not possessions.drag.slot then possessions.drag=nil; if possessions.ghost then possessions.ghost.Visible=false end end
 end)
 function possessions.inside(obj,pos)
  if not obj or not obj.Visible then return false end; local a,s=obj.AbsolutePosition,obj.AbsoluteSize; pos=pos-game:GetService("GuiService"):GetGuiInset(); return pos.X>=a.X and pos.Y>=a.Y and pos.X<a.X+s.X and pos.Y<a.Y+s.Y
 end
 function possessions.begin(input,data)
  if observing or possessions.drag then return end
  data.touch=input.UserInputType==Enum.UserInputType.Touch; data.input=input
  data.start=data.touch and Vector2.new(input.Position.X,input.Position.Y) or UserInputService:GetMouseLocation(); possessions.drag=data; hideTip()
 end
 function possessions.assign(key,index)
  if observing then return end
  if key=="hands" or key=="empty" or index==1 then return end
  local old=table.find(assigned,key); if old and old~=index then assigned[old]=assigned[index] end
  assigned[index]=key; possessions.manualEmpty[key]=nil; possessions.manualBindings[key]=true; possessions.waiting[key]=nil; selectSlot(index)
 end
 function possessions.clickKey(key)
  if observing then possessions.feedback.Text=titleFor(key).." | "..tostring(amount(key));return end
  if key=="empty" or key=="hands" then return end
  local index=table.find(assigned,key)
  if not index then for i=2,8 do if assigned[i]=="empty" then index=i; break end end end
  index=index or (selected>1 and selected or 2); possessions.assign(key,index)
 end
 function possessions.depositSelected()
  if observing or not pack.Visible or not possessions.chest or possessions.drag then return end
  local key=assigned[selected]; local chest=possessions.chest
  local status=InterfacePolicy.depositStatus(key,amount(key),chest.depositPolicy,#chest.rows,chest.capacity)
  if status~="ready" then possessions.feedback.Text=status=="full" and "Chest is full" or status=="restricted" and "Deposits restricted in this chest" or "Select a possession first"; return end
  act("chestTransfer",chest.id,"deposit",key,amount(key),nil,chest.incarnation)
 end
 function possessions.closeChest()
  possessions.chest=nil; possessions.chestPane.Visible=false; possessions.instructions.Visible=true; possessions.dropButton.Visible=true; possessions.clearButton.Visible=true; possessions.repairButton.Visible=true
 end
 function possessions.showChest(data)
  if observing then return end
  possessions.chest=data; pack.Visible=true;  armed=nil
  possessions.chestPane.Visible=true; possessions.depositButton.Text=data.depositPolicy=="personal" and "Deposit selected" or "Deposits restricted"; possessions.instructions.Visible=false; possessions.dropButton.Visible=false; possessions.clearButton.Visible=false; possessions.repairButton.Visible=false
  possessions.refreshDeposit()
  for _,child in ipairs(possessions.chestScroll:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
  for i,row in ipairs(data.rows) do
   local b=button(possessions.chestScroll,titleFor(row.item)..(row.sharedGroup and " (group)" or row.reservedBy and " (reserved)" or " (open)").."\n"..(row.durability and (row.durability.." durability") or row.fuel and (row.fuel.." fuel") or row.amount),0,0,94,50,function() act("chestTransfer",data.id,"withdraw",row.item,data.revision,i,data.incarnation) end); b.LayoutOrder=i; b.ZIndex=32
  end
 end
 function possessions.position(d)
  return d.touch and Vector2.new(d.input.Position.X,d.input.Position.Y) or UserInputService:GetMouseLocation()
 end
 function possessions.finish(input)
  local d=possessions.drag; if not d or (d.touch and d.input~=input) or (not d.touch and input.UserInputType~=Enum.UserInputType.MouseButton1) then return end; possessions.drag=nil
  if possessions.ghost then possessions.ghost.Visible=false end
  if observing or input.UserInputState==Enum.UserInputState.Cancel then return end
  local pos=possessions.position(d); local delta=pos-d.start; local moved=InterfacePolicy.dragIntent(delta.X,delta.Y,d.touch)
  if not moved then if d.touch then return end; if d.slot then selectSlot(d.slot) else possessions.clickKey(d.key) end; return end
  if amount(d.key)<=0 then return end
  for i,b in ipairs(slots) do if possessions.inside(b,pos) then
   if (not d.touch or InterfacePolicy.touchDestination("hotbar")) and i>1 and d.key~="hands" and d.key~="empty" then possessions.assign(d.key,i) end; return
  end end
  if d.key=="hands" or d.key=="empty" then return end
  if possessions.chest and possessions.inside(possessions.chestPane,pos) and (not d.touch or InterfacePolicy.touchDestination("chest")) then act("chestTransfer",possessions.chest.id,"deposit",d.key,d.amount,d.durability,possessions.chest.incarnation); return end
  if d.touch then return end -- Never drop or unbind possessions by an ambiguous touch gesture.
  if pack.Visible and possessions.inside(pack,pos) then if d.slot and d.slot>1 then possessions.manualEmpty[d.key]=true; possessions.manualBindings[d.key]=nil; possessions.waiting[d.key]=nil; assigned[d.slot]="empty"; selectSlot(d.slot) end; return end
  if screenGui:GetAttribute("InterfaceModal") and not pack.Visible then return end
  for _,o in ipairs(screenGui.Parent:GetGuiObjectsAtPosition(pos.X,pos.Y)) do if o:IsA("GuiButton") or o:IsA("ScrollingFrame") then return end end
  if pack.Visible or d.slot then
   if (UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)) and mouse.Target then act("giveResource",mouse.Hit.Position,d.key,d.amount,d.durability)
   else act("dropResource",d.key,d.amount,d.durability) end
  end
 end
 possessions.ghost=label(tipGui,"",0,0,140,38,14); possessions.ghost.BackgroundTransparency=0.12; possessions.ghost.BackgroundColor3=cell; possessions.ghost.Visible=false; possessions.ghost.ZIndex=50
 local craft=frame("ExperimentBench",screenGui,0,0,454,538); craft.AnchorPoint=Vector2.new(0.5,0.5); craft.Position=UDim2.fromScale(0.5,0.45); craft.Visible=false; craft.Active=true
 local title=label(craft,"CRAFT    /    Workbench",12,8,430,28,18); title.TextColor3=gold
 local station=label(craft,"Hands / stand near a workbench for advanced tools",12,39,430,28,12)
 local counts={wood=0,stone=0,fiber=0}; local materialLabels={}; local knowledge={}; local nearBench=false; local nearHearth=false; local buildFunds={}; local recipeButtons={}; local buildButtons={}; local recipes={{"Stone tool",0,2,0},{"Prepare food",1,0,0,false,"cookMeal"},{"Prepare Tyarohan",0,0,0,true,"prepareTyarohan"},{"Stone axe",2,1,1,false,"stoneAxe"},{"Stone sickle",1,1,1,false,"stoneSickle"},{"Hunting spear",2,1,1,false,"stoneSpear"},{"Work rawhide",1,0,0,true,"tanHide"},{"Leather backpack",2,0,0,true,"leatherPack"},{"Ground leveler",3,0,1,false,"woodLeveler"},{"Hand torch",3,0,0,false,"torch"},{"Backpack",4,0,2,false,"pack"},{"Hafted tool",1,2,1,true},{"Standing torch kit",3,0,0,false,"tikiKit"},{"Brazier kit",1,3,0,false,"brazierKit"},{"Miner backpack",4,2,3,false,"minerPack"},{"Farmer backpack",4,0,3,false,"farmerPack"},{"Wooden shovel",2,0,0,false,"woodShovel"},{"Wooden pickaxe",3,0,0,false,"woodPickaxe"},{"Wooden hoe / plow",2,0,0,false,"woodHoe"},{"Stone shovel",0,2,1,true,"stoneShovel"},{"Stone pickaxe",0,2,1,true,"stonePickaxe"},{"Stone hoe / plow",0,2,1,true,"stoneHoe"}}
 local function updateCraft()
  for _,k in ipairs({"wood","stone","fiber"}) do materialLabels[k].Text=titleFor(k).."  "..counts[k].." / "..(inv[k] or 0) end
 end
 for i,k in ipairs({"wood","stone","fiber"}) do
  local key=k; local x=14+(i-1)*142
  materialLabels[key]=label(craft,"",x,78,136,29,14)
  button(craft,"-",x,111,62,40,function() counts[key]=math.max(0,counts[key]-1); updateCraft() end)
  button(craft,"+",x+68,111,62,40,function() counts[key]=math.min(10,inv[key] or 0,counts[key]+1); updateCraft() end)
 end
 local known=label(craft,"Try combining materials. Unsuccessful experiments retain materials.",14,158,426,32,12); known.TextColor3=muted
 local craftResult=label(craft,"",14,192,426,28,12); craftResult.TextColor3=gold
 do
  local rail=frame("CraftProgress",craft,14,70,426,4)
  rail.BackgroundTransparency=0;rail.BackgroundColor3=Color3.fromRGB(53,66,58)
  local fill=Instance.new("Frame");fill.Name="Completed";fill.BorderSizePixel=0;fill.BackgroundColor3=gold;fill.Parent=rail
  local function progress()
   local total=player:GetAttribute("HeelKawnCraftTotal") or 0
   local left=player:GetAttribute("HeelKawnCraftSteps") or 0
   rail.Visible=left>0 and total>0
   if rail.Visible then
    fill.Size=UDim2.fromScale(math.clamp(1-left/total,0,1),1)
    craftResult.Text="Crafting    ·    "..math.max(0,total-left).." of "..total.." steps complete"
   elseif craftResult.Text:find("^Crafting    ") then craftResult.Text="" end
  end
  player:GetAttributeChangedSignal("HeelKawnCraftSteps"):Connect(progress)
  player:GetAttributeChangedSignal("HeelKawnCraftTotal"):Connect(progress)
  progress()
 end
 button(craft,"Combine materials",14,224,282,38,function() act("experiment",counts.wood,counts.stone,counts.fiber) end)
 button(craft,"Clear",308,224,132,38,function() counts={wood=0,stone=0,fiber=0}; updateCraft() end)
 local availableLabel=label(craft,"RECIPES",14,269,426,25,15); availableLabel.TextColor3=gold
 local recipeScroll=Instance.new("ScrollingFrame"); recipeScroll.Name="RecipeList"; recipeScroll.Position=UDim2.fromOffset(14,326); recipeScroll.Size=UDim2.fromOffset(426,155); recipeScroll.BackgroundTransparency=1; recipeScroll.BorderSizePixel=0; recipeScroll.ScrollBarThickness=5; recipeScroll.CanvasSize=UDim2.new(); recipeScroll.Parent=craft
 local function upgradeReady(r)
  if r[6]=="cookMeal" then return nearHearth and (inv.berries or 0)>=1 end
  if r[6]=="prepareTyarohan" then return (inv.tyarohan or 0)>=2 end
  if r[6]=="tanHide" then return (inv.rawhide or 0)>=1 end
  if r[6]=="leatherPack" then return (inv.leather or 0)>=2 end
  if r[6]~="stoneShovel" and r[6]~="stonePickaxe" and r[6]~="stoneHoe" then return true end
  if not knowledge.stoneTool then return false end
  local required="wood"..r[6]:sub(6)
  for _,t in ipairs(inv.tools or {}) do if t.type==required then return true end end
  return false
 end
 for i,r in ipairs(recipes) do
  local entry=r
  recipeButtons[i]=button(recipeScroll,r[1],((i-1)%2)*211,math.floor((i-1)/2)*45,205,39,function()
   if upgradeReady(entry) and (entry[1]~="Hafted tool" or knowledge.haftedTool) and (inv.wood or 0)>=entry[2] and (inv.stone or 0)>=entry[3] and (inv.fiber or 0)>=entry[4] and (not entry[5] or nearBench) and not (entry[1]=="Backpack" and (inv.basicPack or 0)>0) then
    if entry[6] then gear(entry[6]) else act("experiment",entry[2],entry[3],entry[4]) end
   else
    local missing={}
    for i,key in ipairs({"wood","stone","fiber"}) do local n=entry[i+1]-(inv[key] or 0);if n>0 then missing[#missing+1]=n.." "..key end end
    if entry[5] and not nearBench then missing[#missing+1]="a workbench" end
    if entry[6]=="cookMeal" then
     if not nearHearth then missing[#missing+1]="a hearth" end
     if (inv.berries or 0)<1 then missing[#missing+1]="1 berry" end
    elseif entry[6]=="prepareTyarohan" and (inv.tyarohan or 0)<2 then missing[#missing+1]="2 Tyarohan"
    elseif entry[6]=="tanHide" and (inv.rawhide or 0)<1 then missing[#missing+1]="1 rawhide"
    elseif entry[6]=="leatherPack" and (inv.leather or 0)<2 then missing[#missing+1]="2 leather"
    elseif entry[1]=="Hafted tool" and not knowledge.haftedTool then missing[#missing+1]="try this mix by hand at the bench"
    elseif not upgradeReady(entry) then missing[#missing+1]="stone tool knowledge and the wooden version" end
    craftResult.Text=#missing>0 and ("Still need "..table.concat(missing,", ")) or "You already have this pack."
   end
  end)
  attachTip(recipeButtons[i],function() return entry[1],(entry[1]=="Backpack" and "Increases carrying capacity from 6 to 14 slots." or entry[1]=="Hafted tool" and "A more durable tool. Requires a completed workbench nearby." or entry[6]=="cookMeal" and "Prepare one food ration at a completed hearth using one berry and one wood for fuel." or entry[6]=="prepareTyarohan" and "Grind two flowers at a completed workbench into a restorative preparation." or entry[6] and itemDescriptions[entry[6]] or itemDescriptions.tool) end)
 end
 local function refreshRecipes()
  local names={}; local index=0; local category=craft:GetAttribute("Category") or "All"
  for i,r in ipairs(recipes) do
   local ready=upgradeReady(r) and (r[1]~="Hafted tool" or knowledge.haftedTool~=nil) and (inv.wood or 0)>=r[2] and (inv.stone or 0)>=r[3] and (inv.fiber or 0)>=r[4] and (not r[5] or nearBench) and not (r[1]=="Backpack" and (inv.basicPack or 0)>0)
   local group=r[6]=="tanHide" and "Materials" or r[6]=="leatherPack" and "Gear" or r[6]=="cookMeal" and "Cooking" or r[6]=="prepareTyarohan" and "Medicine" or ((r[1]:find("backpack") or r[1]=="Backpack") and "Gear" or ((r[1]:find("tool") or fieldNames[r[6]]) and "Tools" or "Light"))
   recipeButtons[i].Visible=category=="All" or category==group
   recipeButtons[i].BackgroundColor3=ready and Color3.fromRGB(62,92,72) or Color3.fromRGB(31,42,40)
   recipeButtons[i].TextColor3=ready and cream or muted
   if recipeButtons[i].Visible then recipeButtons[i].Position=UDim2.fromOffset((index%2)*211,math.floor(index/2)*42); index+=1 end
   recipeButtons[i].Text=r[6]=="cookMeal" and "Food | 1 berry + 1 wood" or r[6]=="prepareTyarohan" and "Grind 2 Tyarohan" or r[6]=="tanHide" and "Leather | 1 hide + 1 wood" or r[6]=="leatherPack" and "Pack | 2 leather + 2 wood" or r[1].." | "..r[2].."W "..r[3].."S "..r[4].."F"
   if ready and recipeButtons[i].Visible then table.insert(names,r[1]) end
  end
  recipeScroll.CanvasSize=UDim2.fromOffset(0,math.ceil(index/2)*42)
  availableLabel.Text=#names>0 and ("RECIPES    /    "..#names.." ready in green") or "RECIPES    /    Select one to check what you need"
  return #names
 end
 for i,category in ipairs({"All","Tools","Gear","Light","Medicine","Materials","Cooking"}) do
  local tab=button(craft,category,14+(i-1)*61,294,59,28,function() craft:SetAttribute("Category",category);recipeScroll.CanvasPosition=Vector2.zero;refreshRecipes() end)
  tab.TextSize=12
  local function tint() tab.BackgroundColor3=(craft:GetAttribute("Category") or "All")==category and Color3.fromRGB(62,92,72) or cell end
  craft:GetAttributeChangedSignal("Category"):Connect(tint);tint()
 end
 
 button(craft,"Close",232,487,100,35,function() craft.Visible=false end)
 button(craft,"Repair tool",338,487,102,35,function()
  if not nearBench then craftResult.Text="Stand at a completed workbench"; return end
  local key=assigned[selected]; local chosen=possessions.toolRecord(key)
  if not chosen then for _,t in ipairs(inv.tools or {}) do
   local max=t.maxDurability or (t.type=="stone" and 100 or (t.type=="hafted" and 160 or (t.type:sub(1,4)=="wood" and 45 or 120)))
   if t.durability<max and (not chosen or key=="tool:"..t.type) then chosen=t; if key=="tool:"..t.type then break end end
  end
  end
  if chosen then act("repair",chosen.type,chosen.id or chosen.durability) else craftResult.Text="No damaged tools to repair" end
 end)
 local function toggleCraft() if observing then return end; if possessions.commerce then possessions.commerce.close() end; craft.Visible=not craft.Visible; pack.Visible=false; possessions.closeChest();  armed=nil; updateCraft(); refreshRecipes() end
 local function togglePack()
  local opening=not pack.Visible
  if possessions.commerce then possessions.commerce.close() end
  craft.Visible=false;armed=nil
  if opening then screenGui.Enabled=true;pack.Visible=true;packSignature="";refreshPack()
  else pack.Visible=false;possessions.closeChest();selectSlot(selected) end
 end
 button(pack,"Close",432,8,82,28,function() pack.Visible=false; possessions.closeChest(); selectSlot(selected); hideTip() end)
 info.Visible=false
 
 local function villagePlans()
  local pg=screenGui.Parent
  pg:SetAttribute("OpenVillagePlans",(pg:GetAttribute("OpenVillagePlans") or 0)+1)
 end
 local benchMenu=frame("QuickBuild",screenGui,0,0,526,316)
 benchMenu.AnchorPoint=Vector2.new(.5,.5);benchMenu.Position=UDim2.fromScale(.5,.54)
 benchMenu.Active=true;benchMenu.Visible=false
 do
  local scale=Instance.new("UIScale",benchMenu)
  local function fit()
   scale.Scale=math.clamp(math.min((screenGui.AbsoluteSize.X-16)/526,(screenGui.AbsoluteSize.Y-90)/316),.3,1)
  end
  screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit);fit()
  local pages={
   {"Shelter",{"wide_foundation","wide_floor","full_wall","door_wall","wide_roof","wooden_step"},"Start on level ground. Aim at a floor edge for a wall or another tile. Leave room for a door."},
   {"Details",{"wooden_floor","wooden_post","wooden_beam","wooden_wall","roof_tile","wooden_plank"},"Small pieces let you extend a porch, divide a room or add structural support."},
   {"Hall",{"grand_foundation","grand_floor","grand_wall","grand_door","grand_roof","grand_post"},"Use matching 16-stud pieces for large rooms. Add posts before spanning a wide space."},
   {"Furnish",{"workbench","hearth","bed","chest","garden_bed","well"},"Aim at a clear, supported surface. Keep doors and walking space free."}
  }
  local heading=label(benchMenu,"BUILD   /   Choose a piece",14,8,340,30,18)
  heading.TextColor3=gold;heading.TextXAlignment=Enum.TextXAlignment.Left
  button(benchMenu,"Village plans",348,8,124,30,function()benchMenu.Visible=false;villagePlans()end)
  button(benchMenu,"X",478,8,34,30,function()benchMenu.Visible=false end)
  local guide=label(benchMenu,"",15,92,496,40,14)
  local footer=label(benchMenu,"Aim for green   /   Z rotate   /   Click place   /   X exit",12,275,502,29,14)
  footer.TextColor3=gold
  local tabs,cards={},{}
  local chosen=1
  local function page(index)
   chosen=index;guide.Text=pages[index][3]
   for n,b in ipairs(tabs) do b.BackgroundColor3=n==index and Color3.fromRGB(71,106,74) or cell end
   for n,b in ipairs(cards) do
    local key="kit_"..pages[index][2][n]
    b.Text=titleFor(key).."\n"..(amount(key)>0 and amount(key).." ready" or "Use materials")
   end
  end
  for j,row in ipairs(pages) do
   tabs[j]=button(benchMenu,row[1],14+(j-1)*126,48,120,36,function()page(j)end)
  end
  for j=1,6 do
   cards[j]=button(benchMenu,"",14+(j-1)%3*168,140+math.floor((j-1)/3)*65,162,58,function()
    local kind=pages[chosen][2][j]
    armed={titleFor("kit_"..kind).." / Z rotate","build",kind}
    angle=0;benchMenu.Visible=false;result="";lastAction=os.clock()
   end)
  end
  benchMenu:GetPropertyChangedSignal("Visible"):Connect(function()if benchMenu.Visible then page(chosen) end end)
 end
 local function toggleBuilder()
  if observing then villagePlans();return end
  craft.Visible=false;pack.Visible=false;possessions.closeChest();armed=nil
  if possessions.commerce then possessions.commerce.close() end
  benchMenu.Visible=not benchMenu.Visible
 end
 do
  local commerce={lastRefresh=-100,generation=0,waiting=false,order=nil}
  possessions.commerce=commerce
  local pane=frame("LocalMaterialExchange",screenGui,0,0,474,498)
  pane.AnchorPoint=Vector2.new(.5,.5); pane.Position=UDim2.fromScale(.5,.5); pane.Visible=false; pane.Active=true
  commerce.pane=pane

  local heading=label(pane,"LOCAL EXCHANGE",14,8,338,30,19); heading.TextColor3=gold; heading.TextXAlignment=Enum.TextXAlignment.Left
  local intro=label(pane,"Trade nearby goods or request leather to be made. Commissions charge only upon delivery.",14,42,446,42,14); intro.TextColor3=muted
  local card=frame("Commission",pane,14,88,446,100); card.BackgroundColor3=cell
  local orderName=label(card,"No active commission",10,5,420,25,16); orderName.TextColor3=cream; orderName.TextXAlignment=Enum.TextXAlignment.Left;orderName.TextWrapped=false;orderName.TextTruncate=Enum.TextTruncate.AtEnd
  local orderDetail=label(card,"Requests require 2 stone and room for 1 leather.",10,32,306,60,14); orderDetail.TextColor3=muted; orderDetail.TextXAlignment=Enum.TextXAlignment.Left
  local status=label(pane,"",14,193,446,40,14); status.TextColor3=gold
  local scroll=Instance.new("ScrollingFrame"); scroll.Position=UDim2.fromOffset(14,240); scroll.Size=UDim2.fromOffset(446,204); scroll.BackgroundTransparency=1; scroll.BorderSizePixel=0; scroll.ScrollBarThickness=5; scroll.CanvasSize=UDim2.new(); scroll.Parent=pane
  function commerce.clear()
   for _,child in ipairs(scroll:GetChildren()) do child:Destroy() end
   scroll.CanvasSize=UDim2.new(); scroll.CanvasPosition=Vector2.zero
  end
  function commerce.close()
   pane.Visible=false; commerce.generation+=1; commerce.waiting=false; commerce.order=nil; commerce.clear()
  end
  function commerce.begin(action,token,message)
   if not pane.Visible or observing or commerce.waiting then return end
   commerce.waiting=true; commerce.generation+=1; commerce.clear(); status.Text=message; act(action,token)
   local pendingGeneration=commerce.generation
   task.delay(6,function()
    if pane.Visible and commerce.generation==pendingGeneration and commerce.waiting then
     commerce.waiting=false; status.Text="No result yet. Check the order or inventory before refreshing."
    end
   end)
  end
  local function activeOrder(o)
   return o and (o.stage=="requested" or o.stage=="accepted" or o.stage=="working" or o.stage=="produced")
  end
  local cancel=button(card,"Cancel order",326,42,110,42,function()
   local o=commerce.order
   if activeOrder(o) then commerce.begin("materialOrderCancel",o.token,"Cancelling commission…") end
  end)
  cancel.BackgroundColor3=Color3.fromRGB(99,62,50)
  function commerce.renderOrder(o)
   if not pane.Visible then return end
   commerce.order=type(o)=="table" and o or nil
   o=commerce.order
   cancel.Visible=activeOrder(o)==true
   orderDetail.Size=UDim2.fromOffset(activeOrder(o) and 306 or 420,60)
   if not o then
    orderName.Text="No active commission";orderName.TextColor3=cream
    orderDetail.Text="Requests require 2 stone and room for 1 leather."
   elseif activeOrder(o) then
    local stage=({requested="Awaiting response",accepted="Heading to workbench",working="Processing hide",produced="Returning to deliver"})[o.stage]
    orderName.Text=stage.." · "..tostring(o.name);orderName.TextColor3=gold
    orderDetail.Text="1 leather for 2 stone · "..tostring(o.remaining or 0).." ticks left\nStay within 24 studs of the request location."
   elseif o.stage=="delivered" then
    orderName.Text="Delivered · "..tostring(o.name);orderName.TextColor3=Color3.fromRGB(150,220,150)
    orderDetail.Text="Received 1 leather. Paid 2 stone."
   else
    orderName.Text="Order ended · "..tostring(o.name);orderName.TextColor3=cream
    orderDetail.Text=(o.retained and "No payment. Producer retained the leather." or "No payment was taken.").."\n"..tostring(o.reason or "Agreement ended")
   end
  end
  function commerce.refresh()
   if not pane.Visible or observing or commerce.waiting then return end
   if os.clock()-commerce.lastRefresh<1.25 then status.Text="Wait briefly before refreshing.";return end
   commerce.lastRefresh=os.clock();commerce.generation+=1;commerce.clear();status.Text="Checking nearby residents…"
   act("materialQuotes")
  end
  function commerce.toggle()
   if observing then return end
   if pane.Visible then commerce.close();return end
   pack.Visible=false;possessions.closeChest();craft.Visible=false;armed=nil;possessions.drag=nil
   pane.Visible=true;commerce.waiting=false;commerce.renderOrder(nil);commerce.refresh()
  end
  function commerce.show(data)
   if observing or not pane.Visible or type(data.rows)~="table" then return end
   commerce.clear();commerce.waiting=false;commerce.generation+=1;commerce.renderOrder(data.order)
   local generation=commerce.generation
   status.Text=#data.rows==0 and "No available offers. Approach a resident or refresh later." or "Choose a nearby exchange or request production."
   for i,q in ipairs(data.rows) do
    local row=frame("Offer",scroll,0,(i-1)*82,434,76);row.BackgroundColor3=cell
    local commission=q.kind=="commission"
    local name=label(row,tostring(q.name),9,4,305,25,16);name.TextXAlignment=Enum.TextXAlignment.Left;name.TextColor3=cream;name.TextWrapped=false;name.TextTruncate=Enum.TextTruncate.AtEnd
    local desc=commission and "Make 1 leather · Pay 2 stone on delivery" or ("Pay "..q.giveAmount.." "..titleFor(q.give).."  •  Receive "..q.takeAmount.." "..titleFor(q.take))
    local terms=label(row,desc,9,31,303,38,14);terms.TextXAlignment=Enum.TextXAlignment.Left;terms.TextColor3=muted
    local accept=button(row,q.ready and (commission and "Request\nproduction" or "Exchange") or "Need goods\nor space",322,12,103,52,function()
     if not q.ready or not pane.Visible or commerce.generation~=generation or commerce.waiting then return end
     if commission and activeOrder(commerce.order) then status.Text="Finish or cancel the current commission first.";return end
     commerce.begin("materialTrade",q.token,commission and "Sending production request…" or "Confirming exchange…")
    end)
    accept.BackgroundColor3=q.ready and (commission and Color3.fromRGB(92,78,47) or Color3.fromRGB(64,91,68)) or dark
    accept.AutoButtonColor=q.ready==true
   end
   scroll.CanvasSize=UDim2.fromOffset(0,#data.rows*82)
   task.delay(math.clamp(tonumber(data.lifetime) or 12,1,12),function()
    if pane.Visible and commerce.generation==generation then commerce.generation+=1;commerce.clear();status.Text="Offers expired. Refresh nearby offers; active orders remain." end
   end)
  end
  function commerce.result(data)
   if not pane.Visible then return end
   commerce.waiting=false;commerce.generation+=1;commerce.clear()
   status.Text=tostring(data.message or "Exchange unavailable")
  end
  player.CharacterAdded:Connect(function() commerce.close() end)
  button(pane,"Close",365,9,95,30,commerce.close)
  button(pane,"Refresh nearby offers",14,455,446,35,commerce.refresh)

 end
 possessions.stockLabel={}
 local nums={ [Enum.KeyCode.One]=1,[Enum.KeyCode.Two]=2,[Enum.KeyCode.Three]=3,[Enum.KeyCode.Four]=4,[Enum.KeyCode.Five]=5,[Enum.KeyCode.Six]=6,[Enum.KeyCode.Seven]=7,[Enum.KeyCode.Eight]=8 }
 local preview={remote=nil,ghost=nil,answer=nil,request=nil,pending=nil,busy=false,last=0,generation=0}
 function preview.hide()
  if preview.ghost and preview.ghost.Transparency~=1 then preview.ghost.Transparency=1 end
  if preview.request or preview.pending or preview.answer then preview.generation+=1 end
  preview.answer=nil; preview.request=nil; preview.pending=nil
 end
 function preview.draw()
  if not armed or (armed[2]~="plantRootball" and armed[2]~="vegetation" and armed[2]~="level" and armed[2]~="build" and armed[2]~="tiki" and armed[2]~="brazier" and armed[2]~="backfill" and armed[2]~="excavate" and armed[2]~="plant" and armed[2]~="plantBerry") or not mouse.Target then preview.hide(); return end
  local aim=mouse.Hit.Position; local mode,kind,rot=armed[2],armed[3],angle
  local current=preview.pending or preview.request
  if current and (current.mode~=mode or current.kind~=kind or current.rot~=rot or (current.aim-aim).Magnitude>0.75) then preview.hide() end
  if not preview.remote then preview.remote=game:GetService("ReplicatedStorage"):FindFirstChild("HeelKawnBuildPreview") end
  if not preview.remote or not preview.remote:IsA("RemoteFunction") then return end
  if not preview.busy and os.clock()-preview.last>=math.max(mode=="excavate" and 0.8 or 0,InterfacePolicy.previewInterval(preview.request~=nil)) then
   preview.busy=true; preview.last=os.clock(); preview.generation+=1
   local generation=preview.generation
   preview.pending={mode=mode,kind=kind,rot=rot,aim=aim}
   task.spawn(function()
    local success,reply=pcall(function() return preview.remote:InvokeServer(mode,aim,kind,rot) end)
    preview.busy=false
    local blocked=screenGui:GetAttribute("InterfaceModal") or possessions.commerce.pane.Visible or observing or not screenGui.Enabled or pack.Visible or craft.Visible or screenGui.Parent:GetAttribute("TownOverlay")
    if not InterfacePolicy.previewResponseCurrent(preview.generation,generation,blocked) then return end
    preview.pending=nil
    if not armed or armed[2]~=mode or armed[3]~=kind or angle~=rot or not mouse.Target or (mouse.Hit.Position-aim).Magnitude>0.75 then preview.hide(); return end
    if not success or type(reply)~="table" then preview.hide(); return end
    preview.answer=reply; preview.request={mode=mode,kind=kind,rot=rot,aim=aim}
    if not reply.pos or not reply.size then if preview.ghost then preview.ghost.Transparency=1 end; return end
    if not preview.ghost then
     local g=Instance.new("Part"); g.Name="HeelKawnPlacementGhost"; g.Anchored=true; g.CanCollide=false; g.CanTouch=false; g.CanQuery=false; g.CastShadow=false; g.Material=Enum.Material.ForceField; g.Parent=workspace; preview.ghost=g
    end
    local g=preview.ghost; g.Size=reply.size; g.CFrame=CFrame.new(reply.pos)*CFrame.Angles(0,math.rad(reply.rotation or 0),0); g.Color=reply.ok and Color3.fromRGB(63,230,112) or Color3.fromRGB(238,78,78); g.Transparency=0.42
   end)
  end
 end
 local function pointedResource(target)
  local node=target
  for _=1,8 do
   if not node or node==workspace then break end
   if node:FindFirstChild("Wood") then return "wood" end
   if node:FindFirstChild("Berries") then return "berries" end
   if node:FindFirstChild("Stone") then return "stone" end
   node=node.Parent
  end
 end
 function possessions.wildlifeTarget(target)
  local node=target
  for _=1,8 do
   if not node or node==workspace then break end
   local id=node:GetAttribute("WildlifeId"); local carcass=node:GetAttribute("CarcassId")
   if type(id)=="number" then return node,id,false end
   if type(carcass)=="number" then return node,carcass,true end
   node=node.Parent
  end
 end
 function possessions.selectedSpear()
  local key=assigned[selected]; local t=possessions.toolRecord(key)
  if t and t.type=="stoneSpear" and type(t.id)=="string" and (t.durability or 0)>0 then return "stoneSpear|"..t.id end
 end
 local function use(interactOnly)
  if benchMenu.Visible then return end
  if screenGui:GetAttribute("InterfaceModal") or observing or possessions.drag or pack.Visible or screenGui.Parent:GetAttribute("TownOverlay") or craft.Visible or possessions.commerce.pane.Visible then return end
  if os.clock()-lastAction<0.15 then return end; lastAction=os.clock()
  local target=mouse.Target
  if target and target:GetAttribute("CreatorBoardVillage") then return end
  local animal,id,carcass=possessions.wildlifeTarget(target)
  if animal then
   if carcass then act("wildlife","harvest",id,mouse.Hit.Position)
   elseif not interactOnly and possessions.selectedSpear() and animal.Name=="Deer" then act("wildlife","strike",id,mouse.Hit.Position,possessions.selectedSpear())
   else act("wildlife","observe",id,mouse.Hit.Position) end
   return
  end
  if not interactOnly and armed and armed[2]=="wildlife" then result="Aim at a mature deer, or press E to interact."; return end
  -- E is always contextual, independent of a previously armed terrain action.
  if interactOnly then
   if target then
    local node=target
    for _=1,8 do
     if not node or node==workspace then break end
     if node:GetAttribute("ComponentType")=="workbench" and (node:GetAttribute("Progress") or 0)>=1 then toggleCraft(); return end
     if node.Name=="Stockpile" then
      local one=UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
      act("interact",mouse.Hit.Position,one and "shareWood" or nil);return
     end
     node=node.Parent
    end
    act("interact",mouse.Hit.Position,assigned[selected]=="fiber" and "fiber" or (assigned[selected]:sub(1,5)=="tool:" and assigned[selected]:sub(6) or nil))
   end
   return
  end
  if armed then
   if target then
    local resource=pointedResource(target)
    if resource=="berries" and armed[2]=="vegetation" and type(armed[3])=="string" and (armed[3]:match("^([^|]+)|") or armed[3])=="stoneSickle" and (UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt) or UserInputService:IsKeyDown(Enum.KeyCode.RightAlt)) then act("worldTool","uprootBerry",mouse.Hit.Position,armed[3],angle)
    elseif resource and (armed[2]=="backfill" or armed[2]=="plant" or armed[2]=="plantBerry") then act("interact",mouse.Hit.Position)
    else act("worldTool",armed[2],mouse.Hit.Position,armed[3],angle) end
   end
   return
  end
  local key=assigned[selected]
  if key:sub(1,4)=="kit_" and amount(key)>0 then toggleBuilder();return end
  if key:sub(1,5)=="tool:" and amount(key)>0 and target then local id=key:sub(6); act("worldTool",possessions.toolMode(id),mouse.Hit.Position,id,angle); return end
  if not interactOnly and (key=="torch" or key=="carriedTorch") and amount(key)>0 then gear("equipTorch")
  elseif key=="water" and mouse.Target then act("interact",mouse.Hit.Position,"water")
  elseif key=="fiber" and mouse.Target then act("interact",mouse.Hit.Position,"fiber")
  elseif not interactOnly and key=="tyarohanRemedy" and amount(key)>0 then gear("takeTyarohan")
  elseif not interactOnly and key=="tyarohanSeeds" and amount(key)>0 and mouse.Target then act("worldTool","plantTyarohan",mouse.Hit.Position)
  elseif not interactOnly and (key=="food" or key=="berries" or key=="sunlightBerries" or key=="lunarBerries") and amount(key)>0 then act("eat",key)
  elseif not interactOnly and (key=="tikiKit" or key=="brazierKit") and amount(key)>0 and mouse.Target then act("worldTool",key=="tikiKit" and "tiki" or "brazier",mouse.Hit.Position,nil,angle)
  elseif not interactOnly and (key=="basicPack" or key=="minerPack" or key=="farmerPack") and amount(key)>0 then gear(key=="basicPack" and "equipBasicPack" or (key=="minerPack" and "equipMinerPack" or "equipFarmerPack"))
  elseif not interactOnly and key=="berrySeeds" and amount(key)>0 and mouse.Target then act("worldTool","plantBerry",mouse.Hit.Position)
  elseif not interactOnly and key=="treeSeeds" and amount(key)>0 and mouse.Target then act("worldTool","plant",mouse.Hit.Position)
  elseif not interactOnly and key=="earth" and amount(key)>0 and mouse.Target then act("worldTool","backfill",mouse.Hit.Position)
  elseif mouse.Target then act("interact",mouse.Hit.Position) end
 end
 for _,modal in ipairs({pack,craft}) do
  modal.ZIndex=30
  for _,child in ipairs(modal:GetDescendants()) do if child:IsA("GuiObject") then child.ZIndex=31 end end
  modal.DescendantAdded:Connect(function(child) if child:IsA("GuiObject") then child.ZIndex=31 end end)
 end
 local CAS=game:GetService("ContextActionService")
 -- I is also a Roblox camera key. Claim it before normal game camera bindings; raw input is a fallback.
 local lastPackKey=-10
 local function inventoryKey()
  if UserInputService:GetFocusedTextBox() then return end
  local now=os.clock(); if now-lastPackKey<0.18 then return end
  lastPackKey=now; screenGui.Parent.HeelKawnUINavigation:Fire("Inventory"); hideTip()
 end
 CAS:BindActionAtPriority("HeelKawnPack",function(_,state)
  if UserInputService:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
  if state==Enum.UserInputState.Begin then inventoryKey() end
  return Enum.ContextActionResult.Sink
 end,false,Enum.ContextActionPriority.High.Value+1000,Enum.KeyCode.I,Enum.KeyCode.U)
 local sprintHeld=false; local heldMouse=false
 local function setSprint(value) if sprintHeld~=value then sprintHeld=value; act("sprint",value) end end
 local function cycleSlot(delta)
  if observing or screenGui:GetAttribute("InterfaceModal") or UserInputService:GetFocusedTextBox() then return end
  selectSlot(InterfacePolicy.nextSlot(selected,delta,8))
 end
 CAS:BindActionAtPriority("HeelKawnSprint",function(_,state)
  if observing then setSprint(false); return Enum.ContextActionResult.Pass end
  if state==Enum.UserInputState.End or state==Enum.UserInputState.Cancel then setSprint(false)
  elseif state==Enum.UserInputState.Begin and not screenGui:GetAttribute("InterfaceModal") and not observing and not UserInputService:GetFocusedTextBox() and not pack.Visible and not screenGui.Parent:GetAttribute("TownOverlay") and not craft.Visible and not possessions.commerce.pane.Visible then setSprint(true) end
  return Enum.ContextActionResult.Sink
 end,false,Enum.ContextActionPriority.High.Value+10,Enum.KeyCode.LeftShift,Enum.KeyCode.RightShift)
 screenGui.Parent.HeelKawnUINavigation.Event:Connect(function(command)
  if observing and (command=="Craft" or command=="Trade") then screenGui.Parent.HeelKawnUINavigation:Fire("PlayUnavailable");return end
  if command=="Inventory" then togglePack()
  elseif command=="Craft" then toggleCraft()
  elseif command=="Build" then toggleBuilder()
  elseif command=="Trade" then possessions.commerce.toggle()
  elseif command=="Close" then benchMenu.Visible=false;possessions.commerce.close();pack.Visible=false;possessions.closeChest();craft.Visible=false;armed=nil;preview.hide()
  end
 end)
 pack:GetPropertyChangedSignal("Visible"):Connect(function() if not pack.Visible then possessions.closeChest();possessions.drag=nil;possessions.ghost.Visible=false end end)
 screenGui:GetAttributeChangedSignal("InterfaceModal"):Connect(function() if screenGui:GetAttribute("InterfaceModal") then setSprint(false);heldMouse=false;if not pack.Visible then possessions.drag=nil;possessions.ghost.Visible=false end end end)
 UserInputService.WindowFocusReleased:Connect(function() setSprint(false); heldMouse=false; possessions.drag=nil; possessions.ghost.Visible=false end)
 UserInputService.InputBegan:Connect(function(input,processed)
  if UserInputService:GetFocusedTextBox() then return end
  local k=input.KeyCode
  if k==Enum.KeyCode.I or k==Enum.KeyCode.U then inventoryKey(); return end
  if processed then return end
  if nums[k] then if not screenGui:GetAttribute("InterfaceModal") or pack.Visible then selectSlot(nums[k]) end;return end
  if k==Enum.KeyCode.DPadLeft or k==Enum.KeyCode.ButtonL1 then cycleSlot(-1);return end
  if k==Enum.KeyCode.DPadRight or k==Enum.KeyCode.ButtonR1 then cycleSlot(1);return end
  if k==Enum.KeyCode.K then screenGui.Parent.HeelKawnUINavigation:Fire("Trade"); return end
  if k==Enum.KeyCode.C then screenGui.Parent.HeelKawnUINavigation:Fire("Craft"); return end
  if k==Enum.KeyCode.B then screenGui.Parent.HeelKawnUINavigation:Fire("Build"); return end
  if k==Enum.KeyCode.M then screenGui.Parent.HeelKawnUINavigation:Fire("Journal"); return end
  if k==Enum.KeyCode.Z then if screenGui:GetAttribute("InterfaceModal") then return end; if armed and armed[2]=="level" and mouse.Target then act("worldTool","levelReference",mouse.Hit.Position,armed[3],0) else angle=(angle+90)%360 end; return end
  if k==Enum.KeyCode.X then local keep=pack.Visible and selected or 1; screenGui.Parent.HeelKawnUINavigation:Fire("Close"); possessions.commerce.close(); selectSlot(keep); pack.Visible=false; possessions.closeChest();  craft.Visible=false; result=""; preview.hide(); return end
  if k==Enum.KeyCode.E then
   if screenGui:GetAttribute("InterfaceModal") then return end
   local ctrl=UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
   local shift=UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
   local alt=UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt) or UserInputService:IsKeyDown(Enum.KeyCode.RightAlt)
   if (ctrl or shift and not alt) and mouse.Target and mouse.Target:GetAttribute("ComponentType")=="garden_bed" and not observing and not possessions.drag and not pack.Visible and not screenGui.Parent:GetAttribute("TownOverlay") and not craft.Visible and os.clock()-lastAction>=.15 then
    lastAction=os.clock(); act("interact",mouse.Hit.Position,ctrl and (alt and "rainBuild2" or shift and "rainBuild1" or "rainInspect") or "rainWater"); return
   end
   if ctrl and not (shift and alt) and mouse.Target and not observing and not possessions.drag and not pack.Visible and not screenGui.Parent:GetAttribute("TownOverlay") and not craft.Visible and os.clock()-lastAction>=.15 then
    local model=mouse.Target:FindFirstAncestorOfClass("Model"); if model and model:FindFirstChildOfClass("Humanoid") then lastAction=os.clock(); act("interact",mouse.Hit.Position,shift and "familyFriend" or alt and "familyDecline" or "rainShare"); return end
   end
   if UserInputService:IsKeyDown(Enum.KeyCode.LeftAlt) or UserInputService:IsKeyDown(Enum.KeyCode.RightAlt) then
    if not observing and not possessions.drag and not pack.Visible and not screenGui.Parent:GetAttribute("TownOverlay") and not craft.Visible and mouse.Target and os.clock()-lastAction>=.15 then
     lastAction=os.clock(); local token=cropReleaseToken; cropReleaseToken=nil
     act("interact",mouse.Hit.Position,token and ("releaseCrop|"..token) or "releaseCrop")
    end
   else cropReleaseToken=nil; use(true) end
   return
  end
  if input.UserInputType==Enum.UserInputType.MouseButton1 and not possessions.inside(bar,UserInputService:GetMouseLocation()) and not possessions.drag then local pos=UserInputService:GetMouseLocation();for _,o in ipairs(screenGui.Parent:GetGuiObjectsAtPosition(pos.X,pos.Y)) do if o:IsA("GuiButton") or o:IsA("ScrollingFrame") then return end end;heldMouse=true;use(false) end
 end)
 -- Mouse wheel belongs to camera zoom and scrollable panels. Hotbar uses 1-8, clicks or gamepad.
 UserInputService.InputEnded:Connect(function(input) if input.UserInputType==Enum.UserInputType.MouseButton1 then heldMouse=false; possessions.finish(input) elseif input.UserInputType==Enum.UserInputType.Touch then possessions.finish(input) end end)
 local highlight=Instance.new("Highlight"); highlight.Name="SurvivalTarget"; highlight.FillTransparency=1; highlight.OutlineColor=gold; highlight.DepthMode=Enum.HighlightDepthMode.Occluded; highlight.Enabled=false; highlight.Parent=workspace
 game:GetService("RunService").RenderStepped:Connect(function()
  if benchMenu.Visible and (observing or pack.Visible or craft.Visible or screenGui:GetAttribute("InterfaceModal")) then benchMenu.Visible=false end
  if possessions.dirty then possessions.dirty=false;if not armed or armed[2]~="build" then selectSlot(selected) end end
  if possessions.drag then local p=possessions.position(possessions.drag); local delta=p-possessions.drag.start; if InterfacePolicy.dragIntent(delta.X,delta.Y,possessions.drag.touch) then possessions.ghost.Text=titleFor(possessions.drag.key); possessions.ghost.Position=UDim2.fromOffset(p.X+12,p.Y+12); possessions.ghost.Visible=true; tip.Visible=false end else possessions.ghost.Visible=false; updateTip() end
  if screenGui:GetAttribute("InterfaceModal") or observing or not screenGui.Enabled or pack.Visible or screenGui.Parent:GetAttribute("TownOverlay") or craft.Visible or possessions.commerce.pane.Visible then prompt.Visible=false; highlight.Enabled=false; preview.hide(); return end
  preview.draw()
  if heldMouse and armed and mouse.Target==workspace.Terrain and (armed[2]=="excavate" or armed[2]=="backfill" or armed[2]=="till") and os.clock()-lastAction>=1.0 then use(false) end
  if os.clock()-(preview.promptAt or 0)<0.08 then return end; preview.promptAt=os.clock()
  local target=mouse.Target; local id=target and target:GetAttribute("ComponentId"); local light=target and target:GetAttribute("LightFixtureId"); local pile=target and target:GetAttribute("ResourcePileId")
  local desc=""; highlight.Enabled=false
  if id then
   local progress=target:GetAttribute("Progress") or 0; local kind=target:GetAttribute("ComponentType")
   if progress<1 then desc=kind.." | "..math.floor(progress*100).."% [E work]"
   elseif kind=="door_wall" or kind=="grand_door" or kind=="tall_door" then desc=target:GetAttribute("DoorOpen") and "[E] Close door" or "[E] Open door"
   elseif kind=="bed" then desc="[E] Rest in bed"
   elseif kind=="workbench" then desc="[E] Experiment at workbench"
   elseif kind=="chest" then desc="[E] Open shared chest"
   elseif kind=="garden_bed" then local g=target:GetAttribute("GardenStage") or 0; desc=g==2 and "[E] Harvest berries" or (g==1 and "Crop growing" or "[E] Sow berry seed"); if g>0 then desc=desc..(cropReleaseToken and " | Alt+E confirm release" or " | Alt+E request release") end; local cap=target:GetAttribute("RainCapacity") or 0; desc=desc.."\nCtrl+E inspect | Ctrl+Shift+E build (2 wood, 1 fiber) | Ctrl+Alt+E expand (3 wood, 2 fiber total)"..(cap>0 and string.format(" | Rain %.1f/%d | Shift+E water",target:GetAttribute("RainStored") or 0,cap) or "")
   else desc="Completed "..tostring(kind) end
   highlight.Adornee=target; highlight.Enabled=true
  elseif pile then
   local item=target:GetAttribute("ResourceItem")
   desc="[E] Pick up "..tostring(target:GetAttribute("ResourceAmount")).." "..(({wood="logs (wood)",fiber="sticks (fiber)",treeSeeds="seedlings (plant to grow trees)"})[item] or tostring(item))
  elseif light then desc=(target:GetAttribute("LightKind") or "Light").." | fuel "..tostring(target:GetAttribute("FuelTicks") or 0).."  [E refuel]"
  elseif target and target~=workspace.Terrain then
   local node=target; for _=1,8 do if not node then break end; if node:GetAttribute("TyarohanId") then local m=node.Parent; if m and m:GetAttribute("NightVisible") then desc=m:GetAttribute("Blooming") and "[E] Harvest Tyarohan" or "Tyarohan — regrowing" end; break elseif node:FindFirstChild("Wood") then desc=node.Wood.Value>0 and "[E] Gather wood" or "Sapling / let it mature"; break elseif node:FindFirstChild("Stone") then desc=node.Stone.Value>0 and "[E] Mine stone" or "Stone depleted"; break elseif node:FindFirstChild("Berries") then desc=node.Berries.Value>0 and "[E] Forage berries" or "No ripe berries - regrowing"; break elseif node.Name=="Stockpile" then desc="[Shift + E] Give 1 wood  /  [E] Share wood, stone and berries"; break end; node=node.Parent end
  end
  local animal,animalId,fallen=possessions.wildlifeTarget(target)
  if animal then
   highlight.Adornee=animal; highlight.Enabled=true
   if fallen then desc="Fallen deer #"..animalId.." | [E] Food + hide (if room)"
   else
    local mature=(animal:GetAttribute("AgeSeconds") or 0)>=90
    desc=animal.Name.." #"..animalId.." | "..tostring(animal:GetAttribute("Behavior") or "Unobserved").." | [E] Observe"
    if animal.Name=="Deer" and possessions.selectedSpear() then
     if not mature then desc=desc.." | Juvenile protected"
     elseif animal.Parent and animal.Parent:GetAttribute("HuntProtected") then desc=desc.." | Adult reserve protected"
     else desc=desc.." | [Click] Hunt" end
    end
   end
  end
  if armed and armed[2]=="vegetation" and type(armed[3])=="string" and (armed[3]:match("^([^|]+)|") or armed[3])=="stoneSickle" and pointedResource(target)=="berries" then desc=desc.." | Alt-click: uproot" end
  if armed and not animal and armed[2]~="wildlife" and not (pointedResource(target) and (armed[2]=="backfill" or armed[2]=="plant" or armed[2]=="plantBerry")) then desc=(pointedResource(target) and desc~="" and (desc.." | ") or "")..armed[1].." [click] | E interact | X hands"..(preview.answer and "\n"..(preview.answer.ok and "Ready: " or "Blocked: ")..tostring(preview.answer.reason) or "") end
  if target and desc=="" then local model=target:FindFirstAncestorOfClass("Model"); if model and model:FindFirstChildOfClass("Humanoid") then desc="[Ctrl+E] Offer rainwater findings | Ctrl+Shift+E friendship | Ctrl+Alt+E decline or withdraw" end end
  if desc=="" and target and target~=workspace.Terrain then desc="[E] Interact" end; prompt.Text=desc..(result~="" and ((desc~="" and "\n" or "")..result) or ""); prompt.Visible=prompt.Text~=""
 end)
 civDataEvent.OnClientEvent:Connect(function(data)
  if type(data)~="table" then return end
  if data.type=="playerState" and data.inventory then
   if not possessions.hearthLoaded then
    possessions.hearthLoaded=true
    if data.hearthBar and data.hearthBar.keys and #data.hearthBar.keys==8 then
     assigned=table.clone(data.hearthBar.keys)
     selected=data.hearthBar.selected or 1
     for i=2,8 do if assigned[i]~="empty" then possessions.manualBindings[assigned[i]]=true end end
     possessions.resumeSlot=true
    end
   end
   observing=data.mode=="observer"; if not observing then possessions.commerce.renderOrder(data.materialOrder) end; possessions.torchBurning=data.torchBurning==true; possessions.observeInventory(data.inventory); inv=data.inventory; capacity=data.inventoryCapacity or 6; used=data.inventoryUsed or 0; lit=data.localLight or 1; possessions.sync()
   local n=data.needs or {}; meter(1,(data.health or 0)/math.max(1,data.maxHealth or 100)); meter(2,n.energy); meter(3,n.hunger); meter(4,n.warmth)
   nearBench=data.nearWorkbench==true; nearHearth=data.nearHearth==true; buildFunds=data.buildFunds or inv; knowledge=data.craftKnowledge or {}
   local supplies=data.localStock
   possessions.stockLabel.Text=type(supplies)=="table" and ("Nearby store: "..tostring(supplies.wood or 0).." wood | "..tostring(supplies.stone or 0).." stone | "..tostring(supplies.berries or 0).." berries") or "Communal supplies: approach your settlement storage"
   refreshRecipes()
   station.Text=(nearBench and "Workbench nearby" or "Hands")..(nearHearth and " | Cooking hearth nearby" or " | No hearth nearby")
   knowledge=data.craftKnowledge or {}; local names={}; for k in pairs(knowledge) do table.insert(names,k) end; table.sort(names)
   known.Text=#names>0 and ("Your discoveries: "..table.concat(names,", ")) or "Try combining materials. Unsuccessful experiments retain materials."
   if craft.Visible then updateCraft() end
   observing=data.mode=="observer"; bar.Visible=screenGui:GetAttribute("InterfaceShowHUD")~=false and (not screenGui:GetAttribute("InterfaceModal") or screenGui:GetAttribute("ActivePanel")=="Inventory"); hud.Visible=bar.Visible
   if observing then possessions.commerce.close(); setSprint(false); heldMouse=false; possessions.closeChest(); possessions.drag=nil;  craft.Visible=false; armed=nil end
   possessions.instructions.Text=observing and "Observer inventory: read-only. Press F for direct play. I closes." or "Select an item or drag to a hotbar slot. Mouse: drag outside to drop; Shift-drag to give. Touch: use Drop. I/U closes."
   possessions.dropButton.Visible=not observing;possessions.clearButton.Visible=not observing;possessions.repairButton.Visible=not observing
   if possessions.resumeSlot and not observing then
    possessions.resumeSlot=false
    selectSlot(amount(assigned[selected])>0 and selected or 1)
   end
   refreshBar(); if pack.Visible then refreshPack() end
   screenGui:SetAttribute("PlayerStateReady",true)
  elseif data.type=="modeChange" then
   observing=data.mode=="observer"; bar.Visible=screenGui:GetAttribute("InterfaceShowHUD")~=false and (not screenGui:GetAttribute("InterfaceModal") or screenGui:GetAttribute("ActivePanel")=="Inventory"); hud.Visible=bar.Visible
   if observing then possessions.commerce.close(); setSprint(false); heldMouse=false; pack.Visible=false; possessions.closeChest(); possessions.drag=nil;  craft.Visible=false; armed=nil else selectSlot(1) end
  elseif data.type=="materialQuotes" then
   possessions.commerce.show(data)
  elseif data.type=="materialOrderStatus" then
   if not observing and type(data.order)=="table" then
    possessions.commerce.renderOrder(data.order)
    if data.order.stage=="delivered" then showToast("Commission delivered: 1 leather for 2 stone",Color3.fromRGB(150,220,150))
    elseif data.order.stage=="cancelled" then showToast("Commission ended. No payment taken.",gold) end
   end
  elseif data.type=="chestState" then
   possessions.commerce.close(); craft.Visible=false; possessions.showChest(data); refreshPack()
  elseif data.type=="actionResult" then
   if data.action=="materialTrade" or data.action=="materialQuotes" or data.action=="materialOrderCancel" then possessions.commerce.result(data) end
   if data.action=="gear" and data.success and (data.message=="Crafted a stone tool" or data.message=="Crafted a hafted stone tool") then counts={wood=0,stone=0,fiber=0} end
   if data.action=="interact" then cropReleaseToken=data.success and type(data.releaseToken)=="string" and data.releaseToken or nil end
   if data.inventory then possessions.observeInventory(data.inventory); inv=data.inventory; used=data.inventoryUsed or used; capacity=data.inventoryCapacity or capacity;
    possessions.sync()
    refreshBar(); if pack.Visible then refreshPack() end; refreshRecipes(); if craft.Visible then updateCraft() end end
   if data.action~="sprint" then if (data.action=="gear" or data.action=="withdrawStock" or data.action=="wildlife" or data.action=="materialTrade") and data.success then showToast(data.message or "Done",Color3.fromRGB(150,220,150)) elseif not data.success then showToast(tostring(data.message or "Action blocked"),Color3.fromRGB(240,165,130)) end; result=(data.success and "" or "Blocked: ")..tostring(data.message or ""); possessions.feedback.Text=result; if craft.Visible then craftResult.Text=result end end
  end
 end)
 refreshBar()
 do
  local fallback=Instance.new("ScreenGui");fallback.Name="HeelKawnEmergencyNavigation";fallback.ResetOnSpawn=false;fallback.DisplayOrder=26;fallback.Parent=screenGui.Parent
  local menu=frame("EssentialTabs",fallback,8,52,324,36);menu.BackgroundTransparency=.1
  for i,row in ipairs({{"Inventory [I]","Inventory"},{"Craft [C]","Craft"},{"Build [B]","Build"},{"Trade [K]","Trade"}}) do
   local command=row[2];button(menu,row[1],(i-1)*81+2,2,77,32,function() screenGui.Parent.HeelKawnUINavigation:Fire(command) end)
  end
  task.spawn(function() while fallback.Parent do local shell=screenGui.Parent:FindFirstChild("HeelKawnInterface");fallback.Enabled=not (shell and shell:GetAttribute("NavigationReady"));task.wait(.5) end end)
 end
 screenGui:SetAttribute("HUDReady",true)
 if workspace:GetAttribute("HeelKawnActionsReady") then playerActionEvent:FireServer("clientReady") end
end)

