-- HeelKawn Observer / Debug Menu
-- F10 to toggle. Dev/observer tool for watching the simulation.
-- Shows world time, population, resources, clans, event log, speed controls, export.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local civDataEvent = ReplicatedStorage:WaitForChild("HeelKawnCivData")
local logEvent = ReplicatedStorage:WaitForChild("HeelKawnLog")
local playerActionEvent = ReplicatedStorage:WaitForChild("HeelKawnPlayerAction")
local modeEvent = ReplicatedStorage:WaitForChild("HeelKawnMode")

-- ================= BUILD THE GUI =================
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "HeelKawnObserver"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = false
screenGui.DisplayOrder = 15
screenGui.Enabled = false
screenGui.Parent = playerGui

local uiScale = Instance.new("UIScale")
uiScale.Scale = 1.0
uiScale.Parent = screenGui

-- Main panel (left side)
local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.new(0, 360, 1, -20)
panel.Position = UDim2.new(0, 10, 0, 10)
panel.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
panel.BackgroundTransparency = 0.05
panel.BorderSizePixel = 0
panel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 8)
panelCorner.Parent = panel

-- Title bar
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 36)
titleBar.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
titleBar.BorderSizePixel = 0
titleBar.Parent = panel

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 8)
titleCorner.Parent = titleBar

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -20, 1, 0)
title.Position = UDim2.new(0, 10, 0, 0)
title.BackgroundTransparency = 1
title.Text = "HEELKAWN OBSERVER"
title.TextColor3 = Color3.fromRGB(255, 200, 80)
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = titleBar

-- Scroll container for content
local scroll = Instance.new("ScrollingFrame")
scroll.Name = "Content"
scroll.Size = UDim2.new(1, 0, 1, -120)
scroll.Position = UDim2.new(0, 0, 0, 36)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 4
scroll.ScrollBarImageColor3 = Color3.fromRGB(80, 80, 100)
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = panel

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.Parent = scroll

-- Helper to create a labeled value row
local function makeRow(labelText, height)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -16, 0, height or 24)
	row.BackgroundTransparency = 1
	row.Parent = scroll

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(0.5, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = labelText
	lbl.TextColor3 = Color3.fromRGB(150, 160, 180)
	lbl.Font = Enum.Font.Gotham
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.Parent = row

	local val = Instance.new("TextLabel")
	val.Size = UDim2.new(0.5, -4, 1, 0)
	val.Position = UDim2.new(0.5, 4, 0, 0)
	val.BackgroundTransparency = 1
	val.Text = "---"
	val.TextColor3 = Color3.fromRGB(255, 255, 255)
	val.Font = Enum.Font.GothamBold
	val.TextSize = 12
	val.TextXAlignment = Enum.TextXAlignment.Right
	val.Parent = row

	return val
end

-- Stats rows
local timeVal = makeRow("Time:")
local tickVal = makeRow("Tick:")
local popVal = makeRow("Population:")
local speedVal = makeRow("Speed:")
local runtimeVal = makeRow("Simulation:")
local modelVal = makeRow("Decisions")
local proposalVal = makeRow("Choices / tools")
if game:GetService("RunService"):IsStudio() then task.spawn(function()
 local w=game:GetService("Workspace");local previous,lastChange=nil,os.clock()
 while runtimeVal.Parent do
  local pulse=w:GetAttribute("HeelKawnSchedulerPulse");local status=w:GetAttribute("HeelKawnRuntimeStatus") or "Starting"
  if pulse~=previous then previous=pulse;lastChange=os.clock() end
  local startup=w:GetAttribute("HeelKawnStartup") or ""
  if startup:find("error",1,true) then status="Fault - paused" elseif pulse and os.clock()-lastChange>5 then status="No scheduler pulse" end
  runtimeVal.Text=status;modelVal.Text=w:GetAttribute("HeelKawnModelWork") or "Starting"
  proposalVal.Text=tostring(w:GetAttribute("HeelKawnLocalChoices") or 0).." / "..tostring(w:GetAttribute("HeelKawnBenchTools") or 0)
  task.wait(1)
 end
end) end
local modeVal = makeRow("Game Mode:")
local woodVal = makeRow("Stockpile Wood:")
local stoneVal = makeRow("Stockpile Stone:")
local foodVal = makeRow("Stockpile Food:")
local structVal = makeRow("Components:")
local tierVal = makeRow("Settlement Tier:")
local branchVal = makeRow("Branch Settlements:")
-- Phase 8.6: per-settlement stockpile rows (dynamic, one per branch
-- settlement). Sits right under the branch count so the two read together.
local branchStockContainer = Instance.new("Frame")
branchStockContainer.Size = UDim2.new(1, -16, 0, 0)
branchStockContainer.AutomaticSize = Enum.AutomaticSize.Y
branchStockContainer.BackgroundTransparency = 1
branchStockContainer.Parent = scroll

local branchStockLayout = Instance.new("UIListLayout")
branchStockLayout.Padding = UDim.new(0, 2)
branchStockLayout.Parent = branchStockContainer
local clanCountVal = makeRow("Clans:")
local ashaVal = makeRow("Community Asha:")
local harmonyVal = makeRow("Harmony Index:")
local birthsVal = makeRow("Total Births:")
local deathsVal = makeRow("Total Deaths:")
local partnerVal = makeRow("Partnerships:")
local bondVal = makeRow("Avg / Max Bond:")
local ageDistVal = makeRow("Age Dist (C/A/E):")
local diseaseVal = makeRow("Diseases:")
local legendVal = makeRow("Legends:")

-- Section divider
local divider1 = Instance.new("Frame")
divider1.Size = UDim2.new(1, -16, 0, 1)
divider1.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
divider1.BorderSizePixel = 0
divider1.Parent = scroll

-- Clans header
local clansHeader = Instance.new("TextLabel")
clansHeader.Size = UDim2.new(1, -16, 0, 20)
clansHeader.BackgroundTransparency = 1
clansHeader.Text = "CLANS"
clansHeader.TextColor3 = Color3.fromRGB(255, 200, 80)
clansHeader.Font = Enum.Font.GothamBold
clansHeader.TextSize = 11
clansHeader.TextXAlignment = Enum.TextXAlignment.Left
clansHeader.Parent = scroll

local clansText = Instance.new("TextLabel")
clansText.Size = UDim2.new(1, -16, 0, 60)
clansText.BackgroundTransparency = 1
clansText.Text = "No clans formed yet."
clansText.TextColor3 = Color3.fromRGB(180, 180, 200)
clansText.Font = Enum.Font.Code
clansText.TextSize = 10
clansText.TextXAlignment = Enum.TextXAlignment.Left
clansText.TextYAlignment = Enum.TextYAlignment.Top
clansText.Parent = scroll

-- Section divider 2
local divider2 = Instance.new("Frame")
divider2.Size = UDim2.new(1, -16, 0, 1)
divider2.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
divider2.BorderSizePixel = 0
divider2.Parent = scroll

-- Event log header
local logHeader = Instance.new("TextLabel")
logHeader.Size = UDim2.new(1, -16, 0, 20)
logHeader.BackgroundTransparency = 1
logHeader.Text = "EVENT LOG (recent)"
logHeader.TextColor3 = Color3.fromRGB(255, 200, 80)
logHeader.Font = Enum.Font.GothamBold
logHeader.TextSize = 11
logHeader.TextXAlignment = Enum.TextXAlignment.Left
logHeader.Parent = scroll

local logText = Instance.new("TextLabel")
logText.Size = UDim2.new(1, -16, 0, 120)
logText.BackgroundTransparency = 1
logText.Text = "Waiting for events..."
logText.TextColor3 = Color3.fromRGB(160, 170, 190)
logText.Font = Enum.Font.Code
logText.TextSize = 9
logText.TextXAlignment = Enum.TextXAlignment.Left
logText.TextYAlignment = Enum.TextYAlignment.Top
logText.TextWrapped = true
logText.Parent = scroll

-- ================= CONTROL BAR (bottom) =================
local controlBar = Instance.new("Frame")
controlBar.Name = "Controls"
controlBar.Size = UDim2.new(1, -12, 0, 76)
controlBar.AnchorPoint = Vector2.new(0, 1)
controlBar.Position = UDim2.new(0, 6, 1, -6)
controlBar.BackgroundColor3 = Color3.fromRGB(20, 20, 28)
controlBar.BorderSizePixel = 0
controlBar.Parent = panel

local controlCorner = Instance.new("UICorner")
controlCorner.CornerRadius = UDim.new(0, 8)
controlCorner.Parent = controlBar

local controlLayout = Instance.new("UIGridLayout")
controlLayout.FillDirection = Enum.FillDirection.Horizontal
controlLayout.FillDirectionMaxCells = 5
controlLayout.CellSize = UDim2.new(0.2, -5, 0, 32)
controlLayout.CellPadding = UDim2.fromOffset(4, 4)
controlLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
controlLayout.VerticalAlignment = Enum.VerticalAlignment.Center
controlLayout.SortOrder = Enum.SortOrder.LayoutOrder
controlLayout.Parent = controlBar

local function makeButton(text, color)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, 64, 0, 28)
	btn.BackgroundColor3 = color or Color3.fromRGB(40, 40, 55)
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 13
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = true
	btn.LayoutOrder = #controlBar:GetChildren()
	btn.Parent = controlBar

	local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = btn

	return btn
end

local btnPause = makeButton("Pause", Color3.fromRGB(80, 30, 30))
local btn1x = makeButton("1x", Color3.fromRGB(60, 100, 60))
local btn2x = makeButton("2x")
local btn4x = makeButton("4x")
local btn8x = makeButton("8x")
local btn16x = makeButton("16x", Color3.fromRGB(100, 60, 60))
local btnExport = makeButton("AI Report", Color3.fromRGB(80, 60, 40))
local btnPeople = makeButton("People", Color3.fromRGB(50, 50, 80))
local btnMode = makeButton("Mode", Color3.fromRGB(60, 60, 90))
local btnNightVision = makeButton("Night Vision", Color3.fromRGB(35, 60, 90))

-- ================= EXPORT WINDOW =================
local exportFrame = Instance.new("Frame")
exportFrame.Name = "ExportWindow"
exportFrame.Size = UDim2.new(0.88, 0, 0.82, 0)
exportFrame.AnchorPoint = Vector2.new(0.5, 0.5)
exportFrame.Position = UDim2.fromScale(0.5,0.5)
exportFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
exportFrame.BackgroundTransparency = 0.03
exportFrame.BorderSizePixel = 0
exportFrame.Visible = false
exportFrame.Parent = screenGui
exportFrame.Active = true
local exportLimit=Instance.new("UISizeConstraint"); exportLimit.MaxSize=Vector2.new(900,750); exportLimit.Parent=exportFrame

local exportCorner = Instance.new("UICorner")
exportCorner.CornerRadius = UDim.new(0, 8)
exportCorner.Parent = exportFrame

local exportTitle = Instance.new("TextLabel")
exportTitle.Size = UDim2.new(1, -40, 0, 30)
exportTitle.Position = UDim2.new(0, 10, 0, 5)
exportTitle.BackgroundTransparency = 1
exportTitle.Text = "WORLD STATE EXPORT"
exportTitle.TextColor3 = Color3.fromRGB(255, 200, 80)
exportTitle.Font = Enum.Font.GothamBold
exportTitle.TextSize = 14
exportTitle.TextXAlignment = Enum.TextXAlignment.Left
exportTitle.Parent = exportFrame

local exportClose = Instance.new("TextButton")
exportClose.Size = UDim2.new(0, 30, 0, 30)
exportClose.Position = UDim2.new(1, -35, 0, 5)
exportClose.BackgroundColor3 = Color3.fromRGB(80, 30, 30)
exportClose.Text = "X"
exportClose.TextColor3 = Color3.fromRGB(255, 255, 255)
exportClose.Font = Enum.Font.GothamBold
exportClose.TextSize = 12
exportClose.BorderSizePixel = 0
exportClose.Parent = exportFrame

local exportCorner2 = Instance.new("UICorner")
exportCorner2.CornerRadius = UDim.new(0, 4)
exportCorner2.Parent = exportClose

local exportScroll = Instance.new("ScrollingFrame")
exportScroll.Size = UDim2.new(1, -20, 1, -94)
exportScroll.Position = UDim2.new(0, 10, 0, 40)
exportScroll.BackgroundTransparency = 1
exportScroll.ScrollBarThickness = 4
exportScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
exportScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
exportScroll.Parent = exportFrame

local exportText = Instance.new("TextBox")
exportText.Size = UDim2.new(1, 0, 0, 0)
exportText.BackgroundTransparency = 1
exportText.Text = "Loading..."
exportText.ClearTextOnFocus = false
exportText.MultiLine = true
exportText.TextEditable = true -- local copy buffer only; edits never reach the server
exportText.MaxVisibleGraphemes=12000 -- renderer limit is separate from stored/copyable string
exportText.TextColor3 = Color3.fromRGB(200, 210, 230)
exportText.Font = Enum.Font.Code
exportText.TextSize = 16
exportText.TextXAlignment = Enum.TextXAlignment.Left
exportText.TextYAlignment = Enum.TextYAlignment.Top
exportText.TextWrapped = true
exportText.AutomaticSize = Enum.AutomaticSize.Y
exportText.Parent = exportScroll

-- Diagnostic reports are paged so a large live snapshot is never sent as one remote payload.
local diagPage, diagTotal = 1, 1
local diagPhysicalMode=false
local diagControls = Instance.new("Frame")
diagControls.Name = "DiagnosticControls"
diagControls.BackgroundTransparency = 1
diagControls.Size = UDim2.new(1, -20, 0, 40)
diagControls.Position = UDim2.new(0, 10, 1, -44)
diagControls.Parent = exportFrame
local function diagButton(name, x, width)
	local b = Instance.new("TextButton")
	b.Text = name
	b.Size = UDim2.new(0, width, 0, 30)
	b.Position = UDim2.new(0, x, 0, 3)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 11
	b.TextColor3 = Color3.fromRGB(235, 235, 245)
	b.BackgroundColor3 = Color3.fromRGB(48, 53, 72)
	b.Parent = diagControls
	return b
end
local diagRaw=Instance.new("TextButton"); diagRaw.Text="5-page report"; diagRaw.Size=UDim2.fromOffset(86,26); diagRaw.Position=UDim2.new(1,-128,0,6); diagRaw.Font=Enum.Font.GothamBold; diagRaw.TextSize=11; diagRaw.BackgroundColor3=Color3.fromRGB(48,53,72); diagRaw.TextColor3=Color3.fromRGB(235,235,245); diagRaw.Visible=false; diagRaw.Parent=exportFrame
 diagRaw.Activated:Connect(function() playerActionEvent:FireServer("diagnosticPage",1) end)
local diagPrev = diagButton("Previous", 0, 72)
local diagNext = diagButton("Next", 78, 58)
local diagPhysical=diagButton("Physical evidence",144,116); diagPhysical.Visible=false
 diagPhysical.Activated:Connect(function() playerActionEvent:FireServer("physicalEvidence",1,true) end)
local diagSelect = diagButton("Select all", 0, 132); diagSelect.Visible=false; diagSelect.Activated:Connect(function() exportText:CaptureFocus(); task.defer(function() exportText.CursorPosition=#exportText.Text+1; exportText.SelectionStart=1 end) end)
local diagLabel = Instance.new("TextLabel")
diagLabel.BackgroundTransparency = 1
diagLabel.Position = UDim2.new(0, 268, 0, 0)
diagLabel.Size = UDim2.new(1, -268, 1, 0)
diagLabel.TextColor3 = Color3.fromRGB(200, 210, 230)
diagLabel.Font = Enum.Font.Gotham
diagLabel.TextSize = 13
diagLabel.TextWrapped = true
diagLabel.Text = "Click text, Ctrl+A, Ctrl+C to copy."
diagLabel.Parent = diagControls
diagPrev.MouseButton1Click:Connect(function()
	if diagPage > 1 then playerActionEvent:FireServer(diagPhysicalMode and "physicalEvidence" or "diagnosticPage", diagPage - 1) end
end)
diagNext.MouseButton1Click:Connect(function()
	if diagPage < diagTotal then playerActionEvent:FireServer(diagPhysicalMode and "physicalEvidence" or "diagnosticPage", diagPage + 1) end
end)

-- ================= PEOPLE WINDOW =================
local peopleFrame = Instance.new("Frame")
peopleFrame.Name = "PeopleWindow"
peopleFrame.Size = UDim2.new(0.8, 0, 0.82, 0)
peopleFrame.AnchorPoint = Vector2.new(0.5, 0.5)
peopleFrame.Position = UDim2.fromScale(0.5,0.5)
peopleFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
peopleFrame.BackgroundTransparency = 0.03
peopleFrame.BorderSizePixel = 0
peopleFrame.Visible = false
peopleFrame.Parent = screenGui
peopleFrame.Active = true
local peopleLimit=Instance.new("UISizeConstraint"); peopleLimit.MaxSize=Vector2.new(780,720); peopleLimit.Parent=peopleFrame

local peopleCorner = Instance.new("UICorner")
peopleCorner.CornerRadius = UDim.new(0, 8)
peopleCorner.Parent = peopleFrame

local peopleTitle = Instance.new("TextLabel")
peopleTitle.Size = UDim2.new(1, -40, 0, 30)
peopleTitle.Position = UDim2.new(0, 10, 0, 5)
peopleTitle.BackgroundTransparency = 1
peopleTitle.Text = "POPULATION DETAILS"
peopleTitle.TextColor3 = Color3.fromRGB(255, 200, 80)
peopleTitle.Font = Enum.Font.GothamBold
peopleTitle.TextSize = 14
peopleTitle.TextXAlignment = Enum.TextXAlignment.Left
peopleTitle.Parent = peopleFrame

local peopleClose = Instance.new("TextButton")
peopleClose.Size = UDim2.new(0, 30, 0, 30)
peopleClose.Position = UDim2.new(1, -35, 0, 5)
peopleClose.BackgroundColor3 = Color3.fromRGB(80, 30, 30)
peopleClose.Text = "X"
peopleClose.TextColor3 = Color3.fromRGB(255, 255, 255)
peopleClose.Font = Enum.Font.GothamBold
peopleClose.TextSize = 12
peopleClose.BorderSizePixel = 0
peopleClose.Parent = peopleFrame

local peopleCorner2 = Instance.new("UICorner")
peopleCorner2.CornerRadius = UDim.new(0, 4)
peopleCorner2.Parent = peopleClose

local peopleScroll = Instance.new("ScrollingFrame")
peopleScroll.Size = UDim2.new(1, -20, 1, -50)
peopleScroll.Position = UDim2.new(0, 10, 0, 40)
peopleScroll.BackgroundTransparency = 1
peopleScroll.ScrollBarThickness = 4
peopleScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
peopleScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
peopleScroll.Parent = peopleFrame

local peopleListLayout = Instance.new("UIListLayout")
peopleListLayout.Padding = UDim.new(0, 2)
peopleListLayout.Parent = peopleScroll

-- ================= STATE =================
local recentLogs = {}
local maxLogs = 15
local currentSpeed = 1
local nightVisionOn = false -- A9 fix: declared before first use

-- Game Modes (Phase 11.4): cycle order + tracked index for the Mode button
local modeOrder = { "settlement", "harmony", "trial" }
local currentModeIndex = 1

-- ================= EVENT HANDLERS =================

-- Toggle menu with F10; separate Studio launcher stays clickable when the menu is closed.
local launcher=Instance.new("ScreenGui"); launcher.Name="HeelKawnCreatorLauncher"; launcher.ResetOnSpawn=false; launcher.IgnoreGuiInset=false; launcher.DisplayOrder=16; launcher.Parent=playerGui
local launch=Instance.new("TextButton"); launch.Name="CreatorToggle"; launch.AnchorPoint=Vector2.new(1,0); launch.Position=UDim2.new(1,-12,0,78); launch.Size=UDim2.fromOffset(126,30); launch.BackgroundColor3=Color3.fromRGB(38,45,54); launch.TextColor3=Color3.fromRGB(235,220,181); launch.Font=Enum.Font.GothamMedium; launch.TextSize=14; launch.Text="Creator [F10]"; launch.Visible=false; launch.Parent=launcher
local launchCorner=Instance.new("UICorner"); launchCorner.CornerRadius=UDim.new(0,5); launchCorner.Parent=launch
local lastToggle=-10
local function toggleCreator()
 if UserInputService:GetFocusedTextBox() then return end
 local now=os.clock(); if now-lastToggle<0.18 then return end; lastToggle=now
 screenGui.Enabled=not screenGui.Enabled; launch.Text=screenGui.Enabled and "Close creator" or "Creator [F10]"
end
screenGui:GetPropertyChangedSignal("Enabled"):Connect(function()
 launch.Text=screenGui.Enabled and "Close creator" or "Creator [F10]"
end)
launch.Activated:Connect(toggleCreator)
task.spawn(function() local nav=playerGui:WaitForChild("HeelKawnUINavigation",60);if nav then nav.Event:Connect(function(c) if c=="Creator" and game:GetService("RunService"):IsStudio() then toggleCreator() end end) end end)
game:GetService("ContextActionService"):BindActionAtPriority("HeelKawnCreator",function(_,state)
 if UserInputService:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
 if state==Enum.UserInputState.Begin then toggleCreator() end
 return Enum.ContextActionResult.Sink
end,false,Enum.ContextActionPriority.High.Value+1000,Enum.KeyCode.F10)
UserInputService.InputBegan:Connect(function(input)
 if input.KeyCode==Enum.KeyCode.F10 then toggleCreator() end
end)
-- Receive log events (batched: multiple lines joined by \n)
logEvent.OnClientEvent:Connect(function(text)
	for line in string.gmatch(text, "[^\n]+") do
		table.insert(recentLogs, line)
		if #recentLogs > maxLogs then table.remove(recentLogs, 1) end
	end
	logText.Text = table.concat(recentLogs, "\n")
end)

-- Receive civ data updates
local branchSignature=nil
civDataEvent.OnClientEvent:Connect(function(data)
	if type(data) == "table" then
		if data.type == "export" then
			diagPage, diagTotal = 1, 1; diagPhysicalMode=false
			diagPhysical.Visible=data.machine==true or (data.rawPages or 0)>0
			exportTitle.Text = data.machine and "AI SETTLEMENT REPORT / ONE COPY" or "WORLD STATE EXPORT"
            diagPrev.Visible=false; diagNext.Visible=false; diagSelect.Visible=true; diagRaw.Visible=data.machine==true and (data.rawPages or 0)>0
            diagLabel.Text = data.machine and "Select all, Ctrl+C, paste into ChatGPT. Or open 5-page report; only pages 1-5 needed." or "Select all, Ctrl+C to copy."
			exportText.Text = data.text or "No data"
			exportScroll.CanvasPosition = Vector2.zero
			peopleFrame.Visible = false
			exportFrame.Visible = true
		elseif data.type == "physicalEvidencePage" then
            diagPhysicalMode=true; diagPage,diagTotal=data.page or 1,data.total or 1
            diagPrev.Visible=true; diagNext.Visible=true; diagSelect.Visible=false; diagPhysical.Visible=true; diagRaw.Visible=true
            exportTitle.Text="PHYSICAL EVIDENCE "..diagPage.."/"..diagTotal
            diagLabel.Text="Click text, Ctrl+A, Ctrl+C. Copy every evidence page. 5-page report returns to priority pages."
            exportText.Text="HEELKAWN PHYSICAL EVIDENCE "..diagPage.."/"..diagTotal.."\n"..(data.text or "No data")
            exportScroll.CanvasPosition=Vector2.zero; peopleFrame.Visible=false; exportFrame.Visible=true
        elseif data.type == "diagnosticPage" then
            diagPhysicalMode=false; diagPhysical.Visible=true
			diagPage, diagTotal = data.page or 1, data.total or 1
            diagPrev.Visible=true; diagNext.Visible=true; diagSelect.Visible=false; diagRaw.Visible=false
			exportTitle.Text = (diagPage <= 5 and "PRIORITY REPORT " or "FULL RAW REPORT ") .. diagPage .. "/" .. diagTotal
			diagLabel.Text = diagPage <= 5 and "Copy pages 1-5 only. Ctrl+A, Ctrl+C." or "Optional archive detail: ServerStorage > HeelKawnDiagnosticReport."
			exportText.Text = "HEELKAWN PAGE " .. diagPage .. "/" .. diagTotal .. "\n" .. (data.text or "No data")
			exportScroll.CanvasPosition = Vector2.zero
			peopleFrame.Visible = false
			exportFrame.Visible = true
		elseif data.type == "speed" then
			currentSpeed = data.speed
			speedVal.Text = data.speed .. "x" .. ((data.requestedSpeed and data.requestedSpeed~=data.speed) and (" / "..data.requestedSpeed.."x req") or "")
		elseif data.type == "gameMode" then
			-- Game Modes (Phase 11.4): live mode change broadcast
			modeVal.Text = data.name or data.mode or "Settlement"
			for i, id in ipairs(modeOrder) do
				if id == data.mode then currentModeIndex = i end
			end
		elseif data.type == "people" then
			-- Clear old entries
			for _, child in ipairs(peopleScroll:GetChildren()) do
				if child:IsA("TextLabel") then child:Destroy() end
			end
			for _, person in ipairs(data.data or {}) do
				local entry = Instance.new("TextLabel")
				entry.Size = UDim2.new(1, 0, 0, 72)
				entry.BackgroundTransparency = 1
				entry.Text = string.format("%s | Age %d | %s\nDoing: %s | Goal: %s\nFood %d%% | Energy %d%% | Warmth %d%%",person.name,person.age,person.profession,person.task,(person.goal or "No committed project").." | "..(person.knowledgeText or ""),math.floor((person.hunger or 0)*100),math.floor((person.energy or 0)*100),math.floor((person.warmth or 0)*100))
				entry.TextColor3 = Color3.fromRGB(200, 210, 230)
				entry.Font = Enum.Font.Code
				entry.TextSize = 14; entry.TextWrapped=true
				entry.TextXAlignment = Enum.TextXAlignment.Left
				entry.Parent = peopleScroll
			end
			exportFrame.Visible = false
			peopleFrame.Visible = true
		elseif type(data.population)=="number" and type(data.stockpile)=="table" and type(data.structures)=="number" and type(data.totalStructures)=="number" then
			-- Regular world state update. Typed inspection, player status and event messages are not world snapshots.
			timeVal.Text = string.format("Year %d, %s, Day %d", data.year or 1, data.season or "?", data.day or 1)
			tickVal.Text = tostring(data.tick or 0)
			popVal.Text = tostring(data.population or 0)
			speedVal.Text = (data.timeSpeed or 1) .. "x" .. (data.liveServerTime and " / live" or ((data.requestedTimeSpeed and data.requestedTimeSpeed~=data.timeSpeed) and (" / "..data.requestedTimeSpeed.."x req") or "")) .. (data.accelerationTrialStatus and (data.achievedTimeSpeed and string.format(" / %.1fx obs",data.achievedTimeSpeed) or " / trial") or "")
			currentSpeed = data.timeSpeed or 1
			modeVal.Text = data.gameModeName or data.gameMode or "Settlement"
			for i, id in ipairs(modeOrder) do
				if id == data.gameMode then currentModeIndex = i end
			end
			local spCap = data.stockpile and data.stockpile.cap or 60
			woodVal.Text = string.format("%d / %d", data.stockpile and data.stockpile.wood or 0, spCap)
			stoneVal.Text = string.format("%d / %d", data.stockpile and data.stockpile.stone or 0, spCap)
			foodVal.Text = string.format("%d / %d", data.stockpile and data.stockpile.food or 0, spCap)
			structVal.Text = string.format("%d / %d", data.structures or 0, data.totalStructures or 0)
			-- Phase 13: grown-settlement status (tier + branch count)
			tierVal.Text = data.settlementTier or "Camp"
			branchVal.Text = tostring(data.branchSettlements or 0)
		-- Phase 8.6: live branch stockpiles — amber when food < 5, red at 0,
		-- so deficits (and the caravans they trigger) are visible in real time.
        local parts={}
        for _,sp in ipairs(data.settlementStockpiles or {}) do parts[#parts+1]=string.format("%q:%s:%s:%s",tostring(sp.name),tostring(sp.food),tostring(sp.wood),tostring(sp.stone)) end
        local signature=table.concat(parts,";")
        if signature~=branchSignature then
         branchSignature=signature
		for _, child in ipairs(branchStockContainer:GetChildren()) do
			if child:IsA("TextLabel") then child:Destroy() end
		end
		for _, sp in ipairs(data.settlementStockpiles or {}) do
			local entry = Instance.new("TextLabel")
			entry.Size = UDim2.new(1, 0, 0, 14)
			entry.BackgroundTransparency = 1
			entry.Text = string.format("%s  F%d W%d S%d", sp.name or "?", sp.food or 0, sp.wood or 0, sp.stone or 0)
			entry.Font = Enum.Font.Code
			entry.TextSize = 9
			entry.TextXAlignment = Enum.TextXAlignment.Left
			local food = sp.food or 0
			if food == 0 then
				entry.TextColor3 = Color3.fromRGB(255, 90, 90)
			elseif food < 5 then
				entry.TextColor3 = Color3.fromRGB(255, 190, 90)
			else
				entry.TextColor3 = Color3.fromRGB(180, 200, 170)
			end
			entry.Parent = branchStockContainer
		end
        end
			clanCountVal.Text = tostring(data.clanCount or 0)
			ashaVal.Text = tostring(data.communityAsha or 0)
		harmonyVal.Text = string.format("%s (%s)", tostring(data.harmonyIndex or 50), data.harmonyTier or "Stable")
			birthsVal.Text = tostring(data.totalBirths or 0)
			deathsVal.Text = tostring(data.totalDeaths or 0)
			if data.socialStats then
				partnerVal.Text = tostring(data.socialStats.partnered or 0)
				bondVal.Text = string.format("%.1f / %.1f", data.socialStats.avgBond or 0, data.socialStats.maxBond or 0)
			end
			if data.ageDist then
				ageDistVal.Text = string.format("%d / %d / %d", data.ageDist.children or 0, data.ageDist.adults or 0, data.ageDist.elders or 0)
			end
			diseaseVal.Text = tostring(data.diseaseCount or 0)
			legendVal.Text = tostring(data.legendCount or 0)
			-- Update clans text
			if data.clans and #data.clans > 0 then
				local lines = {}
				for _, clan in ipairs(data.clans) do
					table.insert(lines, string.format("%s: %d members, rep %d\n  Founder: %s",
						clan.name, clan.members, clan.reputation, clan.founder))
				end
				clansText.Text = table.concat(lines, "\n")
			else
				clansText.Text = "No clans formed yet."
			end
		end
	end
end)

-- Button handlers
btnPause.MouseButton1Click:Connect(function() playerActionEvent:FireServer("speed", 0) end)
btn1x.MouseButton1Click:Connect(function() playerActionEvent:FireServer("speed", 1) end)
btn2x.MouseButton1Click:Connect(function() playerActionEvent:FireServer("speed", 2) end)
btn4x.MouseButton1Click:Connect(function() playerActionEvent:FireServer("speed", 4) end)
btn8x.MouseButton1Click:Connect(function() playerActionEvent:FireServer("speed", 8) end)
btn16x.MouseButton1Click:Connect(function() playerActionEvent:FireServer("speed", 16) end)
btnExport.MouseButton1Click:Connect(function() playerActionEvent:FireServer("export") end)
btnPeople.MouseButton1Click:Connect(function() playerActionEvent:FireServer("getPeople") end)

-- F2 Block 1: Observer Night Visibility. A purely LOCAL post-processing boost
-- (a ColorCorrectionEffect parented to the client's Lighting) so the observer
-- can see clearly after sundown. The server's authoritative lighting and all
-- gameplay darkness (torches, night warmth loss, underground darkness) are
-- completely untouched — this effect exists only on the observing client.
nightVisionOn = false
local nightVisionFX = Instance.new("ColorCorrectionEffect")
nightVisionFX.Name = "ObserverNightVision"
nightVisionFX.Brightness = 0.22
nightVisionFX.Contrast = 0.12
nightVisionFX.Saturation = 0.08
nightVisionFX.Enabled = false
nightVisionFX.Parent = game:GetService("Lighting")
game:GetService("Lighting"):GetPropertyChangedSignal("ClockTime"):Connect(function()
 local hour=game:GetService("Lighting").ClockTime
 nightVisionFX.Enabled=nightVisionOn and (hour<6 or hour>18)
end)
btnNightVision.MouseButton1Click:Connect(function()
	nightVisionOn = not nightVisionOn
	nightVisionFX.Enabled = nightVisionOn and (game:GetService("Lighting").ClockTime<6 or game:GetService("Lighting").ClockTime>18)
	btnNightVision.BackgroundColor3 = nightVisionOn
		and Color3.fromRGB(70, 130, 200)
		or Color3.fromRGB(35, 60, 90)
end)

-- Game Modes (Phase 11.4): cycle Settlement -> Harmony -> Trial.
-- The server validates ownership; non-owners see no change.
btnMode.MouseButton1Click:Connect(function()
	currentModeIndex = (currentModeIndex % #modeOrder) + 1
	playerActionEvent:FireServer("setGameMode", modeOrder[currentModeIndex])
end)

-- Live game mode change notifications from the server
modeEvent.OnClientEvent:Connect(function(modeId, modeName)
	modeVal.Text = modeName or modeId or "Settlement"
	for i, id in ipairs(modeOrder) do
		if id == modeId then currentModeIndex = i end
	end
end)

local function syncWindows() panel.Visible=not exportFrame.Visible and not peopleFrame.Visible end
exportFrame:GetPropertyChangedSignal("Visible"):Connect(syncWindows);peopleFrame:GetPropertyChangedSignal("Visible"):Connect(syncWindows)
screenGui:GetPropertyChangedSignal("Enabled"):Connect(function() if not screenGui.Enabled then exportFrame.Visible=false;peopleFrame.Visible=false;syncWindows() end end)
exportClose.MouseButton1Click:Connect(function() exportFrame.Visible = false end)
peopleClose.MouseButton1Click:Connect(function() peopleFrame.Visible = false end)

-- Hint text when menu is first opened
