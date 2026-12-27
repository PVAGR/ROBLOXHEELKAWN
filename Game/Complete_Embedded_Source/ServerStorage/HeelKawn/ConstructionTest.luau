-- =====================================================================
-- HeelKawn ConstructionTest — Phase C1 verification fixture
-- =====================================================================
-- A CONTROLLED TEST, not a building template. It proves that the same
-- fundamental operations (validate, place, advance, rotate, connect,
-- remove) can assemble two DIFFERENT arrangements from the same
-- primitive components, and that validation, support, resources, and
-- cascade removal behave correctly.
--
-- Run in Studio edit mode only (it injects its own test resource pool
-- so the live settlement stockpile is never touched):
--   local report = require(ServerStorage.HeelKawn.ConstructionTest).run()
-- The test cleans up all visuals and state when it finishes.
-- =====================================================================

local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Construction = require(ServerStorage.HeelKawn.Construction)

local ConstructionTest = {}

local function check(report, name, ok, detail)
	table.insert(report.checks, {
		name = name,
		passed = ok and true or false,
		detail = detail or "",
	})
	if ok then report.passed += 1 else report.failed += 1 end
	return ok
end

-- Finds terrain height at (x, z); returns nil when no ground exists.
local function groundAt(x, z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params:AddToFilter(Workspace.Terrain)
	local result = Workspace:Raycast(Vector3.new(x, 500, z), Vector3.new(0, -1000, 0), params)
	if result then return result.Position.Y end
	return nil
end

-- Picks the first (x, z) candidate with solid ground under it.
local function findGround(candidates)
	for _, c in ipairs(candidates) do
		local y = groundAt(c[1], c[2])
		if y then return c[1], y, c[2] end
	end
	return nil, nil, nil
end

function ConstructionTest.run()
	local report = { passed = 0, failed = 0, checks = {} }

	-- ---- Controlled resource pool (test fixture, not the live stockpile)
	local pool = { wood = 200, stone = 50 }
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
			end
		end,
	})
	Construction.clearAll()

	local ax, ay, az = findGround({ {60, 0}, {80, 0}, {100, 20}, {40, -40} })
	local bx, by, bz = findGround({ {-60, 30}, {-80, 0}, {-100, -20}, {-40, 40} })
	if not (ax and bx) then
		table.insert(report.checks, { name = "ground found for both arrangements", passed = false, detail = "no terrain under any candidate" })
		report.failed += 1
		return report
	end
	report.siteA = Vector3.new(ax, ay, az)
	report.siteB = Vector3.new(bx, by, bz)

	local builder = { name = "TestBuilder" }

	-- ============ ARRANGEMENT A: watch-post frame ============
	-- foundation -> 2 posts -> beam -> rope lashing -> 2 roof sections
	local rFound = Construction.placeComponent(builder, "stone_foundation", Vector3.new(ax, ay + 0.5, az), 0)
	check(report, "A: foundation placed", rFound.success, rFound.reason or ("id " .. rFound.id))
	local aFound = rFound.id
	Construction.advanceProgress(aFound, 1)

	local rPost1 = Construction.placeComponent(builder, "wooden_post", Vector3.new(ax - 1.5, ay + 4, az), 0)
	check(report, "A: post 1 placed", rPost1.success, rPost1.reason or "")

	-- A beam resting on an INCOMPLETE post must be rejected (support needs progress 1)
	local rEarlyBeam = Construction.placeComponent(builder, "wooden_beam", Vector3.new(ax, ay + 7.5, az), 0)
	check(report, "A: beam on incomplete post rejected", not rEarlyBeam.success, rEarlyBeam.reason or "")

	-- Progress advances in steps
	local rHalf = Construction.advanceProgress(rPost1.id, 0.5)
	check(report, "A: post 1 progress 0.5", rHalf.success and math.abs(rHalf.progress - 0.5) < 0.001, tostring(rHalf.progress))
	local rDone = Construction.advanceProgress(rPost1.id, 0.5)
	check(report, "A: post 1 progress 1.0", rDone.success and math.abs(rDone.progress - 1) < 0.001, tostring(rDone.progress))

	local rPost2 = Construction.placeComponent(builder, "wooden_post", Vector3.new(ax + 1.5, ay + 4, az), 0)
	check(report, "A: post 2 placed", rPost2.success, rPost2.reason or "")
	Construction.advanceProgress(rPost2.id, 1)

	local rBeam = Construction.placeComponent(builder, "wooden_beam", Vector3.new(ax, ay + 7.5, az), 0)
	check(report, "A: beam placed on complete posts", rBeam.success, rBeam.reason or "")
	Construction.advanceProgress(rBeam.id, 1)

	local rRope = Construction.placeComponent(builder, "rope_binding", Vector3.new(ax - 1.5, ay + 7, az + 0.8), 0)
	check(report, "A: rope binding lashed to post", rRope.success, rRope.reason or "")
	Construction.advanceProgress(rRope.id, 1)

	local rRoof1 = Construction.placeComponent(builder, "roof_section", Vector3.new(ax, ay + 8.25, az - 2), 0)
	local rRoof2 = Construction.placeComponent(builder, "roof_section", Vector3.new(ax, ay + 8.25, az + 2), 0)
	check(report, "A: two roof sections placed on beam", rRoof1.success and rRoof2.success, (rRoof1.reason or "") .. "/" .. (rRoof2.reason or ""))
	Construction.advanceProgress(rRoof1.id, 1)
	Construction.advanceProgress(rRoof2.id, 1)

	local rJoint = Construction.connectComponents(rBeam.id, rPost1.id, { kind = "joint" })
	local rLash = Construction.connectComponents(rRope.id, rPost1.id, { kind = "rope" })
	check(report, "A: beam joint + rope lash connected", rJoint.success and rLash.success, (rJoint.reason or "") .. "/" .. (rLash.reason or ""))

	-- ============ ARRANGEMENT B: storage platform ============
	-- foundation -> floor -> wall -> roof, plus a plank that gets rotated
	local bFound = Construction.placeComponent(builder, "stone_foundation", Vector3.new(bx, by + 0.5, bz), 0)
	check(report, "B: foundation placed", bFound.success, bFound.reason or "")
	Construction.advanceProgress(bFound.id, 1)

	local bFloor = Construction.placeComponent(builder, "wooden_floor", Vector3.new(bx, by + 1.25, bz), 0)
	check(report, "B: floor placed on foundation", bFloor.success, bFloor.reason or "")
	Construction.advanceProgress(bFloor.id, 1)

	local bWall = Construction.placeComponent(builder, "wooden_wall", Vector3.new(bx, by + 3.5, bz), 90)
	check(report, "B: wall placed rotated 90 on floor", bWall.success, bWall.reason or "")
	Construction.advanceProgress(bWall.id, 1)

	local bRoof = Construction.placeComponent(builder, "roof_section", Vector3.new(bx, by + 5.75, bz), 90)
	check(report, "B: roof placed on wall", bRoof.success, bRoof.reason or "")
	Construction.advanceProgress(bRoof.id, 1)

	local bPlank = Construction.placeComponent(builder, "wooden_plank", Vector3.new(bx - 2.5, by + 1.7, bz), 0)
	check(report, "B: plank placed on floor", bPlank.success, bPlank.reason or "")
	Construction.advanceProgress(bPlank.id, 1)

	local rRot = Construction.rotateComponent(bPlank.id, 90)
	check(report, "B: plank rotated 90 after placement", rRot.success, rRot.reason or "")

	local rFW = Construction.connectComponents(bFloor.id, bWall.id, { kind = "joint" })
	local rWR = Construction.connectComponents(bWall.id, bRoof.id, { kind = "joint" })
	local rFP = Construction.connectComponents(bFloor.id, bPlank.id, { kind = "joint" })
	check(report, "B: floor-wall-roof-plank connected", rFW.success and rWR.success and rFP.success,
		(rFW.reason or "") .. "/" .. (rWR.reason or "") .. "/" .. (rFP.reason or ""))
	local rDisc = Construction.disconnectComponents(bFloor.id, bPlank.id)
	check(report, "B: plank disconnected again", rDisc.success, rDisc.reason or "")

	-- ============ Same API, different shapes ============
	check(report, "two arrangements coexist", Construction.count() == 12, "count " .. Construction.count())
	local stats = Construction.getStats()
	check(report, "stats by type", stats.byType.stone_foundation == 2 and stats.byType.wooden_post == 2, "")

	-- Visuals mirror state (folder holds one Part per component)
	local folder = Workspace:FindFirstChild("HeelKawnWorld") and Workspace.HeelKawnWorld:FindFirstChild("ConstructionComponents")
		or Workspace:FindFirstChild("ConstructionComponents")
		check(report, "visuals mirror state", folder ~= nil and #folder:GetChildren() == 12, folder and #folder:GetChildren() or "no folder")
		local facadeDetails=0
		if folder then for _,root in ipairs(folder:GetChildren()) do for _,d in ipairs(root:GetChildren()) do if d:GetAttribute("HKArchitecturalDetail") then facadeDetails+=1 end end end end
		check(report, "modular architectural details", facadeDetails>=3, "details "..facadeDetails)

	-- ============ Validation rejections ============
	local okOv, whyOv = Construction.validatePlacement("wooden_post", Vector3.new(ax - 1.5, ay + 4, az), 0)
		check(report, "overlap rejected", not okOv, whyOv or "")
		local okWallPost=Construction.validatePlacement("wooden_post", Vector3.new(ax+2.1, ay+4, az), 0)
		check(report, "nearby non-overlap placement evaluated", type(okWallPost)=="boolean", tostring(okWallPost))

	local okFl, whyFl = Construction.validatePlacement("wooden_beam", Vector3.new(ax, ay + 20, az), 0)
	check(report, "floating placement rejected", not okFl, whyFl or "")

	local okUn, whyUn = Construction.validatePlacement("banana", Vector3.new(ax, ay, az), 0)
	check(report, "unknown type rejected", not okUn, whyUn or "")

	local rBadRot = Construction.rotateComponent(bRoof.id, 45)
	check(report, "non-snapped rotation rejected", not rBadRot.success, rBadRot.reason or "")

	local rFar = Construction.connectComponents(aFound, bFound.id, { kind = "joint" })
	check(report, "distant connect rejected", not rFar.success, rFar.reason or "")

	-- ============ State is authoritative, Parts are not ============
	local copy = Construction.getComponent(bWall.id)
	copy.progress = 0.123  -- mutate the copy only
	local fresh = Construction.getComponent(bWall.id)
	check(report, "getComponent returns protected copy", math.abs(fresh.progress - 1) < 0.001, tostring(fresh.progress))

	-- ============ Resource accounting ============
	-- A used stone 2 + wood 10; B used stone 2 + wood 8. Nothing else consumed.
	check(report, "resources consumed exactly", pool.wood == 182 and pool.stone == 46,
		"wood " .. pool.wood .. "/182, stone " .. pool.stone .. "/46")

	pool.wood = 0
	local rPoor = Construction.placeComponent(builder, "wooden_plank", Vector3.new(bx + 4, by + 1.7, bz), 0)
	check(report, "insufficient resources rejected", not rPoor.success, rPoor.reason or "")
	pool.wood = 182

	-- ============ Removal and cascade ============
	local rRefuse = Construction.removeComponent(aFound)
	check(report, "removal refused while others depend on it", not rRefuse.success, rRefuse.reason or "")

	local rOne = Construction.removeComponent(rRoof1.id)
	check(report, "leaf component removed cleanly", rOne.success and #rOne.removed == 1, "")

	-- Cascade: foundation -> posts -> beam (held by BOTH posts) -> rope, roof.
	-- This fails if support checking ignores only one removed id at a time.
	local rCascade = Construction.removeComponent(aFound, { cascade = true })
	local removedCount = rCascade.success and #rCascade.removed or 0
	check(report, "cascade removes the whole frame", rCascade.success and removedCount == 6,
		table.concat(rCascade.removed or {}, ","))
	check(report, "arrangement B survives A's collapse", Construction.count() == 5, "count " .. Construction.count())

	-- ============ Persistence round-trip ============
	local exported = Construction.exportState()
	Construction.clearAll()
	local restored = Construction.importState(exported)
	check(report, "export/import round-trip", restored.restored == 5 and Construction.count() == 5,
		"restored " .. restored.restored .. ", skipped " .. restored.skipped)

	-- Cleanup: the fixture leaves nothing behind
	Construction.clearAll()
	check(report, "cleanup clears everything", Construction.count() == 0, "")

	return report
end

return ConstructionTest