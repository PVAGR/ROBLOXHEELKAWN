-- EnvironmentAlignment: Asha and Druj ripple through the environment.
--
-- Philosophical role: Asha and Druj are NOT personal stats — they are SYSTEMIC PROPERTIES
-- of the world. Actions have consequences that RIPPLE THROUGH THE ENVIRONMENT, visibly
-- altering the world's alignment. This module tracks alignment on a spatial grid and
-- applies tangible effects to resources, people, and the visual world.
--
-- Asha-aligned areas: thriving flora, faster resource regrowth, clear skies, cooperation
-- Druj-aligned areas: blighted land, slower regrowth, fog/darkness, paranoia/disease
--
-- Alignment propagates between adjacent cells — Druj spreads like rot, Asha spreads
-- like healing light. The cosmic struggle is VISIBLE in the world itself.
--
-- API:
--   EnvironmentAlignment.init(worldRange, cellSize)
--   EnvironmentAlignment.getCell(x, z) -> cellX, cellZ
--   EnvironmentAlignment.getCellAlignment(cellX, cellZ) -> number (-100 to 100)
--   EnvironmentAlignment.getAlignmentAt(x, z) -> number (interpolated)
--   EnvironmentAlignment.adjustAlignment(x, z, delta, reason)
--   EnvironmentAlignment.blessWorld(delta) -> count (Phase 10 endgame renewal)
--   EnvironmentAlignment.propagate()
--   EnvironmentAlignment.getGlobalAlignment() -> number
--   EnvironmentAlignment.getNearbyAlignment(x, z, radius) -> number
--   EnvironmentAlignment.getRegrowthMultiplier(x, z) -> number (0.5 to 1.5)
--   EnvironmentAlignment.getDiseaseMultiplier(x, z) -> number (0.5 to 2.0)
--   EnvironmentAlignment.getSocialMultiplier(x, z) -> number (0.5 to 1.5)
--   EnvironmentAlignment.getSocialBondDelta(x, z) -> number (-0.25 to 0.75)
--   EnvironmentAlignment.getGenerosityChance(x, z) -> number (0 to 0.5)
--   EnvironmentAlignment.getCrimeChance(x, z) -> number (0 to 0.02)
--   EnvironmentAlignment.getTeachingMultiplier(x, z) -> number (0.5 to 1.5)
--   EnvironmentAlignment.getGridSnapshot() -> table (for client visualization)
--   EnvironmentAlignment.exportState() -> table
--   EnvironmentAlignment.importState(state)
--   EnvironmentAlignment.setWeather(weather, season) (Phase 11.1 visuals)
--   EnvironmentAlignment.setDayPhase(phase) -- 0=midnight .. 0.5=noon
--   EnvironmentAlignment.getDayPhase() -> number
--   EnvironmentAlignment.updateAtmosphere(parent) -- per-tick lighting + weather FX

local EnvironmentAlignment = {}

local Config = require(script.Parent.Config)

local cellSize = 50
local gridMinX = 0
local gridMaxX = 0
local gridMinZ = 0
local gridMaxZ = 0
local cells = {}  -- "cellX,cellZ" -> { alignment = 0, visualPart = nil }
local globalAlignment = 0
local initialized = false

-- Phase 11.1 atmosphere state: day/night wheel + visible weather
local weatherState = "clear"
local weatherSeason = "Spring"
local dayPhase = Config.DAYNIGHT_START_PHASE or 0.35
local nextThunder = 0
local weatherPart = nil
local rainEmitter = nil
local snowEmitter = nil

-- Clamp alignment to [-100, 100]
local function clamp(val)
	return math.clamp(val, -100, 100)
end

-- Initialize the grid covering the world range
function EnvironmentAlignment.init(worldRange, cs)
	cellSize = cs or 50
	local range = worldRange or 200
	gridMinX = math.floor(-range / cellSize)
	gridMaxX = math.ceil(range / cellSize)
	gridMinZ = math.floor(-range / cellSize)
	gridMaxZ = math.ceil(range / cellSize)
	cells = {}
	for cx = gridMinX, gridMaxX do
		for cz = gridMinZ, gridMaxZ do
			cells[tostring(cx) .. "," .. tostring(cz)] = {
				alignment = 0,
				visualPart = nil,
			}
		end
	end
	globalAlignment = 0
	initialized = true
	print(string.format("[EnvironmentAlignment] Grid initialized: %dx%d cells, cellSize=%d",
		(gridMaxX - gridMinX + 1), (gridMaxZ - gridMinZ + 1), cellSize))
end

-- Convert world position to cell coordinates
function EnvironmentAlignment.getCell(x, z)
	return math.floor(x / cellSize), math.floor(z / cellSize)
end

-- Get the alignment value of a specific cell
function EnvironmentAlignment.getCellAlignment(cellX, cellZ)
	local cell = cells[tostring(cellX) .. "," .. tostring(cellZ)]
	return cell and cell.alignment or 0
end

-- Get alignment at a world position (nearest cell)
function EnvironmentAlignment.getAlignmentAt(x, z)
	local cx, cz = EnvironmentAlignment.getCell(x, z)
	return EnvironmentAlignment.getCellAlignment(cx, cz)
end

-- Adjust alignment at a world position
function EnvironmentAlignment.adjustAlignment(x, z, delta, reason)
	local cx, cz = EnvironmentAlignment.getCell(x, z)
	local key = tostring(cx) .. "," .. tostring(cz)
	local cell = cells[key]
	if not cell then return end
	cell.alignment = clamp(cell.alignment + delta)
end

-- Frashokereti Endgame (Phase 10): bless (or blight) the entire world at once.
-- Raises every cell's alignment by delta — the cosmic renewal that dissolves
-- Druj when Asha triumphs. Also used for gentle periodic renewal pulses while
-- Frashokereti holds, so the world resists sliding back into darkness.
-- Returns the number of cells touched.
function EnvironmentAlignment.blessWorld(delta)
	if not initialized then return 0 end
	local count = 0
	for _, cell in pairs(cells) do
		cell.alignment = clamp(cell.alignment + delta)
		count += 1
	end
	return count
end

-- Propagate alignment between adjacent cells.
-- Asha spreads slowly (healing), Druj spreads slightly faster (decay).
-- Called periodically (not every tick for performance).
local propagateAccumulator = 0
function EnvironmentAlignment.propagate()
	if not initialized then return end
	-- Snapshot current values so propagation is simultaneous
	local snapshot = {}
	for key, cell in pairs(cells) do
		snapshot[key] = cell.alignment
	end
	-- Each cell averages with neighbors, weighted toward its own value
	for key, cell in pairs(cells) do
		local cx, cz = string.match(key, "(-?%d+),(-?%d+)")
		cx = tonumber(cx)
		cz = tonumber(cz)
		local neighbors = {
			snapshot[tostring(cx - 1) .. "," .. tostring(cz)],
			snapshot[tostring(cx + 1) .. "," .. tostring(cz)],
			snapshot[tostring(cx) .. "," .. tostring(cz - 1)],
			snapshot[tostring(cx) .. "," .. tostring(cz + 1)],
		}
		local sum = snapshot[key]
		local count = 1
		for _, nVal in ipairs(neighbors) do
			if nVal then
				sum = sum + nVal
				count = count + 1
			end
		end
		-- Weighted average: 70% self, 30% neighbors
		local neighborAvg = (sum - snapshot[key]) / math.max(1, count - 1)
		cell.alignment = clamp(snapshot[key] * 0.7 + neighborAvg * 0.3)
	end
	-- Recalculate global alignment
	EnvironmentAlignment.recalcGlobal()
end

-- Recalculate the global average alignment
function EnvironmentAlignment.recalcGlobal()
	local total = 0
	local count = 0
	for _, cell in pairs(cells) do
		total = total + cell.alignment
		count = count + 1
	end
	globalAlignment = count > 0 and (total / count) or 0
end

-- Get global average alignment
function EnvironmentAlignment.getGlobalAlignment()
	return globalAlignment
end

-- Get weighted average alignment within a radius of a position
function EnvironmentAlignment.getNearbyAlignment(x, z, radius)
	local cx, cz = EnvironmentAlignment.getCell(x, z)
	local cellRadius = math.ceil(radius / cellSize)
	local total = 0
	local weight = 0
	for dx = -cellRadius, cellRadius do
		for dz = -cellRadius, cellRadius do
			local cellAlign = EnvironmentAlignment.getCellAlignment(cx + dx, cz + dz)
			local dist = math.sqrt(dx * dx + dz * dz)
			if dist <= cellRadius then
				local w = 1 / (1 + dist)
				total = total + cellAlign * w
				weight = weight + w
			end
		end
	end
	return weight > 0 and (total / weight) or 0
end

-- Find the most blighted cell center within a radius of a world position.
-- Returns (worldPosition, alignment) or (nil, 0) if no blight is found.
-- Used by restoration actions: Asha-aligned individuals seek out the worst
-- blight nearby and heal it, so the land recovers from the inside out.
function EnvironmentAlignment.getMostBlightedCell(x, z, radius)
	local cx, cz = EnvironmentAlignment.getCell(x, z)
	local cellRadius = math.ceil(radius / cellSize)
	local worst, worstX, worstZ = 0, nil, nil
	for dx = -cellRadius, cellRadius do
		for dz = -cellRadius, cellRadius do
			local align = EnvironmentAlignment.getCellAlignment(cx + dx, cz + dz)
			if align < worst then
				worst = align
				worstX = (cx + dx) * cellSize + cellSize / 2
				worstZ = (cz + dz) * cellSize + cellSize / 2
			end
		end
	end
	if worstX then
		return Vector3.new(worstX, 0, worstZ), worst
	end
	return nil, 0
end

-- Resource regrowth multiplier based on local alignment
-- Asha (>0): up to 1.5x regrowth. Druj (<0): down to 0.5x regrowth.
function EnvironmentAlignment.getRegrowthMultiplier(x, z)
 local a=math.clamp(EnvironmentAlignment.getAlignmentAt(x,z)/100,-1,1);return math.clamp(1+0.5*a,0.5,1.5)
end

-- Disease multiplier based on local alignment
-- Asha (>0): down to 0.5x disease. Druj (<0): up to 2.0x disease.
function EnvironmentAlignment.getDiseaseMultiplier(x, z)
 local a=math.clamp(EnvironmentAlignment.getAlignmentAt(x,z)/100,-1,1);return math.clamp(1-0.5*a,0.5,1.5)
end

-- Social bond growth multiplier based on local alignment
-- Asha (>0): up to 1.5x bond growth (cooperation). Druj (<0): down to 0.5x (paranoia).
function EnvironmentAlignment.getSocialMultiplier(x, z)
 local a=math.clamp(EnvironmentAlignment.getAlignmentAt(x,z)/100,-1,1);return math.clamp(1+0.5*a,0.5,1.5)
end

-- Social bond CHANGE per tick based on local alignment (Phase 3.3).
-- Asha (>0): bonds grow faster (cooperation) up to +0.75/tick.
-- Druj (<0): bonds DECAY (paranoia, suspicion, infighting) down to -0.25/tick.
-- This replaces the always-positive bond growth: in blighted lands, proximity
-- no longer builds trust — it breeds distrust.
function EnvironmentAlignment.getSocialBondDelta(x, z)
 local a=math.clamp(EnvironmentAlignment.getAlignmentAt(x,z)/100,-1,1);return math.clamp(0.5+0.25*a,-0.25,0.75)
end

-- Generosity chance (0-1) per tick: how likely a person shares food with a
-- starving neighbor. Only Asha-aligned land is generous; Druj land is not.
function EnvironmentAlignment.getGenerosityChance(x, z)
 local a=math.clamp(EnvironmentAlignment.getAlignmentAt(x,z)/100,-1,1);return math.clamp(0.12+0.18*a,0,0.3)
end

-- Crime chance (0-1) per tick: crime only emerges where Druj has taken hold.
-- Below ENV_CRIME_THRESHOLD, the deeper the blight the more desperate people get.
function EnvironmentAlignment.getCrimeChance(x, z)
 local a=math.clamp(EnvironmentAlignment.getAlignmentAt(x,z)/100,-1,1);return math.clamp(0.06-0.08*a,0,0.2)
end

-- Elder teaching multiplier based on local alignment.
-- Asha communities value knowledge (up to 1.5x); Druj communities hoard it (0.5x).
function EnvironmentAlignment.getTeachingMultiplier(x, z)
 local a=math.clamp(EnvironmentAlignment.getAlignmentAt(x,z)/100,-1,1);return math.clamp(1+0.5*a,0.5,1.5)
end

-- ================= VISUALIZATION (Phase 3.2) =================
-- The cosmic struggle is VISIBLE in the world itself:
--   * Grid cells glow with each cell's alignment
--   * Global lighting shifts (bright/warm for Asha, dim/cold for Druj)
--   * Terrain grass color shifts (lush green vs blighted brown)
--   * Aligned cells emit particles (rising gold for Asha, falling violet for Druj)
--   * Vegetation thrives on Asha land and withers on Druj land
local visualFolder = nil
local visualParts = {}      -- key -> Part
local cellEmitters = {}     -- key -> ParticleEmitter
local vegetationCache = nil -- { base, foliage[], foliageSizes[], baseColor, baseSize }
local groundHeight = nil    -- cached terrain surface height
local visualRefresh = 0

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function lerpColor(a, b, t)
	return Color3.new(lerp(a.R, b.R, t), lerp(a.G, b.G, t), lerp(a.B, b.B, t))
end

-- Find the terrain surface height once so grid cells sit on the ground.
local function findGroundHeight()
	if groundHeight then return groundHeight end
	local terrain = game:GetService("Workspace").Terrain
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Whitelist
	params.FilterDescendantsInstances = { terrain }
	local result = game:GetService("Workspace"):Raycast(Vector3.new(0, 400, 0), Vector3.new(0, -800, 0), params)
	groundHeight = result and result.Position.Y or 0.5
	return groundHeight
end

-- Cache the world's vegetation (bushes, trees, stones) once so we don't
-- rescan the whole world every refresh.
local function cacheVegetation(parent)
	vegetationCache = {}
	for _, child in ipairs(parent:GetChildren()) do
		if child:IsA("BasePart") then
			local n = child.Name
			if n:match("^BerryBush") or n:match("^Tree") or n:match("^Stone") then
				local foliage = {}
				local foliageSizes = {}
				for _, fc in ipairs(child:GetChildren()) do
					if fc:IsA("BasePart") and fc.Name:match("^Foliage") then
						table.insert(foliage, fc)
						table.insert(foliageSizes, fc.Size)
					end
				end
				table.insert(vegetationCache, {
					base = child,
					foliage = foliage,
					foliageSizes = foliageSizes,
					baseColor = child.Color,
					baseSize = child.Size,
				})
			end
		end
	end
end

-- Lighting (Phase 11.1): three forces blend into one sky —
--   1. Alignment: Asha worlds are bright and warm; Druj worlds dim and cold.
--   2. The day/night wheel: a real sun arc from midnight to noon and back.
--   3. Weather: fog thickens the air, storms dim and shake the sky.
-- Everything is eased per refresh so shifts feel organic.
local function daylightFactor()
	return math.max(0, math.cos((dayPhase - 0.5) * math.pi * 2))
end

local function weatherDim()
	if weatherState == "storm" then return Config.WEATHER_STORM_DIM
	elseif weatherState == "rain" then return Config.WEATHER_RAIN_DIM
	end
	return 1
end

local function scaleColor(c, s)
	return Color3.new(c.R * s, c.G * s, c.B * s)
end

-- Server publishes world lighting state; each client has exactly one visual
-- renderer. The server never fights client overrides of shared Lighting.
local function applyLighting(_global)
 local ws=game:GetService("Workspace")
 local daylight=Config.DAYNIGHT_ENABLED and daylightFactor() or 1
 local day=math.clamp(daylight*1.8,0,1)
 local dim=weatherState=="storm" and 0.62 or weatherState=="rain" and 0.78 or weatherState=="fog" and 0.85 or 1
 local clock=Config.DAYNIGHT_ENABLED and dayPhase*24 or 12
 ws:SetAttribute("HeelKawnVisualClock",clock)
 ws:SetAttribute("HeelKawnVisualWeather",weatherState)
 ws:SetAttribute("HeelKawnVisualBrightness",(0.35+2.65*day)*dim)
 ws:SetAttribute("HeelKawnVisualFogEnd",weatherState=="fog" and 230 or weatherState=="storm" and 420 or weatherState=="rain" and 800 or 100000)
end

-- Weather particle field (Phase 11.1): a wide invisible slab high above the
-- settlement that rains or snows over the whole world when weather turns.
local function ensureWeatherFX(parent)
	if weatherPart and weatherPart.Parent then return end
	local holder = parent or game:GetService("Workspace")
	local range = Config.WEATHER_VISUAL_RANGE or 260
	weatherPart = Instance.new("Part")
	weatherPart.Name = "WeatherField"
	weatherPart.Anchored = true
	weatherPart.CanCollide = false
	weatherPart.CanQuery = false
	weatherPart.CanTouch = false
	weatherPart.Transparency = 1
	weatherPart.Size = Vector3.new(range * 2, 2, range * 2)
	weatherPart.Position = Vector3.new(0, findGroundHeight() + (Config.WEATHER_FIELD_HEIGHT or 80), 0)
	weatherPart.Parent = holder

	rainEmitter = Instance.new("ParticleEmitter")
	rainEmitter.Name = "Rain"
	rainEmitter.Rate = 0
	rainEmitter.Lifetime = NumberRange.new(0.8, 1.1)
	rainEmitter.Speed = NumberRange.new(100, 120)
	rainEmitter.EmissionDirection = Enum.NormalId.Bottom
	rainEmitter.Size = NumberSequence.new(0.15)
	rainEmitter.Transparency = NumberSequence.new(0.45)
	rainEmitter.Color = ColorSequence.new(Color3.fromRGB(170, 190, 220))
	rainEmitter.Parent = weatherPart

	snowEmitter = Instance.new("ParticleEmitter")
	snowEmitter.Name = "Snow"
	snowEmitter.Rate = 0
	snowEmitter.Lifetime = NumberRange.new(8, 11)
	snowEmitter.Speed = NumberRange.new(8, 12)
	snowEmitter.EmissionDirection = Enum.NormalId.Bottom
	snowEmitter.SpreadAngle = Vector2.new(25, 25)
	snowEmitter.Size = NumberSequence.new(0.35)
	snowEmitter.Transparency = NumberSequence.new(0.25)
	snowEmitter.Color = ColorSequence.new(Color3.fromRGB(240, 245, 255))
	snowEmitter.Parent = weatherPart
end

-- Phase 11.1: the server feeds current weather + season each tick; winter
-- rain falls as snow.
function EnvironmentAlignment.setWeather(weather, season)
	weatherState = weather or "clear"
	if season then weatherSeason = season end
 local ws=game:GetService("Workspace")
 if ws:GetAttribute("HKWeather")~=weatherState then ws:SetAttribute("HKWeather",weatherState) end
 if ws:GetAttribute("HKSeason")~=weatherSeason then ws:SetAttribute("HKSeason",weatherSeason) end
end

function EnvironmentAlignment.setDayPhase(phase)
	dayPhase = phase % 1
end

function EnvironmentAlignment.getDayPhase()
	return dayPhase
end

-- Per-tick atmosphere update: particle rates, lightning rolls, and the
-- blended lighting pass. Cheap enough to run every simulation tick.
function EnvironmentAlignment.updateAtmosphere(parent,publishLighting)
	if not initialized then return end
	if Config.DISTANT_WEATHER_PARTICLES then ensureWeatherFX(parent or game:GetService("Workspace")) end

	local isWinter = weatherSeason == "Winter"
	local precipRate = 0
	if weatherState == "rain" then
		precipRate = Config.WEATHER_RAIN_RATE
	elseif weatherState == "storm" then
		precipRate = Config.WEATHER_STORM_RATE
	end
	-- Phase 11.5: only write emitter rates when they change — avoids
	-- per-tick property churn while weather is idle.
	if rainEmitter then
		local rainRate = isWinter and 0 or precipRate
		if rainEmitter.Rate ~= rainRate then rainEmitter.Rate = rainRate end
	end
	if snowEmitter then
		local snowRate = isWinter and precipRate or 0
		if snowEmitter.Rate ~= snowRate then snowEmitter.Rate = snowRate end
	end

	-- Phase 14: living water — the waves swell and quicken with the
	-- weather, and Druj-touched water runs choppier than Asha-calm seas.
	-- Write-guards keep idle ticks from churning terrain properties.
	local waveSize = 0.18
	local waveSpeed = 14
	if weatherState == "rain" then
		waveSize, waveSpeed = 0.26, 18
	elseif weatherState == "storm" then
		waveSize, waveSpeed = 0.42, 26
	end
	local alignT = math.clamp(globalAlignment / 100, -1, 1)
	if alignT < 0 then
		waveSize += 0.1 * -alignT
		waveSpeed += 6 * -alignT
	end
	local waterTerrain = game:GetService("Workspace").Terrain
	if waterTerrain.WaterWaveSize ~= waveSize then waterTerrain.WaterWaveSize = waveSize end
	if waterTerrain.WaterWaveSpeed ~= waveSpeed then waterTerrain.WaterWaveSpeed = waveSpeed end

	local struck = false
	if weatherState == "storm" and os.clock() >= nextThunder and math.random() < (Config.WEATHER_LIGHTNING_CHANCE or 0.05) then
		nextThunder = os.clock() + 20
		struck = true
	end

	if publishLighting~=false then applyLighting(globalAlignment) end

	-- Phase 11.2: returns true on the tick a new bolt strikes, so the world
	-- script can broadcast it and every client hears the thunder in sync.
	return struck
end

-- Terrain: the whole land breathes with Asha/Druj — grass, meadows,
-- sand, dunes, stone, snow, and soil all shift between rich and parched,
-- so every biome reads as living ground the way the grass always has.
local function applyTerrain(global)
	local terrain = game:GetService("Workspace").Terrain
	local t = math.clamp(global / 100, -1, 1)
	local mix = (t + 1) / 2
	-- Vegetated ground: lush green vs blighted brown
	terrain:SetMaterialColor(Enum.Material.Grass, lerpColor(Color3.fromRGB(70, 55, 40), Color3.fromRGB(55, 150, 65), mix))
	terrain:SetMaterialColor(Enum.Material.LeafyGrass, lerpColor(Color3.fromRGB(64, 50, 36), Color3.fromRGB(48, 140, 58), mix))
	-- Sand & dunes: warm golden under Asha, ashen and parched under Druj
	terrain:SetMaterialColor(Enum.Material.Sand, lerpColor(Color3.fromRGB(178, 168, 145), Color3.fromRGB(222, 196, 138), mix))
	terrain:SetMaterialColor(Enum.Material.Sandstone, lerpColor(Color3.fromRGB(148, 136, 116), Color3.fromRGB(196, 168, 116), mix))
	-- Stone: subtle life — cold gray rock vs warm weathered stone
	terrain:SetMaterialColor(Enum.Material.Rock, lerpColor(Color3.fromRGB(100, 98, 96), Color3.fromRGB(118, 112, 104), mix))
	terrain:SetMaterialColor(Enum.Material.Slate, lerpColor(Color3.fromRGB(82, 88, 94), Color3.fromRGB(96, 102, 106), mix))
	terrain:SetMaterialColor(Enum.Material.Basalt, lerpColor(Color3.fromRGB(56, 54, 58), Color3.fromRGB(70, 66, 68), mix))
	terrain:SetMaterialColor(Enum.Material.Limestone, lerpColor(Color3.fromRGB(165, 160, 148), Color3.fromRGB(192, 188, 172), mix))
	-- Snow: blue-white drifts under Asha, gray slush under Druj
	terrain:SetMaterialColor(Enum.Material.Snow, lerpColor(Color3.fromRGB(212, 214, 222), Color3.fromRGB(246, 249, 253), mix))
	-- Soil: rich dark earth vs cracked dry dirt
	terrain:SetMaterialColor(Enum.Material.Mud, lerpColor(Color3.fromRGB(112, 92, 68), Color3.fromRGB(78, 58, 40), mix))
	terrain:SetMaterialColor(Enum.Material.Ground, lerpColor(Color3.fromRGB(118, 100, 78), Color3.fromRGB(88, 70, 52), mix))
end

-- Vegetation: plants on Asha land are lush and healthy; plants on Druj land
-- are withered and sparse. Throttled to every few refreshes for performance.
local function applyVegetation()
	visualRefresh = visualRefresh + 1
	if visualRefresh % 5 ~= 1 then return end
	if not vegetationCache then return end
	for _, plant in ipairs(vegetationCache) do
        if not plant.base.Parent then continue end
		local pos = plant.base.Position
		local align = EnvironmentAlignment.getAlignmentAt(pos.X, pos.Z)
		local mix = (math.clamp(align / 100, -1, 1) + 1) / 2

		local foliageColor = lerpColor(Color3.fromRGB(60, 45, 30), Color3.fromRGB(45, 150, 60), mix)
		local sizeScale = lerp(0.8, 1.15, mix)
		local transparency = lerp(0.35, 0, mix)
		for i, f in ipairs(plant.foliage) do
            if f.Parent then
             local targetSize=plant.foliageSizes[i]*sizeScale
             if f.Color~=foliageColor then f.Color=foliageColor end
             if math.abs(f.Transparency-transparency)>.002 then f.Transparency=transparency end
             if (f.Size-targetSize).Magnitude>.005 then f.Size=targetSize end
            end
		end
		-- The base part (trunk / bush base / stone) brightens or darkens
		local tint = lerp(0.85, 1.15, mix)
		plant.base.Color = Color3.new(
			math.clamp(plant.baseColor.R * tint, 0, 1),
			math.clamp(plant.baseColor.G * tint, 0, 1),
			math.clamp(plant.baseColor.B * tint, 0, 1)
		)
	end
end

function EnvironmentAlignment.updateVisuals(parent)
	if not initialized then return end
	if not visualFolder or not visualFolder.Parent then
		visualFolder = Instance.new("Folder")
		visualFolder.Name = "EnvironmentGrid"
		visualFolder.Parent = parent or game:GetService("Workspace")
	end
	if not vegetationCache then
		cacheVegetation(parent or game:GetService("Workspace"))
	end

	-- Global effects: the world's average alignment drives lighting, terrain,
	-- and vegetation health.
	applyLighting(globalAlignment)
	applyTerrain(globalAlignment)
	applyVegetation()

	-- Phase 12: the world has real terrain now — each grid cell finds its
	-- own ground height instead of lying on one flat plane. Cells over open
	-- water carry no plate (the sea needs no Asha/Druj meter).
	local ws = game:GetService("Workspace")
	local cellRay = RaycastParams.new()
	cellRay.FilterType = Enum.RaycastFilterType.Whitelist
	cellRay.FilterDescendantsInstances = { ws.Terrain }
	-- Natural world by default: the alignment grid is data, not scenery.
	-- Plates only exist when ENV_GRID_PLATES_ENABLED is set, and only on
	-- cells aligned strongly enough to matter — neutral land looks like land.
	local platesEnabled = Config.ENV_GRID_PLATES_ENABLED == true
	local plateMinAlign = Config.ENV_PLATE_MIN_ALIGNMENT or 30
	for key, cell in pairs(cells) do
		local part = visualParts[key]
		local showPlate = platesEnabled and math.abs(cell.alignment) >= plateMinAlign
		if part and (not part.Parent or not showPlate) then
			local emitter = cellEmitters[key]
			if emitter then
				emitter:Destroy()
				cellEmitters[key] = nil
			end
			part:Destroy()
			visualParts[key] = nil
			part = nil
		end
		if not part and showPlate then
			local cx, cz = string.match(key, "(-?%d+),(-?%d+)")
			cx = tonumber(cx)
			cz = tonumber(cz)
			local px = cx * cellSize + cellSize / 2
			local pz = cz * cellSize + cellSize / 2
			local hit = ws:Raycast(Vector3.new(px, 300, pz), Vector3.new(0, -500, 0), cellRay)
			if hit and hit.Material ~= Enum.Material.Water then
				part = Instance.new("Part")
				part.Name = "Cell_" .. cx .. "_" .. cz
				part.Anchored = true
				part.CanCollide = false
				part.Size = Vector3.new(cellSize, 0.2, cellSize)
				part.Position = Vector3.new(px, hit.Position.Y + 0.5, pz)
				part.Material = Enum.Material.SmoothPlastic
				part.Parent = visualFolder
				visualParts[key] = part
			end
		end
		if not part then continue end
		local align = cell.alignment
		local intensity = math.abs(align) / 100
		if align > 0 then
			part.Color = Color3.fromRGB(205, 225, 170)
			part.Transparency = 0.8 - intensity * 0.3
		else
			part.Color = Color3.fromRGB(130, 95, 110)
			part.Transparency = 0.8 - intensity * 0.3
		end

		-- Particles: strongly aligned cells emit motes (rising gold for Asha,
		-- falling violet for Druj) once |alignment| passes the threshold.
		if intensity * 100 >= Config.ENV_PARTICLE_THRESHOLD then
			local emitter = cellEmitters[key]
			if not emitter then
				emitter = Instance.new("ParticleEmitter")
				emitter.Name = "AlignmentParticles"
				emitter.Rate = Config.ENV_PARTICLE_RATE
				emitter.Lifetime = NumberRange.new(1.5, 3)
				emitter.Speed = NumberRange.new(1, 3)
				emitter.Size = NumberSequence.new(0.2, 0.5)
				emitter.Transparency = NumberSequence.new(0.75)
				emitter.LightEmission = 0.4
				emitter.LightInfluence = 0
				emitter.Parent = part
				cellEmitters[key] = emitter
			end
			if align > 0 then
				emitter.Color = ColorSequence.new(Color3.fromRGB(175, 235, 190), Color3.fromRGB(250, 235, 180))
				emitter.Acceleration = Vector3.new(0, 2, 0)
				emitter.EmissionDirection = Enum.NormalId.Top
			else
				emitter.Color = ColorSequence.new(Color3.fromRGB(145, 105, 150), Color3.fromRGB(200, 140, 120))
				emitter.Acceleration = Vector3.new(0, -2, 0)
				emitter.EmissionDirection = Enum.NormalId.Bottom
			end
			emitter.Enabled = true
		else
			local emitter = cellEmitters[key]
			if emitter then
				emitter:Destroy()
				cellEmitters[key] = nil
			end
		end
	end
end

-- Remove all visual parts (used when importing a saved grid)
function EnvironmentAlignment.clearVisuals()
	if visualFolder then
		visualFolder:Destroy()
		visualFolder = nil
	end
	visualParts = {}
	for _, emitter in pairs(cellEmitters) do
		emitter:Destroy()
	end
	cellEmitters = {}
	vegetationCache = nil
	groundHeight = nil
end

-- Get a serializable snapshot of the grid for client visualization
function EnvironmentAlignment.getGridSnapshot()
	local snapshot = {}
	for key, cell in pairs(cells) do
		local cx, cz = string.match(key, "(-?%d+),(-?%d+)")
		table.insert(snapshot, {
			cellX = tonumber(cx),
			cellZ = tonumber(cz),
			alignment = cell.alignment,
		})
	end
	return {
		cellSize = cellSize,
		globalAlignment = globalAlignment,
		cells = snapshot,
	}
end

-- Export state for DataStore persistence
function EnvironmentAlignment.exportState()
	local cellData = {}
	for key, cell in pairs(cells) do
		cellData[key] = cell.alignment
	end
	return {
		cellSize = cellSize,
		gridMinX = gridMinX,
		gridMaxX = gridMaxX,
		gridMinZ = gridMinZ,
		gridMaxZ = gridMaxZ,
		cells = cellData,
		globalAlignment = globalAlignment,
	}
end

-- Import state from saved data
function EnvironmentAlignment.importState(state)
	if not state then return end
	EnvironmentAlignment.clearVisuals()
	cellSize = state.cellSize or 50
	gridMinX = state.gridMinX or -4
	gridMaxX = state.gridMaxX or 4
	gridMinZ = state.gridMinZ or -4
	gridMaxZ = state.gridMaxZ or 4
	cells = {}
	for key, align in pairs(state.cells or {}) do
		cells[key] = { alignment = align, visualPart = nil }
	end
	-- Fill any missing cells with neutral alignment
	for cx = gridMinX, gridMaxX do
		for cz = gridMinZ, gridMaxZ do
			local key = tostring(cx) .. "," .. tostring(cz)
			if not cells[key] then
				cells[key] = { alignment = 0, visualPart = nil }
			end
		end
	end
	globalAlignment = state.globalAlignment or 0
	initialized = true
	local cellCount=0
	for _ in pairs(cells) do cellCount+=1 end
	print(string.format("[EnvironmentAlignment] Imported grid: %d cells, global alignment=%.1f",
		cellCount, globalAlignment))
end

return EnvironmentAlignment