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
local Range315=require(script.Parent.GreatRange)
local LARGE_MAINLAND_PROFILE=371
local LARGE_MAINLAND_HALF=4200
-- D1: profile-371 sacred geography is deterministic and independent of the
-- mutable mainland seed. Keep the canonical value so existing fresh-world
-- terrain and the legacy fixed-chart look remain as close as possible.
local SACRED_GENERATION_SEED=4401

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

local function isProfile371()
	return state.mainlandHalf and state.mainlandHalf>2400
end
local function sacredSeed()
	return isProfile371() and SACRED_GENERATION_SEED or state.seed
end

-- ============================================================
-- DETERMINISTIC NOISE
-- ============================================================
-- Integer lattice hash -> smooth value noise -> fBm. Everything is a pure
-- function of (x, z, seed) so the continent is reproducible from the seed
-- alone — no heightmap needs to be saved.

local mFloor,mAbs,mMax,mMin,mClamp,mSqrt,mCeil=math.floor,math.abs,math.max,math.min,math.clamp,math.sqrt,math.ceil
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
	t = mClamp((t - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function valueNoise(x, z, seed)
	local x0 = mFloor(x)
	local z0 = mFloor(z)
	local fx = x - x0
	local fz = z - z0
	local sx = fx * fx * (3 - 2 * fx)
	local sz = fz * fz * (3 - 2 * fz)
	local ss = seed * 1442695041
	local hx0 = x0 * 374761393 + ss
	local hx1 = hx0 + 374761393
	local hz0 = z0 * 668265263
	local hz1 = hz0 + 668265263
	local h00 = (((hx0 + hz0) % 2147483647) * 1274126177) % 2147483647
	local h10 = (((hx1 + hz0) % 2147483647) * 1274126177) % 2147483647
	local h01 = (((hx0 + hz1) % 2147483647) * 1274126177) % 2147483647
	local h11 = (((hx1 + hz1) % 2147483647) * 1274126177) % 2147483647
	local n00 = (h00 + 1) * (1 / 2147483648)
	local n10 = (h10 + 1) * (1 / 2147483648)
	local n01 = (h01 + 1) * (1 / 2147483648)
	local n11 = (h11 + 1) * (1 / 2147483648)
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
local CELESTIAL_PLATEAU = 70   -- flat summit radius (studs)
local CELESTIAL_RADIUS = 650   -- full influence radius (studs)
local CELESTIAL_MOUNTAINS = {
	{ x =  3350, z = 0, tree = "sun" },   -- east: the Sun Tree, across open water
	{ x = -3350, z = 0, tree = "moon" },  -- west: the Moon Tree, across open water
}
-- The rev-7 summits were built inside the mainland. Keep these bounds only
-- for the one-time, same-seed migration that restores their old terrain.
local LEGACY_CELESTIAL_MOUNTAINS = {
	{ x =  620, z = 0 },
	{ x = -620, z = 0 },
}
local CELESTIAL_WRITE_MARGIN = 450 -- ocean apron around each island, including its bridge approach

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

-- ============================================================
-- THE LAND OF DREAMING (Phase 19, Block C)
-- ============================================================
-- A separate dreamlike country across the northern ocean: no day
-- or night there, always beautiful and bright, hidden behind a
-- veil of fog. Only the bestowed — granted the sight by the
-- world's host, or the most pure of people who sacrificed and
-- frontiered for others — may perceive it. Geography stays a pure
-- function of (x, z, seed), so the dreaming shore rises in the
-- same place every session.

-- Dreamland and Amarith are one realm. Dreamland is the legacy geographic alias.
local REALM_NAME = "Amarith"
local DREAM_CENTER = { x = 0, z = -4310 }  -- far across the northern ocean
local DREAM_RADIUS = 920                  -- island radius (studs); over four times the former land area
local DREAM_WRITE_MARGIN = 430             -- extra ocean written around it
local DREAM_LIFT = 18                     -- the dreaming country rides high above its pale shore
local DREAM_HIGH_RISE = 110                -- broad, gentle central highlands
-- Sacred islands retain their established public coordinates in all profiles.
-- Profile 371 changes the mainland chart, not keeper/celestial save anchors.
local function sacredWorldScale() return 2 end

-- Dreamland mask: 1 deep inside the island, 0 open ocean. The
-- shore wanders with its own noise so the veil coast is never straight.
local function dreamMask(x, z, seed)
 local dx, dz = x - DREAM_CENTER.x, z - DREAM_CENTER.z
 local d = math.sqrt((dx / 1.06)^2 + (dz / 0.97)^2) / DREAM_RADIUS
 if d >= 1.13 then return 0 end
 local a = math.atan2(dz, dx)
 local coast = fbm(x, z + 1460, seed + 911, 3, 0.004)
 local edge = 0.86 + 0.11 * math.sin(a*3+0.7) + 0.07 * math.cos(a*5-0.4) + (coast-0.5)*0.18
 return 1 - smoothstep(edge-0.23, math.min(1.13,edge+0.18), d)
end

-- Broad habitable terraces are geographically defined, not placed on floating air.
local DREAM_SITES = {
 {name="Aelion",x=0,z=0,y=84,r=155},
 {name="Thalorien",x=-310,z=60,y=69,r=85},
 {name="Lumathis",x=300,z=-125,y=88,r=90},
 {name="Calanthera",x=15,z=480,y=52,r=76},
 {name="Vetharûn",x=-95,z=-420,y=102,r=76},
}
function WorldGeo.getRealmIdentity() return {canonical=REALM_NAME,aliases={"Dreamland","Dream Land","Amarith"}} end
function WorldGeo.getAmarithLandmarks() return WorldGeo.getDreamLandmarks() end
function WorldGeo.getDreamLandmarks()
 local out={}
 for i,site in ipairs(DREAM_SITES) do
		local scale=sacredWorldScale()
		out[i]={name=site.name,x=(DREAM_CENTER.x+site.x)*scale,z=(DREAM_CENTER.z+site.z)*scale,y=state.seaLevel+site.y-40,r=site.r*scale}

 end
 return out
end

local function dreamHeight(x,z,seed,sea,mask)
 local dx,dz=x-DREAM_CENTER.x,z-DREAM_CENTER.z
 local n=fbm(x,z+1460,seed+953,4,0.006)
 local ridge=1-math.abs(2*fbm(x,z+1460,seed+971,3,0.004)-1)
 local high=math.exp(-((dx+300)/260)^2-((dz+360)/300)^2)*220
  +math.exp(-((dx-390)/230)^2-((dz+310)/310)^2)*260
  +math.exp(-((dx+470)/180)^2-((dz-170)/250)^2)*66
 local h=sea-22+mask*(57+36*(n-0.5)+high*(0.5+0.5*ridge*ridge))
 -- A sheltered sea inlet, opening south into the ocean, with asymmetric banks.
 local channelX=120+80*math.sin((dz-260)/220)
 local channel= (1-smoothstep(48,120,math.abs(dx-channelX)))*smoothstep(150,420,dz)
 h=h+(sea-12-h)*channel
 for _,site in ipairs(DREAM_SITES) do
  local d=math.sqrt((dx-site.x)^2+(dz-site.z)^2)
  local blend=1-smoothstep(site.r,site.r+56,d)
  h=h+(sea+site.y-40-h)*blend
 end
 return h
end

-- Preserve the old settled core and blend outward to a 2:1 horizontal scale.
-- The large new-world profile owns its full procedural mainland directly.
local function chart(x,z)
 if state.mainlandHalf and state.mainlandHalf>2400 then return x,z end
 local r2=x*x+z*z
 if r2>=640*640 then return x*.5,z*.5 end
 if r2<=180*180 then return x,z end
 local r=math.sqrt(r2)
 local k=(180+(r-180)*140/460)/r
 return x*k,z*k
end

-- Sacred islands keep their established world coordinates in every profile.
-- Large mainlands use world coordinates directly, but their remote islands
-- still use the original doubled chart (keepers and save positions depend on it).
local function sacredChart(x,z)
 if state.mainlandHalf and state.mainlandHalf>2400 then return x*.5,z*.5 end
 return chart(x,z)
end
function WorldGeo.climateAt(x, z)
 if Range315.outerContains(x,z) then return z<0 and "winter" or "jungle" end
 local sx,sz=sacredChart(x,z)
 local seed=state.seed
 local sseed=sacredSeed()
 if dreamMask(sx,sz,sseed)>(isProfile371() and 0 or 0.35) then return "dreaming" end
 for _,cm in ipairs(CELESTIAL_MOUNTAINS) do
  if (sx-cm.x)^2+(sz-cm.z)^2<CELESTIAL_RADIUS^2 then return "celestial" end
 end
 x,z=chart(x,z)
	if x * x + z * z < HOME_TEMPERATE * HOME_TEMPERATE then
		return "temperate"
	end
	if x > BIOME_EDGE + BIOME_JITTER then return "desert" end
	if x < -BIOME_EDGE - BIOME_JITTER then return "winter" end
	if x >= BIOME_EDGE - BIOME_JITTER or x <= -BIOME_EDGE + BIOME_JITTER then
		local wanderX = (fbm(x, z, seed + 801, 2, 0.004) - 0.5) * 2 * BIOME_JITTER
		if x > BIOME_EDGE + wanderX then return "desert" end   -- the Sun Tree's side
		if x < -BIOME_EDGE - wanderX then return "winter" end -- the Moon Tree's side
	end
	if z > BIOME_EDGE + BIOME_JITTER then return "jungle" end
	if z < -BIOME_EDGE - BIOME_JITTER then return "temperate" end
	local wanderZ = (fbm(x, z, seed + 803, 2, 0.004) - 0.5) * 2 * BIOME_JITTER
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
 if d >= 1 then return 0 end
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
	state.worldSize = (opts.worldSize or 2400)/2
	state.mainlandHalf = opts.mainlandHalf or state.worldSize
	state.freshWorld = opts.freshWorld==true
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

function WorldGeo.getSacredSeed()
	return sacredSeed()
end

function WorldGeo.getSacredGenerationPolicy()
	return isProfile371() and "Profile371FixedSubseed" or "LegacyWorldSeed"
end

function WorldGeo.getWorldSize()
	return state.mainlandHalf and state.mainlandHalf>2400 and state.mainlandHalf or state.worldSize*2
end

function WorldGeo.getMainlandHalf()
	return state.mainlandHalf or state.worldSize
end
function WorldGeo.isFreshWorld() return state.freshWorld==true end

--- Surface height at any point (pure function of the seed).
function WorldGeo.heightAt(x, z)
 if z>2400 or z< -11564 then
  local h=Range315.outerHeight(x,z,state.seed)
  if h then return h end
 end
	local originalX,originalZ=x,z
 local sacredX,sacredZ=sacredChart(x,z)
 x,z=chart(x,z)
	local S = state
	local seed = S.seed
	local sseed = sacredSeed()

	local cmask = state.mainlandHalf and state.mainlandHalf>2400 and continentMask(x, z, seed, S.worldSize) or continentMask(x, z, seed, S.worldSize)
	local dmask = dreamMask(sacredX, sacredZ, sseed)
	local mask = math.max(cmask, dmask)

 local h=S.seaLevel-16
 if dmask>0 then
  h=dreamHeight(sacredX,sacredZ,sseed,S.seaLevel,dmask)
 elseif cmask>0 then
	-- Rolling hills across the land
	local hills = (fbm(x, z, seed + 23, 4, 0.009) - 0.5) * 2 * S.hillHeight

	-- Mountains: ridged noise squared (sharp peaks), only where the land is
	-- drawn to rise — deep inland and inside noise-selected highland regions.
	local ridge = 1 - math.abs(fbm(x, z, seed + 37, 4, 0.0032) * 2 - 1)
	local mMask = smoothstep(0.30, 0.62, mask)
		* smoothstep(0.55, 0.85, fbm(x, z, seed + 53, 2, 0.0021))
	local mountains = ridge * ridge * S.mountainHeight * mMask * (1 - dmask)

	-- Base land: ocean floor falls away from the coast; inland sits a little
	-- above sea level so low spots become lakes rather than half the world.
	h = S.seaLevel - 16 + mask * (24 + hills + mountains)

	-- Rivers: carve winding channels toward the sea. In the mountains they
	-- cut gorges (at most 32 studs down); on plains they run shallow.
	local rf = riverField(x, z, seed)
	if rf > 0 and h > S.seaLevel - 4 then
		local target = math.max(S.seaLevel - 4, h - 32)
		h += (math.min(h, target) - h) * rf
	end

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
		local cdx, cdz = sacredX - cm.x, sacredZ - cm.z
		local cd2 = cdx * cdx + cdz * cdz
		if cd2 < CELESTIAL_RADIUS * CELESTIAL_RADIUS then
   local r=math.sqrt(cd2)
   -- Broad inhabited terrace between the central massif and the shore.
   local apron=1-smoothstep(480,CELESTIAL_RADIUS,r)
   local massif=1-smoothstep(CELESTIAL_PLATEAU,315,r)
   local shelf=S.seaLevel+34
   local oldX=x-(cm.x>0 and 750 or -750)
   local ripple=(fbm(oldX,z,sseed+1141,3,0.011)-0.5)*8
   local envelope=smoothstep(70,125,r)*(1-smoothstep(245,315,r))
   h=h+(shelf+ripple-h)*apron
   h=h+(CELESTIAL_PEAK_Y-h)*massif
   h=h+envelope*(fbm(oldX,z,sseed+1171,3,0.018)-0.5)*44
   h=math.min(h,CELESTIAL_PEAK_Y)
		end
	end

 if math.abs(originalX+4300)<120 and math.abs(originalZ+920)<106 then return -38 end
 return Range315.height(originalX,originalZ,h)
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
	local scale=sacredWorldScale()
	for m = 1, #CELESTIAL_MOUNTAINS do
		local cm = CELESTIAL_MOUNTAINS[m]
				out[m] = { x = cm.x*scale, z = cm.z*scale, tree = cm.tree, peakY = CELESTIAL_PEAK_Y, radius = CELESTIAL_RADIUS*scale }
	end
	return out
end

--- The Land of Dreaming (Phase 19, Block C): geometry + perception.
function WorldGeo.getDreamRegion()
	local scale=sacredWorldScale()
	return { x = DREAM_CENTER.x*scale, z = DREAM_CENTER.z*scale, radius = DREAM_RADIUS*scale, veilRadius = DREAM_RADIUS*1.5*scale }
end

--- True inside the dreaming island.
function WorldGeo.dreamAt(x, z)
 local scale=sacredWorldScale();return dreamMask(x/scale, z/scale, sacredSeed()) > 0.5
end

--- The veil: 0 deep inside the island, 1 beyond its outer ring.
--- Used by the fog veil and the warding of those who turn away.
function WorldGeo.dreamVeil(x, z)
 local scale=sacredWorldScale();x,z=x/scale,z/scale

	local dx, dz = x - DREAM_CENTER.x, z - DREAM_CENTER.z
	local d = math.sqrt(dx * dx + dz * dz)
	return smoothstep(DREAM_RADIUS * 1.12, DREAM_RADIUS * 1.50, d)
end

-- One navigable southern approach to Amarith. Bestowal is still required.
function WorldGeo.amarithLane(x,z)
 local scale=sacredWorldScale();x,z=x/scale,z/scale
 local dz=z-DREAM_CENTER.z
 local cx=120+80*math.sin((dz-260)/220)
 return dz>150 and math.abs(x-DREAM_CENTER.x-cx)<74
end
-- Severity is zero on land, outside the storm belts, or in a safe sea lane.
function WorldGeo.maritimeHazard(x,z)
 if WorldGeo.heightAt(x,z)>=state.seaLevel-1 then return 0,0,0 end
 local scale=sacredWorldScale();x,z=x/scale,z/scale
 -- x,z are now in sacred-chart coordinates; compare them to the chart-space
 -- world half rather than the public profile-371 half (4200).
 local internalHalf=WorldGeo.getWorldSize()/scale

 local dx,dz=x-DREAM_CENTER.x,z-DREAM_CENTER.z
 local d=math.sqrt(dx*dx+dz*dz)/DREAM_RADIUS
 -- The same single protected channel extends all the way across the northern sea.
 if WorldGeo.amarithLane(x*scale,z*scale) and dz>0 and z < -internalHalf+80 then return 0,0,0 end
 local best,ox,oz=0,0,0
 local function consider(f,a,b)
  if f>best then best=f; ox=a; oz=b end
 end
 if d>0.72 and d<1.58 then
  consider(smoothstep(0.72,0.98,d)*(1-smoothstep(1.43,1.58,d)),dx/math.max(1,d*DREAM_RADIUS),dz/math.max(1,d*DREAM_RADIUS))
 end
 -- Dangerous northern passage, not merely a ring next to the Veil.
 if z < -internalHalf*.85 and dz>0 and continentMask(x,z,state.seed,internalHalf)<.35 then
  local cross=1-smoothstep(650,1100,math.abs(x))
  local along=smoothstep(internalHalf*.85,internalHalf+140,-z)*(1-smoothstep(DREAM_RADIUS*1.20,DREAM_RADIUS*1.65,dz)*0.12)
  consider(cross*along,dx/math.max(1,d*DREAM_RADIUS),dz/math.max(1,d*DREAM_RADIUS))
 end
 for _,m in ipairs(CELESTIAL_MOUNTAINS) do
  local ax,az=x-m.x,z-m.z; local rr=math.sqrt(ax*ax+az*az)
  if rr>410 and rr<1010 then
   consider(smoothstep(410,550,rr)*(1-smoothstep(880,1010,rr)),ax/rr,az/rr)
  end
  local sign=m.x>0 and 1 or -1;local inward=sign*x
  if inward>internalHalf*.85 and inward<math.abs(m.x) and continentMask(x,z,state.seed,internalHalf)<.35 then
   local cross=1-smoothstep(540,880,math.abs(z-m.z))
   local along=smoothstep(internalHalf*.85,internalHalf+150,inward)
   consider(cross*along,ax/math.max(1,rr),az/math.max(1,rr))
  end
 end
 return best,ox,oz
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
 x,z=chart(x,z)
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
	local f = 0.30
		+ 0.40 * water
		+ 0.20 * (1 - smoothstep(0.12, 0.45, slope))
		- 0.45 * smoothstep(28, 70, alt)
		- 0.35 * smoothstep(0.35, 0.85, slope)
	-- Climate colors the soil: desert is thin, jungle is rich, winter is slow
	local climate = WorldGeo.climateAt(x, z)
	if climate == "desert" then
		f -= 0.22
	elseif climate == "jungle" then
		f += 0.12
	elseif climate == "winter" then
		f -= 0.10
	elseif climate == "dreaming" then
		f += 0.15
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
local WRITE_SLICE_X = 64 -- HK378: full 64xNYx64 chunk writes (4x fewer WriteVoxels calls; identical voxels)
local MIN_Y = -112       -- extended rock column for excavation; retain a protective bottom layer
local MAX_Y = 416       -- absolute cap of the written column (celestial summits ~400)

--- Rectangles of the world that the celestial mountains and the Land of
--- Dreaming occupy: { x0, z0, x1, z1 } in studs. Used to raise them into an
--- existing older terrain without clearing or repainting the rest of the land.
--- The dream strip spans the full width of the world from the old northern
--- coast of the write extent out to the island, so the ocean between the
--- continent and the veil is written too.
function WorldGeo.getGenerationRegions()
 local half=state.mainlandHalf or state.worldSize
 if half>2400 then
  return {{x0=-half,x1=half,z0=-half,z1=half},
   {x0=-8900,x1=-half,z0=-half,z1=half},{x0=half,x1=8900,z0=-half,z1=half},
   {x0=-8900,x1=8900,z0=-11564,z1=-half}}
 end

 return {{x0=-2400,x1=2400,z0=-2400,z1=2400},
  {x0=-8900,x1=-2400,z0=-2200,z1=2200},{x0=2400,x1=8900,z0=-2200,z1=2200},
  {x0=-2944,x1=2944,z0=-11564,z1=-2400}}
end
function WorldGeo.getUpgradeRegions() return WorldGeo.getGenerationRegions() end

-- Build 036: use contiguous living ground cover in the sacred regions.
-- Dedicated terrain material colors are assigned in Celestial.init.
function WorldGeo.amarithSurface(rel, slope, meadow)
 if rel < 2.5 then return Enum.Material.Sand end
 -- Amarith is not a winter biome. Ivory highlands and exposed stone,
 -- with living grass on gentler lower slopes, even above mortal snowlines.
 if rel > 130 then return Enum.Material.Limestone end
 if slope > .85 then return meadow>.36 and Enum.Material.Limestone or Enum.Material.Rock end
 return meadow>.48 and Enum.Material.LeafyGrass or Enum.Material.Grass
end

-- The wide chart is a fixed seed height cache. Keep its geometry and use a
-- deterministic, region-scoped surface policy on both generation and repaint.
function WorldGeo.amarithChartContains(x,z)
 local scale=sacredWorldScale()
 return (x-DREAM_CENTER.x*scale)^2+(z-DREAM_CENTER.z*scale)^2 <= (DREAM_RADIUS*scale*1.18)^2
end
function WorldGeo.amarithChartSurface(x,z,height,slope,original)
 if height<=state.seaLevel or not WorldGeo.amarithChartContains(x,z) then return original end
 local meadow=.5+.25*math.sin(x*.017+math.sin(z*.009))+.25*math.cos(z*.013+x*.004)
 return WorldGeo.amarithSurface(height-state.seaLevel,slope,meadow)
end
-- Rendering focus is not an authority grant. Cover the chart and a modest
-- camera margin, including the sacred islands and the northern Veil.
function WorldGeo.observerFocusAllowed(x,y,z)
 if type(x)~="number" or type(y)~="number" or type(z)~="number" then return false end
 if x~=x or y~=y or z~=z or y>2500 then return false end
 if y< -200 and (y< -260 or x< -1100 or x> -850 or z<640 or z>780) then return false end
 if Range315.outerContains(x,z) then return true end
 local minX,maxX,minZ,maxZ=0,0,0,0
 for _,r in ipairs(WorldGeo.getGenerationRegions()) do
  minX=math.min(minX,r.x0);maxX=math.max(maxX,r.x1)
  minZ=math.min(minZ,r.z0);maxZ=math.max(maxZ,r.z1)
 end
 return x>=minX-512 and x<=maxX+512 and z>=minZ-512 and z<=maxZ+512
end

function WorldGeo.generateTerrain(terrain, undergroundOnly, regions, clearFirst)
	local S = state
	local seed = S.seed
	if not undergroundOnly and (clearFirst == true or (clearFirst == nil and not regions)) then terrain:Clear() end

 if regions and #regions>1 then
  local total={seed=seed,columns=0,landColumns=0,peakHeight=-math.huge,chunks=0}
  for _,region in ipairs(regions) do
   local v=WorldGeo.generateTerrain(terrain,undergroundOnly,{region},false)
   total.columns+=v.columns;total.landColumns+=v.landColumns;total.chunks+=v.chunks
   total.peakHeight=math.max(total.peakHeight,v.peakHeight)
  end
  total.landPercent=math.floor(total.landColumns/math.max(1,total.columns)*100+.5)
  return total
 end
local half=S.mainlandHalf or S.worldSize
	 local extent=math.max(half,math.abs(CELESTIAL_MOUNTAINS[1].x)+CELESTIAL_RADIUS+CELESTIAL_WRITE_MARGIN)

 local minX,maxX,minZ,maxZ=-extent,extent,math.min(-half,DREAM_CENTER.z-DREAM_RADIUS*1.6-8),half
 if regions and #regions==1 then
  local r=regions[1]; minX,maxX,minZ,maxZ=r.x0,r.x1,r.z0,r.z1
 end
 local minV=math.floor(minX/VOXEL_RES);local minVZ=math.floor(minZ/VOXEL_RES)
 local span=math.ceil(maxX/VOXEL_RES)-minV;local spanZ=math.ceil(maxZ/VOXEL_RES)-minVZ
 local yv0=math.floor(MIN_Y/VOXEL_RES)

	local function nearRegion(wx, wz, pad)
		for i = 1, #regions do
			local r = regions[i]
			if wx >= r.x0 - pad and wx <= r.x1 + pad and wz >= r.z0 - pad and wz <= r.z1 + pad then return true end
		end
		return false
	end
	local function chunkTouchesRegion(ca, cb, nx, nz, onlyClearTop)
		local x0 = (minV + ca - 1) * VOXEL_RES
		local x1 = (minV + ca - 1 + nx) * VOXEL_RES
		local z0 = (minVZ + cb - 1) * VOXEL_RES
		local z1 = (minVZ + cb - 1 + nz) * VOXEL_RES
		for i = 1, #regions do
			local r = regions[i]
			if (not onlyClearTop or r.clearTop) and x1 > r.x0 and x0 < r.x1 and z1 > r.z0 and z0 < r.z1 then return true end
		end
		return false
	end

 local function chunkFullyInsideRegion(ca,cb,nx,nz)
  local x0=(minV+ca-1)*VOXEL_RES; local x1=x0+nx*VOXEL_RES
  local z0=(minVZ+cb-1)*VOXEL_RES; local z1=z0+nz*VOXEL_RES
  for _,r in ipairs(regions) do
   if x0>=r.x0 and x1<=r.x1 and z0>=r.z0 and z1<=r.z1 then return true end
  end
  return false
 end

	-- Pass 1: the height grid (one analytic evaluation per column)
	local yieldAt=os.clock()
	local function yieldIfNeeded() if os.clock()-yieldAt>.10 then task.wait(); yieldAt=os.clock() end end
	local heights = table.create(span)
	local landColumns = 0
	local peak = -math.huge
	local seaLevel = S.seaLevel
	local M_Air=Enum.Material.Air;local M_Water=Enum.Material.Water;local M_Rock=Enum.Material.Rock
	local M_Ground=Enum.Material.Ground;local M_Grass=Enum.Material.Grass;local M_LeafyGrass=Enum.Material.LeafyGrass
	local M_Basalt=Enum.Material.Basalt;local M_Limestone=Enum.Material.Limestone;local M_Slate=Enum.Material.Slate
	local M_Sand=Enum.Material.Sand;local M_Sandstone=Enum.Material.Sandstone;local M_Snow=Enum.Material.Snow
	local M_Ice=Enum.Material.Ice;local M_Mud=Enum.Material.Mud
	local prof371 = isProfile371()
	local largeLushBase = S.mainlandHalf and S.mainlandHalf>2400
	local hasRegions = regions ~= nil
	local padNear = CHUNK * VOXEL_RES + VOXEL_RES * 2
	for a = 1, span do
		local wx = (minV + a - 1 + 0.5) * VOXEL_RES
		local row = table.create(spanZ)
		for b = 1, spanZ do
			local wz = (minVZ + b - 1 + 0.5) * VOXEL_RES
			local h
			if hasRegions and not nearRegion(wx, wz, padNear) then
				h = seaLevel - 16  -- outside every upgrade region: never written, never sampled
			else
				h = WorldGeo.heightAt(wx, wz)
			end
			row[b] = h
			if h >= seaLevel then
				landColumns += 1
				if h > peak then peak = h end
			end
		end
		heights[a] = row
		yieldIfNeeded()
	end

	-- Pass 2: voxel fill, chunk by chunk
	local chunksWritten = 0
	local function colHeight(a, b)
		local row = heights[mClamp(a, 1, span)]
		return row[mClamp(b, 1, spanZ)]
	end

	for ca = 1, span, CHUNK do
		for cb = 1, spanZ, CHUNK do
			local nx = math.min(CHUNK, span - ca + 1)
			local nz = math.min(CHUNK, spanZ - cb + 1)
			if regions and not chunkTouchesRegion(ca, cb, nx, nz) then continue end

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
    if regions and not clearFirst and chunkTouchesRegion(ca,cb,nx,nz,true) then
     -- New surface can be lower than the old one. Write AIR above it too.
     topV=math.ceil(MAX_Y/VOXEL_RES)
    end
			end
			local ny = topV - yv0
   -- Preserve the original 64-column logical chunk's height and exact bounds.
   -- Split only its physical submissions, so all material/occupancy decisions
   -- use the same global column coordinates and neighbors as before.
   local logicalX,logicalNX=ca,nx
   for offsetX=0,logicalNX-1,WRITE_SLICE_X do
   local ca=logicalX+offsetX
   local nx=math.min(WRITE_SLICE_X,logicalNX-offsetX)
   local writeRegion=Region3.new(Vector3.new((minV+ca-1)*VOXEL_RES,yv0*VOXEL_RES,(minVZ+cb-1)*VOXEL_RES),Vector3.new((minV+ca-1+nx)*VOXEL_RES,topV*VOXEL_RES,(minVZ+cb-1+nz)*VOXEL_RES))
   local originalM,originalO
   if regions and not clearFirst and not undergroundOnly and not chunkFullyInsideRegion(ca,cb,nx,nz) then
    originalM,originalO=terrain:ReadVoxels(writeRegion,VOXEL_RES)
   end

			local materials = {}
			local occupancy = {}

			for a = 1, nx do
				local gi = ca + a - 1
                -- Write directly into Roblox's [x][y][z] layout. Avoid
                -- allocating duplicate column tables and transposing every voxel.
                local mSlice, oSlice = table.create(ny), table.create(ny)
                for yi = 1, ny do
                    mSlice[yi], oSlice[yi] = table.create(nz), table.create(nz)
                end
                materials[a], occupancy[a] = mSlice, oSlice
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
					local wz = (minVZ + gj - 1 + 0.5) * VOXEL_RES
					local rel = h - seaLevel
					local climate = WorldGeo.climateAt(wx, wz)
					local colSeed = (isProfile371() and (climate=="dreaming" or climate=="celestial")) and SACRED_GENERATION_SEED or seed
					-- HK378: lazy noise evaluation — bit-for-bit identical materials & caves, ~85% fewer fbm calls.
					local meadow,stoneKind,duneRipple
					local function getMeadow() if meadow==nil then meadow=fbm(wx,wz,colSeed+211,3,0.013) end return meadow end
					local function getStoneKind() if stoneKind==nil then stoneKind=fbm(wx,wz,colSeed+223,2,0.008) end return stoneKind end
					local function getDuneRipple() if duneRipple==nil then duneRipple=fbm(wx,wz,colSeed+241,2,0.045) end return duneRipple end
					local surfaceMat
					if climate == "dreaming" then
						-- Every northern Dream/Amarith surface is routed through the
						-- living Amarith vocabulary: Sand shores, Grass/LeafyGrass
						-- lowlands, and Limestone ivory heights.
						meadow = getMeadow()
						surfaceMat = WorldGeo.amarithSurface(rel, slope, meadow)
					elseif rel < 2.5 then
						if climate == "winter" then
							surfaceMat = M_Ice
						elseif getDuneRipple() > 0.55 or getStoneKind() > 0.62 then
							surfaceMat = M_Sandstone
						else
							surfaceMat = M_Sand
						end
					elseif climate == "celestial" then
						if rel>290 then surfaceMat=M_Limestone
						elseif slope>0.82 then surfaceMat=M_Rock
						else surfaceMat=getMeadow()>0.48 and M_LeafyGrass or M_Grass end
					elseif rel >= 54 and rel > 62 + (fbm(wx, wz, colSeed + 227, 2, 0.02) - 0.5) * 16 then
						surfaceMat = M_Snow       -- snowy peaks, ragged edge
					elseif rel > 42 or slope > 0.85 then
						local sk = getStoneKind()
						if sk > 0.66 then surfaceMat = M_Basalt
						elseif sk < 0.34 then surfaceMat = M_Limestone
						elseif sk > 0.52 then surfaceMat = M_Rock
						else surfaceMat = M_Slate end
					elseif climate == "winter" then
						surfaceMat = M_Snow
					elseif climate == "desert" then
						surfaceMat = (getDuneRipple() > 0.52 or getStoneKind() > 0.66) and M_Sandstone or M_Sand
					elseif climate == "jungle" then
						if rel < 10 and WorldGeo.riverProximity(wx, wz) > 0.25 then
							surfaceMat = M_Mud
						elseif getMeadow() > 0.40 then
							surfaceMat = M_LeafyGrass
						else
							surfaceMat = M_Grass
						end
					elseif slope < 0.45 and rel > 6 and rel < 30 and wx*wx + wz*wz > 16900
						and fbm(wx, wz, colSeed + 239, 3, 0.006) > 0.64
						and WorldGeo.riverProximity(wx, wz) < 0.1 then
						surfaceMat = (getDuneRipple() > 0.52 or getStoneKind() > 0.66) and M_Sandstone or M_Sand
					elseif rel < 10 and WorldGeo.riverProximity(wx, wz) > 0.25 then
						surfaceMat = M_Mud         -- riverbanks
					elseif getMeadow() > 0.58 then
						surfaceMat = M_LeafyGrass   -- meadow patchwork
					else
						surfaceMat = M_Grass
					end

					-- Lazy deep-underground noise: only evaluate when deep rock voxels are visited,
					-- and only evaluate depth thresholds inside matching aquifer/cave bands.
					local deepInit=false
					local aquifer,aquiferTop,caveField,caveTop,deepCave,deepTop=false,0,0,0,0,0
					local protectStone = isProfile371() and (rel > 42 or slope > 0.85)
					local isDreamOrCel = (climate == "dreaming" or climate == "celestial")
					local isDream = (climate == "dreaming")
					local largeLush = largeLushBase and (climate=="temperate" or climate=="jungle" or climate=="celestial")
					local preserveColumn = originalM and not nearRegion(wx,wz,0)
					local surfY = mFloor(h * 0.25)
					local surfM2 = surfY - 2
					local capAll = isDreamOrCel or protectStone
					local hLim = h - 16
					for y = yv0, topV - 1 do
						local bottom = y * VOXEL_RES
						local yi = y - yv0 + 1
						local occ = (h - bottom) * 0.25
						local mat
						if occ > 0 then
							if occ > 1 then occ = 1 end
							if y == surfY or (capAll and y >= surfM2) then
								-- Full surface cap prevents voxel blending with exposed brown ground.
								mat = surfaceMat
							elseif y >= surfM2 then
								mat = isDream and M_LeafyGrass or largeLush and M_Grass or M_Ground
							else
								mat = M_Rock
								if bottom < 8 then
									if not deepInit then
										deepInit=true
										aquifer=mAbs(fbm(wx,wz,colSeed+719,3,0.004)-0.5)<0.055
										if aquifer then aquiferTop=-24-mFloor(fbm(wx,wz,colSeed+727,2,0.003)*5)*4 end
										caveField=fbm(wx,wz,colSeed+731,3,0.018)
										if caveField>0.60 then caveTop=-8-mFloor(fbm(wx,wz,colSeed+733,2,0.007)*5)*4 end
										deepCave=fbm(wx,wz,colSeed+739,3,0.014)
										if deepCave>0.60 then deepTop=-64-mFloor(fbm(wx,wz,colSeed+743,2,0.009)*4)*4 end
										if stoneKind==nil then stoneKind=fbm(wx,wz,colSeed+223,2,0.008) end
									end
									if bottom>=-100 and aquifer and bottom<=aquiferTop and bottom>aquiferTop-8 and bottom<hLim then mat=M_Water
									elseif bottom>=-96 and bottom<hLim and ((caveField>0.60 and bottom<=caveTop and bottom>caveTop-12) or (deepCave>0.60 and bottom<=deepTop and bottom>deepTop-12)) then mat=M_Air; occ=0
									elseif stoneKind>0.66 then mat=M_Basalt
									elseif stoneKind<0.34 then mat=M_Limestone
									elseif stoneKind<0.48 then mat=M_Slate end
								end
							end
						else
							if bottom < seaLevel then
								mat = M_Water
								occ = 1
							else
								mat = M_Air
								occ = 0
							end
						end
						if preserveColumn then
							mat=originalM[a][yi][b]; occ=originalO[a][yi][b]
						end
						mSlice[yi][b] = mat
						oSlice[yi][b] = occ
					end
				end
			end

				local region = Region3.new(
					Vector3.new((minV + ca - 1) * VOXEL_RES, yv0 * VOXEL_RES, (minVZ + cb - 1) * VOXEL_RES),
					Vector3.new((minV + ca - 1 + nx) * VOXEL_RES, topV * VOXEL_RES, (minVZ + cb - 1 + nz) * VOXEL_RES)
				)
                local evidence=WorldGeo.generationWriteEvidence or {calls=0,completed=0,voxels=0,totalMs=0,maxMs=0};WorldGeo.generationWriteEvidence=evidence
                evidence.calls+=1;evidence.voxels+=nx*ny*nz
                evidence.maxVoxelsPerWrite=math.max(evidence.maxVoxelsPerWrite or 0,nx*ny*nz)
                local writeStarted=os.clock()
                if evidence.calls==1 or evidence.calls%128==0 then print(string.format("[HK279 terrain generation] starting chunk %d voxels=%d",evidence.calls,nx*ny*nz)) end
				terrain:WriteVoxels(region, VOXEL_RES, materials, occupancy)
                local elapsed=(os.clock()-writeStarted)*1000;evidence.completed+=1;evidence.totalMs+=elapsed;evidence.maxMs=math.max(evidence.maxMs,elapsed)
				yieldIfNeeded() -- budget yield; covers the deeper underground pass too
   end -- physical X slice
   chunksWritten += 1 -- retain logical chunk count; evidence.calls counts submissions
			end
		end

	-- Water: clear teal mountain water — cold rivers and a living sea.
	terrain.WaterColor = Color3.fromRGB(30, 94, 114)
	terrain.WaterWaveSize = 0.24
	terrain.WaterWaveSpeed = 12
	terrain.WaterTransparency = 0.58
	terrain.WaterReflectance = 0.48
	-- These are visual-only Studio terrain preferences. Some private/local
	-- server threads lack the capability to write them; never abort world
	-- generation over an optional presentation setting.
	pcall(function() terrain.Decoration = true end)
	pcall(function() terrain.GrassLength = 0.55 end)
	local _hkPalette = {
		[Enum.Material.Grass]       = Color3.fromRGB(72, 120, 56),
		[Enum.Material.LeafyGrass]  = Color3.fromRGB(58, 104, 48),
		[Enum.Material.Ground]      = Color3.fromRGB(116, 94, 68),
		[Enum.Material.Mud]         = Color3.fromRGB(82, 64, 48),
		[Enum.Material.Rock]        = Color3.fromRGB(114, 108, 100),
		[Enum.Material.Slate]       = Color3.fromRGB(82, 88, 96),
		[Enum.Material.Basalt]      = Color3.fromRGB(56, 58, 64),
		[Enum.Material.Sand]        = Color3.fromRGB(214, 194, 150),
		[Enum.Material.Sandstone]   = Color3.fromRGB(168, 134, 96),
		[Enum.Material.Snow]        = Color3.fromRGB(236, 243, 250),
		[Enum.Material.Cobblestone] = Color3.fromRGB(138, 134, 122),
	}
	for _m, _c in pairs(_hkPalette) do pcall(function() terrain:SetMaterialColor(_m, _c) end) end

	return {
		seed = S.seed,
		columns = span * spanZ,
		landColumns = landColumns,
		landPercent = math.floor(landColumns / (span * spanZ) * 100 + 0.5),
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
	local _hkSS = game:GetService("ServerStorage")
	local _hkVeg = _hkSS:FindFirstChild("HeelKawn") and _hkSS.HeelKawn:FindFirstChild("Assets") and _hkSS.HeelKawn.Assets:FindFirstChild("Vegetation")
	local _boulderTpl = _hkVeg and _hkVeg:FindFirstChild("BoulderMesh") and _hkVeg.BoulderMesh:FindFirstChildWhichIsA("MeshPart", true)
	local _flowerTpl = _hkVeg and _hkVeg:FindFirstChild("WildflowerMesh") and _hkVeg.WildflowerMesh:FindFirstChildWhichIsA("MeshPart", true)

	local boulders, flowers = 0, 0
	for gx = -360, 360, 18 do
		if gx>-360 and (gx+360)%72==0 then task.wait() end -- keep the decoration pass responsive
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
					local rock
					if _boulderTpl then
						rock = _boulderTpl:Clone()
						local sc = math.clamp(size / 2.2, 0.7, 1.8)
						rock.Size = _boulderTpl.Size * Vector3.new(sc * 1.15, sc * (0.72 + hash2(gx, gz, S.seed + 337) * 0.18), sc * 1.1)
						rock.Material = Enum.Material.Rock
					else
						rock = Instance.new("Part")
						rock.Material = hash2(gx, gz, S.seed + 317) > 0.5 and Enum.Material.Rock or Enum.Material.Slate
						rock.Color = Color3.new(0.42 + hash2(gx, gz, S.seed + 319) * 0.14, 0.40 + hash2(gx, gz, S.seed + 323) * 0.12, 0.38 + hash2(gx, gz, S.seed + 331) * 0.10)
						rock.Size = Vector3.new(size, size * (0.6 + hash2(gx, gz, S.seed + 337) * 0.5), size * (0.8 + hash2(gx, gz, S.seed + 341) * 0.4))
					end
					rock.Name = "Boulder"
					rock.CFrame = CFrame.new(jx, h + rock.Size.Y * 0.28, jz) * CFrame.Angles(0, hash2(gx, gz, S.seed + 347) * math.pi * 2, 0)
					rock.Anchored = true
					rock.CastShadow = true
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
							local bloom
							if _flowerTpl then
								bloom = _flowerTpl:Clone()
								local fsc = 0.85 + hash2(gx + f * 7, gz + f * 3, S.seed + 373) * 0.55
								bloom.Size = _flowerTpl.Size * fsc
								bloom.CFrame = CFrame.new(fx, fh + bloom.Size.Y * 0.42, fz) * CFrame.Angles(0, hash2(gx + f, gz + f, S.seed + 347) * math.pi * 2, 0)
								bloom.CastShadow = false
							else
								bloom = Instance.new("Part")
								bloom.Material = Enum.Material.SmoothPlastic
								bloom.Color = FLOWER_COLORS[1 + math.floor(hash2(gx + f * 7, gz + f * 3, S.seed + 373) * #FLOWER_COLORS)]
								bloom.Size = Vector3.new(0.28, 0.5, 0.28)
								bloom.CFrame = CFrame.new(fx, fh + 0.22, fz)
							end
							bloom.Name = "Wildflower"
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
