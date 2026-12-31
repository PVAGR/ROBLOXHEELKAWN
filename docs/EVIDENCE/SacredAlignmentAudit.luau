-- SacredAlignmentAudit
-- Read-only profile-371 sacred geography, terrain, keeper and Amarith evidence audit.
-- Run from the Roblox Studio Server Command Bar:
--   require(game:GetService("ServerStorage").SacredAlignmentAudit)
-- Insert as a ModuleScript in ServerStorage for the duration of the audit.
-- This script changes no terrain, attributes, saves, or persistent instances.

local Workspace = game:GetService("Workspace")
local ServerStorage = game:GetService("ServerStorage")

local function run()
	local terrain = Workspace.Terrain
	local config = require(ServerStorage.HeelKawn.Config)
	local seed = Workspace:GetAttribute("HKWorldSeed") or config.WORLD_SEED
	local sea = 40

	local checks = {}
	local lines = {}
	local raw = { celestial = {}, amarith = {}, keepers = {}, lowlands = {}, cliffs = {} }
	local function addCheck(name, pass, detail)
		checks[#checks + 1] = { name = name, pass = pass == true, detail = detail or "" }
		lines[#lines + 1] = string.format("[%s] %s%s", pass and "PASS" or "FAIL", name, detail and (" — " .. detail) or "")
	end
	local function fmt(n) return string.format("%.2f", n) end
	local function fmtInt(n) return string.format("%d", math.floor(n + 0.5)) end
	local function v3(v) return string.format("(%.2f, %.2f, %.2f)", v.X, v.Y, v.Z) end
	local function countKeys(set)
		local n = 0
		for _ in pairs(set) do n = n + 1 end
		return n
	end

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Include
	rayParams.FilterDescendantsInstances = { terrain }
	rayParams.IgnoreWater = false
	local function terrainAt(x, z)
		return Workspace:Raycast(Vector3.new(x, 700, z), Vector3.new(0, -1200, 0), rayParams)
	end

	local colorCache = {}
	local function materialColor(material)
		local cached = colorCache[material]
		if cached then return cached end
		local text = "n/a"
		local hue, sat = 0, 0
		local ok, color = pcall(function() return terrain:GetMaterialColor(material) end)
		if ok and typeof(color) == "Color3" then
			hue, sat = color:ToHSV()
			text = string.format("rgb(%d,%d,%d) hue=%.3f sat=%.3f",
				fmtInt(color.R * 255), fmtInt(color.G * 255), fmtInt(color.B * 255), hue, sat)
		end
		cached = { text = text, hue = hue, sat = sat }
		colorCache[material] = cached
		return cached
	end
	local function materialLabel(material)
		return string.format("%s [%s]", material.Name, materialColor(material).text)
	end

	-- Expected WorldGeo: private clone with fresh profile-371 state.
	-- Never mutate the live module instance from an external Command Bar.
	local function expectedWorldGeo(half)
		local sourceModule = ServerStorage.HeelKawn:FindFirstChild("WorldGeo")
		if not sourceModule or not sourceModule:IsA("ModuleScript") then return nil, "WorldGeo ModuleScript missing" end
		local clone = Instance.new("ModuleScript")
		clone.Name = "SacredAlignmentAuditWorldGeo"
		clone.Source = sourceModule.Source
		clone.Parent = ServerStorage.HeelKawn
		local ok, module = pcall(require, clone)
		clone:Destroy()
		if not ok or type(module) ~= "table" then return nil, tostring(module) end
		local rangeOk, range = pcall(require, ServerStorage.HeelKawn.GreatRange)
		if rangeOk and type(range) == "table" and range.setExpanded then range.setExpanded(true, 371) end
		module.init(seed, { worldSize = half * 2, mainlandHalf = half, freshWorld = true })
		return module
	end

	lines[#lines + 1] = "=== SacredAlignmentAudit: HeelKawn profile 371 ==="
	lines[#lines + 1] = "Read-only. Run after Play startup completes. Timestamp=" .. tostring(os.date("%Y-%m-%d %H:%M:%S"))

	-- 1. Runtime profile state.
	local profile = Workspace:GetAttribute("HKRangeProfile")
	local half = Workspace:GetAttribute("HKMainlandHalf") or 4200
	local fresh = Workspace:GetAttribute("HKFreshWorld")
	if fresh == nil then fresh = Workspace:GetAttribute("HearthGeneration") == 0 end
	local terrainRev = terrain:GetAttribute("HeelKawnTerrainRev")
	local ready = terrain:GetAttribute("HKLargeMainlandBackgroundReady")
	local failures = terrain:GetAttribute("HKLargeMainlandBackgroundFailures")
	local policy = Workspace:GetAttribute("HKSacredGenerationPolicy")
	local sacredSeed = Workspace:GetAttribute("HKSacredGenerationSeed")
	local dreamVeilR = Workspace:GetAttribute("HeelKawnDreamVeilR")
	addCheck("Profile 371 is active", profile == 371, "HKRangeProfile=" .. tostring(profile))
	addCheck("Mainland half-extent is 4,200", half == 4200, "HKMainlandHalf=" .. tostring(half))
	addCheck("Fresh profile-371 world state", fresh == true, "HKFreshWorld=" .. tostring(fresh))
	addCheck("Terrain revision 15", terrainRev == 15, "HeelKawnTerrainRev=" .. tostring(terrainRev))
	addCheck("Large generation reports ready with zero failures", ready == true and (failures or 1) == 0,
		"ready=" .. tostring(ready) .. " failures=" .. tostring(failures))
	addCheck("Profile-371 fixed sacred generation policy is active", policy == "Profile371FixedSubseed",
		"HKSacredGenerationPolicy=" .. tostring(policy))
	addCheck("Fixed sacred generation seed is 4401", sacredSeed == 4401, "HKSacredGenerationSeed=" .. tostring(sacredSeed))

	local geo, geoError = expectedWorldGeo(half)
	if not geo then
		addCheck("Expected WorldGeo loaded", false, tostring(geoError))
		local passed, failed = 0, 0
		for _, c in ipairs(checks) do if c.pass then passed = passed + 1 else failed = failed + 1 end end
		lines[#lines + 1] = string.format("=== SUMMARY: %d passed, %d failed ===", passed, failed)
		local report = table.concat(lines, "\n")
		print(report)
		return { report = report, checks = checks, passed = passed, failed = failed, raw = raw }
	end
	addCheck("Expected WorldGeo loaded and initialized", true,
		string.format("seed=%s mainlandHalf=%s policy=%s", tostring(geo.getSeed()), tostring(geo.getMainlandHalf()), tostring(geo.getSacredGenerationPolicy())))
	local dream = geo.getDreamRegion()
	local regions = geo.getGenerationRegions()
	local function inRegion(x, z)
		for _, r in ipairs(regions) do
			if x >= r.x0 and x <= r.x1 and z >= r.z0 and z <= r.z1 then return true end
		end
		return false
	end
	addCheck("Veil radius is published from WorldGeo.getDreamRegion()", dreamVeilR == dream.veilRadius,
		"HeelKawnDreamVeilR=" .. tostring(dreamVeilR) .. " expected=" .. tostring(dream.veilRadius))
	lines[#lines + 1] = string.format("Seed=%s SacredSeed=%s SeaLevel=%s MainlandHalf=%s DreamCenter=(%s,%s) DreamRadius=%s VeilRadius=%s",
		tostring(seed), tostring(sacredSeed), tostring(sea), tostring(half),
		fmt(dream.x), fmt(dream.z), fmt(dream.radius), fmt(dream.veilRadius))

	-- 2. Suryael / Chandrael base versus terrain.
	lines[#lines + 1] = ""
	lines[#lines + 1] = "--- Celestial tree base vs terrain raycast ---"
	local celestialFolder = Workspace:FindFirstChild("HeelKawnCelestial")
	local function findModel(name)
		if not celestialFolder then return nil end
		local direct = celestialFolder:FindFirstChild(name)
		if direct and direct:IsA("Model") then return direct end
		for _, d in ipairs(celestialFolder:GetDescendants()) do
			if d:IsA("Model") and d.Name == name then return d end
		end
		return nil
	end
	local function treeBase(model)
		local best, bestY = nil, math.huge
		for _, p in ipairs(model:GetDescendants()) do
			if p:IsA("BasePart") and p.Name == "Trunk" then
				local radius = p.Size.Y * 0.5
				local halfLength = math.max(0, (p.Size.X - radius * 0.45) * 0.5)
				local a = p.Position - p.CFrame.RightVector * halfLength
				local b = p.Position + p.CFrame.RightVector * halfLength
				if a.Y < bestY then best, bestY = a, a.Y end
				if b.Y < bestY then best, bestY = b, b.Y end
			end
		end
		return best
	end

	for _, m in ipairs(geo.getCelestialMountains()) do
		local display = m.tree == "sun" and "Suryael" or "Chandrael"
		local modelName = m.tree == "sun" and "SunTree" or "MoonTree"
		local model = findModel(modelName)
		local base = model and treeBase(model) or nil
		local expected = Vector3.new(m.x, m.peakY, m.z)
		if base then
			local delta = base - expected
			local hit = terrainAt(base.X, base.Z)
			local hitText = hit and (string.format("%s@%.2f", hit.Material.Name, hit.Position.Y)) or "nil"
			local hitY = hit and hit.Position.Y
			local entry = {
				name = display, model = model.Name, expectedBase = { x = expected.X, y = expected.Y, z = expected.Z },
				actualBase = { x = base.X, y = base.Y, z = base.Z },
				baseDelta = { x = delta.X, y = delta.Y, z = delta.Z }, terrainRay = hitText,
				terrainDeltaY = hitY and (hitY - base.Y) or nil,
				material = hit and hit.Material.Name or nil,
			}
			raw.celestial[#raw.celestial + 1] = entry
			lines[#lines + 1] = string.format("  %s expectedBase=%s actualBase=%s baseDelta=%s terrainRay=%s terrainDeltaY=%s",
				display, v3(expected), v3(base), v3(delta), hitText, hitY and fmt(hitY - base.Y) or "nil")
			addCheck(display .. " base coordinate matches WorldGeo", delta.Magnitude <= 0.5,
				string.format("|delta|=%.3f", delta.Magnitude))
			addCheck(display .. " base is inside a generated profile-371 region", inRegion(base.X, base.Z),
				string.format("(%.2f,%.2f)", base.X, base.Z))
			addCheck(display .. " base rests on terrain", hit ~= nil and hit.Material ~= Enum.Material.Water
				and math.abs((hitY or -math.huge) - base.Y) <= 4,
				string.format("terrainDeltaY=%s (tolerance <= one 4-stud voxel)", hitY and fmt(hitY - base.Y) or "nil"))
			if hit then lines[#lines + 1] = "    terrainMaterial=" .. materialLabel(hit.Material) end
		else
			addCheck(display .. " tree model exists", false, "missing " .. modelName .. " under HeelKawnCelestial")
		end
	end

	-- 3. Amarith: landmarks, high ivory point, material vocabulary, foliage, keepers.
	lines[#lines + 1] = ""
	lines[#lines + 1] = "--- Amarith five landmark positions and terrain ---"
	local landmarks = geo.getDreamLandmarks()
	local amarithMaterials = {}
	local amarithHitYs = {}
	local allLandmarksInside, allLandmarksMatched, allLandmarksLand = #landmarks == 5, #landmarks == 5, #landmarks == 5
	local allowedDreamMaterials = {
		[Enum.Material.Sand] = true, [Enum.Material.Limestone] = true, [Enum.Material.Rock] = true,
		[Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true,
	}
	local allLandmarkMaterialsAllowed = #landmarks == 5
	if #landmarks ~= 5 then addCheck("Amarith exposes five landmark sites", false, "count=" .. tostring(#landmarks)) end
	for i, site in ipairs(landmarks) do
		local inside = (site.x - dream.x) ^ 2 + (site.z - dream.z) ^ 2 <= dream.radius ^ 2
		local hit = terrainAt(site.x, site.z)
		local onLand = hit ~= nil and hit.Material ~= Enum.Material.Water and hit.Position.Y >= sea + 2
		local terrainDelta = hit and (hit.Position.Y - site.y) or nil
		local matched = hit ~= nil and onLand and math.abs(terrainDelta) <= 4
		allLandmarksInside = allLandmarksInside and inside and inRegion(site.x, site.z) and geo.dreamAt(site.x, site.z)
		allLandmarksMatched = allLandmarksMatched and matched
		allLandmarksLand = allLandmarksLand and onLand
		local allowed = hit ~= nil and allowedDreamMaterials[hit.Material] == true
		allLandmarkMaterialsAllowed = allLandmarkMaterialsAllowed and allowed
		if hit then
			amarithMaterials[hit.Material] = true
			if onLand then amarithHitYs[#amarithHitYs + 1] = hit.Position.Y end
		end
		raw.amarith[#raw.amarith + 1] = {
			name = site.name, x = site.x, z = site.z, expectedY = site.y, radius = site.r,
			rayY = hit and hit.Position.Y or nil, deltaY = terrainDelta,
			material = hit and hit.Material.Name or nil,
		}
		lines[#lines + 1] = string.format("  %d %s expected=(%.2f,%.2f,y=%.2f,r=%.2f) ray=%s terrainDeltaY=%s material=%s",
			i, site.name, site.x, site.z, site.y, site.r,
			hit and string.format("%.2f", hit.Position.Y) or "nil",
			terrainDelta and fmt(terrainDelta) or "nil",
			hit and materialLabel(hit.Material) or "nil")
		addCheck(site.name .. " is inside Amarith mask and generated regions",
			inside and inRegion(site.x, site.z) and geo.dreamAt(site.x, site.z),
			string.format("insideMask=%s insideRegion=%s", tostring(geo.dreamAt(site.x, site.z)), tostring(inRegion(site.x, site.z))))
		addCheck(site.name .. " has dry terrain within one voxel of expected height",
			matched, string.format("onLand=%s deltaY=%s materialAllowed=%s",
				tostring(onLand), terrainDelta and fmt(terrainDelta) or "nil", tostring(allowed)))
	end
	addCheck("All five Amarith landmarks are inside generated terrain", allLandmarksInside, "")
	addCheck("All five Amarith landmarks are dry solid terrain", allLandmarksLand, "")
	addCheck("Amarith landmark terrain matches WorldGeo height", allLandmarksMatched, "tolerance <= one 4-stud voxel")
	addCheck("Amarith landmark surfaces use living/ivory vocabulary", allLandmarkMaterialsAllowed,
		"allowed=Sand,Limestone,Rock,Grass,LeafyGrass")

	local minY, maxY = math.huge, -math.huge
	for _, y in ipairs(amarithHitYs) do minY = math.min(minY, y); maxY = math.max(maxY, y) end
	local spread = #amarithHitYs > 0 and (maxY - minY) or 0
	addCheck("Amarith is varied land, not a flat rock/water slab", #amarithHitYs == 5 and spread >= 20,
		string.format("landed=%d spread=%.2f (>=20 required)", #amarithHitYs, spread))

	local high = nil
	for dx = -dream.radius, dream.radius, 120 do
		for dz = -dream.radius, dream.radius, 120 do
			local x, z = math.floor(dream.x + dx + 0.5), math.floor(dream.z + dz + 0.5)
			if (x - dream.x) ^ 2 + (z - dream.z) ^ 2 <= dream.radius ^ 2 and geo.dreamAt(x, z) then
				local h = geo.heightAt(x, z)
				local rel = h - sea
				if not high or rel > high.rel then high = { x = x, z = z, h = h, rel = rel } end
			end
		end
	end
	if high then
		local hit = terrainAt(high.x, high.z)
		local ivory = high.rel > 130 and hit ~= nil and hit.Material == Enum.Material.Limestone
			and math.abs(hit.Position.Y - high.h) <= 4
		raw.amarithHigh = { x = high.x, z = high.z, expectedY = high.h, relativeY = high.rel,
			rayY = hit and hit.Position.Y or nil, material = hit and hit.Material.Name or nil }
		lines[#lines + 1] = string.format("  High point (%.0f,%.0f) expectedY=%.2f rel=%.2f rayY=%s material=%s",
			high.x, high.z, high.h, high.rel, hit and fmt(hit.Position.Y) or "nil",
			hit and materialLabel(hit.Material) or "nil")
		addCheck("Amarith high point uses ivory Limestone", ivory,
			string.format("rel=%.2f rayY=%s material=%s", high.rel,
				hit and fmt(hit.Position.Y) or "nil", hit and hit.Material.Name or "nil"))
		if hit then amarithMaterials[hit.Material] = true end
	end

	local materialNames = {}
	for material in pairs(amarithMaterials) do materialNames[#materialNames + 1] = material.Name end
	table.sort(materialNames)
	lines[#lines + 1] = "  Amarith observed terrain materials=" .. table.concat(materialNames, ",")

	local dreamModel = Workspace:FindFirstChild("HeelKawnDreamland")
	if dreamModel then
		local families = dreamModel:GetAttribute("AmarithFoliageTintFamilies")
		local paletteCount = dreamModel:GetAttribute("AmarithBlossomPaletteCount")
		local emittedPetalColors = dreamModel:GetAttribute("AmarithEmittedPetalColors")
		local emittedPetalParts = dreamModel:GetAttribute("AmarithEmittedPetalParts")
		local tintedMeshes = dreamModel:GetAttribute("AmarithTintedFoliageMeshes")
		local tintedWedges = dreamModel:GetAttribute("AmarithTintedFoliageWedges")
		local tintedColors = dreamModel:GetAttribute("AmarithTintedFoliageColors")
		raw.foliage = { tintFamilies = families, blossomPalette = paletteCount, emittedPetalColors = emittedPetalColors,
			emittedPetalParts = emittedPetalParts, tintedMeshes = tintedMeshes, tintedWedges = tintedWedges,
			tintedColors = tintedColors }
		lines[#lines + 1] = string.format("  Foliage: families=%s blossomPalette=%s emittedPetalColors=%s emittedPetalParts=%s tintedMeshes=%s tintedWedges=%s tintedColors=%s",
			tostring(families), tostring(paletteCount), tostring(emittedPetalColors), tostring(emittedPetalParts),
			tostring(tintedMeshes), tostring(tintedWedges), tostring(tintedColors))
		addCheck("Amarith keeps four foliage tint families", (families or 0) >= 4, "families=" .. tostring(families))
		addCheck("Amarith keeps 15-color blossom palette", paletteCount == 15, "palette=" .. tostring(paletteCount))
		addCheck("Amarith emits all 15 blossom colors", emittedPetalColors == 15,
			"emitted=" .. tostring(emittedPetalColors) .. " parts=" .. tostring(emittedPetalParts))
		addCheck("Amarith foliage emits as tinted mesh sprays", (tintedMeshes or 0) > 0 and (tintedWedges or 0) == 0,
			"meshes=" .. tostring(tintedMeshes) .. " wedges=" .. tostring(tintedWedges))
	else
		addCheck("HeelKawnDreamland exists", false, "missing model")
	end

	lines[#lines + 1] = ""
	lines[#lines + 1] = "--- Amarith keepers on land ---"
	local keepers = {}
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("Model") then
			local idx = d:GetAttribute("VeilIndex")
			if type(idx) == "number" and idx >= 1 and idx <= 8 and not keepers[idx] then keepers[idx] = d end
		end
	end
	local keeperCount, keepersInside, keepersOnLand = 0, 0, 0
	for idx = 1, 8 do
		local model = keepers[idx]
		if model then
			keeperCount = keeperCount + 1
			local p = model:GetPivot().Position
			local inside = (p.X - dream.x) ^ 2 + (p.Z - dream.z) ^ 2 <= dream.radius ^ 2 and geo.dreamAt(p.X, p.Z)
			local hit = terrainAt(p.X, p.Z)
			local onLand = hit ~= nil and hit.Material ~= Enum.Material.Water and hit.Position.Y >= sea + 2
			local above = hit and (p.Y - hit.Position.Y) or nil
			if inside then keepersInside = keepersInside + 1 end
			if onLand and above ~= nil and above >= 0 and above <= 64 then keepersOnLand = keepersOnLand + 1 end
			raw.keepers[#raw.keepers + 1] = { index = idx, name = model.Name, x = p.X, y = p.Y, z = p.Z,
				insideAmarith = inside, groundY = hit and hit.Position.Y or nil,
				material = hit and hit.Material.Name or nil, aboveGround = above }
			lines[#lines + 1] = string.format("  Keeper %d %s pos=(%.2f,%.2f,%.2f) inside=%s ground=%s material=%s aboveGround=%s",
				idx, model.Name, p.X, p.Y, p.Z, tostring(inside),
				hit and fmt(hit.Position.Y) or "nil", hit and materialLabel(hit.Material) or "nil",
				above and fmt(above) or "nil")
		end
	end
	addCheck("Eight Amarith keepers exist", keeperCount == 8, "count=" .. tostring(keeperCount))
	addCheck("All Amarith keepers are inside the generated Amarith region", keepersInside == 8,
		string.format("inside=%d/8", keepersInside))
	addCheck("All Amarith keeper abodes are over dry land", keepersOnLand == 8,
		string.format("onLandWithin64Studs=%d/8", keepersOnLand))

	-- 4. Mainland lowlands and cliffs using deterministic WorldGeo samples.
	local cellCache = {}
	local function cell(x, z)
		local key = x .. ":" .. z
		local c = cellCache[key]
		if not c then c = { h = geo.heightAt(x, z), climate = geo.climateAt(x, z) }; cellCache[key] = c end
		return c
	end

	lines[#lines + 1] = ""
	lines[#lines + 1] = "--- Mainland lowland terrain samples (10) ---"
	local lowCandidates = {}
	for x = -4000, 4000, 250 do
		for z = -4000, 4000, 250 do
			local c = cell(x, z)
			local rel = c.h - sea
			if rel >= 4 and rel <= 40 and (c.climate == "temperate" or c.climate == "jungle") then
				local slope = geo.slopeAt(x, z)
				if slope < 0.35 and geo.riverProximity(x, z) < 0.35 then
					lowCandidates[#lowCandidates + 1] = { x = x, z = z, h = c.h, climate = c.climate, slope = slope }
				end
			end
		end
	end
	local lowSamples, usedLow = {}, {}
	for i = 1, 10 do
		if #lowCandidates > 0 then
			local idx = math.max(1, math.min(#lowCandidates, math.floor((i - 0.5) * #lowCandidates / 10) + 1))
			for _ = 1, #lowCandidates do
				if not usedLow[idx] then
					usedLow[idx] = true
					lowSamples[#lowSamples + 1] = lowCandidates[idx]
					break
				end
				idx = idx % #lowCandidates + 1
			end
		end
	end
	local greenCount, groundCount, lowGrounded = 0, 0, 0
	for i, q in ipairs(lowSamples) do
		local hit = terrainAt(q.x, q.z)
		local delta = hit and (hit.Position.Y - q.h) or nil
		local grounded = hit ~= nil and hit.Material ~= Enum.Material.Water and math.abs(delta) <= 4
		if grounded then lowGrounded = lowGrounded + 1 end
		local mat = hit and hit.Material or nil
		if mat == Enum.Material.Grass or mat == Enum.Material.LeafyGrass then greenCount = greenCount + 1 end
		if mat == Enum.Material.Ground then groundCount = groundCount + 1 end
		raw.lowlands[#raw.lowlands + 1] = { x = q.x, z = q.z, climate = q.climate, slope = q.slope, expectedY = q.h,
			rayY = hit and hit.Position.Y or nil, deltaY = delta, material = hit and hit.Material.Name or nil }
		lines[#lines + 1] = string.format("  %d (%.0f, %.0f) climate=%s slope=%.3f expectedY=%.2f rayY=%s deltaY=%s material=%s",
			i, q.x, q.z, q.climate, q.slope, q.h, hit and fmt(hit.Position.Y) or "nil",
			delta and fmt(delta) or "nil", hit and materialLabel(hit.Material) or "nil")
	end
	addCheck("Mainland lowland sample count is 10", #lowSamples == 10,
		string.format("selected=%d from %d lowland candidates", #lowSamples, #lowCandidates))
	addCheck("Mainland lowlands match WorldGeo terrain height", #lowSamples == 10 and lowGrounded == #lowSamples,
		string.format("groundedWithinVoxel=%d/%d", lowGrounded, #lowSamples))
	addCheck("Mainland lowlands are predominantly Grass/LeafyGrass", #lowSamples == 10 and greenCount >= 8,
		string.format("green=%d/%d", greenCount, #lowSamples))
	addCheck("Mainland lowlands contain no Ground dirt surface", #lowSamples == 10 and groundCount == 0,
		string.format("Ground=%d/%d", groundCount, #lowSamples))

	lines[#lines + 1] = ""
	lines[#lines + 1] = "--- Mainland cliff/mountain terrain samples (3) ---"
	local steep, highLand = {}, {}
	for x = -3600, 3600, 400 do
		for z = -3600, 3600, 400 do
			local c = cell(x, z)
			local rel = c.h - sea
			if rel >= 18 and c.climate ~= "dreaming" and c.climate ~= "celestial" then
				local slope = geo.slopeAt(x, z)
				local q = { x = x, z = z, h = c.h, climate = c.climate, slope = slope, score = slope * 25 + c.h / 8 }
				if slope >= 0.85 then steep[#steep + 1] = q end
				if rel >= 55 then highLand[#highLand + 1] = q end
			end
		end
	end
	local function chooseSpread(pool, out, limit, minDistance)
		table.sort(pool, function(a, b) return a.score > b.score end)
		for _, q in ipairs(pool) do
			local clear = true
			for _, p in ipairs(out) do
				if (p.x - q.x) ^ 2 + (p.z - q.z) ^ 2 < minDistance * minDistance then clear = false; break end
			end
			if clear then out[#out + 1] = q end
			if #out >= limit then break end
		end
	end
	local cliffSamples = {}
	chooseSpread(steep, cliffSamples, 3, 900)
	if #cliffSamples < 3 then chooseSpread(highLand, cliffSamples, 3, 700) end
	local stoneOrSnow = {
		[Enum.Material.Rock] = true, [Enum.Material.Slate] = true, [Enum.Material.Basalt] = true,
		[Enum.Material.Limestone] = true, [Enum.Material.Snow] = true,
	}
	local cliffGrounded, cliffStone = 0, 0
	for i, q in ipairs(cliffSamples) do
		local hit = terrainAt(q.x, q.z)
		local delta = hit and (hit.Position.Y - q.h) or nil
		local grounded = hit ~= nil and hit.Material ~= Enum.Material.Water and math.abs(delta) <= 4
		if grounded then cliffGrounded = cliffGrounded + 1 end
		if hit and stoneOrSnow[hit.Material] then cliffStone = cliffStone + 1 end
		raw.cliffs[#raw.cliffs + 1] = { x = q.x, z = q.z, climate = q.climate, slope = q.slope, expectedY = q.h,
			rayY = hit and hit.Position.Y or nil, deltaY = delta, material = hit and hit.Material.Name or nil }
		lines[#lines + 1] = string.format("  %d (%.0f, %.0f) climate=%s slope=%.3f expectedY=%.2f rayY=%s deltaY=%s material=%s",
			i, q.x, q.z, q.climate, q.slope, q.h, hit and fmt(hit.Position.Y) or "nil",
			delta and fmt(delta) or "nil", hit and materialLabel(hit.Material) or "nil")
	end
	addCheck("Mainland cliff/mountain sample count is 3", #cliffSamples == 3,
		string.format("selected=%d steep=%d high=%d", #cliffSamples, #steep, #highLand))
	addCheck("Mainland cliff/mountain rays are grounded", #cliffSamples == 3 and cliffGrounded == #cliffSamples,
		string.format("groundedWithinVoxel=%d/%d", cliffGrounded, #cliffSamples))
	addCheck("Mainland cliffs/highlands keep Rock/Slate/Basalt/Limestone/Snow",
		#cliffSamples == 3 and cliffStone == #cliffSamples,
		string.format("stoneOrSnow=%d/%d", cliffStone, #cliffSamples))

	local passed, failed = 0, 0
	for _, c in ipairs(checks) do if c.pass then passed = passed + 1 else failed = failed + 1 end end
	raw.counts = { passed = passed, failed = failed }
	lines[#lines + 1] = ""
	lines[#lines + 1] = string.format("=== SUMMARY: %d passed, %d failed ===", passed, failed)
	local report = table.concat(lines, "\n")
	print(report)
	return { report = report, checks = checks, passed = passed, failed = failed, raw = raw }
end

return run()
