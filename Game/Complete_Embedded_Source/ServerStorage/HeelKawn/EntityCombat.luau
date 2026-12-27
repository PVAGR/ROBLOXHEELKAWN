-- =====================================================================
-- ENTITY COMBAT FRAMEWORK (server-authoritative combat intelligence)
-- Modular combat controller for duplicated entities, reusable across
-- archetypes (magical clones, summons, familiars, undead, armies).
--
-- Stances:
--   passive    - never fights; combat state is fully suspended.
--   defensive  - reacts only to valid hostile attacks against the
--               duplicate itself or its creator.
--   aggressive - additionally acquires explicitly hostile targets
--               autonomously within the detection radius.
--
-- Combat phases per engaged duplicate: pursue -> windup -> strike ->
-- recover -> pursue; target loss returns the duplicate to its previous
-- behavioral state.
--
-- Arbitration: combat never runs its own movement loop. The duplicate's
-- single behavior loop (EntityDuplication.runBehavior) consults this
-- controller every tick via consult(); when combat claims a tick it owns
-- movement exclusively, and the movement token invalidates any in-flight
-- path when combat engages or disengages — so combat, wandering,
-- following and holding-position can never issue conflicting movement.
--
-- Relationships: creator / friendly (same owner) / neutral / hostile.
-- Hostility is EXPLICIT (markHostile with a TTL) — duplicates never attack
-- their creator, allied duplicates or neutral HeelKawnians by default.
-- All target validation, damage calculation and strike confirmation
-- happen on the server; client input is never trusted.
-- =====================================================================

local Players = game:GetService("Players")

local EntityDuplication = require(script.Parent.EntityDuplication)
local Config = require(script.Parent.Config)
local COMBAT = Config.COMBAT

local EntityCombat = {}

EntityCombat.MODES = {
	PASSIVE = "passive",
	DEFENSIVE = "defensive",
	AGGRESSIVE = "aggressive",
}
local MODES = EntityCombat.MODES

EntityCombat.PHASES = {
	NONE = "none",
	PURSUE = "pursue",
	WINDUP = "windup",
	STRIKE = "strike",
	RECOVER = "recover",
}
local PHASES = EntityCombat.PHASES

-- // Melee profile ---------------------------------------------------------
-- Archetypes may override individual fields via archetype.combat.

local function profileFor(archetype)
	local def = archetype and archetype.combat or {}
	local melee = COMBAT.MELEE
	return {
		range = def.range or melee.RANGE,
		damage = def.damage or melee.BASE_DAMAGE,
		cooldown = def.cooldown or melee.COOLDOWN,
		windup = def.windup or melee.WINDUP,
		recovery = def.recovery or melee.RECOVERY,
		walkSpeed = def.walkSpeed or melee.WALK_SPEED,
		requireLineOfSight = def.requireLineOfSight or melee.REQUIRE_LINE_OF_SIGHT,
	}
end

-- // Hostility registry ------------------------------------------------------
-- Explicit hostility marks with a TTL. target -> { owners, expiresAt }.
-- owners == nil means hostile to everyone; otherwise a set of UserIds.

local hostiles = setmetatable({}, { __mode = "k" })

local function hostileEntry(target)
	local entry = hostiles[target]
	if entry and os.clock() > entry.expiresAt then
		hostiles[target] = nil
		return nil
	end
	return entry
end

-- Declare target (a Player or a character Model) hostile to ownerUserId
-- (nil = hostile to everyone) for ttl seconds (default HOSTILITY_TTL).
-- Returns (true) or (false, reason).
function EntityCombat.markHostile(target, ownerUserId, ttl)
	if typeof(target) ~= "Instance" then
		return false, "target must be an Instance"
	end
	if not target:IsA("Player") and not target:IsA("Model") then
		return false, "target must be a Player or a character Model"
	end
	if target:IsA("Model") and not target:FindFirstChildOfClass("Humanoid") then
		return false, "target Model has no Humanoid"
	end
	local entry = hostiles[target]
	if not entry then
		entry = { owners = {}, expiresAt = 0 }
		hostiles[target] = entry
	end
	if ownerUserId == nil then
		entry.owners = nil -- hostile to everyone
	else
		if entry.owners ~= nil then
			entry.owners[ownerUserId] = true
		else
			-- Already hostile to everyone; keep the broader mark.
		end
	end
	local ttlSeconds = ttl or COMBAT.HOSTILITY_TTL
		entry.expiresAt = math.max(entry.expiresAt, os.clock() + ttlSeconds)
	return true
end

-- Remove a hostility mark (ownerUserId nil clears the whole mark).
function EntityCombat.clearHostility(target, ownerUserId)
	local entry = hostileEntry(target)
	if not entry then return end
	if ownerUserId == nil or entry.owners == nil then
		hostiles[target] = nil
	elseif entry.owners then
		entry.owners[ownerUserId] = nil
		if next(entry.owners) == nil then
			hostiles[target] = nil
		end
	end
end

-- Is targetModel explicitly hostile to ownerUserId? Checks both a direct
-- mark on the model and a mark on the controlling player (for characters).
local function isMarkedHostile(targetModel, ownerUserId)
	local entry = hostileEntry(targetModel)
	if entry and (entry.owners == nil or (ownerUserId and entry.owners[ownerUserId])) then
		return true
	end
	local player = Players:GetPlayerFromCharacter(targetModel)
	if player then
		entry = hostileEntry(player)
		if entry and (entry.owners == nil or (ownerUserId and entry.owners[ownerUserId])) then
			return true
		end
	end
	return false
end

-- // Relationship resolver ---------------------------------------------------

-- Classify targetModel from the perspective of record's owner.
-- Returns "invalid", "self", "creator", "friendly", "neutral" or
-- "hostile". Explicit hostility marks override neutral/friendly defaults;
-- the creator is never attackable.
function EntityCombat.classify(record, targetModel)
	if typeof(targetModel) ~= "Instance" or not targetModel:IsA("Model") then
		return "invalid"
	end
	if targetModel == record.model then
		return "self"
	end
	if record.owner and record.owner.Character == targetModel then
		return "creator"
	end
	local ownerId = record.owner and record.owner.UserId
		local otherRecord = EntityDuplication.getRecordForModel(targetModel)
	if otherRecord then
		if record.owner and otherRecord.owner == record.owner then
			return "friendly"
		end
	end
	if isMarkedHostile(targetModel, ownerId) then return "hostile" end
	return "neutral"
end

-- // Attack ledger (damage attribution) --------------------------------------

-- Any server system that applies damage should report it here so
-- defensive duplicates can react. Marks the attacker hostile to the
-- victim's side and alerts the victim (or the victim's owner's
-- duplicates) so defensive stances engage.
function EntityCombat.reportAttack(attackerModel, victimModel)
	if typeof(attackerModel) ~= "Instance" or typeof(victimModel) ~= "Instance" then
		return
	end
	local victimRecord = EntityDuplication.getRecordForModel(victimModel)
	if victimRecord then
		if victimRecord.combat then
			victimRecord.combat.alert = true
		end
		local ownerId = victimRecord.owner and victimRecord.owner.UserId
		EntityCombat.markHostile(attackerModel, ownerId)
		return
	end
	-- Victim is a player: alert their duplicates (bodyguard reaction).
	local player = Players:GetPlayerFromCharacter(victimModel)
	if player then
		EntityCombat.markHostile(attackerModel, player.UserId)
		for _, r in ipairs(EntityDuplication.getRecordsForOwner(player)) do
			if r.combat then
				r.combat.alert = true
			end
		end
	end
end

-- // Combat visuals (temporary procedural indication) -------------------------

local function setTelegraph(c, model)
	if c.telegraph then return end
	local h = Instance.new("Highlight")
	h.Name = "CombatTelegraph"
	h.FillColor = COMBAT.TELEGRAPH_COLOR
	h.FillTransparency = 0.6
	h.OutlineTransparency = 1
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.Parent = model
	c.telegraph = h
end

local function clearTelegraph(c)
	if c.telegraph then
		c.telegraph:Destroy()
		c.telegraph = nil
	end
end

local function strikeFlash(model)
	local h = Instance.new("Highlight")
	h.Name = "CombatStrikeFlash"
	h.FillColor = COMBAT.STRIKE_COLOR
	h.FillTransparency = 0.4
	h.OutlineColor = COMBAT.STRIKE_COLOR
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.Parent = model
	task.delay(COMBAT.STRIKE_FLASH_TIME, function()
		if h then h:Destroy() end
	end)
end

-- // Helpers -------------------------------------------------------------------

local function rootOf(model)
	return model.PrimaryPart
		or model:FindFirstChild("HumanoidRootPart")
		or model:FindFirstChild("Torso")
end

-- Unobstructed ray between two character models (server validation).
local function hasLineOfSight(fromModel, toModel)
	local a, b = rootOf(fromModel), rootOf(toModel)
	if not a or not b then return false end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { fromModel, toModel }
	local result = workspace:Raycast(a.Position, b.Position - a.Position, params)
	return result == nil
end

-- // Target acquisition -------------------------------------------------------

-- Scan the small candidate pools (the duplicates folder + the hostility
-- registry) for the nearest explicitly hostile target within radius.
-- Never scans the whole Workspace.
local function acquireTarget(record, radius)
	local root = rootOf(record.model)
	if not root then return nil end
	local best, bestDist = nil, radius

	local function consider(model)
		if typeof(model) ~= "Instance" or not model:IsA("Model") then return end
		if model == record.model then return end
		if EntityCombat.classify(record, model) ~= "hostile" then return end
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health <= 0 then return end
		local r = rootOf(model)
		if not r then return end
		local d = (r.Position - root.Position).Magnitude
		if d < bestDist then
			best, bestDist = model, d
		end
	end

	local folder = workspace:FindFirstChild("HeelKawnDuplicates")
	if folder then
		for _, child in ipairs(folder:GetChildren()) do
			consider(child)
		end
	end
	for target in pairs(hostiles) do
		if target:IsA("Player") then
			consider(target.Character)
		else
			consider(target)
		end
	end
	return best
end

-- Revalidate the current target: exists, in the world, alive, and still
-- explicitly hostile. Returns (model, humanoid) or nil.
local function validateTarget(record)
	local c = record.combat
	local model = c and c.target
	if typeof(model) ~= "Instance" or not model.Parent then return nil end
	if not model:IsA("Model") then return nil end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return nil end
	-- Hostile by classification, or the explicitly commanded target.
	local rel = EntityCombat.classify(record, model)
	if rel ~= "hostile" or not model:IsDescendantOf(workspace) then return nil end
	return model, hum
end

-- // Attack-position allocation ---------------------------------------------
-- Every engaged attacker holds a slot on its target and pursues a ring
-- position around it (golden-angle spread). Multiple owned entities
-- surround a target instead of congesting on the same spot.

local targetSlots = {} -- [targetModel] = { [record] = slotIndex }

local function assignSlot(record, targetModel)
	local slots = targetSlots[targetModel]
	if not slots then
		slots = {}
		targetSlots[targetModel] = slots
	end
	if slots[record] ~= nil then return slots[record] end
	local used = {}
	for _, index in pairs(slots) do used[index] = true end
	local n = 0
	while used[n] do n += 1 end
	slots[record] = n
	return n
end

local function releaseSlot(record, targetModel)
	local slots = targetSlots[targetModel]
	if not slots then return end
	slots[record] = nil
	if next(slots) == nil then
		targetSlots[targetModel] = nil
	end
end

local GOLDEN_ANGLE = 2.399963

local function ringPosition(slotIndex, troot, ringRadius)
	local a = (slotIndex or 0) * GOLDEN_ANGLE
	return troot.Position + Vector3.new(
		math.cos(a) * ringRadius, 0, math.sin(a) * ringRadius)
end

-- // Engagement lifecycle -------------------------------------------------------

local function engage(record, targetModel, archetype)
	local c = record.combat
	if c.target and c.target ~= targetModel then
		releaseSlot(record, c.target)
	end
	c.preState = c.preState or record.state
	clearTelegraph(c)
	c.target = targetModel
	c.slotIndex = assignSlot(record, targetModel)
	c.phase = PHASES.PURSUE
	-- Take exclusive movement authority: invalidate any in-flight path.
	record.moveToken = (record.moveToken or 0) + 1
	local profile = profileFor(archetype)
	if record.humanoid then
		record.humanoid.WalkSpeed = profile.walkSpeed
	end
	record.model:SetAttribute("DuplicateCombat", c.phase)
end

local function disengage(record)
	local c = record.combat
	if c.target then
		releaseSlot(record, c.target)
	end
	clearTelegraph(c)
	c.phase = PHASES.NONE
	c.target = nil
	c.forcedTarget = nil
	-- Return to the behavioral state the duplicate had before combat.
	local archetype = EntityDuplication.getArchetype(record.archetypeName)
	record.state = c.preState or EntityDuplication.STATES.WANDER
	c.preState = nil
	record.moveToken = (record.moveToken or 0) + 1
	if record.humanoid and archetype then
		record.humanoid.WalkSpeed = archetype.walkSpeed
	end
	if record.model then
		record.model:SetAttribute("DuplicateCombat", c.mode)
		record.model:SetAttribute("DuplicateState", record.state)
	end
end

-- One combat step: runs the phase machine with its own bounded waits.
-- Exits when the duplicate disengages, dies, expires or the target is
-- lost. Called only from consult() inside the behavior loop, so combat
-- never competes with behavioral movement.
local function tick(record, archetype)
	local c = record.combat
	local profile = profileFor(archetype)
	local humanoid = record.humanoid

	while record.alive and record.model and record.model.Parent
		and humanoid and humanoid.Health > 0 and c.phase ~= PHASES.NONE do

        if record.model:GetAttribute("HKStaggered") then
            disengage(record)
            return
        end
		-- Stance switched to passive mid-fight: stand down (an explicit
		-- attack command overrides the stance until its target is lost).
		if c.mode == MODES.PASSIVE and not c.forcedTarget then
			disengage(record)
			return
		end
		-- Lifespan expiry is handled by the behavior loop; do not fight on.
		if record.expiresAt and os.clock() > record.expiresAt then
			return
		end

		local targetModel, targetHum = validateTarget(record)
		if not targetModel then
			disengage(record) -- dead / removed / no longer hostile
			return
		end

		local root = rootOf(record.model)
		local troot = rootOf(targetModel)
		if not root or not troot then
			disengage(record)
			return
		end
		local dist = (troot.Position - root.Position).Magnitude
		if record.state == EntityDuplication.STATES.HOLD_POSITION and dist > profile.range then
			disengage(record)
			return
		end

		if c.phase == PHASES.PURSUE then
			if dist <= profile.range then
				if os.clock() - c.lastAttackAt >= profile.cooldown then
					c.phase = PHASES.WINDUP
					c.phaseEnd = os.clock() + profile.windup
					setTelegraph(c, record.model)
					record.model:SetAttribute("DuplicateCombat", c.phase)
					humanoid:MoveTo(root.Position) -- stop and brace
				else
					task.wait(0.1) -- attack cooldown gating
				end
			elseif dist > COMBAT.PURSUIT_RADIUS then
				disengage(record) -- target escaped
				return
			else
				-- Coordinated pursuit: approach this attacker's ring slot
				-- around the target rather than the target's center.
				local ringPos = ringPosition(c.slotIndex, troot,
					profile.range * COMBAT.ATTACK_RING_FACTOR)
				humanoid:MoveTo(ringPos)
				task.wait(0.25)
			end
		elseif c.phase == PHASES.WINDUP then
			if os.clock() >= c.phaseEnd then
					clearTelegraph(c)
				c.phase = PHASES.STRIKE
				record.model:SetAttribute("DuplicateCombat", c.phase)
			else
				task.wait(0.1)
			end
		elseif c.phase == PHASES.STRIKE then
			-- Single server-authoritative strike; everything is revalidated
			-- at impact so a dead, fleeing, friendly or obscured target
			-- takes no damage.
			local t2, th2 = validateTarget(record)
			if t2 then
				local r2, tr2 = rootOf(record.model), rootOf(t2)
				if r2 and tr2
					and (tr2.Position - r2.Position).Magnitude
						<= profile.range * COMBAT.STRIKE_RANGE_SLACK then
					if not profile.requireLineOfSight
						or hasLineOfSight(record.model, t2) then
						local healthBefore = th2.Health
						th2:TakeDamage(profile.damage)
						if th2.Health < healthBefore then
							pcall(require(script.Parent.PhysicalReaction).impact, r2, t2, tr2, healthBefore - th2.Health)
						end
						strikeFlash(t2)
						EntityCombat.reportAttack(record.model, t2)
				end
				end
			end
			c.lastAttackAt = os.clock()
			c.phase = PHASES.RECOVER
			c.phaseEnd = os.clock() + profile.recovery
			record.model:SetAttribute("DuplicateCombat", c.phase)
		elseif c.phase == PHASES.RECOVER then
			if os.clock() >= c.phaseEnd then
				c.phase = PHASES.PURSUE
				record.model:SetAttribute("DuplicateCombat", c.phase)
			else
				task.wait(0.1)
			end
		else
			disengage(record)
			return
		end
	end
	-- Duplicate died / expired mid-combat: visuals are released by
	-- onRemove via destroyRecord.
end

-- // Behavior-loop adapter -------------------------------------------------------

-- Called by EntityDuplication.runBehavior every tick. Returns true when
-- combat claimed the tick (behavioral dispatch must suspend); false when
-- the behavioral state machine should run normally.
function EntityCombat.consult(record, archetype)
	local c = record.combat
	if not c or not record.alive or record.model:GetAttribute("HKStaggered") then
		return false
	end
	local now = os.clock()
	if c.suspended or record.state == EntityDuplication.STATES.RETURN_TO_CREATOR then return false end

	-- Already engaged: continue the fight.
	if c.phase ~= PHASES.NONE then
		tick(record, archetype)
		return true
	end

	if c.mode == MODES.PASSIVE then
		return false
	end

	-- Defensive alert: the duplicate or its creator took damage.
	if c.alert then
		c.alert = false
		local target = acquireTarget(record, record.state == EntityDuplication.STATES.HOLD_POSITION and profileFor(archetype).range or COMBAT.DETECTION_RADIUS)
		if target then
			engage(record, target, archetype)
			tick(record, archetype)
			return true
		end
	end

	-- Aggressive: periodic autonomous acquisition of explicit hostiles.
	if c.mode == MODES.AGGRESSIVE
		and now - (c.lastScan or 0) >= COMBAT.REACQUIRE_INTERVAL then
		c.lastScan = now
		local target = acquireTarget(record, record.state == EntityDuplication.STATES.HOLD_POSITION and profileFor(archetype).range or COMBAT.DETECTION_RADIUS)
		if target then
			engage(record, target, archetype)
			tick(record, archetype)
			return true
		end
	end

	return false
end

-- // Lifecycle hooks (called by EntityDuplication) --------------------------------

local function watchHealth(conns, humanoid, onDrop)
	local last = humanoid.Health
	table.insert(conns, humanoid.HealthChanged:Connect(function(h)
		if h < last then
			onDrop()
		end
		last = h
	end))
end

function EntityCombat.onSpawn(record)
	local archetype = EntityDuplication.getArchetype(record.archetypeName)
	local mode = (archetype and archetype.combat and archetype.combat.mode)
		or COMBAT.DEFAULT_MODE
	local c = {
		mode = mode,
		phase = PHASES.NONE,
		alert = false,
		target = nil,
		preState = nil,
		phaseEnd = 0,
		lastAttackAt = 0,
		lastScan = 0,
		conns = {},
		telegraph = nil,
	}
	record.combat = c

	-- React to damage taken by the duplicate itself.
	watchHealth(c.conns, record.humanoid, function()
		c.alert = true
	end)

	-- React to damage taken by the creator (bodyguard behavior).
	local owner = record.owner
	if owner then
		local function watchCharacter(char)
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				watchHealth(c.conns, hum, function()
					c.alert = true
				end)
			end
		end
		watchCharacter(owner.Character)
		table.insert(c.conns, owner.CharacterAdded:Connect(watchCharacter))
	end

	record.model:SetAttribute("DuplicateCombat", c.mode)
end

function EntityCombat.onRemove(record)
	local c = record.combat
	if not c then return end
	if c.target then
		releaseSlot(record, c.target)
	end
	for _, conn in ipairs(c.conns) do
		pcall(function() conn:Disconnect() end)
	end
	c.conns = {}
	clearTelegraph(c)
	record.combat = nil
end

-- // Public command API -----------------------------------------------------------

-- Set the combat stance of one owned duplicate (recordId) or all of the
-- owner's duplicates (recordId nil). Returns the number updated.
function EntityCombat.setMode(owner, recordId, mode)
	if mode ~= MODES.PASSIVE and mode ~= MODES.DEFENSIVE and mode ~= MODES.AGGRESSIVE then
		return 0
	end
	local count = 0
	if recordId ~= nil then
		local r = EntityDuplication.getRecord(recordId)
		if r and r.alive and r.combat and r.owner == owner then
			r.combat.suspended = false
			r.combat.mode = mode
			-- An explicit passive command also cancels forced attacks.
			if mode == MODES.PASSIVE then
				r.combat.forcedTarget = nil
			end
			r.model:SetAttribute("DuplicateCombat", mode)
			count = 1
		end
	else
		for _, r in ipairs(EntityDuplication.getRecordsForOwner(owner)) do
			if r.alive and r.combat then
				r.combat.suspended = false
			r.combat.mode = mode
				if mode == MODES.PASSIVE then
					r.combat.forcedTarget = nil
				end
				r.model:SetAttribute("DuplicateCombat", mode)
				count += 1
			end
		end
	end
	return count
end

-- // Explicit combat commands ------------------------------------------
-- Attack Selected Target / Cease Attack: direct orders with the highest
-- command precedence — they override the current stance until the target
-- is lost, another explicit command replaces them, or the stance is
-- explicitly set to passive. Creator, self and friendly targets remain
-- protected regardless.

function EntityCombat.attackTarget(owner, recordId, targetModel)
	if typeof(targetModel) ~= "Instance" or not targetModel:IsA("Model") then
		return 0, "target must be a character Model"
	end
	local hum = targetModel:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return 0, "target has no living Humanoid"
	end
	local count = 0
	local function try(record)
		if not (record and record.alive and record.combat and record.owner == owner) then
			return
		end
		local rel = EntityCombat.classify(record, targetModel)
		if rel ~= "hostile" or not targetModel:IsDescendantOf(workspace) then
			return
		end
		local c = record.combat
		c.suspended = false
		c.forcedTarget = targetModel
		local archetype = EntityDuplication.getArchetype(record.archetypeName)
		engage(record, targetModel, archetype)
		count += 1
	end
	if recordId ~= nil then
		try(EntityDuplication.getRecord(recordId))
	else
		for _, r in ipairs(EntityDuplication.getRecordsForOwner(owner)) do
			try(r)
		end
	end
	if count == 0 then
		return 0, "no eligible duplicates (creator/friendly targets are protected)"
	end
	return count
end

function EntityCombat.ceaseAttack(owner, recordId)
	local count = 0
	local function try(record)
		if not (record and record.alive and record.combat and record.owner == owner) then
			return
		end
		local c = record.combat
		c.suspended = true
		c.alert = false
		c.forcedTarget = nil
		if c.phase ~= PHASES.NONE then disengage(record) end
		count += 1
	end
	if recordId ~= nil then
		try(EntityDuplication.getRecord(recordId))
	else
		for _, r in ipairs(EntityDuplication.getRecordsForOwner(owner)) do
			try(r)
		end
	end
	return count
end

function EntityCombat.onMovementCommand(record, command)
	local c = record.combat
	if not c then return end
	if c.phase ~= PHASES.NONE then disengage(record) end
	c.suspended = true
	c.alert = false
end

return EntityCombat