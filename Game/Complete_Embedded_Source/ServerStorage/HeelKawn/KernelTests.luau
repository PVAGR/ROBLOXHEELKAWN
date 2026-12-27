-- KernelTests: integration tests for the Three-Kernel Architecture.
-- Verifies the cyclical feedback loop works end-to-end:
--   Action -> WorldPersistence (execute) -> WorldMemory (store) -> WorldMeaning (interpret)
--
-- Run via: require(script).run() from a server script or execute_luau.
-- Returns { passed = N, failed = N, results = { ... } }

local ServerStorage = game:GetService("ServerStorage")

local Kernel = require(ServerStorage.HeelKawn.Kernel)
local WorldPersistence = Kernel.WorldPersistence
local WorldMemory = Kernel.WorldMemory
local WorldMeaning = Kernel.WorldMeaning

local KernelTests = {}

-- Unique suffix per run so repeated runs in the same session don't
-- accumulate records and break count-based assertions (idempotency).
local runCounter = 0
local currentUid = "R0"
local function uname(base)
	return base .. "_" .. currentUid
end

-- ============================================================
-- TEST FRAMEWORK
-- ============================================================

local function assertEqual(actual, expected, message)
	if actual ~= expected then
		return false, string.format("%s: expected %s, got %s", message or "assertion", tostring(expected), tostring(actual))
	end
	return true
end

local function assertNotNil(value, message)
	if value == nil then
		return false, (message or "expected non-nil value") .. " but got nil"
	end
	return true
end

local function assertTrue(value, message)
	if not value then
		return false, message or "expected true"
	end
	return true
end

local function assertFalse(value, message)
	if value then
		return false, message or "expected false"
	end
	return true
end

-- ============================================================
-- TEST CASES
-- ============================================================

-- Test 1: WorldPersistence executes a registered action successfully
local function testActionExecution()
	WorldPersistence.registerAction("test_action", {
		validate = function(actor, params)
			if not actor then return false, "actor required" end
			return true
		end,
		execute = function(actor, params)
			return {
				success = true,
				effects = { alignmentDelta = 5, category = "test" },
				reason = "test action executed",
			}
		end,
	})

	WorldPersistence.setTick(42)
	local result = WorldPersistence.executeAction("TestActor", "test_action", { foo = "bar" })

	local ok, err = assertTrue(result.success, "action should succeed")
	if not ok then return ok, err end

	ok, err = assertEqual(result.tick, 42, "tick should match")
	if not ok then return ok, err end

	ok, err = assertEqual(result.actionType, "test_action", "actionType should match")
	if not ok then return ok, err end

	ok, err = assertEqual(result.effects.alignmentDelta, 5, "effects should contain alignmentDelta")
	if not ok then return ok, err end

	return true
end

-- Test 2: WorldPersistence rejects an unregistered action
local function testUnknownAction()
	WorldPersistence.setTick(1)
	local result = WorldPersistence.executeAction("TestActor", "nonexistent_action_xyz", {})

	local ok, err = assertFalse(result.success, "unknown action should fail")
	if not ok then return ok, err end

	ok, err = assertTrue(string.find(result.reason or "", "Unknown") ~= nil, "reason should mention Unknown")
	if not ok then return ok, err end

	return true
end

-- Test 3: WorldPersistence validation prevents execution
local function testValidationFailure()
	WorldPersistence.registerAction("test_validated", {
		validate = function(actor, params)
			if not params or not params.allowed then
				return false, "not allowed"
			end
			return true
		end,
		execute = function(actor, params)
			return { success = true, effects = {} }
		end,
	})

	-- Without the 'allowed' flag, validation should fail
	local result = WorldPersistence.executeAction("TestActor", "test_validated", {})
	local ok, err = assertFalse(result.success, "should fail validation")
	if not ok then return ok, err end

	ok, err = assertEqual(result.reason, "not allowed", "reason should be 'not allowed'")
	if not ok then return ok, err end

	-- With the 'allowed' flag, it should succeed
	result = WorldPersistence.executeAction("TestActor", "test_validated", { allowed = true })
	ok, err = assertTrue(result.success, "should pass validation")
	if not ok then return ok, err end

	return true
end

-- Test 4: WorldMemory stores memory units when actions are executed (feedback loop wire 1)
local function testMemoryStorage()
	-- Register a unique action type for this test to avoid interference
	WorldPersistence.registerAction("test_memory_action", {
		validate = function() return true end,
		execute = function(actor, params)
			return {
				success = true,
				effects = { alignmentDelta = 3, category = "test_memory" },
				reason = "memory test action",
			}
		end,
	})

	local beforeCount = WorldMemory.getMemoryUnitCount()

	WorldPersistence.setTick(100)
	WorldPersistence.executeAction("MemoryTestActor", "test_memory_action", {})

	-- Give task.spawn listeners time to run
	task.wait(0.1)

	local afterCount = WorldMemory.getMemoryUnitCount()
	local ok, err = assertTrue(afterCount > beforeCount, "memory unit count should increase")
	if not ok then return ok, err end

	-- Query the stored unit
	local units = WorldMemory.queryMemory({ actor = "MemoryTestActor", limit = 1 })
	ok, err = assertEqual(#units, 1, "should find 1 memory unit for MemoryTestActor")
	if not ok then return ok, err end

	ok, err = assertEqual(units[1].type, "test_memory_action", "unit type should match action type")
	if not ok then return ok, err end

	ok, err = assertEqual(units[1].tick, 100, "unit tick should match")
	if not ok then return ok, err end

	return true
end

-- Test 5: WorldMeaning interprets actions (feedback loop wire 2)
local function testMeaningInterpretation()
	-- Create a mock memory unit for a 'deliver' action (Asha-aligned, community duty)
	local mockUnit = {
		tick = 50,
		type = "deliver",
		actor = "MeaningTestActor",
		description = "delivered resources to the stockpile",
		metadata = {},
		alignment = 3,
	}

	local meaning = WorldMeaning.interpretEvent(mockUnit)

	local ok, err = assertNotNil(meaning, "interpretation result should not be nil")
	if not ok then return ok, err end

	ok, err = assertEqual(meaning.moralEvaluation, "asha", "deliver should be Asha-aligned")
	if not ok then return ok, err end

	ok, err = assertTrue(meaning.significance == "moderate" or meaning.significance == "high", "deliver should have moderate+ significance")
	if not ok then return ok, err end

	ok, err = assertTrue(#meaning.dutiesServed > 0, "deliver should serve at least one duty")
	if not ok then return ok, err end

	-- Check that community duty is served
	local hasCommunityDuty = false
	for _, duty in ipairs(meaning.dutiesServed) do
		if duty == "community" then hasCommunityDuty = true end
	end
	ok, err = assertTrue(hasCommunityDuty, "deliver should serve community duty")
	if not ok then return ok, err end

	-- Check narrative response is generated
	ok, err = assertTrue(#meaning.narrativeResponse > 0, "narrative response should not be empty")
	if not ok then return ok, err end

	-- Check alignment impact is positive for Asha action
	ok, err = assertTrue(meaning.mechanicalEffects.alignmentDelta > 0, "Asha action should have positive alignment delta")
	if not ok then return ok, err end

	return true
end

-- Test 6: WorldMeaning evaluates Druj-aligned actions negatively
local function testDrujInterpretation()
	local mockUnit = {
		tick = 60,
		type = "hoard",
		actor = "HoarderActor",
		description = "hoarding resources",
		metadata = {},
		alignment = -1,
	}

	local meaning = WorldMeaning.interpretEvent(mockUnit)

	local ok, err = assertEqual(meaning.moralEvaluation, "druj", "hoard should be Druj-aligned")
	if not ok then return ok, err end

	ok, err = assertTrue(meaning.mechanicalEffects.alignmentDelta < 0, "Druj action should have negative alignment delta")
	if not ok then return ok, err end

	return true
end

-- Test 7: End-to-end feedback loop (Action -> Store -> Interpret)
local function testEndToEndFeedbackLoop()
	-- Register a unique action for this test
	WorldPersistence.registerAction("test_e2e", {
		validate = function() return true end,
		execute = function(actor, params)
			return {
				success = true,
				effects = { alignmentDelta = 2, category = "test_e2e" },
				reason = "e2e test action",
			}
		end,
	})

	-- Set up an interpretation listener to capture the meaning result
	local capturedMeaning = nil
	WorldMeaning.onInterpretation(function(meaning)
		capturedMeaning = meaning
	end)

	local beforeMemCount = WorldMemory.getMemoryUnitCount()

	WorldPersistence.setTick(200)
	WorldPersistence.executeAction("E2EActor", "test_e2e", {})

	-- Give task.spawn listeners time to run
	task.wait(0.2)

	-- Verify memory was stored
	local ok, err = assertTrue(WorldMemory.getMemoryUnitCount() > beforeMemCount, "memory should be stored via feedback loop")
	if not ok then return ok, err end

	-- Verify the stored unit can be queried
	local units = WorldMemory.queryMemory({ actor = "E2EActor", limit = 1 })
	ok, err = assertTrue(#units > 0, "should find memory unit for E2EActor")
	if not ok then return ok, err end

	ok, err = assertEqual(units[1].type, "test_e2e", "stored unit type should match")
	if not ok then return ok, err end

	return true
end

-- Test 8: Frashokereti tracking
local function testFrashokereti()
	-- Reset tracking so repeated runs start from a clean state
	WorldPersistence.resetFrashokereti()
	-- Set a low threshold for testing
	WorldPersistence.setFrashokeretiThreshold(100)
	WorldPersistence.setTick(300)

	-- Below threshold
	local achieved = WorldPersistence.updateFrashokereti(50)
	local ok, err = assertFalse(achieved, "should not be achieved below threshold")
	if not ok then return ok, err end

	local state = WorldPersistence.getFrashokeretiState()
	ok, err = assertFalse(state.achieved, "state.achieved should be false")
	if not ok then return ok, err end

	ok, err = assertTrue(state.progress > 0 and state.progress < 1, "progress should be between 0 and 1")
	if not ok then return ok, err end

	-- At threshold
	achieved = WorldPersistence.updateFrashokereti(100)
	ok, err = assertTrue(achieved, "should be achieved at threshold")
	if not ok then return ok, err end

	state = WorldPersistence.getFrashokeretiState()
	ok, err = assertTrue(state.achieved, "state.achieved should be true")
	if not ok then return ok, err end

	ok, err = assertEqual(state.achievedTick, 300, "achievedTick should match current tick")
	if not ok then return ok, err end

	-- Already achieved — should not re-trigger
	achieved = WorldPersistence.updateFrashokereti(200)
	ok, err = assertFalse(achieved, "should not re-trigger after already achieved")
	if not ok then return ok, err end

	-- Reset threshold for production use
	WorldPersistence.setFrashokeretiThreshold(5000)

	return true
end

-- Test 9: WorldMemory narrative beats and personal history
local function testNarrativeBeatsAndHistory()
	-- Record a narrative beat
	local beatId = WorldMemory.recordNarrativeBeat(500, "The Great Drought began", { category = "crisis" })
	local ok, err = assertNotNil(beatId, "narrative beat ID should not be nil")
	if not ok then return ok, err end

	local beats = WorldMemory.getNarrativeBeats(10)
	ok, err = assertTrue(#beats > 0, "should have at least 1 narrative beat")
	if not ok then return ok, err end

	-- Record an oath
	local oathId = WorldMemory.recordOath(uname("OathKeeper"), uname("OathTarget"), 510, "I will protect the settlement")
	ok, err = assertNotNil(oathId, "oath ID should not be nil")
	if not ok then return ok, err end

	local oaths = WorldMemory.getOaths(uname("OathKeeper"))
	ok, err = assertEqual(#oaths, 1, "should have 1 oath for OathKeeper")
	if not ok then return ok, err end

	ok, err = assertEqual(oaths[1].description, "I will protect the settlement", "oath description should match")
	if not ok then return ok, err end

	-- Record a debt
	local debtId = WorldMemory.recordDebt(uname("Debtor"), uname("Creditor"), 520, "Owes 10 wood")
	ok, err = assertNotNil(debtId, "debt ID should not be nil")
	if not ok then return ok, err end

	local debts = WorldMemory.getDebts(uname("Debtor"))
	ok, err = assertEqual(#debts, 1, "should have 1 debt for Debtor")
	if not ok then return ok, err end

	-- Record a personal memory
	local memId = WorldMemory.recordPersonalMemory(uname("Observer"), uname("ObservedTarget"), 530, "Saved my life during the flood")
	ok, err = assertNotNil(memId, "personal memory ID should not be nil")
	if not ok then return ok, err end

	local memoriesOf = WorldMemory.getMemoriesOf(uname("ObservedTarget"))
	ok, err = assertEqual(#memoriesOf, 1, "should have 1 memory of ObservedTarget")
	if not ok then return ok, err end

	-- Get full personal history
	local history = WorldMemory.getPersonalHistory(uname("OathKeeper"))
	ok, err = assertNotNil(history.oaths, "personal history should include oaths")
	if not ok then return ok, err end

	ok, err = assertEqual(#history.oaths, 1, "personal history should have 1 oath")
	if not ok then return ok, err end

	return true
end

-- Test 10: WorldMeaning community standing
local function testCommunityStanding()
	-- Record several Asha-aligned actions for a person
	for i = 1, 15 do
		WorldMemory.storeMemoryUnit({
			tick = 600 + i,
			type = "deliver",
			actor = "StandingTestActor",
			description = "delivered resources",
			category = "deliver",
			alignment = 3,
		})
	end

	local standing = WorldMeaning.getCommunityStanding("StandingTestActor")
	local ok, err = assertTrue(standing == "respected" or standing == "revered" or standing == "trusted",
		"actor with many Asha actions should have positive standing (got: " .. tostring(standing) .. ")")
	if not ok then return ok, err end

	return true
end

-- Test 11: Kernel tick synchronization
local function testTickSync()
	Kernel.updateTick(999)
	local ok, err = assertEqual(WorldPersistence.getTick(), 999, "tick should be synced to 999")
	if not ok then return ok, err end

	Kernel.updateTick(1000)
	ok, err = assertEqual(WorldPersistence.getTick(), 1000, "tick should be synced to 1000")
	if not ok then return ok, err end

	return true
end

-- Test 12: WorldMemory query filters
local function testQueryFilters()
	-- Store units with different types and ticks
	WorldMemory.storeMemoryUnit({ tick = 700, type = "forage", actor = uname("FilterTestActor"), description = "foraged berries", category = "forage", alignment = 1 })
	WorldMemory.storeMemoryUnit({ tick = 710, type = "chop", actor = uname("FilterTestActor"), description = "chopped wood", category = "chop", alignment = 1 })
	WorldMemory.storeMemoryUnit({ tick = 720, type = "deliver", actor = uname("FilterTestActor"), description = "delivered wood", category = "deliver", alignment = 3 })

	-- Filter by type
	local forageUnits = WorldMemory.queryMemory({ actor = uname("FilterTestActor"), type = "forage" })
	local ok, err = assertEqual(#forageUnits, 1, "should find 1 forage unit")
	if not ok then return ok, err end

	-- Filter by tick range
	local recentUnits = WorldMemory.queryMemory({ actor = uname("FilterTestActor"), tickMin = 710 })
	ok, err = assertEqual(#recentUnits, 2, "should find 2 units with tick >= 710")
	if not ok then return ok, err end

	-- Filter by alignment
	local highAlignment = WorldMemory.queryMemory({ actor = uname("FilterTestActor"), alignmentMin = 3 })
	ok, err = assertEqual(#highAlignment, 1, "should find 1 unit with alignment >= 3")
	if not ok then return ok, err end

	-- Limit results
	local limited = WorldMemory.queryMemory({ actor = uname("FilterTestActor"), limit = 2 })
	ok, err = assertEqual(#limited, 2, "should limit to 2 results")
	if not ok then return ok, err end

	return true
end

-- ============================================================
-- TEST RUNNER
-- ============================================================

local tests = {
	{ name = "Action execution", fn = testActionExecution },
	{ name = "Unknown action rejection", fn = testUnknownAction },
	{ name = "Validation failure", fn = testValidationFailure },
	{ name = "Memory storage via feedback loop", fn = testMemoryStorage },
	{ name = "Meaning interpretation (Asha)", fn = testMeaningInterpretation },
	{ name = "Meaning interpretation (Druj)", fn = testDrujInterpretation },
	{ name = "End-to-end feedback loop", fn = testEndToEndFeedbackLoop },
	{ name = "Frashokereti tracking", fn = testFrashokereti },
	{ name = "Narrative beats & personal history", fn = testNarrativeBeatsAndHistory },
	{ name = "Community standing", fn = testCommunityStanding },
	{ name = "Tick synchronization", fn = testTickSync },
	{ name = "Query filters", fn = testQueryFilters },
}

function KernelTests.run()
	runCounter = runCounter + 1
	currentUid = "R" .. runCounter
	local passed = 0
	local failed = 0
	local results = {}

	for _, test in ipairs(tests) do
		local ok, err = test.fn()
		if ok then
			passed = passed + 1
			table.insert(results, { name = test.name, status = "PASS" })
			print("[KernelTests] PASS: " .. test.name)
		else
			failed = failed + 1
			table.insert(results, { name = test.name, status = "FAIL", error = err })
			warn("[KernelTests] FAIL: " .. test.name .. " — " .. tostring(err))
		end
	end

	print(string.format("[KernelTests] Results: %d passed, %d failed (of %d total)", passed, failed, #tests))
	return { passed = passed, failed = failed, results = results }
end

return KernelTests