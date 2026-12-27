-- =====================================================================
-- DUPLICATE ANIMATE: server-side animation driver for duplicates.
-- Mirrors the NPCAnimate convention (R6 movement animations via Animator)
-- but is self-contained: duplicates only ever play movement states.
-- Cloned into each duplicate model by the EntityDuplication framework.
-- =====================================================================

local character = script.Parent
local humanoid = character:FindFirstChildOfClass("Humanoid")
if not humanoid then return end

local animator = humanoid:FindFirstChildOfClass("Animator")
if not animator then
	animator = Instance.new("Animator")
	animator.Parent = humanoid
end

-- Standard R6 animation IDs (same set as NPCAnimate).
local ANIM_IDS = {
	idle = 180435571,
	walk = 180426354,
	run = 180426354,
	jump = 125750702,
	fall = 180436148,
	climb = 180436334,
	sit = 180435571,
}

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

local tracks = {}
for name, id in pairs(ANIM_IDS) do
	tracks[name] = safeLoad(id)
end

local currentTrack = nil
local function stopCurrent()
	if currentTrack then
		currentTrack:Stop(0.2)
		currentTrack = nil
	end
end

while true do
	task.wait(0.2)
	if humanoid.Health <= 0 then break end

	local stateName = humanoid:GetState().Name
	local trackToPlay = nil

	local root = character.PrimaryPart or character:FindFirstChild("HumanoidRootPart")
	local moving = root and Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude > 0.6
	if (stateName == "Running" or stateName == "Walking") and moving then
		trackToPlay = tracks.walk
	elseif stateName == "Jumping" then
		trackToPlay = tracks.jump
	elseif stateName == "Freefall" then
		trackToPlay = tracks.fall
	elseif stateName == "Climbing" then
		trackToPlay = tracks.climb
	elseif stateName == "Seated" then
		trackToPlay = tracks.sit
	else
		trackToPlay = tracks.idle
	end

	if trackToPlay ~= currentTrack then
		stopCurrent()
		currentTrack = trackToPlay
		if currentTrack then
			currentTrack:Play(0.2)
		end
	end
end