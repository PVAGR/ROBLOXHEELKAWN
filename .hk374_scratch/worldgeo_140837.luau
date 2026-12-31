-- WorldGeo: geography is destiny.
--
-- Phase 12 of the HeelKawn vision: the world is no longer a flat bubble.
-- A seeded, deterministic CONTINENT rises from the ocean — rolling plains,
-- ridged mountain ranges, winding rivers, and an open sea beyond a noisy
-- coastline. Because generation is a pure function of the seed, the exact
-- same land rises every session, and any system can QUERY the geography
-- (height, water, slope, fertility, biome) at any point without touching
-- the Terrain instance.
--
-- Design notes:
--   * Rivers are carved noise bands rather than true downhill flow — they
--     are deterministic and queryable anywhere. True hydrology can layer on
--     top of this in a later phase.
--   * A gentle HOMELAND PLAIN is guaranteed around the origin so the first
--     settlement (stockpile, sacred build sites, spawn) always has ground.
--   * The query layer is the single source of truth for geography; every
--     gameplay system that cares about the land should read from here.
--
-- API:
--   WorldGeo.init(seed, opts)          -- configure (seed < 2^21; opts below)
--   WorldGeo.getSeed() -> number
--   WorldGeo.heightAt(x, z) -> number   -- surface Y (studs)
--   WorldGeo.isWater(x, z) -> bool
--   WorldGeo.slopeAt(x, z) -> number    -- rise per run (0 flat, 1 = 45°)
--   WorldGeo.riverProximity(x, z) -> number  -- 0..1 (1 = channel center)
--   WorldGeo.fertilityAt(x, z) -> number     -- 0..1 soil richness
--   WorldGeo.biomeAt(x, z) -> string   -- ocean|shore|plain|riverland|hill|highland|mountain
--   WorldGeo.climateAt(x, z) -> string -- temperate|desert|jungle|winter (founding biomes)
--   WorldGeo.findFlatSpot(x, z, maxRadius) -> Vector3?  -- analytic site search
--   WorldGeo.generateTerrain(terrain) -> stats  -- build the continent voxels
--
-- opts (all optional): worldSize, seaLevel, plainRadius, plainHeight,
--   hillHeight, mountainHeight

local WorldGeo = {}

local state = {
	seed = 1,
	worldSize = 1000,
	seaLevel = 40,
	plainRadius = 70,
	plainHeight = 44,
	hillHeight = 18,
	mountainHeight = 90,
	initialized = false,
}

-- ============================================================
-- DETERMINISTIC NOISE
-- ============================================================
-- Integer lattice hash -> smooth value noise -> fBm. Everything is a pure
-- function of (x, z, seed) so the continent is reproducible from the seed
-- alone — no heightmap needs to be saved.

local function hash2(ix, iz, seed)
	-- All operands stay well below 2^53 so double arithmetic is exact.
	local h = (ix * 374761393 + iz * 668265263 + seed * 1442695041) % 2147483647
	h = (h * 1274126177) % 2147483647
	return (h + 1) / 2147483648  -- 0..1
end

local function smooth(t)
	return t * t * (3 - 2 * t)
end

local function smoothstep(a, b, t)
	t = math.clamp((t - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function valueNoise(x, z, seed)
	local x0 = math.floor(x)
	local z0 = math.floor(z)
	local sx = smooth(x - x0)
	local sz = smooth(z - z0)
	local n00 = hash2(x0, z0, seed)
	local n10 = hash2(x0 + 1, z0, seed)
	local n01 = hash2(x0, z0 + 1, seed)
	local n11 = hash2(x0 + 1, z0 + 1, seed)
	local a = n00 + (n10 - n00) * sx
	local b = n01 + (n11 - n01) * sx
	return a + (b - a) * sz  -- 0..1
end

local function fbm(x, z, seed, octaves, freq)
	local sum = 0
	local amp = 1
	local total = 0
	for o = 1, octaves do
		sum += valueNoise(x * freq, z * freq, seed + o * 131) * amp
		total += amp
		amp *= 0.5
		freq *= 2
	end
	return sum / total  -- 0..1
end

-- ============================================================
-- THE CELESTIAL MOUNTAINS
-- ============================================================
-- Phase 19: two colossal sentinels on opposite sides of the world,
-- roughly three times taller than anything else on the map. Each rises
-- to a FIXED FLAT SUMMIT so a great tree can stand on level ground —
-- the Sun Tree in the east, the Moon Tree in the west. From the world
-- below their trees are the lights of the sky; the ordinary sun and
-- moon are gone.

local CELESTIAL_PEAK_Y = 400    -- summit height (old tallest peak was ~130)
local CELESTIAL_PLATEAU = 26   -- flat summit radius (studs)
local CELESTIAL_RADIUS = 340   -- full influence radius (studs)
local CELESTIAL_MOUNTAINS = {
	{ x =  620, z = 0, tree = "sun" },   -- east: the Sun Tree
	{ x = -620, z = 0, tree = "moon" },  -- west: the Moon Tree
}

-- ============================================================
-- THE FOUNDING BIOMES (Phase 19, Block B)
-- ============================================================
-- The celestial trees shape the climates of the world: the Sun
-- Tree's endless radiance scorches the eastern lands into desert,
-- the Moon Tree's pale light chills the west into lasting winter,
-- and the wet southern lowlands rise into dense high forest — the
-- jungle. The north and the homeland plain stay temperate. Climate
-- is a pure function of (x, z, seed) like everything else, so the
-- biomes rise in the same places every session.

local BIOME_EDGE = 250      -- distance from the axis where climates begin
local BIOME_JITTER = 70     -- noise wander of the climate borders (studs)
local HOME_TEMPERATE = 170  -- the homeland plain stays temperate

function WorldGeo.climateAt(x, z)
	local seed = state.seed
	if math.sqrt(x * x + z * z) < HOME_TEMPERATE then
		return "temperate"
	end
	local wanderX = (fbm(x, z, seed + 801, 2, 0.004) - 0.5) * 2 * BIOME_JITTER
	local wanderZ = (fbm(x, z, seed + 803, 2, 0.004) - 0.5) * 2 * BIOME_JITTER
	if x > BIOME_EDGE + wanderX then return "desert" end   -- the Sun Tree's side
	if x < -BIOME_EDGE - wanderX then return "winter" end -- the Moon Tree's side
	if z > BIOME_EDGE + wanderZ then return "jungle" end  -- the southern high forest
	return "temperate"
end

-- ============================================================
-- THE SHAPE OF THE LAND
-- ============================================================

-- Continent mask: 1 deep inland, 0 open ocean. The coastline wanders
-- with large-scale noise so no two continents share a silhouette.
local function continentMask(x, z, seed, worldSize)
	local d = math.sqrt(x * x + z * z) / worldSize
	local coast = fbm(x, z, seed + 11, 3, 0.0035)
	-- Less sea: coast pushed outward and land lifted (x1.3) so the continent fills the map.
	return math.min(1, (1 - smoothstep(0.78 + (coast - 0.5) * 0.22, 1.0, d)) * 1.3)
end

-- River field: winding bands where a low-frequency noise channel crosses
-- its midline. Returns 0..1 strength (1 = channel center).
local function riverField(x, z, seed)
	local n = fbm(x, z, seed + 71, 3, 0.0015)
	local r = 1 - math.abs(n * 2 - 1)
	-- Narrow rivers: a thin moat, not a flood.
	return smoothstep(0.935, 0.985, r)
end

function WorldGeo.init(seed, opts)
	opts = opts or {}
	-- Defensive: a nil or non-number seed keeps the last configured seed
	-- (state.seed defaults to 1) instead of crashing hash math.
	if type(seed) ~= "number" then seed = state.seed end
	state.seed = math.floor(math.abs(seed)) % 2097152  -- keep hash math exact
	state.worldSize = opts.worldSize or 1000
	state.seaLevel = math.floor((opts.seaLevel or 40) / 4 + 0.5) * 4  -- voxel-aligned
	state.plainRadius = opts.plainRadius or 70
	state.plainHeight = opts.plainHeight or 44
	state.hillHeight = opts.hillHeight or 18
	state.mountainHeight = opts.mountainHeight or 90
	state.initialized = true
end

function WorldGeo.getSeed()
	return state.seed
end

--- Surface height at any point (pure function of the seed).
function WorldGeo.heightAt(x, z)
	local S = state
	local seed = S.seed

	local mask = continentMask(x, z, seed, S.worldSize)

	-- Rolling hills across the land
	local hills = (fbm(x, z, seed + 23, 4, 0.009) - 0.5) * 2 * S.hillHeight

	-- Mountains: ridged noise squared (sharp peaks), only where the land is
	-- drawn to rise — deep inland and inside noise-selected highland regions.
	local ridge = 1 - math.abs(fbm(x, z, seed + 37, 4, 0.0032) * 2 - 1)
	local mMask = smoothstep(0.30, 0.62, mask)
		* smoothstep(0.55, 0.85, fbm(x, z, seed + 53, 2, 0.0021))
	local mountains = ridge * ridge * S.mountainHeight * mMask

	-- Base land: ocean floor falls away from the coast; inland sits a little
	-- above sea level so low spots become lakes rather than half the world.
	local h = S.seaLevel - 16 + mask * (24 + hills + mountains)

	-- Rivers: carve winding channels toward the sea. In the mountains they
	-- cut gorges (at most 32 studs down); on plains they run shallow.
	local rf = riverField(x, z, seed)
	if rf > 0 and h > S.seaLevel - 4 then
		local target = math.max(S.seaLevel - 4, h - 32)
		h += (math.min(h, target) - h) * rf
	end

	-- Homeland plain: a guaranteed gentle clearing around the origin where
	-- the first settlement awakens. Fades out over 50 studs of blend.
	local cd = math.sqrt(x * x + z * z)
	if cd < S.plainRadius + 50 then
		local blend = 1 - smoothstep(S.plainRadius, S.plainRadius + 50, cd)
		local plain = S.plainHeight + (fbm(x, z, seed + 97, 2, 0.02) - 0.5) * 3
		h += (plain - h) * blend
	end

	-- Celestial mountains: blend each summit up to its fixed flat peak.
	-- The flanks are deliberately steep — these are difficult mountains,
	-- climbed only by those who would see the trees in their full form.
	for m = 1, #CELESTIAL_MOUNTAINS do
		local cm = CELESTIAL_MOUNTAINS[m]
		local cdx, cdz = x - cm.x, z - cm.z
		local cd2 = cdx * cdx + cdz * cdz
		if cd2 < CELESTIAL_RADIUS * CELESTIAL_RADIUS then
			local t = 1 - smoothstep(CELESTIAL_PLATEAU, CELESTIAL_RADIUS, math.sqrt(cd2))
			h += (CELESTIAL_PEAK_Y - h) * t
		end
	end

	return h
end

function WorldGeo.isWater(x, z)
	return WorldGeo.heightAt(x, z) < state.seaLevel - 0.5
end

--- Sea level — the surface height of ocean, lake, and river water.
function WorldGeo.getSeaLevel()
	return state.seaLevel
end

--- The celestial mountains and their summit trees (Phase 19).
--- Returns a fresh list: { x, z, tree = "sun"|"moon", peakY }.
function WorldGeo.getCelestialMountains()
	local out = {}
	for m = 1, #CELESTIAL_MOUNTAINS do
		local cm = CELESTIAL_MOUNTAINS[m]
		out[m] = { x = cm.x, z = cm.z, tree = cm.tree, peakY = CELESTIAL_PEAK_Y }
	end
	return out
end

--- Steepness as rise-per-run (0 flat, 1 = 45 degrees).
function WorldGeo.slopeAt(x, z)
	local d = 8
	local h = WorldGeo.heightAt(x, z)
	local dx = math.abs(WorldGeo.heightAt(x + d, z) - h)
	local dz = math.abs(WorldGeo.heightAt(x, z + d) - h)
	return math.max(dx, dz) / d
end

--- River closeness 0..1. Suppressed inside the homeland plain (the plain
--- is blended flat, so no river shows there — keep queries consistent).
function WorldGeo.riverProximity(x, z)
	local cd = math.sqrt(x * x + z * z)
	local suppress = smoothstep(state.plainRadius * 0.5, state.plainRadius, cd)
	return riverField(x, z, state.seed) * suppress
end

--- Soil richness 0..1: river valleys are the prize, mountains are thin,
--- steep ground washes away.
function WorldGeo.fertilityAt(x, z)
	local S = state
	local h = WorldGeo.heightAt(x, z)
	if h < S.seaLevel + 0.5 then return 0 end
	local slope = WorldGeo.slopeAt(x, z)
	local water = WorldGeo.riverProximity(x, z)
	local alt = h - S.seaLevel
	-- Climate colors the soil: desert is thin, jungle is rich, winter is slow
	local climate = WorldGeo.climateAt(x, z)
	local f = 0.30
		+ 0.40 * water
		+ 0.20 * (1 - smoothstep(0.12, 0.45, slope))
		- 0.45 * smoothstep(28, 70, alt)
		- 0.35 * smoothstep(0.35, 0.85, slope)
	if climate == "desert" then
		f -= 0.22
	elseif climate == "jungle" then
		f += 0.12
	elseif climate == "winter" then
		f -= 0.10
	end
	return math.clamp(f, 0, 1)
end

--- Coarse biome label for gameplay decisions.
function WorldGeo.biomeAt(x, z)
	local S = state
	local rel = WorldGeo.heightAt(x, z) - S.seaLevel
	if rel < -0.5 then return "ocean" end
	if rel < 2.5 then return "shore" end
	if rel > 62 then return "mountain" end
	if rel > 42 then return "highland" end
	if WorldGeo.slopeAt(x, z) > 0.35 then return "hill" end
	if WorldGeo.riverProximity(x, z) > 0.15 then return "riverland" end
	return "plain"
end

--- Analytic flat-ground search: expanding rings around (x, z), no raycasts.
--- Returns the first spot above water with gentle slope, or nil.
function WorldGeo.findFlatSpot(x, z, maxRadius)
	maxRadius = maxRadius or 300
	for r = 0, maxRadius, 12 do
		local steps = r == 0 and 1 or 8
		for k = 1, steps do
			local a = (k / math.max(steps, 1)) * math.pi * 2
			local px = x + math.cos(a) * r
			local pz = z + math.sin(a) * r
			local h = WorldGeo.heightAt(px, pz)
			if h > state.seaLevel + 1.5 and WorldGeo.slopeAt(px, pz) < 0.22 then
				return Vector3.new(px, h, pz)
			end
		end
	end
	return nil
end

-- ============================================================
-- TERRAIN GENERATION
-- ============================================================
-- Writes the continent into Roblox Terrain with chunked WriteVoxels.
-- Two passes: (1) analytic height grid, (2) voxel fill with materials and
-- fractional occupancy for smooth surfaces.

local VOXEL_RES = 4      -- Roblox terrain voxel size (studs)
local CHUNK = 64        -- voxels per chunk axis (256 studs — the WriteVoxels limit)
local MIN_Y = -112       -- extended rock column for excavation; retain a protective bottom layer
local MAX_Y = 416       -- absolute cap of the written column (celestial summits ~400)

function WorldGeo.generateTerrain(terrain, undergroundOnly)
	local S = state
	local seed = S.seed
	if not undergroundOnly then terrain:Clear() end

	local half = S.worldSize
	local minV = math.floor(-half / VOXEL_RES)          -- first voxel index (X and Z)
	local span = math.ceil(half / VOXEL_RES) * 2        -- voxel columns per axis
	local yv0 = math.floor(MIN_Y / VOXEL_RES)

	-- Pass 1: the height grid (one analytic evaluation per column)
	local heights = {}
	local landColumns = 0
	local peak = -math.huge
	for a = 1, span do
		local wx = (minV + a - 1 + 0.5) * VOXEL_RES
		local row = {}
		for b = 1, span do
			local wz = (minV + b - 1 + 0.5) * VOXEL_RES
			local h = WorldGeo.heightAt(wx, wz)
			row[b] = h
			if h >= S.seaLevel then
				landColumns += 1
				if h > peak then peak = h end
			end
		end
		heights[a] = row
        if a % 8 == 0 then task.wait() end
	end

	-- Pass 2: voxel fill, chunk by chunk
	local chunksWritten = 0
	local function colHeight(a, b)
		local row = heights[math.clamp(a, 1, span)]
		return row[math.clamp(b, 1, span)]
	end

	for ca = 1, span, CHUNK do
		for cb = 1, span, CHUNK do
			local nx = math.min(CHUNK, span - ca + 1)
			local nz = math.min(CHUNK, span - cb + 1)

			-- Column top for this chunk: the tallest surface within the chunk
			-- plus air headroom (capped at MAX_Y). Ocean chunks stop just above
			-- the sea, so the colossal celestial peaks only cost the chunks
			-- they actually occupy.
			local topV
			if undergroundOnly then
				topV = math.ceil(8 / VOXEL_RES)
			else
				local chunkMax = -math.huge
				for ia = 1, nx do
					local rowH = heights[ca + ia - 1]
					for ib = 1, nz do
						local hh = rowH[cb + ib - 1]
						if hh > chunkMax then chunkMax = hh end
					end
				end
				topV = math.min(math.ceil((chunkMax + 16) / VOXEL_RES), math.ceil(MAX_Y / VOXEL_RES))
				local seaTopV = math.ceil(S.seaLevel / VOXEL_RES) + 2
				if topV < seaTopV then topV = seaTopV end
			end
			local ny = topV - yv0

			local materials = {}
			local occupancy = {}

			for a = 1, nx do
				local gi = ca + a - 1
				local colsM = {}  -- colsM[b] = y-indexed material column
				local colsO = {}
				for b = 1, nz do
					local gj = cb + b - 1
					local h = heights[gi][gj]

					-- Slope from grid neighbors (no extra noise evaluations)
					local slope = math.max(
						math.abs(colHeight(gi + 1, gj) - h),
					math.abs(colHeight(gi - 1, gj) - h),
					math.abs(colHeight(gi, gj + 1) - h),
					math.abs(colHeight(gi, gj - 1) - h)
					) / VOXEL_RES

					-- Surface material: altitude + steepness + noise blending, so the
					-- land reads as a living place — meadow patchwork, muddy
					-- riverbanks, rippled dunes, inland deserts, varied mountain
					-- stone, ragged snowlines.
					local wx = (minV + gi - 1 + 0.5) * VOXEL_RES
					local wz = (minV + gj - 1 + 0.5) * VOXEL_RES
					local rel = h - S.seaLevel
					local climate = WorldGeo.climateAt(wx, wz)
					local meadow = fbm(wx, wz, seed + 211, 3, 0.013)
					local stoneKind = fbm(wx, wz, seed + 223, 2, 0.008)
					local snowLine = 62 + (fbm(wx, wz, seed + 227, 2, 0.02) - 0.5) * 16
					local dryness = fbm(wx, wz, seed + 239, 3, 0.006)
					local duneRipple = fbm(wx, wz, seed + 241, 2, 0.045)
                    local aquifer=math.abs(fbm(wx,wz,seed+719,3,0.004)-0.5)<0.055
                    local aquiferTop=-24-math.floor(fbm(wx,wz,seed+727,2,0.003)*5)*4
                    local caveField=fbm(wx,wz,seed+731,3,0.018)
                    local caveTop=-8-math.floor(fbm(wx,wz,seed+733,2,0.007)*5)*4
                    local deepCave=fbm(wx,wz,seed+739,3,0.014)
                    local deepTop=-64-math.floor(fbm(wx,wz,seed+743,2,0.009)*4)*4
					local surfaceMat
					if rel < 2.5 then
						-- Shores and lake beds: frozen glass under the winter sky;
						-- wind-rippled dune sand with sandstone ribs elsewhere
						if climate == "winter" then
							surfaceMat = Enum.Material.Ice
						elseif duneRipple > 0.55 or stoneKind > 0.62 then
							surfaceMat = Enum.Material.Sandstone
						else
							surfaceMat = Enum.Material.Sand
						end
					elseif rel > snowLine then
						surfaceMat = Enum.Material.Snow       -- snowy peaks, ragged edge
					elseif rel > 42 or slope > 0.85 then
						-- High ground and cliffs: four-stone patchwork, not one flat rock
						if stoneKind > 0.66 then
							surfaceMat = Enum.Material.Basalt
						elseif stoneKind < 0.34 then
							surfaceMat = Enum.Material.Limestone
						elseif stoneKind > 0.52 then
							surfaceMat = Enum.Material.Rock
						else
							surfaceMat = Enum.Material.Slate
						end
					-- Founding biomes: winter lowlands hold lasting snow,
					-- the desert is sun-scorched dune fields, the jungle
					-- floor is deep leaf litter and muddy clearings
					elseif climate == "winter" then
						surfaceMat = Enum.Material.Snow
					elseif climate == "desert" then
						surfaceMat = (duneRipple > 0.52 or stoneKind > 0.66)
							and Enum.Material.Sandstone or Enum.Material.Sand
					elseif climate == "jungle" then
						if WorldGeo.riverProximity(wx, wz) > 0.25 and rel < 10 then
							surfaceMat = Enum.Material.Mud
						elseif meadow > 0.40 then
							surfaceMat = Enum.Material.LeafyGrass
						else
							surfaceMat = Enum.Material.Ground
						end
					elseif dryness > 0.64 and slope < 0.45 and rel > 6 and rel < 30
						and WorldGeo.riverProximity(wx, wz) < 0.1
						and math.sqrt(wx * wx + wz * wz) > 130 then
						-- Inland desert: sun-baked dune fields far from any river,
						-- rippled sand with sandstone ridges — never near home
						surfaceMat = (duneRipple > 0.52 or stoneKind > 0.66)
							and Enum.Material.Sandstone or Enum.Material.Sand
					elseif WorldGeo.riverProximity(wx, wz) > 0.25 and rel < 10 then
						surfaceMat = Enum.Material.Mud         -- riverbanks
					elseif meadow > 0.58 then
						surfaceMat = Enum.Material.LeafyGrass   -- meadow patchwork
					else
						surfaceMat = Enum.Material.Grass
					end

					local surfY = math.floor(h / VOXEL_RES)
					local mCol = {}
					local oCol = {}
					for y = yv0, topV - 1 do
						local bottom = y * VOXEL_RES
						local occ = math.clamp((h - bottom) / VOXEL_RES, 0, 1)
						local mat
						if occ > 0 then
							if y == surfY then
								mat = surfaceMat
							elseif y >= surfY - 2 then
								mat = Enum.Material.Ground
							else
                                mat = Enum.Material.Rock
                                if bottom<8 then
                                 if bottom>=-100 and aquifer and bottom<=aquiferTop and bottom>aquiferTop-8 and bottom<h-16 then mat=Enum.Material.Water
                                 elseif bottom>=-96 and bottom<h-16 and ((caveField>0.60 and bottom<=caveTop and bottom>caveTop-12) or (deepCave>0.60 and bottom<=deepTop and bottom>deepTop-12)) then mat=Enum.Material.Air; occ=0
                                 elseif stoneKind>0.66 then mat=Enum.Material.Basalt
                                 elseif stoneKind<0.34 then mat=Enum.Material.Limestone
                                 elseif stoneKind<0.48 then mat=Enum.Material.Slate end
                                end
                            end
						else
							if bottom < S.seaLevel then
								mat = Enum.Material.Water
								occ = 1
							else
								mat = Enum.Material.Air
								occ = 0
							end
						end
						mCol[y - yv0 + 1] = mat
						oCol[y - yv0 + 1] = occ
					end
					colsM[b] = mCol
					colsO[b] = oCol
				end
				-- Transpose to the layout WriteVoxels expects: [x][y][z]
				local mSlice = table.create(ny)
				local oSlice = table.create(ny)
				for yi = 1, ny do
					local mz = table.create(nz)
					local oz = table.create(nz)
					for b = 1, nz do
						mz[b] = colsM[b][yi]
						oz[b] = colsO[b][yi]
					end
					mSlice[yi] = mz
					oSlice[yi] = oz
				end
				materials[a] = mSlice
				occupancy[a] = oSlice
			end

				local region = Region3.new(
					Vector3.new((minV + ca - 1) * VOXEL_RES, yv0 * VOXEL_RES, (minV + cb - 1) * VOXEL_RES),
					Vector3.new((minV + ca - 1 + nx) * VOXEL_RES, topV * VOXEL_RES, (minV + cb - 1 + nz) * VOXEL_RES)
				)
				terrain:WriteVoxels(region, VOXEL_RES, materials, occupancy)
				chunksWritten += 1
				task.wait() -- yield every chunk, including the deeper underground pass
			end
		end

	-- Water: clear teal mountain water — cold rivers and a living sea.
	terrain.WaterColor = Color3.fromRGB(45, 102, 110)
	terrain.WaterWaveSize = 0.18
	terrain.WaterWaveSpeed = 14
	terrain.WaterTransparency = 0.72
	terrain.WaterReflectance = 0.35

	return {
		seed = S.seed,
		columns = span * span,
		landColumns = landColumns,
		landPercent = math.floor(landColumns / (span * span) * 100 + 0.5),
		peakHeight = peak > -math.huge and peak or 0,
		chunks = chunksWritten,
	}
end

-- ============================================================
-- DECORATION SCATTER
-- ============================================================
-- Deterministic cosmetic life: weathered boulders and wildflower
-- patches strewn across the settled core. Purely cosmetic (gameplay
-- resources are separate systems), idempotent by seed, and kept clear
-- of the homeland's build sites near the origin.

local FLOWER_COLORS = {
	Color3.fromRGB(238, 232, 214),  -- white
	Color3.fromRGB(238, 205, 92),   -- buttercup
	Color3.fromRGB(168, 148, 220),  -- lavender
	Color3.fromRGB(226, 148, 138),  -- rose
	Color3.fromRGB(150, 190, 235),  -- bluebell
}

function WorldGeo.generateDecorations(parent)
	local S = state
	local folder = Instance.new("Folder")
	folder.Name = "HeelKawnDecor"

	local boulders, flowers = 0, 0
	for gx = -360, 360, 18 do
		for gz = -360, 360, 18 do
			local jx = gx + (hash2(gx, gz, S.seed + 301) - 0.5) * 16
			local jz = gz + (hash2(gx, gz, S.seed + 307) - 0.5) * 16
			local h = WorldGeo.heightAt(jx, jz)
			local rel = h - S.seaLevel
			if rel > 2.5 and WorldGeo.slopeAt(jx, jz) < 0.5 then
				local dist = math.sqrt(jx * jx + jz * jz)
				local roll = hash2(gx, gz, S.seed + 311)
				if dist > 45 and rel < 45 and roll < 0.055 then
					-- A boulder: weathered stone, settled into the ground
					local size = 1.4 + hash2(gx, gz, S.seed + 313) * 2.6
					local rock = Instance.new("Part")
					rock.Name = "Boulder"
					rock.Material = hash2(gx, gz, S.seed + 317) > 0.5
						and Enum.Material.Rock or Enum.Material.Slate
					rock.Color = Color3.new(
						0.42 + hash2(gx, gz, S.seed + 319) * 0.14,
						0.40 + hash2(gx, gz, S.seed + 323) * 0.12,
						0.38 + hash2(gx, gz, S.seed + 331) * 0.10)
					rock.Size = Vector3.new(
						size,
						size * (0.6 + hash2(gx, gz, S.seed + 337) * 0.5),
						size * (0.8 + hash2(gx, gz, S.seed + 341) * 0.4))
					rock.CFrame = CFrame.new(jx, h + rock.Size.Y * 0.25, jz)
						* CFrame.Angles(0, hash2(gx, gz, S.seed + 347) * math.pi * 2, 0)
					rock.Anchored = true
					rock.TopSurface = Enum.SurfaceType.Smooth
					rock.BottomSurface = Enum.SurfaceType.Smooth
					rock.Parent = folder
					boulders += 1
				elseif roll > 0.55 and rel < 40 and WorldGeo.riverProximity(jx, jz) < 0.3 then
					-- A wildflower patch: 2-4 small blooms
					local count = 2 + math.floor(hash2(gx, gz, S.seed + 353) * 3)
					for f = 1, count do
						local fx = jx + (hash2(gx + f, gz, S.seed + 359) - 0.5) * 6
						local fz = jz + (hash2(gx, gz + f, S.seed + 367) - 0.5) * 6
						local fh = WorldGeo.heightAt(fx, fz)
						if fh - S.seaLevel > 2.5 then
							local bloom = Instance.new("Part")
							bloom.Name = "Wildflower"
							bloom.Material = Enum.Material.SmoothPlastic
							bloom.Color = FLOWER_COLORS[1 + math.floor(
								hash2(gx + f * 7, gz + f * 3, S.seed + 373) * #FLOWER_COLORS)]
							bloom.Size = Vector3.new(0.28, 0.5, 0.28)
							bloom.CFrame = CFrame.new(fx, fh + 0.22, fz)
							bloom.Anchored = true
							bloom.CanCollide = false
							bloom.CanQuery = false
							bloom.CanTouch = false
							bloom.TopSurface = Enum.SurfaceType.Smooth
							bloom.BottomSurface = Enum.SurfaceType.Smooth
							bloom.Parent = folder
							flowers += 1
						end
					end
				end
			end
		end
	end

	folder.Parent = parent
	return { boulders = boulders, flowers = flowers }
end

return WorldGeo