-- =====================================================================
-- HeelKawn ConstructionMind — functional goals + bounded planning (C2)
-- =====================================================================
-- The reasoning layer between autonomous inhabitants and the component
-- Construction API. Inhabitants do NOT follow build scripts and no
-- blueprint exists here. A person holds a FUNCTIONAL GOAL — usable
-- shelter — evaluates regions of the real world against it, and plans
-- their next single component by comparing the marginal functional
-- gain of every legal, affordable placement their known components
-- allow. Different terrain, stockpiles, households and personalities
-- therefore arrive at different buildings.
--
-- DESIGN RULES:
--   * Pure reasoning: no resources owned, no Construction state
--     mutated. Reads component queries + terrain; returns plans the
--     host executes through the Construction API.
--   * Bounded: site search, candidate generation and scoring are all
--     capped by Config tunables, so one planning pass is affordable.
--   * Deterministic: the same world + the same person plans the same
--     way. A per-person seed rotates enumeration order so two people
--     in identical circumstances may still start at different corners
--     — seeded variation, not randomness-as-intelligence.
--   * Ground reachability is the support model of the underlying API.
--     It is deliberately simple; material strength, weight, load and
--     span calculations can extend the evaluation later.
-- =====================================================================

local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ServerStorage.HeelKawn.Config)
local Construction = require(ServerStorage.HeelKawn.Construction)

local ConstructionMind = {}

-- ---- Tunables (Config with fallbacks) ----
local GRID = Config.SHELTER_PLAN_GRID or 2
local SITE_RADIUS = math.max(48,Config.SHELTER_SITE_SEARCH_RADIUS or 26)
local SITE_MAX = math.max(16,Config.SHELTER_SITE_MAX_CANDIDATES or 12)
local PLAN_MAX = Config.SHELTER_PLAN_MAX_CANDIDATES or 64
local FLATNESS = Config.SHELTER_GROUND_FLATNESS or 1.5
local COVER_MIN_HEIGHT = Config.SHELTER_COVER_MIN_HEIGHT or 5.25
local W_COV = Config.SHELTER_WEIGHT_COVERAGE or 0.4
local W_FLOOR = Config.SHELTER_WEIGHT_FLOOR or 0.2
local W_WALL = Config.SHELTER_WEIGHT_WALLS or 0.2
local W_AREA = Config.SHELTER_WEIGHT_AREA or 0.2
local ENCLOSED_PENALTY = Config.SHELTER_FULLY_ENCLOSED_PENALTY or 0.5
local FOOTPRINTS = Config.SHELTER_FOOTPRINTS or { { 2, 2 }, { 3, 2 }, { 4, 3 } }
local PROGRESS_PER_TICK = Config.CONSTRUCT_PROGRESS_PER_TICK or 0.25

-- ---- Terrain ----

local groundParams = nil
local function groundHeightAt(x, z)
	if not groundParams then
		groundParams = RaycastParams.new()
		groundParams.FilterType = Enum.RaycastFilterType.Include
		groundParams:AddToFilter(Workspace.Terrain)
	end
	local result = Workspace:Raycast(Vector3.new(x, 500, z), Vector3.new(0, -1000, 0), groundParams)
	if result and result.Material ~= Enum.Material.Water then return result.Position.Y end
	return nil
end

-- ---- Deterministic seed ----

-- Stable string hash. Used only to rotate enumeration order (where to
-- START looking), never to roll dice on outcomes.
local function seedOf(name)
	local h = 0
	for i = 1, #name do
		h = (h * 31 + string.byte(name, i)) % 1000000007
	end
	return h
end

local function rotate(list, seed)
	local n = #list
	if n <= 1 then return list end
	local r = seed % n
	if r == 0 then return list end
	local out = {}
	for i = 1, n do out[i] = list[((i + r - 1) % n) + 1] end
	return out
end

-- ---- Component geometry (works on live records and synthetic plans) ----

-- Horizontal AABB + vertical span of a record, accounting rotation.
local boxCache=setmetatable({},{__mode="k"})
local function boxOf(record)
 local cached=boxCache[record]; if cached and cached.pos==record.position and cached.rot==record.rotationY and cached.kind==record.type then return cached.box end
	local def = Construction.getComponentType(record.type)
	if not def then return nil end
	local sx, sz = def.size.X, def.size.Z
	local rot = (record.rotationY or 0) % 360
	if rot == 90 or rot == 270 then sx, sz = sz, sx end
	local p = record.position
	local result = {
		minX = p.X - sx / 2, maxX = p.X + sx / 2,
		minY = p.Y - def.size.Y / 2, maxY = p.Y + def.size.Y / 2,
		minZ = p.Z - sz / 2, maxZ = p.Z + sz / 2,
		def = def,
	}
 boxCache[record]={pos=record.position,rot=record.rotationY,kind=record.type,box=result}; return result
end

local function containsXZ(box, x, z)
	return box.minX <= x and x <= box.maxX and box.minZ <= z and z <= box.maxZ
end

-- Capability predicates derived from component definitions — NOT a
-- list of building parts. What counts as cover/floor/windbreak is a
-- property of each component's actual dimensions.
local function isCoverLike(def)
	return (def.label=="Roof Section" or def.label=="Square Roof" or def.label=="Wooden Floor" or (def.label=="Stone Foundation" or def.label=="Wooden Foundation")) and def.size.X * def.size.Z >= 8 and def.size.Y <= 1
end

local function isWalkable(def)
	return (def.label=="Wooden Floor" or (def.label=="Stone Foundation" or def.label=="Wooden Foundation")) and def.size.Y <= 1.5 and def.size.X * def.size.Z >= 2
end

local function isWallLike(def)
	return def.size.Y >= 3 or def.upperWall==true
end

-- Measure standing clearance from the highest completed near-ground floor.
local function usableFloorAt(comps, x, z, groundY)
	local top = groundY
	for _, rec in ipairs(comps) do
		local box = boxOf(rec)
		if box and (rec.progress or 1) >= 1 and isWalkable(box.def)
			and containsXZ(box, x, z) and box.maxY <= groundY + 1.75 then
			top = math.max(top, box.maxY)
		end
	end
	return top
end

local function usableCoverAt(comps, x, z, floorY, minHeight)
	for _, rec in ipairs(comps) do
		local box = boxOf(rec)
		if box and (rec.progress or 1) >= 1 and isCoverLike(box.def)
			and containsXZ(box, x, z) and box.minY >= floorY + (minHeight or COVER_MIN_HEIGHT) then
			return true
		end
	end
	return false
end

-- A post may be valuable before it holds a roof. Estimate only new local
-- support opportunities, separately from actual shelter score. This is a
-- bounded enabling heuristic, not a blueprint or a claimed finished roof.
local function enablingGain(region, comps, candidate)
	local box = boxOf(candidate)
	if not box or not box.def.supportsOthers or not (isWallLike(box.def) or candidate.type == "wooden_beam") then return 0 end
	local count = 0
	for _, cell in ipairs(region.cells) do
		local floorY = usableFloorAt(comps, cell.x, cell.z, region.groundY)
		if box.maxY >= floorY + COVER_MIN_HEIGHT and not usableCoverAt(comps, cell.x, cell.z, floorY) then
			local dx = math.max(box.minX - cell.x, 0, cell.x - box.maxX)
			local dz = math.max(box.minZ - cell.z, 0, cell.z - box.maxZ)
			if dx * dx + dz * dz <= (region.grid>=8 and region.grid*region.grid/2 or 4) then
				local alreadyPossible = false
				for _, rec in ipairs(comps) do
					local b = boxOf(rec)
					if b and (rec.progress or 1) >= 1 and b.def.supportsOthers
						and (isWallLike(b.def) or rec.type == "wooden_beam" or rec.type == "grand_beam") and b.maxY >= floorY + COVER_MIN_HEIGHT then
						local ox = math.max(b.minX - cell.x, 0, cell.x - b.maxX)
						local oz = math.max(b.minZ - cell.z, 0, cell.z - b.maxZ)
						if ox * ox + oz * oz <= (region.grid>=8 and region.grid*region.grid/2 or 4) then alreadyPossible = true break end
					end
				end
				if not alreadyPossible then count += 1 end
			end
		end
	end
	return 0.12 * count / math.max(1, #region.cells)
end

-- ---- Functional shelter evaluation ----

-- Evaluates a rectangular region of the world against the functional
-- properties of shelter: covered usable space, dry floor, weather
-- walls, accessibility (a way in), and area for the household.
-- `extra` is an optional list of synthetic records (a candidate plan)
-- evaluated as if complete — this is how gains are projected.
local function evaluateRegion(region, comps, extra)
	local cells = region.samples or region.cells
	local groundY = region.groundY
	local pool = comps
	if extra and #extra > 0 then
		pool = {}
		for _, c in ipairs(comps) do table.insert(pool, c) end
		for _, e in ipairs(extra) do table.insert(pool, e) end
	end

 -- Build completed geometric roles once per evaluation. Order remains the original pool order.
 local floors,covers,blockers,wallBoxes={},{},{},{}
 for _,rec in ipairs(pool) do
  local box=boxOf(rec)
  if box and (rec.progress or 1)>=1 then
   local walk=isWalkable(box.def); local cover=isCoverLike(box.def)
   if walk and box.maxY<=groundY+1.75 then floors[#floors+1]=box end
   if cover then covers[#covers+1]=box end
   if not walk and not cover then blockers[#blockers+1]=box end
   if isWallLike(box.def) and rec.type~="wooden_post" and rec.type~="grand_post" and rec.type~="tall_post" then wallBoxes[#wallBoxes+1]={box=box,kind=rec.type} end
  end
 end
 local tall=region.grid==16 or region.wallScale=="tall"
 local coverHeight=tall and 11.8 or COVER_MIN_HEIGHT
 local covered,floored,walkable=0,0,0
 for _,cell in ipairs(cells) do
  local x,z=cell.x,cell.z; local floorY=groundY; local isFl,isCov=false,false
  for _,box in ipairs(floors) do if containsXZ(box,x,z) then floorY=math.max(floorY,box.maxY); isFl=true end end
  for _,box in ipairs(covers) do if containsXZ(box,x,z) and box.minY>=floorY+coverHeight then isCov=true; break end end
  if isCov then covered+=1 end
  if isFl then floored+=1 end
  if isCov and isFl then
   local clear=true
   for _,box in ipairs(blockers) do if containsXZ(box,x,z) and box.minY<floorY+4 and box.maxY>floorY+0.15 then clear=false; break end end
   if clear then walkable+=1 end
  end
 end

	-- Perimeter segments: weather exposure and the way in
	local segments = region.segments
	local totalCredit, openSides, totalSegments, doorCount = 0, 0, 0, 0
	for _, side in ipairs(segments) do
		local credit, count, entrance = 0, 0, false
		for _, seg in ipairs(side) do
			count += 1
			for _, entry in ipairs(wallBoxes) do
    local box=entry.box
    if containsXZ(box,seg.x,seg.z)
					and box.maxY >= groundY + ((region.grid==16 or region.wallScale=="tall") and 11.8 or 1) and box.minY <= groundY + 4.5 then
					local spanX = math.min(box.maxX, region.x + region.hx) - math.max(box.minX, region.x - region.hx)
					local spanZ = math.min(box.maxZ, region.z + region.hz) - math.max(box.minZ, region.z - region.hz)
					local along = math.max(spanX, spanZ)
					credit += ((along >= 2.5) and 1 or 0.5)
                    if Construction.isDoor(entry.kind) then entrance=true; doorCount+=1 end
					break
				end
			end
		end
		side.credit = credit / math.max(1, count)
		totalCredit += credit
		totalSegments += count
		if credit < count or entrance then openSides += 1 end
	end

	local nCells = math.max(1, #cells)
	local nSegs = math.max(1, totalSegments)
	local coverage = covered / nCells
	local floorFrac = floored / nCells
	local wallFrac = math.min(1, totalCredit / nSegs)
	local areaRatio = math.min(1, (region.hx * region.hz * 4) / region.neededArea)

	local score = W_COV * coverage + W_FLOOR * floorFrac + W_WALL * wallFrac + W_AREA * areaRatio
	if openSides == 0 then
		-- Fully enclosed: no way in — the space is not usable shelter
		score = score * (1 - ENCLOSED_PENALTY)
	end
	return {
		score = score,
		coverage = coverage,
		floor = floorFrac,
		walls = wallFrac,
		openSides = openSides, doorCount=doorCount,
		areaRatio = areaRatio,
        walkArea = walkable / nCells * (region.hx*region.hz*4),
        targetWalkArea = ConstructionMind.targetWalkArea(region.neededArea),
        footprintArea = region.hx*region.hz*4, targetWalls=region.grid>=8 and 0.7 or 0.5,
	}
end

-- ---- Region construction ----

-- Builds the evaluable region record (cells + perimeter segments) for
-- a site. Returns nil when the ground is missing or not flat enough.
local function makeRegion(x, z, hx, hz, neededArea, grid, wallScale)
 local GRID=grid or 4
	local groundY = groundHeightAt(x, z)
	if not groundY or hx<4 or hz<4 then return nil end
	-- Flatness: sample center + corners
	local lo, hi = groundY, groundY
	local samples = { groundHeightAt(x - hx, z - hz), groundHeightAt(x + hx, z - hz),
		groundHeightAt(x - hx, z + hz), groundHeightAt(x + hx, z + hz) }
	for i=1,4 do
        local y=samples[i]
		if not y then return nil end
		if y < lo then lo = y end
		if y > hi then hi = y end
	end
	if hi - lo > FLATNESS then return nil end

	local cells = {}
	for dx = -hx+GRID/2, hx-GRID/2, GRID do
  for dz = -hz+GRID/2, hz-GRID/2, GRID do
   table.insert(cells, {x=x+dx,z=z+dz})
		end
	end

	-- Four sides, each split into GRID-length segments
	local samples2={}
 for _,cell in ipairs(cells) do for dx=-GRID/2+1,GRID/2-1,2 do for dz=-GRID/2+1,GRID/2-1,2 do table.insert(samples2,{x=cell.x+dx,z=cell.z+dz}) end end end
 local segments = {}
	local function side(px, pz, dx, dz)
		local list = {}
        local half=dx~=0 and hx or hz
		for offset=-half+GRID/2,half-GRID/2,GRID do
   table.insert(list,{x=px+dx*offset,z=pz+dz*offset})
		end
		return list
	end
	table.insert(segments, side(x, z + hz-0.25, 1, 0)) -- north
	table.insert(segments, side(x, z - hz+0.25, 1, 0)) -- south
	table.insert(segments, side(x + hx-0.25, z, 0, 1)) -- east
	table.insert(segments, side(x - hx+0.25, z, 0, 1)) -- west

	return {
		x = x, z = z, hx = hx, hz = hz, groundY = groundY,
		neededArea = neededArea, grid=GRID, wallScale=wallScale, cells = cells, samples=samples2, segments = segments,
	}
end

-- Adaptive Creation: local geometry is not a residence claim or a travel proof.
-- One set of spatial predicates can describe several uses; object access remains
-- conditional until the existing task executor actually reaches and uses it.
ConstructionMind.spatialTargets={
 refuge={overhead="required",enclosure=0,surface="solid_floor",minArea=32,threshold=true},
 workshop={overhead="required",enclosure=0,surface="solid_floor",minArea=24,threshold=true,anchors={"workbench"}},
 kitchen={overhead="required",enclosure=0,surface="solid_floor",minArea=24,threshold=true,anchors={"hearth"}},
}
function ConstructionMind.spatialEvidence(region,comps,extra,target)
 local pool={}; for _,c in ipairs(comps) do pool[#pool+1]=c end
 for _,c in ipairs(extra or {}) do pool[#pool+1]=c end
 local ev=evaluateRegion(region,comps,extra)
 local cells=region.samples or region.cells
 local clear,coveredClear,openClear=0,0,0
 for _,cell in ipairs(cells) do
  local y=usableFloorAt(pool,cell.x,cell.z,region.groundY)
  local floored=y>region.groundY+0.05
  local free=target.surface~="solid_floor" or floored
  if target.surface=="natural_ground" and floored then free=false end
  for _,r in ipairs(pool) do
   local b=boxOf(r)
   if b and r.progress>=1 and not isWalkable(b.def) and b.minY<y+4.5 and b.maxY>y+0.15 and
      cell.x+0.65>b.minX and cell.x-0.65<b.maxX and cell.z+0.65>b.minZ and cell.z-0.65<b.maxZ then free=false; break end
  end
  if free then
   clear=clear+1
   if usableCoverAt(pool,cell.x,cell.z,y,4.5) then coveredClear=coveredClear+1 else openClear=openClear+1 end
  end
 end
 local scale=region.hx*region.hz*4/math.max(1,#cells)
 local usable=(target.overhead=="required" and coveredClear or target.overhead=="forbidden" and openClear or clear)*scale
 local sides=0; for _,side in ipairs(region.segments) do if (side.credit or 0)>=0.75 then sides=sides+1 end end
 local anchors={}; for _,tag in ipairs(target.anchors or {}) do
  anchors[tag]=false
  for _,r in ipairs(pool) do if r.type==tag and r.progress>=1 and math.abs(r.position.X-region.x)<=region.hx and math.abs(r.position.Z-region.z)<=region.hz then anchors[tag]=true; break end end
 end
 local anchorsPresent=true; for _,ok in pairs(anchors) do if not ok then anchorsPresent=false end end
 return {area=usable,clearArea=clear*scale,coveredArea=coveredClear*scale,shieldedSides=sides,anchors=anchors,
  geometry=usable>=(target.minArea or 0) and sides>=(target.enclosure or 0) and anchorsPresent,
  threshold=target.threshold and "unverified" or "not_required",openSides=ev.openSides,
  note="Sampled geometry; reach, rights and actual use require separate evidence"}
end
-- Score full remaining bundles. Marginal utility and costs are never counted twice.
function ConstructionMind.bundleValue(gain,units,missing,travel,horizon,confidence)
 local total=math.max(0.1,units+missing*0.6+travel/40)
 return math.max(0,gain)*math.clamp(horizon,0.1,1)*math.clamp(confidence,0,1)/total
end
function ConstructionMind.chooseBundle(rows,committed,margin)
 local best,active
 for _,r in ipairs(rows) do
  if not best or r.score>best.score then best=r end
  if r.key==committed then active=r end
 end
 if active and best and best.key~=active.key and best.score<=active.score*(1+(margin or 0.15)) then return active end
 return best
end
-- Use the real component family and its dimensions. A bay is a candidate
-- arrangement, not a new recipe, required house stage, or material grant.
function ConstructionMind.planBay(region,comps,cell,canFinish,context)
 local g=region.grid; if g~=8 and g~=16 then return nil end
 local localRegion=makeRegion(cell.x,cell.z,g/2,g/2,g*g,g,region.wallScale)
 if not localRegion then return nil end
 local target=ConstructionMind.spatialTargets.refuge
 local before=ConstructionMind.spatialEvidence(localRegion,comps,nil,target)
 if before.geometry then return nil end
 local tall=g==8 and region.wallScale=="tall"
 local floorKind,postKind,roofKind=g==16 and "grand_floor" or "wide_floor",g==16 and "grand_post" or (tall and "tall_post" or "wooden_post"),g==16 and "grand_roof" or (tall and "tall_roof" or "wide_roof")
 local fdef,pdef,rdef=Construction.getComponentType(floorKind),Construction.getComponentType(postKind),Construction.getComponentType(roofKind)
 local base=region.neededArea>=384 and region.groundY or localRegion.groundY; localRegion.groundY=base; local steps={}; local cost={}
 local function append(kind,pos)
  steps[#steps+1]={type=kind,position=pos,rotationY=0}
  for k,n in pairs(Construction.getComponentType(kind).cost) do cost[k]=(cost[k] or 0)+n end
 end
 -- Refuse to speculate through an unfinished existing component. Its existing
 -- finish executor remains responsible for it, and the next plan sees reality.
 for _,r in ipairs(comps) do
  if r.progress<1 and math.abs(r.position.X-cell.x)<=g/2 and math.abs(r.position.Z-cell.z)<=g/2 then return nil end
 end
 local floorY=usableFloorAt(comps,cell.x,cell.z,base)
 if floorY<=base+0.05 then
  append(floorKind,Vector3.new(cell.x,base+fdef.size.Y/2,cell.z)); floorY=base+fdef.size.Y
 end
 local roofPos=Vector3.new(cell.x,floorY+pdef.size.Y+rdef.size.Y/2,cell.z)
 -- If existing completed geometry really supports the roof, no gratuitous posts.
 local roofOk=Construction.validatePlacement(roofKind,roofPos,0)
 local continuing=context.committed==string.format("%.2f:%.2f:%d",cell.x,cell.z,g)
 -- Once posts were chosen for a bay, don't abandon their support arrangement
 -- just because the engine would accept contact with the first post alone.
 if not roofOk or #steps>0 or continuing then
  local edge=g/2-pdef.size.X/2
  for _,off in ipairs({{-edge,-edge},{edge,-edge},{-edge,edge},{edge,edge}}) do
   local pos=Vector3.new(cell.x+off[1],floorY+pdef.size.Y/2,cell.z+off[2])
   local found=false
   for _,r in ipairs(comps) do if r.type==postKind and r.progress>=1 and (r.position-pos).Magnitude<0.08 then found=true; break end end
   if not found then append(postKind,pos) end
  end
 end
 append(roofKind,roofPos)
 local ok,view=Construction.previewSequence(steps)
 if not ok then return nil end
 local after=ConstructionMind.spatialEvidence(localRegion,comps,view,target)
 if not after.geometry or after.openSides==0 or after.area<=before.area then return nil end
 local missing,units=0,#steps*0.75
 for k,n in pairs(cost) do units=units+n; missing=missing+math.max(0,n-(context.funds[k] or 0)) end
 local confidence=1/(1+missing/math.max(1,context.acquisitionBudget or 12))
 local travel=context.position and (Vector3.new(cell.x,context.position.Y,cell.z)-context.position).Magnitude or 0
 local gain=after.area-before.area
 -- Diminishing shelter value, with room for greater aspirations and larger households.
 local appetite=math.max(32,context.desiredArea or g*g)
 gain=math.min(gain,appetite)
 local score=ConstructionMind.bundleValue(gain,units,missing,travel,context.horizon or 0.7,confidence)
 return {key=string.format("%.2f:%.2f:%d",cell.x,cell.z,g),steps=steps,cost=cost,score=score,area=after.area,
  missing=missing,feasibility=missing>0 and "conditional_supply" or "geometry_checked_access_unverified",before=before.area}
end
function ConstructionMind.adaptivePlan(personName,region,comps,context,canFinish)
 if not context or not context.funds or region.grid<8 then return nil end
 -- 106: tall residential envelopes use perimeter supports, not four-post refuge bundles.
 if region.neededArea>=384 and (region.grid==16 or region.wallScale=="tall") then return nil end
 local rows={}; local cells=rotate(region.cells,seedOf(personName or "world")); local examined=0
 -- A single useful covered bay first, then the regular envelope planner may
 -- enclose, expand or finish the rest. Do not turn every project into a roof quota.
 local current=evaluateRegion(region,comps)
 if current.walkArea>=math.min(region.grid*region.grid*0.65,80) then return nil end
 for _,cell in ipairs(cells) do
  local key=string.format("%.2f:%.2f:%d",cell.x,cell.z,region.grid)
  if examined<3 or key==context.committed then
   local row=ConstructionMind.planBay(region,comps,cell,canFinish,context)
   if row then
    local step=row.steps[1]
    if not context.allowPlacement or context.allowPlacement(step.type,step.position,step.rotationY) then rows[#rows+1]=row end
   end
   examined=examined+1
  end
 end
 local best=ConstructionMind.chooseBundle(rows,context.committed,0.15)
 if not best then return nil end
 local step=best.steps[1]; local def=Construction.getComponentType(step.type)
 local gain=evaluateRegion(region,comps,{{type=step.type,position=step.position,rotationY=step.rotationY,progress=1}}).score-current.score
 return {kind="place",type=step.type,position=step.position,rotationY=step.rotationY,gain=gain,enablingGain=0,
  adaptive={key=best.key,remaining=#best.steps,cost=best.cost,score=best.score,predictedArea=best.area,feasibility=best.feasibility}},def.cost
end
function ConstructionMind.firstBay(site,personName,context)
 local region=makeRegion(site.x,site.z,site.hx,site.hz,site.neededArea or 16,site.grid,site.wallScale)
 if not region then return nil end
 local comps=ConstructionMind._gatherNear(site.x,site.z,site.hx+site.hz+12)
 region.wallScale=site.wallScale
 local action=ConstructionMind.adaptivePlan(personName,region,comps,context)
 return action and action.adaptive or nil
end
-- Evaluate a local bay around a real floor for furnishing and observations.
function ConstructionMind.localAffordance(floor,kind)
 local d=Construction.getComponentType(floor.type); if not d or not Construction.isFloor(floor.type) or floor.progress<1 then return nil end
 local g=d.size.X; if g~=8 and g~=16 then return nil end
 local p=floor.position; local region=makeRegion(p.X,p.Z,g/2,g/2,g*g,g)
 if not region then return nil end
 return ConstructionMind.spatialEvidence(region,ConstructionMind._gatherNear(p.X,p.Z,g+6),nil,ConstructionMind.spatialTargets[kind] or ConstructionMind.spatialTargets.refuge)
end

-- ---- Assessment: where is my best shelter, and is it good enough? ----

-- Evaluates candidate sites around the anchor. Sites that already hold
-- components score higher, so extending an existing structure wins
-- over starting on bare ground — emergence, not a rule.
-- First viable domestic space: household capacity, not monumental aspirations.
-- Existing larger sites keep their original dimensions and desired area.
function ConstructionMind.initialHabitationArea(household)
 return math.min(768,384+128*(math.max(1,math.ceil(household or 1))-1))
end
function ConstructionMind.targetWalkArea(desiredArea)
 return math.max(48,(desiredArea or 64)*0.7)
end
function ConstructionMind.assess(anchorPos, household, rejectedSite, failedSites, tick, acceptSite, preferredGrid, desiredArea, strictFamily, surveyPass)
	local count,maximum=Construction.capacity(); if count>=maximum then return {best=nil,reason="Technical construction capacity reached ("..maximum..")",barriers={capacity=1}} end
 local barriers={}
 local function blocked(reason) barriers[reason]=(barriers[reason] or 0)+1 end
 local neededArea = desiredArea or ConstructionMind.initialHabitationArea(household)
 local GRID=preferredGrid==16 and 16 or 8
 local footprints=GRID==16 and {{8,8},{16,8},{8,16},{16,16},{24,8},{8,24}} or FOOTPRINTS

	-- Candidate offsets: the anchor itself, then expanding rings
	local offsets = { { 0, 0 } }
 -- Rotate the scan after a blocked empty site so an identical anchor cannot
 -- endlessly select the same patch of ground.
	for _, radius in ipairs({ 24, 64, 96, 36, 80, 112, 12, 48 }) do
		for a = 0, 3 do
			local ang = a * math.pi / 2 + ((radius/6)%2==0 and math.pi/4 or 0)
			table.insert(offsets, { math.floor(math.cos(ang) * radius + 0.5), math.floor(math.sin(ang) * radius + 0.5) })
		end
	end

    -- Keep the anchor first; rotate the remaining finite search window on a new survey.
    if surveyPass and surveyPass>0 then
        local rotated={offsets[1]}; local n=#offsets-1
        for i=1,n do rotated[#rotated+1]=offsets[2+((i-1+surveyPass*7)%n)] end
        offsets=rotated
    end
    local evaluated=0
    local best=nil
    local nearby=ConstructionMind._gatherNear(anchorPos.X,anchorPos.Z,SITE_RADIUS+18)
    local gridFloors={}
    for _,rec in ipairs(nearby) do local box=boxOf(rec); if box and rec.progress>=1 and isWalkable(box.def) and math.abs(box.def.size.X-GRID)<0.1 and math.abs(box.def.size.Z-GRID)<0.1 then table.insert(gridFloors,rec) end end
    local tried={}
    for _,off in ipairs(offsets) do
        if evaluated>=(GRID==16 and math.min(10,SITE_MAX) or SITE_MAX) then break end
        local x,z=anchorPos.X+off[1],anchorPos.Z+off[2]
        if math.sqrt(off[1]^2+off[2]^2)<=SITE_RADIUS+1 then
            -- Align the region to a nearby existing four-stud floor grid.
            -- A 12x12 region centered on the old 8x8 center would otherwise
            -- overlap every existing floor by half a tile and never expand.
            local nearest,dist=nil,18*18
            for _,rec in ipairs(gridFloors) do local dx,dz=rec.position.X-x,rec.position.Z-z; local d=dx*dx+dz*dz; if d<dist then nearest,dist=rec,d end end
            for _,fp in ipairs(footprints) do
                if fp[1]*fp[2]*4>=math.max(64,math.min(768,neededArea)) then
                    local sx,sz=x,z
                    if nearest then
                        local gx,gz=nearest.position.X+fp[1]-GRID/2,nearest.position.Z+fp[2]-GRID/2
                        sx=gx+math.floor((x-gx)/GRID+0.5)*GRID; sz=gz+math.floor((z-gz)/GRID+0.5)*GRID
                    end
                    local key=string.format("%.2f:%.2f:%d:%d",sx,sz,fp[1],fp[2])
                    if not tried[key] then
                        tried[key]=true
                        local skip=rejectedSite and (tick or 0)-(rejectedSite.tick or 0)<300 and math.abs(sx-rejectedSite.x)<3 and math.abs(sz-rejectedSite.z)<3
                        for _,failed in ipairs(failedSites or {}) do if (tick or 0)-(failed.tick or 0)<300 and math.abs(sx-failed.x)<3 and math.abs(sz-failed.z)<3 then skip=true; break end end
                        if acceptSite and not acceptSite(sx,sz,fp[1],fp[2]) then skip=true; blocked("occupied or conflicting site") end
                        local region=not skip and makeRegion(sx,sz,fp[1],fp[2],neededArea,GRID,neededArea>=384 and GRID==8 and "tall" or nil)
                        if not region and not skip then blocked("wet or uneven terrain") end
                        if region then
                            local comps=ConstructionMind._gatherNear(sx,sz,fp[1]+fp[2]+12)
                            local access,existing=0,0
                            for _,cell in ipairs(region.cells) do
                                local hasFloor=false
                                for _,rec in ipairs(comps) do local box=boxOf(rec); if box and rec.progress>=1 and isWalkable(box.def) and containsXZ(box,cell.x-GRID/2+0.5,cell.z-GRID/2+0.5) and containsXZ(box,cell.x+GRID/2-0.5,cell.z+GRID/2-0.5) and box.maxY<=region.groundY+1.75 then hasFloor=true; break end end
                                if hasFloor then existing+=1; access+=1 else
                                    local gy=groundHeightAt(cell.x,cell.z)
                                    if gy and math.abs(gy-region.groundY)<=0.70 then
                                     local ok,why=Construction.validatePlacement(GRID==16 and "grand_floor" or "wide_floor",Vector3.new(cell.x,region.groundY+0.25,cell.z),0); if ok then access+=1 else blocked(tostring(why):gsub("overlaps component.*","existing construction")) end
                                    else blocked("uneven floor ground") end
                                end
                            end
                            if access==#region.cells then
                                local result=evaluateRegion(region,comps)
                                local rank=result.score+(existing>0 and 0.18 or 0)+access/#region.cells*0.15 - math.abs(region.hx*region.hz*4-neededArea)/600 - math.sqrt(off[1]^2+off[2]^2)*.001
                                if region.hx*region.hz*4<neededArea then rank-=0.2 end
                                if not best or rank>best.rank+0.001 or (math.abs(rank-best.rank)<=0.001 and fp[1]*fp[2]<best.region.hx*best.region.hz) then best={region=region,result=result,rank=rank} end
                            end
                        end
                    end
                end
            end
            evaluated+=1
        end
    end
	if not best and GRID==16 and not strictFamily then return ConstructionMind.assess(anchorPos,household,rejectedSite,failedSites,tick,acceptSite,8,desiredArea,true) end
 if not best then local reason,n="No available candidate in bounded search",0; for k,v in pairs(barriers) do if v>n or v==n and k<reason then reason,n=k,v end end; return {best=nil,reason=reason,barriers=barriers} end
	return {
		best = {
			x = best.region.x, z = best.region.z,
			hx = best.region.hx, hz = best.region.hz,
			groundY = best.region.groundY,
			neededArea = neededArea, grid=GRID,
            wallScale=neededArea>=384 and GRID==8 and "tall" or nil,
			score = best.result.score,
			coverage = best.result.coverage,
			walls = best.result.walls,
		},
	}
end

-- ---- Planning: the single best next component ----

-- Generates candidate actions from what the available components CAN
-- do (rest on ground, on floors, on walls, at post tops…), keeps the
-- legal ones (validated against the real world), and ranks them by
-- marginal functional gain per cost. Repairing (finishing an
-- incomplete component) is always considered — its materials are
-- already spent, so it is the cheapest gain there is.
-- canAfford(costTable) -> bool is injected by the host.
-- For large homes prefer usable, affordable envelope stages. This is a
-- ranking of valid components, not a blueprint: blocked stages still leave alternatives.
function ConstructionMind.envelopePriority(current,kind,floorKind,wallKind,doorKind,roofKind,postKind)
 if current.floor<0.999 then
  if kind==floorKind then return 24 end
  if kind==wallKind or kind==doorKind then return 2 end
  return 0.25
 end
 if (current.doorCount or 0)==0 and kind==doorKind then return 32 end
 if current.walls<0.999 then
  if kind==wallKind or kind==doorKind then return 16 end
  if kind==roofKind then return 3 end
  if kind==postKind then return 0.15 end
 end
 if current.coverage<0.999 and kind==roofKind then return 20 end
 return 1
end
function ConstructionMind.chooseArchitecture(person,site,context)
 local name=type(person)=="table" and (person.identityKey or person.name) or tostring(person or "resident")
 local seed=0;for i=1,#name do seed=(seed+name:byte(i)*i)%97 end
 local a=type(person)=="table" and person.architectureAmbition and person:architectureAmbition() or nil
 local styles={{roofStyle="pitched",wallStyle="oak_frame",windowStyle="mullioned",foundationStyle="stone_plinth"},{roofStyle="pitched",wallStyle="plaster_brace",windowStyle="shuttered",foundationStyle="wood_plinth"},{roofStyle="pitched",wallStyle="workshop_frame",windowStyle="transom",foundationStyle="stone_plinth"}}
 local pick=styles[(seed%#styles)+1]; if a then for k,v in pairs(pick) do if a[k]==nil or a[k]=="" then a[k]=v end end; if type(site)=="table" and site.materialTier=="stone" then a.foundationStyle="stone_plinth" end; return a end; return pick
end
function ConstructionMind.planNextAction(personName, site, canAfford, captureTrace, preference, canFinish, context)
		local trace = captureTrace and { attempts = 0, rejected = {}, accepted = 0 } or nil
		local architecture=ConstructionMind.chooseArchitecture(context and context.person or personName,site,context)
		if trace then trace.architecture=architecture end
	local function reject(reason)
		if trace then trace.rejected[reason] = (trace.rejected[reason] or 0) + 1 end
	end
	if not site then reject("missing site") return nil, trace end
	local region = makeRegion(site.x, site.z, site.hx, site.hz, site.neededArea or 16, site.grid,site.wallScale)
	if not region then reject("invalid region") return nil, trace end
	local seed = seedOf(personName or "world")
	local comps = ConstructionMind._gatherNear(site.x, site.z, site.hx + site.hz + 12)
	local current = evaluateRegion(region, comps)
 local broad=region.grid>=8
 local grand=region.grid==16
 local tallSite=region.grid==8 and site.wallScale=="tall"; region.wallScale=site.wallScale
 local floorKind=grand and "grand_floor" or (broad and "wide_floor" or "wooden_floor")
 local wallKind=grand and "grand_wall" or (tallSite and "tall_wall" or (broad and "full_wall" or "wooden_wall"))
 local roofKind=grand and "grand_roof" or (tallSite and "tall_roof" or (broad and "wide_roof" or "roof_tile"))
 local doorKind=grand and "grand_door" or (tallSite and "tall_door" or "door_wall")
 local postKind=grand and "grand_post" or (tallSite and "tall_post" or "wooden_post")
 local wallHeight=(grand or tallSite) and 12 or (broad and 6 or 4)
 local simpleEnvelope=(grand or tallSite) and region.neededArea>=384
 if trace and simpleEnvelope then trace.envelope="wall_supported" end
 local roofLevel=region.groundY+0.5+wallHeight
	if trace then trace.current = current end
 local adaptive,adaptiveCost
 -- A single bay can be the whole house: compare actual walls, door and roof
 -- rather than committing to a post-only intermediate refuge bundle.
 if context and Config.ADAPTIVE_CREATION~=false and #region.cells>3 then
  adaptive,adaptiveCost=ConstructionMind.adaptivePlan(personName,region,comps,context,canFinish)
 end

	local candidates = {}
 local attempted={}
 local ordinal=0
 local reservedDoorway=nil
 local needsDoor=current.doorCount==0
 if broad and current.floor>=0.9 and current.coverage>=0.9 and current.doorCount>0 then
  needsDoor=true
  for _,rec in ipairs(comps) do
   if Construction.isDoor(rec.type) and rec.progress>=1 and ConstructionMind.doorwayPassage(region,comps,rec,true) then needsDoor=false; break end
  end
  if trace then trace.entranceRenovation=needsDoor end
 end
 local function merit(c)
  local phase=1
  local floor=Construction.isFloor(c.type)
  if current.floor<0.9 then phase=floor and 12 or 0.25
  elseif current.walls<(broad and (current.coverage>=0.9 and 0.95 or 0.7) or 0.5) then phase=(c.type==wallKind or c.type==doorKind) and 5 or 1
  end
  if broad and current.floor>=0.9 and needsDoor and c.type==doorKind then phase=phase*3 end
  if simpleEnvelope then phase=ConstructionMind.envelopePriority(current,Construction.isRoof(c.type) and roofKind or c.type,floorKind,wallKind,doorKind,roofKind,postKind) end
  if broad and not simpleEnvelope then
   -- Favor a small usable shell before decorative or redundant supports.
   -- Keep all valid fallbacks in contention for odd plots and repairs.
   if current.floor<.9 then
    if floor then phase*=1.8 end
   elseif needsDoor and c.type==doorKind then phase*=2
   elseif not needsDoor and c.type==doorKind then phase*=.2
   elseif current.walls<.85 and c.type==wallKind then phase*=2
   elseif current.walls>=.7 and current.coverage<.95 and Construction.isRoof(c.type) then phase*=4
   elseif c.type==postKind and current.coverage<.95 then phase*=.5 end
  end
  if c.kind=="finish" then phase=phase*3 end
  return phase*(c.gain+(c.enablingGain or 0))/math.max(0.01,c.costUnits)*(preference and preference(c.type) or 1)
 end
 local function addCandidate(c)
  ordinal+=1; c.ordinal=ordinal
  if trace then trace.accepted+=1 end
  if #candidates<PLAN_MAX then table.insert(candidates,c); return end
  local worst=1
  for i=2,#candidates do if merit(candidates[i])<merit(candidates[worst]) then worst=i end end
  if merit(c)>merit(candidates[worst]) then candidates[worst]=c else reject("candidate budget") end
 end

	-- ── Repair: finish what is already standing incomplete ──
	for _, rec in ipairs(comps) do
		if rec.progress < 1 and (not canFinish or canFinish(rec)) then
			local synth = {}
			for k, v in pairs(rec) do synth[k] = v end
			synth.progress = 1
			local projected = evaluateRegion(region, comps, { synth })
			local gain = projected.score - current.score
			local future = enablingGain(region, comps, synth)
			if gain + future > 0.005 then
				addCandidate({
					kind = "finish", componentId = rec.id, workIncarnation=rec.incarnation, type = rec.type,
					position = rec.position, rotationY = rec.rotationY,
					gain = gain, enablingGain = future, costUnits = (1 - rec.progress) / PROGRESS_PER_TICK,
				})
			end
		end
	end

	-- ── New placements, generated from component capabilities ──
	local cells = rotate(region.cells, seed)
	local segsBySide = {}
	for i, side in ipairs(region.segments) do segsBySide[i] = rotate(side, seed) end

	-- Highest complete walkable surface under a point (ground otherwise)
	local function surfaceBaseAt(x, z)
		local top = region.groundY
		for _, rec in ipairs(comps) do
			local box = boxOf(rec)
			if box and rec.progress >= 1 and isWalkable(box.def)
				and containsXZ(box, x, z) and box.maxY <= region.groundY + 1.75 then
				if box.maxY > top then top = box.maxY end
			end
		end
		return top
	end

 -- 117: derive candidates from actual contact footprints and precise tops.
 -- Do not merge levels at a tolerance larger than the placement validator.
 local function supportTopsNear(x,z,kind)
  local def=Construction.getComponentType(kind); local tops={}
  if not def then return tops end
  local hx,hz=def.size.X/2,def.size.Z/2
  for _,rec in ipairs(comps) do
   local box=boxOf(rec)
   if box and rec.progress>=1 and box.def.supportsOthers and (def.attachToAny or (def.supportedByTypes and def.supportedByTypes[rec.type])) then
    local ox=math.min(x+hx,box.maxX)-math.max(x-hx,box.minX)
    local oz=math.min(z+hz,box.maxZ)-math.max(z-hz,box.minZ)
    if ox>0.02 and oz>0.02 then tops[#tops+1]=box.maxY end
   end
  end
  table.sort(tops); local levels={}
  for _,top in ipairs(tops) do
   if #levels==0 or math.abs(top-levels[#levels])>0.01 then levels[#levels+1]=top end
  end
  return levels
 end

	local function tryPlace(typeName, position, rotationY)
		local key=typeName..":"..string.format("%.2f:%.2f:%.2f:%d",position.X,position.Y,position.Z,rotationY); if attempted[key] then return end; attempted[key]=true
        if trace then trace.attempts += 1 end
        if context and context.allowPlacement and not context.allowPlacement(typeName,position,rotationY) then reject("observed placement access"); return end
		local def = Construction.getComponentType(typeName)
		if not def then reject("unknown component") return end
		local ok, reason = Construction.validatePlacement(typeName, position, rotationY)
		if not ok then
			if trace then
				local label = tostring(reason)
				if string.find(label, "overlaps component", 1, true) then label = "overlap" end
				reject(label)
                if label=="Site occupied by a resource or shared facility" and not trace.obstructedPlacement and (not canAfford or canAfford(def.cost)) then
                 local projected=evaluateRegion(region,comps,{{type=typeName,position=position,rotationY=rotationY,progress=1}})
                 if projected.score>current.score+0.005 then trace.obstructedPlacement={type=typeName,position=position,rotationY=rotationY} end
                end
   end
   return
		end
        if Construction.isDoor(typeName) then
         if not Construction.doorCorridorClear(typeName,position,rotationY) then reject("door corridor obstructed"); return end
         if broad then
          local passage,reason=ConstructionMind.doorwayPassage(region,comps,{type=typeName,position=position,rotationY=rotationY,progress=1},false)
          if not passage then reject("door approach: "..reason); return end
          -- Reserve one surveyed viable doorway even when the door is currently
          -- unaffordable. Do not spend timber closing every suitable approach.
          if needsDoor and not reservedDoorway then reservedDoorway={position=position,rotationY=rotationY} end
         end
        elseif broad and typeName==wallKind and reservedDoorway and rotationY==reservedDoorway.rotationY and math.abs(position.X-reservedDoorway.position.X)<0.05 and math.abs(position.Z-reservedDoorway.position.Z)<0.05 then
         reject("reserved viable doorway"); return
        end
		if canAfford and not canAfford(def.cost) then reject("unaffordable") return end
		local synth = { type = typeName, position = position, rotationY = rotationY, progress = 1 }
		local projected = evaluateRegion(region, comps, { synth })
		local gain = projected.score - current.score
		local future = enablingGain(region, comps, synth)
        if current.floor<0.999 and projected.floor>current.floor then future+=1.5*(projected.floor-current.floor) end
  -- Prefer a coherent usable roof over another isolated short wall.
  if Construction.isRoof(typeName) and projected.coverage>current.coverage then future+=0.6*(projected.coverage-current.coverage) end
  if typeName=="wooden_wall_upper" then return end
  if typeName==doorKind and needsDoor and current.floor>=0.9 then future+=0.20 end
  -- A post at a floor corner can unlock a missing roof tile even if
        -- nearby walls are present at the wrong height or outside its footprint.
        if typeName==postKind then
            local b=boxOf(synth)
            if broad then
             future=0
             -- Credit only a missing roof tile whose actual footprint is
             -- supported at the intended level, not proximity to any tile.
             if current.floor<0.9 then reject("floor first"); return end
            end
            for _,cell in ipairs(region.cells) do
                local fy=usableFloorAt(comps,cell.x,cell.z,region.groundY)
                if b.maxY>=fy+COVER_MIN_HEIGHT and not usableCoverAt(comps,cell.x,cell.z,fy,(grand or tallSite) and 11.8 or nil) and math.abs(cell.x-position.X)<region.grid/2+0.4 and math.abs(cell.z-position.Z)<region.grid/2+0.4 then
                    local roofPos=Vector3.new(cell.x,b.maxY+0.25,cell.z)
                    local roof=boxOf({type=roofKind,position=roofPos,rotationY=0})
                    local clear=true
                    for _,other in ipairs(comps) do
                        local o=boxOf(other)
                        if o and math.min(o.maxX,roof.maxX)-math.max(o.minX,roof.minX)>0.1 and math.min(o.maxY,roof.maxY)-math.max(o.minY,roof.minY)>0.1 and math.min(o.maxZ,roof.maxZ)-math.max(o.minZ,roof.minZ)>0.1 then clear=false; break end
                    end
                    if broad then
                     local valid,why=Construction.validatePlacement(roofKind,roofPos,0)
                     local ox=math.min(b.maxX,roof.maxX)-math.max(b.minX,roof.minX)
                     local oz=math.min(b.maxZ,roof.maxZ)-math.max(b.minZ,roof.minZ)
                     clear=clear and not valid and tostring(why):find("support",1,true)~=nil and ox>0.02 and oz>0.02 and math.abs(b.maxY-(fy+wallHeight))<0.12
                    end
                    if clear then future=math.max(future,0.10/math.sqrt(#region.cells)); break end
                end
            end
            if broad and future<=0 then reject("post unlocks no missing roof"); return end
        end
        if projected.openSides==0 then reject("would close last entrance"); return end
		if gain + future <= 0.005 then reject("insufficient functional or support opportunity gain") return end
		local costUnits = 0.5
		for _, amount in pairs(def.cost) do costUnits += amount end
		addCandidate({
			kind = "place", type = typeName, position = position, rotationY = rotationY,
			gain = gain, enablingGain = future, costUnits = costUnits,
		})
	end

	-- Explore exact snaps from existing finished walls, floors and supports first.
 local snapCount=0
 for _,rec in ipairs(comps) do
  if not broad and rec.progress>=1 and snapCount<16 then
   local box=boxOf(rec)
   local kind=rec.type=="wooden_floor" and "wooden_wall" or nil
   if kind and box then
    local aim=Vector3.new(rec.position.X,box.maxY,rec.position.Z)
    for _,rot in ipairs({0,90}) do
     for _,offset in ipairs({Vector3.new(0,0,0),Vector3.new(1.5,0,0),Vector3.new(-1.5,0,0),Vector3.new(0,0,1.5),Vector3.new(0,0,-1.5)}) do
      local pos,_,valid=Construction.snapPlacement(kind,aim+offset,Vector3.new(0,1,0),rec.id,rot)
      if valid and math.abs(pos.X-region.x)<=region.hx+3 and math.abs(pos.Z-region.z)<=region.hz+3 then
       if kind~="wooden_wall" or math.abs(pos.X-region.x)>=region.hx-0.6 or math.abs(pos.Z-region.z)>=region.hz-0.6 then tryPlace(kind,pos,rot) end
      end
     end
    end
    snapCount+=1
   end
  end
 end
 -- Floor the uncovered cells (stone foundations, floors, planks)
	for _, cell in ipairs(cells) do
		local base = surfaceBaseAt(cell.x, cell.z)
		if base <= region.groundY + 0.05 then
			local gy=groundHeightAt(cell.x,cell.z) or region.groundY
            if math.abs(gy-region.groundY)<=0.70 then gy=region.groundY end
            if not broad then
             tryPlace("wooden_foundation", Vector3.new(cell.x, gy + 0.5, cell.z), 0)
             tryPlace("stone_foundation", Vector3.new(cell.x, gy + 0.5, cell.z), 0)
            end
            tryPlace(floorKind, Vector3.new(cell.x, gy + 0.25, cell.z), 0)
            -- Planks are detail pieces, not household floor plans.
		end
	end

	-- Wall the weak perimeter segments (resting on floor or ground)
	for sideIndex, side in ipairs(segsBySide) do
		for _, seg in ipairs(side) do
			local base = surfaceBaseAt(seg.x, seg.z)
            if base<=region.groundY+0.05 then base=groundHeightAt(seg.x,seg.z) or base end
			local rot = (sideIndex <= 2) and 0 or 90
			if broad and needsDoor and current.floor>=0.9 then tryPlace(doorKind,Vector3.new(seg.x,base+wallHeight/2,seg.z),rot) end
            tryPlace(wallKind, Vector3.new(seg.x, base + wallHeight/2, seg.z), rot)
		end
	end

 -- If a valid affordable floor or perimeter panel is available, posts are
 -- unnecessary for the current step. If those actions are blocked, the
 -- original support alternatives are still evaluated on the real geometry.
 local envelopeAvailable=false
 if simpleEnvelope then
  for _,c in ipairs(candidates) do
   if c.type==floorKind or c.type==wallKind or c.type==doorKind then envelopeAvailable=true; break end
  end
 end
 if not envelopeAvailable then
	-- Posts at the footprint corners (they raise the roof)
	local corners = {
		{ region.x - region.hx, region.z - region.hz },
		{ region.x + region.hx, region.z - region.hz },
		{ region.x - region.hx, region.z + region.hz },
		{ region.x + region.hx, region.z + region.hz },
	}
	for _, c in ipairs(rotate(corners, seed)) do
		local base = surfaceBaseAt(c[1], c[2])
		tryPlace(postKind, Vector3.new(c[1], base + ((grand or tallSite) and 6 or 3), c[2]), 0)
	end

	-- Missing roof support: try posts inside the corners of the actual floor
    -- cell, rather than only outside the building footprint. Offset leaves
    -- its middle open for walking. All candidates use the same validator.
    for _,cell in ipairs(cells) do
        local fy=surfaceBaseAt(cell.x,cell.z)
        if fy>region.groundY+0.05 and not usableCoverAt(comps,cell.x,cell.z,fy,(grand or tallSite) and 11.8 or nil) then
            local edge=region.grid/2-0.5
            for _,off in ipairs({{-edge,-edge},{edge,-edge},{-edge,edge},{edge,edge}}) do
                local x,z=cell.x+off[1],cell.z+off[2]
                local base=surfaceBaseAt(x,z)
                if base>region.groundY+0.05 then tryPlace(postKind,Vector3.new(x,base+((grand or tallSite) and 6 or 3),z),0) end
            end
        end
    end

 end -- optional post alternatives
	-- Beams spanning complete post pairs
	local posts = {}
	for _, rec in ipairs(comps) do
		if not grand and rec.type == "wooden_post" and rec.progress >= 1 then
			table.insert(posts, rec)
		end
	end
	for i = 1, #posts do
		for j = i + 1, #posts do
			local a, b = posts[i], posts[j]
			local dx, dz = math.abs(a.position.X - b.position.X), math.abs(a.position.Z - b.position.Z)
			if math.max(dx, dz) <= 7 and math.min(dx, dz) <= 1.5
			and math.abs(a.position.Y - b.position.Y) <= 1 then
				local mx = (a.position.X + b.position.X) / 2
				local mz = (a.position.Z + b.position.Z) / 2
				local my = (a.position.Y + b.position.Y) / 2 + 3.5
				tryPlace("wooden_beam", Vector3.new(mx, my, mz), dx >= dz and 0 or 90)
				end
			end
	end

 -- Roof the uncovered cells at actual support levels. Permit modest floor
 -- variation while retaining tall usable clearance; authority checks exact contact.
 local function roofAt(kind,x,z,floors)
  local def=Construction.getComponentType(kind)
  if not def then return end
  for _,level in ipairs(supportTopsNear(x,z,kind)) do
   local suitable=true
   if broad then
    for _,fy in ipairs(floors) do
     local h=level-fy
     if h<wallHeight-0.2 or h>wallHeight+0.75 then suitable=false; break end
    end
   end
   if suitable then tryPlace(kind,Vector3.new(x,level+def.size.Y/2,z),0) end
  end
 end
 for _,cell in ipairs(cells) do
  roofAt(roofKind,cell.x,cell.z,{surfaceBaseAt(cell.x,cell.z)})
 end
 -- Four adjacent paid 8-stud floor bays can share one existing 16-stud
 -- roof panel. No new component type, no free roof, no change to old plans.
 -- Only consider complete uncovered bays within this residential plot.
 if tallSite and simpleEnvelope and current.floor>=0.999 and current.coverage<0.999 then
  for _,cell in ipairs(cells) do
   local x,z=cell.x+4,cell.z+4
   if x-8>=region.x-region.hx-0.01 and x+8<=region.x+region.hx+0.01 and z-8>=region.z-region.hz-0.01 and z+8<=region.z+region.hz+0.01 and math.abs((x-8-region.x+region.hx)/16-math.floor((x-8-region.x+region.hx)/16+0.5))<0.01 and math.abs((z-8-region.z+region.hz)/16-math.floor((z-8-region.z+region.hz)/16+0.5))<0.01 then
    local floors={}; local clear=true
    for _,dx in ipairs({-4,4}) do for _,dz in ipairs({-4,4}) do
     local fx,fz=x+dx,z+dz; local fy=surfaceBaseAt(fx,fz)
     if fy<=region.groundY+0.05 or usableCoverAt(comps,fx,fz,fy,11.8) then clear=false end
     floors[#floors+1]=fy
    end end
    if clear then roofAt("grand_roof",x,z,floors) end
   end
  end
 end

	-- ── Rank: most functional gain per unit of cost ──
	table.sort(candidates, function(a, b)
		local pa, pb = merit(a), merit(b)
		if pa ~= pb then return pa > pb end
		if a.gain ~= b.gain then return a.gain > b.gain end
		if a.costUnits ~= b.costUnits then return a.costUnits < b.costUnits end
		if (a.componentId or 0) ~= (b.componentId or 0) then return (a.componentId or 0) < (b.componentId or 0) end
		-- Exact total-order tie break; earlier candidate wins, preserving the
		-- per-person rotated enumeration rather than unstable table.sort ties.
		return a.ordinal < b.ordinal
	end)

	if trace then
		trace.topCandidates = {}
		for i = 1, math.min(5, #candidates) do table.insert(trace.topCandidates, candidates[i]) end
	end
	local best = candidates[1]
 -- Compare immediate physical improvement with the entire remaining covered-bay
 -- investment. Old floor phase remains a fallback, not a mandatory stage.
 if adaptive and current.coverage<0.9 then
  local immediate=0
  if best then
   immediate=math.max(0,best.gain)*region.hx*region.hz*4/math.max(0.5,best.costUnits)
   -- An exposed floor enables work but is not equivalent to protected area.
   if current.coverage<0.15 and Construction.isFloor(best.type) then immediate=immediate*0.30 end
  end
  local committed=context.committed==adaptive.adaptive.key
  local score=adaptive.adaptive.score
  -- Finishing existing paid work is deliberately kept as an alternative.
  if not best or best.kind~="finish" and (score>immediate or (committed and score*1.15>=immediate)) then
   if trace then trace.adaptive=adaptive.adaptive end
   if not canAfford or canAfford(adaptiveCost) then return adaptive,trace end
   if trace then trace.adaptiveMissing={type=adaptive.type,position=adaptive.position,rotationY=adaptive.rotationY,cost=adaptiveCost}; reject("unaffordable") end
   -- A preferred bay is not an exclusive commitment. Retain the best legal,
   -- affordable independent component (including already-paid work).
   if not best then return nil,trace end
  end
 end
 if not best then return nil,trace end
			return {
			architecture=architecture,
			kind = best.kind,
		type = best.type,
		position = best.position,
		rotationY = best.rotationY,
		componentId = best.componentId,
        workIncarnation = best.workIncarnation,
		gain = best.gain,
		enablingGain = best.enablingGain,
	}, trace
end

-- ---- Internals exposed for tests ----

-- Gathers live component records near a point (copies; read-only).
-- Explore access to an existing, observed upper landing, not a dwelling
-- template. A solid flight is only one bounded solution; existing routes win.
-- No materials or components change during deliberation. Caller owns knowledge,
-- permission and the ordinary physically paid task execution.
function ConstructionMind.planVerticalAccess(name,origin,floor,target,radius,canFund,allowed,canWork,checkedRoute)
 if not floor or floor.progress<1 or not Construction.isFloor(floor.type) or (canWork and not canWork(floor) or not canWork and floor.creator~=name) then return nil,"unowned or incomplete landing" end
 local b=boxOf(floor)
 if not b or math.abs(target.Y-3-b.maxY)>0.35 or not containsXZ(b,target.X,target.Z) or (origin-target).Magnitude>28 then return nil,"outside observed landing" end
 if not (checkedRoute and checkedRoute.origin==origin and checkedRoute.target==target and checkedRoute.radius==radius and checkedRoute.unreachable==true) and Construction.navigationStandingRoute(origin,target,0.9,radius) then return nil,"already reachable" end
 local stepDef=Construction.getComponentType("wooden_step"); if not stepDef then return nil,"no step capability" end
 local sides={{x=floor.position.X,z=b.minZ,dx=0,dz=1,rot=0,span=b.maxX-b.minX},
 {x=floor.position.X,z=b.maxZ,dx=0,dz=-1,rot=0,span=b.maxX-b.minX},
 {x=b.minX,z=floor.position.Z,dx=1,dz=0,rot=90,span=b.maxZ-b.minZ},
 {x=b.maxX,z=floor.position.Z,dx=-1,dz=0,rot=90,span=b.maxZ-b.minZ}}
 local proposals={}
 local physicalRoute=checkedRoute and checkedRoute.route or Construction.navigationStandingRoute
 for ordinal,side in ipairs(sides) do
  if side.span>=4 then
   local ground=groundHeightAt(side.x-side.dx*2,side.z-side.dz*2)
   local rise=ground and b.maxY-ground
   local n=rise and math.floor(rise+0.12)
   if n and rise>1.2 and n>=1 and n<=6 and math.abs(rise-n)<=1.0 then
    local landing=Vector3.new(side.x+side.dx*0.7,b.maxY+3,side.z+side.dz*0.7)
    local entry=Vector3.new(side.x-side.dx*(2*n+1),ground+3,side.z-side.dz*(2*n+1))
    if physicalRoute(landing,target,0.9,radius) and physicalRoute(origin,entry,0.9,radius) then
     local steps={}; local wood=0; local permitted=true
     for col=1,n do
      local offset=2*(n-col)+1
      -- Check the tread center and both ends at the predicted root height;
      -- geometry above a legal block can still make it unusable.
      for _,sample in ipairs({-0.8,0,0.8}) do
       local point=Vector3.new(side.x-side.dx*(offset+sample),ground+col+3,side.z-side.dz*(offset+sample))
       if not Construction.accessHeadroom(point,radius) then permitted=false end
      end
      local colX,colZ=side.x-side.dx*offset,side.z-side.dz*offset
      local nearby=Construction.getNearXZ(colX,colZ,0.05)
      for level=1,col do
      local pos=Vector3.new(colX,ground+level-0.5,colZ)
      local existing=nil
      for _,rec in ipairs(nearby) do
       if rec.type=="wooden_step" and (rec.position-pos).Magnitude<=0.01 and rec.rotationY%180==side.rot then existing=rec; break end
      end
      if not existing or existing.progress<1 then
       if (existing and (canWork and not canWork(existing) or not canWork and existing.creator~=name)) or (allowed and not allowed(pos,side.rot)) then permitted=false end
       local row={type="wooden_step",position=pos,rotationY=existing and existing.rotationY or side.rot,completeId=existing and existing.id,completeIncarnation=existing and existing.incarnation}
       steps[#steps+1]=row; if not existing then wood+=stepDef.cost.wood end
      end
     end end
     if permitted and #steps>0 and (not canFund or canFund(wood)) and Construction.previewAccessSequence(steps) then
      proposals[#proposals+1]={step=steps[1],wood=wood,remaining=#steps,score=#steps*2+(origin-entry).Magnitude*0.15+(landing-target).Magnitude*0.1,ordinal=ordinal}
     end
    end
   end
  end
 end
 table.sort(proposals,function(a,b) if a.score==b.score then return a.ordinal<b.ordinal end return a.score<b.score end)
 return proposals[1],proposals[1] and "candidate geometry; traversal unverified" or "no feasible access flight"
end

function ConstructionMind._gatherNear(x,z,radius)
 return Construction.getNearXZ(x,z,radius)
end

-- Geometric entrance corridor check (not a substitute for native pathfinding).
-- A completed door is assessed in its open state; a solid wall is never ignored.
function ConstructionMind.entranceCorridor(site,comps,knownRegion)
 local region=knownRegion or makeRegion(site.x,site.z,site.hx,site.hz,site.neededArea or 16,site.grid,site.wallScale)
 if not region then return nil end
 local function clear(x,z,y,door)
  for _,rec in ipairs(comps) do
   local b=boxOf(rec)
   if b and rec.progress>=1 and rec~=door and b.minY<y+4.5 and b.maxY>y+0.25 and not isWalkable(b.def) and x+1>b.minX and x-1<b.maxX and z+1>b.minZ and z-1<b.maxZ then return false end
  end
  return true
 end
 local function test(x,z,dx,dz,door)
  local fx,fz=x+dx*3,z+dz*3
  local floor=usableFloorAt(comps,fx,fz,region.groundY)
  local prev,exterior=nil,nil
  for step=-4,5 do
   local xx,zz=x+dx*step,z+dz*step
   local ground=groundHeightAt(xx,zz)
   if not ground then return nil end
   local y=usableFloorAt(comps,xx,zz,ground)
   if math.abs(y-floor)>1.5 or (prev and math.abs(y-prev)>1.2) or not clear(xx,zz,y,door) then return nil end
   if step==-4 then exterior=y end
   prev=y
  end
  if not usableCoverAt(comps,fx,fz,floor) then return nil end
  return {doorId=door and door.id, outside={x=x-dx*4,y=exterior,z=z-dz*4},inside={x=fx,y=floor,z=fz},kind=door and "door" or "open"}
 end
 local reason="no perimeter door or open passage"
 for _,c in ipairs(comps) do
  if Construction.isDoor(c.type) and c.progress>=1 then
   local result,why=ConstructionMind.doorwayPassage(region,comps,c,true)
   if result then return result end
   if why~="not a perimeter door" then reason=why end
  end
 end
 for side,segments in ipairs(region.segments) do
  local dx=side==3 and -1 or side==4 and 1 or 0; local dz=side==1 and -1 or side==2 and 1 or 0
  for _,seg in ipairs(segments) do local result=test(seg.x,seg.z,dx,dz,nil); if result then return result end end
 end
 return nil,reason
end
-- 120: actual and proposed doors share the same local passage hypothesis.
-- Never claim native traversal. The 4.5-wide, 5.5-high opening matches doorVisual.
-- Offset probes stay well within the opening for the normal NPC body radius.
function ConstructionMind.doorwayPassage(region,comps,door,requireCover)
 local x,z=door.position.X,door.position.Z
 local dx,dz=0,0
 if math.abs(x-region.x)>region.hx+1 or math.abs(z-region.z)>region.hz+1 then return nil,"not a perimeter door" end
 if door.rotationY%180==0 and math.abs(math.abs(z-region.z)-region.hz)<1.5 then dz=z>region.z and -1 or 1
 elseif door.rotationY%180~=0 and math.abs(math.abs(x-region.x)-region.hx)<1.5 then dx=x>region.x and -1 or 1 end
 if dx==0 and dz==0 then return nil,"not a perimeter door" end
 local box=boxOf(door); if not box then return nil,"unknown door geometry" end
 local function surface(xx,zz)
  local ground=groundHeightAt(xx,zz); if not ground then return nil end
  local y=usableFloorAt(comps,xx,zz,ground)
  -- Completed low access treads are standing surfaces, not automatically walls.
  for _,rec in ipairs(comps) do
   if rec.type=="wooden_step" and rec.progress>=1 then
    local b=boxOf(rec)
    if b and containsXZ(b,xx,zz) and b.maxY<=ground+1.75 then y=math.max(y,b.maxY) end
   end
  end
  return y
 end
 local function clear(xx,zz,y)
  for _,rec in ipairs(comps) do
   local b=boxOf(rec)
   if rec~=door and b and rec.progress>=1 and not ((isWalkable(b.def) or rec.type=="wooden_step") and b.maxY<=y+1.2) and b.minY<y+5 and b.maxY>y+0.25 and xx+1.35>b.minX and xx-1.35<b.maxX and zz+1.35>b.minZ and zz-1.35<b.maxZ then return false end
  end
  return true
 end
 local reason="obstructed door corridor"
 for _,offset in ipairs({0,-0.6,0.6}) do
  local xx,zz=x+dz*offset,z+dx*offset
  local fx,fz=xx+dx*3,zz+dz*3
  local floor=surface(fx,fz); local prev,exterior=nil,nil
  local valid=floor~=nil
  if not valid then reason="missing interior standing surface" end
  if valid then
   for step=-4,5 do
    local sx,sz=xx+dx*step,zz+dz*step
    local y=surface(sx,sz)
    if not y then valid=false; reason="missing or wet approach ground"; break end
    if math.abs(y-floor)>1.5 or (prev and math.abs(y-prev)>1.2) then valid=false; reason="approach elevation discontinuity"; break end
    if step==0 and (y<box.minY-0.9 or y>box.minY+0.5) then valid=false; reason="door threshold height"; break end
    if not clear(sx,sz,y) then valid=false; reason="obstructed door corridor"; break end
    if step==-4 then exterior=y end
    prev=y
   end
  end
  if valid and requireCover and not usableCoverAt(comps,fx,fz,floor) then valid=false; reason="interior has no overhead cover" end
  if valid then return {doorId=door.id,outside={x=xx-dx*4,y=exterior,z=zz-dz*4},inside={x=fx,y=floor,z=fz},kind="door",offset=offset} end
 end
 return nil,reason
end
-- A paid furnishing is hypothetical until commitment. Preserve any existing
-- supported doorway (or open approach where no valid door exists).
function ConstructionMind.furnishingPreservesEntrance(site,kind,pos,rotation)
 local region=makeRegion(site.x,site.z,site.hx,site.hz,site.neededArea or 16,site.grid,site.wallScale)
 if not region then return true end
 local comps=ConstructionMind._gatherNear(site.x,site.z,site.hx+site.hz+12)
 local before=ConstructionMind.entranceCorridor(site,comps,region)
 if not before then return true end -- never claim to repair a pre-existing obstruction
 local after=table.clone(comps)
 after[#after+1]={type=kind,position=pos,rotationY=rotation or 0,progress=1}
 if before.kind=="door" then
  for _,door in ipairs(comps) do
   if Construction.isDoor(door.type) and door.progress>=1 and ConstructionMind.doorwayPassage(region,after,door,true) then return true end
  end
  return false
 end
 return ConstructionMind.entranceCorridor(site,after,region)~=nil
end
-- Direct access to the functional evaluation (for tests and UI).
-- Provisional shelter is distinct from the desired larger habitat. Existing cover, floor and opening are required.
function ConstructionMind.isUsable(ev)
 if not ev then return false end
 return ev.coverage>=0.9 and ev.floor>=0.8 and ev.walls>=0.5 and ev.openSides>0 and ev.accessible~=false and (ev.walkArea or 0)>=48
end
function ConstructionMind.isAdequate(ev,standard)
    if not ev then return false end
    return ev.score>=standard and ev.coverage>=0.95 and ev.floor>=0.95 and ev.walls>=(ev.targetWalls or 0.5) and ev.areaRatio>=0.65 and ev.openSides>0 and ev.accessible~=false and (ev.walkArea or 0)>=(ev.targetWalkArea or 48)
end
function ConstructionMind.isResidence(ev,standard)
 return ConstructionMind.isAdequate(ev,standard) and (ev.footprintArea or 0)>=128 and ev.walls>=0.95 and (ev.doorCount or 0)>0 and ev.entrance~=nil and ev.entrance.kind=="door"
end
function ConstructionMind.evaluateSite(site)
	if not site then return nil end
	local region = makeRegion(site.x, site.z, site.hx, site.hz, site.neededArea or 16, site.grid,site.wallScale)
	if not region then return nil end
	local comps = ConstructionMind._gatherNear(site.x, site.z, site.hx + site.hz + 12)
	local ev=evaluateRegion(region, comps)
 if ev.coverage>=0.9 and ev.floor>=0.8 then ev.entrance,ev.entranceBlocker=ConstructionMind.entranceCorridor(site,comps,region); ev.accessible=ev.entrance~=nil end
 return ev
end

-- Cost a functional envelope from locally surveyed geometry. No placement or payment.
function ConstructionMind.describeApproach(site,kind)
 local g=site.grid or 8; local area=site.hx*site.hz*4
 local ev=ConstructionMind.evaluateSite(site)
 if not ev then return {kind=kind,valid=false,area=area,reason="Region no longer physically assessable"} end
 local panels=area/(g*g); local sides=2*(site.hx*2+site.hz*2)/g
 local floor=g==16 and "grand_floor" or "wide_floor"
 local tall=g==8 and site.wallScale=="tall"
 local roof=g==16 and "grand_roof" or (tall and "tall_roof" or "wide_roof")
 local wall=g==16 and "grand_wall" or (tall and "tall_wall" or "full_wall")
 local door=g==16 and "grand_door" or (tall and "tall_door" or "door_wall")
 local nf=math.ceil(panels*(1-ev.floor)-0.0001); local nr=math.ceil(panels*(1-ev.coverage)-0.0001)
 local nw=math.ceil(sides*(1-ev.walls)-0.0001); local nd=(ev.doorCount or 0)==0 and 1 or 0
 local cost={}; local pieces=0
 for _,row in ipairs({{floor,nf},{roof,nr},{wall,math.max(0,nw-nd)},{door,nd}}) do
  local d=Construction.getComponentType(row[1]); pieces+=row[2]
  for k,n in pairs(d.cost) do cost[k]=(cost[k] or 0)+n*row[2] end
 end
 return {kind=kind,valid=true,site=site,area=area,cost=cost,pieces=pieces,estimate="Envelope estimate from uncovered area; supports, furnishings and access may add work"}
end
-- Actual validator, not a site-availability predicate. Check every panel.
function ConstructionMind.preparedFootprint(site)
 local region=makeRegion(site.x,site.z,site.hx,site.hz,site.neededArea or 256,site.grid,site.wallScale)
 if not region then return false,"Terrain surface is not a dry level region" end
 local kind=region.grid==16 and "grand_foundation" or "wide_foundation"
 local floor=region.grid==16 and "grand_floor" or "wide_floor"
 local d=Construction.getComponentType(kind); local f=Construction.getComponentType(floor)
 for _,c in ipairs(region.cells) do
  local ok,why=Construction.validatePlacement(kind,Vector3.new(c.x,region.groundY+d.size.Y/2,c.z),0)
  if not ok then return false,why end
  ok,why=Construction.validatePlacement(floor,Vector3.new(c.x,region.groundY+f.size.Y/2,c.z),0)
  if not ok then return false,why end
 end
 return true,region.groundY
end
return ConstructionMind