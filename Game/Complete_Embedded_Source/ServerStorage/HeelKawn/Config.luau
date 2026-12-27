-- HeelKawn Config: tunable constants for the simulation.
-- The world is a persistent simulation; these knobs shape its rhythm.
local Config = {}
-- Keep workload reductions separate from world content and physical mechanics.
Config.DISTANT_WEATHER_PARTICLES = false
Config.SKIP_FLOOR_COSMETIC_PAINT = true

-- Simulation timing
Config.TICK = 0.4            -- seconds per brain tick
Config.TIME_SPEED = 1        -- simulation speed multiplier (1 = normal, 5 = fast observe)
Config.MAX_TICKS_PER_FRAME = 1  -- embodied decisions must be separated by physics
Config.MAX_EMBODIED_SPEED = 2    -- conservative ordinary embodied speed
-- Studio solo requests above 2x are guarded experimental trials, NOT native acceptance.
-- Set to 2 to disable, or 4/8/16 to limit the progressive trial. Live multiplayer remains 1x.
Config.STUDIO_ACCELERATION_TRIAL_MAX = 16
Config.PERSISTENT_MULTIPLAYER = true -- published shared world uses server-authoritative 1x; false only for explicitly single-player deployment
Config.STUDIO_MULTIPLAYER_TIME = false -- enable for isolated shared-clock tests; ordinary Studio solo retains speed controls
Config.HUNGER_DRAIN = Config.TICK / (60 * 60)  -- hunger lost per tick (1.0 = full)
Config.ENERGY_DRAIN = Config.TICK / (45 * 60)  -- energy lost per tick
-- 096: ordinary work should fit within a productive day.
Config.TREE_PLANT_ENERGY = 0.008
Config.BERRY_PLANT_ENERGY = 0.004
Config.MEAL_HUNGER_GAIN = 0.90
Config.MEAL_ENERGY_GAIN = 0.25
Config.WARMTH_DRAIN = Config.TICK / (35 * 60)   -- warmth lost per tick when exposed
Config.STARVE_SECONDS = 200  -- ticks of starvation buffer (higher = survives longer at 16x speed)

-- Time system: ticks -> days -> seasons -> years
Config.DAYLIGHT_SECONDS = 600
Config.NIGHT_SECONDS = 300
Config.DAYNIGHT_START_PHASE = 0.35
Config.TICKS_PER_DAY = math.floor((Config.DAYLIGHT_SECONDS + Config.NIGHT_SECONDS)/Config.TICK+0.5) -- one physical daylight/night cycle
Config.DAYS_PER_SEASON = 30  -- 30 days per season
Config.SEASONS = { "Spring", "Summer", "Autumn", "Winter" }
Config.DAYS_PER_YEAR = 120    -- 4 seasons * 30 days
Config.START_YEAR = 1
Config.START_SEASON = "Spring"
Config.START_DAY = 1

-- Aging
Config.MAX_AGE_YEARS = 70       -- average natural lifespan
Config.OLD_AGE_DEATH_CHANCE = 0.0002  -- per-tick death chance after max age
Config.CHILD_AGE_YEARS = 15  -- when a person becomes an adult
Config.ELDER_AGE_YEARS = 50  -- when a person becomes an elder
Config.AGE_TICK_DIVISOR = 1  -- how many ticks = 1 day of aging (1 = age advances every tick)

-- Clans
Config.CLAN_NAMES = {
    "Ashwarden", "Stonemother", "Greenhand", "Ironheart",
    "Wildbrook", "Dawnseeker", "Thornback", "Mistwalker",
    "Sunforge", "Frostborn", "Emberfall", "Oakenshield",
}
Config.CLAN_FORM_BOND = 40   -- bond threshold to form a clan
Config.MAX_CLANS = 8       -- max active clans

-- Performance
Config.SPATIAL_CELL_SIZE = 60   -- grid cell size for spatial partitioning
Config.WORLD_RANGE = 600  -- environmental alignment grid half-range (Phase 12: covers the continent's settled core)
Config.WORLD_SIZE = 2400  -- Phase 12: continent half-extent in studs (terrain spans ±this; coast wanders ~0.6–1.0×this from origin)
Config.WORLD_SEED = 4401  -- Phase 12: deterministic continent seed — the same land rises every session
Config.MAX_SOCIAL_DISTANCE = 30  -- only check social bonds within this range
Config.NPC_ANIMATE_INTERVAL = 0.2  -- animation check interval (higher = less CPU)
Config.MAX_POPULATION = 60  -- live family admission cap
Config.FAMILY_PREPARATION_DAYS = 3
Config.FAMILY_HISTORY_CAPACITY = 128
Config.SOCIAL_UPDATE_INTERVAL = 2   -- Phase 11.5: ticks between a person's social update (staggered per person)
Config.ASHA_UPDATE_INTERVAL = 10    -- Phase 11.5: ticks between community Asha recalculations

-- Observer / Debug
Config.OBSERVER_KEY = Enum.KeyCode.F10
Config.LOG_MAX_LINES = 500  -- max lines kept in chronicle buffer

-- Needs thresholds
Config.EAT_HUNGER = 0.4      -- eat when hunger below this
Config.REST_ENERGY = 0.2     -- rest when energy below this
Config.WARM_THRESHOLD = 0.3  -- seek warmth when warmth below this
-- Trust System (Phase 4.2): interpersonal trust within relationships.
-- Trust is per-relationship (0..100) and gates cooperation at high levels,
-- avoidance/hostility at low levels.
Config.TRUST_MIN = 0
Config.TRUST_MAX = 100
Config.TRUST_START = 50        -- neutral trust for new relationships
Config.TRUST_HIGH = 70         -- trust at/above this unlocks cooperative behaviors
Config.TRUST_LOW = 30          -- trust at/below this triggers avoidance/hostility
Config.TRUST_GAIN_SHARE = 5    -- trust gained by each party when food is shared
Config.TRUST_GAIN_TEACH = 4    -- trust gained by elder and child when taught
Config.TRUST_GAIN_BIRTH = 8    -- trust gained between partners at a birth
Config.TRUST_LOSS_CRIME = 10   -- trust lost by witnesses of a crime
Config.TRUST_LOSS_VICTIM = 15  -- trust lost by the victim of a crime
Config.TRUST_DECAY = 0.005     -- per-tick drift toward neutral without reinforcement
-- Clan Sovereignty (Phase 4.3): stewardship of family and clan.
-- A player's standing within their clan is the average trust the clan
-- holds in them. Higher standing unlocks elder and leader roles, which
-- grant the right to manage shared resources and make collective decisions.
Config.CLAN_TRUST_ELDER = 60        -- avg clan trust to be recognized as an elder
Config.CLAN_TRUST_LEADER = 80       -- avg clan trust to be recognized as leader
Config.CLAN_CONTRIBUTE_TRUST = 2    -- trust gained with each clan member per contribution
Config.CLAN_CONTRIBUTE_ALIGNMENT = 1 -- alignment gained per contribution
Config.CLAN_DECISION_COOLDOWN = 100 -- ticks between collective decisions
Config.CLAN_STOCKPILE_MAX = 100     -- max per-resource in a clan's shared stockpile
Config.CLAN_DECIDE_SHARE_TRUST = 4  -- trust gained when the leader shares food with kin
Config.CLAN_DECIDE_DEFEND_TRUST = 6 -- trust gained when the leader defends kin from hardship
Config.CLAN_DECIDE_BUILD_ALIGNMENT = 2 -- alignment gained when the leader directs clan wood to the community
-- Community Sovereignty (Phase 4.4): stewardship of the whole settlement.
-- A player's standing in the community is the AVERAGE trust the community
-- holds in them across all relationships. At the highest tier they become
-- a steward, entrusted with the settlement's shared stockpile and the
-- power to set laws that shape how the community behaves. Stewardship is
-- a delegated charge: lose the community's trust and the privilege is lost.
Config.COMMUNITY_TRUST_STEWARD = 70        -- avg community trust to be recognized as steward
Config.COMMUNITY_DECISION_COOLDOWN = 150   -- ticks between community welfare decisions
Config.COMMUNITY_LAW_COOLDOWN = 300        -- ticks between law changes
Config.COMMUNITY_DECIDE_FEED_ALIGNMENT = 2 -- alignment gained when the steward feeds the hungry
Config.COMMUNITY_DECIDE_DEFEND_ALIGNMENT = 2 -- alignment gained when the steward defends the sick
Config.COMMUNITY_DECIDE_BUILD_ALIGNMENT = 3 -- alignment gained when the steward directs wood to the sacred build
Config.COMMUNITY_LAW_ALIGNMENT = 1         -- alignment gained per law set
Config.COMMUNITY_DECIDE_TRUST = 3          -- trust gained with the community per welfare decision

-- Cascading Consequences (Phase 4.5): failing duties erodes the trust that
-- grants authority. When trust falls below the thresholds above, roles are
-- revoked and privileges are lost — a cascade that compounds over time.
-- Duty failures are checked periodically; each failure costs trust with the
-- group the person is meant to serve. Losing authority is itself a
-- psychological wound, and being distrusted by the community is a slow,
-- grinding social cost.
Config.DUTY_CHECK_INTERVAL = 20            -- ticks between duty-failure checks
Config.DUTY_FAIL_STARVE_TRUST = 3          -- trust lost per starving kin neglected
Config.DUTY_FAIL_HOARD_TRUST = 2           -- trust lost per check when hoarding while in a role
Config.DUTY_FAIL_CRIME_TRUST = 5           -- trust lost when a leader commits a crime
Config.PSYCH_STRESS_GAIN_LOSE_ROLE = 25    -- stress gained when authority is revoked
Config.PSYCH_STRESS_GAIN_DISTRUST = 0.1    -- stress per tick while distrusted by the community
Config.TRUST_AVOID_BOND_DECAY = 0.5        -- extra bond decay per tick when trust is low
Config.TRUST_STANDING_RESPECTED = 70       -- community trust >= this = "Respected"
Config.TRUST_STANDING_TRUSTED = 50         -- community trust >= this = "Trusted"
Config.TRUST_STANDING_DISTRUSTED = 30      -- community trust < this = "Distrusted"
Config.TRUST_STANDING_OUTCAST = 15         -- community trust < this = "Outcast"

-- Skills: each individual grows these through use
Config.SKILLS = { "foraging", "woodcutting", "building", "tooling", "farming", "trading", "hunting" }

-- Professions: each individual has a role that shapes their work and identity.
-- Children inherit the family trade; the first generation is assigned freely.
Config.PROFESSIONS = {
	{ name = "Farmer",     task = "forage", skill = "foraging" },
	{ name = "Woodcutter", task = "chop",   skill = "woodcutting" },
	{ name = "Builder",    task = "build",  skill = "building" },
	{ name = "Miner",      task = "mine",   skill = "tooling" },
	{ name = "Trader",     task = "trade",  skill = "trading" },
}

-- Sacred build order: name, wood cost, size, color, offset, site
-- The first 4 are the sacred core; the rest are expansion structures
-- that NPCs build autonomously as the settlement grows.
Config.BUILD_ORDER = {
	{ name = "Shelter", wood = 10, size = Vector3.new(12, 8, 12), color = Color3.fromRGB(120, 120, 120), offset = Vector3.new(0, 4, 0), site = Vector3.new(0, 0, 0) },
	{ name = "Storage", wood = 18, size = Vector3.new(8, 6, 8),  color = Color3.fromRGB(140, 90, 40),  offset = Vector3.new(0, 3, 0), site = Vector3.new(16, 0, 0) },
	{ name = "Hearth",  wood = 26, size = Vector3.new(4, 2, 4),  color = Color3.fromRGB(255, 140, 0), offset = Vector3.new(0, 1, 0), site = Vector3.new(-12, 0, 0) },
	{ name = "Marker",  wood = 32, size = Vector3.new(2, 4, 2),  color = Color3.fromRGB(150, 150, 150), offset = Vector3.new(0, 2, 0), site = Vector3.new(0, 16, 0) },
	-- Expansion structures (autonomous building beyond the sacred order)
	{ name = "Farm", wood = 20, size = Vector3.new(14, 1, 14), color = Color3.fromRGB(100, 160, 60), offset = Vector3.new(0, 0.5, 0), site = Vector3.new(24, 0, 0) },
	{ name = "Well", wood = 15, size = Vector3.new(4, 6, 4), color = Color3.fromRGB(80, 120, 160), offset = Vector3.new(0, 3, 0), site = Vector3.new(-24, 0, 0) },
	{ name = "Workshop", wood = 30, size = Vector3.new(10, 7, 10), color = Color3.fromRGB(160, 100, 50), offset = Vector3.new(0, 3.5, 0), site = Vector3.new(0, 0, 24) },
	{ name = "Shrine", wood = 40, size = Vector3.new(6, 8, 6), color = Color3.fromRGB(200, 180, 120), offset = Vector3.new(0, 4, 0), site = Vector3.new(0, 0, -24) },
	{ name = "Watchtower", wood = 35, size = Vector3.new(4, 16, 4), color = Color3.fromRGB(100, 80, 60), offset = Vector3.new(0, 8, 0), site = Vector3.new(32, 0, 16) },
	{ name = "Market", wood = 28, size = Vector3.new(12, 6, 12), color = Color3.fromRGB(180, 140, 80), offset = Vector3.new(0, 3, 0), site = Vector3.new(-32, 0, 16) },
}

-- Expansion building: after the sacred order is complete, NPCs autonomously
-- decide what to build next based on settlement needs. This makes each
-- playthrough unique — different settlements prioritize differently.
Config.EXPANSION_BUILD_THRESHOLD = 4  -- stage at which expansion building unlocks
Config.EXPANSION_MAX_BUILDINGS = 20  -- max total structures in the settlement
Config.EXPANSION_BUILD_COOLDOWN = 80  -- ticks between expansion builds

-- ================= COMPONENT CONSTRUCTION (Phase C1) =================
-- Primitive building COMPONENTS — not building templates. These are the
-- individual pieces that AI inhabitants and future player tools assemble
-- into original structures. Each carries detailed material properties
-- (Vintage Story style): size, material, durability, resource cost,
-- support rules, and connection points. The server-authoritative
-- Construction module owns all state; Roblox parts are only visuals.
Config.CONSTRUCTION_COMPONENTS = {
	stone_foundation = {
		label = "Stone Foundation",
		size = Vector3.new(4, 1, 4),
		material = Enum.Material.Slate,
		color = Color3.fromRGB(130, 130, 135),
		durability = 240,
		cost = { stone = 2 },
		groundOnly = true,          -- must rest directly on terrain
		supportsOthers = true,
		connectionPoints = {
			Vector3.new(0, 0.5, 0), Vector3.new(-2, 0.5, 0), Vector3.new(2, 0.5, 0),
			Vector3.new(0, 0.5, -2), Vector3.new(0, 0.5, 2),
		},
	},
	wooden_post = {
		label = "Wooden Post",
		size = Vector3.new(1, 6, 1),
		material = Enum.Material.Wood,
		color = Color3.fromRGB(120, 85, 50),
		durability = 90,
		cost = { wood = 1 },
		supportedByTypes = { stone_foundation = true, wooden_floor = true, wooden_beam = true },
		supportsOthers = true,
		connectionPoints = { Vector3.new(0, 3, 0), Vector3.new(0, -3, 0) },
	},
	wooden_beam = {
		label = "Wooden Beam",
		size = Vector3.new(6, 1, 1),
		material = Enum.Material.Wood,
		color = Color3.fromRGB(133, 94, 56),
		durability = 110,
		cost = { wood = 1 },
		supportedByTypes = { wooden_post = true, stone_foundation = true, wooden_wall = true },
		supportsOthers = true,
		connectionPoints = {
			Vector3.new(-3, 0, 0), Vector3.new(3, 0, 0), Vector3.new(0, 0.5, 0),
		},
	},
	wooden_plank = {
		label = "Wooden Plank",
		size = Vector3.new(4, 0.4, 2),
		material = Enum.Material.WoodPlanks,
		color = Color3.fromRGB(160, 120, 70),
		durability = 50,
		cost = { wood = 1 },
		supportedByTypes = {
			wooden_beam = true, wooden_post = true, wooden_floor = true,
			stone_foundation = true,
		},
		supportsOthers = false,
		connectionPoints = {
			Vector3.new(-2, 0, 0), Vector3.new(2, 0, 0),
			Vector3.new(0, 0, -1), Vector3.new(0, 0, 1),
		},
	},
	wooden_floor = {
		label = "Wooden Floor",
		size = Vector3.new(4, 0.5, 4),
		material = Enum.Material.WoodPlanks,
		color = Color3.fromRGB(150, 112, 66),
		durability = 70,
		cost = { wood = 2 },
		supportedByTypes = { stone_foundation = true, wooden_beam = true, wooden_post = true },
		supportsOthers = true,
		connectionPoints = {
			Vector3.new(0, 0.25, 0),
			Vector3.new(-2, 0.25, 0), Vector3.new(2, 0.25, 0),
			Vector3.new(0, 0.25, -2), Vector3.new(0, 0.25, 2),
		},
	},
	wooden_wall = {
		label = "Wooden Wall",
		size = Vector3.new(4, 4, 0.5),
		material = Enum.Material.Wood,
		color = Color3.fromRGB(110, 80, 48),
		durability = 80,
		cost = { wood = 2 },
		supportedByTypes = {
			stone_foundation = true, wooden_floor = true,
			wooden_post = true, wooden_beam = true,
		},
		supportsOthers = true,
		connectionPoints = {
			Vector3.new(0, -2, 0), Vector3.new(0, 2, 0),
			Vector3.new(-2, 0, 0), Vector3.new(2, 0, 0),
		},
	},
	rope_binding = {
		label = "Rope Binding",
		size = Vector3.new(0.6, 0.6, 0.6),
		material = Enum.Material.Fabric,
		color = Color3.fromRGB(190, 160, 100),
		durability = 30,
		cost = { wood = 1 },   -- rope twisted from plant fiber (wood-adjacent for now)
		attachToAny = true,     -- lashing: may rest against any complete component
		supportsOthers = false,
		connectionPoints = { Vector3.new(0, 0, 0) },
	},
	roof_section = {
		label = "Roof Section",
		size = Vector3.new(6, 0.5, 4),
		material = Enum.Material.Wood,
		color = Color3.fromRGB(90, 62, 38),
		durability = 60,
		cost = { wood = 3 },
		supportedByTypes = { wooden_wall = true, wooden_post = true, wooden_beam = true },
		supportsOthers = false,
		connectionPoints = {
			Vector3.new(-3, 0.25, -2), Vector3.new(3, 0.25, -2),
			Vector3.new(-3, 0.25, 2), Vector3.new(3, 0.25, 2),
		},
	},
}
-- Furniture is an individual physical object, never a house blueprint.
-- S4: add a matching upper wall without changing existing saved component dimensions.
Config.CONSTRUCTION_COMPONENTS.wooden_foundation = {label="Wooden Foundation",size=Vector3.new(4,1,4),material=Enum.Material.WoodPlanks,color=Color3.fromRGB(130,92,57),durability=100,cost={wood=2},groundOnly=true,supportsOthers=true,connectionPoints={Vector3.new(0,0.5,0),Vector3.new(-2,0.5,0),Vector3.new(2,0.5,0),Vector3.new(0,0.5,-2),Vector3.new(0,0.5,2)}}
Config.CONSTRUCTION_COMPONENTS.wooden_wall_upper = {label="Upper wall",size=Vector3.new(4,2,0.5),material=Enum.Material.Wood,color=Color3.fromRGB(110,80,48),durability=60,cost={wood=1},supportedByTypes={wooden_wall=true,wooden_post=true,wooden_beam=true},supportsOthers=true,upperWall=true,connectionPoints={Vector3.new(0,-1,0),Vector3.new(0,1,0),Vector3.new(-2,0,0),Vector3.new(2,0,0)}}
Config.CONSTRUCTION_COMPONENTS.roof_section.supportedByTypes.wooden_wall_upper=true
Config.CONSTRUCTION_COMPONENTS.roof_tile={label="Square Roof",size=Vector3.new(4,0.5,4),material=Enum.Material.Wood,color=Color3.fromRGB(90,62,38),durability=60,cost={wood=2},supportedByTypes={wooden_wall=true,wooden_wall_upper=true,wooden_post=true,wooden_beam=true},supportsOthers=false,connectionPoints={Vector3.new(-2,0.25,-2),Vector3.new(2,0.25,-2),Vector3.new(-2,0.25,2),Vector3.new(2,0.25,2)}}
-- Optional composable architectural pieces. Legacy flat records remain unchanged.
Config.CONSTRUCTION_COMPONENTS.wooden_window={label="Wooden Window",size=Vector3.new(2.4,2.2,0.35),material=Enum.Material.Glass,color=Color3.fromRGB(142,198,204),durability=55,cost={wood=2,glass=1},supportedByTypes={wooden_wall=true,full_wall=true,grand_wall=true,tall_wall=true},supportsOthers=false,architecturalRole="window",connectionPoints={Vector3.new(0,-1.1,0),Vector3.new(0,1.1,0)}}
Config.CONSTRUCTION_COMPONENTS.roof_half_left={label="Pitched Roof Half Left",size=Vector3.new(8,0.5,8),material=Enum.Material.RoofShingles,color=Color3.fromRGB(104,72,48),durability=70,cost={wood=4},supportedByTypes={wooden_wall=true,full_wall=true,grand_wall=true,tall_wall=true,wooden_beam=true},supportsOthers=true,architecturalRole="roof_half",pitch=0.48,connectionPoints={Vector3.new(-4,0,0),Vector3.new(4,0,0)}}
Config.CONSTRUCTION_COMPONENTS.roof_half_right={label="Pitched Roof Half Right",size=Vector3.new(8,0.5,8),material=Enum.Material.RoofShingles,color=Color3.fromRGB(104,72,48),durability=70,cost={wood=4},supportedByTypes={wooden_wall=true,full_wall=true,grand_wall=true,tall_wall=true,wooden_beam=true},supportsOthers=true,architecturalRole="roof_half",pitch=-0.48,connectionPoints={Vector3.new(-4,0,0),Vector3.new(4,0,0)}}
Config.CONSTRUCTION_COMPONENTS.roof_ridge={label="Pitched Roof Ridge",size=Vector3.new(0.6,0.5,8),material=Enum.Material.RoofShingles,color=Color3.fromRGB(76,52,36),durability=80,cost={wood=2},supportedByTypes={roof_half_left=true,roof_half_right=true},supportsOthers=false,architecturalRole="roof_ridge",connectionPoints={Vector3.new(0,-0.25,0)}}
Config.CONSTRUCTION_COMPONENTS.wooden_beam.supportedByTypes.wooden_wall_upper=true
Config.CONSTRUCTION_COMPONENTS.workbench = {label="Workbench",size=Vector3.new(4,2.6,2),material=Enum.Material.WoodPlanks,color=Color3.fromRGB(138,99,57),durability=100,cost={wood=4},supportedByTypes={wooden_floor=true,stone_foundation=true},supportsOthers=false,connectionPoints={Vector3.new(0,0,0)}}
Config.CONSTRUCTION_COMPONENTS.bed = {label="Bed",size=Vector3.new(3,1.1,5),material=Enum.Material.WoodPlanks,color=Color3.fromRGB(145,103,63),durability=80,cost={wood=3,fiber=2},supportedByTypes={wooden_floor=true,stone_foundation=true},supportsOthers=false,connectionPoints={Vector3.new(0,0,0)}}
Config.CONSTRUCTION_COMPONENTS.garden_bed = {label="Garden bed",size=Vector3.new(4,0.4,4),material=Enum.Material.Ground,color=Color3.fromRGB(89,63,41),durability=70,cost={wood=2},groundOnly=true,supportsOthers=false,connectionPoints={Vector3.new(0,0,0)}}
Config.CONSTRUCTION_COMPONENTS.well = {label="Well head",size=Vector3.new(3,1.5,3),material=Enum.Material.Slate,color=Color3.fromRGB(119,125,126),durability=150,cost={stone=6,wood=2},groundOnly=true,supportsOthers=false,connectionPoints={Vector3.new(0,0,0)}}
Config.CONSTRUCTION_COMPONENTS.hearth = {label="Cooking Hearth",size=Vector3.new(3,2.2,3),material=Enum.Material.Brick,color=Color3.fromRGB(112,76,59),durability=150,cost={stone=6},supportedByTypes={wooden_floor=true,stone_foundation=true},supportsOthers=false,connectionPoints={Vector3.new(0,0,0)}}
Config.CONSTRUCTION_COMPONENTS.chest = {label="Chest",size=Vector3.new(3,1.8,2),material=Enum.Material.WoodPlanks,color=Color3.fromRGB(116,81,49),durability=100,cost={wood=4},supportedByTypes={wooden_floor=true,stone_foundation=true},supportsOthers=false,connectionPoints={Vector3.new(0,0,0)}}
-- 092: a paid communal storage fixture, not a prebuilt house or personal chest.
-- 130: a low solid communal meeting fixture; no automatic relationship or economic effect.
Config.CONSTRUCTION_COMPONENTS.gathering_table = {label="Gathering table",size=Vector3.new(4,2,2.5),material=Enum.Material.WoodPlanks,color=Color3.fromRGB(125,89,52),durability=100,cost={wood=4},groundOnly=true,supportsOthers=false,connectionPoints={Vector3.new(0,0,0)}}
Config.CONSTRUCTION_COMPONENTS.gathering_hall = {label="Village gathering hall",size=Vector3.new(4,2,2.5),material=Enum.Material.WoodPlanks,color=Color3.fromRGB(125,89,52),durability=150,cost={wood=8},groundOnly=true,supportsOthers=false,connectionPoints={Vector3.new(0,0,0)}}
Config.CONSTRUCTION_COMPONENTS.stockpile_shed = {label="Communal supply shed",size=Vector3.new(8,2,6),material=Enum.Material.WoodPlanks,color=Color3.fromRGB(113,79,48),durability=150,cost={wood=8},groundOnly=true,supportsOthers=false,connectionPoints={Vector3.new(0,0,0)}}
for _,def in pairs(Config.CONSTRUCTION_COMPONENTS) do if def.supportedByTypes and def.supportedByTypes.stone_foundation then def.supportedByTypes.wooden_foundation=true end end
-- F3.1: full height walls and broad panels; legacy IDs remain unchanged.
do
 local defs=Config.CONSTRUCTION_COMPONENTS
 local function broad(key,old,sx,sy,sz,cost)
  local src=defs[old]; local d={}; for k,v in pairs(src) do d[k]=v end
  d.size=Vector3.new(sx,sy,sz); d.cost=cost; d.connectionPoints={Vector3.new(0,-sy/2,0),Vector3.new(0,sy/2,0),Vector3.new(-sx/2,0,0),Vector3.new(sx/2,0,0),Vector3.new(0,0,-sz/2),Vector3.new(0,0,sz/2)}
  defs[key]=d
 end
 broad("wide_floor","wooden_floor",8,0.5,8,{wood=5})
 broad("wide_foundation","wooden_foundation",8,1,8,{wood=5})
 broad("wide_stone_foundation","stone_foundation",8,1,8,{stone=5})
 broad("full_wall","wooden_wall",8,6,0.5,{wood=5})
 broad("wide_roof","roof_tile",8,0.5,8,{wood=5})
 broad("door_wall","full_wall",8,6,0.5,{wood=6})
 defs.door_wall.label="Door wall"; defs.door_wall.door=true
 for _,d in pairs(defs) do
  if d.supportedByTypes then
   local old=d.supportedByTypes; local support={}; for k,v in pairs(old) do support[k]=v end; d.supportedByTypes=support
   if old.wooden_floor then support.wide_floor=true end
   if old.wooden_foundation then support.wide_foundation=true end
   if old.stone_foundation then support.wide_stone_foundation=true end
   if old.wooden_wall then support.full_wall=true; support.door_wall=true end
  end
 end
end
-- F4.1.4: separate architectural family; old saved IDs stay unchanged.
do
 local defs=Config.CONSTRUCTION_COMPONENTS
 local function large(id,old,x,y,z,cost)
  local d=table.clone(defs[old]); d.size=Vector3.new(x,y,z); d.cost=cost; d.durability=defs[old].durability*2; d.large=true
  d.connectionPoints={Vector3.new(0,-y/2,0),Vector3.new(0,y/2,0),Vector3.new(-x/2,0,0),Vector3.new(x/2,0,0),Vector3.new(0,0,-z/2),Vector3.new(0,0,z/2)}
  defs[id]=d
 end
 large("grand_floor","wide_floor",16,0.5,16,{wood=10})
 large("grand_foundation","wide_foundation",16,1,16,{wood=16})
 large("grand_stone_foundation","wide_stone_foundation",16,1,16,{stone=16})
 large("grand_wall","full_wall",16,12,0.5,{wood=8})
 large("grand_roof","wide_roof",16,0.5,16,{wood=10})
 large("grand_door","door_wall",16,12,0.5,{wood=10})
 large("grand_post","wooden_post",1,12,1,{wood=3})
 large("grand_beam","wooden_beam",16,1,1,{wood=5})
 for _,d in pairs(defs) do
  if d.supportedByTypes then
   local support=table.clone(d.supportedByTypes); d.supportedByTypes=support
   for old,new in pairs({wide_floor="grand_floor",wide_foundation="grand_foundation",wide_stone_foundation="grand_stone_foundation",full_wall="grand_wall",door_wall="grand_door",wooden_post="grand_post",wooden_beam="grand_beam"}) do if support[old] then support[new]=true end end
  end
 end
end
-- Tall single-storey halls share the wide footprint, not a second storey.
do
 local defs=Config.CONSTRUCTION_COMPONENTS
 local function tall(id,old,x,y,z,cost)
  local d=table.clone(defs[old]); d.size=Vector3.new(x,y,z); d.cost=cost; d.durability=defs[old].durability*2
  d.connectionPoints={Vector3.new(0,-y/2,0),Vector3.new(0,y/2,0),Vector3.new(-x/2,0,0),Vector3.new(x/2,0,0),Vector3.new(0,0,-z/2),Vector3.new(0,0,z/2)}
  defs[id]=d
 end
 tall("tall_wall","full_wall",8,12,0.5,{wood=5})
 tall("tall_door","door_wall",8,12,0.5,{wood=6})
 tall("tall_post","wooden_post",1,12,1,{wood=2})
 tall("tall_roof","wide_roof",8,0.5,8,{wood=5})
 for _,d in pairs(defs) do if d.supportedByTypes then
  local support=table.clone(d.supportedByTypes); d.supportedByTypes=support
  for old,new in pairs({full_wall="tall_wall",door_wall="tall_door",wooden_post="tall_post",wide_roof="tall_roof"}) do if support[old] then support[new]=true end end
 end end
end
-- A paid, stackable access primitive. A staircase is an arrangement of real
-- supported blocks, not a special teleport or a residence floor tile.
Config.CONSTRUCTION_COMPONENTS.wooden_step = {label="Wooden step block",size=Vector3.new(4,1,2),material=Enum.Material.WoodPlanks,color=Color3.fromRGB(145,103,63),durability=100,cost={wood=2},supportsOthers=true,supportedByTypes={wooden_step=true,wooden_floor=true,wide_floor=true,grand_floor=true,wooden_foundation=true,wide_foundation=true,grand_foundation=true,stone_foundation=true,wide_stone_foundation=true,grand_stone_foundation=true},connectionPoints={Vector3.new(0,-0.5,0),Vector3.new(0,0.5,0)}}
Config.LEGACY_INNOVATION_MENU = false
Config.CONSTRUCTION_SOLID_PREVIEW = true -- completed pieces collide with players; NPC group exempt
Config.CONSTRUCTION_MAX_COMPONENTS = 1200   -- provisional technical budget; indexed local geometry
Config.CONSTRUCTION_SNAP_DEGREES = 90       -- rotation snaps to right angles
Config.CONSTRUCTION_OVERLAP_TOLERANCE = 0.1 -- studs of interpenetration allowed
Config.CONSTRUCTION_SUPPORT_GAP = 1.5       -- max gap between component and its support
Config.CONSTRUCTION_GROUND_TOLERANCE = 0.75 -- how far off the terrain counts as grounded
Config.CONSTRUCTION_CONNECT_RANGE = 4       -- max distance between connected points (fits a 6x4 roof corner to a wall top)

-- ================= PERSONAL KNOWLEDGE & CRAFTING (F2 Blocks 2-3) =================
-- Knowledge belongs to individuals. A technique record is personal: it never
-- spreads to civilization automatically, only through legitimate acquisition
-- (founder heritage, independent discovery, observation, teaching, restored
-- saves). Acquiring knowledge does NOT grant practical mastery — skill still
-- grows only through practice.
Config.CRAFT_FOUNDER_TECHNIQUES = {"torch","pack","stoneTool","tikiKit","brazierKit","minerPack","farmerPack","woodShovel","woodPickaxe","woodHoe"} -- basic survival heritage of the founding generation (haftedTool is NOT included: it must be discovered)
Config.CRAFT_DISCOVERY_BASE = 0.25   -- base chance an uninformed experimenter stumbles onto a real technique
Config.CRAFT_DISCOVERY_SKILL = 0.012 -- added chance per point of tooling skill
Config.CRAFT_DISCOVERY_CAP = 0.8     -- best-case discovery chance
Config.CRAFT_OBSERVE_RANGE = 12      -- studs: witnessing a successful craft teaches the technique
Config.CRAFT_FAMILIARITY_CAP = 50    -- bounded familiarity per personal technique record
Config.CRAFT_RETRY_TICKS = 200       -- ticks before a botched experiment mix may be reconsidered

-- ================= AUTONOMOUS CONSTRUCTION (Phase C2) =================
-- Inhabitants conceive, attempt, execute and evaluate their own
-- construction projects. These tunables bound the reasoning: how much
-- a shelter must deliver before it counts, how far people will site
-- one, and how much planning effort a single decision may spend.
Config.SHELTER_BASE_STANDARD = 0.65      -- functional score an adult considers adequate
Config.SHELTER_STANDARD_AMBITION = 0.15   -- ambition raises the personal standard
Config.SHELTER_STANDARD_FAMILY = 0.05    -- each partner/child raises it further
Config.SHELTER_WEIGHT_COVERAGE = 0.4      -- covered usable space matters most
Config.SHELTER_WEIGHT_FLOOR = 0.2          -- a dry surface to stand on
Config.SHELTER_WEIGHT_WALLS = 0.3         -- weather/wind exposure blocked
Config.SHELTER_WEIGHT_AREA = 0.1          -- enough room for the household
Config.SHELTER_FULLY_ENCLOSED_PENALTY = 0.5 -- no way in = half score (accessibility)
Config.SHELTER_SITE_SEARCH_RADIUS = 116   -- how far from the anchor a site may lie
Config.SHELTER_SITE_MAX_CANDIDATES = 32    -- bounded site search
Config.SHELTER_PLAN_GRID = 4              -- planning cell size (studs)
Config.SHELTER_PLAN_MAX_CANDIDATES = 64   -- bounded placement search per pass
Config.SHELTER_GROUND_FLATNESS = 1.5      -- max terrain height variance across a site
Config.SHELTER_COVER_MIN_HEIGHT = 5.25    -- standing adult clearance (R6 height 5 plus margin)
Config.SHELTER_COVER_DRAIN_MULT = 0.4    -- provisional reduction in exposure under completed overhead cover
Config.SHELTER_REEVAL_INTERVAL = 30       -- ticks between shelter reassessments
Config.SHELTER_FOOTPRINTS = {             -- candidate footprints (half-extents, studs)
	{ 4, 4 }, { 8, 4 }, { 4, 8 }, { 8, 8 }, { 12, 8 }, { 8, 12 }, { 12, 12 }, { 16, 8 }, { 8, 16 }, { 16, 12 }, { 12, 16 }, { 16, 16 },
}
Config.CONSTRUCT_PROGRESS_PER_TICK = 0.25 -- work applied to a component per tick
Config.CONSTRUCT_TASK_TIMEOUT = 120      -- ticks before a stalled project is abandoned
Config.CONSTRUCT_REPLAN_LIMIT = 2         -- replans allowed when a plan is invalidated
Config.CONSTRUCT_FAIL_COOLDOWN = 60      -- ticks to wait after abandoning a project

-- Phase 13: Grown Settlements — settlements grow organically from camp to
-- city. Population pressure decides WHAT gets built; geography decides
-- WHERE. Tiers gate build radius, spacing, and cadence as a settlement matures.
Config.SETTLEMENT_TIERS = {
	{ name = "Camp",    minPop = 0,  radius = 20, spacing = 11, cooldown = 150 },
	{ name = "Village", minPop = 6,  radius = 34, spacing = 13, cooldown = 120 },
	{ name = "Town",    minPop = 13, radius = 50, spacing = 15, cooldown = 100 },
	{ name = "City",    minPop = 25, radius = 70, spacing = 17, cooldown = 80 },
}
Config.SHELTER_CAPACITY = 4            -- people housed per Shelter structure
Config.SETTLEMENT_FOOD_TARGET = 3       -- stockpile food per member before farms deprioritize
Config.SETTLEMENT_MAX_STRUCTURES = 24   -- hard cap of structures per settlement
Config.ORGANIC_SITE_TRIES = 14          -- candidate sites sampled per organic build
Config.SETTLEMENT_TIER_BOND = 20        -- avg member bond needed before a settlement may rise a tier
Config.SETTLEMENT_TIER_TRUST = 40       -- avg member trust needed as well — cohesion = bond + trust

-- Phase 13: emergent footpaths — paths wear into the land where feet
-- actually travel. Traffic is sampled onto a coarse grid; busy cells get a
-- dirt patch painted into the terrain, so each town's street plan emerges
-- from movement itself and survives save/load.
Config.FOOTPATH_CELL_SIZE = 8           -- studs per traffic-sampling cell
Config.FOOTPATH_TRAFFIC_THRESHOLD = 12  -- traffic samples before a path wears in
Config.FOOTPATH_SAMPLE_INTERVAL = 2     -- ticks between traffic samples
Config.FOOTPATH_MAX_CELLS = 400         -- hard cap on painted path cells

-- Phase 14: living water & terraforming — players carve irrigation
-- trenches; water flows cell to cell through the channels, darkens the
-- soil along its banks, and feeds nearby farms through drought.
Config.TRENCH_CELL_SIZE = 4             -- studs per trench grid cell
Config.TRENCH_DEPTH = 3.4              -- studs carved below the surface
Config.TRENCH_WATER_DEPTH = 2.9         -- water fill depth inside a channel
Config.TRENCH_MAX_CELLS = 600           -- hard cap on carved trench cells
Config.TRENCH_FLOW_PER_TICK = 3         -- cells per tick water fills (visible flow)
Config.TRENCH_RAIN_FILL = 1              -- dry cells topped up per tick by rain/storm
Config.TRENCH_DIG_ENERGY = 0.08         -- energy cost per dig
Config.TRENCH_DIG_COOLDOWN = 15         -- ticks between digs
Config.TRENCH_FILL_COOLDOWN = 15        -- ticks between fills
Config.TRENCH_STRUCTURE_CLEARANCE = 10  -- studs — no digging under buildings
Config.IRRIGATION_RADIUS = 28           -- studs of soil enriched around wet channels
Config.IRRIGATION_FARM_BONUS = 0.6      -- max farm growth speedup from irrigation

-- Structure benefits: each expansion structure provides passive effects.
-- Farm: produces food over time. Well: provides warmth in range.
-- Workshop: boosts tool crafting. Shrine: boosts alignment gain.
-- Watchtower: extends social/disease awareness range. Market: enables trading.
Config.FARM_FOOD_PER_TICK = 0.5  -- food produced per tick when farm exists
Config.WELL_WARMTH_RANGE = 20  -- studs within which the well provides warmth
Config.WELL_IRRIGATION_BONUS = 0.3  -- irrigation multiplier bonus when Well is near Farm
Config.WELL_IRRIGATION_RANGE = 35  -- studs within which the Well boosts farm irrigation
Config.WORKSHOP_CRAFT_BONUS = 2  -- extra skill gain when crafting near workshop
Config.SHRINE_ALIGNMENT_MULT = 1.5  -- multiplier for alignment gain near shrine
Config.WATCHTOWER_RANGE_BONUS = 40  -- extra social/disease awareness range
Config.MARKET_TRADE_RANGE = 30  -- studs within which market enables trading
Config.HEARTH_WARMTH_RANGE = 20  -- studs within which the hearth provides warmth
Config.STORAGE_CAPACITY_BONUS = 50  -- extra stockpile capacity per Storage structure

-- World counts
Config.BUSH_COUNT = 80
Config.TREE_COUNT = 35
Config.STONE_COUNT = 20
Config.START_PEOPLE = 8
Config.FOUNDER_TRAVELERS = 2 -- fresh normal Founder Cradle only; 0 restores A8 count

-- Surnames for dynasty system
Config.SURNAMES = {
    "Ash", "Stone", "Green", "Iron", "Brook", "Dawn",
    "Thorn", "Mist", "Sun", "Frost", "Ember", "Oak",
    "River", "Wind", "Cliff", "Reed", "Hollow", "Peak",
}

-- Alignment system: Asha (truth/order) vs Druj (falsehood/destruction)
Config.ALIGNMENT_MAX = 100
Config.ALIGNMENT_MIN = -100
Config.ALIGNMENT_GAIN_DELIVER = 3   -- sharing with community via stockpile
Config.ALIGNMENT_GAIN_BUILD = 2    -- building community structures
Config.ALIGNMENT_GAIN_CRAFT = 1   -- crafting tools
Config.ALIGNMENT_GAIN_GATHER = 1 -- gathering resources (sustaining life)
Config.ALIGNMENT_LOSS_HOARD = 1   -- carrying resources without delivering

-- Community Asha effects on prosperity
Config.ASHA_BIRTH_BONUS = 0.00002   -- extra birth chance per Asha point per tick
Config.ASHA_REGROWTH_BONUS = 0.02   -- extra regrowth probability per Asha point

-- Environmental alignment (Phase 3): Asha/Druj as systemic world properties.
-- The land itself carries alignment on a spatial grid; actions shift it and
-- the world responds (regrowth, disease, social bonds, propagation).
Config.ENV_CELL_SIZE = 50           -- studs per environmental alignment cell
Config.ENV_PROPAGATE_INTERVAL = 10  -- ticks between alignment propagation passes
Config.ENV_GAIN_FORAGE = 0.5        -- sustainable gathering gently raises Asha
Config.ENV_LOSS_CHOP = -1.0         -- deforestation lowers the landscape (Druj)
Config.ENV_LOSS_MINE = -0.5         -- stone extraction slightly lowers alignment
Config.ENV_GAIN_BUILD = 2.0         -- building community structures raises Asha
Config.ENV_GAIN_DELIVER = 1.0       -- sharing with the community raises Asha
Config.ENV_LOSS_DEATH = -2.0        -- death lowers the surrounding land
Config.ENV_GAIN_BIRTH = 1.0         -- new life raises Asha in the area

-- Environmental visuals (Phase 3.2): the cosmic struggle is VISIBLE.
-- Asha worlds are bright, warm, and lush; Druj worlds are dim, cold, and blighted.
Config.ENV_LIGHTING_EASE = 0.2        -- how fast lighting eases toward its target per refresh
Config.ENV_PARTICLE_RATE = 3           -- particle emission rate per aligned cell (subtle)
Config.ENV_PARTICLE_THRESHOLD = 40     -- |alignment| before a cell emits particles (strongly aligned land only)
Config.ENV_GRID_PLATES_ENABLED = false -- alignment grid plates OFF by default: the land looks natural
Config.ENV_PLATE_MIN_ALIGNMENT = 30    -- when plates are enabled, |alignment| a cell needs before one appears

-- Social systemic effects (Phase 3.3): alignment shapes how people treat each other.
-- Asha communities cooperate (share food, teach, bond); Druj communities decay
-- (paranoia, hoarding, crime). These are SYSTEMIC — driven by the land itself.
Config.ENV_SOCIAL_SHARE_RANGE = 20    -- studs within which people share food
Config.ENV_SOCIAL_SHARE_STARVE = 0.15 -- hunger below which a neighbor counts as starving
Config.ENV_GAIN_SHARE = 0.5           -- environmental Asha gained per act of sharing
Config.ENV_CRIME_THRESHOLD = -20      -- local alignment below which crime can emerge
Config.ENV_CRIME_CHANCE = 0.02        -- per-tick crime chance per person at full Druj
Config.ENV_CRIME_STEAL = 1            -- resources stolen per crime
Config.ENV_CRIME_ALIGNMENT_LOSS = -1.0 -- criminal's personal alignment loss per crime
Config.ENV_CRIME_ENV_LOSS = -0.5      -- environmental alignment loss per crime
Config.ENV_CRIME_BOND_LOSS = 5        -- bond lost with witnesses per crime
Config.ENV_HOARD_MAX = 0.5            -- max chance an NPC hoards instead of delivering in Druj land

-- Action-to-environment pipeline (Phase 3.4): restoration and pollution.
-- Restoration: Asha-aligned individuals heal blighted land, raising local Asha.
-- Hoarding: withholding resources from the community pollutes the environment.
Config.ENV_GAIN_RESTORE = 1.5           -- environmental Asha gained per restoration act
Config.ENV_RESTORE_ALIGNMENT_GAIN = 0.5 -- personal alignment gain for the restorer
Config.ENV_RESTORE_THRESHOLD = -10      -- local alignment below which NPCs consider restoring
Config.ENV_RESTORE_MIN_ALIGNMENT = 1    -- minimum personal alignment to restore (only Asha-aligned heal)
Config.ENV_RESTORE_CHANCE = 0.5         -- idle chance per tick an Asha-aligned NPC picks restoration
Config.ENV_RESTORE_RANGE = 8            -- cell radius within which an NPC seeks blight to heal
Config.ENV_LOSS_HOARD = -0.5            -- environmental alignment loss per hoarding tick (pollution)
Config.HOARD_CHECK_INTERVAL = 10         -- ticks between hoarding penalty/log ticks (anti-spam: penalties apply slowly, not every tick)
-- Frashokereti (Phase 3.5): the cosmic struggle made visible.
-- The world draws closer to Frashokereti as overall community Asha rises.
Config.FRASHOKERETI_THRESHOLD = 5000    -- target global community Asha for Frashokereti
Config.FRASHOKERETI_MILESTONES = { 0.25, 0.5, 0.75 }  -- progress beats that trigger narrative events
-- Frashokereti Endgame (Phase 10): when the threshold is crossed, the world
-- itself is transformed. Druj dissolves; the land is made anew.
Config.FRASHOKERETI_ENV_BLESSING = 40      -- alignment added to every environment cell at achievement
Config.FRASHOKERETI_PERSONAL_BLESSING = 5  -- personal alignment granted to every living soul
Config.FRASHOKERETI_HARMONY_BOOST = 20     -- one-time harmony index surge at achievement
Config.FRASHOKERETI_RENEWAL_INTERVAL = 50  -- ticks between renewal pulses while Frashokereti holds
Config.FRASHOKERETI_RENEWAL_AMOUNT = 1    -- per-cell alignment nudge per renewal pulse

-- Individual Sovereignty (Phase 4.1): the internal struggle.
-- Every HeelKawnian carries an inner world. Pressure (stress) accumulates
-- under hardship — starvation, disease, cold, witnessing a crime or death,
-- hoarding. When pressure is high the mind may CRACK (Affliction); when it
-- is calm and the person walks with Asha, they may find RESOLVE (Virtue).
-- Inspired by Darkest Dungeon's Affliction/Virtue system: decisions made
-- under pressure define a character's state. This is the base layer of
-- layered governance — all individuals begin here.
Config.PSYCH_STRESS_MAX = 100
Config.PSYCH_STRESS_DECAY = 0.05         -- stress eases per tick when safe
Config.PSYCH_STRESS_GAIN_STARVE = 0.5    -- per tick while starving
Config.PSYCH_STRESS_GAIN_DISEASE = 0.3   -- per tick while sick
Config.PSYCH_STRESS_GAIN_COLD = 0.2      -- per tick while freezing (warmth 0)
Config.PSYCH_STRESS_GAIN_LOW_NEEDS = 0.1 -- per tick when any need is critical
Config.PSYCH_STRESS_GAIN_MOURN = 0.3     -- per tick while mourning
Config.PSYCH_STRESS_GAIN_WITNESS_DEATH = 6  -- witnessing a death
Config.PSYCH_STRESS_GAIN_WITNESS_CRIME = 4  -- witnessing a crime
Config.PSYCH_STRESS_GAIN_HOARD = 0.5     -- per tick while hoarding (guilt)
Config.PSYCH_AFFLICTION_THRESHOLD = 60   -- stress at which a person may crack
Config.PSYCH_AFFLICTION_CHANCE = 0.02    -- per-check chance to gain an affliction
Config.PSYCH_VIRTUE_THRESHOLD = 15       -- stress below which resolve may form
Config.PSYCH_VIRTUE_CHANCE = 0.01        -- per-check chance to gain a virtue
Config.PSYCH_STATE_DURATION = 200        -- ticks an affliction/virtue lasts
Config.PSYCH_AFFLICTION_ALIGNMENT_DRAIN = 0.5  -- alignment lost per tick while afflicted
Config.PSYCH_VIRTUE_ALIGNMENT_GAIN = 0.3       -- alignment gained per tick while virtuous
Config.PSYCH_CHECK_INTERVAL = 5          -- ticks between resolve checks
Config.PSYCH_AFFLICTIONS = { "Fearful", "Paranoid", "Despairing", "Apathetic", "Vindictive" }
Config.PSYCH_VIRTUES = { "Courageous", "Compassionate", "Hopeful", "Focused", "Resolute" }

-- Trust Economy (Phase 5.1): trust as a spendable currency.
-- Trust is not just a passive stat — it can be SPENT to secure benefits
-- from those who hold you in high regard. Spending trust is a strategic
-- choice: you trade long-term standing for short-term advantage.
-- High trust → better deals (lower cost). Low trust → expensive or refused.
Config.TRUST_SPEND_RESOURCE_COST = 5    -- trust spent to request 1 resource from an NPC
Config.TRUST_SPEND_INFO_COST = 3         -- trust spent to request information from an NPC
Config.TRUST_SPEND_ASSIST_COST = 8       -- trust spent to request an NPC to assist you
Config.TRUST_SPEND_HIGH_DISCOUNT = 0.5   -- 50% discount on trust cost when trust >= TRUST_HIGH
Config.TRUST_SPEND_LOW_PENALTY = 1.5     -- 50% penalty on trust cost when trust < TRUST_LOW
Config.TRUST_SPEND_REFUSE_THRESHOLD = 15 -- NPCs refuse to deal below this trust
Config.TRUST_ECONOMY_COOLDOWN = 20       -- ticks between trust-spending actions
Config.TRUST_ECONOMY_RESOURCE_AMOUNT = 2 -- resources given per trust-spend request
Config.TRUST_ECONOMY_ALIGNMENT_GAIN = 1 -- alignment gained when an NPC fulfills a request

-- Delegation System (Phase 5.2): delegate tasks to NPCs based on trust.
-- Delegating to a trusted ally → task succeeds, their status increases,
-- relationship strengthens. Delegating to a low-trust NPC → task may fail,
-- relationship damaged, resources wasted. Turns trust from a passive stat
-- into an active tool for progression.
Config.DELEGATION_COOLDOWN = 50          -- ticks between delegations
Config.DELEGATION_SUCCESS_TRUST = 60    -- trust at/above this = high success chance
Config.DELEGATION_FAIL_TRUST = 30       -- trust at/below this = high failure chance
Config.DELEGATION_SUCCESS_CHANCE = 0.85  -- base success chance with trusted ally
Config.DELEGATION_FAIL_CHANCE = 0.5     -- base failure chance with low-trust NPC
Config.DELEGATION_SUCCESS_TRUST_GAIN = 3 -- trust gained by both parties on success
Config.DELEGATION_FAIL_TRUST_LOSS = 5    -- trust lost by both parties on failure
Config.DELEGATION_SUCCESS_ALIGNMENT = 1 -- alignment gained on successful delegation
Config.DELEGATION_FAIL_ALIGNMENT = -1   -- alignment lost on failed delegation
Config.DELEGATION_RESOURCE_COST = 1     -- resources consumed per delegation attempt
Config.DELEGATION_MAX_ACTIVE = 3        -- max concurrent active delegations per player
Config.DELEGATION_TASK_TYPES = { "gather", "build", "scout", "defend" }
Config.DELEGATION_GATHER_AMOUNT = 3     -- resources gathered on successful gather delegation
Config.DELEGATION_BUILD_WOOD = 5        -- wood contributed on successful build delegation
Config.DELEGATION_SCOUT_RANGE = 60      -- search radius for scout delegation
Config.DELEGATION_DEFEND_DURATION = 50  -- ticks of defense duty

-- Trust Agreements (Phase 5.3): formal trust exchange and oaths.
-- Agreements are stored in WorldMemory as narrative beats. Breaking an
-- agreement causes trust collapse and the memory of betrayal persists.
-- Third-party witnesses provide social enforcement.
Config.AGREEMENT_COOLDOWN = 100         -- ticks between making agreements
Config.AGREEMENT_DURATION = 500         -- ticks an agreement lasts
Config.AGREEMENT_TRUST_GAIN = 2        -- trust gained per tick while agreement is active
Config.AGREEMENT_BREAK_TRUST_LOSS = 20 -- trust lost when an agreement is broken
Config.AGREEMENT_BREAK_BOND_LOSS = 10  -- bond lost when an agreement is broken
Config.AGREEMENT_WITNESS_RANGE = 30     -- studs within which NPCs witness an agreement
Config.AGREEMENT_WITNESS_TRUST_LOSS = 10 -- trust lost by witnesses when agreement is broken
Config.AGREEMENT_WITNESS_COUNT = 2     -- min witnesses for a "formal" agreement
Config.AGREEMENT_FULFILL_ALIGNMENT = 2 -- alignment gained when an agreement is fulfilled
Config.AGREEMENT_TYPES = { "mutualAid", "tradePact", "protection" }
Config.AGREEMENT_MUTUAL_AID_FOOD = 1  -- food shared per tick under mutual aid
Config.AGREEMENT_TRADE_PACT_WOOD = 1  -- wood traded per tick under trade pact
Config.AGREEMENT_PROTECTION_RANGE = 25 -- range within which protection applies

-- Ashavan Progression System (Phase 6): meta-progression replacing traditional
-- leveling. Progression = growing capacity to uphold responsibility and stewardship.
-- The Threefold Path: Good Thoughts, Good Words, Good Deeds. Each path awards
-- progression points for actions aligned with that path. Total progression
-- determines Ashavan rank, which provides passive benefits and reflects the
-- player's mastery of themselves and their environment.
Config.PROGRESSION_PATHS = { "thoughts", "words", "deeds" }

-- Progression points awarded per action
Config.PROG_GAIN_CLAN_DECISION = 2       -- clan collective decision (thought)
Config.PROG_GAIN_COMMUNITY_DECISION = 3  -- community welfare decision (thought)
Config.PROG_GAIN_COMMUNITY_LAW = 2       -- setting a community law (thought)
Config.PROG_GAIN_DELEGATION_SUCCESS = 2  -- successful delegation (thought)
Config.PROG_GAIN_CONTEMPLATE = 1        -- contemplation action (thought)
Config.PROG_GAIN_AGREEMENT_MAKE = 2      -- making an agreement (word)
Config.PROG_GAIN_AGREEMENT_FULFILL = 3   -- fulfilling an agreement (word)
Config.PROG_GAIN_TEACH = 2              -- teaching NPCs (word)
Config.PROG_GAIN_MEDIATE = 3            -- mediating disputes (word)
Config.PROG_GAIN_DELIVER = 2            -- delivering to community (deed)
Config.PROG_GAIN_BUILD = 3              -- building community structures (deed)
Config.PROG_GAIN_RESTORE = 3            -- restoring blighted land (deed)
Config.PROG_GAIN_CONTRIBUTE = 2         -- contributing to clan (deed)
Config.PROG_GAIN_SHARE_FOOD = 2         -- sharing food with starving NPC (deed)

-- Contemplation action (Good Thoughts): player reflects and meditates,
-- gaining progression and reducing stress. Near a Shrine the effect is stronger.
Config.PROG_CONTEMPLATE_COOLDOWN = 20    -- ticks between contemplation
Config.PROG_CONTEMPLATE_STRESS_REDUCE = 10 -- stress reduced per contemplation
Config.PROG_CONTEMPLATE_SHRINE_BONUS = 2  -- extra progression near a Shrine

-- Teach action (Good Words): player shares knowledge with nearby NPCs.
-- Children and lower-skilled adults gain skill points; the player gains
-- Good Words progression. Requires skill in a profession to teach it.
Config.PROG_TEACH_COOLDOWN = 30          -- ticks between teaching
Config.PROG_TEACH_RANGE = 25             -- studs within which player can teach
Config.PROG_TEACH_SKILL_AMOUNT = 1       -- skill points gained per NPC taught
Config.PROG_TEACH_MAX_TARGETS = 3        -- max NPCs taught per action
Config.PROG_TEACH_MIN_SKILL = 5          -- min skill in a profession to teach it

-- Mediate action (Good Words): player mediates between two NPCs with low
-- trust, raising their trust in each other. Requires decent trust with both.
Config.PROG_MEDIATE_COOLDOWN = 40        -- ticks between mediation
Config.PROG_MEDIATE_RANGE = 30           -- studs within which to find disputants
Config.PROG_MEDIATE_TRUST_BOOST = 5      -- trust gained between mediated NPCs
Config.PROG_MEDIATE_MIN_TRUST_WITH_PLAYER = 40 -- player must have this trust with both
Config.PROG_MEDIATE_LOW_TRUST_THRESHOLD = 30 -- NPCs with trust below this need mediation

-- Share food action (Good Deeds): player gives food to a nearby starving NPC.
Config.PROG_SHARE_FOOD_COOLDOWN = 25     -- ticks between sharing food
Config.PROG_SHARE_FOOD_RANGE = 20        -- studs within which to find starving NPCs
Config.PROG_SHARE_FOOD_HUNGER_THRESHOLD = 0.15 -- hunger below this = starving
Config.PROG_SHARE_FOOD_TRUST_GAIN = 3    -- trust gained with the fed NPC

-- Ashavan ranks: total progression thresholds. Each rank reflects growing
-- capacity to uphold responsibility — not personal power, but stewardship mastery.
Config.ASHAVAN_RANKS = {
    { name = "Seeker", threshold = 0, desc = "Beginning the path of Asha" },
    { name = "Practitioner", threshold = 50, desc = "Walking the Threefold Path" },
    { name = "Adherent", threshold = 150, desc = "Committed to the cosmic order" },
    { name = "Devotee", threshold = 300, desc = "Dedicated to upholding Asha" },
    { name = "Ashavan", threshold = 500, desc = "Master of Asha — the Threefold Path fulfilled" },
}

-- Rank benefits: passive bonuses that grow with rank index (1=Seeker .. 5=Ashavan)
Config.ASHAVAN_RANK_ALIGNMENT_MULT = { 1.0, 1.1, 1.2, 1.35, 1.5 }  -- alignment gain multiplier
Config.ASHAVAN_RANK_TRUST_DECAY_RESIST = { 0, 0.1, 0.25, 0.4, 0.6 }  -- reduces trust decay
Config.ASHAVAN_RANK_STRESS_DECAY_BONUS = { 0, 0.02, 0.05, 0.08, 0.15 } -- extra stress decay per tick
Config.ASHAVAN_RANK_TEACH_BONUS = { 0, 0, 1, 1, 2 }  -- extra skill points when teaching

-- ================= PHASE 7: SYSTEMIC HARMONY INDEX =================
-- Replaces conventional morality meters with a systemic health gauge.
-- The Harmony Index measures the OVERALL HEALTH AND COHESION of the community
-- AND environment — not individual karma. It is a world-level metric (0..100)
-- calculated from multiple factors: community Asha, environmental health,
-- social cohesion, population well-being, and governance quality.
-- High harmony → increased productivity, stronger defenses, favorable NPC
-- interactions, faster regrowth, lower disease. Low harmony → societal decay,
-- infighting, crime, environmental degradation.
-- Player actions raise/lower the index; personal contribution affects reputation.
Config.HARMONY_MIN = 0
Config.HARMONY_MAX = 100
Config.HARMONY_START = 50  -- world starts at neutral harmony

-- Weight factors for harmony calculation (must sum to 1.0)
Config.HARMONY_WEIGHT_ALIGNMENT = 0.30    -- community Asha (aggregate alignment, -100..100 per person)
Config.HARMONY_WEIGHT_ENVIRONMENT = 0.25  -- environmental health (from EnvironmentAlignment grid)
Config.HARMONY_WEIGHT_SOCIAL = 0.20       -- social cohesion (avg trust + bond levels)
Config.HARMONY_WEIGHT_POPULATION = 0.15   -- population health (starvation + disease rates)
Config.HARMONY_WEIGHT_GOVERNANCE = 0.10   -- governance health (community laws + steward presence)

-- Harmony index recalculation interval (ticks). Calculating every tick is
-- wasteful since the factors change slowly; every 10 ticks is responsive enough.
Config.HARMONY_UPDATE_INTERVAL = 10

-- Harmony gain per positive action (world-level adjustment)
Config.HARMONY_GAIN_MEDIATE = 2.0
Config.HARMONY_GAIN_SHARE_FOOD = 1.5
Config.HARMONY_GAIN_TEACH = 1.0
Config.HARMONY_GAIN_BUILD = 1.5
Config.HARMONY_GAIN_RESTORE = 2.0
Config.HARMONY_GAIN_DELIVER = 1.0
Config.HARMONY_GAIN_CONTRIBUTE = 1.0
Config.HARMONY_GAIN_AGREEMENT_MAKE = 1.5
Config.HARMONY_GAIN_AGREEMENT_FULFILL = 1.0
Config.HARMONY_GAIN_COMMUNITY_DECISION = 2.0
Config.HARMONY_GAIN_CLAN_DECISION = 1.0
Config.HARMONY_GAIN_CONTEMPLATE = 0.5

-- Harmony loss per negative action (world-level adjustment)
Config.HARMONY_LOSS_HOARD = -1.5
Config.HARMONY_LOSS_AGREEMENT_BREAK = -3.0
Config.HARMONY_LOSS_DELEGATION_FAIL = -1.5
Config.HARMONY_LOSS_CRIME = -2.0
Config.HARMONY_LOSS_STARVATION = -0.3  -- per starving person per harmony update cycle

-- Harmony effect multipliers indexed by tier (1=Crisis .. 5=Harmonious).
-- These modify existing systems: productivity (skill gain), disease chance,
-- resource regrowth, and trust decay rate.
Config.HARMONY_PRODUCTIVITY_MULT = { 0.7, 0.85, 1.0, 1.15, 1.3 }
Config.HARMONY_DISEASE_MULT = { 1.5, 1.2, 1.0, 0.7, 0.4 }
Config.HARMONY_REGROWTH_MULT = { 0.5, 0.75, 1.0, 1.25, 1.5 }
Config.HARMONY_TRUST_DECAY_MULT = { 1.5, 1.2, 1.0, 0.8, 0.6 }

-- Harmony tiers for display and effect indexing
Config.HARMONY_TIERS = {
	{ min = 0, max = 20, name = "Crisis" },
	{ min = 20, max = 40, name = "Strained" },
	{ min = 40, max = 60, name = "Stable" },
	{ min = 60, max = 80, name = "Prosperous" },
	{ min = 80, max = 100, name = "Harmonious" },
}

-- Personal harmony contribution: tracks how much each person has raised/lowered
-- the index through their actions. Decays slowly so recent behavior matters more.
Config.HARMONY_CONTRIBUTION_DECAY = 0.02  -- per tick decay toward 0
Config.HARMONY_CONTRIBUTION_PROGRESSION_MULT = 2.0  -- harmony contribution multiplier for Ashavan progression

-- ================= PHASE 8: EMERGENT BEHAVIORS =================
-- New gameplay systems for richer simulation: farming, trading, conflict,
-- rituals, and weather. Each adds depth to the civilization simulation.

-- --- 8.1: Farming/Agriculture ---
-- When the Farm structure is built, farm plots become available. Farmers
-- plant crops (costing food as seed), crops grow over time (affected by
-- environment alignment and harmony), and are harvested for food yield.
-- This creates an active farming loop replacing passive food generation.
Config.FARM_PLOT_COUNT = 4  -- number of farm plots on the Farm structure
Config.FARM_CROP_GROW_TIME = 50  -- ticks for a crop to fully grow (stage 1->3)
Config.FARM_CROP_YIELD = 5  -- food added to stockpile per harvested plot
Config.FARM_PLANT_COST = 1  -- food from stockpile to plant one plot (seed)
Config.FARM_SKILL_GAIN = 2  -- farming skill per plant or harvest action
Config.FARM_ALIGNMENT_GAIN = 1  -- alignment gain for harvesting crops
Config.FARM_HARMONY_GAIN = 1.0  -- harmony index gain for harvesting
Config.FARM_GROWTH_CHECK_INTERVAL = 5  -- ticks between crop growth checks
Config.FARM_ENV_GAIN = 2  -- environment alignment gain from farming

-- --- 8.2: Trading/Commerce ---
-- When the Market structure is built, resource trading becomes available.
-- Players and NPCs can exchange surplus resources at the Market: wood for
-- food, stone for food, stone for wood. Exchange rates are affected by
-- harmony (a harmonious community trades more fairly). Trading creates
-- economic interdependence and rewards specialization.
Config.TRADE_WOOD_FOR_FOOD = 2      -- wood given per 1 food received
Config.TRADE_STONE_FOR_FOOD = 2    -- stone given per 1 food received
Config.TRADE_STONE_FOR_WOOD = 1    -- stone given per 1 wood received
Config.TRADE_FOOD_FOR_WOOD = 2     -- food given per 1 wood received
Config.TRADE_COOLDOWN = 10         -- ticks between player trades
Config.TRADE_SKILL_GAIN = 2        -- trading skill per trade
Config.TRADE_ALIGNMENT_GAIN = 1    -- alignment gain per trade (Asha: fair exchange)
Config.TRADE_HARMONY_GAIN = 0.5    -- harmony index gain per trade
Config.TRADE_ENV_GAIN = 1           -- environment alignment gain from market activity
Config.TRADE_STOCKPILE_SURPLUS = 20 -- NPC trades when a resource exceeds this in stockpile
Config.TRADE_STOCKPILE_DEFICIT = 5  -- NPC trades when a resource is below this in stockpile
Config.TRADE_BOND_GAIN = 0.3       -- bond gained between trading partners

-- --- 8.6: Physical inter-settlement cargo ---
-- Voluntary personal timber/stone deliveries to observed foreign storage.
-- The historical constant names are retained for compatibility.
Config.CARAVAN_COOLDOWN = 400      -- ticks between cargo attempts per carrier
Config.CARAVAN_MIN_SURPLUS = 15    -- legacy compatibility; no communal dispatch
Config.CARAVAN_TRADE_AMOUNT = 5   -- maximum personal delivery quantity
Config.CARAVAN_SPEED = 14         -- legacy compatibility; ordinary walking used
Config.CARAVAN_MAX_TICKS = 600    -- maximum cargo journey duration

-- --- 8.3: Conflict/Raids ---
-- Conflict emerges from Druj influence. When the environment is blighted (low
-- Asha), external raiders attack the settlement to steal resources. The
-- Watchtower provides early warning (reduces raid severity). Players and NPCs
-- can guard the settlement to further reduce raid impact. Internally, NPCs with
-- very low trust may become rivals and duel to settle disputes.
Config.RAID_CHECK_INTERVAL = 250    -- ticks between raid checks
Config.RAID_BASE_CHANCE = 0.12      -- base probability per check
Config.RAID_ASHA_THRESHOLD = -10    -- raids only occur when avg env alignment below this
Config.RAID_ASHA_SCALING = 0.01     -- chance increases by this per point below threshold
Config.RAID_WOOD_STOLEN = 5         -- wood stolen per raid
Config.RAID_FOOD_STOLEN = 3         -- food stolen per raid
Config.RAID_STONE_STOLEN = 3        -- stone stolen per raid
Config.RAID_HARMONY_LOSS = 2.0      -- harmony index loss per raid
Config.RAID_WATCHTOWER_REDUCTION = 0.5 -- raid severity multiplier when watchtower exists
Config.RAID_GUARD_REDUCTION = 0.3   -- raid severity multiplier per guard on duty
Config.GUARD_COOLDOWN = 20          -- ticks between player guard actions
Config.GUARD_ALIGNMENT_GAIN = 2     -- alignment gain for guarding
Config.GUARD_HARMONY_GAIN = 1.0     -- harmony gain for guarding
Config.GUARD_DURATION = 15          -- ticks a guard action lasts
Config.RIVALRY_TRUST_THRESHOLD = -3 -- trust below this triggers rivalry
Config.RIVALRY_CHANCE = 0.02        -- chance per social tick to initiate rivalry
Config.DUEL_ALIGNMENT_LOSS = 3      -- alignment lost by duel loser
Config.DUEL_WINNER_TRUST_GAIN = 2   -- trust gained by duel winner from witnesses
Config.DUEL_HARMONY_LOSS = 0.5      -- harmony lost from a duel occurring

-- --- 8.4: Rituals ---
-- Rituals are sacred acts performed at the Shrine. They channel the
-- community's collective Asha into tangible effects: blessings that raise
-- alignment, harvest rites that accelerate crop growth, protection wards that
-- shield against raids, and unity ceremonies that strengthen bonds. NPCs with
-- high alignment may spontaneously perform a blessing at the Shrine.
Config.RITUAL_COOLDOWN = 30          -- ticks between player rituals (shared)
Config.RITUAL_SHRINE_RANGE = 25      -- studs from Shrine to perform rituals
Config.RITUAL_EFFECT_RANGE = 30      -- studs from Shrine for ritual effects
Config.RITUAL_ALIGNMENT_GAIN = 3     -- alignment gained by ritual performer
Config.RITUAL_HARMONY_GAIN = 1.5     -- harmony gained per ritual
Config.RITUAL_PROGRESSION_GAIN = 2   -- deeds progression per ritual
Config.RITUAL_STRESS_REDUCE = 5      -- stress reduced for nearby NPCs
-- Blessing: boosts alignment for all nearby NPCs + environment
Config.RITUAL_BLESSING_ALIGNMENT = 2 -- alignment gained by each nearby NPC
Config.RITUAL_BLESSING_ENV = 3       -- environment alignment boost at Shrine
-- Harvest: advances all farm plots by one growth stage
Config.RITUAL_HARVEST_GROWTH_BOOST = 1 -- growth stages added to each plot
-- Protection: reduces raid severity for a duration
Config.RITUAL_PROTECTION_DURATION = 50 -- ticks of protection
Config.RITUAL_PROTECTION_REDUCTION = 0.5 -- raid severity multiplier during protection
-- Unity: boosts bonds between nearby NPC pairs
Config.RITUAL_UNITY_BOND_BOOST = 5   -- bond boost between nearby pairs
Config.RITUAL_UNITY_TRUST_BOOST = 2  -- trust boost between nearby pairs
-- NPC spontaneous ritual
Config.NPC_RITUAL_CHANCE = 0.003     -- chance per tick for high-alignment NPC near Shrine
Config.NPC_RITUAL_ALIGNMENT_THRESHOLD = 30 -- alignment required for NPC to ritual
Config.NPC_RITUAL_BLESSING_ALIGNMENT = 1 -- smaller alignment boost from NPC ritual

-- --- 8.5: Weather ---
-- Dynamic weather cycles through conditions that affect the settlement.
-- Weather changes every WEATHER_CHANGE_INTERVAL ticks, with transition
-- probabilities weighted by season. Rain boosts crops but hinders foraging.
-- Storms damage structures and stress the community. Fog reduces awareness
-- and spreads disease. Drought withers crops and bushes. Clear skies calm.
Config.WEATHER_TYPES = { "clear", "rain", "storm", "fog", "drought" }
Config.WEATHER_CHANGE_INTERVAL = 150   -- ticks between weather transitions
Config.WEATHER_START = "clear"        -- initial weather state
-- Seasonal weather weights: { clear, rain, storm, fog, drought }
Config.WEATHER_WEIGHTS = {
	Spring = { 3, 7, 1, 1, 1 },
	Summer = { 5, 4, 1, 1, 2 },
	Autumn = { 3, 6, 2, 1, 1 },
	Winter = { 4, 1, 2, 1, 1 },
}
-- Rain effects
Config.WEATHER_RAIN_FARM_BOOST = 1.5  -- multiplier to crop growth in rain
Config.WEATHER_RAIN_FORAGE_PENALTY = 0.7 -- multiplier to foraging yield in rain
Config.WEATHER_RAIN_WARMTH_MULT = 1.2 -- warmth drain multiplier in rain
-- Storm effects
Config.WEATHER_STORM_DAMAGE_CHANCE = 0.15 -- chance per storm tick to damage a structure
Config.WEATHER_STORM_STRESS = 3      -- stress added per tick during storm
Config.WEATHER_STORM_FORAGE_PENALTY = 0.4 -- foraging yield multiplier in storm
Config.WEATHER_STORM_WARMTH_MULT = 1.5 -- warmth drain multiplier in storm
-- Fog effects
Config.WEATHER_FOG_AWARENESS_RANGE = 0.5 -- multiplier to NPC awareness range in fog
Config.WEATHER_FOG_DISEASE_BOOST = 2  -- multiplier to disease spread chance in fog
-- Drought effects
Config.WEATHER_DROUGHT_FARM_MULT = 0.3 -- crop growth multiplier in drought
Config.WEATHER_DROUGHT_BUSH_REGROW = 0.3 -- bush regrow multiplier in drought
Config.WEATHER_DROUGHT_FORAGE_PENALTY = 0.5 -- foraging yield multiplier in drought
-- Clear effects
Config.WEATHER_CLEAR_ALIGNMENT = 0.1 -- alignment gain per tick in clear weather

-- --- 11.1: Day/Night Cycle & Weather Visuals ---
-- The world now has a visible sun wheel: lighting eases through dawn, noon,
-- dusk, and night over DAYNIGHT_CYCLE_DAYS in-game days. Alignment still
-- shades the light (a Druj world lingers toward dusk), and weather is now
-- VISIBLE: rain and snow particle fields, dense fog, storm dimming, and
-- lightning flashes. Winter rain falls as snow.
Config.DAYNIGHT_ENABLED = true
-- Calendar/daylight constants are defined together above.
Config.DAYNIGHT_CYCLE_DAYS = 225 -- legacy compatibility; visual clock uses seconds
-- Start phase defined with calendar above.
Config.DAYNIGHT_ALIGN_INFLUENCE = 0  -- how strongly alignment shifts the sun clock
Config.WEATHER_VISUAL_RANGE = 600      -- Phase 12: weather covers the whole settled core (matches WORLD_RANGE)
Config.WEATHER_FIELD_HEIGHT = 80       -- studs above ground for the particle field
Config.WEATHER_RAIN_RATE = 640         -- rain particles per second (Phase 12: scaled for the 1000-stud field)
Config.WEATHER_STORM_RATE = 1000        -- storm particles per second (Phase 12: scaled for the 1000-stud field)
Config.WEATHER_SNOW_RATE = 45          -- snow particles per second
Config.WEATHER_FOG_END = 240           -- visibility distance in fog (studs)
Config.WEATHER_STORM_FOG_END = 400     -- visibility distance in storms
Config.WEATHER_STORM_DIM = 0.55        -- brightness multiplier during storms
Config.WEATHER_RAIN_DIM = 0.8          -- brightness multiplier during rain
Config.WEATHER_LIGHTNING_CHANCE = 0.05 -- chance per tick of a lightning flash in storms
Config.WEATHER_LIGHTNING_BRIGHT = 6    -- brightness spike during a lightning flash

-- F2 Block 1: Observer-friendly nights. The visual night floor is how much
-- light survives after sundown (0.3 = old near-pitch-dark, 1 = no night).
-- Nights stay recognizably dark but the world remains observable for the
-- creator. Gameplay darkness (torch usefulness, night warmth loss, underground
-- darkness) is computed from the day phase and light sources separately and
-- is NOT affected by this visual-only floor.
Config.DAYNIGHT_NIGHT_FLOOR = 0.55

-- ================= PHASE 9: KNOWLEDGE & INNOVATION =================
-- The settlement accumulates Knowledge Points (KP) through teaching, high-skill
-- work, and rituals. KP unlocks Innovations — permanent upgrades that improve
-- farming, tools, medicine, structures, and culture. This gives the community
-- a collective progression beyond individual skills.
Config.KP_TEACH_GAIN = 2          -- KP gained per teaching action
Config.KP_SKILL_THRESHOLD = 12    -- skill level for NPC to passively contribute KP
Config.KP_PASSIVE_GAIN = 0.1      -- KP per tick per high-skill NPC
Config.KP_RITUAL_GAIN = 5         -- KP gained per ritual performed
Config.KP_CLEAR_BONUS = 0.05      -- extra KP per tick in clear weather

-- Community innovation: when KP accumulates, the people themselves discover
-- available innovations (autonomous civilization progression, not player-only).
Config.AUTO_UNLOCK_INNOVATIONS = true
Config.AUTO_UNLOCK_INTERVAL = 40   -- ticks between community discovery checks
Config.ALIGNMENT_GAIN_INNOVATION = 2  -- alignment gain for the discovering NPC
-- Innovations: each requires KP and optional prerequisites
-- Effects are applied as multipliers or flat bonuses to existing systems
Config.INNOVATIONS = {
	{
		id = "fire_making",
		name = "Fire Making",
		cost = 15,
		desc = "Controlled fire reduces warmth drain and extends survival",
		prereq = {},
		effect = { warmthDrainMult = 0.7 },
	},
	{
		id = "stone_tools",
		name = "Stone Tools",
		cost = 10,
		desc = "Sharper tools improve woodcutting and mining yield",
		prereq = {},
		effect = { forageMult = 1.2, chopMult = 1.2, mineMult = 1.2 },
	},
	{
		id = "irrigation",
		name = "Irrigation",
		cost = 20,
		desc = "Water channels boost farm growth and resist drought",
		prereq = {},
		effect = { farmMult = 1.3, droughtFarmMult = 0.6 },
	},
	{
		id = "medicine",
		name = "Medicine",
		cost = 30,
		desc = "Herbal remedies reduce disease duration and spread",
		prereq = {},
		effect = { diseaseDurationMult = 0.6, diseaseSpreadMult = 0.5 },
	},
	{
		id = "masonry",
		name = "Masonry",
		cost = 25,
		desc = "Stone construction resists storm damage",
		prereq = { "stone_tools" },
		effect = { stormDamageMult = 0.3 },
	},
	{
		id = "writing",
		name = "Writing",
		cost = 40,
		desc = "Recorded knowledge accelerates all KP gains",
		prereq = {},
		effect = { kpMult = 1.5, teachAmount = 1 },
	},
	{
		id = "calendar",
		name = "Calendar",
		cost = 35,
		desc = "Weather prediction extends the cycle between storms",
		prereq = { "writing" },
		effect = { weatherIntervalMult = 1.5 },
	},
	{
		id = "metallurgy",
		name = "Metallurgy",
		cost = 50,
		desc = "Metal tools and goods boost trade value",
		prereq = { "masonry" },
		effect = { tradeMult = 1.5, forageMult = 1.1, chopMult = 1.1, mineMult = 1.1 },
	},
	{
		id = "philosophy",
		name = "Philosophy",
		cost = 60,
		desc = "Wisdom traditions boost alignment and reduce stress",
		prereq = { "writing" },
		effect = { alignMult = 1.2, stressReduce = 1 },
	},
}

-- ================= NPC COMMUNICATION SYSTEM =================
-- HeelKawnians talk to each other. Communication is the social fabric —
-- sharing knowledge, warning of danger, building bonds through words.
-- Different conversation types emerge from context:
--   greeting  - casual acknowledgment, small bond boost
--   info     - sharing resource locations or knowledge
--   warning  - alerting others to danger (crime, disease, blight)
--   request  - asking for help (food, tools, resources)
--   story    - elders telling tales, passing wisdom to children
--   gossip   - sharing news about third parties (affects trust networks)
Config.NPC_CHAT_RANGE = 15  -- studs within which NPCs can chat
Config.NPC_CHAT_INTERVAL = 20  -- ticks between NPC chat attempts
Config.NPC_CHAT_BOND_GAIN = 0.3  -- bond gained per conversation
Config.NPC_CHAT_TRUST_GAIN = 0.5  -- trust gained per meaningful conversation
Config.NPC_CHAT_INFO_TRUST_GAIN = 1.5  -- trust gained when sharing useful info
Config.NPC_CHAT_WARNING_TRUST_GAIN = 2.0  -- trust gained when warning of danger
Config.NPC_CHAT_STORY_SKILL_GAIN = 0.5  -- skill gained when elder tells a story
Config.NPC_CHAT_GOSSIP_TRUST_EFFECT = 1.0  -- trust change when gossiping about someone
Config.NPC_CHAT_BUBBLE_DURATION = 4  -- seconds chat bubble stays visible

-- Truman-esque living world: movement, roaming, helping, contextual chat
Config.NPC_WALK_SPEED = 12   -- normal walking pace
Config.NPC_RUN_SPEED = 24    -- running when urgent (starving, helping, building)
Config.NPC_ROAM_RANGE = 80   -- how far idle NPCs wander from their current position
Config.NPC_ROAM_CHANCE = 0.35 -- chance to pick roaming when no other task
Config.NPC_EXPLORE_RANGE = 120  -- how far bold NPCs may explore from settlement

-- Phase 15: Autonomous NPC Behavior — HeelKawnians are free agents who roam
-- the world and decide for themselves when to work, plant, build, or explore.
-- Each NPC has a personality (industriousness, curiosity, community, ambition)
-- that weights their desires. The pickTask function builds a weighted list of
-- possible actions and rolls a decision, so behavior emerges organically rather
-- than following a rigid priority script.
Config.NPC_AUTONOMY = true
Config.NPC_EXPLORE_RANGE = 120  -- how far autonomous NPCs may roam from settlement center
Config.NPC_PERSONALITY_DECAY = 0.02 -- how fast personality drifts back toward neutral

-- Phase 15: Building Functionality — each structure type has a tangible
-- gameplay effect on the settlement, not just a visual presence.
Config.BUILDING_EFFECTS = {
	Shelter    = { housing = 4 },                    -- people housed per Shelter
	Storage    = { stockpileCap = 50 },              -- extra stockpile capacity
	Hearth     = { warmthRange = 20 },               -- warmth radius
	Farm       = { farmPlots = 4 },                  -- number of farm plots
	Well       = { irrigationRange = 30, irrigationBoost = 0.3 }, -- boosts nearby farm growth
	Workshop   = { craftBonus = 0.5 },               -- crafting speed/quality bonus
	Shrine     = { ritualRange = 15 },                -- ritual access range
	Watchtower = { guardRange = 40, guardBonus = 0.2 }, -- guard detection range
	Market     = { tradeRange = 20 },                -- trade access range
}
Config.STOCKPILE_BASE_CAP = 60   -- base stockpile capacity without Storage buildings
Config.STOCKPILE_CAP_PER_STORAGE = 50  -- extra capacity per Storage building
Config.NPC_HELP_RANGE = 35   -- detection range for NPCs in need
Config.NPC_HELP_CHANCE = 0.5  -- chance to go help someone in need
Config.NPC_CHAT_CHANCE = 0 -- disable scripted ambient remarks; actual reciprocal conversations remain enabled
Config.NPC_CHAT_REPLY_DELAY = 2.0 -- seconds before a nearby NPC replies
Config.NPC_CHAT_MAX_CONVERSATIONS = 3 -- max simultaneous conversations per chat cycle

-- NPC personality traits: each HeelKawnian has a unique personality that
-- shapes their dialogue, decisions, and social behavior. This ensures no
-- two NPCs behave identically — and no two playthroughs are the same.
Config.NPC_PERSONALITIES = {
	"Thoughtful", "Brave", "Cautious", "Cheerful", "Stoic",
	"Curious", "Loyal", "Ambitious", "Gentle", "Cunning",
	"Devout", "Practical", "Dreamer", "Guardian", "Wanderer",
}

-- ================= PLAYER-TO-NPC CHAT SYSTEM =================
-- Players can type messages to nearby NPCs. The content of the message
-- affects trust — kind words build trust, threats destroy it, promises
-- create expectations that must be kept. NPCs respond with generated
-- dialogue based on their personality, trust level, and relationship.
Config.PLAYER_CHAT_RANGE = 25  -- studs within which player can chat with NPCs
Config.PLAYER_CHAT_COOLDOWN = 5  -- ticks between player chat messages
Config.PLAYER_CHAT_TRUST_GAIN = 2  -- trust gained by kind/greeting messages
Config.PLAYER_CHAT_TRUST_LOSS = 3  -- trust lost by hostile messages
Config.PLAYER_CHAT_PROMISE_TRUST_GAIN = 5  -- trust gained when making a promise
Config.PLAYER_CHAT_PROMISE_BREAK_LOSS = 10  -- trust lost when breaking a promise
Config.PLAYER_CHAT_GOSSIP_TRUST_LOSS = 4  -- trust lost when badmouthing someone

-- Keywords that the chat parser recognizes (case-insensitive)
Config.CHAT_KEYWORDS = {
	greeting = { "hello", "hi", "hey", "greetings", "good day", "peace" },
	kind = { "thank", "help", "good", "friend", "trust", "share", "kind", "wise", "brave", "gift" },
	hostile = { "fool", "stupid", "hate", "enemy", "threat", "die", "kill", "curse", "worthless", "lazy" },
	promise = { "promise", "swear", "oath", "pledge", "vow", "will", "shall" },
	question = { "what", "where", "who", "how", "why", "when", "tell" },
	gossip = { "heard", "said", "rumor", "gossip", "told me", "according" },
}

-- ================= DYNAMIC EVENTS SYSTEM =================
-- Random world events that make each playthrough unique. Events emerge
-- from the world state — they are not scripted. A thriving Asha community
-- attracts migrants and festivals; a Druj-blighted settlement faces raids
-- and plagues. Events create narrative beats stored in WorldMemory.
Config.EVENT_CHECK_INTERVAL = 200  -- ticks between event checks
Config.EVENT_CHANCE = 0.15  -- base chance per check
Config.EVENT_MIN_POPULATION = 5  -- minimum population for events

-- Event types and their alignment requirements
Config.EVENTS = {
	{ name = "migrants", minAsha = -20, weight = 3, minPop = 5, maxPop = 50,
	  desc = "Wanderers arrive seeking shelter" },
	{ name = "festival", minAsha = 20, weight = 2, minPop = 8,
	  desc = "The community celebrates with a festival" },
	{ name = "blight", minAsha = -100, maxAsha = -10, weight = 2, minPop = 5,
	  desc = "A mysterious blight spreads through the land" },
	{ name = "discovery", minAsha = 0, weight = 2, minPop = 5,
	  desc = "A rich resource vein is discovered nearby" },
	{ name = "drought", minAsha = -50, maxAsha = 10, weight = 1, minPop = 5,
	  desc = "A drought strikes the land, withering bushes" },
	{ name = "inspiration", minAsha = 10, weight = 2, minPop = 5,
	  desc = "A wave of creative inspiration sweeps the settlement" },
	{ name = "wanderer", minAsha = -100, weight = 3, minPop = 3,
	  desc = "A mysterious wanderer passes through, sharing tales" },
	{ name = "harvest", minAsha = -20, weight = 2, minPop = 5,
	  desc = "An exceptional harvest blesses the settlement" },
}

-- Event effects
Config.EVENT_MIGRANT_COUNT = 2  -- NPCs added per migrant event
Config.EVENT_FESTIVAL_BOND_BOOST = 5  -- bond boost between all nearby pairs
Config.EVENT_FESTIVAL_ALIGNMENT_BOOST = 3  -- alignment boost for all
Config.EVENT_BLIGHT_BUSH_REDUCTION = 20  -- bushes affected by blight
Config.EVENT_DISCOVERY_RESOURCE_AMOUNT = 15  -- resources added by discovery
Config.EVENT_DROUGHT_BUSH_REDUCTION = 30  -- bushes affected by drought
Config.EVENT_INSPIRATION_SKILL_BOOST = 5  -- skill points gained by all
Config.EVENT_WANDERER_STORY_COUNT = 3  -- stories shared by wanderer
Config.EVENT_HARVEST_FOOD_AMOUNT = 20  -- food added to stockpile by harvest

-- ================= PHASE 9: QUEST SYSTEM =================
-- Dynamic theme-based quests emerge from world state. Quests are NOT scripted —
-- they are generated from the current dominant theme (survival, growth, conflict,
-- harmony, discovery) and completed by natural world changes.
Config.QUEST_CHECK_INTERVAL = 500  -- ticks between quest generation checks
Config.QUEST_MAX_ACTIVE = 3        -- max concurrent active quests
Config.QUEST_CHANCE = 0.25         -- chance to generate a quest when checked
Config.QUEST_EXPIRY_TICKS = 1000  -- ticks before an uncompleted quest expires

-- Quest themes and their detection thresholds
Config.QUEST_THEMES = {
	survival = { weight = 3, minPop = 3 },   -- triggered by low average hunger
	growth = { weight = 2, minPop = 5 },     -- triggered by high population
	conflict = { weight = 2, minPop = 3 },   -- triggered by low communityAsha
	harmony = { weight = 2, minPop = 5 },    -- triggered by high communityAsha
	discovery = { weight = 1, minPop = 5 },  -- baseline theme, always available
}

-- Theme detection thresholds
Config.THEME_SURVIVAL_HUNGER = 0.3   -- avg hunger below this = survival theme
Config.THEME_GROWTH_POP = 12        -- population above this = growth theme
Config.THEME_CONFLICT_ASHA = -20    -- communityAsha below this = conflict theme
Config.THEME_HARMONY_ASHA = 30       -- communityAsha above this = harmony theme

-- Quest templates per theme
Config.QUEST_TEMPLATES = {
	survival = {
		{ text = "Gather food for the starving community", metric = "food", target = 15 },
		{ text = "Stockpile wood before winter comes", metric = "wood", target = 10 },
		{ text = "Forage berries to feed the hungry", metric = "food", target = 10 },
	},
	growth = {
		{ text = "Welcome new members to strengthen the community", metric = "population", target = 2 },
		{ text = "Establish a new clan to organize the growing population", metric = "clans", target = 1 },
		{ text = "Train the next generation in essential skills", metric = "skills", target = 10 },
	},
	conflict = {
		{ text = "Restore the community's alignment through generosity", metric = "alignment", target = 15 },
		{ text = "Mend bonds between feuding neighbors", metric = "bonds", target = 10 },
		{ text = "Resolve the debts that divide families", metric = "debts", target = 1 },
	},
	harmony = {
		{ text = "Organize a festival to celebrate prosperity", metric = "festival", target = 1 },
		{ text = "Mentor a young HeelKawnian in the ways of Asha", metric = "teaching", target = 3 },
		{ text = "Build a monument to honor the community's achievements", metric = "build", target = 1 },
	},
	discovery = {
		{ text = "Explore the surrounding lands for new resources", metric = "discovery", target = 1 },
		{ text = "Develop a new tool to improve daily life", metric = "innovation", target = 1 },
		{ text = "Seek out a wandering sage for wisdom", metric = "wanderer", target = 1 },
	},
}

-- ================= PHASE 9: CONSEQUENCE SYSTEM =================
-- Long-term consequence chains track how events ripple through the world.
-- Each chain has stages that manifest over time based on world state changes.
Config.CONSEQUENCE_CHECK_INTERVAL = 100   -- ticks between consequence evaluations
Config.CONSEQUENCE_MAX_CHAINS = 30       -- max tracked consequence chains
Config.CONSEQUENCE_DECAY_TICKS = 2000    -- ticks before a resolved chain is removed

-- Consequence chain templates: event -> expected downstream effects
Config.CONSEQUENCE_CHAINS = {
	blight = {
		{ stage = "food_shortage", check = function(s) return s.stockpileFood < 5 end, desc = "Food supplies dwindle after the blight" },
		{ stage = "starvation", check = function(s) return s.starvingCount > 0 end, desc = "People go hungry in the wake of the blight" },
		{ stage = "population_decline", check = function(s) return s.population < s.initialPop end, desc = "The community shrinks as the blight takes its toll" },
	},
	festival = {
		{ stage = "bond_increase", check = function(s) return s.avgBond > s.initialBond + 3 end, desc = "Bonds strengthen after the festival" },
		{ stage = "new_partnership", check = function(s) return s.partnershipCount > s.initialPartnerships end, desc = "A new partnership forms in the festival's warmth" },
		{ stage = "new_birth", check = function(s) return s.birthCount > s.initialBirths end, desc = "New life comes to the community" },
	},
	drought = {
		{ stage = "foraging_difficulty", check = function(s) return s.bushYield < s.initialBushYield end, desc = "Foraging becomes harder after the drought" },
		{ stage = "stress_increase", check = function(s) return s.avgStress > s.initialStress + 5 end, desc = "Stress rises as resources remain scarce" },
	},
	discovery = {
		{ stage = "resource_surplus", check = function(s) return s.stockpileWood > s.initialWood + 10 end, desc = "The community prospers from the discovery" },
		{ stage = "new_construction", check = function(s) return s.stage > s.initialStage end, desc = "New structures rise with the surplus resources" },
	},
	migrants = {
		{ stage = "population_growth", check = function(s) return s.population > s.initialPop end, desc = "The community grows with new arrivals" },
		{ stage = "resource_strain", check = function(s) return s.stockpileFood < s.initialFood end, desc = "Resources strain under the larger population" },
	},
	harvest = {
		{ stage = "food_abundance", check = function(s) return s.stockpileFood > s.initialFood + 15 end, desc = "Food overflows from the exceptional harvest" },
		{ stage = "population_growth", check = function(s) return s.population > s.initialPop end, desc = "The community grows well-fed" },
	},
	inspiration = {
		{ stage = "skill_advancement", check = function(s) return s.avgSkill > s.initialSkill + 2 end, desc = "Skills advance rapidly with inspiration" },
		{ stage = "innovation", check = function(s) return s.innovationCount > s.initialInnovations end, desc = "A breakthrough emerges from inspired minds" },
	},
}

-- Birth control
Config.BIRTH_COOLDOWN_TICKS = 400  -- ticks between births per person (~40 in-game days)
Config.BIRTH_BASE_CHANCE = 0.001   -- base birth chance per tick per partnered adult

-- Disease system: random outbreaks add pressure and narrative
Config.DISEASE_CHANCE = 0.0003     -- per-tick chance of a new disease outbreak
Config.DISEASE_DURATION_TICKS = 30 -- how long a disease lasts per person
Config.DISEASE_DAMAGE = 0.01      -- health lost per tick while sick
Config.DISEASE_SPREAD_RANGE = 15  -- studs within which disease spreads
Config.DISEASE_SPREAD_CHANCE = 0.02 -- per-tick chance to spread to nearby person

-- Legendary status: exceptional individuals are remembered
Config.LEGEND_SKILL_THRESHOLD = 100  -- total skill points to become a legend
Config.LEGEND_ALIGNMENT_THRESHOLD = 50  -- alignment to become a legend (Asha or Druj)

-- Elder teaching: elders pass knowledge to nearby children
Config.ELDER_TEACH_RANGE = 25  -- studs within which elders teach children
Config.ELDER_TEACH_AMOUNT = 1  -- skill points gained per teaching tick

-- Player mode
Config.PLAYER_NEED_TICK = 0.4      -- needs drain interval for player (same as NPC tick)
Config.PLAYER_RESPAWN_DELAY = 5    -- seconds before respawn after death

-- World persistence (DataStores)
Config.SAVE_KEY = "HeelKawnWorld"   -- primary DataStore key
Config.HK304_TUTOR = false
Config.LOCAL_WORLD_MENU = false
Config.LOCAL_CHECKPOINT_TOKEN = nil -- generated only for isolated HK280 developer qualification
Config.STUDIO_SAVE_TEST_NAMESPACE = nil -- optional unique name for isolated native Studio save/reload; never production
Config.RESIDENT_PREVIEW = false -- opt-in isolated Studio ONLY; no legacy or published migration
Config.RESIDENT_RESTORE_FIXTURE = false -- explicit trusted ServerStorage fixture, not DataStore
Config.IDENTITY_EPHEMERAL_STUDIO = true -- allow offline Studio only when store unavailable, not on failed reads
Config.SAVE_BACKUP_KEY = "HeelKawnWorld_Backup"  -- backup key for corruption recovery
Config.AUTOSAVE_INTERVAL = 120     -- seconds between auto-saves
Config.SAVE_SCHEMA_VERSION = 1     -- schema version for save data migrations

-- --- 11.4: Game Modes ---
-- World-level difficulty presets, settable by the server owner via the Observer
-- menu (or Studio). The active mode scales needs drain, disease pressure, raid
-- frequency, resource regrowth, and birth rate. The choice persists in saves.
Config.GAME_MODES = {
	settlement = {
		name = "Settlement",
		desc = "Balanced survival — the standard HeelKawn experience.",
		needsDrain = 1.0,  -- hunger/energy drain multiplier
		disease = 1.0,     -- outbreak + spread chance multiplier
		raid = 1.0,        -- raid chance multiplier
		regrowth = 1.0,    -- resource regrowth multiplier
		birth = 1.0,       -- birth chance multiplier
	},
	harmony = {
		name = "Harmony",
		desc = "A gentle world — slower needs, less disease and conflict, generous land.",
		needsDrain = 0.6,
		disease = 0.5,
		raid = 0.5,
		regrowth = 1.5,
		birth = 1.25,
	},
	trial = {
		name = "Trial",
		desc = "A harsh world — fast needs, frequent disease and raids, stubborn land.",
		needsDrain = 1.6,
		disease = 2.0,
		raid = 2.0,
		regrowth = 0.6,
		birth = 0.75,
	},
}
Config.GAME_MODE_DEFAULT = "settlement"

-- AC1: native collision experiment is deliberately separate from productive movement.
Config.NPC_CONSTRUCTION_COLLISION = true -- 034: native collision must enforce structural boundaries
Config.ADAPTIVE_INTERACTION_PREVIEW = false
Config.ADAPTIVE_CREATION = true
-- Acute clock, not calendar days. Temporary susceptibility reduction after recovery.
Config.DISEASE_RESISTANCE_TICKS = 120

-- =====================================================================
-- ENTITY DUPLICATION FRAMEWORK
-- Server-authoritative duplication of character models into autonomous
-- duplicates with independent behavior, unique identity, and a
-- configurable lifespan. Extensible via archetypes for future systems
-- (magical clones, summons, familiars, undead, etc.).
-- =====================================================================
Config.DUPLICATION = {
	-- Default lifespan in seconds (nil/0 = permanent).
	DEFAULT_LIFESPAN = 300,
	-- Upper bound for any requested/overridden lifespan.
	MAX_LIFESPAN = 3600,
	-- Max concurrent active duplicates per player (Studio test cap).
	MAX_PER_PLAYER = 3,
	-- Max concurrent active duplicates across all players.
	MAX_GLOBAL = 24,
	-- Wander radius (studs) around the duplicate's spawn anchor.
	WANDER_RADIUS = 24,
	-- Seconds of dwell time between wander retargets.
	WANDER_INTERVAL = { MIN = 4, MAX = 10 },
	-- Duplicate movement speed.
	WALK_SPEED = 16,
	-- Seconds a dead duplicate lingers before cleanup.
	CORPSE_LINGER = 5,
	-- Seconds of fade-out when a duplicate expires or is recalled.
	FADE_TIME = 1,
	-- Name prefix applied to duplicates.
	NAME_PREFIX = "Duplicate of ",
	-- Lateral offset (studs) from the source model's pivot at spawn.
	SPAWN_OFFSET = 4,
	-- Command system: following distance kept from the creator.
	FOLLOW_DISTANCE = 6,
	-- Creator must move this many studs before a follow path recompute.
	FOLLOW_REPATH_THRESHOLD = 4,
	-- Minimum seconds between follow path recomputes.
	FOLLOW_REPATH_INTERVAL = 1.5,
	-- Arrival radius for MoveToLocation targets.
	ARRIVE_RADIUS = 4,
}

-- =====================================================================
-- ENTITY COMBAT FRAMEWORK
-- Server-authoritative combat intelligence for duplicated entities.
-- Stances (passive / defensive / aggressive), target acquisition from
-- explicit hostility marks only, melee profiles with windup/strike/
-- recovery phases, and relationship resolution that never attacks the
-- creator, allied duplicates or neutral HeelKawnians by default.
-- =====================================================================
Config.COMBAT = {
	-- Default stance for new duplicates (passive | defensive | aggressive).
	DEFAULT_MODE = "defensive",
	-- Radius (studs) in which hostile targets can be acquired.
	DETECTION_RADIUS = 40,
	-- Beyond this distance from the duplicate, a pursued target is lost.
	PURSUIT_RADIUS = 90,
	-- Seconds between aggressive-mode target acquisition scans.
	REACQUIRE_INTERVAL = 1,
	-- Seconds an explicit hostility mark lasts before decaying.
	HOSTILITY_TTL = 60,
	-- Melee profile defaults (archetypes may override per-field via
	-- archetype.combat = { range = ..., damage = ..., ... }).
	MELEE = {
		-- Attack range (studs) at which the windup phase may begin.
		RANGE = 5,
		-- Damage applied by a single validated strike.
		BASE_DAMAGE = 15,
		-- Minimum seconds between attacks (applied before windup starts).
		COOLDOWN = 1.5,
		-- Telegraph duration before the strike lands.
		WINDUP = 0.5,
		-- Recovery duration after a strike before pursuit resumes.
		RECOVERY = 0.6,
		-- Movement speed while engaged in combat.
		WALK_SPEED = 18,
		-- When true, strikes require an unobstructed ray between attacker
		-- and target (server raycast validation).
		REQUIRE_LINE_OF_SIGHT = false,
	},
	-- Range slack multiplier when the strike lands (the target may step
	-- during windup; the server revalidates distance before damage).
	STRIKE_RANGE_SLACK = 1.4,
	-- Procedural telegraph / strike visuals (temporary indication until a
	-- proper attack animation asset is introduced).
	TELEGRAPH_COLOR = Color3.fromRGB(255, 170, 60),
	STRIKE_COLOR = Color3.fromRGB(255, 60, 60),
	STRIKE_FLASH_TIME = 0.15,
	-- Attack-position allocation: engaged attackers pursue a ring position
	-- at this multiple of attack range around the target (golden-angle
	-- spread), so multiple owned entities surround a target instead of
	-- congesting on the same spot.
	ATTACK_RING_FACTOR = 0.75,
	-- Studio-only hostile training dummies (Phase 002B test entities).
	TRAINING = {
		-- Starting / max health of a training dummy.
		HEALTH = 100,
		-- Maximum simultaneous dummies (oldest is recycled beyond this).
		MAX = 8,
		-- Hard lifetime (seconds) so Studio tests never accumulate stale
		-- dummies.
		LIFESPAN = 300,
	},
}
return Config
