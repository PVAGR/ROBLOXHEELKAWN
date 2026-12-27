-- =====================================================================
-- HeelKawn ConstructionMindTest — C2 verification fixture
-- =====================================================================
-- A CONTROLLED TEST for the ConstructionMind planning engine: the
-- reasoning layer that turns functional goals into single-component
-- plans. Proves: pure sizing helpers, evaluation predicates, bounded
-- site assessment (happy path, barrier reporting, rejected-site
-- memory), deterministic single-action planning, affordability gating,
-- and a live plan→place→complete→re-plan loop that measurably improves
-- the site's functional evaluation.
--
-- Run in Studio edit mode only (injects its own test resource pool so
-- the live settlement stockpile is never touched):
--   local report = require(ServerStorage.HeelKawn.ConstructionMindTest).run()
-- The test cleans up all construction state and visuals when it finishes.
-- =====================================================================

local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Construction = require(ServerStorage.HeelKawn.Construction)
local ConstructionMind = require(ServerStorage.HeelKawn.ConstructionMind)

local ConstructionMindTest = {}

local function check(report, name, ok, detail)
	table.insert(report.checks, { name = name, passed = ok and true or false, detail = detail or "" })
	if ok then report.passed += 1 else report.failed += 1 end
	return ok
end

function ConstructionMindTest.run()
	local report = { passed = 0, failed = 0, checks = {} }

	-- ---- Controlled resource pool (test fixture, not the live stockpile) ----
	local pool = { wood = 600, stone = 240 }
	local spent = { wood = 0, stone = 0 }
	Construction.init()
	Construction.setResourceProvider({
		canConsume = function(cost)
			for resource, amount in pairs(cost) do
				if (pool[resource] or 0) < amount then return false end
			end
			return true
		end,
		consume = function(cost)
			for resource, amount in pairs(cost) do
				pool[resource] = (pool[resource] or 0) - amount
				spent[resource] = (spent[resource] or 0) + amount
			end
		end,
	})

	-- ==== 1. Pure sizing helpers (no world state) ==== --
	check(report, "initialHabitationArea(1) == 128",
		ConstructionMind.initialHabitationArea(1) == 128,
		"got " .. tostring(ConstructionMind.initialHabitationArea(1)))
	check(report, "initialHabitationArea(4) == 320",
		ConstructionMind.initialHabitationArea(4) == 320,
		"got " .. tostring(ConstructionMind.initialHabitationArea(4)))
	check(report, "initialHabitationArea(100) capped at 768",
		ConstructionMind.initialHabitationArea(100) == 768,
		"got " .. tostring(ConstructionMind.initialHabitationArea(100)))
	check(report, "initialHabitationArea(nil) defaults to household 1",
		ConstructionMind.initialHabitationArea(nil) == 128,
		"got " .. tostring(ConstructionMind.initialHabitationArea(nil)))
	check(report, "targetWalkArea(64) floors at 48",
		ConstructionMind.targetWalkArea(64) == 48,
		"got " .. tostring(ConstructionMind.targetWalkArea(64)))
	check(report, "targetWalkArea(200) == 140",
		ConstructionMind.targetWalkArea(200) == 140,
		"got " .. tostring(ConstructionMind.targetWalkArea(200)))

	-- ==== 2. Evaluation predicates (synthetic evidence) ==== --
	local goodEv = { coverage = 1, floor = 1, walls = 1, openSides = 1, accessible = true, walkArea = 100 }
	local badCoverage = { coverage = 0.5, floor = 1, walls = 1, openSides = 1, accessible = true, walkArea = 100 }
	local adequateEv = { score = 1, coverage = 1, floor = 1, walls = 1, areaRatio = 1, openSides = 1, accessible = true, walkArea = 100 }
	local weakEv = { score = 0.1, coverage = 1, floor = 1, walls = 1, areaRatio = 1, openSides = 1, accessible = true, walkArea = 100 }
	local residenceEv = {
		score = 1, coverage = 1, floor = 1, walls = 1, areaRatio = 1, openSides = 1,
		accessible = true, walkArea = 100, footprintArea = 256, doorCount = 1,
		entrance = { kind = "door" },
	}
	local noDoorEv = { score = 1, coverage = 1, floor = 1, walls = 1, areaRatio = 1, openSides = 1,
		accessible = true, walkArea = 100, footprintArea = 256, doorCount = 0, entrance = nil }
	check(report, "isUsable(nil) is falsy", not ConstructionMind.isUsable(nil))
	check(report, "isUsable accepts complete evidence", ConstructionMind.isUsable(goodEv) == true)
	check(report, "isUsable rejects low coverage", ConstructionMind.isUsable(badCoverage) == false)
	check(report, "isAdequate accepts strong evidence", ConstructionMind.isAdequate(adequateEv, 0.5) == true)
	check(report, "isAdequate rejects weak score", ConstructionMind.isAdequate(weakEv, 0.5) == false)
	check(report, "isResidence requires a door entrance",
		ConstructionMind.isResidence(residenceEv, 0.5) == true and ConstructionMind.isResidence(noDoorEv, 0.5) == false)

	-- ==== 3. Bounded site assessment on real terrain ==== --
	local anchors = {
		Vector3.new(0, 30, 0), Vector3.new(48, 30, 0), Vector3.new(-48, 30, 0),
		Vector3.new(0, 30, 48), Vector3.new(0, 30, -48), Vector3.new(64, 30, 64),
		Vector3.new(-64, 30, -64),
	}
	local best, assessReason = nil, nil
	for _, anchor in ipairs(anchors) do
		local result = ConstructionMind.assess(anchor, 4, nil, {}, 5000, nil, nil, nil, nil)
		if result and result.best then best = result.best break end
		assessReason = result and result.reason or "assess returned nothing"
	end

	if not check(report, "assess finds a viable shelter site near an anchor", best ~= nil,
		best and ("grid " .. tostring(best.grid) .. " at " .. math.floor(best.x) .. "," .. math.floor(best.z)) or tostring(assessReason)) then
		-- No terrain-dependent test can run without a site; clean up and stop.
		Construction.clearAll()
		local folder = Workspace:FindFirstChild("ConstructionComponents")
		if folder then folder.Parent = nil end
		return report
	end
	check(report, "assessed site carries complete geometry fields",
		type(best.x) == "number" and type(best.z) == "number" and type(best.hx) == "number"
			and type(best.hz) == "number" and type(best.groundY) == "number",
		("x=%s z=%s hx=%s hz=%s groundY=%s"):format(tostring(best.x), tostring(best.z), tostring(best.hx), tostring(best.hz), tostring(best.groundY)))
	check(report, "assessed site sizes to the household need",
		best.neededArea == ConstructionMind.initialHabitationArea(4) and best.grid == 8,
		("neededArea=" .. tostring(best.neededArea) .. " grid=" .. tostring(best.grid)))

	-- Barrier reporting: every candidate site refused by the host validator.
	local blocked = ConstructionMind.assess(Vector3.new(0, 30, 0), 4, nil, {}, 5000,
		function() return false end, nil, nil, nil)
	check(report, "assess reports barriers when every site is refused",
		blocked and blocked.best == nil and blocked.reason ~= nil
			and (blocked.barriers or {})["occupied or conflicting site"] ~= nil,
		tostring(blocked and blocked.reason))

	-- Rejected-site memory: a recently refused site is not re-picked.
	local tick = 5000
	local shifted = ConstructionMind.assess(Vector3.new(0, 30, 0), 4,
		{ x = best.x, z = best.z, tick = tick }, {}, tick, nil, nil, nil, nil)
	local shiftedOk = shifted == nil
		or (shifted.best == nil)
		or (math.abs(shifted.best.x - best.x) >= 3 or math.abs(shifted.best.z - best.z) >= 3)
	check(report, "assess skips a recently rejected site", shiftedOk,
		shifted and shifted.best and ("moved to " .. math.floor(shifted.best.x) .. "," .. math.floor(shifted.best.z)) or "no alternative site")

	-- ==== 4. Deterministic single-action planning ==== --
	local canAffordAll = function() return true end
	local action1, trace1 = ConstructionMind.planNextAction("Tester", best, canAffordAll, true, nil, nil, nil)
	local planOk = action1 ~= nil and (action1.kind == "place" or action1.kind == "finish")
		and type(action1.type) == "string" and typeof(action1.position) == "Vector3"
	check(report, "planNextAction returns a legal next action", planOk,
		action1 and (action1.kind .. " " .. action1.type) or "no plan returned")
	if action1 and action1.kind == "place" then
		local ok, why = Construction.validatePlacement(action1.type, action1.position, action1.rotationY)
		check(report, "planned placement passes the real validator", ok, tostring(why))
	else
		check(report, "planned placement passes the real validator", true, "finish action needs no new placement")
	end
	local action2 = ConstructionMind.planNextAction("Tester", best, canAffordAll, false, nil, nil, nil)
	check(report, "planning is deterministic for the same person and world",
		action2 ~= nil and action1 ~= nil and action2.kind == action1.kind and action2.type == action1.type
			and (action2.position - action1.position).Magnitude < 0.01 and action2.rotationY == action1.rotationY,
		action2 and (action2.type .. " vs " .. action1.type) or "second call returned no plan")
	check(report, "planning trace records attempts and accepted candidates",
		trace1 ~= nil and (trace1.attempts or 0) > 0 and (trace1.accepted or 0) > 0,
		trace1 and ("attempts=" .. trace1.attempts .. " accepted=" .. trace1.accepted) or "no trace")
	local cannotAfford = function() return false end
	local gated = ConstructionMind.planNextAction("Tester", best, cannotAfford, false, nil, nil, nil)
	check(report, "unaffordable plans are gated", gated == nil, gated and ("leaked " .. gated.type) or "gated")

	-- ==== 5. Plan→place→complete→re-plan loop improves the site ==== --
	local baseline = ConstructionMind.evaluateSite(best)
	local baselineScore = baseline and baseline.score or 0
	local baselineFloor = baseline and baseline.floor or 0
	local placed, failures = 0, {}
	for iteration = 1, 14 do
		local plan = ConstructionMind.planNextAction("Tester", best, canAffordAll, false, nil, nil, nil)
		if not plan then break end
		local id
		if plan.kind == "place" then
			local res = Construction.placeComponent("Tester", plan.type, plan.position, plan.rotationY)
			if not res or not res.success then
				table.insert(failures, plan.type .. ": " .. tostring(res and res.reason))
				break
			end
			id = res.id
		else
			id = plan.componentId
		end
		-- Complete the component so later plans can rest on it.
		local complete = false
		for _ = 1, 6 do
			local rec = id and Construction.getComponent(id)
			if not rec or rec.progress >= 1 then complete = rec ~= nil break end
			Construction.advanceProgress(id, 0.34)
		end
		if complete then placed += 1 else
			table.insert(failures, "could not complete " .. tostring(plan.type))
			break
		end
	end
	local finalEval = ConstructionMind.evaluateSite(best)
	local finalScore = finalEval and finalEval.score or 0
	local finalFloor = finalEval and finalEval.floor or 0
	check(report, "plan-execute loop places and completes components", placed >= 5,
		("placed=" .. placed .. (failures[1] and (" first failure: " .. failures[1]) or "")))
	check(report, "site functional score improves through the loop",
		finalScore > baselineScore + 0.01,
		("score " .. string.format("%.3f", baselineScore) .. " → " .. string.format("%.3f", finalScore)))
	check(report, "site gains walkable floor through the loop",
		finalFloor > baselineFloor,
		("floor " .. string.format("%.3f", baselineFloor) .. " → " .. string.format("%.3f", finalFloor)))

	-- ==== 6. Cleanup ==== --
	Construction.clearAll()
	local folder = Workspace:FindFirstChild("ConstructionComponents")
		if folder then folder.Parent = nil end
	check(report, "cleanup restores empty construction state", Construction.count() == 0,
		"remaining=" .. tostring(Construction.count()))
	report.spent = spent
	return report
end

local function architectureChoiceTest()
 local p={identityKey="TestArchitect",architectureAmbition=function() return {roofStyle="pitched",wallStyle="oak_frame",windowStyle="mullioned",foundationStyle="stone_plinth"} end}
 local a=ConstructionMind.chooseArchitecture(p,{materialTier="stone"},{})
 assert(a.roofStyle=="pitched" and a.foundationStyle=="stone_plinth","architecture ambition should influence choice")
end
architectureChoiceTest()
return ConstructionMindTest