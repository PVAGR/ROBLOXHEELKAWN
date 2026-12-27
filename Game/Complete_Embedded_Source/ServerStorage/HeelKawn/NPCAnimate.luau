-- NPC Animate: server-side animation controller for R6 NPCs.
-- Plays standard R6 movement animations (idle, walk, run, jump, fall)
-- and action animations (forage, chop, mine, build, craft, deliver, warm)
-- triggered via the "NPCAction" attribute on the character model.

local character = script.Parent
local humanoid = character:FindFirstChildOfClass("Humanoid")
if not humanoid then return end

-- Ensure Animator exists
local animator = humanoid:FindFirstChildOfClass("Animator")
if not animator then
	animator = Instance.new("Animator")
	animator.Parent = humanoid
end

-- Standard R6 animation IDs
local ANIM_IDS = {
	idle = { 180435571 },
	walk = 180426354,
	run = 180426354,
	jump = 125750702,
	fall = 180436148,
	climb = 180436334,
	sit = 180435571,  -- reuse idle since 178130013 is broken
}

-- Action animation IDs (R6 emotes repurposed as gathering animations)
local ACTION_IDS = {
	forage = 128853357,  -- point (reaching forward, like picking berries)
	chop = 128777973,    -- wave (arm swinging, like chopping wood)
	mine = 128777973,    -- wave (arm swinging, like mining)
	build = 129423030,   -- cheer (arm movement, like building)
	craft = 128853357,   -- point (focused hand work)
	deliver = 128777973, -- wave (placing items)
	warm = 128853357,    -- reuse point anim (178130013 is broken)
}

-- Safe animation loader: wraps LoadAnimation in pcall to suppress error spam
local function safeLoad(animId)
	local anim = Instance.new("Animation")
	anim.AnimationId = "rbxassetid://" .. animId
	local ok, track = pcall(function()
		return animator:LoadAnimation(anim)
	end)
	if ok and track then
		track.Priority = Enum.AnimationPriority.Core
		return track
	end
	return nil
end

-- Load movement animations
local loadedAnims = {}
for name, id in pairs(ANIM_IDS) do
	if type(id) == "table" then
		loadedAnims[name] = {}
		for _, i in ipairs(id) do
			local track = safeLoad(i)
			if track then
				table.insert(loadedAnims[name], track)
			end
		end
	else
		local track = safeLoad(id)
		if track then
			loadedAnims[name] = track
		end
	end
end

-- Load action animations
local actionTracks = {}
for name, id in pairs(ACTION_IDS) do
	local track = safeLoad(id)
	if track then
		track.Priority = Enum.AnimationPriority.Action
		actionTracks[name] = track
	end
end

-- State tracking
local currentTrack = nil
local currentAction = nil
local lastActionAttr = nil
local idleIndex = 1
local idleTimer = 0

local function stopCurrent()
	if currentTrack then
		currentTrack:Stop(0.2)
		currentTrack = nil
	end
end

local function stopAction()
	if currentAction then
		currentAction:Stop(0.3)
		currentAction = nil
	end
end

-- Presentation only: a rest label is driven by actual server recovery.
local restLabel
local head=character:FindFirstChild("Head")
if head then
 local gui=Instance.new("BillboardGui"); gui.Name="RestStatus"; gui.Size=UDim2.new(0,150,0,20); gui.StudsOffset=Vector3.new(0,3.4,0); gui.MaxDistance=36; gui.AlwaysOnTop=false; gui.Parent=head
 restLabel=Instance.new("TextLabel"); restLabel.Size=UDim2.fromScale(1,1); restLabel.BackgroundTransparency=1; restLabel.TextColor3=Color3.fromRGB(175,205,255); restLabel.TextStrokeTransparency=0.5; restLabel.Font=Enum.Font.Gotham; restLabel.TextSize=12; restLabel.Visible=false; restLabel.Parent=gui
 local function showRest()
  local status=character:GetAttribute("HeelKawnResting"); restLabel.Text=type(status)=="string" and status or ""; restLabel.Visible=restLabel.Text~=""
 end
 character:GetAttributeChangedSignal("HeelKawnResting"):Connect(showRest); showRest()
end

-- Main animation loop
while true do
	task.wait(0.2)
 if character:GetAttribute("CouncilDuty") or character:GetAttribute("Saddled") then stopCurrent();stopAction();lastActionAttr=nil;continue end

	-- Check for action request via attribute
	local actionAttr = character:GetAttribute("NPCAction")
	if actionAttr ~= lastActionAttr then
		lastActionAttr = actionAttr
		if actionAttr and actionTracks[actionAttr] then
			stopCurrent()
			stopAction()
			currentAction = actionTracks[actionAttr]
			currentAction:Play(0.2)
		else
			stopAction()
		end
	end

	-- If an action animation is playing, skip movement animations
	if currentAction and currentAction.IsPlaying then
		continue
	end

	local state = humanoid:GetState()
	local stateName = state.Name
	local trackToPlay = nil

	local root=character.PrimaryPart or character:FindFirstChild("HumanoidRootPart")
    local moving=root and Vector3.new(root.AssemblyLinearVelocity.X,0,root.AssemblyLinearVelocity.Z).Magnitude>0.6
    if (stateName == "Running" or stateName == "Walking") and moving then
		trackToPlay = loadedAnims.walk
		idleTimer = 0
	elseif stateName == "Jumping" then
		trackToPlay = loadedAnims.jump
	elseif stateName == "Freefall" then
		trackToPlay = loadedAnims.fall
	elseif stateName == "Climbing" then
		trackToPlay = loadedAnims.climb
	elseif stateName == "Seated" then
		trackToPlay = loadedAnims.sit
	else
		-- Idle: cycle through idle variants
		idleTimer += 0.1
		if loadedAnims.idle and #loadedAnims.idle > 0 then
			if idleTimer > 5 then
				idleTimer = 0
				idleIndex = (idleIndex % #loadedAnims.idle) + 1
			end
			trackToPlay = loadedAnims.idle[idleIndex]
		end
	end

	if trackToPlay ~= currentTrack then
		stopCurrent()
		currentTrack = trackToPlay
		if currentTrack then
			currentTrack:Play(0.2)
		end
	end
end