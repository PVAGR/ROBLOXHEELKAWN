-- WorldPersistence: The immutable, deterministic law of the world.
-- Maps to Asha — the fundamental structure of reality itself.
-- All physical and logical actions flow through this engine.
-- Frashokereti = the final stable state toward which the engine evolves.
--
-- Philosophical role: God / Ultimate Source / Asha
--   - Enforces fundamental rules of cause and effect
--   - Ensures world remains consistent over time
--   - Guarantees physical and logical execution of actions
--   - Frashokereti = the final, stable state toward which the persistence engine evolves
--
-- Cyclical feedback loop position: FIRST LAYER
--   Action → WorldPersistence (execute) → WorldMemory (store) → WorldMeaning (interpret) → back to WorldPersistence (consequences)
--
-- API:
--   WorldPersistence.executeAction(actor, actionType, params) → result
--   WorldPersistence.registerAction(actionType, handler)
--   WorldPersistence.updateFrashokereti(globalAsha) → achieved (bool)
--   WorldPersistence.getFrashokeretiState() → frashokeretiState
--   WorldPersistence.setFrashokeretiThreshold(value)
--   WorldPersistence.setWorldState(state) / getWorldState()
--   WorldPersistence.onActionExecuted(callback) — subscribe to action events for feedback loop
--   WorldPersistence.getTick() / setTick(tick)

local WorldPersistence = {}

-- ============================================================
-- EVENT SYSTEM (forward declaration — used by executeAction)
-- ============================================================
-- Listeners are notified after every action execution. This is the
-- mechanism that connects WorldPersistence → WorldMemory → WorldMeaning.
-- Uses task.spawn so listeners cannot block or deadlock the engine.
-- Declared here (before executeAction) so the closure captures the
-- correct upvalue, not a global.

local actionListeners = {}
local actionLog = {}
local ACTION_LOG_MAX = 200
local logAction  -- forward declaration (called by executeAction, defined below)

function WorldPersistence.onActionExecuted(callback)
	table.insert(actionListeners, callback)
end

-- ============================================================
-- ACTION REGISTRY
-- ============================================================
-- Each action type is registered with a handler containing:
--   validate(actor, params) → (valid: bool, reason: string)
--   execute(actor, params) → result table
-- The engine calls validate first. If validation fails, execution is skipped.
-- This is the cause-and-effect enforcement: no action executes unless its
-- preconditions are met. The engine itself is deterministic — the same
-- action with the same state always produces the same validation result.

local actionHandlers = {}

-- DEBUG: track registration calls
WorldPersistence._debugRegCount = 0
WorldPersistence._debugRegTypes = {}

-- Register a handler for an action type.
-- handler = { validate = function(actor, params) -> bool, string,
--             execute = function(actor, params) -> result table }
function WorldPersistence.registerAction(actionType, handler)
	actionHandlers[actionType] = handler
	WorldPersistence._debugRegCount += 1
	table.insert(WorldPersistence._debugRegTypes, actionType)
end

-- Check if an action type is registered.
function WorldPersistence.isActionRegistered(actionType)
	return actionHandlers[actionType] ~= nil
end

-- ============================================================
-- ACTION EXECUTION ENGINE
-- ============================================================
-- The central API. All physical/logical actions flow through here.
-- This is the deterministic law of the world: every action is validated
-- before execution, and the result is structured for downstream consumption
-- by WorldMemory (storage) and WorldMeaning (interpretation).
--
-- Result structure:
--   {
--     success   = bool,       — did the action succeed?
--     reason    = string,     — failure reason (if success = false)
--     actionType = string,    — what action was attempted
--     actor     = ref,        — who/what performed the action
--     params    = table,      — parameters of the action
--     effects   = table,      — what changed (for WorldMemory to store)
--     tick      = number,     — simulation tick when executed
--   }

local currentTick = 0

function WorldPersistence.setTick(tick)
	currentTick = tick
end

function WorldPersistence.getTick()
	return currentTick
end

function WorldPersistence.executeAction(actor, actionType, params)
	params = params or {}

	local handler = actionHandlers[actionType]
	if not handler then
		local result = {
			success = false,
			reason = "Unknown action type: " .. tostring(actionType),
			actionType = actionType,
			actor = actor,
			params = params,
			effects = {},
			tick = currentTick,
		}
		return result
	end

	-- Phase 1: Validation — cause-and-effect enforcement
	-- The engine guarantees that no action executes unless its preconditions are met.
	if handler.validate then
		local valid, reason = handler.validate(actor, params)
		if not valid then
			return {
				success = false,
				reason = reason or "Validation failed",
				actionType = actionType,
				actor = actor,
				params = params,
				effects = {},
				tick = currentTick,
			}
		end
	end

	-- Phase 2: Execution — deterministic action application
	-- The handler applies the effects and returns a result describing what changed.
	local execResult
	if handler.execute then
		execResult = handler.execute(actor, params)
	else
		execResult = { success = true }
	end

	-- Normalize the result into the standard structure
	if type(execResult) ~= "table" then
		execResult = { success = execResult or false }
	end
	if execResult.success == nil then
		execResult.success = true
	end

	local result = {
		success = execResult.success,
		reason = execResult.reason,
		actionType = actionType,
		actor = actor,
		params = params,
		effects = execResult.effects or {},
		tick = currentTick,
	}

    if type(actor)=="table" then
        result.actorIdentity=actor.identityKey
        if actor.fullName then result.actorName=actor:fullName() end
        local root=actor.model and actor.model.PrimaryPart
        if root then local pos=root.Position; result.actorPosition={x=pos.X,y=pos.Y,z=pos.Z} end
    end
    -- Phase 3: Event emission — notify listeners for the feedback loop
	-- WorldMemory will listen to store the action; WorldMeaning will listen
	-- to interpret its significance. This decouples the layers.
	for _, listener in ipairs(actionListeners) do
		task.spawn(function()
			listener(result)
		end)
	end

	-- Phase 4: Audit trail — log to internal action log for debugging
	logAction(result)

	return result
end

-- ============================================================
-- FRASHOKERETI TRACKING
-- ============================================================
-- Frashokereti is the ultimate endgame: the moment when Asha is fully
-- actualized and Druj is dissolved. The persistence engine monitors the
-- global Asha level and tracks progress toward this final stable state.
--
-- The threshold is intentionally high — it requires sustained, collective
-- effort across the entire community. This is not a personal achievement;
-- it is a civilizational one.

local frashokeretiState = {
	globalAsha = 0,       -- current sum of all living beings' alignment
	threshold = 5000,     -- target global Asha for Frashokereti (configurable)
	progress = 0,         -- 0.0 to 1.0 progress toward threshold
	achieved = false,     -- has Frashokereti been reached?
	achievedTick = nil,   -- tick when Frashokereti was achieved (if achieved)
}

-- Update the global Asha level and check Frashokereti progress.
-- Returns true if Frashokereti was just achieved (first time only).
function WorldPersistence.updateFrashokereti(globalAsha)
	frashokeretiState.globalAsha = globalAsha
	frashokeretiState.progress = math.clamp(globalAsha / frashokeretiState.threshold, 0, 1)

	if not frashokeretiState.achieved and globalAsha >= frashokeretiState.threshold then
		frashokeretiState.achieved = true
		frashokeretiState.achievedTick = currentTick
		return true  -- Frashokereti achieved!
	end
	return false
end

function WorldPersistence.getFrashokeretiState()
	-- Return a copy to prevent external mutation
	return {
		globalAsha = frashokeretiState.globalAsha,
		threshold = frashokeretiState.threshold,
		progress = frashokeretiState.progress,
		achieved = frashokeretiState.achieved,
		achievedTick = frashokeretiState.achievedTick,
	}
end

function WorldPersistence.setFrashokeretiThreshold(value)
	frashokeretiState.threshold = value
end

-- Reset Frashokereti tracking to a fresh, un-achieved state.
-- Used by tests (so repeated runs are idempotent) and when starting
-- a brand-new world.
function WorldPersistence.resetFrashokereti()
	frashokeretiState.globalAsha = 0
	frashokeretiState.progress = 0
	frashokeretiState.achieved = false
	frashokeretiState.achievedTick = nil
end

-- ============================================================
-- WORLD STATE MANAGEMENT
-- ============================================================
-- The persistence engine maintains a reference to the world's current
-- state. This is the authoritative snapshot that other layers can query.

local worldState = {
	tick = 0,
	year = 1,
	season = "Spring",
	day = 1,
	population = 0,
	stockpile = { wood = 0, stone = 0, food = 0 },
	stage = 0,
	communityAsha = 0,
}

function WorldPersistence.setWorldState(state)
	for k, v in pairs(state) do
		worldState[k] = v
	end
end

function WorldPersistence.getWorldState()
	return worldState
end

-- ============================================================
-- ACTION LOG (debugging / audit trail)
-- ============================================================
-- A ring buffer of recent action results for debugging and inspection.
-- This is separate from WorldMemory's chronicle — this is the engine's
-- internal audit trail of what it executed and why.

logAction = function(result)
	if WorldPersistence.reasoningEvent then WorldPersistence.reasoningEvent(result) end
	table.insert(actionLog, result)
	if #actionLog > ACTION_LOG_MAX then
		table.remove(actionLog, 1)
	end
end

-- Get recent action results for debugging.
function WorldPersistence.getRecentActions(count)
	count = count or 20
	local start = math.max(1, #actionLog - count + 1)
	local results = {}
	for i = start, #actionLog do
		table.insert(results, actionLog[i])
	end
	return results
end

function WorldPersistence.getActionLogCount()
	return #actionLog
end

-- ============================================================
-- SAVE/LOAD SUPPORT
-- ============================================================
-- Exports the full internal state for DataStore persistence.
-- This includes the Frashokereti tracking state and current tick.

function WorldPersistence.exportState()
	return {
		currentTick = currentTick,
		frashokeretiState = {
			globalAsha = frashokeretiState.globalAsha,
			threshold = frashokeretiState.threshold,
			progress = frashokeretiState.progress,
			achieved = frashokeretiState.achieved,
			achievedTick = frashokeretiState.achievedTick,
		},
	}
end

-- Imports state from a saved data table. Restores Frashokereti tracking
-- and current tick.
function WorldPersistence.importState(state)
	if not state then return end
	if state.currentTick then
		currentTick = state.currentTick
	end
	if state.frashokeretiState then
		frashokeretiState.globalAsha = state.frashokeretiState.globalAsha or 0
		frashokeretiState.threshold = state.frashokeretiState.threshold or 5000
		frashokeretiState.progress = state.frashokeretiState.progress or 0
		frashokeretiState.achieved = state.frashokeretiState.achieved or false
		frashokeretiState.achievedTick = state.frashokeretiState.achievedTick
	end
	print(string.format("[WorldPersistence] Imported state: tick=%d, Frashokereti achieved=%s",
		currentTick, tostring(frashokeretiState.achieved)))
end

return WorldPersistence