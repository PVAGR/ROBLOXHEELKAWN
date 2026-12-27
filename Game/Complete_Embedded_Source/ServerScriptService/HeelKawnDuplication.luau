-- =====================================================================
-- HEELKAWN DUPLICATION HOST (server authority)
-- Owns the HeelKawnDuplicateAction RemoteEvent and validates every
-- client request against the EntityDuplication framework. Follows the
-- HeelKawnPlayerAction validation convention: strict argument checks,
-- silent reject on invalid payloads. Studio-only test interface for now.
-- =====================================================================

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local EntityDuplication = require(ServerStorage.HeelKawn.EntityDuplication)
local EntityCombat = require(ServerStorage.HeelKawn.EntityCombat)
local Config = require(ServerStorage.HeelKawn.Config)
local COMBAT = Config.COMBAT

-- Arm the combat framework: the behavior loop now consults EntityCombat
-- every tick (server-authoritative arbitration).
EntityDuplication.setCombatController(EntityCombat)

-- RemoteEvent bridge (created defensively if missing).
local remote = ReplicatedStorage:FindFirstChild("HeelKawnDuplicateAction")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "HeelKawnDuplicateAction"
	remote.Parent = ReplicatedStorage
end

local function reply(player, kind, ...)
	remote:FireClient(player, kind, ...)
end

-- // Rate limiting --------------------------------------------------------
-- Drop command floods: every player action must be spaced at least
-- MIN_ACTION_INTERVAL apart. Payload validation below still rejects
-- malformed requests regardless of rate.
local MIN_ACTION_INTERVAL = 0.1
local lastActionAt = {}
local lastStatusAt = {}
-- Prototype mana is session-local and server-owned; no persistence.
local mana = {}
local costs = { guardian = 40, wisp = 25 }
local function manaState(player)
    local now = os.clock()
    local m = mana[player]
    if not m then m = { value = 100, at = now }; mana[player] = m end
    m.value = math.min(100, m.value + math.max(0, now - m.at) * 2)
    m.at = now
    return m
end

-- Curated, order-independent synthesis; discoveries are session-local.
local recipes = {
    ["Fire+Wind"] = {name = "Flame Gale", cost = 30, power = 24, heal = false},
    ["Earth+Water"] = {name = "Mending Spring", cost = 25, power = 30, heal = true},
    ["Light+Shadow"] = {name = "Twilight Bolt", cost = 35, power = 32, heal = false},
    ["Earth+Fire"] = {name = "Ember Stone", cost = 30, power = 28, heal = false},
    ["Water+Wind"] = {name = "Mist Mend", cost = 20, power = 20, heal = true},
    ["Light+Water"] = {name = "Radiant Spring", cost = 35, power = 40, heal = true},
    ["Earth+Light"] = {name = "Sunstone", cost = 30, power = 29, heal = false},
    ["Earth+Shadow"] = {name = "Gravebind", cost = 30, power = 30, heal = false},
    ["Earth+Wind"] = {name = "Dust Lance", cost = 25, power = 23, heal = false},
    ["Fire+Light"] = {name = "Solar Flare", cost = 35, power = 34, heal = false},
    ["Fire+Shadow"] = {name = "Black Flame", cost = 35, power = 33, heal = false},
    ["Fire+Water"] = {name = "Steam Burst", cost = 25, power = 22, heal = false},
    ["Light+Wind"] = {name = "Dawn Breeze", cost = 25, power = 25, heal = true},
    ["Shadow+Water"] = {name = "Moonwell", cost = 30, power = 32, heal = true},
    ["Shadow+Wind"] = {name = "Night Gust", cost = 25, power = 26, heal = false},
}
local discoveries = {}
local lastCast = {}
local elements = {Fire=true, Water=true, Earth=true, Wind=true, Light=true, Shadow=true}
local function recipeKey(a, b)
    if type(a) ~= "string" or type(b) ~= "string" or a == b then return nil end
    if not elements[a] or not elements[b] then return nil end
    if a > b then a, b = b, a end
    return a .. "+" .. b
end
local function isThrottled(player)
	local now = os.clock()
	local last = lastActionAt[player]
	if last and now - last < MIN_ACTION_INTERVAL then
		return true
	end
	lastActionAt[player] = now
	return false
end

-- // Training dummies (Studio-only hostile test entities) ------------------
-- Simple anchored rigs with independent health, auto-marked hostile to
-- everyone, so combat stances and attack commands can be exercised
-- without touching real HeelKawnians.

local TRAINING = COMBAT.TRAINING
local dummies = {}
local corpseClaims = {}
local dummyFolder

local function getDummyFolder()
	if not dummyFolder then
		dummyFolder = workspace:FindFirstChild("HeelKawnTrainingDummies")
		if not dummyFolder then
			dummyFolder = Instance.new("Folder")
			dummyFolder.Name = "HeelKawnTrainingDummies"
			dummyFolder.Parent = workspace
		end
	end
	return dummyFolder
end

local function removeDummy(model)
	corpseClaims[model] = nil
 local idx = table.find(dummies, model)
	if idx then table.remove(dummies, idx) end
	if model then EntityCombat.clearHostility(model); model:Destroy() end
end

local function spawnDummy(position, owner)
	if #dummies >= TRAINING.MAX then
		removeDummy(dummies[1]) -- recycle the oldest dummy
	end

	local model = Instance.new("Model")
	model.Name = "Training Dummy"

	local rootCFrame = CFrame.new(position + Vector3.new(0, 3, 0))
	local function part(name, size, color, cframe)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.CFrame = cframe
		p.Parent = model
		return p
	end

	local hrp = part("HumanoidRootPart", Vector3.new(2, 2, 1),
		Color3.fromRGB(150, 70, 60), rootCFrame)
	hrp.Transparency = 1
	hrp.CanCollide = false
	local torso = part("Torso", Vector3.new(2, 2, 1),
		Color3.fromRGB(150, 70, 60), rootCFrame)
	local head = part("Head", Vector3.new(2, 1, 1),
		Color3.fromRGB(190, 90, 70), rootCFrame * CFrame.new(0, 1.5, 0))
	local leftArm = part("LeftArm", Vector3.new(1, 2, 1),
		Color3.fromRGB(140, 65, 55), rootCFrame * CFrame.new(-1.5, 0, 0))
	local rightArm = part("RightArm", Vector3.new(1, 2, 1),
		Color3.fromRGB(140, 65, 55), rootCFrame * CFrame.new(1.5, 0, 0))

	for _, p in ipairs({ torso, head, leftArm, rightArm }) do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hrp
		weld.Part1 = p
		weld.Parent = hrp
	end
	hrp.Anchored = true

	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = TRAINING.HEALTH
	humanoid.Health = TRAINING.HEALTH
	humanoid.WalkSpeed = 0
	humanoid.RequiresNeck = false
	humanoid.BreakJointsOnDeath = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	humanoid.Parent = model

	model.PrimaryPart = hrp
	model:SetAttribute("TrainingDummy", true)
	model.Parent = getDummyFolder()
	table.insert(dummies, model)
 corpseClaims[model] = { owner = owner, dead = false, busy = false }

	-- Hostile to everyone for the dummy's lifetime.
	EntityCombat.markHostile(model, nil, TRAINING.LIFESPAN)

	-- Death cleanup: remove the fallen dummy shortly after it dies.
	humanoid.Died:Connect(function()
        require(ServerStorage.HeelKawn.PhysicalReaction).collapse(model)
		local claim = corpseClaims[model]
        if claim then claim.dead = true end
        task.delay(25, function()
			removeDummy(model)
		end)
	end)
	-- Hard expiry so Studio tests never accumulate stale dummies.
	task.delay(TRAINING.LIFESPAN, function()
		if model.Parent then
			removeDummy(model)
		end
	end)
	return model
end

-- Isolated material laboratory; never modifies permanent terrain.
local lab = Instance.new("Folder")
lab.Name = "HeelKawnMaterialLab"
lab.Parent = workspace
local samples = {}
local materials = {Wood=Enum.Material.Wood, Ice=Enum.Material.Ice, Stone=Enum.Material.Slate, Water=Enum.Material.Glass}
local function clearSamples(player)
    for part, record in pairs(samples) do
        if record.owner == player then samples[part] = nil; part:Destroy() end
    end
end
local function spawnSamples(player, root)
    clearSamples(player)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {player.Character, lab}
    for i, kind in ipairs({"Wood", "Wood", "Water", "Stone"}) do
        local pos = root.Position + root.CFrame.LookVector * 10 + root.CFrame.RightVector * ((i-2.5)*5)
        local hit = workspace:Raycast(pos + Vector3.new(0,5,0), Vector3.new(0,-25,0), params)
        if hit then
            local part = Instance.new("Part")
            part.Name = kind .. " sample"
            part.Size = Vector3.new(3,3,3)
            part.Position = hit.Position + Vector3.new(0,1.5,0)
            part.Anchored = true
            part.CanCollide = false
            part.Material = materials[kind]
            part.Color = kind == "Wood" and Color3.fromRGB(130,88,52) or kind == "Ice" and Color3.fromRGB(150,210,240) or Color3.fromRGB(110,110,110)
            part:SetAttribute("MaterialState", "Stable")
            part:SetAttribute("Integrity", 100)
            if kind == "Water" then part.Color = Color3.fromRGB(65,150,220); part.Transparency = 0.45 end
            part.Parent = lab
            local record = {owner=player, kind=kind, hp=100}
            samples[part] = record
            task.delay(180, function()
                if samples[part] == record then samples[part] = nil; part:Destroy() end
            end)
        end
    end
end
-- Bounded visual voxel fragments; never modify permanent terrain.
local debris = game:GetService("Debris")
local fragmentCount = 0
local function fracture(part)
    local size = part.Size / 2
    for x = -1, 1, 2 do
        for y = -1, 1, 2 do
            for z = -1, 1, 2 do
                if fragmentCount >= 64 then return end
                local offset = Vector3.new(x*size.X/2,y*size.Y/2,z*size.Z/2)
                local chip = Instance.new("Part")
                chip.Name = "MaterialFragment"
                chip.Size = size * 0.9
                chip.CFrame = part.CFrame * CFrame.new(offset)
                chip.Color = part.Color
                chip.Material = part.Material
                chip.CanCollide = false
                chip.CanTouch = false
                chip.CanQuery = false
                chip.Parent = lab
                fragmentCount += 1
                chip.Destroying:Once(function() fragmentCount -= 1 end)
                chip:SetNetworkOwner(nil)
                chip:ApplyImpulse((offset.Unit*5 + Vector3.new(0,4,0))*chip.AssemblyMass)
                debris:AddItem(chip, 2)
            end
        end
    end
end
local function react(player, part, element, root)
    local rec = typeof(part)=="Instance" and samples[part]
    if not rec or rec.owner ~= player or part.Parent ~= lab or (part.Position-root.Position).Magnitude > 35 then return false, "Select your nearby material sample" end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {player.Character}
    local hit = workspace:Raycast(root.Position, part.Position-root.Position, params)
    if hit and hit.Instance ~= part then return false, "Sample obstructed" end
    local state, damage = nil, 0
    if element == "Fire" and rec.kind == "Wood" then
        if rec.wetUntil and rec.wetUntil > os.clock() then return false, "Wet wood resists ignition" else state, damage = "Burning", 15 end
    elseif element == "Water" and rec.kind == "Wood" then state = "Wet"
    elseif element == "Wind" and rec.kind == "Water" then state = "Frozen"
    elseif element == "Fire" and rec.kind == "Water" and rec.frozen then state = "Thawed"
    elseif element == "Earth" and rec.kind == "Stone" then state, damage = "Fractured", 40
    elseif element == "Light" and rec.hp < 100 and not rec.burning then state = "Restored"
    else return false, "Material resists that element" end
    local m = manaState(player)
    if m.value < 10 then return false, "Need 10 mana" end
    m.value -= 10
    rec.hp = math.max(0, rec.hp-damage)
    if state == "Burning" then rec.burning = true; rec.wetUntil = nil
    elseif state == "Wet" then rec.burning = false; rec.wetUntil = os.clock()+12
    elseif state == "Dry" then rec.wetUntil = nil
    elseif state == "Frozen" then rec.frozen = true; part.Material = Enum.Material.Ice; part.Transparency = 0.15
    elseif state == "Thawed" then rec.frozen = false; part.Material = Enum.Material.Glass; part.Transparency = 0.45
    elseif state == "Restored" then rec.hp = math.min(100,rec.hp+25) end
    part:SetAttribute("MaterialState", state)
    part:SetAttribute("Integrity", rec.hp)
    if rec.kind == "Wood" then
        part.Color = rec.burning and Color3.fromRGB(190,75,25) or state == "Wet" and Color3.fromRGB(83,65,49) or Color3.fromRGB(130,88,52)
    elseif rec.kind == "Stone" then part.Size = Vector3.new(3,3,3)*(0.5+0.5*rec.hp/100) end
    if rec.hp == 0 then fracture(part); samples[part] = nil; part:Destroy() end
    return true, state .. " | integrity " .. rec.hp .. "%"
end

-- One bounded simulation loop; propagation stays inside the owner's lab.
task.spawn(function()
    while lab.Parent do
        task.wait(1)
        local ignite = {}
        for part, rec in pairs(samples) do
            if part.Parent ~= lab then samples[part] = nil
            elseif rec.burning then
                rec.hp = math.max(0,rec.hp-8)
                part:SetAttribute("Integrity",rec.hp)
                for other, target in pairs(samples) do
                    if target.owner == rec.owner and target.kind == "Wood" and not target.burning and other.Parent == lab and (not target.wetUntil or target.wetUntil <= os.clock()) and (other.Position-part.Position).Magnitude <= 6 then
                        local params = RaycastParams.new()
                        params.FilterType = Enum.RaycastFilterType.Exclude
                        params.FilterDescendantsInstances = {part}
                        local hit = workspace:Raycast(part.Position,other.Position-part.Position,params)
                        if not hit or hit.Instance == other then ignite[other] = target end
                    end
                end
                if rec.hp == 0 then fracture(part); samples[part] = nil; part:Destroy() end
            end
        end
        for part, rec in pairs(ignite) do
            if samples[part] == rec and part.Parent == lab then
                rec.burning = true
                part:SetAttribute("MaterialState","Burning")
                part.Color = Color3.fromRGB(190,75,25)
            end
        end
    end
end)

remote.OnServerEvent:Connect(function(player, action, ...)
	-- Studio-only test interface; live-game gating comes later per archetype.
	if not RunService:IsStudio() then return end
	if type(action) ~= "string" then return end
	if action == "status" then
  local now = os.clock()
  if lastStatusAt[player] and now - lastStatusAt[player] < 0.5 then return end
  lastStatusAt[player] = now
 end
 if action ~= "status" and isThrottled(player) then
		reply(player, "notice", "Command busy; try again.")
		return
	end

	if action == "spawnSamples" or action == "reactSample" or action == "clearSamples" then
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if action == "clearSamples" then clearSamples(player); reply(player,"notice","Samples cleared"); return end
        if not root or not hum or hum.Health <= 0 then return end
        if action == "spawnSamples" then spawnSamples(player, root); reply(player,"notice","Material lab spawned where ground is available")
        else
            local part, element = ...
            if type(element) ~= "string" then return end
            local ok, message = react(player, part, element, root)
            reply(player,"notice",message)
        end
    elseif action == "craftSpell" then
        local a, b = ...
        local key = recipeKey(a, b)
        local recipe = key and recipes[key]
        if not recipe then reply(player, "notice", "No stable recipe for that pair."); return end
        discoveries[player] = discoveries[player] or {}
        discoveries[player][key] = true
        reply(player, "spellDiscovered", key, recipe.name, recipe.cost)
    elseif action == "castSpell" then
        local key, target = ...
        local recipe = type(key) == "string" and recipes[key]
        if not recipe or not discoveries[player] or not discoveries[player][key] then return end
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health <= 0 then return end
        local now = os.clock()
        if lastCast[player] and now - lastCast[player] < 2 then
            reply(player, "notice", "Spell recovering."); return
        end
        local victim = hum
        if not recipe.heal then
            if typeof(target) ~= "Instance" or not corpseClaims[target] or corpseClaims[target].owner ~= player
                or not target:IsDescendantOf(workspace) then
                reply(player, "notice", "Select your living training target."); return
            end
            victim = target:FindFirstChildOfClass("Humanoid")
            local targetRoot = target:FindFirstChild("HumanoidRootPart")
            if not victim or victim.Health <= 0 or not targetRoot or (targetRoot.Position-root.Position).Magnitude > 40 then
                reply(player, "notice", "Target unavailable or out of range."); return
            end
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {char}
            local hit = workspace:Raycast(root.Position, targetRoot.Position-root.Position, params)
            if hit and not hit.Instance:IsDescendantOf(target) then reply(player, "notice", "Spell obstructed."); return end
        elseif hum.Health >= hum.MaxHealth then
            reply(player, "notice", "Already at full health."); return
        end
        local m = manaState(player)
        if m.value < recipe.cost then reply(player, "notice", "Not enough mana."); return end
        m.value -= recipe.cost
        lastCast[player] = now
        if recipe.heal then victim.Health = math.min(victim.MaxHealth, victim.Health + recipe.power)
        else victim:TakeDamage(recipe.power) end
        -- Bounded, noninteractive visual cue; never participates in hit detection.
        local fx = Instance.new("Part")
        fx.Name = "SpellFlash"
        fx.Shape = Enum.PartType.Ball
        fx.Size = Vector3.new(1.5, 1.5, 1.5)
        fx.Material = Enum.Material.Neon
        fx.Color = recipe.heal and Color3.fromRGB(100, 230, 160) or Color3.fromRGB(240, 170, 90)
        fx.Anchored = true
        fx.CanCollide = false
        fx.CanTouch = false
        fx.CanQuery = false
        fx.CFrame = CFrame.new(victim.Parent:GetPivot().Position)
        fx.Parent = workspace
        game:GetService("Debris"):AddItem(fx, 0.35)
        game:GetService("TweenService"):Create(fx, TweenInfo.new(0.3), {Size = Vector3.new(5,5,5), Transparency = 1}):Play()
        reply(player, "notice", "Cast " .. recipe.name)
    elseif action == "raiseCorpse" then
        local target = ...
        if typeof(target) ~= "Instance" then return end
        local claim = corpseClaims[target]
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local deadHum = target:IsA("Model") and target:FindFirstChildOfClass("Humanoid")
        if not claim or claim.owner ~= player or not claim.dead or claim.busy
            or not target:IsDescendantOf(workspace) or not deadHum or deadHum.Health > 0
            or not root or not hum or hum.Health <= 0
            or (target:GetPivot().Position - root.Position).Magnitude > 30 then
            reply(player, "spawnResult", false, "Select your fallen training target within 30 studs")
            return
        end
        local m = manaState(player)
        if m.value < 50 then reply(player, "spawnResult", false, "Need 50 mana"); return end
        claim.busy = true
        m.value -= 50
        local ok, record, reason = pcall(EntityDuplication.spawnDuplicate, char, player, "revenant", {
            name = "Training spirit", spawnPivot = target:GetPivot(),
        })
        if not ok or not record then
            claim.busy = false
            m.value = math.min(100, m.value + 50)
            reply(player, "spawnResult", false, ok and (reason or "Raise failed") or "Raise error")
            if not ok then warn(record) end
            return
        end
        removeDummy(target)
        EntityDuplication.command(player, record.id, "followCreator")
        reply(player, "spawnResult", true, record.model.Name, record.id)
    elseif action == "summon" then
        local kind = ...
        if type(kind) ~= "string" or not costs[kind] then return end
        local m = manaState(player)
        local cost = costs[kind]
        if m.value < cost then reply(player, "spawnResult", false, "Not enough mana"); return end
        -- Reserve before spawning; refund on failure.
        m.value -= cost
        local ok, record, reason = pcall(EntityDuplication.spawnDuplicate, player.Character, player, kind, {name = player.Name})
        if not ok or not record then
            m.value = math.min(100, m.value + cost)
            reply(player, "spawnResult", false, ok and (reason or "Summon failed") or "Summon error")
            if not ok then warn(record) end
            return
        end
        EntityDuplication.command(player, record.id, "followCreator")
        reply(player, "spawnResult", true, record.model.Name, record.id)
    elseif action == "duplicate" then
		local target = ...
		if target ~= nil and typeof(target) ~= "Instance" then return end
		local record, reason = EntityDuplication.spawnDuplicate(target, player)
		if record then
			reply(player, "spawnResult", true, record.model.Name, record.id)
		else
			reply(player, "spawnResult", false, reason or "failed")
		end
	elseif action == "dismissOne" then
        local id = ...
        if type(id) ~= "number" or not (id > 0 and id < 1e12 and id % 1 == 0) then return end
        reply(player, "recallResult", EntityDuplication.dismissOne(player, id))
    elseif action == "recall" then
		-- Permanent dismissal of every duplicate the caller owns.
		local count = EntityDuplication.recallAll(player)
		reply(player, "recallResult", count)
	elseif action == "command" then
		-- command <commandName> [param]: applies a behavioral command to
		-- all of the caller's duplicates (test UI convenience).
		-- moveToLocation additionally requires a Vector3 destination.
		local commandName, param, id = ...
		if type(commandName) ~= "string" then return end
		if commandName == "moveToLocation" and typeof(param) ~= "Vector3" then return end
		if id ~= nil and (type(id) ~= "number" or not (id > 0 and id < 1e12 and id % 1 == 0)) then return end
        local count
        if id then count = EntityDuplication.command(player, id, commandName, param) and 1 or 0
        else count = EntityDuplication.commandAll(player, commandName, param) end
		reply(player, "commandResult", count, commandName)
	elseif action == "formation" then
  local formation = ...
  if type(formation) ~= "string" then return end
  local count = EntityDuplication.setFormation(player, formation)
  reply(player, "notice", string.format("Formation %s: %d companions", formation, count))
 elseif action == "combatMode" then
		-- combatMode <mode> [recordId]: set the combat stance of one
		-- owned duplicate (recordId) or all of the caller's duplicates.
		local mode, recordId = ...
		if type(mode) ~= "string" then return end
		if recordId ~= nil and type(recordId) ~= "number" then return end
		local count = EntityCombat.setMode(player, recordId, mode)
		reply(player, "combatModeResult", count, mode)
	elseif action == "markHostile" then
		-- Studio test affordance: declare the selected model hostile to
		-- the caller so combat stances can be exercised against it.
		local target = ...
		if target ~= nil and typeof(target) ~= "Instance" then return end
		if not target or not target:GetAttribute("TrainingDummy") then
			reply(player, "hostileResult", false, "Only training targets may be marked hostile.")
			return
		end
		local ok, reason = EntityCombat.markHostile(target, player.UserId)
		reply(player, "hostileResult", ok, ok and target.Name or (reason or "failed"))
	elseif action == "attackTarget" then
		-- attackTarget <targetModel>: force every owned duplicate to
		-- attack the selected character immediately (explicit command,
		-- highest precedence; creator/friendly targets are protected).
		local target, id = ...
        if typeof(target) ~= "Instance" then return end
        if id ~= nil and (type(id) ~= "number" or not (id > 0 and id < 1e12 and id % 1 == 0)) then return end
        local count, reason = EntityCombat.attackTarget(player, id, target)
		reply(player, "attackResult", count, reason)
	elseif action == "ceaseAttack" then
		-- Cancel forced attacks and stand down all owned duplicates.
		local id = ...
        if id ~= nil and (type(id) ~= "number" or not (id > 0 and id < 1e12 and id % 1 == 0)) then return end
        local count = EntityCombat.ceaseAttack(player, id)
		reply(player, "ceaseResult", count)
	elseif action == "spawnDummy" then
		-- Studio test affordance: spawn a hostile training dummy near
		-- the caller (or at the provided Vector3 position).
		local position = ...
		if position ~= nil and (typeof(position) ~= "Vector3" or not (position.Magnitude < 1000000)) then return end
		if not position then
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not root then return end
			position = root.Position + root.CFrame.LookVector * 8
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
  if not root or (position - root.Position).Magnitude > 60 then return end
  local model = spawnDummy(position, player)
		reply(player, "dummyResult", true, model.Name)
	elseif action == "removeDummies" then
		for i = #dummies, 1, -1 do removeDummy(dummies[i]) end
		reply(player, "notice", "Training targets removed.")
	elseif action == "status" then
		local status = EntityDuplication.getStatus(player)
        status.mana = math.floor(manaState(player).value)
        status.spells = {}
        for key in pairs(discoveries[player] or {}) do
            local recipe = recipes[key]
            if recipe then table.insert(status.spells, {key=key, name=recipe.name, cost=recipe.cost}) end
        end
        table.sort(status.spells, function(a,b) return a.name < b.name end)
        reply(player, "status", status)
	end
end)

-- Clean up a leaving player's duplicates so nothing lingers unowned.
Players.PlayerRemoving:Connect(function(player)
    clearSamples(player)
	EntityDuplication.recallAll(player)
    for i = #dummies, 1, -1 do
        local claim = corpseClaims[dummies[i]]
        if claim and claim.owner == player then removeDummy(dummies[i]) end
    end
	lastActionAt[player] = nil
    mana[player] = nil
    discoveries[player] = nil
    lastCast[player] = nil
 lastStatusAt[player] = nil
end)

print("[HeelKawnDuplication] host ready (EntityDuplication + EntityCombat frameworks armed)")