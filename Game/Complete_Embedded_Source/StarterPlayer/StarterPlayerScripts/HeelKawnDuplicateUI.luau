-- =====================================================================
-- HEELKAWN DUPLICATE TEST UI (Studio-only)
-- Small test panel for the EntityDuplication framework. Appears only in
-- Studio playtests. Lets the tester duplicate the NPC nearest to the
-- mouse click / a chosen target, recall all their duplicates, and view
-- live status. This is a development tool, not shipped gameplay UI.
-- =====================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

if not RunService:IsStudio() then return end

local remote = ReplicatedStorage:WaitForChild("HeelKawnDuplicateAction", 10)
if not remote then return end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- // Panel construction ------------------------------------------------

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "HeelKawnDuplicateTestUI"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset=false
screenGui.DisplayOrder=17
screenGui.Enabled=false
screenGui.Parent = playerGui

local panel = Instance.new("ScrollingFrame")
panel.Name = "Panel"
panel.Size = UDim2.new(0, 250, 0.72, 0)
panel.CanvasSize = UDim2.fromOffset(0, 1330)
panel.ScrollBarThickness = 5
panel.Position = UDim2.new(1, -264, 0.14, 0)
panel.BackgroundColor3 = Color3.fromRGB(28, 30, 36)
panel.BackgroundTransparency = 0.04
panel.BorderSizePixel = 0
panel.Active = true
panel.Draggable = false
panel.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = panel

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Size = UDim2.new(1, -16, 0, 24)
title.Position = UDim2.fromOffset(8, 6)
title.BackgroundTransparency = 1
title.Text = "Companion Command | Studio"
title.TextColor3 = Color3.fromRGB(235, 235, 240)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local statusLabel = Instance.new("TextLabel")
statusLabel.Name = "Status"
statusLabel.Size = UDim2.new(1, -16, 0, 56)
statusLabel.Position = UDim2.fromOffset(8, 32)
statusLabel.BackgroundTransparency = 1
statusLabel.TextColor3 = Color3.fromRGB(160, 200, 255)
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 12
statusLabel.TextWrapped = true
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.TextYAlignment = Enum.TextYAlignment.Top
statusLabel.Text = "Ready. Click an NPC to select."
statusLabel.Parent = panel

local function makeButton(name, text, yPos)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = UDim2.new(1, -16, 0, 28)
	btn.Position = UDim2.fromOffset(8, yPos)
	btn.BackgroundColor3 = Color3.fromRGB(65, 85, 78)
	btn.BorderSizePixel = 0
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.Parent = panel
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = btn
	return btn
end

local dupeBtn = makeButton("Duplicate", "Duplicate Selected", 92)
local followBtn = makeButton("Follow", "Follow Me", 124)
local holdBtn = makeButton("Hold", "Hold Position", 156)
local wanderBtn = makeButton("Wander", "Wander", 188)
local returnBtn = makeButton("Return", "Return To Me", 220)
local dismissBtn = makeButton("Dismiss", "Dismiss Command Scope", 252)

-- Combat stance section.
local stanceLabel = Instance.new("TextLabel")
stanceLabel.Name = "StanceLabel"
stanceLabel.Size = UDim2.new(1, -16, 0, 18)
stanceLabel.Position = UDim2.fromOffset(8, 284)
stanceLabel.BackgroundTransparency = 1
stanceLabel.Text = "Combat Stance"
stanceLabel.TextColor3 = Color3.fromRGB(200, 200, 210)
stanceLabel.Font = Enum.Font.GothamBold
stanceLabel.TextSize = 12
stanceLabel.TextXAlignment = Enum.TextXAlignment.Left
stanceLabel.Parent = panel

local function makeStanceButton(name, text, xPos, color)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = UDim2.fromOffset(72, 28)
	btn.Position = UDim2.fromOffset(xPos, 304)
	btn.BackgroundColor3 = color
	btn.BorderSizePixel = 0
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.Parent = panel
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 6)
	c.Parent = btn
	return btn
end

local passiveBtn = makeStanceButton("Passive", "Passive", 8, Color3.fromRGB(90, 110, 130))
local defensiveBtn = makeStanceButton("Defensive", "Defensive", 82, Color3.fromRGB(120, 130, 70))
local aggressiveBtn = makeStanceButton("Aggressive", "Aggressive", 156, Color3.fromRGB(170, 60, 60))

local hostileBtn = makeButton("MarkHostile", "Mark Selected Hostile", 336)
hostileBtn.BackgroundColor3 = Color3.fromRGB(140, 60, 120)

local attackBtn = makeButton("AttackTarget", "Attack Selected Target", 368)
attackBtn.BackgroundColor3 = Color3.fromRGB(160, 40, 40)

local ceaseBtn = makeButton("CeaseAttack", "Cease Attack", 400)
ceaseBtn.BackgroundColor3 = Color3.fromRGB(100, 100, 110)

local dummyBtn = makeButton("SpawnDummy", "Spawn Training Dummy", 432)
dummyBtn.BackgroundColor3 = Color3.fromRGB(140, 60, 120)

local removeBtn = makeButton("RemoveDummies", "Remove Training Targets", 464)
local lineBtn = makeButton("Line", "Formation: Line", 496)
local columnBtn = makeButton("Column", "Formation: Column", 528)
local wedgeBtn = makeButton("Wedge", "Formation: Wedge", 560)
for _, pair in ipairs({{lineBtn, "line"}, {columnBtn, "column"}, {wedgeBtn, "wedge"}}) do
 pair[1].Activated:Connect(function() remote:FireServer("formation", pair[2]) end)
end
local closeBtn = makeButton("Close", "Hide Panel", 592)
followBtn.BackgroundColor3 = Color3.fromRGB(70, 150, 90)
holdBtn.BackgroundColor3 = Color3.fromRGB(150, 120, 50)
wanderBtn.BackgroundColor3 = Color3.fromRGB(90, 110, 160)
returnBtn.BackgroundColor3 = Color3.fromRGB(50, 130, 160)
dismissBtn.BackgroundColor3 = Color3.fromRGB(170, 70, 70)
closeBtn.BackgroundColor3 = Color3.fromRGB(70, 70, 80)

-- // Selection: click an NPC in the world to target it --------------------

local selected = nil
local selectedId = nil
local roster = {}
local scope = makeButton("Scope", "Command: All companions", 628)
local rows = {}
for i = 1, 3 do
 local row = makeButton("Roster" .. i, "Empty slot", 628 + i * 36)
 row.TextSize = 11
 rows[i] = row
 row.Activated:Connect(function()
  local member = roster[i]
  if not member then return end
  selectedId = member.id
  scope.Text = "Command: #" .. tostring(selectedId)
 end)
end
scope.Activated:Connect(function()
 selectedId = nil
 scope.Text = "Command: All companions"
end)
local manaLabel = Instance.new("TextLabel")
manaLabel.Size = UDim2.new(1, -16, 0, 24)
manaLabel.Position = UDim2.fromOffset(8, 750)
manaLabel.BackgroundTransparency = 1
manaLabel.TextColor3 = Color3.fromRGB(130, 200, 240)
manaLabel.Font = Enum.Font.GothamBold
manaLabel.TextSize = 13
manaLabel.Text = "Summoning | Mana: ..."
manaLabel.Parent = panel
local guardian = makeButton("SummonGuardian", "Summon Guardian | 40 mana", 780)
local wisp = makeButton("SummonWisp", "Summon Wisp | 25 mana", 816)
guardian.Activated:Connect(function() remote:FireServer("summon", "guardian") end)
wisp.Activated:Connect(function() remote:FireServer("summon", "wisp") end)
local raiseBtn = makeButton("RaiseCorpse", "Raise Fallen Target | 50 mana", 852)
local elements = {"Fire", "Water", "Earth", "Wind", "Light", "Shadow"}
local a, b = 1, 2
local spellKey = nil
local first = makeButton("FirstElement", "First: Fire", 920)
local second = makeButton("SecondElement", "Second: Water", 952)
local craft = makeButton("CraftSpell", "Discover combination", 984)
local cast = makeButton("CastSpell", "No spell selected", 1016)
first.Activated:Connect(function()
    a = a % #elements + 1
    first.Text = "First: " .. elements[a]
end)
second.Activated:Connect(function()
    b = b % #elements + 1
    second.Text = "Second: " .. elements[b]
end)
craft.Activated:Connect(function()
    remote:FireServer("craftSpell", elements[a], elements[b])
end)
cast.Activated:Connect(function()
    if spellKey then remote:FireServer("castSpell", spellKey, selected) end
end)
local book = {}
local bookIndex = 0
local bookBtn = makeButton("Spellbook", "Spellbook: 0 / 15", 1052)
bookBtn.Activated:Connect(function()
    if #book == 0 then return end
    bookIndex = bookIndex % #book + 1
    local entry = book[bookIndex]
    spellKey = entry.key
    cast.Text = "Cast " .. entry.name .. " | " .. tostring(entry.cost)
    bookBtn.Text = string.format("Spellbook: %d/%d | Next", bookIndex, #book)
end)
local sample = nil
local spawnLab = makeButton("MaterialLab", "Spawn material samples", 1100)
local reactLab = makeButton("ReactMaterial", "Apply first element | 10 mana", 1136)
local clearLab = makeButton("ClearMaterial", "Clear material samples", 1172)
spawnLab.Activated:Connect(function() remote:FireServer("spawnSamples") end)
reactLab.Activated:Connect(function()
    if sample and sample.Parent then remote:FireServer("reactSample", sample, elements[a]) end
end)
clearLab.Activated:Connect(function() sample=nil; remote:FireServer("clearSamples") end)
-- Group the original interactive controls; no replacement remote commands.
do
 local chrome=Instance.new("Frame");chrome.Name="StudioLabWindow";chrome.Size=UDim2.fromOffset(510,450);chrome.BackgroundColor3=Color3.fromRGB(25,30,29);chrome.Parent=screenGui;chrome.Active=true
 local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,8);c.Parent=chrome
 local groups={{},{},{},{}};local original=panel:GetChildren()
 table.sort(original,function(a,b) return (a:IsA("GuiObject") and a.Position.Y.Offset or -1)<(b:IsA("GuiObject") and b.Position.Y.Offset or -1) end)
 for _,o in ipairs(original) do if o:IsA("GuiObject") and o~=title and o~=statusLabel and o~=closeBtn and o~=scope then
  local y=o.Position.Y.Offset;local k=y>=1100 and 4 or y>=750 and 3 or y>=284 and y<496 and 2 or 1
  table.insert(groups[k],o)
 end end
 panel.Parent=chrome;panel.Position=UDim2.fromOffset(12,150);panel.Size=UDim2.fromOffset(486,288);panel.BackgroundTransparency=1;panel.ClipsDescendants=true
 title.Parent=chrome;title.Text="STUDIO LAB · NOT NORMAL GAMEPLAY";title.Position=UDim2.fromOffset(14,6);title.Size=UDim2.fromOffset(380,28)
 statusLabel.Parent=chrome;statusLabel.Position=UDim2.fromOffset(14,39);statusLabel.Size=UDim2.fromOffset(482,42)
 closeBtn.Parent=chrome;closeBtn.Position=UDim2.fromOffset(404,8);closeBtn.Size=UDim2.fromOffset(94,28);closeBtn.Text="Close"
 scope.Parent=chrome;scope.Position=UDim2.fromOffset(12,82);scope.Size=UDim2.fromOffset(486,26)
 local tabs={}
 local function selectTab(n)
  for k,g in ipairs(groups) do local y=4
   for _,o in ipairs(g) do o.Visible=k==n;if k==n then local h=o:IsA("TextButton") and 33 or 25;o.Position=UDim2.fromOffset(4,y);o.Size=UDim2.fromOffset(470,h);y+=h+5 end end
   if k==n then panel.CanvasSize=UDim2.fromOffset(0,y+4);panel.CanvasPosition=Vector2.zero end
   tabs[k].BackgroundColor3=k==n and Color3.fromRGB(75,104,83) or Color3.fromRGB(36,43,40)
  end
 end
 for n,name in ipairs({"Companions","Combat","Magic","Materials"}) do local b=makeButton("LabTab"..n,name,0);b.Parent=chrome;b.Position=UDim2.fromOffset(12+(n-1)*123,114);b.Size=UDim2.fromOffset(117,30);tabs[n]=b;b.Activated:Connect(function() selectTab(n) end) end
 selectTab(1)
end
task.spawn(function() local nav=playerGui:WaitForChild("HeelKawnUINavigation",60);if nav then nav.Event:Connect(function(c) if c=="Companions" then screenGui.Enabled=not screenGui.Enabled;if screenGui.Enabled then remote:FireServer("status") end end end) end end)
local lastNotice = 0

local function findCharacterModel(inst)
	local node = inst
	while node and node ~= workspace do
		if node:IsA("Model") and node:FindFirstChildOfClass("Humanoid") then
			return node
		end
		node = node.Parent
	end
	return nil
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or not screenGui.Enabled then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end
	local mouse = player:GetMouse()
	if not mouse.Target then return end
	-- Ignore clicks on our own panel.
	local guiObjects = playerGui:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y)
	for _, gui in ipairs(guiObjects) do
		if gui:IsDescendantOf(screenGui) then return end
	end
	local lab = workspace:FindFirstChild("HeelKawnMaterialLab")
    if lab and mouse.Target.Parent == lab then
        sample = mouse.Target
        statusLabel.Text = "Material: " .. sample.Name
        return
    end
    local model = findCharacterModel(mouse.Target)
	if model then
		selected = model
		statusLabel.Text = "Selected: " .. model.Name
	end
end)

raiseBtn.Activated:Connect(function()
    if selected and selected.Parent then remote:FireServer("raiseCorpse", selected) end
end)

-- // Server replies ------------------------------------------------------

remote.OnClientEvent:Connect(function(kind, ...)
 if kind ~= "status" then lastNotice = os.clock() end
	if kind == "spellDiscovered" then
        local key, name, cost = ...
        spellKey = key
        cast.Text = "Cast " .. name .. " | " .. tostring(cost)
        statusLabel.Text = "Discovered: " .. name
    elseif kind == "notice" then
		statusLabel.Text = tostring((...))
	elseif kind == "spawnResult" then
		local ok, detail = ...
		if ok then
			statusLabel.Text = "Spawned: " .. tostring(detail)
		else
			statusLabel.Text = "Failed: " .. tostring(detail)
		end
		
	elseif kind == "recallResult" then
		statusLabel.Text = string.format("Dismissed %d duplicate(s) permanently.", (select(1, ...)))
		
	elseif kind == "commandResult" then
		local count, commandName = ...
		statusLabel.Text = string.format("Command '%s' accepted by %d duplicate(s).",
			tostring(commandName), count)
		
	elseif kind == "status" then
        local s = ...
        book = s.spells or {}
        bookIndex = 0
        for i, entry in ipairs(book) do
            if entry.key == spellKey then bookIndex = i; break end
        end
        bookBtn.Text = string.format("Spellbook: %d/15 discovered | Next", #book)
        manaLabel.Text = string.format("Summoning | Mana: %d/100", s.mana or 0)
        roster = s.mineDetail or {}
        table.sort(roster, function(a,b) return a.id < b.id end)
        local found = false
        for i, row in ipairs(rows) do
            local member = roster[i]
            row.Text = member and string.format("#%d | %d/%d HP | %s", member.id, math.ceil(member.health or 0), math.ceil(member.maxHealth or 0), member.state or "?") or "Empty slot"
            if member and member.id == selectedId then found = true end
            row.BackgroundColor3 = member and member.id == selectedId and Color3.fromRGB(115, 95, 49) or Color3.fromRGB(65, 85, 78)
        end
        if selectedId and not found then
            selectedId = nil
            scope.Text = "Command: All companions"
        end
        if os.clock() - lastNotice < 4 then return end
		local stateText = {}
		for _, d in ipairs(s.mineDetail or {}) do
			local combatInfo = ""
			if d.combatPhase and d.combatPhase ~= "none" then
				combatInfo = "/" .. d.combatPhase
			elseif d.combatMode then
				combatInfo = "/" .. d.combatMode
			end
			table.insert(stateText, (d.state or "?") .. combatInfo)
		end
		statusLabel.Text = string.format("Mine: %d/%d [%s]  Global: %d/%d",
			s.mine, s.maxPerPlayer,
			#stateText > 0 and table.concat(stateText, ", ") or "none",
			s.total, s.maxGlobal)
	elseif kind == "combatModeResult" then
		local count, mode = ...
		statusLabel.Text = string.format("Stance '%s' set on %d duplicate(s).",
			tostring(mode), count)
		
	elseif kind == "hostileResult" then
		local ok, detail = ...
		if ok then
			statusLabel.Text = "Marked hostile: " .. tostring(detail)
		else
			statusLabel.Text = "Mark failed: " .. tostring(detail)
		end
	elseif kind == "attackResult" then
		local count, reason = ...
		if count > 0 then
			statusLabel.Text = string.format("%d duplicate(s) attacking target.", count)
		else
			statusLabel.Text = "Attack failed: " .. tostring(reason)
		end
		
	elseif kind == "ceaseResult" then
		statusLabel.Text = string.format("%d duplicate(s) stood down.", (select(1, ...)))
		
	elseif kind == "dummyResult" then
		local ok, detail = ...
		if ok then
			statusLabel.Text = "Spawned: " .. tostring(detail)
		else
			statusLabel.Text = "Dummy failed: " .. tostring(detail)
		end
	end
end)

dupeBtn.MouseButton1Click:Connect(function()
	if not selected or not selected.Parent then
		statusLabel.Text = "No selection. Click an NPC first."
		return
	end
	remote:FireServer("duplicate", selected)
end)

followBtn.MouseButton1Click:Connect(function()
	remote:FireServer("command", "followCreator", nil, selectedId)
end)

holdBtn.MouseButton1Click:Connect(function()
	remote:FireServer("command", "holdPosition", nil, selectedId)
end)

wanderBtn.MouseButton1Click:Connect(function()
	remote:FireServer("command", "wander", nil, selectedId)
end)

returnBtn.MouseButton1Click:Connect(function()
	-- Recall-to-creator (movement only): duplicates walk back toward
	-- you but keep existing. Dismiss below removes them permanently.
	remote:FireServer("command", "returnToCreator", nil, selectedId)
end)

dismissBtn.MouseButton1Click:Connect(function()
	-- Permanent removal of all the caller's duplicates.
	if selectedId then remote:FireServer("dismissOne", selectedId) else remote:FireServer("recall") end
end)

passiveBtn.MouseButton1Click:Connect(function()
	remote:FireServer("combatMode", "passive", selectedId)
end)

defensiveBtn.MouseButton1Click:Connect(function()
	remote:FireServer("combatMode", "defensive", selectedId)
end)

aggressiveBtn.MouseButton1Click:Connect(function()
	remote:FireServer("combatMode", "aggressive", selectedId)
end)

hostileBtn.MouseButton1Click:Connect(function()
	if not selected or not selected.Parent then
		statusLabel.Text = "No selection. Click a character first."
		return
	end
	remote:FireServer("markHostile", selected)
end)

attackBtn.MouseButton1Click:Connect(function()
	if not selected or not selected.Parent then
		statusLabel.Text = "No selection. Click a character first."
		return
	end
	remote:FireServer("attackTarget", selected, selectedId)
end)

ceaseBtn.MouseButton1Click:Connect(function()
	remote:FireServer("ceaseAttack", selectedId)
end)

dummyBtn.MouseButton1Click:Connect(function()
	remote:FireServer("spawnDummy")
end)

removeBtn.MouseButton1Click:Connect(function()
 remote:FireServer("removeDummies")
end)

closeBtn.MouseButton1Click:Connect(function()
	screenGui.Enabled = false
end)

-- Toggle the panel with F9 when hidden is desired (F9 is also devconsole;
-- use RightCtrl+D as the toggle instead to avoid the clash).
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	if input.KeyCode == Enum.KeyCode.D
		and UserInputService:IsKeyDown(Enum.KeyCode.RightControl) then
		screenGui.Enabled = not screenGui.Enabled
		if screenGui.Enabled then remote:FireServer("status") end
	end
end)

-- Initial status poll, then a slow refresh so the duplicate count and
-- their behavioral states stay live in the panel.
remote:FireServer("status")
task.spawn(function()
	while screenGui.Parent do
		task.wait(2)
		if screenGui.Enabled then
			remote:FireServer("status")
		end
	end
end)

print("[HeelKawnDuplicateUI] test panel active (Studio only)")
