-- Person: a single HeelKawnian. Every individual is their own agent.
-- No hive mind. Each carries identity, needs, inventory, skills, memories,
-- relationships, a current intention/task, and a life history.
local Config = require(script.Parent.Config)

local Person = {}
Person.__index = Person

function Person.new(name, birthTick, surname)
	local self = setmetatable({}, Person)
	self.name = name
	self.surname = surname or nil  -- inherited from parents or assigned
	self.birthTick = birthTick
	self.identityKey = tostring(name)..":"..tostring(birthTick or 0)
	self.rngOwnerKey = self.identityKey
	self.controlEpoch = 0
	self.origin = "legacy"
	self.displayName = name
	self.ageYears = 0  -- age in in-game years
	self.ageTicks = 0  -- ticks since birth (for precise aging)
	self.alive = true
	self.needs = { hunger = 1.0, energy = 1.0, warmth = 1.0 }
	self.inventory = { wood = 0, berries = 0, stone = 0, food = 0, tools = {} }
	self.skills = {}
	for _, s in ipairs(Config.SKILLS) do self.skills[s] = 0 end
	self.memories = {}          -- { tick, text } personal recollections
	self.relationships = {}    -- tagged stable identity rows; untagged legacy history -> { bond = 0..100, trust = 0..100, kind = "acquaintance"|"friend"|"partner" }
	self.task = nil            -- current intention { type = ..., target = ... }
	self.state = "idle"
	self.partner = nil
	self.children = {}
	self.parents = {}
	self.life = {}             -- major life events { tick, text }
	self.starving = 0
	self.starvingLogged = false
	self.profession = nil
	self.alignment = 0  -- -100 (Druj) to +100 (Asha), starts neutral
	self.clan = nil  -- clan name this person belongs to
	-- Clan Sovereignty (Phase 4.3): standing within the clan.
	-- clanRole is derived from the average trust the clan holds in this
	-- person: "member" -> "elder" -> "leader". Leaders steward the clan's
	-- shared stockpile and make collective decisions.
	self.clanRole = "member"  -- "member" | "elder" | "leader"
	self.clanContributions = 0  -- total resources given to the clan
	self.clanDecisionCooldown = 0  -- ticks until the next collective decision
	-- Community Sovereignty (Phase 4.4): standing within the whole settlement.
	-- communityRole is derived from the average trust the community holds in
	-- this person across all relationships: "citizen" -> "steward". Stewards
	-- are entrusted with the settlement's shared stockpile and the power to
	-- set laws that shape how the community behaves.
	self.communityRole = "citizen"  -- "citizen" | "steward"
	self.communityDecisions = 0  -- total community welfare decisions made
	self.communityDecisionCooldown = 0  -- ticks until the next community decision
	self.communityLawCooldown = 0  -- ticks until the next law change
	-- Cascading Consequences (Phase 4.5): failing duties erodes the trust
	-- that grants authority. dutyFailures counts how many times this person
	-- neglected their charge; lostAuthority counts how many times a role was
	-- revoked as a result. lastDutyCheck throttles the periodic duty checks.
	self.dutyFailures = 0  -- total duty failures (neglect, hoarding, crime)
	self.lostAuthority = 0  -- total times a role was revoked
	self.lastDutyCheck = 0  -- tick of the last duty-failure check
	-- Trust Economy (Phase 5.1): trust as a spendable currency.
	-- trustSpent tracks total trust consumed through economy actions.
	-- trustEconomyCooldown throttles how often a player can spend trust.
	self.trustSpent = 0  -- total trust spent through the economy
	self.trustEconomyCooldown = 0  -- ticks until the next trust-spend action
	-- Delegation System (Phase 5.2): delegate tasks to NPCs based on trust.
	-- activeDelegations tracks tasks this person has delegated to others.
	-- delegationCooldown throttles how often a player can delegate.
	self.activeDelegations = {}  -- { targetName, taskType, startTick, duration }
	self.delegationCooldown = 0  -- ticks until the next delegation
	self.delegationsSent = 0  -- total delegations sent
	self.delegationSuccesses = 0  -- total successful delegations
	-- Trust Agreements (Phase 5.3): formal trust exchange and oaths.
	-- agreements are active oaths with other individuals. Breaking them
	-- causes trust collapse and the memory of betrayal persists.
	self.agreements = {}  -- { otherName, type, startTick, endTick, witnesses = {} }
	self.agreementCooldown = 0  -- ticks until the next agreement can be made
	self.agreementsMade = 0  -- total agreements made
	self.agreementsBroken = 0  -- total agreements broken
	-- Ashavan Progression (Phase 6): meta-progression via the Threefold Path.
	-- Good Thoughts, Good Words, Good Deeds each track progression points.
	-- Total determines Ashavan rank — growing capacity to uphold responsibility.
	self.progression = { thoughts = 0, words = 0, deeds = 0 }
	self.contemplationCooldown = 0  -- ticks until next contemplation
	self.teachCooldown = 0           -- ticks until next teaching
	self.mediateCooldown = 0        -- ticks until next mediation
	-- Systemic Harmony Index (Phase 7): personal contribution to world harmony.
	-- Positive = actions that raised the community's health; negative = actions
	-- that lowered it. Decays slowly so recent behavior matters more than ancient.
	-- Used by the reputation system: high contribution improves standing.
	self.harmonyContribution = 0  -- net harmony points contributed
	self.isChild = false  -- true if below CHILD_AGE_YEARS
	self.isElder = false  -- true if above ELDER_AGE_YEARS
	self.birthCooldown = 0  -- ticks until this person can have a child again
	-- NPC Communication System: personality and chat tracking.
	-- Each HeelKawnian has a unique personality trait that shapes their
	-- dialogue, decisions, and social behavior. chatCooldown throttles
	-- how often they initiate conversation. lastChatTarget prevents
	-- repeating the same conversation partner. promises tracks unfulfilled
	-- promises made to this person by players.
	self.personality = nil  -- assigned at creation from NPC_PERSONALITIES
	self.chatCooldown = 0  -- ticks until next chat attempt
	self.lastChatTarget = nil  -- name of last conversation partner
	self.promises = {}  -- { player, text, tick } unfulfilled promises
	self.chatHistory = {}  -- { tick, speaker, text } recent conversations (max 10)
	-- Dynamic Events: tracks event participation for narrative continuity
	self.eventMemory = {}  -- { tick, eventName } events this person participated in
	-- Individual Sovereignty (Phase 4.1): the inner psychological life.
	-- Stress is the internal cost of hardship; it can crack the mind into an
	-- Affliction or, in calm and Asha-aligned conduct, resolve into a Virtue.
	self.stress = 0  -- 0..100 internal pressure
	self.psychState = nil  -- { kind = "affliction"|"virtue", name, remainingTicks }
	self.psychHistory = {}  -- { tick, kind, name } past psychological states
	return self
end

function Person:adjustAlignment(tick, amount, reason)
	local prev = self.alignment
	self.alignment = math.clamp(self.alignment + amount, Config.ALIGNMENT_MIN, Config.ALIGNMENT_MAX)
	if self.alignment ~= prev then
		local sign = amount > 0 and "+" or ""
		self:addMemory(tick, string.format("Alignment %s%d (%s) -> %d", sign, amount, reason, self.alignment))
	end
end

function Person:adjustStress(tick, amount, reason)
	local prev = self.stress
	self.stress = math.clamp(self.stress + amount, 0, Config.PSYCH_STRESS_MAX)
 self.stressCauses=self.stressCauses or {}
 local key=tostring(reason or "unspecified"); if #key>64 then key=key:sub(1,64) end
 local count=0; for _ in pairs(self.stressCauses) do count+=1 end
 if not self.stressCauses[key] and count>=32 then key="other" end
 self.stressCauses[key]=(self.stressCauses[key] or 0)+(self.stress-prev)
	-- Log only when crossing a 10-point boundary to avoid memory spam
	if self.stress ~= prev and math.floor(self.stress / 10) ~= math.floor(prev / 10) then
		local sign = amount > 0 and "+" or ""
		self:addMemory(tick, string.format("Stress %s%d (%s) -> %d", sign, amount, reason, self.stress))
	end
end

-- One relationship map. Untagged name-only rows are historical, not evidence of identity.
function Person.relationshipKey(other)
 local id=type(other)=="table" and other.identityKey
 if type(id)=="string" and id~="" then return "@identity:"..id end
end
function Person.relationshipBound(key,row)
 return type(key)=="string" and type(row)=="table" and type(row.identityKey)=="string" and row.identityKey~="" and key=="@identity:"..row.identityKey
end
function Person.hasBoundRelationships(self)
 for k,r in pairs(self.relationships or {}) do if Person.relationshipBound(k,r) then return true end end
 return false
end
function Person.relationshipFor(self,other,create)
 local key=Person.relationshipKey(other)
 if not key or self==other or self.identityKey==other.identityKey then return nil end
 local rows=self.relationships
 if not rows then if not create then return nil end; rows={}; self.relationships=rows end
 local row=rows[key]
 if row then
  if not Person.relationshipBound(key,row) then return nil end -- namespace collision: preserve original, fail closed
  if create then row.lastName=other.displayName or other.name end
  return row
 end
 if not create then return nil end
 row={identityKey=other.identityKey,lastName=other.displayName or other.name,bond=0,kind="acquaintance",trust=Config.TRUST_START or 50}
 rows[key]=row
 return row
end

--- Trust System (Phase 4.2): interpersonal trust within a relationship.
--- Trust is per-relationship (0..100) and gates cooperation/hostility.
function Person:adjustTrust(tick, otherName, amount, reason)
	local rel = Person.relationshipFor(self,otherName,true)
	if not rel then return end
	otherName=otherName.displayName or otherName.name or otherName.identityKey
	local prev = rel.trust or Config.TRUST_START
	rel.trust = math.clamp((rel.trust or Config.TRUST_START) + amount, Config.TRUST_MIN, Config.TRUST_MAX)
	-- Preserve the latest witnessed reason, even within the same trust band.
    if rel.trust~=prev then rel.lastTrustTick=tick;rel.lastTrustReason=tostring(reason or "interaction"):sub(1,160);rel.lastTrustDelta=rel.trust-prev end
	-- Log only when crossing a 10-point boundary to avoid memory spam
	if math.floor(rel.trust / 10) ~= math.floor(prev / 10) then
		local sign = amount > 0 and "+" or ""
		self:addMemory(tick, string.format("Trust %s%d with %s (%s) -> %d", sign, amount, otherName, reason, rel.trust))
	end
end

--- Trust Economy (Phase 5.1): spend trust as currency.
--- Returns the effective cost after applying trust-based discounts/penalties.
function Person:getTrustSpendCost(otherName, baseCost)
	local rel = Person.relationshipFor(self,otherName)
	local trust = rel and rel.trust or Config.TRUST_START
	if trust < Config.TRUST_SPEND_REFUSE_THRESHOLD then return nil end -- refused
	local cost = baseCost
	if trust >= Config.TRUST_HIGH then
		cost = math.floor(cost * Config.TRUST_SPEND_HIGH_DISCOUNT)
	elseif trust < Config.TRUST_LOW then
		cost = math.ceil(cost * Config.TRUST_SPEND_LOW_PENALTY)
	end
	return math.max(1, cost)
end

--- Trust Economy (Phase 5.1): actually spend trust with another person.
--- Returns true if the transaction succeeded.
function Person:spendTrust(tick, otherName, amount, reason)
	local rel = Person.relationshipFor(self,otherName)
	if not rel then return false end
	local current = rel.trust or Config.TRUST_START
	if current < amount then return false end -- not enough trust
	rel.trust = math.clamp(current - amount, Config.TRUST_MIN, Config.TRUST_MAX)
	self.trustSpent = (self.trustSpent or 0) + amount
	otherName=otherName.displayName or otherName.name or otherName.identityKey
	self:addMemory(tick, string.format("Spent %d trust with %s (%s) -> %d remaining", amount, otherName, reason, rel.trust))
	return true
end

--- Delegation System (Phase 5.2): get the success chance for delegating
--- a task to another person, based on trust level.
function Person:getDelegationSuccessChance(otherName)
	local rel = Person.relationshipFor(self,otherName)
	local trust = rel and rel.trust or Config.TRUST_START
	if trust >= Config.DELEGATION_SUCCESS_TRUST then
		return Config.DELEGATION_SUCCESS_CHANCE
	elseif trust <= Config.DELEGATION_FAIL_TRUST then
		return 1.0 - Config.DELEGATION_FAIL_CHANCE
	else
		-- Linear interpolation between fail and success thresholds
		local t = (trust - Config.DELEGATION_FAIL_TRUST) / (Config.DELEGATION_SUCCESS_TRUST - Config.DELEGATION_FAIL_TRUST)
		return (1.0 - Config.DELEGATION_FAIL_CHANCE) + t * (Config.DELEGATION_SUCCESS_CHANCE - (1.0 - Config.DELEGATION_FAIL_CHANCE))
	end
end

--- Trust Agreements (Phase 5.3): check if this person has an active
--- agreement with another person of a given type.
function Person:hasAgreement(otherName, agreementType, currentTick)
	for _, ag in ipairs(self.agreements or {}) do
		if ag.otherName == otherName and (not agreementType or ag.type == agreementType) and currentTick and ag.endTick > currentTick then
			return ag
		end
	end
	return nil
end

--- NPC Communication System: add a conversation to chat history.
function Person:addChat(tick, speaker, text)
	table.insert(self.chatHistory, { tick = tick, speaker = speaker, text = text })
	if #self.chatHistory > 10 then table.remove(self.chatHistory, 1) end
end

--- NPC Communication System: record a promise made to this person.
function Person:addPromise(tick, playerName, text)
	table.insert(self.promises, { player = playerName, text = text, tick = tick })
	if #self.promises > 5 then table.remove(self.promises, 1) end
end

--- NPC Communication System: check and clear fulfilled promises.
--- Returns the number of promises cleared.
function Person:fulfillPromises(tick, playerName)
	local cleared = 0
	for i = #self.promises, 1, -1 do
		if self.promises[i].player == playerName then
			table.remove(self.promises, i)
			cleared += 1
		end
	end
	return cleared
end

--- Dynamic Events: record participation in a world event.
function Person:addEventMemory(tick, eventName)
	table.insert(self.eventMemory, { tick = tick, event = eventName })
	if #self.eventMemory > 10 then table.remove(self.eventMemory, 1) end
end

--- Ashavan Progression (Phase 6): add progression points to a Threefold Path.
--- Good Thoughts = wise decisions, Good Words = truth/communication,
--- Good Deeds = righteous actions/service.
function Person:addProgression(path, amount)
	if not self.progression then
		self.progression = { thoughts = 0, words = 0, deeds = 0 }
	end
	self.progression[path] = (self.progression[path] or 0) + amount
end

--- Ashavan Progression (Phase 6): get total progression across all paths.
function Person:getTotalProgression()
	if not self.progression then return 0 end
	local base = (self.progression.thoughts or 0) + (self.progression.words or 0) + (self.progression.deeds or 0)
	-- Phase 7: Harmony contribution modifies total progression.
	-- Positive contribution boosts recognition; negative reduces it.
	local harmonyBonus = (self.harmonyContribution or 0) * Config.HARMONY_CONTRIBUTION_PROGRESSION_MULT
	return math.max(0, base + harmonyBonus)
end

--- Ashavan Progression (Phase 6): get current Ashavan rank name.
function Person:getAshavanRank()
	local total = self:getTotalProgression()
	local rank = Config.ASHAVAN_RANKS[1].name
	for _, r in ipairs(Config.ASHAVAN_RANKS) do
		if total >= r.threshold then rank = r.name end
	end
	return rank
end

--- Ashavan Progression (Phase 6): get current Ashavan rank index (1-based).
function Person:getAshavanRankIndex()
	local total = self:getTotalProgression()
	local idx = 1
	for i, r in ipairs(Config.ASHAVAN_RANKS) do
		if total >= r.threshold then idx = i end
	end
	return idx
end

--- Systemic Harmony Index (Phase 7): adjust this person's contribution to
--- world harmony. Positive for raising actions, negative for lowering.
--- Decays slowly so recent behavior matters more than distant history.
function Person:adjustHarmonyContribution(amount)
	self.harmonyContribution = (self.harmonyContribution or 0) + amount
end

--- Systemic Harmony Index (Phase 7): decay contribution toward 0.
--- Called each tick so recent actions carry more weight than ancient ones.
function Person:decayHarmonyContribution()
	if not self.harmonyContribution then return end
	if self.harmonyContribution > 0 then
		self.harmonyContribution = math.max(0, self.harmonyContribution - Config.HARMONY_CONTRIBUTION_DECAY)
	elseif self.harmonyContribution < 0 then
		self.harmonyContribution = math.min(0, self.harmonyContribution + Config.HARMONY_CONTRIBUTION_DECAY)
	end
end

local heritageTraining=require(script.Parent.Inheritance)
function Person:gainSkill(skill, amount)
	-- People grow faster at their own trade.
	local prof = self.profession
	for _, p in ipairs(Config.PROFESSIONS) do
		if p.name == prof and p.skill == skill then
			amount = amount + 1
			break
		end
	end
	-- Children learn slower, elders learn slower
	if self.isChild then amount = math.floor(amount * 0.5) end
	if self.isElder then amount = math.floor(amount * 0.7) end
	self.skills[skill] = (self.skills[skill] or 0) + heritageTraining.train(self,skill,amount)
end

-- Advance age by one tick. Returns true if the person died of old age.
function Person:advanceAge(tick)
	self.ageTicks += 1
	if self.birthCooldown > 0 then self.birthCooldown -= 1 end
	local daysOld = math.floor(self.ageTicks / Config.TICKS_PER_DAY)
	local newAge = math.floor(daysOld / Config.DAYS_PER_YEAR)
	if newAge ~= self.ageYears then
		local oldAge = self.ageYears
		self.ageYears = newAge
		-- Update life stage flags
		self.isChild = self.ageYears < Config.CHILD_AGE_YEARS
		self.isElder = self.ageYears >= Config.ELDER_AGE_YEARS
		if oldAge < Config.CHILD_AGE_YEARS and newAge >= Config.CHILD_AGE_YEARS then
			self:addLifeEvent(tick, self:fullName() .. " came of age at " .. newAge)
		end
		if oldAge < Config.ELDER_AGE_YEARS and newAge >= Config.ELDER_AGE_YEARS then
			self:addLifeEvent(tick, self:fullName() .. " became an elder at " .. newAge)
		end
	end
	-- Old age death check
	if self.ageYears >= Config.MAX_AGE_YEARS then
		local extraYears = self.ageYears - Config.MAX_AGE_YEARS
		-- Retain the legacy ten-tick-day mortality distribution per calendar day.
        local legacyChance=math.clamp(Config.OLD_AGE_DEATH_CHANCE*(1+extraYears*0.1),0,1)
        local deathChance=1-(1-legacyChance)^(10/Config.TICKS_PER_DAY)
		if Person.Reason.random(Person.Reason.personOwner(self,"mortality")) < deathChance then
			return true  -- died of old age
		end
	end
	return false
end

-- Transitional saved metadata. Existing name-based references and RNG owners
-- stay unchanged until all ownership and relationship callers can migrate.
function Person:restoreIdentity(data)
 data=data or {}
 if type(data.identityKey)=="string" and data.identityKey~="" then self.identityKey=data.identityKey end
 if type(data.rngOwnerKey)=="string" and data.rngOwnerKey~="" then self.rngOwnerKey=data.rngOwnerKey end
 local epoch=data.controlEpoch
 if type(epoch)=="number" and epoch>=0 and epoch<9007199254740991 and epoch%1==0 then self.controlEpoch=epoch end
 if data.origin=="founder" or data.origin=="born" or data.origin=="arrival" or data.origin=="player" or data.origin=="legacy" then self.origin=data.origin end
 if type(data.displayName)=="string" and data.displayName~="" then self.displayName=data.displayName end
 local a=data.appearance
 if type(a)=="table" then
  local valid=true
  for _,k in ipairs({"r","g","b"}) do local v=a[k]; if type(v)~="number" or v~=v or v<0 or v>255 or v%1~=0 then valid=false end end
  if valid then self.appearance={r=a.r,g=a.g,b=a.b} end
 end
end
function Person:appearanceRGB()
 if not self.appearance then
  -- Deterministic migration for old saves; the unsaved original is unknowable.
  local h=0
  for i=1,#self.identityKey do h=(h*131+self.identityKey:byte(i))%2147483647 end
  self.appearance={r=60+h%196,g=60+math.floor(h/196)%196,b=60+math.floor(h/38416)%196}
 end
 return self.appearance.r,self.appearance.g,self.appearance.b
end

-- Cosmetic inheritance only: learned skills and personality remain independent.
function Person.inheritedAppearance(identity, first, second)
 local h=0
 for i=1,#identity do h=(h*131+identity:byte(i))%2147483647 end
 local result={}
 for i,k in ipairs({"r","g","b"}) do
  local a,b=first[k],second[k]
  local mix=0.35+(h%31)/100
  h=(h*131+i)%2147483647
  result[k]=math.clamp(math.floor(a*mix+b*(1-mix)+(h%17-8)+0.5),0,255)
 end
 return result
end

function Person:fullName()
	if self.surname then
		return self.name .. " " .. self.surname
	end
	return self.name
end

function Person:addMemory(tick, text)
	table.insert(self.memories, { tick = tick, text = text })
	if #self.memories > 20 then table.remove(self.memories, 1) end
end

function Person:addLifeEvent(tick, text)
	table.insert(self.life, { tick = tick, text = text })
end

-- Authoritative resource stacks; existing saved quantities are never discarded.
local stackLimits={rawhide=10,leather=10,dressedStone=10,sunlightBerries=10,lunarBerries=10,kit_wooden_step=5,kit_tall_wall=5,kit_tall_door=5,kit_tall_post=5,kit_tall_roof=5,tyarohan=10,tyarohanSeeds=20,tyarohanRemedy=5,kit_grand_floor=5,kit_grand_foundation=5,kit_grand_stone_foundation=5,kit_grand_wall=5,kit_grand_roof=5,kit_grand_door=5,kit_grand_post=5,kit_grand_beam=5,kit_door_wall=5,kit_wide_floor=5,kit_wide_foundation=5,kit_wide_stone_foundation=5,kit_full_wall=5,kit_wide_roof=5,kit_wooden_foundation=5,kit_stone_foundation=5,kit_wooden_floor=5,kit_wooden_post=5,kit_wooden_wall=5,kit_wooden_wall_upper=5,kit_wooden_beam=5,kit_roof_section=5,kit_roof_tile=5,kit_wooden_plank=5,kit_rope_binding=5,kit_workbench=5,kit_hearth=5,kit_bed=5,kit_garden_bed=5,kit_chest=5,kit_well=5,water=10,crystal=10,wood=10,stone=10,berries=10,food=10,treeSeeds=20,berrySeeds=20,earth=10,fiber=20,torch=5,tikiKit=5,brazierKit=3,minerPack=1,farmerPack=1,basicPack=1,hk_waterskin=3,hk_traveler_bedroll=2,hk_seed_satchel=3,hk_herbalist_mortar=2,hk_fishing_creel=3,hk_ironwood_hatchet=1,hk_miner_pick=1,hk_weaver_frame=1,hk_potter_wheel=1,hk_hearthsmith_forge=1,hk_merchant_balance=1,hk_accord_scroll=2,hk_frontier_compass=1,hk_chronicle_journal=1,hk_council_signet=1,hk_suryael_sunshard=1,hk_chandrael_moon_vessel=1,hk_amarith_witness_feather=1,hk_veil_wayfinder=1,hk_echo_memory_prism=1,hk_bedroll=2,hk_bread=4,hk_campfire=2,hk_clay_pot=4,hk_hand_cart=1,hk_harvest_basket=3,hk_heartwood_staff=1,hk_herb_bundle=4,hk_stone_axe=1,hk_stone_pickaxe=1,hk_sunmoon_lantern=3,hk_taur_coin=10,hk_water_bucket=3,hk_water_gourd=4,hk_amber_lantern=5,hk_oak_barrel=2,hk_trade_crate=2,hk_travel_chest=3}
function Person.isStackItem(item) return stackLimits[item]~=nil end
function Person:slotCapacity() return self.inventory.backpack and 14 or 6 end
function Person:stackLimit(item)
 local base=stackLimits[item]
 if not base then return nil end
 local kind=self.inventory.packKind
 if self.inventory.backpack and kind=="miner" and (item=="stone" or item=="earth") then return base*3 end
 if self.inventory.backpack and kind=="farmer" and (item=="berries" or item=="sunlightBerries" or item=="lunarBerries" or item=="food" or item=="berrySeeds" or item=="treeSeeds") then return base*3 end
 return base
end
function Person:slotsUsed()
 local used=#(self.inventory.tools or {})+#(self.inventory.rootballs or {})
 if self.inventory.delegatedCargo~=nil then used+=1 end
 for item in pairs(stackLimits) do used+=math.ceil(math.max(0,self.inventory[item] or 0)/self:stackLimit(item)) end
 if (self.inventory.torchFuel or 0)>0 then used+=1 end
 return used
end
function Person:freeFor(item)
 local limit=self:stackLimit(item); if not limit then return 0 end
 local quantity=math.max(0,self.inventory[item] or 0)
 local used=self:slotsUsed(); local capacity=self:slotCapacity()
 if used>capacity then return 0 end
 return math.max(0,(capacity-used)*limit + (math.ceil(quantity/limit)*limit-quantity))
end
function Person:addItem(item, amount)
 if type(amount)~="number" or amount<1 or amount>=math.huge or amount%1~=0 or not self:stackLimit(item) then return 0 end
 local current=self.inventory[item] or 0
 if type(current)~="number" or current<0 or current>=math.huge or current%1~=0 then return 0 end
 local accepted=math.max(0,math.min(amount,self:freeFor(item)))
 self.inventory[item]=(self.inventory[item] or 0)+accepted
 return accepted
end

-- Individual tools are durable inventory entries, not resource stacks.
function Person:fieldTool(kind, exact)
 local best,rank=nil,-1
 for _,t in ipairs(self.inventory.tools or {}) do
  local id=t.type
  local legacy=id=="stone" or id=="hafted"
  local expectedType,artifact=nil,nil
  if type(exact)=="string" then expectedType,artifact=exact:match("^([^|]+)|(.+)$") end
  local matches=(exact and ((artifact and t.id==artifact and id==expectedType) or (not artifact and id==exact))) or (not exact and (legacy or id=="wood"..kind or id=="stone"..kind))
  if (id=="stoneSpear")~=(kind=="Spear") then matches=false end
  if (kind=="Axe" or kind=="Sickle") and id~="wood"..kind and id~="stone"..kind then matches=false end
  if matches and (t.durability or 0)>0 then
   local r=(id=="hafted" and 4 or legacy and 2 or (id:sub(1,5)=="stone" and 3 or 1))
   r=r+math.min(0.9,(t.durability or 0)/1000)
   if r>rank then best,rank=t,r end
  end
 end
 return best
end
function Person:hasTool()
 return self:fieldTool("Pickaxe")
end

-- First Spark: compact experience, learned preferences and project provenance.
-- Only JSON-compatible records are stored; never store Roblox instances or other people.
function Person:sparkState()
    -- Restore compatibility: a detached/dot-style call or a legacy/partial person
    -- record can reach this with nil self or a non-table spark. The spark container is
    -- regenerable experience state, so lazily (re)initialize instead of aborting restore.
    if type(self)~="table" then return {} end
    if type(self.spark)~="table" then self.spark={places={},events={},projects={},ambitions={},experiments={},outcomes={},nextProject=1,leisure=0} end
    local s=self.spark
    s.ambitions=s.ambitions or {}
    s.places=s.places or {}
    s.events=s.events or {}
    s.projects=s.projects or {}
    s.experiments=s.experiments or {}
    s.outcomes=s.outcomes or {}
    return s
end
function Person:sparkEvent(tick,kind,data)
    local s=self:sparkState()
    local event={tick=tick,kind=kind,data=data}
    if Person.hostObservationScope and (kind=='projectMaterialReceipt' or kind=='physicalPaymentObserved' or kind=='physicalGeometryObserved' or kind=='physicalAccessObserved' or kind=='physicalBenchOutputObserved' or kind=='purposeFulfilled' or kind=='physicalBedRestObserved' or kind=='physicalMiningObserved' or kind=='physicalChestTransferObserved' or kind=='physicalCookingObserved' or kind=='physicalPileToolObserved' or kind=='physicalPersonToolObserved' or kind=='physicalPersonStackObserved' or kind=='physicalRepairObserved' or kind=='physicalEatingObserved' or kind=='physicalToolExhaustedObserved' or kind=='quarryObservation' or kind=='hearthFuelObserved' or kind=='hearthWarmthObserved' or kind=='hearthRestObserved' or kind=='buildDeadlineObserved') then
        local scope=Person.hostObservationScope()
        if scope then event.hostRun=scope.run;event.hostBranch=scope.branch end
    end
    table.insert(s.events,event)
    if #s.events>32 then table.remove(s.events,1) end
end
function Person:sparkObserve(tick,resource,name,x,y,z,amount,harvest)
    local s=self:sparkState()
    local key=resource..":"..name
    local old=s.places[key]
    if old and not harvest and old.amount==amount and tick-old.tick<20 then return end
    s.places[key]={resource=resource,name=name,x=x,y=y,z=z,tick=tick,amount=amount,visits=(old and old.visits or 0)+(harvest and 1 or 0)}
    local count=0; local oldest,age=nil,math.huge
    for k,v in pairs(s.places) do
        count=count+1
        if v.tick<age or (v.tick==age and (not oldest or k<oldest)) then oldest,age=k,v.tick end
    end
    if count>24 then s.places[oldest]=nil end
end
function Person:sparkKnown(resource,name,x,y,z)
    local r=self:sparkState().places[resource..":"..name]
    return r and (r.x-x)^2+(r.y-y)^2+(r.z-z)^2<=16 and r or nil
end
function Person:sparkProject(tick,kind,reason)
    local s=self:sparkState(); local old=s.projects[kind]
    if old and (old.status=="active" or old.status=="paused" or old.status=="blocked") then
        if old.status~="active" then
            old.resumptions=(old.resumptions or 0)+1
            if old.blocker then old.lastBlocker=old.blocker end
            if kind=="shelter" then
                if old.blocker and old.blocker.code=="missing_material" and (old.blocker.detail=="Missing material" or old.blocker.detail=="Missing material for planned component") then old.lastMaterialFailure={detail=old.blocker.detail,tick=old.blocker.tick,code=old.blocker.code} end
                old.lastAttemptDetail=old.detail; old.detail=nil
            end
            old.blocker=nil
        end
        old.status="active"; old.lastTick=tick; return old
    end
    if old then
        s.projectHistory=s.projectHistory or {}; table.insert(s.projectHistory,{id=old.id,kind=old.kind,status=old.status,started=old.started,lastTick=old.lastTick,detail=old.detail,steps=old.steps,site=old.site,materials=old.materials,components=old.components,purpose=old.purpose,imagination=old.imagination and {id=old.imagination.id,motivation=old.imagination.motivation,desiredArea=old.imagination.desiredArea,status=old.imagination.status,selected=old.imagination.selected,site=old.imagination.site,evidence=old.imagination.evidence,obstacle=old.imagination.obstacle} or nil})
        while #s.projectHistory>16 do table.remove(s.projectHistory,1) end
    end
    local q={id=s.nextProject,kind=kind,reason=reason,started=tick,lastTick=tick,status="active",steps=0,failures=0,materials={},components={},desiredOutcome=reason,interruptions=0,architecture={seed=(self.identityKey or kind)..":"..tostring(s.nextProject),purpose=reason,styleSeed=(#tostring(self.identityKey or kind)*17+s.nextProject)%3,roofStyle="pitched",wallStyle="mixed",windowStyle="mullioned",foundationStyle="stone_plinth",revision=0}}
    s.nextProject=s.nextProject+1; s.projects[kind]=q
    self:sparkEvent(tick,"projectStarted",{id=q.id,kind=kind,reason=reason})
    return q
end
function Person:sparkProjectStatus(tick,kind,status,reason)
    local q=self:sparkState().projects[kind]
    if not q or q.status=="completed" or q.status=="abandoned" then return end
    if q.status==status and q.detail==reason then return end
    if kind=="shelter" and status~="blocked" and q.blocker then
        q.lastBlocker=q.blocker
        if q.blocker.code=="missing_material" and (q.blocker.detail=="Missing material" or q.blocker.detail=="Missing material for planned component") then q.lastMaterialFailure={detail=q.blocker.detail,tick=q.blocker.tick,code=q.blocker.code} end
        q.blocker=nil
    end
    q.status=status; q.detail=reason; q.lastTick=tick
    if status=="blocked" then q.failures=q.failures+1; Person.Reason.recordBlock(q,tick,reason) elseif status=="paused" then q.interruptions=(q.interruptions or 0)+1; q.lastInterruption={tick=tick,detail=reason} end
    self:sparkEvent(tick,"projectStatus",{id=q.id,kind=kind,status=status,reason=reason})
end
function Person:sparkOutcome(tick,kind,success,detail)
    local s=self:sparkState(); local r=s.outcomes[kind] or {successes=0,failures=0}
    if success then r.successes=r.successes+1 else r.failures=r.failures+1 end
    r.lastTick=tick; s.outcomes[kind]=r
    local map={chop="craftsmanship",mine="craftsmanship",forage="agriculture",harvest="agriculture",plant="agriculture",gardenTend="agriculture",experiment="experimentation",knowledgeLearn="education",trade="commerce",social="relationships",gathering="community",construct="shelter",furnish="shelter"}
    local ambitionKind=map[kind]
    if ambitionKind then self:advanceUndertaking(ambitionKind,tick,success and "verified" or "deferred",{action=kind,success=success,detail=detail}) end
    self:sparkEvent(tick,"outcome",{action=kind,success=success,detail=detail})
end
function Person:ambition(kind,tick,reason,priority)
 local s=self:sparkState();local a=s.ambitions[kind]
 if not a then a={id=tostring(self.identityKey or self.name)..":"..kind..":"..tostring(s.nextProject),kind=kind,reason=reason or kind,priority=priority or .5,status="active",created=tick or 0,progress=0,interruptions=0,history={}};s.ambitions[kind]=a end
 if priority then a.priority=math.clamp(priority,0,1) end
 if reason then a.reason=reason end
 return a
end
function Person:reconsiderAmbition(kind,tick,status,reason)
 local a=self:ambition(kind,tick); if status then a.status=status end; a.lastTick=tick;a.history[#a.history+1]={tick=tick,status=a.status,reason=reason};while #a.history>12 do table.remove(a.history,1) end;return a
end
function Person:beginUndertaking(kind,tick,objective,stages)
 local a=self:ambition(kind,tick,objective);a.undertaking=a.undertaking or {id=a.id..":undertaking",state="conceived",objective=objective,stages=stages or {},stage=0,progress=0,prerequisites={},evidence={},participants={}}
 a.undertaking.state="selected";a.undertaking.selectedTick=tick;return a.undertaking
end
function Person:inviteUndertaking(kind,tick,recipient,role)
 local a=self:ambition(kind,tick);local u=a.undertaking or self:beginUndertaking(kind,tick,a.reason);u.participants=u.participants or {};local key=type(recipient)=="table" and recipient.identityKey or tostring(recipient);if type(key)~="string" or #key==0 then return nil end
 for _,p in ipairs(u.participants) do if p.identity==key then return p end end
 local row={identity=key,role=role or "contributor",status="invited",invitedTick=tick};u.participants[#u.participants+1]=row;return row
end
function Person:contributeUndertaking(kind,tick,amount,evidence)
 local a=self:ambition(kind,tick);local u=a.undertaking;if not u then return false end
 u.contributions=u.contributions or {};local row=u.contributions[self.identityKey] or {identity=self.identityKey,amount=0};row.amount=(row.amount or 0)+(tonumber(amount) or 0);row.lastTick=tick;row.evidence=evidence;u.contributions[self.identityKey]=row;return row
end
function Person:respondUndertaking(kind,tick,identity,accepted)
 local a=self:ambition(kind,tick);local u=a.undertaking;if not u then return false end
 for _,p in ipairs(u.participants or {}) do if p.identity==identity then p.status=accepted and "accepted" or "declined";p.respondedTick=tick;return true end end
 return false
end
function Person:advanceUndertaking(kind,tick,state,evidence)
 local a=self:ambition(kind,tick);local u=a.undertaking;if not u then return nil end
 local order={conceived=1,selected=2,validated=3,acquiring=4,working=5,verified=6,completed=7,failed=8,abandoned=8,deferred=8,modified=2};local prior=order[u.state] or 1;local next=order[state] or prior
 if next<prior and state~="modified" and state~="deferred" then return u end
 u.state=state;u.lastTick=tick;if evidence then u.evidence[#u.evidence+1]={tick=tick,state=state,evidence=evidence};while #u.evidence>24 do table.remove(u.evidence,1) end end
 if state=="verified" then u.progress=math.max(u.progress or 0,math.min(1,(u.progress or 0)+.1)) end
 if state=="completed" then u.progress=1;a.status="completed" end
 return u
end
function Person:architectureAmbition()
 local q=self:sparkState().projects.shelter
 if not q then q=self:sparkProject(0,"shelter","personal home") end
 q.architecture=q.architecture or {seed=(self.identityKey or "shelter"),purpose=q.reason,styleSeed=0,roofStyle="pitched",wallStyle="mixed",windowStyle="mullioned",foundationStyle="stone_plinth",revision=0}
 return q.architecture,q
end
function Person:reviseArchitecture(tick,changes)
 local a,q=self:architectureAmbition(); for k,v in pairs(changes or {}) do if type(v)=="string" and #v<=48 then a[k]=v end end; a.revision=(a.revision or 0)+1; q.lastTick=tick; return a
end
function Person:sparkPreference(kind)
 local r=self:sparkState().outcomes[kind]
    if not r then return 1 end
    return math.max(0.75,math.min(1.3,1+0.3*(r.successes-r.failures)/(r.successes+r.failures+3)))
end

-- F2 Block 2: PERSONAL KNOWLEDGE ARCHITECTURE.
-- Every HeelKawnian owns their knowledge. craftKnowledge maps a stable
-- technique id to a bounded personal record:
--   { id, acquiredTick, method, source, origin, familiarity, successes,
--     failures, lastApplied }
-- method: how THIS person came to know it — "founder" | "discovery" |
--   "observation" | "teaching" | "restored" | "legacy" (migrated old save).
-- source: the immediate source (teacher's or witnessed crafter's full name).
-- origin: the ORIGINAL discovery provenance where known —
--   { name = discoverer's full name, tick = discovery tick } — never invented.
-- Knowing a technique is understanding that it exists and how it is done;
-- it grants NO practical mastery. Skill still grows only through practice,
-- tracked here as successes/failures/familiarity when the technique is applied.
function Person:techniqueState()
    if not self.craftKnowledge or type(self.craftKnowledge)~="table" then self.craftKnowledge={} end
    return self.craftKnowledge
end
function Person:knowsTechnique(id)
    return self.craftKnowledge ~= nil and self.craftKnowledge[id] ~= nil
end
function Person:techniqueRecord(id)
    return self.craftKnowledge and self.craftKnowledge[id] or nil
end
function Person:learnTechnique(id, tick, method, source, origin)
    local k = self:techniqueState()
    local rec = k[id]
    if rec and type(rec)=="table" then return rec end -- already known; records never rewrite their own history
    rec = {
        id = id,
        acquiredTick = tick,
        method = method or "craft",
        source = source,
        origin = origin,
        familiarity = 0,
        successes = 0,
        failures = 0,
        lastApplied = nil,
    }
    k[id] = rec
    return rec
end
-- Applying a technique is practical experience: it records the outcome and
-- grows familiarity, but never touches skills (mastery is earned separately).
function Person:applyTechnique(id, tick, success)
    local rec = self:techniqueRecord(id)
    if not rec then return end
    if success then
        rec.successes = rec.successes + 1
        rec.familiarity = math.min(Config.CRAFT_FAMILIARITY_CAP, rec.familiarity + 1)
    else
        rec.failures = rec.failures + 1
        rec.familiarity = math.min(Config.CRAFT_FAMILIARITY_CAP, rec.familiarity + 0.5)
    end
    rec.lastApplied = tick
    rec.lastApplicationSucceeded = success == true
    if success then rec.lastSuccessfulTick = tick end
end
-- Founder heritage: the founding generation carries the basic survival
-- techniques. Nothing advanced is ever seeded — haftedTool must be discovered.
function Person:seedFounderTechniques(tick)
    for _, id in ipairs(Config.CRAFT_FOUNDER_TECHNIQUES) do
        self:learnTechnique(id, tick, "founder")
    end
end
-- Migrate legacy saves where craftKnowledge[id] was just the acquisition
-- tick (a number). Old records keep their real tick and method "legacy";
-- no teachers, discovery events or advanced knowledge are invented.
function Person:migrateCraftKnowledge()
    local k = self:techniqueState()
    for id, v in pairs(k) do
        if type(v) == "number" then
            k[id] = { id = id, acquiredTick = v, method = "legacy", source = nil, origin = nil,
                familiarity = 0, successes = 0, failures = 0, lastApplied = nil }
        elseif type(v) == "table" then
            -- Ensure every restored record carries the full field set.
            v.id = v.id or id
            v.acquiredTick = v.acquiredTick or 0
            v.method = v.method or "restored"
            v.familiarity = math.min(Config.CRAFT_FAMILIARITY_CAP, v.familiarity or 0)
            v.successes = v.successes or 0
            v.failures = v.failures or 0
        end
    end
end

-- The Artisan: bounded personal productive history, not a global unlock.
function Person:artisanState()
 local s=self:sparkState()
 s.artisan=s.artisan or {nextArtifact=1,practice={},known={},created=0}
 local a=s.artisan; a.nextArtifact=a.nextArtifact or 1; a.practice=a.practice or {}; a.known=a.known or {}; a.created=a.created or 0
 return a
end
function Person:artifactKey()
 local a=self:artisanState(); local key=type(self.identityKey)=="string" and self.identityKey~="" and self.identityKey or tostring(self.name)..":"..tostring(self.birthTick or 0); local id=key..":tool:"..a.nextArtifact
 a.nextArtifact+=1; return id
end
function Person:ensureArtifact(t,base)
 if not t.id then t.id=self:artifactKey(); t.legacy=true end
 t.maxDurability=t.maxDurability or math.max(base,t.durability or 0)
 t.uses=t.uses or 0; t.repairs=t.repairs or 0
 return t
end
function Person:newArtifact(kind,base,technique,cost,tick,original)
 local a=self:artisanState(); local prior=a.practice[technique] or 0
 -- Only actual previous toolmaking counts toward mastery; mining alone cannot create it.
 local quality=1+math.min(0.25,prior*0.02+math.min(0.06,prior*0.005,(self.skills.tooling or 0)*0.001))
 local max=math.floor(base*quality+0.5)
 local t
 if original then
  t=self:ensureArtifact(original,original.type:sub(1,4)=="wood" and 45 or base)
  t.lastModification={actor=self.name,actorKey=self.identityKey or tostring(self.name)..":"..tostring(self.birthTick or 0),tick=tick,from=t.type,to=kind,technique=technique,materials=table.clone(cost),previousMax=t.maxDurability}
  t.type=kind; t.quality=quality; t.maxDurability=max; t.durability=max
 else
  t={id=self:artifactKey(),type=kind,creator=self.name,creatorKey=self.identityKey or tostring(self.name)..":"..tostring(self.birthTick or 0),created=tick,technique=technique,materials=table.clone(cost),initialQuality=quality,quality=quality,initialMax=max,maxDurability=max,durability=max,uses=0,repairs=0}
  a.created+=1
 end
 a.practice[technique]=math.min(10000,prior+1); a.lastCraft=tick
 return t
end
-- Preserve distinct demonstrated techniques, even if the same maker later
-- produces a different tool. Legacy single-technique records remain readable.
function Person:artisanEvidence(key,technique)
 local a=self.spark and self.spark.artisan; local r=a and a.known and a.known[key]
 if not r then return nil end
 return (r.techniques and r.techniques[technique]) or (r.technique==technique and r or nil)
end
function Person:recognizeArtisan(key,name,technique,tick,method)
 if type(key)~="string" or type(technique)~="string" or key==self.identityKey or key==tostring(self.name)..":"..tostring(self.birthTick or 0) then return end
 local a=self:artisanState(); local old=a.known[key]
 local evidence=old and old.techniques or {}
 if old and old.technique and not evidence[old.technique] then
  evidence[old.technique]={tick=old.tick,method=old.method,encounters=old.encounters or 1}
 end
 local prior=evidence[technique]
 -- Preserve actual settlement evidence when a later observation refreshes expertise.
 local current=prior and table.clone(prior) or {}
 current.tick=tick; current.method=method; current.encounters=math.min(100,(prior and prior.encounters or 0)+1)
 evidence[technique]=current
 local count,oldTechnique,oldTick=0,nil,math.huge
 for k,v in pairs(evidence) do
  count+=1
  if k~=technique and (v.tick<oldTick or (v.tick==oldTick and (not oldTechnique or k<oldTechnique))) then oldTechnique,oldTick=k,v.tick end
 end
 if count>16 and oldTechnique then evidence[oldTechnique]=nil end
 a.known[key]={name=name,technique=technique,tick=tick,method=method,encounters=math.min(100,(old and old.encounters or 0)+1),techniques=evidence}
 local n,oldest,when=0,nil,math.huge
 for k,v in pairs(a.known) do n+=1; if v.tick<when or (v.tick==when and (not oldest or k<oldest)) then oldest,when=k,v.tick end end
 if n>12 then a.known[oldest]=nil end
end

-- Personal, technique-specific memory of completed commissions. A failed
-- request, quote, or mere observation does not establish a delivery record.
function Person:rememberArtisanFulfillment(key,name,technique,tick,payment,artifactId,agreement)
 local evidence=self:artisanEvidence(key,technique)
 if not evidence or not (self:artisanState().known[key].techniques or {})[technique] then
  self:recognizeArtisan(key,name,technique,tick,"completed commission")
  evidence=self:artisanEvidence(key,technique)
 end
 if not evidence or evidence.lastAgreement==agreement then return end
 evidence.fulfilled=math.min(100,(evidence.fulfilled or 0)+1)
 evidence.lastFulfilled=tick; evidence.lastPayment=payment; evidence.lastArtifact=artifactId; evidence.lastAgreement=agreement
end

-- F4.2.0: bounded reasoning primitives shared by Spark and the simulation.
-- No engine objects, clock, or ambient random state in this section.
Person.Reason = {}
do
 local R=Person.Reason
 local MOD=2147483647
 local function hashText(s,h)
  h=h or 1
  for i=1,#s do h=(h*131+s:byte(i))%MOD end
  return h
 end
 function R.newRandom(seed) return {seed=math.floor(seed)%MOD,streams={},eventHash=1,eventCount=0} end
 R.randomState=R.newRandom(Config.WORLD_SEED or 4401)
 function R.draw(state,owner,a,b)
  local n=state.streams[owner] or (hashText(owner,state.seed)%(MOD-1)+1)
  n=(n*16807)%MOD; state.streams[owner]=n
  local f=(n-1)/(MOD-1)
  if a==nil then return f end
  if b==nil then b=a; a=1 end
  a=math.ceil(a); b=math.floor(b); assert(b>=a,"Invalid random interval")
  return a+math.floor(f*(b-a+1))
 end
 function R.random(owner,a,b) return R.draw(R.randomState,owner,a,b) end
 function R.personOwner(p,domain) return domain..":"..(p.rngOwnerKey or (tostring(p.name)..":"..tostring(p.birthTick or 0))) end
 function R.sortedKeys(t)
  local keys={}; for k in pairs(t or {}) do if type(k)=="string" or type(k)=="number" then keys[#keys+1]=k end end
  table.sort(keys,function(a,b) if type(a)==type(b) then return a<b end; return type(a)<type(b) end); return keys
 end
 function R.hash(value,start)
  local h=start or 1; local seen={}
  local function add(s) h=hashText(s,h) end
  local function visit(v,depth)
   local k=type(v)
   if k=="number" then add("n"..string.format("%.17g",v)..";")
   elseif k=="string" then add("s"..#v..":"..v)
   elseif k=="boolean" then add(v and "t;" or "f;")
   elseif k=="table" and depth<24 and not seen[v] then
    seen[v]=true; add("{"); for _,key in ipairs(R.sortedKeys(v)) do visit(key,depth+1); visit(v[key],depth+1) end; add("}"); seen[v]=nil
   else add("?;") end
  end
  visit(value,0); return h
 end
 function R.event(state,event)
  local clean={}; for k,v in pairs(event) do if type(k)=="string" then if type(v)=="number" and v==v and math.abs(v)<math.huge then clean[k]=v elseif type(v)=="boolean" then clean[k]=v elseif type(v)=="string" then clean[k]=v:sub(1,240) end end end; event=clean
  state.eventHash=R.hash(event,state.eventHash or 1); state.eventCount=(state.eventCount or 0)+1
  state.recentEvents=state.recentEvents or {}; state.recentEvents[#state.recentEvents+1]={index=state.eventCount,event=event,hash=state.eventHash}
  if #state.recentEvents>48 then table.remove(state.recentEvents,1) end
 end
 function R.state(p)
  local s=p:sparkState(); s.reasoning=s.reasoning or {supplies={},rest={misses=0},reviews={}}
  s.reasoning.supplies=s.reasoning.supplies or {}; s.reasoning.rest=s.reasoning.rest or {misses=0}; s.reasoning.reviews=s.reasoning.reviews or {}; return s.reasoning
 end
 function R.observeSupply(p,id,tick,pool,pos)
  local state=R.state(p); local old=state.supplies[id]; local quantities={wood=pool.wood or 0,stone=pool.stone or 0,food=pool.food or 0}
  local changed=not old or old.quantities.wood~=quantities.wood or old.quantities.stone~=quantities.stone or old.quantities.food~=quantities.food
  state.supplies[id]={quantities=quantities,location=pos,tick=tick,source="local visit",confidence=1,access="settlement"}
  if changed then p:sparkEvent(tick,"supplyObservation",{id=id,quantities=quantities}) end
  return quantities
 end
 function R.supply(p,id) local b=R.state(p).supplies[id]; return b and b.quantities or {},b end
 function R.materialSignature(p,id)
  local q=R.supply(p,id); local inv=p.inventory or {}; local fields={}
  for _,k in ipairs({"wood","stone","fiber","earth","treeSeeds","berrySeeds"}) do fields[#fields+1]=tostring(inv[k] or 0)..":"..tostring(q[k] or 0) end
  return table.concat(fields,"|")
 end
 function R.blocker(reason)
  local r=string.lower(tostring(reason or "")); local code="unclassified"
  local patterns={{"technical_capacity","capacity reached"},{"technical_capacity","component limit"},{"missing_material","missing accessible "},{"missing_material","insufficient resources"},{"missing_material","unaffordable"},{"missing_material","material"},{"missing_material","need wood"},{"unknown_technique","technique"},{"worn_tool","worn out"},{"missing_tool","tool"},{"occupied_facility","occupied"},{"ownership","ownership"},{"structural_conflict","overlap"},{"structural_conflict","support"},{"unsuitable_terrain","terrain"},{"unsuitable_terrain","dry, flat"},{"unreachable","cannot reach"},{"unreachable","unreachable"},{"unreachable","obstruct"},{"missing_collaborator","teacher"},{"personal_interruption","survival"},{"personal_interruption","interrupt"},{"personal_interruption","selected"},{"timeout","timeout"}}
  for _,v in ipairs(patterns) do if r:find(v[2],1,true) then code=v[1]; break end end
  return code
 end
 function R.recordBlock(q,tick,reason)
  local code=R.blocker(reason); q.blocker={code=code,detail=reason,tick=tick,reviewAfter=tick+60}; return q.blocker
 end
 -- Finite, transient usage claims. They never confer property rights.
 function R.available(claims,id,owner,tick)
  local c=claims[id]; return not c or c.untilTick<=tick or c.owner==owner
 end
 function R.claim(claims,id,owner,tick,duration)
  if not R.available(claims,id,owner,tick) then return false end
  claims[id]={owner=owner,untilTick=tick+duration}; return true
 end
 function R.release(claims,id,owner) if claims[id] and claims[id].owner==owner then claims[id]=nil end end
 function R.restObservation(p,tick,available,busy,unfinished)
  local r=R.state(p).rest; r.last={tick=tick,available=available,busy=busy,unfinished=unfinished,energy=p.needs.energy}
  if available>0 or p.needs.energy>=0.65 then r.misses=0
  elseif busy>0 and p.needs.energy<0.5 and tick-(r.lastMiss or -999)>=20 then r.misses=math.min(8,(r.misses or 0)+1); r.lastMiss=tick end
  return (r.misses or 0)>=3 and available==0 and busy>0 and unfinished==0
 end
end

-- F4.2.1: pure symbolic sandbox. Inputs are observations, never live objects.
-- Acquisition, preparation and building project separate hypothetical states.
function Person.Reason.imagine(spec,belief,desired)
 local resources,missing={},{}
 local acquired,spent=0,0
 for _,k in ipairs(Person.Reason.sortedKeys(spec.cost or {})) do
  local n=spec.cost[k]; local carried=(belief.carried or {})[k] or 0
  local remembered=(belief.supplies or {})[k] or 0
  local have=carried+remembered
  resources[k]=have; missing[k]=math.max(0,n-have)
  acquired+=missing[k]; resources[k]+=missing[k]; resources[k]-=n; spent+=n
 end
 local area=spec.area or 0
 local benefit=math.min(area,desired)/math.max(1,desired)
 local excess=math.max(0,area-desired)/math.max(1,desired)
 local transport=0
 for k,n in pairs(missing) do transport+=n*((belief.distance or {})[k] or 40)/40 end
 local labor=(spec.pieces or 0)+(spec.cuts or 0)+(spec.fills or 0)
 local score=benefit*4-excess*0.35-spent/180-labor/100-transport/150
 return {kind=spec.kind,site=spec.site,area=area,cost=spec.cost,missing=missing,remaining=resources,pieces=spec.pieces,feasibility=spec.valid and (acquired>0 and "conditional_supply" or "observed_geometry") or "rejected",score=score,estimatedAcquisition=acquired,estimatedLabor=labor,reason=spec.reason}
end
function Person.Reason.chooseApproach(rows)
 local best
 for _,r in ipairs(rows) do if r.feasibility~="rejected" and (not best or r.score>best.score) then best=r end end
 return best
end
-- Persistent JSON-compatible outcome embedded in Spark, not a parallel scheduler.
function Person.Reason.habitationOutcome(q,tick,desired)
 if not q.imagination then q.imagination={version=1,id=tostring(q.id)..":habitation",formed=tick,motivation=q.reason,desiredArea=desired,alternatives={},status="imagined",progress={components=0,earthOperations=0},dependencies={survey={status="pending"},materials={status="pending"},terrain={status="pending"},structure={status="pending"},realization={status="pending"}}} end
 return q.imagination
end
function Person.Reason.evidence(o,kind,tick,data)
 local node=o.dependencies[kind]; if not node then return end
 node.status="observed"; node.tick=tick; node.evidence=data
end
function Person.Reason.dependencySignature(p,id)
 local parts={Person.Reason.materialSignature(p,id)}
 for _,t in ipairs(p.inventory.tools or {}) do parts[#parts+1]=tostring(t.id or t.type)..":"..tostring(t.durability or 0) end
 for _,k in ipairs(Person.Reason.sortedKeys(p.craftKnowledge or {})) do parts[#parts+1]="knowledge:"..k end
 return table.concat(parts,"|")
end
-- F4.2.2 bounded experiential memory, stored inside existing Spark.Reason.
function Person.Reason.experience(p)
 local r=Person.Reason.state(p)
 r.experience=r.experience or {version=1,anchors={},expectations={},metrics={},recent={}}
 local e=r.experience; e.anchors=e.anchors or {}; e.expectations=e.expectations or {}; e.metrics=e.metrics or {}; e.recent=e.recent or {}; return e
end
function Person.Reason.experienceCount(p,key,n)
 local m=Person.Reason.experience(p).metrics; m[key]=(m[key] or 0)+(n or 1)
end
function Person.Reason.experienceEvent(p,tick,kind,data)
 local e=Person.Reason.experience(p); e.recent[#e.recent+1]={tick=tick,kind=kind,data=data}; if #e.recent>12 then table.remove(e.recent,1) end
end
function Person.Reason.rememberAnchor(p,key,record,tick)
 local e=Person.Reason.experience(p); local old=e.anchors[key] or {}
 for k,v in pairs(record) do old[k]=v end; old.remembered=tick; e.anchors[key]=old
 local count=0; local oldest,at=nil,math.huge
 for k,v in pairs(e.anchors) do count=count+1; if k~="home" and (v.remembered<at or (v.remembered==at and (not oldest or k<oldest))) then oldest,at=k,v.remembered end end
 if count>12 and oldest then e.anchors[oldest]=nil end
 return old
end
function Person.Reason.experienceSample(p,tick,context,before,after,duration,place)
 if duration<8 then return false end
 local e=Person.Reason.experience(p); local row=e.expectations[context] or {samples=0,stressSamples=0,energySamples=0,warmthSamples=0,foodSamples=0}
 row.samples=row.samples+1; row.last=tick; row.duration=duration
 for _,k in ipairs({"stress","energy","warmth","food"}) do
  local a,b=before[k],after[k]; local maximum=k=="stress" and 100 or 1
  -- Exclude clipped intervals: zero change at saturation is not evidence of safety.
  if a and b and not (a<=maximum*0.005 and b<=maximum*0.005) and not (a>=maximum*0.995 and b>=maximum*0.995) then
   local n=k.."Samples"; local v=(b-a)/duration; row[n]=(row[n] or 0)+1
   row[k]=row[k] and (row[k]*0.75+v*0.25) or v
  end
 end
 row.confidence=math.min(0.9,row.samples/(row.samples+4)); e.expectations[context]=row
 Person.Reason.experienceCount(p,"samples")
 if place and e.anchors[place] then
  local anchor=e.anchors[place]; anchor.samples=(anchor.samples or 0)+1
  local effect=(after.energy-before.energy)*2+(after.warmth-before.warmth)*2+(before.stress-after.stress)/25
  anchor.preference=math.clamp((anchor.preference or 0)*0.85+math.clamp(effect,-1,1)*0.15,-1,1); anchor.lastExperience=tick
 end
 Person.Reason.experienceEvent(p,tick,"observedConsequences",{context=context,duration=duration,place=place,stress=after.stress-before.stress,energy=after.energy-before.energy,warmth=after.warmth-before.warmth})
 return true
end
function Person.Reason.facilityOutcome(p,key,tick,kind,energyGain)
 local e=Person.Reason.experience(p); local a=e.anchors[key]; if not a then return end
 a.uses=(a.uses or 0)+1; a.lastExperience=tick
 local effect=kind=="bed" and math.clamp((energyGain or 0)*3,0,1) or 0.35
 a.preference=math.clamp((a.preference or 0)*0.85+effect*0.15,-1,1)
 Person.Reason.experienceCount(p,"successfulFacilityUses")
 Person.Reason.experienceEvent(p,tick,"facilityOutcome",{place=key,kind=kind,energyGain=energyGain})
end
-- F4.2.2-R1: individual disposition toward weather risk, derived only from existing traits
-- (no new random draws, so seeded streams are unchanged). Positive = more willing to keep working.
function Person.Reason.riskLean(p)
 local t=p.traits; if not t then return 0 end
 return math.clamp(((t.ambition or 0.5)-0.5)*0.4+((t.industriousness or 0.55)-0.55)*0.4+((t.curiosity or 0.6)-0.6)*0.15,-0.2,0.3)
end
-- Distance changes travel cost; it never erases remembered refuge. Returns best,score,adjustment,info.
function Person.Reason.refugeChoice(p,weather,position,tick,learned,speed)
 local e=Person.Reason.experience(p); local needs=p.needs
 local info={known=0,available=0,unavailable=0,rejected=0}
 if weather~="storm" and weather~="rain" or needs.hunger<0.35 then return nil,nil,0,info end
 local base=(weather=="storm" and 0.84 or 0.26)+(1-needs.warmth)*0.5+(p.stress or 0)/350
 local adjustment=0
 if learned~=false then
  local outside=e.expectations[weather..":exposed"]; local inside=e.expectations[weather..":covered"]
  if outside then
   local stress=(outside.stress or 0)-(inside and inside.stress or 0)
   local warmth=(inside and inside.warmth or 0)-(outside.warmth or 0)
   local sn=outside.stressSamples or 0; local wn=outside.warmthSamples or 0
   if inside then sn=math.min(sn,inside.stressSamples or 0); wn=math.min(wn,inside.warmthSamples or 0) end
   adjustment=math.clamp(stress*0.32*math.min(0.9,sn/(sn+4))+warmth*20*math.min(0.9,wn/(wn+4)),-0.22,0.55)
  end
 end
 local walk=math.max(4,speed or 12)
 local best,bestScore
 for _,key in ipairs(Person.Reason.sortedKeys(e.anchors)) do
  local a=e.anchors[key]
  if a.functionKind=="refuge" then
   info.known+=1
   if (a.retryAfter or 0)>tick or a.access=="denied" then info.unavailable+=1
   else
    info.available+=1
    local dx,dz=a.x-position.X,a.z-position.Z; local d=math.sqrt(dx*dx+dz*dz)
    local preference=0; if learned~=false then preference=(a.preference or 0)*0.24*math.max(0.15,1-(tick-(a.lastExperience or tick))/2400) end
    local travel=0.6*(1-math.exp(-(d/walk)/30))
    local score=base+adjustment+preference-travel-math.min(0.35,(a.failures or 0)*0.1)
    if score>0.65 and (needs.energy>=0.18 or d<=12) then if not bestScore or score>bestScore then best,bestScore=key,score end else info.rejected+=1 end
   end
  end
 end
 return best,bestScore,adjustment,info
end

-- Acute illness resistance, distinct from historical calendar age.
function Person.Reason.canBeInfected(p,tick)
 return p.alive~=false and tick>=(p:sparkState().illnessResistanceUntil or 0)
end
function Person.Reason.afterIllness(p,tick,duration)
 p:sparkState().illnessResistanceUntil=tick+math.max(1,duration or 1)
end
function Person.Reason.newIllness(tick,duration,harm)
 duration=math.max(1,math.floor(duration))
 return {endTick=tick+duration,duration=duration,lastDamageTick=tick,remainingHarm=math.max(0,harm)}
end
function Person.Reason.illnessDamage(e,tick,defaultDuration,defaultHarm)
 -- Legacy save migration: only the remaining interval is charged.
 local duration=math.max(1,e.duration or defaultDuration)
 if not e.lastDamageTick then e.lastDamageTick=tick-1; e.remainingHarm=math.max(0,defaultHarm*(e.endTick-tick+1)/duration) end
 local remainingTicks=math.max(0,e.endTick-e.lastDamageTick)
 local elapsed=math.max(0,math.min(tick-e.lastDamageTick,remainingTicks))
 local damage=remainingTicks>0 and (e.remainingHarm or 0)*elapsed/remainingTicks or 0
 e.lastDamageTick=e.lastDamageTick+elapsed; e.remainingHarm=math.max(0,(e.remainingHarm or 0)-damage)
 return damage,tick>=e.endTick
end
-- Reduce both duration and future harm, without increasing the per-tick damage rate.
function Person.Reason.tyarohanRelief(e,tick)
 if not e or not e.remainingHarm or not e.lastDamageTick then return 0 end
 local remaining=e.endTick-e.lastDamageTick
 if remaining<=0 or tick>=e.endTick then return 0 end
 local before=e.remainingHarm
 local shorten=remaining>2 and e.endTick>tick+1 and 1 or 0
 e.endTick-=shorten
 e.remainingHarm=before*(remaining-shorten)/remaining*.8
 return before-e.remainingHarm
end
function Person.Reason.exposureWithin(a,b,range)
 if not a or not b then return false end
 return (a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2<=range*range
end
-- HK-GPT-THQ-023. Insert before the final return Person in Person.lua.
-- This block also runs standalone in a test chunk preceded by local Person = {}.
do
 local function integer(n) return type(n)=='number' and n>=0 and n<9007199254740991 and n%1==0 end
 local function str(s) return type(s)=='string' and #s>0 and #s<=256 end
 local function copy(v,seen,depth)
  depth=depth or 0; assert(depth<=80,'projection too deep')
  local t=type(v)
  if t=='nil' or t=='boolean' or t=='string' then return v end
  if t=='number' then assert(v==v and math.abs(v)<math.huge,'nonfinite'); return v end
  assert(t=='table' and getmetatable(v)==nil,'not plain data')
  seen=seen or {}; assert(not seen[v],'cyclic projection'); seen[v]=true
  local out={}
  for k,x in pairs(v) do assert(type(k)=='string' or (integer(k) and k>=1),'bad key'); out[k]=copy(x,seen,depth+1) end
  seen[v]=nil; return out
 end
 local function equal(a,b)
  if type(a)~=type(b) then return false end
  if type(a)~='table' then return a==b end
  for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
  for k in pairs(b) do if a[k]==nil then return false end end
  return true
 end
 local function sorted(t)
  local keys={}; for k in pairs(t or {}) do keys[#keys+1]=k end
  table.sort(keys,function(a,b) if type(a)==type(b) then return a<b end return type(a)<type(b) end); return keys
 end
 local I={}; Person.Identity=I
 local function bucket(index,key,id)
  if not str(key) then return end
  index[key]=index[key] or {}; index[key][#index[key]+1]=id
 end
 function I.resolve(reg,kind,key)
  local map=reg.aliases[kind]; if not map or not str(key) then return nil,'invalid' end
  local a=map[key]; if not a then return nil,'missing' end
  if #a~=1 then return nil,'ambiguous' end
  return a[1],'resolved'
 end
 local function build(snapshot)
  local reg={version=1,people={},aliases={name={},fullName={},composite={},identity={},rng={},id={}},references={},issues={}}
  local function issue(code,where) reg.issues[#reg.issues+1]={code=code,where=where} end
  local function register(p,where,dead)
   assert(str(p.name) and integer(p.birthTick or 0),'invalid legacy person '..where)
   local composite=p.name..':'..tostring(p.birthTick or 0)
   local legacy=p.identityKey or composite; local rng=p.rngOwnerKey or composite
   assert(str(legacy) and str(rng),'invalid identity metadata')
   -- Injective over immutable legacy composite; no hash or allocator needed for A3.
   local id='person:'..composite
   assert(str(id),'canonical ID too long')
   assert(not p.personId or p.personId==id,'unexpected canonical id')
   assert(not reg.people[id],'duplicate composite: '..composite)
   assert(not reg.aliases.identity[legacy],'duplicate identityKey: '..legacy)
   assert(not reg.aliases.rng[rng],'duplicate rngOwnerKey: '..rng)
   reg.people[id]={id=id,name=p.name,birthTick=p.birthTick or 0,legacyIdentityKey=legacy,rngOwnerKey=rng,alive=not dead and p.alive~=false,source=where}
   bucket(reg.aliases.name,p.name,id); bucket(reg.aliases.fullName,p.surname and (p.name..' '..p.surname) or p.name,id)
   bucket(reg.aliases.composite,composite,id); bucket(reg.aliases.identity,legacy,id); bucket(reg.aliases.rng,rng,id); bucket(reg.aliases.id,id,id)
  end
  local function population(list,path,dead)
   local count=0; for k in pairs(list) do assert(integer(k) and k>=1,'invalid population index'); count=count+1 end
   for i=1,count do assert(type(list[i])=='table','sparse population'); register(list[i],path..'/'..i,dead) end
  end
  population(snapshot.people,'people',false); population(snapshot.tombstones or {},'tombstones',true)
  for name,ids in pairs(reg.aliases.name) do if #ids>1 then issue('legacy_name_collision',name) end end
  local function ref(path,kind,key,authority)
   if key==nil then return end
   local id,status=I.resolve(reg,kind,key)
   local r={path=path,kind=kind,legacy=key,id=id,status=status,authority=authority==true}
   reg.references[#reg.references+1]=r
   if not id and authority then issue(status,path) end
  end
  local function fields(row,path,kind,keys,authority)
   for _,k in ipairs(keys) do ref(path..'/'..k,kind,row[k],authority) end
  end
  local function rows(list,path,fn)
   for _,k in ipairs(sorted(list)) do fn(list[k],path..'/'..tostring(k)) end
  end
  local function artifact(a,path)
   if type(a)~='table' then return end
   if a.creatorKey then ref(path..'/creatorKey','composite',a.creatorKey,false) else ref(path..'/creator','name',a.creator,false) end
   fields(a.lastTransfer or {},path..'/lastTransfer','composite',{'from','to'},false)
   fields(a.lastModification or {},path..'/lastModification','name',{'actor'},false)
  end
  for i,p in ipairs(snapshot.people or {}) do
   local path='people/'..i
   ref(path..'/partnerName','name',p.partnerName,true)
   for _,field in ipairs({'parents','childrenNames'}) do rows(p[field],path..'/'..field,function(v,q) ref(q,'name',v,true) end) end
   for _,k in ipairs(sorted(p.relationships)) do
    local row=p.relationships[k]
    if Person.relationshipBound(k,row) then ref(path..'/relationships/'..k,'identity',row.identityKey,true)
    else ref(path..'/relationships/'..k,'name',k,false) end -- unresolved historical label, not authority
   end
   rows((p.inventory or {}).tools,path..'/inventory/tools',artifact)
   rows((p.inventory or {}).rootballs,path..'/inventory/rootballs',function(r,q) ref(q..'/originCreator','name',r.originCreator,false) end)
   rows(p.craftKnowledge,path..'/craftKnowledge',function(r,q) if type(r)=='table' then ref(q..'/sourceKey','composite',r.sourceKey,false) end end)
   local a=(p.spark or {}).artisan or {}
   fields(a.order or {},path..'/spark/artisan/order','composite',{'requester'},true)
   fields(a.request or {},path..'/spark/artisan/request','composite',{'provider'},true)
   for _,k in ipairs(sorted(a.known)) do ref(path..'/spark/artisan/known/'..k,'composite',k,false) end
   local study=(p.spark or {}).study or {}; fields(study.intent or {},path..'/spark/study/intent','composite',{'teacher'},true)
   rows(study.witnesses,path..'/spark/study/witnesses',function(r,q) ref(q..'/teacher','composite',r.teacher,false) end)
  end
  rows((snapshot.construction or {}).components,'construction/components',function(r,p) ref(p..'/creator','name',r.creator,true); ref(p..'/payment/payer','identity',(r.payment or {}).payer,true); ref(p..'/upgradePayment/payer','identity',(r.upgradePayment or {}).payer,true) end)
  for _,k in ipairs(sorted(snapshot.diseases)) do ref('diseases/'..k,'name',k,true) end
  rows(snapshot.clans,'clans',function(r,p)
   ref(p..'/founder','fullName',r.founder,false)
   rows(r.members,p..'/members',function(v,q) ref(q,'name',v,true) end)
  end)
  rows(snapshot.settlements,'settlements',function(r,p)
   rows(r.members,p..'/members',function(v,q) ref(q,'name',v,true) end)
   rows(r.buildings,p..'/buildings',function(b,q) ref(q..'/owner','name',b.owner,true) end)
  end)
  local land=snapshot.landWorks or {}; local surv=land.survival or {}
  for _,k in ipairs({'forest','crops','fills','edits'}) do rows(land[k],'landWorks/'..k,function(r,p) ref(p..'/creator','name',r.creator,true) end) end
  for _,k in ipairs({'lights','piles'}) do rows(surv[k],'landWorks/survival/'..k,function(r,p) ref(p..'/creator','name',r.creator,true); artifact(r.artifact,p..'/artifact') end) end
  rows(surv.gardens,'landWorks/survival/gardens',function(r,p) ref(p..'/owner','name',r.owner,true) end)
  rows(surv.chests,'landWorks/survival/chests',function(c,p)
   rows(c.rows,p..'/rows',function(r,q) ref(q..'/reservedBy','composite',r.reservedBy,true); artifact(r.artifact,q..'/artifact') end)
  end)
  -- Beds are transient in A3, not part of its world export. Optional explicit projection only.
  rows(snapshot.bedClaims,'bedClaims',function(r,p) ref(p..'/owner','composite',r.owner,true) end)
  ref('landWorks/survival/herbs/first/person','composite',((surv.herbs or {}).first or {}).person,false)
  rows((surv.commonwealth or {}).groups,'landWorks/survival/commonwealth/groups',function(g,p)
   ref(p..'/founder','composite',g.founder,true)
   for _,k in ipairs(sorted(g.members)) do ref(p..'/members/'..k,'composite',k,true) end
   local q=g.project or {}; ref(p..'/project/step/builder','composite',(q.step or {}).builder,true)
   rows(q.assistClaims,p..'/project/assistClaims',function(r,path) ref(path..'/person','composite',r.person,true) end)
   rows(g.work,p..'/work',function(r,path) if type(r)=='table' then fields(r,path,'composite',{'participant','builder'},true) end end)
  end)
  table.sort(reg.issues,function(a,b) if a.where==b.where then return a.code<b.code end return a.where<b.where end)
  -- This is a read-only manifest; legacy rights are NOT rewritten or enabled.
  return reg
 end
 function I.stage(snapshot)
  local ok,result=pcall(function()
   local original=copy(snapshot); assert(type(original.people)=='table','missing population')
   return {snapshot=original,registry=build(original)}
  end)
  if not ok then return nil,tostring(result) end
  return result
 end
 function I.validate(original,staged)
  local rebuilt,err=I.stage(original)
  if not rebuilt then return false,err end
  local ok,clean=pcall(copy,staged)
  if not ok or not equal(rebuilt,clean) then return false,'staged data differs from deterministic projection' end
  return true,#rebuilt.registry.issues==0 and 'staging clean; live migration not authorized' or 'quarantine required'
 end
 -- Session gate, pure projection; account IDs are binding keys, not person IDs.
 function I.session(state,cmd)
  local s=copy(state); local key=cmd.account
  if not str(key) or not str(cmd.token) then return nil,'invalid session' end
  local id=s.bindings[key]; local p=id and s.people[id]
  if cmd.op=='attach' then
   if cmd.loadError~=nil then return nil,'load failed' end
   if not id then
    if cmd.legacyFound then return nil,'legacy import requires migration' end
    return nil,'explicit new identity allocation required'
   end
   if not p or p.alive~=true or not integer(p.controlEpoch or 0) or not integer((p.controlEpoch or 0)+1) then return nil,'no living bound person or invalid epoch' end
   for account,other in pairs(s.bindings) do if account~=key and other==id then return nil,'duplicate account binding' end end
   if s.sessions[key] then return nil,'account already attached' end
   for _,r in pairs(s.sessions) do if r.personId==id then return nil,'identity already attached' end end
   s.sessions[key]={personId=id,token=cmd.token}; p.controlEpoch=(p.controlEpoch or 0)+1; p.mode='direct'
  elseif cmd.op=='detach' then
   local r=s.sessions[key]; if not r or r.token~=cmd.token or r.personId~=id or not p then return nil,'stale session' end
   if not integer(p.controlEpoch or 0) or not integer((p.controlEpoch or 0)+1) then return nil,'invalid epoch' end
   s.sessions[key]=nil; p.controlEpoch=(p.controlEpoch or 0)+1; p.mode=p.alive and 'dormant' or 'dead'
  else return nil,'unknown session operation' end
  return s
 end
 local A={}; Person.Accords=A
 -- No terms are permission grants. Scope IDs are opaque, server-validated catalog IDs.
 local scoped={residence=true,undertaking=true,apprenticeship=true,commission=true,resourceSharing=true}
 local kinds={friendship=true,partnership=true,parenthood=true,residence=true,undertaking=true,apprenticeship=true,commission=true,resourceSharing=true}
 local function only(t,allowed)
  if type(t)~='table' or getmetatable(t)~=nil then return false end
  for k in pairs(t) do if not allowed[k] then return false end end
  return true
 end
 local function terms(kind,t)
  if not kinds[kind] or not only(t,{scope=true,exclusive=true,carrierId=true}) then return nil end
  if t.exclusive~=nil and (kind~='partnership' or type(t.exclusive)~='boolean') then return nil end
  if t.carrierId~=nil and (kind~='parenthood' or not str(t.carrierId)) then return nil end
  if scoped[kind] then
   if not only(t.scope,{id=true}) or not str(t.scope.id) then return nil end
  elseif t.scope~=nil then return nil end
  return {scope=t.scope and {id=t.scope.id} or nil,exclusive=kind=='partnership' and t.exclusive==true or nil,carrierId=t.carrierId}
 end
 function A.new() return {version=1,nextId=1,lastTick=0,rows={},receipts={}} end
 local LIMIT=4096; local PENDING=8; local ACTIVE=32; local TTL=200
 local function participant(r,id) return r.issuerId==id or r.recipientId==id end
 local function pair(r,a,b) return participant(r,a) and participant(r,b) end
 local function conflict(s,p)
  local activeA,activeB=0,0
  for _,r in pairs(s.rows) do if r.status=='active' and r.id~=p.id then
   if participant(r,p.issuerId) then activeA=activeA+1 end
   if participant(r,p.recipientId) then activeB=activeB+1 end
   if r.kind==p.kind then
    if pair(r,p.issuerId,p.recipientId) and equal(r.terms.scope,p.terms.scope) then return true end
    if p.kind=='partnership' and (r.terms.exclusive or p.terms.exclusive) and (participant(r,p.issuerId) or participant(r,p.recipientId)) then return true end
   end
  end end
  return activeA>=ACTIVE or activeB>=ACTIVE
 end
 local function auth(c,x)
  local p=x.people[c.actorId]
  if not p or p.alive~=true or p.epoch~=c.epoch or x.actorId~=c.actorId then return false end
  if x.source=='player' then return p.mode=='direct' and x.authenticated==true end
  if x.source=='npc' then return p.mode=='autonomous' and x.authenticated==true end
  return false
 end
 local function eligible(p,x)
  local a,b=x.people[p.issuerId],x.people[p.recipientId]
  return a and b and a.alive==true and b.alive==true and (a.mode=='direct' or a.mode=='autonomous') and (b.mode=='direct' or b.mode=='autonomous') and a.epoch==p.issuerEpoch and b.epoch==p.recipientEpoch and x.eligible==true and x.reachable==true
 end
 local function transition(r,status,tick,effects)
  r.status=status; r.revision=r.revision+1
  if status=='active' then r.acceptedTick=tick else r.closedTick=tick end
  effects[#effects+1]={eventId=r.id..':'..r.revision,accordId=r.id,kind=r.kind,status=status,tick=tick,issuerId=r.issuerId,recipientId=r.recipientId}
 end
 -- Returns nextState, effects, receipt on success; nil, {}, reason on rejection.
 -- Context is constructed by the trusted server for this exact command/row.
 function A.reduce(state,command,ctx)
  local function reject(reason) return nil,{},reason end
  local ok,c=pcall(copy,command); if not ok or type(c)~='table' then return reject('invalid command') end
  if not integer(ctx.tick) or ctx.tick<state.lastTick then return reject('stale tick') end
  local s=copy(state); local effects={}
  if c.op=='sweep' then
   if ctx.source~='system' or ctx.authenticated~=true or not only(c,{op=true}) then return reject('unauthorized system') end
   -- Missing people are not proof of death. Only an explicit dead registry row closes active accords.
   for _,id in ipairs(sorted(s.rows)) do local r=s.rows[id]; local a,b=ctx.people[r.issuerId],ctx.people[r.recipientId]
    if r.status=='pending' or r.status=='active' then
     if (a and a.alive==false) or (b and b.alive==false) then transition(r,'death',ctx.tick,effects)
     elseif r.status=='pending' then
      if ctx.tick>=r.expiresTick then transition(r,'expired',ctx.tick,effects)
      elseif (a and a.epoch~=r.issuerEpoch) or (b and b.epoch~=r.recipientEpoch) then transition(r,'invalidated',ctx.tick,effects) end
     end
    end
   end
   s.lastTick=ctx.tick; return s,effects,{ok=true}
  end
  if not only(c,{op=true,actorId=true,epoch=true,seq=true,kind=true,recipientId=true,terms=true,ttl=true,id=true,revision=true}) or not str(c.actorId) or not integer(c.epoch) or not integer(c.seq) or c.seq<1 or not auth(c,ctx) then return reject('unauthorized or malformed') end
  local prior=s.receipts[c.actorId]; local prev=prior and prior.seq or 0
  if c.seq==prev and prior and equal(c,prior.command) then return state,{},copy(prior.result) end
  if c.seq~=prev+1 then return reject('replayed or out of order') end
  local r
  if c.op=='issue' then
   if c.id~=nil or c.revision~=nil or not str(c.recipientId) or c.actorId==c.recipientId or not integer(c.ttl) or c.ttl<1 or c.ttl>TTL then return reject('invalid offer') end
   local t=terms(c.kind,c.terms); if not t or (t.carrierId and t.carrierId~=c.actorId and t.carrierId~=c.recipientId) then return reject('invalid terms') end
   local target=ctx.people[c.recipientId]; if not target or not integer(target.epoch) then return reject('unknown recipient') end
   local n,pa,pb=0,0,0
   for _,v in pairs(s.rows) do n=n+1; if v.status=='pending' then
    if c.kind=='friendship' and v.kind=='friendship' and pair(v,c.actorId,c.recipientId) and ctx.tick<v.expiresTick then return reject('friendship offer already pending') end
    if c.kind=='partnership' and v.kind=='partnership' and pair(v,c.actorId,c.recipientId) and ctx.tick<v.expiresTick then return reject('partnership offer already pending') end
    if participant(v,c.actorId) then pa=pa+1 end; if participant(v,c.recipientId) then pb=pb+1 end
   end end
   if n>=LIMIT or pa>=PENDING or pb>=PENDING or not integer(s.nextId+1) then return reject('offer capacity; archive required') end
   r={id='accord:'..s.nextId,serial=s.nextId,kind=c.kind,issuerId=c.actorId,recipientId=c.recipientId,issuerEpoch=c.epoch,recipientEpoch=target.epoch,terms=t,createdTick=ctx.tick,expiresTick=ctx.tick+c.ttl,revision=1,status='pending'}
   if not integer(r.expiresTick) or not eligible(r,ctx) or conflict(s,r) then return reject('ineligible or conflicting') end
   s.rows[r.id]=r; s.nextId=s.nextId+1
   effects[1]={eventId=r.id..':1',accordId=r.id,kind=r.kind,status='pending',tick=ctx.tick,issuerId=r.issuerId,recipientId=r.recipientId}
  else
   if c.kind~=nil or c.recipientId~=nil or c.terms~=nil or c.ttl~=nil or not str(c.id) or not integer(c.revision) then return reject('invalid response') end
   r=s.rows[c.id]; if not r or r.revision~=c.revision then return reject('stale or unknown proposal') end
   if c.op=='accept' then
    if r.status~='pending' or r.recipientId~=c.actorId or ctx.tick>=r.expiresTick or not eligible(r,ctx) or conflict(s,r) then return reject('acceptance revalidation failed') end
    transition(r,'active',ctx.tick,effects)
   elseif c.op=='decline' or c.op=='cancel' then
    local who=c.op=='decline' and r.recipientId or r.issuerId
    if r.status~='pending' or who~=c.actorId then return reject('cannot decline or cancel') end
    transition(r,c.op=='decline' and 'declined' or 'cancelled',ctx.tick,effects)
   elseif c.op=='close' then
    if r.status~='active' or not participant(r,c.actorId) then return reject('cannot close') end
    transition(r,'closed',ctx.tick,effects)
   else return reject('unknown command') end
  end
  s.lastTick=ctx.tick
  local result={ok=true,id=r.id,revision=r.revision,status=r.status,seq=c.seq}
  s.receipts[c.actorId]={seq=c.seq,command=c,result=copy(result)}
  return s,effects,result
 end
 -- Validate persisted ledger before mounting it. Unknown IDs are not death.
 -- known is the complete living + tombstone registry keyed by person ID.
 function A.validateState(state,known)
  local ok,reason=pcall(function()
   local s=copy(state)
   assert(only(s,{version=true,nextId=true,lastTick=true,rows=true,receipts=true}) and s.version==1 and integer(s.nextId) and s.nextId>=1 and integer(s.lastTick) and type(s.rows)=='table' and type(s.receipts)=='table','bad ledger header')
   local terminal={closed=true,declined=true,cancelled=true,expired=true,invalidated=true,death=true}
   local n=0
   for id,r in pairs(s.rows) do
    n=n+1
    assert(n<=LIMIT and type(r)=='table' and only(r,{id=true,serial=true,kind=true,issuerId=true,recipientId=true,issuerEpoch=true,recipientEpoch=true,terms=true,createdTick=true,expiresTick=true,revision=true,status=true,acceptedTick=true,closedTick=true}),'bad row')
    assert(integer(r.serial) and r.serial>=1 and r.serial<s.nextId and id=='accord:'..r.serial and r.id==id,'bad serial')
    assert(str(r.issuerId) and str(r.recipientId) and r.issuerId~=r.recipientId and known[r.issuerId] and known[r.recipientId],'unknown participant')
    local t=terms(r.kind,r.terms); assert(t and equal(t,r.terms) and (not t.carrierId or t.carrierId==r.issuerId or t.carrierId==r.recipientId),'bad stored terms')
    assert(integer(r.issuerEpoch) and integer(r.recipientEpoch) and integer(r.createdTick) and integer(r.expiresTick) and r.createdTick<=s.lastTick and r.expiresTick>r.createdTick and r.expiresTick-r.createdTick<=TTL,'bad times or epochs')
    if r.status=='pending' then assert(r.revision==1 and not r.acceptedTick and not r.closedTick,'bad pending')
    elseif r.status=='active' then assert(r.revision==2 and integer(r.acceptedTick) and not r.closedTick and not conflict(s,r),'bad active')
    else
     assert(terminal[r.status] and integer(r.closedTick) and r.closedTick>=r.createdTick and r.closedTick<=s.lastTick,'bad terminal')
     if r.acceptedTick then assert((r.status=='death' or r.status=='closed') and r.revision==3 and integer(r.acceptedTick) and r.acceptedTick<=r.closedTick,'bad active closure')
     else assert(r.status~='closed' and r.revision==2,'bad pending closure') end
    end
    if r.acceptedTick then assert(r.acceptedTick>=r.createdTick and r.acceptedTick<r.expiresTick and r.acceptedTick<=s.lastTick,'bad acceptance time') end
   end
   for actor,r in pairs(s.receipts) do
    assert(known[actor] and type(r)=='table' and only(r,{seq=true,command=true,result=true}) and integer(r.seq) and r.seq>=1 and type(r.command)=='table' and r.command.actorId==actor and r.command.seq==r.seq and type(r.result)=='table' and r.result.ok==true and r.result.seq==r.seq and str(r.result.id),'bad receipt')
   end
  end)
  return ok,ok and 'valid' or tostring(reason)
 end
 -- Explicit archival: caller must durably persist the exact terminal records first.
 -- No active/pending row can be removed. Per-actor sequence watermarks survive.
 function A.archive(state,confirmed)
  local s=copy(state)
  for id,row in pairs(confirmed) do
   local r=s.rows[id]
   if not r or r.status=='active' or r.status=='pending' or not equal(r,row) then return nil,'archive mismatch' end
   s.rows[id]=nil
  end
  return s
 end
 -- Atomic serializable adapter. No live callbacks, inventory, property or family mutations.
 -- Validator must be a trusted pure non-yielding predicate; it sees copies only.
 function A.commit(root,command,ctx,validate)
  local nextState,effects,result=A.reduce(root.accords,command,ctx)
  if not nextState then return nil,result end
  if nextState==root.accords then return root,result,{} end
  local staged=copy(root); staged.accords=nextState
  local worker=coroutine.create(validate)
  local ok,approved=coroutine.resume(worker,copy(staged),copy(effects))
  if not ok or coroutine.status(worker)~='dead' or approved~=true then return nil,'adapter rejected' end
  return staged,result,effects
 end
end

-- Insert before final return Person. Pure data, not live Instance graphs.
do
 local C={}; Person.Continuity=C
 local function int(n) return type(n)=='number' and n>=0 and n<9007199254740991 and n%1==0 end
 local function str(s) return type(s)=='string' and #s>0 and #s<=256 end
 local function clone(v,seen,depth)
  depth=depth or 0; assert(depth<=80,'deep data')
  local t=type(v)
  if t=='number' then assert(v==v and math.abs(v)<math.huge,'nonfinite'); return v end
  if t=='string' or t=='boolean' or t=='nil' then return v end
  assert(t=='table' and getmetatable(v)==nil,'not plain data')
  seen=seen or {}; assert(not seen[v],'cycle'); seen[v]=true
  local out={}; for k,x in pairs(v) do assert(type(k)=='string' or (int(k) and k>=1),'bad key'); out[k]=clone(x,seen,depth+1) end
  seen[v]=nil; return out
 end
 local function equal(a,b)
  if type(a)~=type(b) then return false end
  if type(a)~='table' then return a==b end
  for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
  for k in pairs(b) do if a[k]==nil then return false end end; return true
 end
 local function protect(fn) local ok,x,y=pcall(fn); if ok then return x,y end; return nil,tostring(x) end
 local function keys(t) local a={}; for k in pairs(t) do a[#a+1]=k end; table.sort(a); return a end
 local function dense(t) assert(type(t)=='table','missing list'); local n=0; for k in pairs(t) do assert(int(k) and k>=1,'bad index'); n=n+1 end; for i=1,n do assert(type(t[i])=='table','sparse list') end; return n end
 local function bump(n) assert(int(n) and int(n+1),'epoch exhausted'); return n+1 end
 local function comp(p) return p.name..':'..tostring(p.birthTick or 0) end
 local function indexes(s)
  local legacy,rng,composite,accounts,bodies,sessions={},{},{},{},{},{}
  assert(s.version==1 and str(s.world) and int(s.nextId) and s.nextId>=1 and int(s.revision),'bad registry header')
  for id,r in pairs(s.records) do
   local p=r.person; assert(int(r.serial) and r.serial>=1 and r.serial<s.nextId and id=='p:'..r.serial and p.personId==id,'bad canonical id')
   assert(str(p.name) and int(p.birthTick) and str(p.identityKey) and str(p.rngOwnerKey) and int(p.controlEpoch) and int(r.bodyEpoch) and type(p.alive)=='boolean','invalid person')
   assert(not legacy[p.identityKey] and not rng[p.rngOwnerKey] and not composite[comp(p)],'duplicate legacy or RNG identity')
   legacy[p.identityKey]=id; rng[p.rngOwnerKey]=id; composite[comp(p)]=id
   assert(r.mode=='direct' or r.mode=='autonomous' or r.mode=='detached' or r.mode=='dead','bad mode')
   assert(p.alive==(r.mode~='dead'),'life/mode mismatch')
   if r.account then assert(str(r.account) and not accounts[r.account] and s.bindings[r.account]==id,'bad binding'); accounts[r.account]=id end
   if r.mode=='direct' then assert(r.session and r.account,'direct without session') end
   if r.session then assert(str(r.session) and not sessions[r.session] and r.account and p.alive and (r.mode=='direct' or r.mode=='autonomous'),'bad session'); sessions[r.session]=id end
   if r.body then assert(str(r.body) and not bodies[r.body] and p.alive and r.mode~='detached','bad body'); bodies[r.body]=id end
  end
  for a,id in pairs(s.bindings) do assert(accounts[a]==id,'orphan binding') end
  return legacy,rng,composite
 end
 function C.validate(s)
  return protect(function() local t=clone(s); indexes(t); assert(type(t.references)=='table' and type(t.reservedNames)=='table','missing manifest'); for _,r in pairs(t.records) do assert(t.reservedNames[r.person.name]==true,'unreserved identity name') end; for _,r in ipairs(t.references) do assert(not r.id or t.records[r.id],'unknown reference ID'); assert(not (r.authority and (r.kind=='name' or r.kind=='fullName') and r.id),'bare-name authority') end; assert(Person.Accords.validateState(t.accords,t.records),'bad accords'); return true end)
 end
 -- Evidence is a reviewed map of exact legacy composite -> authenticated account.
 -- No inference from username, origin, surname, or inventory. The caller must
 -- establish provenance externally, including completeness of old player imports.
 function C.stage(snapshot,world,evidence)
  return protect(function()
   assert(str(world),'world namespace required'); evidence=clone(evidence or {})
   local raw=clone(snapshot)
   if raw.continuity then assert(next(evidence)==nil,'do not rebind restored population'); assert(raw.continuity.world==world,'wrong world'); return assert(C.restorePopulation(raw)) end
   local old=assert(Person.Identity.stage(raw)); local reg=old.registry
   local s={version=1,world=world,nextId=1,revision=0,records={},bindings={},references={},reservedNames={},accords=Person.Accords.new()}
   local map={}
   for _,list in ipairs({raw.people,raw.tombstones or {}}) do dense(list); for _,p in ipairs(list) do
    local key=comp(p); local id='p:'..s.nextId; local serial=s.nextId; s.nextId=bump(serial)
    p.birthTick=p.birthTick or 0; p.identityKey=p.identityKey or key; p.rngOwnerKey=p.rngOwnerKey or key; p.controlEpoch=p.controlEpoch or 0
    p.alive=list==raw.people and p.alive~=false; p.personId=id
    local a=evidence[key]; if a then assert(str(a) and not s.bindings[a],'duplicate account'); s.bindings[a]=id; evidence[key]=nil end
    s.records[id]={serial=serial,person=p,account=a,bodyEpoch=0,mode=p.alive and 'detached' or 'dead'}
    map['person:'..key]=id; s.reservedNames[p.name]=true
   end end
   assert(next(evidence)==nil,'unmatched account evidence')
   for _,r in ipairs(reg.references) do
    local out=clone(r); out.id=r.id and map[r.id] or nil
    -- Name-based authority is never established by a singleton alias bucket.
    if r.authority and (r.kind=='name' or r.kind=='fullName') then out.candidateId=out.id; out.id=nil; out.status='evidence_required' end
    if r.kind=='name' and type(r.legacy)=='string' then s.reservedNames[r.legacy]=true end
    s.references[#s.references+1]=out
   end
   assert(C.validate(s)); return s
  end)
 end
 -- Strict persistence bridge: no authority from a migration manifest. Preserve
 -- the full original world outside this registry until ALL consumers migrate.
 function C.checkpoint(s)
  return protect(function()
   local t=clone(s); indexes(t)
   for _,r in pairs(t.records) do local attached=r.session~=nil or r.body~=nil; r.session=nil; r.body=nil; if r.person.alive then r.mode='detached'; if attached then r.person.controlEpoch=bump(r.person.controlEpoch); r.bodyEpoch=bump(r.bodyEpoch) end end end
   assert(C.validate(t)); return t
  end)
 end
 function C.transition(s,c)
  return protect(function()
   local t=clone(s); indexes(t); c=clone(c)
   assert(c.revision==t.revision,'stale registry revision')
   local r=t.records[c.id]; local op=c.op; local event
   if op=='allocate' then
    local p=clone(c.person); assert(type(p)=='table' and not p.personId and p.alive==true and str(p.name) and int(p.birthTick),'invalid newborn/arrival record')
    assert(not t.reservedNames[p.name],'legacy alias reserved'); assert(p.origin=='born' or p.origin=='arrival' or p.origin=='founder' or p.origin=='player','unknown allocation origin')
    assert(not c.account or (str(c.account) and not t.bindings[c.account] and c.confirmedAbsent==true),'account requires verified absence')
    local id='p:'..t.nextId; local serial=t.nextId; t.nextId=bump(serial)
    p.personId=id; p.identityKey=comp(p); p.rngOwnerKey='canonical:'..t.world..':'..id; p.controlEpoch=0
    t.records[id]={serial=serial,person=p,account=c.account,bodyEpoch=0,mode='detached'}; t.reservedNames[p.name]=true
    if c.account then t.bindings[c.account]=id end
    event={kind='allocated',id=id}
   else
    assert(r and r.person.alive,'no living identity'); local p=r.person
    assert(c.epoch==p.controlEpoch and c.bodyEpoch==r.bodyEpoch,'stale epoch')
    if op=='attach' then
     assert(r.account and c.account==r.account and t.bindings[c.account]==c.id and c.loadError==nil and not r.session and str(c.session),'attach refused')
     r.session=c.session; r.body=nil; r.mode='direct'; p.controlEpoch=bump(p.controlEpoch); r.bodyEpoch=bump(r.bodyEpoch)
    elseif op=='detach' then
     assert(r.session and c.session==r.session,'stale session'); r.session=nil; r.body=nil; r.mode='detached'; p.controlEpoch=bump(p.controlEpoch); r.bodyEpoch=bump(r.bodyEpoch)
    elseif op=='bindBody' then
     assert(not r.body and str(c.body) and c.session==r.session,'body bind refused'); r.body=c.body; r.bodyEpoch=bump(r.bodyEpoch); if not r.session then r.mode='autonomous' end
    elseif op=='mode' then
     assert(r.session and c.session==r.session and r.body and (c.mode=='direct' or c.mode=='autonomous') and c.mode~=r.mode,'mode refused'); r.mode=c.mode; p.controlEpoch=bump(p.controlEpoch)
    elseif op=='update' then
     assert(r.body and c.body==r.body and c.session==r.session,'stale body update'); local q=clone(c.person)
     for _,k in ipairs({'personId','name','birthTick','identityKey','rngOwnerKey','controlEpoch','alive','origin','lineage','parentIds','childIds','parents'}) do assert(equal(q[k],p[k]),'immutable identity changed: '..k) end
     r.person=q
    elseif op=='death' then
     assert(r.body and c.body==r.body and c.session==r.session and int(c.tick),'stale death'); p.alive=false; r.mode='dead'; r.body=nil; r.session=nil; p.controlEpoch=bump(p.controlEpoch); r.bodyEpoch=bump(r.bodyEpoch); r.deathTick=c.tick; event={kind='death',id=c.id,tick=c.tick}
    else error('unknown operation') end
   end
   t.revision=bump(t.revision); indexes(t); assert(C.validate(t)); return t,event
  end)
 end
 -- Export actual A4-shaped population from canonical records; never authorize
 -- legacy references or discard other world data. THQ must migrate each consumer.
 function C.populationProjection(s,worldSnapshot)
  return protect(function()
   assert(C.validate(s)); local w=clone(worldSnapshot); local saved=assert(C.checkpoint(s)); w.people={}; w.tombstones={}
   local ids=keys(saved.records); table.sort(ids,function(a,b) return saved.records[a].serial<saved.records[b].serial end)
   for _,id in ipairs(ids) do local r=saved.records[id]; local p=r.person; if p.alive then w.people[#w.people+1]=p else w.tombstones[#w.tombstones+1]=p end; r.person=nil end
   w.continuity=saved; return w
  end)
 end
 function C.restorePopulation(w)
  return protect(function()
   local s=clone(w.continuity); assert(s and type(s.records)=='table','missing canonical header')
   local seen={}
   for _,list in ipairs({w.people,w.tombstones or {}}) do dense(list); for _,p in ipairs(list) do
    local id=p.personId; local r=s.records[id]; assert(r and not seen[id] and r.person==nil,'duplicate or unknown person record')
    assert(p.alive==(list==w.people) and not r.body and not r.session and (r.mode=='detached' or r.mode=='dead'),'invalid persisted body or life state')
    r.person=clone(p); seen[id]=true
   end end
   for id in pairs(s.records) do assert(seen[id],'missing person record') end
   assert(C.validate(s)); return s
  end)
 end
 function C.canSimulate(s,id,body,epoch)
  local r=s.records[id]; return r~=nil and r.person.alive and r.mode=='autonomous' and r.body~=nil and r.body==body and r.bodyEpoch==epoch
 end
 -- Trusted adapter receives authenticated server actor/session; never use a client context.
 -- Pure projection only; live bodies and privileges are not mutated by this operation.
 function C.consent(s,command,auth,observation)
  return protect(function()
   local r=s.records[command.actorId]; assert(r and r.body and auth.body==r.body and auth.bodyEpoch==r.bodyEpoch and auth.session==r.session,'stale consent body')
   assert(auth.actorId==command.actorId and auth.authenticated==true,'unauthenticated')
   local row=command.id and s.accords.rows[command.id]; local kind=command.kind or (row and row.kind); local issuer=row and row.issuerId or command.actorId; local recipient=row and row.recipientId or command.recipientId
   assert(observation.kind==kind and observation.issuerId==issuer and observation.recipientId==recipient and observation.accordRevision==(command.revision or 0),'observation does not match command')
   if kind=='residence' and (command.op=='issue' or command.op=='accept') then error('Residential authority catalog not certified') end
   if kind=='parenthood' and (command.op=='issue' or command.op=='accept') then assert(observation.familyEligible==true,'family eligibility not validated') end
   local people={}; for id,v in pairs(s.records) do people[id]={alive=v.person.alive,epoch=v.person.controlEpoch,mode=v.body and v.mode or 'dormant'} end
   local x={tick=observation.tick,source=auth.source,actorId=auth.actorId,authenticated=true,people=people,eligible=observation.eligible==true,reachable=observation.reachable==true}
   local nextLedger,effects,result=Person.Accords.reduce(s.accords,command,x); assert(nextLedger,result)
   if nextLedger==s.accords then return s,result end
   local t=clone(s); t.accords=nextLedger; t.revision=bump(t.revision); assert(C.validate(t)); return t,result
  end)
 end
 function C.parenthoodToken(s,id)
  local r=s.accords.rows[id]; if not r or r.kind~='parenthood' or r.status~='active' then return nil end
  local a,b=s.records[r.issuerId],s.records[r.recipientId]; if not a or not b or not a.person.alive or not b.person.alive then return nil end
  return {world=s.world,accordId=id,revision=r.revision,parentIds={r.issuerId,r.recipientId},acceptedTick=r.acceptedTick}
 end
 -- Explicit system sweep; after death and before family initiation.
 function C.sweep(s,tick)
  return protect(function()
   local p={}; for id,r in pairs(s.records) do p[id]={alive=r.person.alive,epoch=r.person.controlEpoch,mode=r.mode} end
   local ledger,effects,why=Person.Accords.reduce(s.accords,{op='sweep'},{tick=tick,source='system',authenticated=true,people=p}); assert(ledger,why)
   local t=clone(s); t.accords=ledger; t.revision=bump(t.revision); assert(C.validate(t)); return t,effects
  end)
 end
 -- Refresh actual Person projections before save. All living records must be
 -- accounted for exactly once; never replace tombstones with new people.
 function C.refreshPopulation(s,rows)
  return protect(function()
   local t=clone(s); local seen={}; dense(rows)
   for _,p in ipairs(rows) do
    local id=p.personId; local r=t.records[id]; assert(r and r.person.alive and not seen[id],'unexpected live record')
    for _,k in ipairs({'personId','name','birthTick','identityKey','rngOwnerKey','controlEpoch','alive','origin','lineage','parentIds','childIds','parents'}) do assert(equal(p[k],r.person[k]),'identity mismatch at checkpoint: '..k) end
    r.person=clone(p); seen[id]=true
   end
   for id,r in pairs(t.records) do assert(not r.person.alive or seen[id],'living record missing from checkpoint') end
   t.revision=bump(t.revision); assert(C.validate(t)); return t
  end)
 end
 -- Live object adapter, NOT mounted by patch 01. THQ supplies a certified
 -- identity registry, a unique object map, playerPeople, and a fully prepared
 -- physical rig. No Roblox calls or yields occur in prepare/commit. prepare
 -- may fail without touching the original Person, body, or controller maps.
 -- cmd is trusted server-only. body={model,humanoid,token,ready=true}; model
 -- and humanoid are actual live references (never cloned). projection is
 -- actual serializePerson(p) plus personId and immutable identity fields.
 local handoffTickets=setmetatable({},{__mode="k"})
 function C.prepareHandoff(runtime,cmd,body,projection)
  return protect(function()
   local root=runtime.registry; local p=runtime.liveById[cmd.id]; local r=root.records[cmd.id]
   assert(p and r and r.person.alive and p.alive and p.personId==cmd.id and p.controlEpoch==r.person.controlEpoch and p.bodyToken==r.body and p.bodyEpoch==r.bodyEpoch,'stale live identity')
   assert(cmd.epoch==p.controlEpoch and cmd.bodyEpoch==p.bodyEpoch and cmd.oldBody==p.model,'stale body')
   assert(body and body.ready==true and body.model and body.humanoid and body.model~=p.model and body.humanoid~=p.humanoid and str(body.token) and body.token~=p.bodyToken,'new body not staged')
   assert(p.model and p.humanoid and not p.deathPending and p.humanoid.Health>0 and p.humanoid.MaxHealth>=p.humanoid.Health,'retiring body not healthy')
   for _,other in pairs(runtime.liveById) do assert(other.model~=body.model and other.humanoid~=body.humanoid,'replacement body already owned') end
   local controller=cmd.controller; assert(controller~=nil,'controller missing')
   -- Bind the new body to the exact same Person table. Only the runtime map
   -- changes; relationships and membership references still point at p.
   local function step(state,op,fields)
    local rr=state.records[cmd.id]; local c={op=op,id=cmd.id,revision=state.revision,epoch=rr.person.controlEpoch,bodyEpoch=rr.bodyEpoch}
    for k,v in pairs(fields or {}) do c[k]=v end
    return assert(C.transition(state,c))
   end
   local staged=step(root,'update',{body=r.body,session=r.session,person=projection})
   if cmd.op=='attach' then
    assert(r.mode=='autonomous' and not r.session and not p.player and not p.isPlayer and runtime.controllers[controller]==nil,'already controlled')
    for _,v in pairs(runtime.controllers) do assert(v~=p,'duplicate controller') end
    staged=step(staged,'attach',{account=cmd.account,session=cmd.session,loadError=cmd.loadError})
    staged=step(staged,'bindBody',{session=cmd.session,body=body.token})
   elseif cmd.op=='detach' then
    assert(p.player==controller and runtime.controllers[controller]==p and r.session==cmd.session and r.account==cmd.account,'invalid controller detach')
    staged=step(staged,'detach',{session=cmd.session}); staged=step(staged,'bindBody',{body=body.token})
   else error('invalid handoff') end
   local ticket={}; handoffTickets[ticket]={runtime=runtime,root=root,nextRegistry=staged,person=p,id=cmd.id,controller=controller,op=cmd.op,oldModel=p.model,oldHumanoid=p.humanoid,oldEpoch=p.controlEpoch,oldBodyEpoch=p.bodyEpoch,oldToken=p.bodyToken,newModel=body.model,newHumanoid=body.humanoid,newToken=body.token,health=p.humanoid.Health,maxHealth=p.humanoid.MaxHealth,projection=clone(projection)}; return ticket
  end)
 end
 function C.commitHandoff(runtime,ticket,currentProjection)
  local plan=handoffTickets[ticket]; if not plan or plan.runtime~=runtime then return false,'unknown handoff ticket' end
  local ok,match=pcall(function() return equal(plan.projection,clone(currentProjection)) end); if not ok or not match then return false,'resident projection changed' end
  local p=plan.person; local r=plan.nextRegistry.records[plan.id]
  -- Trusted plan held by the server and committed synchronously immediately
  -- after staging: no user-supplied plans or arbitrary callbacks here.
  if runtime.registry~=plan.root or runtime.liveById[plan.id]~=p or not p.alive or p.model~=plan.oldModel or p.humanoid~=plan.oldHumanoid or p.controlEpoch~=plan.oldEpoch or p.bodyEpoch~=plan.oldBodyEpoch or p.bodyToken~=plan.oldToken then return false,'stale handoff' end
  if p.deathPending or not plan.newModel.Parent or not plan.newModel.PrimaryPart or plan.oldHumanoid.Health~=plan.health or plan.oldHumanoid.MaxHealth~=plan.maxHealth or plan.health<=0 or plan.newHumanoid.Health~=plan.health or plan.newHumanoid.MaxHealth~=plan.maxHealth then return false,'body health or readiness changed' end
  for _,other in pairs(runtime.liveById) do if other.model==plan.newModel or other.humanoid==plan.newHumanoid then return false,'replacement body already owned' end end
  if plan.op=='attach' then
   if runtime.controllers[plan.controller]~=nil or p.player~=nil then return false,'controller changed' end
   for _,v in pairs(runtime.controllers) do if v==p then return false,'duplicate controller' end end
  elseif plan.op=='detach' then if runtime.controllers[plan.controller]~=p or p.player~=plan.controller then return false,'controller changed' end
  else return false,'invalid handoff' end
  -- No yields, no engine methods, no mutation of inventory, needs, lineage,
  -- illness, agreements or membership. Only live body/control pointers.
  handoffTickets[ticket]=nil; runtime.registry=plan.nextRegistry; p.model=plan.newModel; p.humanoid=plan.newHumanoid; p.bodyToken=r.body; p.bodyEpoch=r.bodyEpoch; p.controlEpoch=r.person.controlEpoch
  if plan.op=='attach' then p.player=plan.controller; p.isPlayer=true; p.observerMode=false; p.boundCharacter=plan.newModel; runtime.controllers[plan.controller]=p
  else runtime.controllers[plan.controller]=nil; p.player=nil; p.isPlayer=false; p.observerMode=false; p.boundCharacter=nil end
  p.task=nil; p.moveTarget=nil; p.navigation=nil; p.navPrevious=nil; p.pathSample=nil; p.sprintRequested=false; p.sprinting=false
  return true,plan.oldModel
 end
 function C.bodyCallbackValid(runtime,id,model,token,bodyEpoch)
  local p=runtime.liveById[id]; local r=runtime.registry.records[id]
  return model~=nil and token~=nil and p~=nil and r~=nil and p.alive and r.person.alive and p.model==model and p.bodyToken==token and r.body==token and p.bodyEpoch==bodyEpoch and r.bodyEpoch==bodyEpoch
 end

 -- Direct social accord adapter; trusted wrappers choose the kind, exact IDs and
 -- revisions. Actor/source/body/epoch are derived from the server, never client.
 -- observe(a,b) is a trusted read-only physical observation (no yields).
 local function liveSocial(runtime,controller,request,tick,observe,kind)
  return protect(function()
   local p=runtime.controllers[controller]; assert(p and p.player==controller and p.isPlayer and not p.observerMode,'not a direct controller')
   local root=runtime.registry; local id=p.personId; local r=root.records[id]
   assert(r and r.mode=='direct' and r.session and p.controlEpoch==r.person.controlEpoch and C.bodyCallbackValid(runtime,id,p.model,p.bodyToken,p.bodyEpoch),'stale direct body')
   local req=clone(request); for k in pairs(req) do assert(k=='op' or k=='seq' or k=='id' or k=='revision' or k=='recipientId','invalid remote field') end
   local cmd={op=req.op,actorId=id,epoch=r.person.controlEpoch,seq=req.seq}
   local row; local issuer,recipient
   if req.op=='issue' then assert(not req.id and not req.revision,'malformed offer'); cmd.kind=kind; cmd.recipientId=req.recipientId; cmd.terms=kind=='partnership' and {exclusive=true} or {}; cmd.ttl=100; issuer=id; recipient=req.recipientId
   else
    assert(not req.recipientId,'malformed response'); row=root.accords.rows[req.id]; assert(row and row.kind==kind and (kind~='partnership' or row.terms.exclusive==true),'unsupported accord'); cmd.id=req.id; cmd.revision=req.revision; issuer=row.issuerId; recipient=row.recipientId
   end
   assert(id==issuer or id==recipient,'not a participant')
   local a,b=runtime.liveById[issuer],runtime.liveById[recipient]; local eligible,reachable=false,false
   if cmd.op=='issue' or cmd.op=='accept' then
    assert(a and b and a.alive and b.alive and C.bodyCallbackValid(runtime,issuer,a.model,a.bodyToken,a.bodyEpoch) and C.bodyCallbackValid(runtime,recipient,b.model,b.bodyToken,b.bodyEpoch),'participants unavailable')
    local co=coroutine.create(observe); local ok,o=coroutine.resume(co,a,b); assert(ok and coroutine.status(co)=='dead' and type(o)=='table','observation rejected'); eligible=o.eligible==true; reachable=o.reachable==true
   end
   assert(runtime.registry==root and runtime.controllers[controller]==p and p.humanoid and p.humanoid.Health>0 and not p.deathPending and C.bodyCallbackValid(runtime,id,p.model,p.bodyToken,p.bodyEpoch),'controller changed')
   if cmd.op=='issue' or cmd.op=='accept' then assert(a.humanoid and b.humanoid and a.humanoid.Health>0 and b.humanoid.Health>0 and not a.deathPending and not b.deathPending and a.model.Parent and b.model.Parent and C.bodyCallbackValid(runtime,issuer,a.model,a.bodyToken,a.bodyEpoch) and C.bodyCallbackValid(runtime,recipient,b.model,b.bodyToken,b.bodyEpoch),'participant body changed') end
   local nextRoot,result=C.consent(root,cmd,{actorId=id,source='player',authenticated=true,session=r.session,body=r.body,bodyEpoch=r.bodyEpoch},{tick=tick,kind=kind,issuerId=issuer,recipientId=recipient,accordRevision=cmd.revision or 0,eligible=eligible,reachable=reachable})
   assert(nextRoot,result); runtime.registry=nextRoot; return result
  end)
 end

 function C.liveFriendship(runtime,controller,request,tick,observe)
  return liveSocial(runtime,controller,request,tick,observe,'friendship')
 end
 function C.livePartnership(runtime,controller,request,tick,observe)
  return liveSocial(runtime,controller,request,tick,observe,'partnership')
 end

end

-- HK-GPT-THQ-025: fresh-world authority bridge. Insert before return Person.
-- Legacy names are immutable, globally unique aliases in this mode. No legacy import.
do
 local C=Person.Continuity
 local R={}; Person.Residents=R
 local function guard(fn) local ok,a,b=pcall(fn); if ok then return a,b end; return nil,tostring(a) end
 local function step(s,id,op,fields)
  local r=s.records[id]; local cmd={id=id,op=op,revision=s.revision,epoch=r and r.person.controlEpoch,bodyEpoch=r and r.bodyEpoch}
  for k,v in pairs(fields or {}) do cmd[k]=v end
  return assert(C.transition(s,cmd))
 end
 function R.mount(rows,objects,world,controllers)
  return guard(function()
   assert(next(controllers)==nil and #rows==#objects,'mount must precede sessions')
   local s=assert(C.stage({people=rows},world)); s.authorityMode='fresh-alias-v1'; local rt={registry=s,liveById={},controllers=controllers,nonce=0}
   local seen,models,humanoids={},{},{}
   for i,p in ipairs(objects) do
    local id='p:'..i; local r=s.records[id]; assert(p.alive and p.origin=='founder' and not p.personId and p.model and p.humanoid and p.humanoid.Health>0 and r.person.name==p.name and not seen[p.name],'not a fresh founder population')
    assert(not models[p.model] and not humanoids[p.humanoid],'shared founder body'); models[p.model]=true; humanoids[p.humanoid]=true
    seen[p.name]=true; s=step(s,id,'bindBody',{body='body:'..i}); rt.liveById[id]=p; rt.nonce=i
   end
   rt.registry=s
   for id,p in pairs(rt.liveById) do local r=s.records[id]; p.personId=id; p.bodyEpoch=r.bodyEpoch; p.bodyToken=r.body; p.controlEpoch=r.person.controlEpoch end
   return rt
  end)
 end
 function R.token(rt,prefix) rt.nonce=rt.nonce+1; return prefix..':'..rt.nonce end
 function R.register(rt,p,projection,account)
  return guard(function()
   assert(p.alive and p.origin=='arrival' and not p.personId and p.model and p.humanoid and p.humanoid.Health>0,'invalid arrival')
   assert(type(account)=='string' and not rt.registry.bindings[account],'account already exists'); assert(projection.name==p.name and projection.birthTick==p.birthTick and projection.origin==p.origin and projection.identityKey==p.identityKey and projection.rngOwnerKey==p.rngOwnerKey,'arrival projection mismatch')
   for _,other in pairs(rt.liveById) do assert(other.model~=p.model and other.humanoid~=p.humanoid,'arrival body already owned') end
   local s=rt.registry; local id='p:'..s.nextId
   s=step(s,nil,'allocate',{person=projection,account=account,confirmedAbsent=true})
   s=step(s,id,'bindBody',{body=R.token(rt,'body')}); local r=s.records[id]
   p.personId=id; p.identityKey=r.person.identityKey; p.rngOwnerKey=r.person.rngOwnerKey; p.controlEpoch=r.person.controlEpoch; p.bodyEpoch=r.bodyEpoch; p.bodyToken=r.body
   rt.liveById[id]=p; rt.registry=s; return p
  end)
 end
 function R.lookup(rt,account)
  local id=rt.registry.bindings[account]; return id and rt.liveById[id],id
 end
 function R.mode(rt,p,controller,mode)
  return guard(function()
   local s=rt.registry; local r=s.records[p.personId]
   assert(rt.controllers[controller]==p and p.player==controller and C.bodyCallbackValid(rt,p.personId,p.model,p.bodyToken,p.bodyEpoch) and p.controlEpoch==r.person.controlEpoch,'stale controller')
   local t=step(s,p.personId,'mode',{session=r.session,mode=mode}); rt.registry=t; p.controlEpoch=t.records[p.personId].person.controlEpoch; p.observerMode=mode=='autonomous'; return true
  end)
 end
 function R.death(rt,p,projection,tick)
  return guard(function()
   local s=rt.registry; local id=p.personId; local r=s.records[id]
   assert(C.bodyCallbackValid(rt,id,p.model,p.bodyToken,p.bodyEpoch) and r.person.controlEpoch==p.controlEpoch,'stale death')
   local t=step(s,id,'update',{body=r.body,session=r.session,person=projection})
   t=step(t,id,'death',{body=r.body,session=r.session,tick=tick}); t.records[id].person.health=0; t=assert(C.sweep(t,tick))
   rt.registry=t; if p.player then rt.controllers[p.player]=nil end
   p.alive=false; p.controlEpoch=t.records[id].person.controlEpoch; p.bodyEpoch=t.records[id].bodyEpoch; p.bodyToken=nil; p.player=nil; p.isPlayer=false; p.observerMode=false; p.boundCharacter=nil
   return true
  end)
 end
 function R.validateAuthority(s)
  return guard(function()
   assert(C.validate(s)); assert(s.authorityMode=='fresh-alias-v1','legacy import not certified')
   -- Residence rows are archival only until a certified scope/authority adapter exists.
   for _,row in pairs(s.accords.rows) do
    assert(row.kind~='residence' or (row.status~='pending' and row.status~='active'),'Uncertified residential accord')
   end
   local names,identities={},{}; for id,r in pairs(s.records) do identities[r.person.identityKey]=id; local name=r.person.name; assert(not names[name] and s.reservedNames[name]==true,'alias collision'); names[name]=id; local p=r.person; assert(p.identityKey==p.name..':'..tostring(p.birthTick),'legacy alias bytes changed'); assert(p.rngOwnerKey==(p.origin=='founder' and p.identityKey or ('canonical:'..s.world..':'..id)),'RNG owner changed'); assert(Person.FamilyIntent.lineageValid(s,id),'invalid canonical ancestry') end
   for _,r in pairs(s.records) do
    local p=r.person; if p.partnerName then assert(p.partnerName~=p.name and names[p.partnerName],'unknown historical partner') end
    for alias,row in pairs(p.relationships or {}) do
     assert(type(alias)=='string' and type(row)=='table','invalid relationship row')
     if row.identityKey~=nil then assert(Person.relationshipBound(alias,row) and identities[row.identityKey] and row.identityKey~=p.identityKey,'unknown relationship identity') end
     -- Untagged historical rows survive but cannot grant live trust.
    end
   end
   return true
  end)
 end
 function R.restore(s,objects,tombstones,controllers)
  return guard(function()
   assert(R.validateAuthority(s) and next(controllers)==nil,'invalid canonical restore')
   local rt={registry=s,liveById={},controllers=controllers,nonce=0}; local seen,models,humanoids={},{},{}
   for _,list in ipairs({objects,tombstones}) do for _,p in ipairs(list) do
    local id=p.personId; local r=assert(s.records[id],'unknown restored person'); assert(not seen[id] and p.alive==r.person.alive and p.alive==(list==objects) and p.name==r.person.name and p.identityKey==r.person.identityKey and p.rngOwnerKey==r.person.rngOwnerKey and p.controlEpoch==r.person.controlEpoch,'restored identity mismatch')
    seen[id]=true; rt.liveById[id]=p
    if p.alive then assert(p.model and p.humanoid and p.humanoid.Health>0 and p.humanoid.Health==r.person.health and p.humanoid.MaxHealth==r.person.maxHealth and not r.body and not r.session and r.mode=='detached','invalid restored body'); assert(not models[p.model] and not humanoids[p.humanoid],'shared restored body'); models[p.model]=true; humanoids[p.humanoid]=true; rt.nonce=rt.nonce+1; s=step(s,id,'bindBody',{body='body:'..rt.nonce}) end
   end end
   for id in pairs(s.records) do assert(seen[id],'missing restored object') end
   rt.registry=s; for id,p in pairs(rt.liveById) do local r=s.records[id]; p.bodyEpoch=r.bodyEpoch; p.bodyToken=r.body; p.controlEpoch=r.person.controlEpoch end
   return rt
  end)
 end
 function R.snapshot(rt,world)
  return guard(function()
   assert(R.validateAuthority(rt.registry)); assert(R.auditLive(rt,world.people)); for _,p in ipairs(world.people) do local live=rt.liveById[p.personId]; assert(live and C.bodyCallbackValid(rt,p.personId,live.model,live.bodyToken,live.bodyEpoch) and live.model.Parent and live.humanoid and live.humanoid.Health==p.health and live.humanoid.MaxHealth==p.maxHealth,'snapshot body mismatch'); assert(type(p.health)=='number' and p.health>0 and type(p.maxHealth)=='number' and p.maxHealth>=p.health,'snapshot has unresolved body death') end; local s=assert(C.refreshPopulation(rt.registry,world.people)); assert(R.validateAuthority(s)); return assert(C.populationProjection(s,world))
  end)
 end
 -- No historic bare-name authority is granted by this fresh-only bridge.
 -- A5 reference manifest remains archival for imported worlds.
end

-- Selected NPC decision adapter, unmounted until THQ connects its scheduler.
-- No client context, automatic direct-player response, property grant or renderer.
do
 local C,R=Person.Continuity,Person.Residents
 function R.commitNPCConsent(rt,p,selected,tick,observation)
  local ok,result,why=pcall(function()
   local root=rt.registry; local id=p.personId; local r=assert(root.records[id]); local function present(a,rr)
    return a and a.alive and not a.deathPending and a.model and a.model.Parent and a.humanoid and a.humanoid.Health>0 and a.controlEpoch==rr.person.controlEpoch and C.bodyCallbackValid(rt,a.personId,a.model,a.bodyToken,a.bodyEpoch)
   end
   assert(p.task==selected and selected.type=='accordDecision' and selected.epoch==p.controlEpoch and selected.bodyEpoch==p.bodyEpoch and selected.body==p.model and r.mode=='autonomous' and (not p.isPlayer or p.observerMode) and present(p,r),'not an autonomous selected decision')
   local row=selected.id and root.accords.rows[selected.id]; local kind=row and row.kind or selected.kind
   assert(kind=='friendship' or kind=='parenthood' or kind=='partnership','unsupported NPC accord')
   local issuer=row and row.issuerId or id; local recipient=row and row.recipientId or selected.recipientId
   assert(issuer~=recipient and (id==issuer or id==recipient),'not a participant')
   local otherId=id==issuer and recipient or issuer; local other=rt.liveById[otherId]; local peer=assert(root.records[otherId])
   assert(observation.tick==tick and observation.kind==kind and observation.issuerId==issuer and observation.recipientId==recipient and observation.body==other.model and observation.epoch==peer.person.controlEpoch and observation.bodyEpoch==peer.bodyEpoch and present(other,peer),'stale observation')
   local prior=root.accords.receipts[id]; local cmd={op=selected.op,actorId=id,epoch=p.controlEpoch,seq=(prior and prior.seq or 0)+1}
   if cmd.op=='issue' then cmd.kind=kind; cmd.recipientId=recipient; cmd.ttl=selected.ttl; cmd.terms=selected.terms else cmd.id=selected.id; cmd.revision=selected.revision end
   local nextRoot,receipt=C.consent(root,cmd,{actorId=id,source='npc',authenticated=true,body=r.body,bodyEpoch=r.bodyEpoch,session=r.session},{kind=kind,issuerId=issuer,recipientId=recipient,accordRevision=cmd.revision or 0,tick=tick,eligible=observation.eligible,reachable=observation.reachable,familyEligible=observation.familyEligible})
   assert(nextRoot,receipt); assert(rt.registry==root and p.task==selected,'selection changed'); rt.registry=nextRoot; p.task=nil; return receipt
  end)
  if not ok then return nil,tostring(result) end; return result,why
 end
end

-- One-time family intention reservation contract for Perplexity. Pure, unmounted.
do
 local C=Person.Continuity; local F={}; Person.FamilyIntent=F
 local function copy(v) if type(v)~='table' then return v end; local t={}; for k,x in pairs(v) do t[k]=copy(x) end; return t end
 local function int(n) return type(n)=='number' and n>=0 and n<9007199254740991 and n%1==0 end
 local function guard(fn) local ok,a,b=pcall(fn); if ok then return a,b end; return nil,tostring(a) end
 local function parents(s,id,active,seen,depth)
  assert(not active[id],'genealogy cycle'); if seen[id] and seen[id]<=depth then return end
  local r=assert(s.records[id],'unknown ancestor'); local p=r.person; active[id]=true; seen[id]=depth
  local a=p.parentIds
  if p.lineage=='root' then assert((p.origin=='founder' or p.origin=='arrival') and type(a)=='table' and next(a)==nil,'invalid founder lineage')
  else
   assert(p.lineage=='known' and type(a)=='table' and #a==2 and a[1]~=a[2],'unknown ancestry')
   for k in pairs(a) do assert(k==1 or k==2,'invalid lineage') end
   for _,pid in ipairs(a) do local ancestor=assert(s.records[pid],'unknown ancestor'); assert(ancestor.person.birthTick<p.birthTick,'ancestry time invalid'); parents(s,pid,active,seen,depth+1) end
  end
  active[id]=nil
 end
 function F.lineageValid(s,id) return guard(function() parents(s,id,{},{},0); return true end) end
 function F.unrelated(s,a,b)
  return guard(function()
   assert(a~=b,'same individual'); local x,y={},{}; parents(s,a,{},x,0); parents(s,b,{},y,0)
   assert(not x[b] and not y[a],'direct ancestry')
   -- Provisional close-kin rule: common ancestor within two generations on each side.
   -- Do not prohibit every distant shared ancestor; a finite civilization would eventually stop reproducing.
   for id,d in pairs(x) do assert(not y[id] or d>2 or y[id]>2,'close shared ancestry') end; return true
  end)
 end
 -- Family receipts share the continuity snapshot. IDs are never returned to allocator.
 -- Validator is called by C.validate below; it does not recursively call C.validate.
 function F.validate(s)
  return guard(function()
   local ids={}; local pending={}
   for aid,r in pairs(s.familyIntents or {}) do
    assert(type(r)=='table' and r.accordId==aid and type(aid)=='string' and int(r.revision) and r.revision==2 and int(r.childSerial) and r.childSerial>=1 and r.childSerial<s.nextId and r.childId=='p:'..r.childSerial and not ids[r.childId],'bad reservation')
    ids[r.childId]=true; assert(type(r.parentIds)=='table' and #r.parentIds==2 and r.parentIds[1]~=r.parentIds[2] and s.records[r.parentIds[1]] and s.records[r.parentIds[2]],'bad parents')
    for k in pairs(r.parentIds) do assert(k==1 or k==2,'invalid family parent list') end
    assert(F.unrelated(s,r.parentIds[1],r.parentIds[2]),'invalid family ancestry')
    assert(int(r.startedTick) and int(r.dueTick) and r.dueTick>r.startedTick,'bad family time')
    local row=s.accords.rows[aid]; assert(row and row.kind=='parenthood' and row.acceptedTick and row.issuerId==r.parentIds[1] and row.recipientId==r.parentIds[2] and row.acceptedTick<=r.startedTick and (not row.closedTick or row.closedTick>=r.startedTick),'missing consent history')
    assert((r.carrierId==r.parentIds[1] or r.carrierId==r.parentIds[2]) and row.terms.carrierId==r.carrierId,'bad or unagreed carrier')
    if r.status=='pending' then assert(not s.records[r.childId],'reserved ID already used'); for _,id in ipairs(r.parentIds) do assert(not pending[id],'duplicate pending family'); pending[id]=true end
    elseif r.status=='born' then local p=assert(s.records[r.childId],'missing child').person; assert(p.origin=='born' and p.parentIds and p.parentIds[1]==r.parentIds[1] and p.parentIds[2]==r.parentIds[2] and p.birthTick>=r.dueTick and r.bornTick==p.birthTick and r.eventId=='birth:'..r.childId,'wrong child')
    else assert(r.status=='ended' and not s.records[r.childId] and int(r.endedTick) and r.endedTick>=r.startedTick and type(r.reason)=='string' and #r.reason>0,'bad terminal family') end
   end
   if s.authorityMode=='fresh-alias-v1' then
    for id,record in pairs(s.records) do
     local p=record.person; assert(F.lineageValid(s,id),'invalid canonical genealogy')
     if p.origin=='born' then local found=false; for _,r in pairs(s.familyIntents or {}) do if r.status=='born' and r.childId==id then found=true end end; assert(found,'born record without lifecycle') end
     local seen,aliases={},{}; for k,cid in pairs(p.childIds or {}) do assert(int(k) and k>=1 and k<=#p.childIds and not seen[cid],'invalid child list'); seen[cid]=true; local c=assert(s.records[cid],'unknown child').person; assert(c.parentIds and (c.parentIds[1]==id or c.parentIds[2]==id),'child link inconsistent'); aliases[c.name]=true end
     for k,name in pairs(p.childrenNames or {}) do assert(int(k) and k>=1 and k<=#p.childrenNames and aliases[name],'legacy child alias inconsistent'); aliases[name]=nil end; assert(next(aliases)==nil,'missing child alias')
     for i,pid in ipairs(p.parentIds or {}) do local parent=s.records[pid].person; assert(p.parents and p.parents[i]==parent.name,'legacy parent alias mismatch'); local found=false; for _,cid in ipairs(parent.childIds or {}) do if cid==id then found=true end end; assert(found,'parent link missing') end
    end
   end
   return true
  end)
 end
 local oldValidate=C.validate
 function C.validate(s) local ok,why=oldValidate(s); if not ok then return ok,why end; return F.validate(s) end
 local oldToken=C.parenthoodToken
 function C.parenthoodToken(s,id) if s.familyIntents and s.familyIntents[id] then return nil end; local token=oldToken(s,id); local row=s.accords.rows[id]; if token and row.terms.carrierId then token.carrierId=row.terms.carrierId; return token end; return nil end
 -- context is a trusted server observation of current biological eligibility,
 -- physical conditions, both adult decisions, and simulation time. No client use.
 function F.reserve(s,token,ctx)
  return guard(function()
   assert(C.validate(s)); assert(ctx.revision==s.revision and ctx.eligible==true and ctx.reachable==true and int(ctx.tick) and ctx.tick>=s.accords.lastTick and int(ctx.duration) and ctx.duration>0 and int(ctx.tick+ctx.duration),'stale or invalid eligibility')
   local live=assert(C.parenthoodToken(s,token.accordId),'consumed or closed intention'); assert(live.world==token.world and live.revision==token.revision and live.acceptedTick==token.acceptedTick and live.parentIds[1]==token.parentIds[1] and live.parentIds[2]==token.parentIds[2] and live.carrierId==token.carrierId,'token mismatch')
   local a,b=live.parentIds[1],live.parentIds[2]; assert(F.unrelated(s,a,b))
   for _,id in ipairs({a,b}) do local r=s.records[id]; assert(r.person.alive and r.person.isChild==false and type(r.person.ageYears)=='number' and r.person.ageYears>=18 and r.body and (r.mode=='direct' or r.mode=='autonomous') and ctx.epochs[id]==r.person.controlEpoch,'ineligible participant') end
   assert(ctx.carrierId==live.carrierId and (ctx.carrierId==a or ctx.carrierId==b),'carrier not mutually agreed'); local t=copy(s); t.familyIntents=t.familyIntents or {}; local serial=t.nextId; assert(int(serial+1) and int(t.revision+1),'allocator exhausted'); t.nextId=serial+1; t.revision=t.revision+1
   local row={accordId=live.accordId,revision=live.revision,parentIds={a,b},carrierId=ctx.carrierId,childSerial=serial,childId='p:'..serial,startedTick=ctx.tick,dueTick=ctx.tick+ctx.duration,status='pending'}
   t.familyIntents[live.accordId]=row; assert(C.validate(t)); return t,copy(row)
  end)
 end
 -- End an unsuccessful lifecycle without recycling its ID; reason is server fact.
 function F.finishWithoutBirth(s,aid,revision,tick,reason)
  return guard(function()
   assert(C.validate(s) and revision==s.revision and int(tick) and type(reason)=='string' and #reason>0,'invalid end'); local t=copy(s); local r=assert(t.familyIntents[aid]); assert(r.status=='pending' and tick>=r.startedTick,'not pending'); r.status='ended'; r.endedTick=tick; r.reason=reason; t.revision=t.revision+1; assert(C.validate(t)); return t
  end)
 end
 -- Only called after the engine has staged a real newborn, but BEFORE publishing it.
 -- The returned state and physical newborn must be committed together, no yield.
 function F.complete(s,aid,revision,tick,newborn,ctx)
  return guard(function()
   assert(C.validate(s) and revision==s.revision and int(tick) and ctx.ready==true,'stale birth'); local t=copy(s); local r=assert(t.familyIntents[aid]); assert(r.status=='pending' and tick>=r.dueTick and t.records[r.carrierId].person.alive,'birth not due or carrier unavailable')
   local p=copy(newborn); local allowed={name=true,birthTick=true,ageYears=true,ageTicks=true,origin=true,alive=true,isChild=true,surname=true,displayName=true,appearance=true,position=true,health=true,maxHealth=true,needs=true,inventory=true,skills=true,craftKnowledge=true,relationships=true,childrenNames=true,memories=true}; for k in pairs(p) do assert(allowed[k],'unapproved newborn field: '..tostring(k)) end; assert(p.origin=='born' and p.alive==true and p.isChild==true and p.ageYears==0 and p.ageTicks==0 and p.birthTick==tick and type(p.name)=='string' and #p.name>0 and not t.reservedNames[p.name] and not p.personId and not p.clan and not p.partnerName,'invalid newborn')
   for _,k in ipairs({'skills','inventory','craftKnowledge','relationships','childrenNames','memories'}) do for _,v in pairs(p[k] or {}) do assert(v==0 or v==false or (type(v)=='table' and next(v)==nil),'inherited possession or learned state') end end
   p.inventory={wood=0,berries=0,stone=0,food=0,tools={},rootballs={}}; p.skills=Person.new(p.name,tick).skills; p.craftKnowledge={}; p.relationships={}; p.childrenNames={}; p.memories={}; p.life={}; p.parentIds=copy(r.parentIds); p.childIds={}; p.lineage='known'; p.parents={t.records[r.parentIds[1]].person.name,t.records[r.parentIds[2]].person.name}; p.personId=r.childId; p.identityKey=p.name..':'..tick; p.rngOwnerKey='canonical:'..t.world..':'..r.childId; p.controlEpoch=0
   for _,pid in ipairs(r.parentIds) do local parent=t.records[pid].person; parent.childrenNames=parent.childrenNames or {}; parent.childIds=parent.childIds or {}; parent.childrenNames[#parent.childrenNames+1]=p.name; parent.childIds[#parent.childIds+1]=r.childId end
   t.records[r.childId]={serial=r.childSerial,person=p,bodyEpoch=0,mode='detached'}; t.reservedNames[p.name]=true; r.status='born'; r.bornTick=tick; r.eventId='birth:'..r.childId; t.revision=t.revision+1; assert(C.validate(t)); return t,{id=r.childId,eventId='birth:'..r.childId}
  end)
 end
 -- Retain referenced accord rows so archival cannot remove consent evidence.
end

-- HK-GPT-THQ-026. Server-only, unmounted native publication boundary.
-- No renderer, callbacks, RNG or yields; the staged Person/rig must be private.
do
 local C,F=Person.Continuity,Person.FamilyIntent
 local function copy(v) if type(v)~='table' then return v end; local t={}; for k,x in pairs(v) do t[k]=copy(x) end; return t end
 local function eq(a,b) if type(a)~=type(b) then return false end; if type(a)~='table' then return a==b end; for k,v in pairs(a) do if not eq(v,b[k]) then return false end end; for k in pairs(b) do if a[k]==nil then return false end end; return true end
 local function guard(fn) local ok,a,b=pcall(fn); if ok then return a,b end; return nil,tostring(a) end
 local function current(rt,id,p)
  return p and p.alive and not p.deathPending and p.humanoid and p.humanoid.Health>0 and p.model and p.model.Parent and p.model.PrimaryPart and C.bodyCallbackValid(rt,id,p.model,p.bodyToken,p.bodyEpoch) and p.controlEpoch==rt.registry.records[id].person.controlEpoch
 end
 -- Reserve against the live population and fresh server observations. No
 -- side effect or secondary allocator; caller supplies current serialized rows.
 function F.reserveLive(rt,token,tick,rows,o)
  return guard(function()
   local root=rt.registry; assert(o.tick==tick and o.eligible==true and o.reachable==true,'stale family observation')
   for _,id in ipairs(token.parentIds) do local p=rt.liveById[id]; assert(current(rt,id,p) and o.epochs[id]==p.controlEpoch and o.bodyEpochs[id]==p.bodyEpoch and o.bodies[id]==p.model,'stale participant body') end
   local refreshed=assert(C.refreshPopulation(root,rows)); local nextRoot,receipt=F.reserve(refreshed,token,{revision=refreshed.revision,tick=tick,duration=o.duration,carrierId=o.carrierId,eligible=o.eligible,reachable=o.reachable,epochs=o.epochs}); assert(nextRoot,receipt)
   assert(rt.registry==root,'registry changed'); rt.registry=nextRoot; return receipt
  end)
 end
 -- Projection rows are actual serializePerson results; compare at commit again.
 -- Caller must stage via makeModel without parenting and never yield between
 -- final observation, prepare, commit and native publication. No client input.
 local plans=setmetatable({},{__mode='k'})
 local function observe(rt,aid,tick,o)
  local r=assert(rt.registry.familyIntents[aid]); local p=rt.liveById[r.carrierId]
  assert(r.status=='pending' and current(rt,r.carrierId,p),'carrier unavailable')
  assert(o.tick==tick and o.carrierId==r.carrierId and o.epoch==p.controlEpoch and o.bodyEpoch==p.bodyEpoch and o.body==p.model and o.siteValid==true,'stale or unsafe birth observation')
  return r,p
 end
 function F.prepareLiveBirth(rt,people,aid,tick,newborn,staged,rows,observation)
  return guard(function()
   local root=rt.registry; local r,carrier=observe(rt,aid,tick,observation)
   assert(staged and staged.model and staged.model.Parent==nil and staged.model.PrimaryPart and staged.humanoid and staged.humanoid.Health>0 and staged.humanoid.Health==newborn.health and staged.humanoid.MaxHealth==newborn.maxHealth,'private healthy rig required')
   assert(not rt.liveById[r.childId] and type(newborn.position)=='table' and type(newborn.needs)=='table' and type(newborn.appearance)=='table','incomplete birth specification')
   for _,k in ipairs({'hunger','energy','warmth'}) do local v=newborn.needs[k]; assert(type(v)=='number' and v>=0 and v<=1,'invalid newborn need') end
   for _,k in ipairs({'r','g','b'}) do local v=newborn.appearance[k]; assert(type(v)=='number' and v>=0 and v<=255 and v%1==0,'invalid newborn color') end
   assert(newborn.maxHealth>=newborn.health and newborn.maxHealth<math.huge,'invalid newborn health')
   local q=staged.model.PrimaryPart.Position; assert(q and q.X==newborn.position.x and q.Y==newborn.position.y and q.Z==newborn.position.z,'staged location mismatch')
   local refreshed=assert(C.refreshPopulation(root,rows)); local nextRoot,event=F.complete(refreshed,aid,refreshed.revision,tick,newborn,{ready=true}); assert(nextRoot,event)
   local record=nextRoot.records[event.id]; nextRoot=assert(C.transition(nextRoot,{op='bindBody',id=event.id,revision=nextRoot.revision,epoch=record.person.controlEpoch,bodyEpoch=record.bodyEpoch,body='birth-body:'..event.id}))
   record=nextRoot.records[event.id]; local row=record.person
   local child=Person.new(row.name,row.birthTick,row.surname)
   for _,k in ipairs({'personId','identityKey','rngOwnerKey','controlEpoch','origin','lineage','parentIds','parents','displayName','appearance','needs','inventory','skills','craftKnowledge','relationships','memories','life','ageTicks','ageYears','isChild','alive'}) do if row[k]~=nil then child[k]=copy(row[k]) end end
   child.childIds={}; child.model=staged.model; child.humanoid=staged.humanoid; child.bodyToken=record.body; child.bodyEpoch=record.bodyEpoch
   local parents={}; for _,id in ipairs(r.parentIds) do local p=assert(rt.liveById[id],'missing live or tombstone parent'); assert(p.personId==id and type(p.children)=='table' and not p.children[child.name],'parent object mismatch'); parents[#parents+1]={p=p,children=p.children,ids=copy(p.childIds or {}),nextIds=copy(nextRoot.records[id].person.childIds)} end
   local seen={}; for _,p in ipairs(people) do assert(p.alive and rt.liveById[p.personId]==p and not seen[p.personId] and p.model~=child.model and p.humanoid~=child.humanoid,'invalid population or reused rig'); seen[p.personId]=true end
   for id,rr in pairs(root.records) do assert(not rr.person.alive or seen[id],'missing resident') end
   local ticket={}; plans[ticket]={rt=rt,root=root,people=people,count=#people,aid=aid,tick=tick,carrier=carrier,rows=copy(rows),nextRoot=nextRoot,child=child,parents=parents,event=event}; return ticket
  end)
 end
 function F.commitLiveBirth(rt,people,ticket,tick,rows,observation)
  return guard(function()
   local plan=assert(plans[ticket],'unknown or used birth ticket'); assert(plan.rt==rt and plan.root==rt.registry and plan.people==people and plan.count==#people and plan.tick==tick and eq(plan.rows,rows),'stale birth plan')
   local _,carrier=observe(rt,plan.aid,tick,observation); assert(carrier==plan.carrier,'carrier replaced')
   local child=plan.child; assert(not rt.liveById[child.personId] and child.model.Parent==nil and child.humanoid.Health>0 and child.humanoid.Health==plan.nextRoot.records[child.personId].person.health and child.humanoid.MaxHealth==plan.nextRoot.records[child.personId].person.maxHealth,'staged rig changed')
   local pos=child.model.PrimaryPart.Position; local saved=plan.nextRoot.records[child.personId].person.position; assert(pos.X==saved.x and pos.Y==saved.y and pos.Z==saved.z,'staged rig moved')
   local seen={}; for _,p in ipairs(people) do assert(p.alive and rt.liveById[p.personId]==p and not seen[p.personId] and p.model~=child.model and p.humanoid~=child.humanoid,'population changed'); seen[p.personId]=true end
   for id,r in pairs(rt.registry.records) do assert(not r.person.alive or seen[id],'population changed') end
   for _,v in ipairs(plan.parents) do assert(rt.liveById[v.p.personId]==v.p and v.p.children==v.children and not v.children[child.name] and eq(v.p.childIds or {},v.ids),'parent changed') end
   -- Only plain server-owned tables change below. No external call is made.
   plans[ticket]=nil; rt.registry=plan.nextRoot; rt.liveById[child.personId]=child; people[#people+1]=child
   for _,v in ipairs(plan.parents) do v.children[child.name]=child; v.p.childIds=v.nextIds end
   return child,plan.event
  end)
 end
end

-- HK-GPT-THQ-027. Server-side invariants; no Roblox calls, no allocation.
do
 local C,R=Person.Continuity,Person.Residents
 local function guard(fn) local ok,a,b=pcall(fn); if ok then return a,b end; return nil,tostring(a) end
 local function copy(v) if type(v)~='table' then return v end; local t={}; for k,x in pairs(v) do t[k]=copy(x) end; return t end
 local function eq(a,b) if type(a)~=type(b) then return false end; if type(a)~='table' then return a==b end; for k,v in pairs(a) do if not eq(v,b[k]) then return false end end; for k in pairs(b) do if a[k]==nil then return false end end; return true end
 function R.auditLive(rt,rows)
  return guard(function()
   assert(R.validateAuthority(rt.registry),'invalid authority')
   local seen,models,humanoids,controllers={},{},{},{}
   for k,row in pairs(rows) do
    assert(type(k)=='number' and k%1==0 and k>=1 and k<=#rows,'invalid live list')
    local id=row.personId; local r=assert(rt.registry.records[id]); local p=assert(rt.liveById[id]); assert(not seen[id] and p.personId==id and p.alive and r.person.alive,'duplicate or dead resident'); seen[id]=true
    assert(C.bodyCallbackValid(rt,id,p.model,p.bodyToken,p.bodyEpoch) and p.controlEpoch==r.person.controlEpoch and not p.deathPending,'stale body')
    assert(p.model.Parent and p.model.PrimaryPart and p.humanoid and p.humanoid.Health>0 and not models[p.model] and not humanoids[p.humanoid],'missing or shared rig'); models[p.model]=true; humanoids[p.humanoid]=true
    assert(p.humanoid.Health==row.health and p.humanoid.MaxHealth==row.maxHealth,'body projection changed')
    if r.session then
     local player=p.player; assert(player and player.Parent and p.isPlayer and rt.controllers[player]==p and player.Character==p.model and p.boundCharacter==p.model and r.account=='u:'..tostring(player.UserId),'session/controller mismatch'); assert(not controllers[player] and (r.mode=='autonomous')==(p.observerMode==true),'controller mode mismatch'); controllers[player]=true
    else assert(r.mode=='autonomous' and not p.player and not p.isPlayer and not p.boundCharacter,'autonomous controller mismatch') end
   end
   for id,r in pairs(rt.registry.records) do local p=assert(rt.liveById[id],'missing resident object'); assert(p.personId==id and p.alive==r.person.alive and (not r.person.alive or seen[id]),'population mismatch') end
   for id in pairs(rt.liveById) do assert(rt.registry.records[id],'unregistered resident object') end
   for player in pairs(rt.controllers) do assert(controllers[player],'orphan controller') end
   return true
  end)
 end
 -- Called only from the actual death path after its factual event, before destroying body.
 -- Never replaces the tombstone inventory, genealogy or death time.
 function R.finalDeathMemory(rt,p,row,cause)
  return guard(function()
   local root=rt.registry; local r=assert(root.records[p.personId]); assert(rt.liveById[p.personId]==p and not p.alive and not r.person.alive and r.mode=='dead' and not r.deathCause,'not an unfinalized death')
   assert(row.personId==p.personId and row.identityKey==r.person.identityKey and type(cause)=='string' and #cause>0,'death identity mismatch')
   local t=copy(root); local d=t.records[p.personId]; d.deathCause=cause; d.person.memories=copy(row.memories); d.person.life=copy(row.life); t.revision=t.revision+1; assert(C.validate(t)); rt.registry=t; return true
  end)
 end
 -- Native restoration compares the selected persistent fields, not transient tasks,
 -- stale playerLesson or automatically renewed body/session epochs.
 function R.verifyRestoredRow(saved,actual)
  return guard(function()
   for _,k in ipairs({'personId','name','birthTick','identityKey','rngOwnerKey','controlEpoch','origin','displayName','surname','appearance','lineage','parentIds','childIds','parents','childrenNames','partnerName','alive','ageYears','ageTicks','needs','inventory','skills','memories','life','relationships','profession','personality','health','maxHealth','position','trustSpent','chatCooldown','lastChatTarget','promises','chatHistory','eventMemory','socialPhase'}) do
    -- Older A7 fixtures omitted the new optional fields. Do not invent their historical values.
    if (saved.alive or (k~='position' and k~='health' and k~='maxHealth')) and (saved[k]~=nil or k=='partnerName') then assert(eq(saved[k],actual[k]),'restored field mismatch: '..k) end
   end
   return true
  end)
 end
end

-- HK-GPT-THQ-027. Unmounted parent-only care boundary. No new accord/allocator.
-- Selected autonomous parent task, trusted immediate observation, one actual ration.
do
 local C,R=Person.Continuity,Person.Residents
 local Care={}; Person.FamilyCare=Care
 local used=setmetatable({},{__mode='k'})
 local function guard(fn) local ok,a,b=pcall(fn); if ok then return a,b end; return nil,tostring(a) end
 local function current(rt,p)
  local r=p and rt.registry.records[p.personId]
  return r and rt.liveById[p.personId]==p and p.alive and not p.deathPending and p.model and p.model.Parent and p.model.PrimaryPart and p.humanoid and p.humanoid.Health>0 and p.controlEpoch==r.person.controlEpoch and C.bodyCallbackValid(rt,p.personId,p.model,p.bodyToken,p.bodyEpoch)
 end
 local function authorized(rt,parent,child)
  local r=rt.registry.records[child.personId]; local a=rt.registry.records[parent.personId]
  if not r or not a or not child.isChild or r.person.origin~='born' or not r.person.parentIds then return false end
  if r.person.parentIds[1]~=parent.personId and r.person.parentIds[2]~=parent.personId then return false end
  if parent.children[child.name]~=child then return false end
  for _,id in ipairs(a.person.childIds or {}) do if id==child.personId then return true end end
  return false
 end
 -- Read-only proposal. Selection is a separate scheduler decision, not a grant.
 function Care.planFeed(rt,parent,child,item,tick)
  return guard(function()
   assert(R.validateAuthority(rt.registry) and current(rt,parent) and current(rt,child) and parent~=child and authorized(rt,parent,child),'not a living parent-child relationship')
   assert(rt.registry.records[parent.personId].mode=='autonomous' and (not parent.isPlayer or parent.observerMode),'not autonomous')
   assert(type(tick)=='number' and tick>=0 and tick<9007199254740991 and tick%1==0,'invalid tick'); assert(item=='food' or item=='berries','not edible')
   assert(rt.registry.records[child.personId].mode=='autonomous','dependent child directly controlled')
   local qty=parent.inventory[item]; local hunger=child.needs.hunger
   assert(type(qty)=='number' and qty>=1 and qty<math.huge and qty%1==0 and type(hunger)=='number' and hunger>=0 and hunger<Config.EAT_HUNGER,'no ration or unmet hunger')
   return {type='familyFeed',parentId=parent.personId,childId=child.personId,item=item,tick=tick,epoch=parent.controlEpoch,bodyEpoch=parent.bodyEpoch,body=parent.model,childEpoch=child.controlEpoch,childBodyEpoch=child.bodyEpoch,childBody=child.model,qty=qty,hunger=hunger}
  end)
 end
 function Care.commitNPCFeed(rt,parent,selected,tick,observation)
  return guard(function()
   assert(type(selected)=='table' and not used[selected] and parent.task==selected and selected.type=='familyFeed' and selected.parentId==parent.personId,'not selected or already spent')
   local child=rt.liveById[selected.childId]; local fresh=assert(Care.planFeed(rt,parent,child,selected.item,tick))
   for k,v in pairs(fresh) do assert(selected[k]==v,'stale care selection: '..k) end
   assert(observation.tick==tick and observation.reachable==true and observation.parentBody==parent.model and observation.childBody==child.model,'fresh physical reach required')
   -- A real ration disappears once; the child receives nourishment, not another item.
   local gain=selected.item=='food' and Config.MEAL_HUNGER_GAIN or .35
   local nextHunger=math.min(1,selected.hunger+gain)
   assert(nextHunger>selected.hunger,'no benefit')
   used[selected]=true; parent.inventory[selected.item]=selected.qty-1; child.needs.hunger=nextHunger; parent.task=nil
   return {kind='parentFeed',parentId=parent.personId,childId=child.personId,item=selected.item,tick=tick,quantity=1,hungerBefore=selected.hunger,hungerAfter=nextHunger}
  end)
 end
end

return Person
