-- =====================================================================
-- ENTITY DUPLICATION FRAMEWORK (server-authoritative core)
-- Creates autonomous duplicates of character models with independent
-- behavior, unique identity, and a configurable lifespan. Behavioral
-- states: idle, wander, followCreator, holdPosition, moveToLocation,
-- returnToCreator — driven exclusively through EntityDuplication.command
-- (server-authoritative validation; conflicting movement cannot overlap).
-- The archetype registry is the extension point for future systems
-- (magical clones, summons, familiars, undead): registerArchetype() with
-- tunables and lifecycle hooks (onSpawn / onStep / onExpire / onDeath).
-- =====================================================================

local PathfindingService = game:GetService("PathfindingService")
local TweenService = game:GetService("TweenService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local DUPE_GROUP = "HeelKawnDuplicates"
local PLAYER_GROUP = "HeelKawnPlayers"
pcall(function() PhysicsService:RegisterCollisionGroup(DUPE_GROUP) end)
pcall(function() PhysicsService:RegisterCollisionGroup(PLAYER_GROUP) end)
PhysicsService:CollisionGroupSetCollidable(DUPE_GROUP, DUPE_GROUP, false)
PhysicsService:CollisionGroupSetCollidable(DUPE_GROUP, PLAYER_GROUP, false)
local function configureCharacter(character)
 local function configure(part)
  if part:IsA("BasePart") and part.CollisionGroup == "Default" then part.CollisionGroup = PLAYER_GROUP end
 end
 for _, part in ipairs(character:GetDescendants()) do configure(part) end
 character.DescendantAdded:Connect(configure)
end
local function configurePlayer(player)
 player.CharacterAdded:Connect(configureCharacter)
 if player.Character then configureCharacter(player.Character) end
end
if game:GetService("RunService"):IsStudio() then
 Players.PlayerAdded:Connect(configurePlayer)
 for _, player in ipairs(Players:GetPlayers()) do configurePlayer(player) end
end

local Config = require(script.Parent.Config)
local DUPE = Config.DUPLICATION

local EntityDuplication = {}

-- // Behavioral states ----------------------------------------------------
-- Explicit behavioral states, driven exclusively through
-- EntityDuplication.command (server-authoritative validation).

EntityDuplication.STATES = {
	IDLE = "idle",
	WANDER = "wander",
	FOLLOW_CREATOR = "followCreator",
	HOLD_POSITION = "holdPosition",
	MOVE_TO_LOCATION = "moveToLocation",
	RETURN_TO_CREATOR = "returnToCreator",
}
local STATES = EntityDuplication.STATES

-- // Archetype registry -----------------------------------------------
-- An archetype bundles tunables + lifecycle hooks for a family of
-- duplicated entities. All def fields are optional.

local archetypes = {}

function EntityDuplication.registerArchetype(name, def)
	assert(type(name) == "string" and name ~= "", "archetype name must be a non-empty string")
	assert(archetypes[name] == nil, "archetype already registered: " .. tostring(name))
	def = def or {}
	archetypes[name] = {
		lifespan = def.lifespan,
		namePrefix = def.namePrefix or DUPE.NAME_PREFIX,
		walkSpeed = def.walkSpeed or DUPE.WALK_SPEED,
		wanderRadius = def.wanderRadius or DUPE.WANDER_RADIUS,
		combat = def.combat,
        maxHealth = def.maxHealth,
        tint = def.tint,
		onSpawn = def.onSpawn,
		onStep = def.onStep,
		onExpire = def.onExpire,
		onDeath = def.onDeath,
	}
	return archetypes[name]
end

function EntityDuplication.getArchetype(name)
	return archetypes[name]
end

-- Built-in archetype: the basic autonomous duplicate.
EntityDuplication.registerArchetype("duplicate", {
	lifespan = DUPE.DEFAULT_LIFESPAN,
})

-- Original magical archetypes; use the existing character rig.
EntityDuplication.registerArchetype("guardian", {
    lifespan = 240, namePrefix = "Guardian ", walkSpeed = 12,
    maxHealth = 150, tint = Color3.fromRGB(194, 164, 95),
})
EntityDuplication.registerArchetype("wisp", {
    lifespan = 180, namePrefix = "Wisp ", walkSpeed = 18,
    maxHealth = 65, tint = Color3.fromRGB(105, 192, 220),
})

EntityDuplication.registerArchetype("revenant", {
    lifespan = 240, namePrefix = "Revenant ", walkSpeed = 13,
    maxHealth = 110, tint = Color3.fromRGB(151, 105, 202),
})

-- // Registry ------------------------------------------------------------

local records = {}      -- [recordId] = record
local byOwner = {}     -- [userId] = { recordId, ... }
local nextId = 0
local ID_CHARS = "0123456789abcdef"

local function shortUid()
	local s = ""
	for _ = 1, 4 do
		local i = math.random(#ID_CHARS)
		s ..= ID_CHARS:sub(i, i)
	end
	return s
end

local function countForOwner(player)
	local list = byOwner[player and player.UserId or 0]
	return list and #list or 0
end

local function countAll()
	local n = 0
	for _ in pairs(records) do n += 1 end
	return n
end

local function removeRecord(record)
	if records[record.id] then
		records[record.id] = nil
		local key = record.owner and record.owner.UserId or 0
		local list = byOwner[key]
		if list then
			local idx = table.find(list, record.id)
			if idx then table.remove(list, idx) end
			if #list == 0 then byOwner[key] = nil end
		end
	end
end

-- Fade the model out over fadeTime, then remove it. Safe to call twice.
local function destroyRecord(record, fadeTime)
	if not record.alive then return end
	record.alive = false
	removeRecord(record)
	if record.diedConn then
		record.diedConn:Disconnect()
		record.diedConn = nil
	end
	-- Let the combat controller release its monitors and visuals.
	local combatController = EntityDuplication.combatController
	if combatController and record.combat then
		pcall(combatController.onRemove, record)
	end
	local model = record.model
	if not model then return end
	if fadeTime and fadeTime > 0 then
		local parts = {}
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and d.Transparency < 1 then
				table.insert(parts, d)
			end
		end
		for _, p in ipairs(parts) do
			TweenService:Create(p, TweenInfo.new(fadeTime), { Transparency = 1 }):Play()
		end
		task.delay(fadeTime, function()
			if model then model:Destroy() end
		end)
	else
		model:Destroy()
	end
end

-- // Behavior -------------------------------------------------------------

-- Move the duplicate toward targetPos via PathfindingService, falling back
-- to a direct MoveTo when no path can be computed.
local function followPath(record, targetPos)
	local humanoid = record.humanoid
	local root = record.model.PrimaryPart or record.model:FindFirstChild("HumanoidRootPart")
	if not root then return end
	-- Capture the movement token: any new command invalidates this path,
	-- so conflicting movement instructions can never overlap.
	local token = record.moveToken

	local path = PathfindingService:CreatePath({
		AgentRadius = 2,
		AgentHeight = 5,
		AgentCanJump = true,
	})
	local ok = pcall(path.ComputeAsync, path, root.Position, targetPos)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		if record.moveToken == token and not record.model:GetAttribute("HKStaggered") then
			humanoid:MoveTo(targetPos)
		end
		return
	end

	for _, waypoint in ipairs(path:GetWaypoints()) do
		if not record.alive or humanoid.Health <= 0 or record.moveToken ~= token or record.model:GetAttribute("HKStaggered") then
			return
		end
		if waypoint.Action == Enum.PathWaypointAction.Jump then
			humanoid.Jump = true
		else
			humanoid:MoveTo(waypoint.Position)
		end
		-- Bounded wait for arrival (MoveToFinished can hang on blocks).
		local arrived = false
		local conn = humanoid.MoveToFinished:Connect(function(reached)
			arrived = arrived or reached
		end)
		local deadline = os.clock() + 6
		while not arrived and record.alive and record.moveToken == token and not record.model:GetAttribute("HKStaggered") and os.clock() < deadline do
			task.wait(0.15)
		end
		conn:Disconnect()
	end
end

-- Independent behavior loop: dispatches on the current behavioral state
-- (idle / wander / followCreator / holdPosition / moveToLocation /
-- returnToCreator), checks lifespan expiry every tick, and runs the
-- archetype's onStep hook.
local function formationTarget(record, creatorRoot)
 local members = EntityDuplication.getRecordsForOwner(record.owner)
 local active = {}
 for _, member in ipairs(members) do
  if member.alive and member.humanoid.Health > 0 then table.insert(active, member) end
 end
 table.sort(active, function(a,b) return a.id < b.id end)
 local index = table.find(active, record) or 1
 local spacing = 5
 local lateral = (index - (#active + 1) / 2) * spacing
 local offset = Vector3.new(lateral, 0, DUPE.FOLLOW_DISTANCE)
 if record.formation == "column" then
  offset = Vector3.new(0, 0, DUPE.FOLLOW_DISTANCE + (index - 1) * spacing)
 elseif record.formation == "wedge" then
  local rank = math.ceil((index - 1) / 2)
  offset = Vector3.new(index == 1 and 0 or (index % 2 == 0 and -1 or 1) * rank * spacing, 0, DUPE.FOLLOW_DISTANCE + rank * spacing)
 end
 return creatorRoot.CFrame:PointToWorldSpace(offset)
end

local function runBehavior(record, archetype)
	task.spawn(function()
		task.wait(1) -- let the duplicate settle after spawn
		while record.alive and record.humanoid.Health > 0 and record.model and record.model.Parent do
			local humanoid = record.humanoid
			if humanoid.Health <= 0 then break end

			-- Lifespan expiry.
			if record.expiresAt and os.clock() > record.expiresAt then
				if archetype.onExpire then pcall(archetype.onExpire, record) end
				destroyRecord(record, DUPE.FADE_TIME)
				return
			end

            if record.model:GetAttribute("HKStaggered") then
                record.moveToken += 1
                task.wait(0.1)
                continue
            end
			local state = record.state or STATES.WANDER

			-- Combat arbitration: the combat controller (EntityCombat) may
			-- claim this tick. While claimed, the behavioral state machine
			-- suspends — combat owns movement exclusively (via the movement
			-- token) until it disengages and restores the previous state.
			local combatHandled = false
			local combatController = EntityDuplication.combatController
			if combatController then
				local ok, res = pcall(combatController.consult, record, archetype)
				combatHandled = (ok and res == true)
				if not ok then
					warn("[EntityDuplication] combat controller error: " .. tostring(res))
				end
			end
			if combatHandled then
				-- Combat ran its own tick (including its waits); loop again.
			elseif state == STATES.IDLE or state == STATES.HOLD_POSITION then
				-- Idle / hold: autonomous movement is suspended until
				-- another command is received.
				if archetype.onStep then pcall(archetype.onStep, record, 0.5) end
				task.wait(0.5)
			elseif state == STATES.WANDER then
				-- Wander to a random point around the anchor.
				local angle = math.random() * math.pi * 2
				local radius = math.random() * archetype.wanderRadius
				local target = record.anchor + Vector3.new(
					math.cos(angle) * radius, 0, math.sin(angle) * radius)
				followPath(record, target)

				-- Dwell between moves; keep hooks + expiry checks alive.
				local dwellEnd = os.clock() + DUPE.WANDER_INTERVAL.MIN
					+ math.random() * (DUPE.WANDER_INTERVAL.MAX - DUPE.WANDER_INTERVAL.MIN)
				while record.alive and record.state == STATES.WANDER and os.clock() < dwellEnd do
					if humanoid.Health <= 0 then return end
					if record.expiresAt and os.clock() > record.expiresAt then break end
					if archetype.onStep then pcall(archetype.onStep, record, 0.5) end
					task.wait(0.5)
				end
			elseif state == STATES.FOLLOW_CREATOR then
				local root = record.model.PrimaryPart or record.model:FindFirstChild("HumanoidRootPart")
				local creatorChar = record.owner and record.owner.Character
				local creatorRoot = creatorChar and creatorChar:FindFirstChild("HumanoidRootPart")
				if not root or not creatorRoot then
					-- Creator unavailable: hold until they exist again.
					record.state = STATES.HOLD_POSITION
				else
					local target = formationTarget(record, creatorRoot)
					local dist = (target - root.Position).Magnitude
					if dist > 2.5 then
						-- Recompute the follow path only when the creator has
						-- moved meaningfully and the repath interval elapsed
						-- (avoids excessive pathfinding recalculation).
						local now = os.clock()
						local moved = record.lastFollowTarget == nil
							or (target - record.lastFollowTarget).Magnitude >= DUPE.FOLLOW_REPATH_THRESHOLD
						if (moved or dist > 2.5) and now - (record.lastFollowRepath or 0) >= DUPE.FOLLOW_REPATH_INTERVAL then
							record.lastFollowRepath = now
							record.lastFollowTarget = target
							followPath(record, target)
						else
							task.wait(0.25)
						end
					else
						-- Within following distance: stand by the creator.
						if archetype.onStep then pcall(archetype.onStep, record, 0.5) end
						task.wait(0.5)
					end
				end
			elseif state == STATES.MOVE_TO_LOCATION then
				local root = record.model.PrimaryPart or record.model:FindFirstChild("HumanoidRootPart")
				local dest = record.commandParam
				if not root or typeof(dest) ~= "Vector3" then
					record.state = STATES.IDLE
				elseif (dest - root.Position).Magnitude <= DUPE.ARRIVE_RADIUS then
					record.state = STATES.IDLE -- destination reached
				else
					followPath(record, dest)
				end
			elseif state == STATES.RETURN_TO_CREATOR then
				local root = record.model.PrimaryPart or record.model:FindFirstChild("HumanoidRootPart")
				local creatorChar = record.owner and record.owner.Character
				local creatorRoot = creatorChar and creatorChar:FindFirstChild("HumanoidRootPart")
				if not root or not creatorRoot then
					record.state = STATES.HOLD_POSITION
				elseif (creatorRoot.Position - root.Position).Magnitude <= DUPE.FOLLOW_DISTANCE then
					record.state = STATES.IDLE -- back at the creator
				else
					followPath(record, creatorRoot.Position)
					task.wait(0.25)
				end
			else
				task.wait(0.5)
			end
		end
	end)
end

-- // Public API -----------------------------------------------------------

-- Container folder so duplicates stay outside the main NPC folder and the
-- world simulation never adopts them.
local function getFolder()
	local folder = workspace:FindFirstChild("HeelKawnDuplicates")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "HeelKawnDuplicates"
		folder.Parent = workspace
	end
	return folder
end

-- Spawn a duplicate of sourceModel for owner (a Player or nil).
-- options: { lifespan = seconds (optional override), name = string (optional) }
-- Returns record on success, or (nil, reasonString) on failure.
function EntityDuplication.spawnDuplicate(sourceModel, owner, archetypeName, options)
	if typeof(sourceModel) ~= "Instance" or not sourceModel:IsA("Model") then
		return nil, "target is not a Model"
	end
	if not sourceModel:IsDescendantOf(workspace) or sourceModel:GetAttribute("TrainingDummy") then
		return nil, "target is not in the world"
	end
	local sourceHumanoid = sourceModel:FindFirstChildOfClass("Humanoid")
	if not sourceHumanoid or sourceHumanoid.Health <= 0 then
		return nil, "target has no living Humanoid"
	end
	-- Do not duplicate duplicates: prevents unbounded chains.
	if sourceModel:GetAttribute("DuplicateId") then
		return nil, "cannot duplicate a duplicate"
	end

	local archetype = archetypes[archetypeName or "duplicate"]
	if not archetype then
		return nil, "unknown archetype: " .. tostring(archetypeName)
	end

	if countAll() >= DUPE.MAX_GLOBAL then
		return nil, "global duplicate limit reached (" .. DUPE.MAX_GLOBAL .. ")"
	end
	if owner and countForOwner(owner) >= DUPE.MAX_PER_PLAYER then
		return nil, "per-player duplicate limit reached (" .. DUPE.MAX_PER_PLAYER .. ")"
	end

	options = options or {}
	local lifespan = options.lifespan or archetype.lifespan
	if lifespan and lifespan > DUPE.MAX_LIFESPAN then
		lifespan = DUPE.MAX_LIFESPAN
	end

	-- Clone and strip all scripts (player Animate, NPCAnimate, etc.) — the
	-- duplicate gets its own DuplicateAnimate driver instead.
	-- Player characters spawn with Archivable = false, which makes
	-- Clone() return nil. Temporarily enable cloning, then restore.
	local wasArchivable = sourceModel.Archivable
	sourceModel.Archivable = true
	local model = sourceModel:Clone()
	sourceModel.Archivable = wasArchivable
	if not model then
		return nil, "target could not be cloned"
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("Tool") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = false
			d.CollisionGroup = DUPE_GROUP
		end
	end
	model:SetAttribute("NPCAction", nil)

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		model:Destroy()
		return nil, "clone has no Humanoid"
	end
	humanoid.BreakJointsOnDeath = false
	humanoid.WalkSpeed = archetype.walkSpeed
	if archetype.maxHealth then humanoid.MaxHealth = archetype.maxHealth end
    humanoid.Health = humanoid.MaxHealth
    if archetype.tint then
        local highlight = Instance.new("Highlight")
        highlight.Name = "SummonAura"
        highlight.FillColor = archetype.tint
        highlight.FillTransparency = 0.78
        highlight.OutlineColor = archetype.tint
        highlight.OutlineTransparency = 0.25
        highlight.DepthMode = Enum.HighlightDepthMode.Occluded
        highlight.Parent = model
    end

	-- Unique identity.
	nextId += 1
	local uid = shortUid()
	local baseName = options.name or sourceModel.Name
	model.Name = string.format("%s%s #%d (%s)", archetype.namePrefix, baseName, nextId, uid)

	local now = os.clock()
	local record = {
		id = nextId,
		uid = uid,
		model = model,
		humanoid = humanoid,
		owner = owner,
		archetypeName = archetypeName or "duplicate",
		spawnedAt = now,
		expiresAt = lifespan and lifespan > 0 and (now + lifespan) or nil,
		alive = true,
		state = STATES.WANDER,
		commandParam = nil,
		moveToken = 0,
	}

	-- Identity attributes for debugging and validation.
	model:SetAttribute("DuplicateId", nextId)
	model:SetAttribute("DuplicateUid", uid)
	model:SetAttribute("DuplicateArchetype", record.archetypeName)
	model:SetAttribute("DuplicateOwner", owner and owner.Name or "")
	model:SetAttribute("DuplicateLifespan", lifespan or 0)
	model:SetAttribute("DuplicateState", STATES.WANDER)

	-- Place beside the source, facing the same way.
	local pivot = options.spawnPivot or sourceModel:GetPivot()
	model:PivotTo(pivot * CFrame.new(DUPE.SPAWN_OFFSET, 0, 0))
	record.anchor = model:GetPivot().Position

	-- Animation driver.
	local driver = script.Parent:FindFirstChild("DuplicateAnimate")
	if driver then
		driver:Clone().Parent = model
	end

	model.Parent = getFolder()
 local root = model:FindFirstChild("HumanoidRootPart")
 if root and root:CanSetNetworkOwnership() then root:SetNetworkOwner(nil) end

	-- Register before wiring events so caps see it immediately.
	records[record.id] = record
	local key = owner and owner.UserId or 0
	if not byOwner[key] then byOwner[key] = {} end
	table.insert(byOwner[key], record.id)

	-- Death handling.
	record.diedConn = humanoid.Died:Connect(function()
		record.moveToken += 1
		local controller = EntityDuplication.combatController
		if controller and record.combat then pcall(controller.onRemove, record) end
		pcall(require(script.Parent.PhysicalReaction).collapse, model)
		if archetype.onDeath then pcall(archetype.onDeath, record) end
		task.delay(DUPE.CORPSE_LINGER, function()
			destroyRecord(record, DUPE.FADE_TIME)
		end)
	end)

	-- Combat controller lifecycle: initialize the combat state (stance,
	-- monitors, attributes) before behavior starts.
	local combatController = EntityDuplication.combatController
	if combatController then
		pcall(combatController.onSpawn, record)
	end

	if archetype.onSpawn then pcall(archetype.onSpawn, record) end
	runBehavior(record, archetype)

	return record
end

-- Destroy all duplicates owned by the given player. Returns the count recalled.
function EntityDuplication.dismissOne(owner, id)
 local record = records[id]
 if not owner or not record or record.owner ~= owner then return 0 end
 destroyRecord(record, DUPE.FADE_TIME)
 return 1
end

function EntityDuplication.recallAll(owner)
	if not owner then return 0 end
	local list = byOwner[owner.UserId]
	if not list then return 0 end
	local ids = { table.unpack(list) }
	for _, id in ipairs(ids) do
		local record = records[id]
		if record then
			destroyRecord(record, DUPE.FADE_TIME)
		end
	end
	return #ids
end

-- // Command system ------------------------------------------------------

-- Server-authoritative behavioral command. Validates the caller, the
-- record and the payload, then transitions the duplicate's behavioral
-- state. Bumping the movement token invalidates any in-flight path, so
-- conflicting movement instructions can never overlap. command: one of
-- EntityDuplication.STATES; moveToLocation also requires a Vector3
-- destination. Returns (true, record) or (false, reason).
function EntityDuplication.command(owner, recordId, command, param)
	local record = records[recordId]
	if not record or not record.alive then
		return false, "no such duplicate"
	end
	if owner ~= nil and record.owner ~= owner then
		return false, "not your duplicate"
	end
	if command == STATES.MOVE_TO_LOCATION then
		if typeof(param) ~= "Vector3" or not (param.Magnitude < 1000000) then
			return false, "moveToLocation requires a Vector3 destination"
		end
	elseif command ~= STATES.IDLE and command ~= STATES.WANDER
		and command ~= STATES.FOLLOW_CREATOR and command ~= STATES.HOLD_POSITION
		and command ~= STATES.RETURN_TO_CREATOR then
		return false, "unknown command: " .. tostring(command)
	end
	record.moveToken = (record.moveToken or 0) + 1
	if EntityDuplication.combatController then EntityDuplication.combatController.onMovementCommand(record, command) end
	local root = record.model:FindFirstChild("HumanoidRootPart")
	if root then record.humanoid:MoveTo(root.Position) end
	record.state = command
	record.commandParam = command == STATES.MOVE_TO_LOCATION and param or nil
	record.lastFollowTarget = nil
	record.lastFollowRepath = nil
	record.model:SetAttribute("DuplicateState", command)
	return true, record
end

-- Apply a command to every living duplicate owned by owner.
-- Returns the number of duplicates that accepted the command.
function EntityDuplication.commandAll(owner, command, param)
	if not owner then return 0 end
	local list = byOwner[owner.UserId]
	if not list then return 0 end
	local count = 0
	local ids = { table.unpack(list) }
	for _, id in ipairs(ids) do
		if EntityDuplication.command(owner, id, command, param) then
			count += 1
		end
	end
	return count
end

-- Direct record accessors (used by the combat framework and hosts).
function EntityDuplication.setFormation(owner, formation)
 if formation ~= "line" and formation ~= "column" and formation ~= "wedge" then return 0 end
 local count = 0
 for _, record in ipairs(EntityDuplication.getRecordsForOwner(owner)) do
  if record.alive and record.humanoid.Health > 0 then
   record.formation = formation
   EntityDuplication.command(owner, record.id, STATES.FOLLOW_CREATOR)
   count += 1
  end
 end
 return count
end

function EntityDuplication.getRecord(recordId)
	return records[recordId]
end

function EntityDuplication.getRecordForModel(model)
	if typeof(model) ~= "Instance" then return nil end
	local id = model:GetAttribute("DuplicateId")
	return id and records[id] or nil
end

function EntityDuplication.getRecordsForOwner(owner)
	local list = owner and byOwner[owner.UserId] or {}
	local out = {}
	for _, id in ipairs(list) do
		local r = records[id]
		if r then table.insert(out, r) end
	end
	return out
end

-- Register the server-authoritative combat controller (EntityCombat).
-- While set, the behavior loop consults it every tick; when it claims a
-- tick, combat owns movement exclusively (movement-token arbitration).
function EntityDuplication.setCombatController(controller)
	EntityDuplication.combatController = controller
end

-- Status snapshot for a player (or the whole world when owner is nil).
function EntityDuplication.getStatus(owner)
	local mine = {}
	if owner then
		local list = byOwner[owner.UserId] or {}
		for _, id in ipairs(list) do
			local r = records[id]
			if r then
				table.insert(mine, {
					id = r.id,
					name = r.model.Name,
                    health = r.humanoid.Health,
                    maxHealth = r.humanoid.MaxHealth,
                    formation = r.formation,
					archetype = r.archetypeName,
					state = r.state or STATES.WANDER,
					combatMode = r.combat and r.combat.mode or nil,
					combatPhase = r.combat and r.combat.phase or nil,
					remaining = r.expiresAt and math.max(0, r.expiresAt - os.clock()) or nil,
				})
			end
		end
	end
	return {
		total = countAll(),
		mine = #mine,
		mineDetail = mine,
		maxPerPlayer = DUPE.MAX_PER_PLAYER,
		maxGlobal = DUPE.MAX_GLOBAL,
	}
end

-- Destroy every duplicate (used on teardown / PlayerRemoving cleanup).
function EntityDuplication.destroyAll()
	local all = {}
	for _, record in pairs(records) do
		table.insert(all, record)
	end
	for _, record in ipairs(all) do
		destroyRecord(record, 0)
	end
	return #all
end

-- // Future simulation integration interface (documented, not active) ----
-- Duplicate records expose everything downstream systems need to adopt
-- them later, without touching the main simulation now:
--   record.model / record.humanoid   live entity in Workspace.HeelKawnDuplicates
--   record.owner                     owning Player (nil = unowned)
--   record.archetypeName             registered archetype key
--   record.state                     current behavioral state (STATES)
--   model attributes                  DuplicateId/Uid/Archetype/Owner/State
--   archetype hooks                   onSpawn / onStep / onExpire / onDeath
--   registerArchetype()/getArchetype()  the extension registry
-- Integration path for Phase 002+: register a new archetype (e.g.
-- "summon") whose lifecycle hooks bridge into the biological, intellectual,
-- social or civilization systems, and tag its records via attributes.
-- Duplicates stay excluded from the main NPC folder until that happens.

return EntityDuplication