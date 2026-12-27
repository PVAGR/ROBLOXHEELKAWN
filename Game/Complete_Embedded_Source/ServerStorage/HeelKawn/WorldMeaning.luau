-- WorldMeaning: the world interprets.
-- Event interpretation engine — receives events, assigns significance,
-- evaluates against hierarchy of duties, generates narrative and mechanical responses.
--
-- Philosophical role: maps to Family/Clan/Individual — the social hierarchy.
--   - INTERPRETS events, ASSIGNS VALUE, GENERATES NARRATIVE COHERENCE
--   - Forms the basis for MORAL EVALUATION
--   - Retrieves stored info from WorldMemory, interprets significance,
--     evaluates against hierarchy of duties, generates responses
--
-- Cyclical feedback loop position: THIRD LAYER
--   Action -> WorldPersistence (execute) -> WorldMemory (store) -> WorldMeaning (interpret)
--   -> back to WorldPersistence (consequences)
--
-- Hierarchy of Duties (evaluated in order, conflicts flagged):
--   1. Individual   — personal survival, self-determination
--   2. Family       — care for kin, protect bloodline
--   3. Clan         — loyalty to clan, collective welfare
--   4. Community    — stewardship of the whole settlement
--
-- API:
--   WorldMeaning.interpretEvent(memoryUnit) -> meaningResult
--   WorldMeaning.evaluateAction(actionResult) -> meaningResult
--   WorldMeaning.getCommunityStanding(personName) -> standing
--   WorldMeaning.onInterpretation(callback) — subscribe to interpretation events
--   WorldMeaning.setWorldMemory(worldMemory) — inject WorldMemory dependency
--   WorldMeaning.setWorldPersistence(worldPersistence) — inject WorldPersistence dependency

local WorldMeaning = {}

-- ============================================================
-- INTERPRETATION EVENT SYSTEM (forward declaration)
-- ============================================================
-- notifyListeners is called from interpretEvent, so it must be
-- declared before that function to be captured as an upvalue.

local interpretationListeners = {}
local notifyListeners  -- forward declaration

-- ============================================================
-- DEPENDENCY INJECTION
-- ============================================================
-- WorldMeaning queries WorldMemory for context and feeds consequences
-- back to WorldPersistence. We use injection to avoid circular requires.

local WorldMemory = nil
local WorldPersistence = nil

function WorldMeaning.setWorldMemory(wm)
	WorldMemory = wm
end

function WorldMeaning.setWorldPersistence(wp)
	WorldPersistence = wp
end

-- ============================================================
-- HIERARCHY OF DUTIES
-- ============================================================
-- Each action is evaluated against four layers of duty.
-- An action can serve multiple layers, or create conflicts between them.
-- Conflicts are the most narratively interesting — they reveal character.

local DUTY_LAYERS = {
	"individual",
	"family",
	"clan",
	"community",
}

-- ============================================================
-- ACTION SIGNIFICANCE TABLE
-- ============================================================
-- Maps action types to their default significance, moral alignment,
-- and which duty layers they primarily serve.
-- This is the baseline interpretation; context from WorldMemory can modify it.

local ACTION_SIGNIFICANCE = {
	-- Resource gathering: sustaining individual life
	forage = { significance = "low", moral = "asha", duties = { "individual" }, description = "sustaining oneself through foraging" },
	chop = { significance = "low", moral = "asha", duties = { "individual", "community" }, description = "gathering wood for the community" },
	mine = { significance = "low", moral = "asha", duties = { "individual", "community" }, description = "mining stone for tools and building" },

	-- Crafting: individual preparation
	craft = { significance = "low", moral = "asha", duties = { "individual" }, description = "crafting tools for self and community" },

	-- Delivering: sharing with community — strongly Asha-aligned
	deliver = { significance = "moderate", moral = "asha", duties = { "community" }, description = "sharing resources with the community" },

	-- Building: contributing to collective — Asha-aligned
	build = { significance = "high", moral = "asha", duties = { "community" }, description = "building for the collective welfare" },

	-- Warming: individual survival
	warm = { significance = "low", moral = "neutral", duties = { "individual" }, description = "seeking warmth to survive" },

	-- Birth: continuation of lineage — family/clan duty
	birth = { significance = "high", moral = "asha", duties = { "family", "clan" }, description = "bringing new life into the world" },

	-- Death: depends on cause
	death = { significance = "high", moral = "neutral", duties = {}, description = "a life has ended" },

	-- Social: cohesion — Asha-aligned
	friend = { significance = "moderate", moral = "asha", duties = { "individual", "clan" }, description = "forming a friendship" },
	partner = { significance = "high", moral = "asha", duties = { "family", "clan" }, description = "forming a partnership" },
	formClan = { significance = "high", moral = "asha", duties = { "clan", "community" }, description = "founding a clan" },

	-- Oaths and debts: commitment and obligation
	oath = { significance = "moderate", moral = "asha", duties = { "individual", "family" }, description = "swearing an oath" },
	debt = { significance = "moderate", moral = "neutral", duties = { "individual" }, description = "incurring a debt" },
	oath_broken = { significance = "high", moral = "druj", duties = {}, description = "breaking an oath" },

	-- Hoarding: Druj-aligned
	hoard = { significance = "moderate", moral = "druj", duties = { "individual" }, description = "hoarding resources instead of sharing" },

	-- Disease: pressure from the world
	disease = { significance = "moderate", moral = "neutral", duties = {}, description = "disease strikes" },
	disease_spread = { significance = "moderate", moral = "druj", duties = {}, description = "disease spreads" },

	-- Legend: exceptional achievement
	legend = { significance = "legendary", moral = "asha", duties = { "community" }, description = "achieving legendary status" },
}

-- ============================================================
-- INTERPRETATION ENGINE
-- ============================================================
-- The core API. Takes a memory unit (or action result) and produces
-- a meaning result that includes moral evaluation, significance,
-- narrative response, and mechanical effects.
--
-- MeaningResult structure:
--   {
--     significance       = string,   — "low" | "moderate" | "high" | "legendary"
--     moralEvaluation   = string,   — "asha" | "druj" | "neutral"
--     narrativeResponse = string,   — generated narrative text
--     mechanicalEffects = table,    — { alignmentDelta, trustDelta, ... }
--     dutyConflicts      = table,   — conflicts between duty layers
--     dutiesServed      = table,    — which duty layers were served
--     socialImpact      = string,   — how this affects social standing
--   }

-- Interpret a memory unit from WorldMemory.
function WorldMeaning.interpretEvent(memoryUnit)
	if not memoryUnit then
		return {
			significance = "low",
			moralEvaluation = "neutral",
			narrativeResponse = "",
			mechanicalEffects = {},
			dutyConflicts = {},
			dutiesServed = {},
			socialImpact = "none",
		}
	end

	-- Look up the action type in the significance table
	local actionType = memoryUnit.type or memoryUnit.actionType or "event"
	local base = ACTION_SIGNIFICANCE[actionType] or {
		significance = "low",
		moral = "neutral",
		duties = {},
		description = memoryUnit.description or "an event occurred",
	}

	-- Evaluate duty conflicts using context from WorldMemory
	local dutyConflicts = {}
	local dutiesServed = {}
	for _, duty in ipairs(base.duties or {}) do
		table.insert(dutiesServed, duty)
	end

	-- Check for oath-related context
	if WorldMemory and memoryUnit.actor then
		local actorName = memoryUnit.actor
		if type(actorName) ~= "string" and actorName.fullName then
			actorName = actorName:fullName()
		end

		-- If this person has broken oaths in the past, flag conflict
		if actionType == "oath_broken" or (memoryUnit.metadata and memoryUnit.metadata.oathBroken) then
			table.insert(dutyConflicts, {
				layer = "individual",
				description = "Personal integrity compromised by breaking an oath",
			})
		end

		-- If hoarding while having debts, flag conflict between individual and community
		if actionType == "hoard" then
			local debts = WorldMemory.getDebts and WorldMemory.getDebts(actorName) or {}
			if #debts > 0 then
				table.insert(dutyConflicts, {
					layer = "community",
					description = "Hoarding while owing debts to others",
				})
			end
		end
	end

	-- Generate narrative response
	local narrative = WorldMeaning.generateNarrative(memoryUnit, base, dutyConflicts)

	-- Determine social impact
	local socialImpact = WorldMeaning.evaluateSocialImpact(base, dutyConflicts)

	-- Calculate mechanical effects
	local mechanicalEffects = {
		alignmentDelta = WorldMeaning.calculateAlignmentImpact(base, memoryUnit),
	}

	local meaningResult = {
		significance = base.significance or "low",
		moralEvaluation = base.moral or "neutral",
		narrativeResponse = narrative,
		mechanicalEffects = mechanicalEffects,
		dutyConflicts = dutyConflicts,
		dutiesServed = dutiesServed,
		socialImpact = socialImpact,
	}

	-- Emit to interpretation listeners so downstream systems react
	notifyListeners(meaningResult)

	return meaningResult
end

-- Evaluate an action result from WorldPersistence (converts to memory unit format first).
function WorldMeaning.evaluateAction(actionResult)
	if not actionResult then return nil end

	local memoryUnit = {
		tick = actionResult.tick,
		type = actionResult.actionType,
		actor = actionResult.actor,
		description = actionResult.reason or actionResult.actionType,
		metadata = actionResult.effects or {},
		alignment = actionResult.effects and actionResult.effects.alignmentDelta or 0,
	}

	return WorldMeaning.interpretEvent(memoryUnit)
end

-- ============================================================
-- NARRATIVE GENERATION
-- ============================================================
-- Generates narrative text from the event and its interpretation.
-- This is the "story" that emerges from the interaction of systems.

function WorldMeaning.generateNarrative(memoryUnit, base, dutyConflicts)
	local actor = memoryUnit.actor or "Someone"
	if type(actor) ~= "string" and actor.fullName then
		actor = actor:fullName()
	end

	local desc = base.description or memoryUnit.description or "an event occurred"

	-- Base narrative
	local narrative = actor .. " " .. desc

	-- Add duty conflict commentary
	if #dutyConflicts > 0 then
		for _, conflict in ipairs(dutyConflicts) do
			narrative = narrative .. ". " .. conflict.description
		end
	end

	-- Add significance qualifier
	if base.significance == "legendary" then
		narrative = narrative .. ". This will be remembered for generations"
	elseif base.significance == "high" then
		narrative = narrative .. ". The community takes notice"
	end

	return narrative
end

-- ============================================================
-- SOCIAL IMPACT EVALUATION
-- ============================================================
-- Evaluates how an action affects the actor's social standing.

function WorldMeaning.evaluateSocialImpact(base, dutyConflicts)
	local moral = base.moral or "neutral"
	local sig = base.significance or "low"

	if moral == "asha" and sig == "legendary" then
		return "revered"
	elseif moral == "asha" and sig == "high" then
		return "respected"
	elseif moral == "asha" and sig == "moderate" then
		return "trusted"
	elseif moral == "druj" and sig == "high" then
		return "distrusted"
	elseif moral == "druj" and sig == "legendary" then
		return "reviled"
	elseif #dutyConflicts > 0 then
		return "questioned"
	else
		return "neutral"
	end
end

-- ============================================================
-- ALIGNMENT IMPACT CALCULATION
-- ============================================================
-- Calculates the alignment impact of an event based on its moral evaluation
-- and significance. This is the mechanical bridge between meaning and consequence.

local SIGNIFICANCE_WEIGHTS = {
	low = 1,
	moderate = 2,
	high = 5,
	legendary = 10,
}

function WorldMeaning.calculateAlignmentImpact(base, memoryUnit)
	local moral = base.moral or "neutral"
	local weight = SIGNIFICANCE_WEIGHTS[base.significance] or 1

	if moral == "asha" then
		return weight
	elseif moral == "druj" then
		return -weight
	else
		return 0
	end
end

-- ============================================================
-- COMMUNITY STANDING
-- ============================================================
-- Aggregates a person's history to determine their overall standing
-- in the community. This queries WorldMemory for the person's actions,
-- oaths, debts, and how others remember them.

function WorldMeaning.getCommunityStanding(personName)
	if not WorldMemory then return "unknown" end

	local name = type(personName) == "string" and personName or personName:fullName()

	-- Query recent actions by this person
	local actions = WorldMemory.queryMemory({ actor = name, limit = 50 })

	local ashaCount = 0
	local drujCount = 0

	for _, unit in ipairs(actions) do
		local base = ACTION_SIGNIFICANCE[unit.type]
		if base then
			if base.moral == "asha" then ashaCount += 1 end
			if base.moral == "druj" then drujCount += 1 end
		end
	end

	-- Check for broken oaths
	local oaths = WorldMemory.getOaths and WorldMemory.getOaths(name) or {}
	local brokenOaths = 0
	for _, oath in ipairs(oaths) do
		if oath.metadata and oath.metadata.broken then
			brokenOaths += 1
		end
	end

	-- Determine standing
	if brokenOaths > 0 then
		return "oathbreaker"
	elseif drujCount > ashaCount and drujCount > 5 then
		return "distrusted"
	elseif ashaCount > drujCount and ashaCount > 10 then
		return "respected"
	elseif ashaCount > 20 then
		return "revered"
	else
		return "neutral"
	end
end

-- ============================================================
-- INTERPRETATION EVENT SYSTEM (implementation)
-- ============================================================
-- Listeners are notified after every interpretation. This allows
-- downstream systems (narrative engine, UI, etc.) to react to meaning.

function WorldMeaning.onInterpretation(callback)
	table.insert(interpretationListeners, callback)
end

notifyListeners = function(meaningResult)
	for _, listener in ipairs(interpretationListeners) do
		task.spawn(function()
			listener(meaningResult)
		end)
	end
end

-- ============================================================
-- FEEDBACK LOOP CONNECTOR
-- ============================================================
-- Connects WorldMeaning to the WorldPersistence action event stream.
-- When an action is executed, WorldMeaning interprets it and can
-- feed consequences back through WorldPersistence.
-- This is called during Task 0.4 (wiring the feedback loop).

function WorldMeaning.connectToWorldPersistence(wp)
	WorldPersistence = wp
	wp.onActionExecuted(function(actionResult)
		if not actionResult.success then return end

		-- evaluateAction calls interpretEvent which calls notifyListeners,
		-- so interpretation listeners fire automatically. No need to call
		-- notifyListeners again here.
		WorldMeaning.evaluateAction(actionResult)
	end)
end

return WorldMeaning