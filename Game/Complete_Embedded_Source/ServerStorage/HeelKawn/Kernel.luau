-- Kernel: wires the three kernel layers into a cyclical feedback loop.
--
-- The feedback loop is the heart of HeelKawn's architecture:
--   Action -> WorldPersistence (execute) -> WorldMemory (store) -> WorldMeaning (interpret)
--   -> back to WorldPersistence (consequences)
--
-- This module handles the wiring so that:
--   1. Every action executed by WorldPersistence is stored in WorldMemory
--   2. Every stored action is interpreted by WorldMeaning
--   3. Interpretations can feed consequences back through WorldPersistence
--   4. No circular dependency issues (event-driven, task.spawn isolated)
--
-- The main simulation script (HeelKawnWorld) requires this module to get
-- access to all three kernel layers with the feedback loop already wired.
--
-- API:
--   Kernel.WorldPersistence — the persistence engine
--   Kernel.WorldMemory     — the memory store
--   Kernel.WorldMeaning    — the meaning interpreter
--   Kernel.init(tick)      — initialize with current tick
--   Kernel.updateTick(tick) — sync tick across all layers
--   Kernel.updateFrashokereti(globalAsha) — update Frashokereti tracking

local ServerStorage = game:GetService("ServerStorage")

local WorldPersistence = require(ServerStorage.HeelKawn.WorldPersistence)
local WorldMemory = require(ServerStorage.HeelKawn.WorldMemory)
local WorldMeaning = require(ServerStorage.HeelKawn.WorldMeaning)

-- ============================================================
-- DEPENDENCY INJECTION
-- ============================================================
-- WorldMeaning needs to query WorldMemory and feed consequences to
-- WorldPersistence. We inject these to avoid circular require() calls.

WorldMeaning.setWorldMemory(WorldMemory)
WorldMeaning.setWorldPersistence(WorldPersistence)

-- ============================================================
-- FEEDBACK LOOP WIRING
-- ============================================================
-- Wire 1: WorldPersistence -> WorldMemory
-- When an action is executed, store it as a structured memory unit.
-- This is the "FACTUAL EVENT -> MEMORY" step in the causal chain.

local function extractActorName(actor)
	if not actor then return "unknown" end
	if type(actor) == "string" then return actor end
	if actor.fullName then return actor:fullName() end
	return tostring(actor)
end

WorldPersistence.onActionExecuted(function(result)
	WorldMemory.storeMemoryUnit({
		tick = result.tick,
		type = result.actionType,
		actor = result.actorName or extractActorName(result.actor),
        actorIdentity=result.actorIdentity, position=result.actorPosition, success=result.success,
		description = result.reason or (result.params and result.params.logMessage) or result.actionType,
		metadata = result.effects or {},
		alignment = (result.effects and result.effects.alignmentDelta) or 0,
		category = (result.effects and result.effects.category) or result.actionType,
	})
end)

-- Wire 2: WorldPersistence -> WorldMeaning
-- When an action is executed, interpret its significance.
-- This is the "MEMORY -> CONSEQUENCE -> FUTURE DECISION" step.
-- Consequences are generated but NOT automatically re-executed (to prevent
-- infinite loops). The main script or specific systems can choose to act
-- on interpretation results.

WorldPersistence.onActionExecuted(function(result)
	if not result.success then return end

	-- Only interpret non-consequence actions to prevent feedback loops
	if result.params and result.params.isConsequence then return end

	local meaning = WorldMeaning.evaluateAction(result)
	-- meaning is emitted to WorldMeaning's own listeners
	-- downstream systems (narrative engine, UI, etc.) can subscribe via WorldMeaning.onInterpretation
	-- The main script can also query interpretations for decision-making
	end)

-- ============================================================
-- TICK SYNCHRONIZATION
-- ============================================================
-- All three layers need to know the current simulation tick.
-- The main script calls updateTick() each tick to keep them in sync.

local Kernel = {}

Kernel.WorldPersistence = WorldPersistence
Kernel.WorldMemory = WorldMemory
Kernel.WorldMeaning = WorldMeaning

function Kernel.init(tick)
	tick = tick or 0
	WorldPersistence.setTick(tick)
end

function Kernel.updateTick(tick)
	WorldPersistence.setTick(tick)
end

-- ============================================================
-- FRASHOKERETI UPDATE
-- ============================================================
-- Convenience method: update Frashokereti tracking and log if achieved.

function Kernel.updateFrashokereti(globalAsha)
	local achieved = WorldPersistence.updateFrashokereti(globalAsha)
	if achieved then
		WorldMemory.recordNarrativeBeat(
			WorldPersistence.getTick(),
			"Frashokereti is at hand — Asha triumphs and Druj dissolves",
			{ category = "frashokereti", globalAsha = globalAsha }
		)
	end
	return achieved
end

-- ============================================================
-- WORLD STATE SYNC
-- ============================================================
-- Sync world state across all kernel layers.

function Kernel.setWorldState(state)
	WorldPersistence.setWorldState(state)
	WorldMemory.setWorldState(state)
end

return Kernel