-- =====================================================================
-- HeelKawn Construction — component-based building foundation (Phase C1)
-- =====================================================================
-- A server-authoritative API for assembling structures from individual
-- primitive components (posts, beams, planks, floors, walls, foundations,
-- rope bindings, roof sections). Usable by AI inhabitants and future
-- player building tools alike.
--
-- DESIGN RULES:
--   * Construction state lives HERE, in plain data records. Roblox Parts
--     are generated visuals that mirror state — they are never the source
--     of simulation truth.
--   * No randomness: ids, validation, and connection selection are all
--     deterministic so authoritative history stays reproducible.
--   * Resources are NOT owned by this module. A resource provider
--     (canConsume/consume) is injected by the host script, preserving the
--     existing resource ownership and inventory systems.
--   * No predefined building templates — only components. Arrangements
--     emerge from whoever calls the API.
-- =====================================================================

local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ServerStorage.HeelKawn.Config)

local Construction = {}
-- Identity metadata only: never used as simulation randomness, ordering or a title.
local HttpService = game:GetService("HttpService")
function Construction.validIncarnation(value)
 return type(value)=="string" and #value==36 and value==string.lower(value) and value:match("^%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x$")~=nil
end
function Construction.newIncarnation()
 local token=string.lower(HttpService:GenerateGUID(false))
 assert(Construction.validIncarnation(token),"Invalid component incarnation")
 return token
end

-- ---- Authoritative state ----
local componentTypes = {}   -- type key -> definition (from Config or registered)
local components = {}      -- id -> component record (the truth)
local visuals = {}           -- id -> Part (presentation only)
local visualFolder = nil
local stagingImport = false
local nextId = 1
local resourceProvider = nil
local siteValidator = nil
local solidReady = false
local pendingSolid = {}
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

-- ---- Tunables (Config with fallbacks) ----
local MAX_COMPONENTS = Config.CONSTRUCTION_MAX_COMPONENTS or 1200
local SNAP_DEGREES = Config.CONSTRUCTION_SNAP_DEGREES or 90
local OVERLAP_TOLERANCE = Config.CONSTRUCTION_OVERLAP_TOLERANCE or 0.1
local SUPPORT_GAP = Config.CONSTRUCTION_SUPPORT_GAP or 1.5
local GROUND_TOLERANCE = Config.CONSTRUCTION_GROUND_TOLERANCE or 0.75
local CONNECT_RANGE = Config.CONSTRUCTION_CONNECT_RANGE or 2.5
local WORLD_RANGE = Config.WORLD_SIZE or 2400

local groundParams = nil

-- ---- Geometry helpers ----

local function groundHeightAt(x, z, nearY)
	if not groundParams then
		groundParams = RaycastParams.new()
		groundParams.FilterType = Enum.RaycastFilterType.Include
		groundParams:AddToFilter(Workspace.Terrain)
	end
	local origin=nearY and Vector3.new(x,nearY+1.2,z) or Vector3.new(x,500,z)
 local result = Workspace:Raycast(origin, nearY and Vector3.new(0,-2.4,0) or Vector3.new(0,-1000,0), groundParams)
	if result and result.Material ~= Enum.Material.Water then return result.Position.Y end
	return nil
end

-- Axis-aligned bounding box for a record. Rotation is snapped to right
-- angles, so the AABB is exact after swapping X/Z for 90/270 degree turns.
local function validProgress(record)
 local p=record and record.progress
 return type(p)=="number" and p==p and p<math.huge and p>=0 and p<=1,p
end
Construction.validProgress=validProgress
local function aabb(record)
		local def = componentTypes[record.type]
	if not def then return nil end
	local sx, sz = def.size.X, def.size.Z
	local rot = record.rotationY % 360
	if rot == 90 or rot == 270 then sx, sz = sz, sx end
	local p = record.position
	return {
		minX = p.X - sx / 2, maxX = p.X + sx / 2,
		minY = p.Y - def.size.Y / 2, maxY = p.Y + def.size.Y / 2,
		minZ = p.Z - sz / 2, maxZ = p.Z + sz / 2,
	}
end

-- F4.1.3: every record is indexed by all horizontal cells intersecting
-- its exact AABB. Narrow-phase geometry remains unchanged. A 3D query
-- can filter height after lookup; underground and surface pieces coexist.
local CELL,NAV_QUERY_PAD,STANDING_HORIZON=16,12,28
local buckets,recordCells,typeIds={}, {}, {}
local componentCount,revision=0,0
-- HK257 bounded revision journal. Whole-domain proof for construction-only changes; sampled diagnostics remain separate.
Construction.revisionEvidenceEnabled=false
Construction.revisionEvidence={}
function Construction.recordRevisionEvidence(kind,serial,operation,record,box)
 if not Construction.revisionEvidenceEnabled then return end
 local lane=Construction.revisionEvidence[kind]
 if not lane then lane={};Construction.revisionEvidence[kind]=lane end
 lane[serial%128]={serial=serial,operation=operation,id=record and record.id,incarnation=record and record.incarnation,componentType=record and record.type,box=box}
end
function Construction.revisionEvidenceBetween(kind,old,new)
 local rows={};local lane=Construction.revisionEvidence[kind] or {};local missing=0
 if new<old then return rows,1 end
 local first=math.max(old+1,new-127);missing=first-old-1
 for serial=first,new do local row=lane[serial%128];if row and row.serial==serial then rows[#rows+1]=row else missing=missing+1 end end
 return rows,missing
end
-- Doors and colliders are journaled with their boxes. A suspended search survives
-- only if every change since it started lies strictly outside its whole domain.
function Construction.standingMotionUnchanged(a,kind,old,new)
 if old==new then return true end
 if not Construction.revisionEvidenceEnabled or new<old then return false end
 local bounds=Construction.standingSearchBounds(a)
 local changes,missing=Construction.revisionEvidenceBetween(kind,old,new)
 if missing~=0 or #changes~=new-old then return false end
 for _,change in ipairs(changes) do
  local b=change.box
  if not b then return false end
  for _,key in ipairs({"minX","maxX","minZ","maxZ"}) do local v=b[key];if type(v)~="number" or v~=v or math.abs(v)==math.huge then return false end end
  if b.minX>b.maxX or b.minZ>b.maxZ then return false end
  if b.maxX>=bounds.minX and b.minX<=bounds.maxX and b.maxZ>=bounds.minZ and b.minZ<=bounds.maxZ then return false end
 end
 return true
end
function Construction.observeStandingFootprint(memo,minX,maxX,minZ,maxZ)
 if not memo or not memo.diagnosticJob then return end
 local job=memo.diagnosticJob;local b=job.sampledBounds
 if not b then job.sampledBounds={minX=minX,maxX=maxX,minZ=minZ,maxZ=maxZ};return end
 b.minX=math.min(b.minX,minX);b.maxX=math.max(b.maxX,maxX);b.minZ=math.min(b.minZ,minZ);b.maxZ=math.max(b.maxZ,maxZ)
end
-- The entire standingRoute search (not just its sampled prefix) stays within
-- 28 studs of its origin in XZ, including direct and A* tail segments. Each
-- navigationBoxes query expands by 12 and reads whole 16-stud index cells.
-- Support queries use the same cells with zero padding. Closed bounds include
-- both boundary cells conservatively. Only construction-only, fully journaled
-- changes strictly outside this entire domain can preserve a suspended search.
function Construction.standingSearchBounds(a)
 local reach=STANDING_HORIZON+NAV_QUERY_PAD
 return {minX=math.floor((a.X-reach)/CELL)*CELL,maxX=(math.floor((a.X+reach)/CELL)+1)*CELL,minZ=math.floor((a.Z-reach)/CELL)*CELL,maxZ=(math.floor((a.Z+reach)/CELL)+1)*CELL}
end
function Construction.standingConstructionUnchanged(a,old,new)
 if old==new then return true end
 if not Construction.revisionEvidenceEnabled or new<old then return false end
 local bounds=Construction.standingSearchBounds(a)
 local changes,missing=Construction.revisionEvidenceBetween("construction",old,new)
 if missing~=0 or #changes~=new-old then return false end
 for _,change in ipairs(changes) do
  local b=change.box
  if not b or (change.operation~="add" and change.operation~="remove" and change.operation~="complete") then return false end
  for _,key in ipairs({"minX","maxX","minZ","maxZ"}) do local v=b[key]; if type(v)~="number" or v~=v or math.abs(v)==math.huge then return false end end
  if b.minX>b.maxX or b.minZ>b.maxZ then return false end
  if b.maxX>=bounds.minX and b.minX<=bounds.maxX and b.maxZ>=bounds.minZ and b.minZ<=bounds.maxZ then return false end
 end
 return true
end
local function indexKeys(box,pad)
 local keys={}; pad=pad or 0
 for x=math.floor((box.minX-pad)/CELL),math.floor((box.maxX+pad)/CELL) do
  for z=math.floor((box.minZ-pad)/CELL),math.floor((box.maxZ+pad)/CELL) do keys[#keys+1]=x..":"..z end
 end
 return keys
end
local function indexRemove(id)
 local keys=recordCells[id]; if not keys then return end
 for _,key in ipairs(keys) do local b=buckets[key]; b[id]=nil; if next(b)==nil then buckets[key]=nil end end
 local rec=components[id]; if rec and typeIds[rec.type] then typeIds[rec.type][id]=nil end
 recordCells[id]=nil; componentCount-=1; revision+=1
 if Construction.revisionEvidenceEnabled then Construction.recordRevisionEvidence("construction",revision,"remove",rec,rec and aabb(rec)) end
end
local function indexAdd(rec)
 local keys=indexKeys(aabb(rec)); recordCells[rec.id]=keys
 for _,key in ipairs(keys) do buckets[key]=buckets[key] or {}; buckets[key][rec.id]=rec end
 typeIds[rec.type]=typeIds[rec.type] or {}; typeIds[rec.type][rec.id]=rec
 componentCount+=1; revision+=1
 if Construction.revisionEvidenceEnabled then Construction.recordRevisionEvidence("construction",revision,"add",rec,aabb(rec)) end
end
local function localRecords(box,pad)
 local out={}
 for _,key in ipairs(indexKeys(box,pad)) do for id,rec in pairs(buckets[key] or {}) do if components[id]==rec then out[id]=rec end end end
 return out
end
local function pointBox(x,z) return {minX=x,maxX=x,minZ=z,maxZ=z} end
function Construction.capacity()
 return componentCount,MAX_COMPONENTS
end
function Construction.geometryRevision() return revision end
function Construction.getNearXZ(x,z,radius)
 local records=localRecords(pointBox(x,z),radius); local ids={}
 for id,rec in pairs(records) do local dx,dz=rec.position.X-x,rec.position.Z-z; if dx*dx+dz*dz<=radius*radius then ids[#ids+1]=id end end
 table.sort(ids); local out={}; for _,id in ipairs(ids) do out[#out+1]=Construction.getComponent(id) end; return out
end
function Construction.getByType(kind)
 local ids={}; for id in pairs(typeIds[kind] or {}) do ids[#ids+1]=id end; table.sort(ids)
 local out={}; for _,id in ipairs(ids) do out[#out+1]=Construction.getComponent(id) end; return out
end

-- True when two boxes interpenetrate beyond the allowed tolerance.
local function boxesOverlap(a, b, tol)
	return a.minX + tol < b.maxX and b.minX + tol < a.maxX
		and a.minY + tol < b.maxY and b.minY + tol < a.maxY
		and a.minZ + tol < b.maxZ and b.minZ + tol < a.maxZ
end

-- True when two boxes are separated by no more than `gap` on every axis
-- (touching or near-touching counts — this is what "resting on" means).
local function boxesNear(a, b, gap)
	return a.minX - gap <= b.maxX and b.minX - gap <= a.maxX
		and a.minY - gap <= b.maxY and b.minY - gap <= a.maxY
		and a.minZ - gap <= b.maxZ and b.minZ - gap <= a.maxZ
end

local function componentCFrame(record)
	return CFrame.new(record.position) * CFrame.Angles(0, math.rad(record.rotationY), 0)
end

-- ---- Support validation ----

-- Returns what holds this component up: "ground", a supporter id, or nil.
-- `ignoreId` lets removal checks ask "would this still stand without X?".
local function isDoor(kind) return kind=="door_wall" or kind=="grand_door" or kind=="tall_door" end
local function isWall(kind) return kind=="wooden_wall" or kind=="wooden_wall_upper" or kind=="full_wall" or kind=="grand_wall" or kind=="tall_wall" or isDoor(kind) end
local function isPost(kind) return kind=="wooden_post" or kind=="grand_post" or kind=="tall_post" end
local function isRoof(kind) return kind=="roof_section" or kind=="roof_tile" or kind=="wide_roof" or kind=="grand_roof" or kind=="tall_roof" or kind=="roof_half_left" or kind=="roof_half_right" or kind=="roof_ridge" end
local function isFloor(kind) return kind=="wooden_floor" or kind=="wide_floor" or kind=="wide_foundation" or kind=="wide_stone_foundation" or kind=="stone_foundation" or kind=="wooden_foundation" or kind=="grand_floor" or kind=="grand_foundation" or kind=="grand_stone_foundation" end
local function isWalkSurface(kind) return isFloor(kind) or kind=="wooden_step" end
-- A step cannot stand on a wall edge or levitate over a terrain gap. Keep
-- placement and the removal reachability graph on the same support rule.
local function stepGrounded(box)
 for _,x in ipairs({box.minX+0.05,(box.minX+box.maxX)/2,box.maxX-0.05}) do
  for _,z in ipairs({box.minZ+0.05,(box.minZ+box.maxZ)/2,box.maxZ-0.05}) do
   local y=groundHeightAt(x,z,box.minY)
   if not y or math.abs(y-box.minY)>0.12 then return false end
  end
 end
 return true
end
local function stepSupported(box,base)
 return math.abs(box.minY-base.maxY)<=0.12 and box.minX>=base.minX-0.02 and box.maxX<=base.maxX+0.02 and box.minZ>=base.minZ-0.02 and box.maxZ<=base.maxZ+0.02
end
Construction.isDoor=isDoor; Construction.isFloor=isFloor; Construction.isRoof=isRoof
local function viewRecords(box,pad,view)
 local out=localRecords(box,pad)
 if view then for _,r in ipairs(view) do out[r.id]=r end end
 return out
end
local function architecturalClearance(record,box,view)
 if not record.architecturalRole then return true end
 for id,other in pairs(viewRecords(box,0.05,view)) do if id~=record.id and validProgress(other) and other.progress>=1 then local o=aabb(other); if o and boxesOverlap(box,o,0.05) then return false,"architectural component clips existing geometry" end end end
 return true
end
Construction.architecturalClearance=architecturalClearance
local function findSupport(typeDef, record, box, ignore, view)
	-- `ignore` may be a single component id or a set of ids to treat as absent.
	local function isIgnored(id)
		if ignore == nil then return false end
		if type(ignore) == "table" then return ignore[id] == true end
		return id == ignore
	end
	-- Ground contact (checked first: terrain is always a valid support)
	local groundY = groundHeightAt(record.position.X, record.position.Z,box.minY)
	if groundY and math.abs(box.minY - groundY) <= GROUND_TOLERANCE and (record.type~="wooden_step" or stepGrounded(box)) and not (Construction.strictContact and (isRoof(record.type) or record.type=="wooden_wall_upper")) then
		return "ground"
	end
	-- Stable selection of a nearby complete support; not a load calculation.
	local chosen = nil
	for id, other in pairs(viewRecords(box,SUPPORT_GAP,view)) do
		if id~=record.id and not isIgnored(id) and other.progress >= 1 then
			local otherDef = componentTypes[other.type]
			if otherDef and otherDef.supportsOthers then
				if typeDef.attachToAny or (typeDef.supportedByTypes and typeDef.supportedByTypes[other.type]) then
					local otherBox = aabb(other)
					local touching=otherBox and boxesNear(box,otherBox,Construction.strictContact and 0.12 or SUPPORT_GAP)
                    if touching and Construction.strictContact and not typeDef.attachToAny then
                     local overlapX=math.min(box.maxX,otherBox.maxX)-math.max(box.minX,otherBox.minX)
                     local overlapZ=math.min(box.maxZ,otherBox.maxZ)-math.max(box.minZ,otherBox.minZ)
                     touching=math.abs(box.minY-otherBox.maxY)<=0.12 and overlapX>0.02 and overlapZ>0.02
                    end
                    if touching and record.type=="wooden_step" then touching=stepSupported(box,otherBox) end
                    if touching and record.type=="wooden_wall_upper" then
                     touching=other.type=="wooden_wall" and record.rotationY%180==other.rotationY%180 and math.abs(record.position.X-other.position.X)<=0.12 and math.abs(record.position.Z-other.position.Z)<=0.12
                    end
                    if touching then
                        if not chosen or id < chosen then chosen = id end
					end
				end
			end
		end
	end
	return chosen
end

-- ---- Visual presentation (mirrors state; never authoritative) ----

local function ensureVisualFolder()
	if visualFolder and (visualFolder.Parent or stagingImport) then return visualFolder end
	visualFolder = Instance.new("Folder")
	visualFolder.Name = "ConstructionComponents"
	local parent = Workspace:FindFirstChild("HeelKawnWorld")
	if parent then
		visualFolder.Parent = parent
	else
		visualFolder.Parent = Workspace
	end
	return visualFolder
end

local function doorwayNear(record,p,reach)
 local dx,dz=p.X-record.position.X,p.Z-record.position.Z
 local along,across=dx,dz
 if record.rotationY%180~=0 then along,across=dz,dx end
 return math.abs(along)<=reach and math.abs(across)<=reach and p.Y>=record.position.Y-componentTypes[record.type].size.Y/2-1 and p.Y<=record.position.Y-componentTypes[record.type].size.Y/2+7
end
-- F4.2.2: bounded, local construction navigation. This is a planar body sweep,
-- not a terrain navmesh. The actual Humanoid and collidable pieces remain authoritative.
local function navPoint(a,x,z) return Vector3.new(x,a.Y,z) end
local function navDist(a,b) return math.sqrt((a.X-b.X)^2+(a.Z-b.Z)^2) end
local function navContains(b,p) return p.X>b.minX and p.X<b.maxX and p.Z>b.minZ and p.Z<b.maxZ end
local function onFloor(b,p)
 return p.X>=b.minX and p.X<=b.maxX and p.Z>=b.minZ and p.Z<=b.maxZ
end
local function navInterval(a,b,box)
 local lo,hi=0,1
 local start,delta=a.X,b.X-a.X
 if math.abs(delta)<0.00001 then if start<=box.minX or start>=box.maxX then return nil end
 else
  local t1,t2=(box.minX-start)/delta,(box.maxX-start)/delta
  lo=math.max(lo,math.min(t1,t2)); hi=math.min(hi,math.max(t1,t2)); if hi-lo<=0.00001 then return nil end
 end
 start,delta=a.Z,b.Z-a.Z
 if math.abs(delta)<0.00001 then if start<=box.minZ or start>=box.maxZ then return nil end
 else
  local t1,t2=(box.minZ-start)/delta,(box.maxZ-start)/delta
  lo=math.max(lo,math.min(t1,t2)); hi=math.min(hi,math.max(t1,t2)); if hi-lo<=0.00001 then return nil end
 end
 return lo,hi
end
local function navExpand(b,pad,r)
 return {minX=b.minX-pad,maxX=b.maxX+pad,minZ=b.minZ-pad,maxZ=b.maxZ+pad,raw={minX=b.minX,maxX=b.maxX,minZ=b.minZ,maxZ=b.maxZ},id=r.id,kind=r.type,cx=r.position.X,cy=r.position.Y,cz=r.position.Z}
end
function Construction.navigationBoxes(a,b,radius,doorsOpen,memo)
 local query={minX=math.min(a.X,b.X),maxX=math.max(a.X,b.X),minZ=math.min(a.Z,b.Z),maxZ=math.max(a.Z,b.Z)}
 local key,cache
 if memo and memo.diagnosticJob then
  Construction.observeStandingFootprint(memo,math.floor((query.minX-NAV_QUERY_PAD)/CELL)*CELL,(math.floor((query.maxX+NAV_QUERY_PAD)/CELL)+1)*CELL,math.floor((query.minZ-NAV_QUERY_PAD)/CELL)*CELL,(math.floor((query.maxZ+NAV_QUERY_PAD)/CELL)+1)*CELL)
 end
 if memo then
  -- localRecords depends on the exact cell rectangle, not the segment endpoints.
  -- Height, radius and door policy still participate in the exact box projection.
  local heights=memo.boxes[a.Y]; if not heights then heights={}; memo.boxes[a.Y]=heights end
  local widths=heights[radius]; if not widths then widths={}; heights[radius]=widths end
  local policy=not not doorsOpen; cache=widths[policy]; if not cache then cache={}; widths[policy]=cache end
  key=math.floor((query.minX-NAV_QUERY_PAD)/CELL)..":"..math.floor((query.maxX+NAV_QUERY_PAD)/CELL)..":"..math.floor((query.minZ-NAV_QUERY_PAD)/CELL)..":"..math.floor((query.maxZ+NAV_QUERY_PAD)/CELL)
  local cached=cache[key]
  if cached then memo.boxHits=(memo.boxHits or 0)+1; return cached end
  memo.boxMisses=(memo.boxMisses or 0)+1
 end
 local rows={}
 for _,r in pairs(localRecords(query,NAV_QUERY_PAD)) do
  local box=aabb(r)
  if validProgress(r) and r.progress>=1 and r.type~="rope_binding" and box.minY<a.Y+2 and box.maxY>a.Y-2.8 and not (isWalkSurface(r.type) and box.maxY<=a.Y-1.25) then
   if isDoor(r.type) and (doorsOpen or r.doorOpen) and a.Y+2<=box.minY+5.5+0.15 and a.Y-2.8>=box.minY-1.1 then
    local left,right={},{}; for k,v in pairs(box) do left[k]=v; right[k]=v end
    if r.rotationY%180==0 then left.maxX=r.position.X-2.25; right.minX=r.position.X+2.25 else left.maxZ=r.position.Z-2.25; right.minZ=r.position.Z+2.25 end
    rows[#rows+1]=navExpand(left,radius,r); rows[#rows+1]=navExpand(right,radius,r)
   else rows[#rows+1]=navExpand(box,radius,r) end
  end
 end
 table.sort(rows,function(a,b) if a.id~=b.id then return a.id<b.id end; if a.minX~=b.minX then return a.minX<b.minX end; return a.minZ<b.minZ end)
 if cache then cache[key]=rows end
 return rows
end
-- Only retreat through the planning margin, not the unexpanded solid.
local function marginRetreat(a,b,box)
 local raw=box.raw
 if not raw or not navContains(box,a) or navContains(raw,a) or navInterval(a,b,raw) then return false end
 local nearest=math.min(a.X-box.minX,box.maxX-a.X,a.Z-box.minZ,box.maxZ-a.Z)
 local delta=0
 if a.X<=raw.minX and a.X-box.minX<=nearest+0.01 then delta=math.max(delta,a.X-b.X) end
 if a.X>=raw.maxX and box.maxX-a.X<=nearest+0.01 then delta=math.max(delta,b.X-a.X) end
 if a.Z<=raw.minZ and a.Z-box.minZ<=nearest+0.01 then delta=math.max(delta,a.Z-b.Z) end
 if a.Z>=raw.maxZ and box.maxZ-a.Z<=nearest+0.01 then delta=math.max(delta,b.Z-a.Z) end
 return delta>0.0001
end
local function navClear(a,b,boxes,ignore,allowEscape)
 for _,box in ipairs(boxes) do
  if not (ignore and ignore(box)) then
   local enter,exit=navInterval(a,b,box)
   if enter then
    local escape=false
    -- Newly finished geometry may surround a person. Only permit retreat to
    -- a nearest face, never travel across the opposite face of the obstacle.
    if allowEscape and navContains(box,a) and not navContains(box,b) and exit<1 then
     local nearest=math.min(a.X-box.minX,box.maxX-a.X,a.Z-box.minZ,box.maxZ-a.Z)
     escape=navDist(a,b)*exit<=nearest+0.4 and (not box.raw or marginRetreat(a,b,box))
    end
    if allowEscape=="margin_prefix" and marginRetreat(a,b,box) then escape=true end
    if not escape then return false,box end
   end
  end
 end
 return true
end
local function navTargetIgnore(target,range)
 return function(box) return range>=3 and math.abs(box.cx-target.X)<0.05 and math.abs(box.cz-target.Z)<0.05 and math.abs(box.cy-target.Y)<0.1 end
end
-- Bounded local crossing check. Open terrain retains the established planar movement.
-- Does not claim that an engine physics trace has been enforced.
function Construction.directTravelClear(a,target,range,radius)
 local distance=navDist(a,target)
 local b=navPoint(a,target.X,target.Z)
 if distance>28 then local f=28/distance; b=navPoint(a,a.X+(target.X-a.X)*f,a.Z+(target.Z-a.Z)*f) end
 local boxes=Construction.navigationBoxes(a,b,radius,false)
 local ignore=distance<=range and navTargetIgnore(target,range) or nil
 -- Use body clearance, not a centerline through the wall's margin.
 -- Retreat from an overlapping volume is permitted only toward its nearest face.
 return navClear(a,b,boxes,ignore,true)
end
-- Verify the next commanded segment against current door state, not just the
-- optimistic graph. Approach a closed portal without commanding across it.
function Construction.navigationAdvance(a,b,radius)
 local boxes=Construction.navigationBoxes(a,b,radius,false)
 local clear=navClear(a,b,boxes,nil,true)
 if clear then return b end
 local distance=navDist(a,b); if distance<0.01 then return nil end
 local first,blocker=1,nil
 for _,box in ipairs(boxes) do
  local enter=navInterval(a,b,box)
  if enter and enter<first then first,blocker=enter,box end
 end
 local record=blocker and components[blocker.id]
 if not record or not isDoor(record.type) or record.doorOpen then return nil end
 local t=math.max(0,first-0.35/distance)
 if t*distance<0.1 then return nil end
 local stand=navPoint(a,a.X+(b.X-a.X)*t,a.Z+(b.Z-a.Z)*t)
 if navClear(a,stand,boxes,nil,true) then return stand end
 return nil
end
-- Root positions are normally above ground-level interaction targets. Allow
-- that offset, but do not report arrival on a different story for close work.
-- Broad survey radii retain their existing vertical tolerance.
function Construction.navigationHeightWithin(a,target,range)
 return math.abs(a.Y-target.Y)<=math.max(4,range or 0)
end
function Construction.navigationArrival(a,target,range,radius)
 if navDist(a,target)>range or not Construction.navigationHeightWithin(a,target,range) then return false end
 local boxes=Construction.navigationBoxes(a,target,radius,false)
 return navClear(a,target,boxes,navTargetIgnore(target,range),false)
end
-- A successful short detour is a hint for the next walker of the same size.
-- Store a trace only after real arrival. Recheck each segment with current boxes.
local walked={rows={},ring={},cursor=0}
local function walkKey(pos,target,range,radius)
 return table.concat({math.floor(pos.X/4),math.floor(pos.Z/4),math.floor(pos.Y/2),target.X,target.Y,target.Z,range,radius},"/")
end
function Construction.learnWalk(n,pos,target,range,radius,tick,terrain)
 local w=n and n.walkSample
 if not w or w.terrain~=terrain or w.radius~=radius or w.range~=range or w.target~=target or w.revision~=Construction.geometryRevision()
  or tick-w.since>140 or navDist(w.from,pos)<3 or n.departure or n.supportedPath then return end
 local key=walkKey(w.from,target,range,radius)
 if not walked.rows[key] then
  walked.cursor=walked.cursor%160+1
  local gone=walked.ring[walked.cursor]
  if gone then walked.rows[gone]=nil end
  walked.ring[walked.cursor]=key
 end
 w.untilTick=tick+850;walked.rows[key]=w
end
function Construction.recallWalk(a,target,range,radius,tick,terrain)
 local key=walkKey(a,target,range,radius)
 local w=walked.rows[key]
 if not w or w.untilTick<tick or w.revision~=Construction.geometryRevision() or w.terrain~=terrain
  or w.target~=target or math.abs(a.Y-w.from.Y)>.42 or navDist(a,w.from)>2 or w.radius~=radius then return end
 local path={};local prev=a
 for _,step in ipairs(w.points) do
  local nextStep=navPoint(a,step.X,step.Z)
  if not navClear(prev,nextStep,Construction.navigationBoxes(prev,nextStep,radius,true),nil,false) then return end
  table.insert(path,nextStep);prev=nextStep
 end
 if navDist(prev,target)<=range+.01 then return path end
end
function Construction.navigationRoute(a,target,range,radius)
 local distance=navDist(a,target); local b=navPoint(a,target.X,target.Z)
 local partial=distance>28
 if partial then local f=28/distance; b=navPoint(a,a.X+(target.X-a.X)*f,a.Z+(target.Z-a.Z)*f) end
 local boxes=Construction.navigationBoxes(a,b,radius,true)
 local goal={}; local function addGoal(p)
  for _,box in ipairs(boxes) do if navContains(box,p) then return end end
  if partial or navClear(p,b,boxes,navTargetIgnore(target,range),false) then goal[#goal+1]=p end
 end
 addGoal(b)
 if not partial and range>=2 then
  for i=0,7 do local th=i*math.pi/4; local d=range*0.85; addGoal(navPoint(a,b.X+math.cos(th)*d,b.Z+math.sin(th)*d)) end
 elseif partial and #goal==0 then
  for i=0,7 do local th=i*math.pi/4; addGoal(navPoint(a,b.X+math.cos(th)*4,b.Z+math.sin(th)*4)) end
 end
 if #goal==0 then return nil,"No clear approach point" end
 local best,bestDist
 for _,g in ipairs(goal) do if navClear(a,g,boxes,nil,true) then local d=navDist(a,g); if not bestDist or d<bestDist then best,bestDist=g,d end end end
 if best then return {best},partial end
 -- Limit graph size. Keep blockers nearest the direct segment; all local
 -- boxes still participate in exact segment checks.
 local ranked={}; for _,box in ipairs(boxes) do
  local cx,cz=(box.minX+box.maxX)/2,(box.minZ+box.maxZ)/2
  local den=math.max(0.0001,(b.X-a.X)^2+(b.Z-a.Z)^2)
  local t=math.clamp(((cx-a.X)*(b.X-a.X)+(cz-a.Z)*(b.Z-a.Z))/den,0,1)
  ranked[#ranked+1]={box=box,dist=(cx-a.X-(b.X-a.X)*t)^2+(cz-a.Z-(b.Z-a.Z)*t)^2}
 end
 table.sort(ranked,function(x,y) if x.dist==y.dist then if x.box.id==y.box.id then return x.box.minX+x.box.minZ<y.box.minX+y.box.minZ end; return x.box.id<y.box.id end; return x.dist<y.dist end)
 local nodes={a}; for _,g in ipairs(goal) do nodes[#nodes+1]=g end; local goalEnd=#nodes
 -- Portal approaches are first-class graph vertices. Corners alone cannot
 -- represent a narrow doorway, especially beside adjoining wall panels.
 local portals={}
 for _,r in pairs(localRecords({minX=math.min(a.X,b.X),maxX=math.max(a.X,b.X),minZ=math.min(a.Z,b.Z),maxZ=math.max(a.Z,b.Z)},12)) do
  if isDoor(r.type) and validProgress(r) and r.progress>=1 then portals[#portals+1]=r end
 end
 table.sort(portals,function(x,y) local dx,dy=navDist(a,x.position),navDist(a,y.position); if dx==dy then return x.id<y.id end; return dx<dy end)
 for i=1,math.min(8,#portals) do
  local r=portals[i]; local alongX=r.rotationY%180==0; local pad=radius+1.34
  for _,sign in ipairs({-1,1}) do
   local p=navPoint(a,r.position.X+(alongX and 0 or sign*pad),r.position.Z+(alongX and sign*pad or 0)); local clear=true
   for _,box in ipairs(boxes) do if navContains(box,p) then clear=false; break end end
   if clear then nodes[#nodes+1]=p end
  end
 end
 for i=1,math.min(10,#ranked) do
  local box=ranked[i].box
  for _,v in ipairs({{box.minX-0.18,box.minZ-0.18},{box.maxX+0.18,box.minZ-0.18},{box.minX-0.18,box.maxZ+0.18},{box.maxX+0.18,box.maxZ+0.18}}) do
   local p=navPoint(a,v[1],v[2]); local clear=true
   for _,other in ipairs(boxes) do if navContains(other,p) then clear=false; break end end
   if clear then nodes[#nodes+1]=p end
  end
 end
 local dist,prev,done={[1]=0},{},{}
 for _=1,#nodes do
  local u; for i=1,#nodes do if not done[i] and dist[i] and (not u or dist[i]<dist[u]) then u=i end end
  if not u then break end
  if u>1 and u<=goalEnd then local path={}; while u~=1 do table.insert(path,1,nodes[u]); u=prev[u] end; return path,partial end
  done[u]=true
  for j=2,#nodes do if not done[j] then
   local d=dist[u]+navDist(nodes[u],nodes[j]); if (not dist[j] or d<dist[j]) and navClear(nodes[u],nodes[j],boxes,nil,u==1) then dist[j]=d; prev[j]=u end
  end end
 end
 return nil,"No local construction route"
end
local function navDoorCross(r,a,b,margin)
 local box=aabb(r); if math.max(a.Y,b.Y)+2>box.minY+5.65 or math.min(a.Y,b.Y)-2.8<box.minY-1.1 then return false end
 local axis,along=r.rotationY%180==0 and "Z" or "X",r.rotationY%180==0 and "X" or "Z"
 local x,y=a[axis]-r.position[axis],b[axis]-r.position[axis]
 if x*y>0 or math.abs(y-x)<0.0001 then return false end
 local t=-x/(y-x); local offset=a[along]+(b[along]-a[along])*t-r.position[along]
 return math.abs(offset)<=2.25-margin
end
-- A validated straight entry before a long diagonal move. Preserve the final
-- route node so the normal arrival check still has to succeed on the other side.
function Construction.doorGuide(a,b,radius)
 local nearest,guide,axis
 for _,r in pairs(localRecords(pointBox(a.X,a.Z),10)) do
  if validProgress(r) and r.progress>=1 and isDoor(r.type) and doorwayNear(r,a,9) and navDoorCross(r,a,b,radius) then
   local horizontal=r.rotationY%180==0
   local normal=horizontal and Vector3.new(0,0,1) or Vector3.new(1,0,0)
   local c=navPoint(a,r.position.X,r.position.Z)
   local depth=(a-c):Dot(normal)
   local side=math.sign(depth)
   local d=math.abs(depth)
   local lateral=navDist(a,c+normal*depth)
   local exit=math.abs((b-c):Dot(normal))
   local goal
   if d>2.65 and lateral>.62 then goal=c+normal*side*2.45
   elseif d>.18 and exit>2.65 and navDist(b,c)>3.4 then goal=c-normal*side*2.45 end
   if goal and (not nearest or d<nearest) and navClear(a,goal,Construction.navigationBoxes(a,goal,radius,true),nil,false)
    and navClear(goal,b,Construction.navigationBoxes(goal,b,radius,true),nil,false) then
    nearest,guide=d,goal
    axis=(goal-c):Dot(normal)*depth<0 and normal*(-side) or nil
   end
  end
 end
 return guide,axis
end
function Construction.navigationOpen(a,b,tick,radius)
 local n=0
 for _,r in pairs(localRecords(pointBox(a.X,a.Z),10)) do
  if isDoor(r.type) and validProgress(r) and r.progress>=1 and doorwayNear(r,a,9) and navDoorCross(r,a,b,radius) then
   if not r.doorOpen then local ok=Construction.setDoor(r.id,true,{},true); if ok then r.autoDoorTick=tick; n=n+1 end
   elseif r.autoDoorTick then r.autoDoorTick=tick end
  end
 end
 return n
end
-- A separate door serial captures transitions without invalidating unrelated construction geometry.
function Construction.navigationDoorSerial() return Construction.doorMotionSerial or 0 end
function Construction.navigationCrossingGeometry(id)
 local r=components[id]; if not r then return nil end
 local part=visuals and visuals[id]
 local g={id=id,incarnation=r.incarnation,kind=r.type,position=r.position,rotation=r.rotationY,bounds=aabb(r),doorOpen=r.doorOpen==true,progress=r.progress,colliderSerial=r.colliderEvidenceSerial,pendingSolid=pendingSolid and pendingSolid[id]==true or false}
 if part and part.Parent then
  g.colliderActive=part.CanCollide==true; g.colliderGroup=part.CollisionGroup; g.colliderSize=part.Size; g.colliderCFrame=part.CFrame
 end
 if isDoor(r.type) then
  g.isDoor=true; g.solids={};
  if part and part.Parent and part.Position and part.Size then
   local p=part.Position; local y=p.Y-part.Size.Y/2
   local alongX=r.rotationY%180==0
   g.closedLeaf={minX=p.X-(alongX and 2.25 or .25),maxX=p.X+(alongX and 2.25 or .25),minY=y,maxY=y+5.5,minZ=p.Z-(alongX and .25 or 2.25),maxZ=p.Z+(alongX and .25 or 2.25)}
  end; g.lastDoorMotionSerial=r.doorEvidenceSerial; g.transitions=r.doorEvidenceTransitions and table.clone(r.doorEvidenceTransitions); local part=visuals and visuals[id]; local found={}
  if part and part.Parent and not part.CanCollide then
   for _,child in ipairs(part:GetChildren()) do
    if child:IsA("BasePart") and child:GetAttribute("DoorPiece") then
     found[child.Name]=child.CanCollide==true
     if child.CanCollide then
      local cf=child.CFrame; local s=child.Size/2; local p=child.Position
      local x=math.abs(cf.RightVector.X)*s.X+math.abs(cf.UpVector.X)*s.Y+math.abs(cf.LookVector.X)*s.Z
      local y=math.abs(cf.RightVector.Y)*s.X+math.abs(cf.UpVector.Y)*s.Y+math.abs(cf.LookVector.Y)*s.Z
      local z=math.abs(cf.RightVector.Z)*s.X+math.abs(cf.UpVector.Z)*s.Y+math.abs(cf.LookVector.Z)*s.Z
      g.solids[#g.solids+1]={name=child.Name,collisionGroup=child.CollisionGroup,minX=p.X-x,maxX=p.X+x,minY=p.Y-y,maxY=p.Y+y,minZ=p.Z-z,maxZ=p.Z+z}
     end
    end
   end
   g.solidEvidence=found["Left jamb"]==true and found["Right jamb"]==true and found.Header==true and found["Door leaf"]==(not g.doorOpen)
  end
 end
 return g
end
-- A disk swept along a sampled segment against each actual collidable door piece.
-- The modeled radius and vertical extent are unchanged. A rounded corner is not
-- the entire expanded rectangle. This is still sampled, approximate body evidence.
function Construction.doorSampleClear(g,a,b,radius)
 if not g or not g.isDoor or not g.solidEvidence or not g.doorOpen or type(radius)~="number" or radius<=0 or radius~=radius or radius==math.huge then return false end
 local dx,dy,dz=b.X-a.X,b.Y-a.Y,b.Z-a.Z
 for _,box in ipairs(g.solids) do
  local lo,hi=0,1; local minY,maxY=box.minY-2,box.maxY+2.8
  if math.abs(dy)<1e-9 then
   if a.Y<=minY or a.Y>=maxY then lo,hi=1,0 end
  else
   local t1,t2=(minY-a.Y)/dy,(maxY-a.Y)/dy
   lo=math.max(lo,math.min(t1,t2)); hi=math.min(hi,math.max(t1,t2))
  end
  if lo<=hi then
   local cuts={lo,hi}
   if dx~=0 then for _,x in ipairs({box.minX,box.maxX}) do local u=(x-a.X)/dx; if u>lo and u<hi then cuts[#cuts+1]=u end end end
   if dz~=0 then for _,z in ipairs({box.minZ,box.maxZ}) do local u=(z-a.Z)/dz; if u>lo and u<hi then cuts[#cuts+1]=u end end end
   table.sort(cuts)
   local function contact(u)
    local x,z=a.X+dx*u,a.Z+dz*u
    local ex,ez=math.max(box.minX-x,0,x-box.maxX),math.max(box.minZ-z,0,z-box.maxZ)
    return ex*ex+ez*ez<=radius*radius
   end
   for i=1,#cuts-1 do
    local l,h=cuts[i],cuts[i+1]; local mid=(l+h)*.5
    local x,z=a.X+dx*mid,a.Z+dz*mid
    local ax,bx,az,bz=0,0,0,0
    if x<box.minX then ax,bx=dx,a.X-box.minX elseif x>box.maxX then ax,bx=dx,a.X-box.maxX end
    if z<box.minZ then az,bz=dz,a.Z-box.minZ elseif z>box.maxZ then az,bz=dz,a.Z-box.maxZ end
    local denom=ax*ax+az*az
    local u=denom>0 and math.clamp(-(ax*bx+az*bz)/denom,l,h) or l
    if contact(u) or contact(l) or contact(h) then return false end
   end
  end
 end
 return true
end
function Construction.navigationDoorApproachCap(a,b,radius,command,velocity)
 if command<=7 then return nil end
 local distance=math.min(96,math.max(16,math.max(command,velocity or 0)*.35+4))
 local dx,dz=b.X-a.X,b.Z-a.Z; local length=math.sqrt(dx*dx+dz*dz)
 if length<.01 then return nil end
 local endPos=Vector3.new(a.X+dx*math.min(1,distance/length),a.Y,a.Z+dz*math.min(1,distance/length))
 local q={minX=math.min(a.X,endPos.X),maxX=math.max(a.X,endPos.X),minZ=math.min(a.Z,endPos.Z),maxZ=math.max(a.Z,endPos.Z)}
 for _,r in pairs(localRecords(q,4)) do
  if validProgress(r) and r.progress>=1 and isDoor(r.type) then
   local box=aabb(r)
   if box.minY<a.Y+2 and box.maxY>a.Y-2.8 and navInterval(a,endPos,navExpand(box,radius+.45,r)) then
    if doorwayNear(r,a,6.8) then return 7 end
    if command>16 then return 16 end
   end
  end
 end
 return nil
end
-- Provisional braking model: 450 studs/s^2, one logical interval plus 0.10s
-- response allowance. No velocity write or collision exemption. The planning
-- clearance envelope is conservative; actual contact remains separately measured.
function Construction.navigationObstacleApproachCap(a,b,radius,command,velocity,interval)
 if not velocity or command<=0 then return nil end
 local vx,vz=velocity.X,velocity.Z; local speed=math.sqrt(vx*vx+vz*vz)
 if math.max(command,speed)<=24 then return nil end
 local delay=math.clamp(interval or .4,.025,.4)+.10; local brake=450
 local maximum=math.max(command,speed)
 local horizon=maximum*delay+maximum*maximum/(2*brake)+4
 local dx,dz=b.X-a.X,b.Z-a.Z; local length=math.sqrt(dx*dx+dz*dz)
 local paths={}
 if length>.01 then paths[#paths+1]=Vector3.new(a.X+dx/length*horizon,a.Y,a.Z+dz/length*horizon) end
 if speed>24 and (length<=.01 or (vx*dx+vz*dz)/(speed*length)<.999999) then paths[#paths+1]=Vector3.new(a.X+vx/speed*horizon,a.Y,a.Z+vz/speed*horizon) end
 local cap=nil; local closest=nil; local obstacle=nil
 if #paths==0 then return nil end
 local minX,maxX,minZ,maxZ=a.X,a.X,a.Z,a.Z
 for _,q in ipairs(paths) do minX=math.min(minX,q.X); maxX=math.max(maxX,q.X); minZ=math.min(minZ,q.Z); maxZ=math.max(maxZ,q.Z) end
 local boxes=Construction.navigationBoxes(Vector3.new(minX,a.Y,minZ),Vector3.new(maxX,a.Y,maxZ),radius+.35,false)
 for _,endpoint in ipairs(paths) do
  for _,box in ipairs(boxes) do
   -- A retreat directly away from a raw obstacle does not demand a stop.
   if not (navContains(box,a) and marginRetreat(a,endpoint,box)) then
    local enter=navInterval(a,endpoint,box)
    if enter then
     local distance=math.max(0,enter*horizon-.5)
     local safe=math.max(12,math.sqrt((brake*delay)^2+2*brake*distance)-brake*delay)
     if distance<4 then safe=math.min(safe,24) end
     if safe<command and (not cap or safe<cap) then cap=safe; closest=distance; obstacle=box.id end
    end
   end
  end
 end
 return cap,closest,obstacle
end
function Construction.navigationDoorSnapshot(p)
 local doors={}
 for _,r in pairs(localRecords(pointBox(p.X,p.Z),14)) do if isDoor(r.type) and validProgress(r) and r.progress>=1 and r.doorOpen then doors[r.id]=true end end
 return doors
end
function Construction.navigationRootWallContacts(a,b,frames)
 local q={minX=math.min(a.X,b.X),maxX=math.max(a.X,b.X),minZ=math.min(a.Z,b.Z),maxZ=math.max(a.Z,b.Z)}
 for _,f in ipairs(frames or {}) do local p=f.pos; q.minX=math.min(q.minX,p.X); q.maxX=math.max(q.maxX,p.X); q.minZ=math.min(q.minZ,p.Z); q.maxZ=math.max(q.maxZ,p.Z) end
 local rows={}
 for _,r in pairs(localRecords(q,0)) do
  if validProgress(r) and r.progress>=1 and isWall(r.type) and not isDoor(r.type) then
   local part=visuals and visuals[r.id]
   if part and part.Parent and part.CanCollide then
    local function inside(p) local v=part.CFrame:PointToObjectSpace(p); local s=part.Size; return math.abs(v.X)<s.X/2 and math.abs(v.Y)<s.Y/2 and math.abs(v.Z)<s.Z/2 end
    local hit=inside(a) or inside(b)
    if not hit then for _,f in ipairs(frames or {}) do if inside(f.pos) then hit=true; break end end end
    if hit then rows[#rows+1]=r.id end
   end
  end
 end
 table.sort(rows); return rows
end
function Construction.navigationTrace(a,b,previousOpen,radius,includeOpeningCandidates)
 local doors,walls={},{}
 local query={minX=math.min(a.X,b.X),maxX=math.max(a.X,b.X),minZ=math.min(a.Z,b.Z),maxZ=math.max(a.Z,b.Z)}
 for _,r in pairs(localRecords(query,0)) do
  if validProgress(r) and r.progress>=1 and isWall(r.type) then
   local box=aabb(r); local axis=r.rotationY%180==0 and "Z" or "X"
   local x,y=a[axis]-r.position[axis],b[axis]-r.position[axis]
   local enter,exit=navInterval(a,b,box)
   if isDoor(r.type) and r.doorOpen and (previousOpen[r.id] or includeOpeningCandidates) and navDoorCross(r,a,b,radius) then doors[#doors+1]=r.id
   elseif enter and exit and enter>0 and exit<1 and x*y<0 and math.min(a.Y,b.Y)>box.minY-0.3 and math.max(a.Y,b.Y)<box.maxY then walls[#walls+1]=r.id end
  end
 end
 table.sort(doors); table.sort(walls); return doors,walls
end
-- A proposed facility must have at least one distinct standing approach point.
-- The candidate itself is not yet in the index. Actual use still needs its validator.
function Construction.localGeometryKey(x,z,hx,hz)
 local query={minX=x-hx,maxX=x+hx,minZ=z-hz,maxZ=z+hz}
 local rows={}
 for id,r in pairs(localRecords(query,0)) do
  local b=aabb(r)
  if b.maxX>=query.minX and b.minX<=query.maxX and b.maxZ>=query.minZ and b.minZ<=query.maxZ then
   rows[#rows+1]=tostring(id)..":"..r.type..":"..tostring(validProgress(r) and r.progress>=1)..":"..r.rotationY..":"..string.format("%.2f,%.2f,%.2f",r.position.X,r.position.Y,r.position.Z)
  end
 end
 table.sort(rows)
 local hash=17
 for _,row in ipairs(rows) do for i=1,#row do hash=(hash*33+string.byte(row,i))%2147483647 end; hash=(hash*33+124)%2147483647 end
 return tostring(#rows)..":"..tostring(hash)
end
-- A reachable body position, not merely a horizontal range check.
function Construction.facilityStanding(pos,footY,radius)
 for _,b in ipairs(Construction.navigationBoxes(pos,pos,radius,false)) do if navContains(b,pos) then return false end end
 local ground=groundHeightAt(pos.X,pos.Z,footY)
 if ground and math.abs(ground-footY)<=1.2 then return true end
 for _,r in pairs(localRecords(pointBox(pos.X,pos.Z),0)) do
  if validProgress(r) and r.progress>=1 and isWalkSurface(r.type) then local b=aabb(r); if onFloor(b,pos) and math.abs(b.maxY-footY)<=1.2 then return true end end
 end
 return false
end
-- Explicit standing destinations have root-space coordinates, unlike broad
-- survey targets. A bounded supported route may change elevation, but cannot
-- turn an isolated upper floor into an imaginary staircase. Physical movement
-- and facility contact remain required by the executor.
local STAND_STEP=1.2
local function standSurface(x,z,foot,highest,memo)
 if memo and memo.diagnosticJob then Construction.observeStandingFootprint(memo,x-4,x+4,z-4,z+4) end
 local key,cache
 if memo then
  local xs=memo.surfaces[x]; if not xs then xs={}; memo.surfaces[x]=xs end
  local zs=xs[z]; if not zs then zs={}; xs[z]=zs end
  cache=zs[foot]; if not cache then cache={}; zs[foot]=cache end
  key=not not highest
  local cached=cache[key]
  if cached~=nil then memo.surfaceHits=(memo.surfaceHits or 0)+1; return cached or nil end
  memo.surfaceMisses=(memo.surfaceMisses or 0)+1
 end
 local best=groundHeightAt(x,z,foot)
 local function consider(y)
  if math.abs(y-foot)>STAND_STEP then return end
  if not best or (highest and y>best) or (not highest and (math.abs(y-foot)<math.abs(best-foot) or math.abs(y-foot)==math.abs(best-foot) and y>best)) then best=y end
 end
 if best and math.abs(best-foot)>STAND_STEP then best=nil end
 local p=Vector3.new(x,foot,z)
 for _,r in pairs(localRecords(pointBox(x,z),0)) do
  if validProgress(r) and r.progress>=1 and isWalkSurface(r.type) then local b=aabb(r); if onFloor(b,p) then consider(b.maxY) end end
 end
 if cache then cache[key]=best or false end
 return best
end
local function standSegment(a,x,z,radius,doorsOpen,memo)
 if memo and memo.work then memo.work() end
 local foot=standSurface(a.X,a.Z,a.Y-3,false,memo); if not foot then return nil end
 local distance=math.sqrt((x-a.X)^2+(z-a.Z)^2)
 local steps=math.max(1,math.ceil(distance)); local prev=Vector3.new(a.X,foot+3,a.Z); local path={}
 local initial=true
 for i=1,steps do
  if memo and memo.work then memo.work() end
  local px,pz=a.X+(x-a.X)*i/steps,a.Z+(z-a.Z)*i/steps
  local nextFoot=standSurface(px,pz,foot,true,memo); if not nextFoot then return nil end
  local point=Vector3.new(px,nextFoot+3,pz)
  local escaping=initial and navDist(a,point)<=2.5
  if not navClear(prev,point,Construction.navigationBoxes(prev,point,radius,doorsOpen,memo),nil,escaping and "margin_prefix" or false) then return nil end
  local overlap=false
  for _,b in ipairs(Construction.navigationBoxes(point,point,radius,doorsOpen,memo)) do
   if navContains(b,point) then
    if not escaping or not marginRetreat(prev,point,b) then return nil end
    overlap=true
   end
  end
  initial=initial and overlap
  if i==steps and overlap then return nil end
  path[#path+1]=point; prev=point; foot=nextFoot
 end
 return prev,path
end
function Construction.navigationFurnitureDeparture(a,radius,preferred,excluded)
 local candidates={}
 for _,r in pairs(localRecords(pointBox(a.X,a.Z),5)) do
  local part=visuals and visuals[r.id]
  if (r.type=="bed" or r.type=="stockpile_shed" or r.type=="workbench" or r.type=="chest" or r.type=="hearth" or r.type=="gathering_table" or r.type=="gathering_hall") and validProgress(r) and r.progress>=1 and part and part.Parent and part.CanCollide then
   local b=aabb(r)
   -- Bed top, not its expanded planning volume, must actually support the origin.
   local supported=false
   if b and onFloor(b,a) and math.abs(a.Y-2.8-b.maxY)<=.35 and math.abs(part.Position.Y+part.Size.Y/2-b.maxY)<=.05 then
    local params=RaycastParams.new(); params.FilterType=Enum.RaycastFilterType.Include; params:AddToFilter(part)
    local hit=Workspace:Raycast(a,Vector3.new(0,-3.3,0),params)
    supported=hit and hit.Instance==part and hit.Normal.Y>.9 and math.abs(hit.Position.Y-b.maxY)<=.05
   end
   if supported then
    local pad=radius+.35
    local points=preferred and {{preferred.X,preferred.Z}} or {{b.minX-pad,a.Z},{b.maxX+pad,a.Z},{a.X,b.minZ-pad},{a.X,b.maxZ+pad}}
    -- Offset alternatives on the same supporting solid; reject longer or
    -- unsupported descents, and retain deterministic distance ordering.
    if not preferred then
     for _,offset in ipairs({-1,1}) do
      points[#points+1]={b.minX-pad,math.clamp(a.Z+offset,b.minZ,b.maxZ)}
      points[#points+1]={b.maxX+pad,math.clamp(a.Z+offset,b.minZ,b.maxZ)}
      points[#points+1]={math.clamp(a.X+offset,b.minX,b.maxX),b.minZ-pad}
      points[#points+1]={math.clamp(a.X+offset,b.minX,b.maxX),b.maxZ+pad}
     end
    end
    for _,q in ipairs(points) do
     local x,z=q[1],q[2]
     local dropLimit=r.type=="bed" and STAND_STEP or 2.6
     local function landingSurface(px,pz)
      for _,offset in ipairs(dropLimit==STAND_STEP and {0} or {0,STAND_STEP,2*STAND_STEP}) do
       local y=standSurface(px,pz,b.maxY-offset,false)
       if y and y<=b.maxY+.05 and b.maxY-y<=dropLimit then return y end
      end
     end
     local foot=landingSurface(x,z)
     if foot then
      local dest=Vector3.new(x,foot+3,z); local d=navDist(a,dest)
      if d<=4.5 and (not preferred or navDist(dest,preferred)<=.05 and math.abs(dest.Y-preferred.Y)<=.05) then
       -- Validate all other geometry at both elevations. Ignore only this
       -- specific supporting bed; the endpoint must clear it at floor height.
       local function supportBed(box) return box.id==r.id end
       local high=Vector3.new(x,a.Y,z); local low=Vector3.new(a.X,dest.Y,a.Z)
       local clear=navClear(a,high,Construction.navigationBoxes(a,high,radius,false),supportBed,false) and navClear(low,dest,Construction.navigationBoxes(low,dest,radius,false),supportBed,false)
       if clear then for _,box in ipairs(Construction.navigationBoxes(dest,dest,radius,false)) do if navContains(box,dest) then clear=false; break end end end
       -- Verify supported floor across the descent after leaving the top.
       if clear then
        for i=1,math.max(1,math.ceil(d*2)) do
         local f=i/math.max(1,math.ceil(d*2)); local p=Vector3.new(a.X+(x-a.X)*f,b.maxY,a.Z+(z-a.Z)*f)
         if not onFloor(b,p) then local y=landingSurface(p.X,p.Z); if not y or math.abs(y-foot)>STAND_STEP then clear=false; break end end
        end
       end
       if clear then
        for _,prior in ipairs(excluded or {}) do if navDist(dest,prior)<.35 then clear=false; break end end
       end
       if clear then candidates[#candidates+1]={p=dest,d=d,id=r.id,incarnation=r.incarnation,supportTop=b.maxY} end
      end
     end
    end
   end
  end
 end
 table.sort(candidates,function(x,y) if x.d~=y.d then return x.d<y.d end; if x.id~=y.id then return x.id<y.id end; if x.p.X~=y.p.X then return x.p.X<y.p.X end; return x.p.Z<y.p.Z end)
 local best=candidates[1]; return best and best.p,best and {id=best.id,incarnation=best.incarnation,supportTop=best.supportTop,origin=a,target=best.p}
end
function Construction.navigationMarginDeparture(a,radius,preferred,excluded)
 local foot=standSurface(a.X,a.Z,a.Y-3,false); if not foot then return nil end
 local margin=false
 for _,box in ipairs(Construction.navigationBoxes(a,a,radius,false)) do
  if navContains(box,a) then
   if not box.raw or navContains(box.raw,a) then return nil end
   margin=true
  end
 end
 if not margin then return nil end
 local candidates={}
 local points={}
 if preferred then points[1]={preferred.X,preferred.Z}
 else
  for _,d in ipairs({{1,0},{-1,0},{0,1},{0,-1},{.707106781,.707106781},{-.707106781,.707106781},{.707106781,-.707106781},{-.707106781,-.707106781}}) do
   for _,length in ipairs({1.5,2.5}) do points[#points+1]={a.X+d[1]*length,a.Z+d[2]*length} end
  end
 end
 for _,q in ipairs(points) do
  local target=Vector3.new(q[1],a.Y,q[2]); local d=navDist(a,target)
  if d>.1 and d<=2.501 and navClear(a,target,Construction.navigationBoxes(a,target,radius,false),nil,"margin_prefix") then
   local point=standSegment(a,q[1],q[2],radius,false)
   if point and (not preferred or math.abs(point.Y-preferred.Y)<=.35) then
    local allowed=true; for _,v in ipairs(excluded or {}) do if navDist(v,point)<.35 then allowed=false; break end end
    if allowed then candidates[#candidates+1]={p=point,d=d} end
   end
  end
 end
 table.sort(candidates,function(x,y) if x.d~=y.d then return x.d<y.d end; if x.p.X~=y.p.X then return x.p.X<y.p.X end; return x.p.Z<y.p.Z end)
 return candidates[1] and candidates[1].p
end
-- Between the top and the verified lower floor, a supported-route origin
-- can legitimately be temporarily absent. Continue only along the originally
-- checked exit, from outside the support's raw footprint, with fresh clearance.
function Construction.navigationDepartureContinuation(a,target,radius,record)
 if not record or not record.id or not record.incarnation or not record.origin or not record.target or navDist(target,record.target)>.05 or math.abs(target.Y-record.target.Y)>.05 then return nil end
 local r=components[record.id]; local part=visuals and visuals[record.id]
 if not r or r.incarnation~=record.incarnation or r.progress<1 or not part or not part.Parent or not part.CanCollide then return nil end
 local b=aabb(r); if not b or math.abs(b.maxY-record.supportTop)>.05 or onFloor(b,a) then return nil end
 if a.Y<target.Y-.35 or a.Y>record.origin.Y+.35 or navDist(a,target)>4.5 or navDist(a,record.origin)>5 then return nil end
 local dx,dz=target.X-record.origin.X,target.Z-record.origin.Z; local den=dx*dx+dz*dz
 if den<.01 then return nil end
 local f=((a.X-record.origin.X)*dx+(a.Z-record.origin.Z)*dz)/den
 if f<0 or f>1.1 or navDist(a,Vector3.new(record.origin.X+dx*f,a.Y,record.origin.Z+dz*f))>.65 then return nil end
 local foot=standSurface(target.X,target.Z,target.Y-3,false)
 if not foot or math.abs(foot-(target.Y-3))>.35 or not Construction.facilityStanding(target,target.Y-3,radius) then return nil end
 local high=Vector3.new(target.X,a.Y,target.Z); local low=Vector3.new(a.X,target.Y,a.Z)
 if not navClear(a,high,Construction.navigationBoxes(a,high,radius,false),nil,"margin_prefix") or not navClear(low,target,Construction.navigationBoxes(low,target,radius,false),nil,"margin_prefix") then return nil end
 local n=math.max(1,math.ceil(navDist(a,target)*2))
 for i=0,n do local k=i/n; local y=standSurface(a.X+(target.X-a.X)*k,a.Z+(target.Z-a.Z)*k,target.Y-3,false); if not y or math.abs(y-foot)>STAND_STEP then return nil end end
 return target
end
function Construction.navigationStandingArrival(a,target,range,radius)
 if navDist(a,target)>range or math.abs(a.Y-target.Y)>STAND_STEP then return false end
 if not Construction.facilityStanding(a,a.Y-3,radius) or not Construction.facilityStanding(target,target.Y-3,radius) then return false end
 -- Root offsets vary, but standing on the lower tread is not arrival on
 -- the upper tread. Compare the actual nearest support surfaces too.
 local af=standSurface(a.X,a.Z,a.Y-3,false); local bf=standSurface(target.X,target.Z,target.Y-3,false)
 if not af or not bf or math.abs(bf-(target.Y-3))>0.35 or math.abs(af-bf)>0.6 then return false end
 return navClear(a,target,Construction.navigationBoxes(a,target,radius,false),nil,false)
end
function Construction.navigationStandingAdvance(a,b,radius)
 local endpoint=standSegment(a,b.X,b.Z,radius,false)
 if endpoint and math.abs(endpoint.Y-b.Y)<=0.35 then return b end
 return nil
end
local function supportedHorizon(a,target,radius,allowDetour,memo)
 local dx,dz=target.X-a.X,target.Z-a.Z
 local distance=math.sqrt(dx*dx+dz*dz)
 if distance<4 then return nil end
 dx,dz=dx/distance,dz/distance
 -- Short forward segments, then angled alternatives; never report final arrival.
 local candidates={{12,0},{6,0},{6,45},{6,-45},{4,75},{4,-75}}; if allowDetour then candidates[#candidates+1]={6,120}; candidates[#candidates+1]={6,-120} end
 for _,candidate in ipairs(candidates) do
  local length=math.min(distance,candidate[1]); local angle=math.rad(candidate[2]); local co,si=math.cos(angle),math.sin(angle)
  local x,z=a.X+(dx*co-dz*si)*length,a.Z+(dx*si+dz*co)*length
  local endpoint,path=standSegment(a,x,z,radius,true,memo)
  if endpoint and (navDist(endpoint,target)<distance-0.5 or allowDetour and math.abs(candidate[2])>90) then
   local route={}; for i,point in ipairs(path) do if i%2==0 or i==#path then route[#route+1]=point end end
   if #route>0 then return route,math.abs(candidate[2])>90 end
  end
 end
 return nil
end
local function standingRoute(a,target,range,radius,memo)
 if navDist(a,target)>STANDING_HORIZON then return nil,"Standing destination outside local horizon" end
 if memo and memo.work then memo.work() end
 local startFoot=standSurface(a.X,a.Z,a.Y-3,false,memo)
 if not startFoot then return nil,"No supported route origin" end
 local start=Vector3.new(a.X,startFoot+3,a.Z)
 local function connect(p)
  local endpoint,path=standSegment(p,target.X,target.Z,radius,true,memo)
  if endpoint and math.abs(endpoint.Y-target.Y)<=0.35 then
   -- Sample every stud for clearance, but command at most every second
   -- sample so the Humanoid is not asked to move by sub-arrival distances.
   local waypoints={}; for i,point in ipairs(path) do if i%2==0 or i==#path then waypoints[#waypoints+1]=point end end
   return waypoints
  end
 end
 local direct=connect(start); if direct then return direct end
 -- Stable, bounded A* over real walkable samples. No jumping, teleports,
 -- async searches or generated geometry. A different level gets its own key.
 local function key(ix,iz,p) return ix..":"..iz..":"..math.round(p.Y*4) end
 local function heuristic(p) return navDist(p,target)+math.abs(p.Y-target.Y) end
 local first={ix=0,iz=0,p=start,g=0}; first.f=heuristic(start)
 local open={first}; local best={[key(0,0,start)]=0}; local closed={}
 local directions={{1,0},{0,1},{-1,0},{0,-1},{1,1},{-1,1},{-1,-1},{1,-1}}
 -- Count expanded cells rather than stale queue entries. Bounded coroutine work remains metered.
 local expanded=0
 for _=1,240 do
  if expanded>=160 then break end
  if memo and memo.work then memo.work() end
  local at=nil
  for i,row in ipairs(open) do if not at or row.f<open[at].f then at=i end end
  if not at then break end
  local row=table.remove(open,at); local k=key(row.ix,row.iz,row.p)
  if not closed[k] and row.g==best[k] then
   expanded=expanded+1;closed[k]=true
   if navDist(row.p,target)<=3 then
    local tail=connect(row.p)
    if tail then
     local route={}; local walk=row
     while walk.prev do table.insert(route,1,walk.p); walk=walk.prev end
     for _,point in ipairs(tail) do route[#route+1]=point end
     return route
    end
   end
   for _,d in ipairs(directions) do
    local ix,iz=row.ix+d[1],row.iz+d[2]; local x,z=a.X+ix*2,a.Z+iz*2
    if (x-a.X)^2+(z-a.Z)^2<=STANDING_HORIZON^2 then
     local point=standSegment(row.p,x,z,radius,true,memo)
     if point then
      local nk=key(ix,iz,point); local cost=row.g+(point-row.p).Magnitude
      if not closed[nk] and (not best[nk] or cost<best[nk]) then
       best[nk]=cost; open[#open+1]={ix=ix,iz=iz,p=point,g=cost,f=cost+heuristic(point),prev=row}
      end
     end
    end
   end
  end
 end
 return nil,#open>0 and "Supported route expansion limit" or "No supported elevation route"
end
-- Search-local cache is deliberately discarded before any physics, terrain edit,
-- structural revision or final interaction. Actual arrival/advance uses fresh queries.
Construction.navigationMemoStats={searches=0,boxHits=0,boxMisses=0,surfaceHits=0,surfaceMisses=0}
local function recordNavigationMemo(memo)
 local stats=Construction.navigationMemoStats
 stats.searches+=1
 for _,k in ipairs({"boxHits","boxMisses","surfaceHits","surfaceMisses"}) do stats[k]+=(memo[k] or 0) end
end
function Construction.navigationSupportedHorizon(a,target,radius,allowDetour)
 local memo={boxes={},surfaces={}}
 local path,why=supportedHorizon(a,target,radius,allowDetour,memo)
 recordNavigationMemo(memo); return path,why
end
function Construction.navigationStandingRoute(a,target,range,radius)
 local memo={boxes={},surfaces={}}
 local path,why=standingRoute(a,target,range,radius,memo)
 recordNavigationMemo(memo); return path,why
end
-- A suspended search owns only its original immutable inputs and its private memo.
-- Caller MUST check dependency revisions before every resume and before consumption.
function Construction.beginStandingSearch(a,target,range,radius)
 local job={used=0,total=0,done=false}
 local memo={boxes={},surfaces={},diagnosticJob=Construction.standingFootprintEvidenceEnabled and job or nil}
 memo.work=function()
  while job.used>=job.limit do coroutine.yield() end
  job.used=job.used+1; job.total=job.total+1
 end
 job.thread=coroutine.create(function() return standingRoute(a,target,range,radius,memo) end)
 job.memo=memo
 return job
end
function Construction.resumeStandingSearch(job,units)
 if job.done then return true,job.path,job.why,0 end
 assert(type(units)=="number" and units>=1 and units%1==0,"Invalid standing-search budget")
 job.limit=units; job.used=0
 local ok,path,why=coroutine.resume(job.thread)
 if not ok then error(path) end
 if coroutine.status(job.thread)=="dead" then
  job.done=true; job.path=path; job.why=why; recordNavigationMemo(job.memo); job.memo=nil; job.thread=nil
 end
 return job.done,job.path,job.why,job.used
end
-- Preserve the physical approach corridor of an existing door, accounting for
-- the whole furniture footprint, not just the distance to its center.
function Construction.furnitureBlocksDoor(kind,pos,rotation,door)
 local def=componentTypes[kind]; if not def or not door or not isDoor(door.type) then return false end
 local f=aabb({type=kind,position=pos,rotationY=rotation or 0}); local b=aabb(door)
 if f.maxY<=b.minY+0.25 or f.minY>=b.minY+5.5 then return false end
 local extent=(kind=="bed" or kind=="chest" or kind=="workbench" or kind=="hearth" or kind=="gathering_table" or kind=="gathering_hall") and 6.35 or 5.5
 local hx,hz=2.25,extent; if door.rotationY%180~=0 then hx,hz=hz,hx end
 return f.maxX>door.position.X-hx and f.minX<door.position.X+hx and f.maxZ>door.position.Z-hz and f.minZ<door.position.Z+hz
end
function Construction.doorCorridorClear(kind,pos,rotation)
 local door={type=kind,position=pos,rotationY=rotation or 0}
 for _,c in pairs(localRecords(pointBox(pos.X,pos.Z),12)) do
  if validProgress(c) and c.progress>=1 and not isDoor(c.type) and Construction.furnitureBlocksDoor(c.type,c.position,c.rotationY,door) then return false end
 end
 return true
end
function Construction.facilityPoints(kind,pos,rotation,radius,near)
 local def=componentTypes[kind]; if not def then return {} end
 local result={}; local memo={boxes={},surfaces={}}
 local box=aabb({type=kind,position=pos,rotationY=rotation or 0}); local y=box.minY+3
 local pad=radius+0.25
 local points={Vector3.new(box.minX-pad,y,pos.Z),Vector3.new(box.maxX+pad,y,pos.Z),Vector3.new(pos.X,y,box.minZ-pad),Vector3.new(pos.X,y,box.maxZ+pad)}
 -- Try positions alongside both ends of a long object as well as midpoints.
 -- The body must still have support and clear swept geometry.
 for _,z in ipairs({box.minZ+0.35,box.maxZ-0.35}) do
  points[#points+1]=Vector3.new(box.minX-pad,y,z); points[#points+1]=Vector3.new(box.maxX+pad,y,z)
 end
 for _,x in ipairs({box.minX+0.35,box.maxX-0.35}) do
  points[#points+1]=Vector3.new(x,y,box.minZ-pad); points[#points+1]=Vector3.new(x,y,box.maxZ+pad)
 end
 for _,x in ipairs({box.minX-pad,box.maxX+pad}) do
  for _,z in ipairs({box.minZ-pad,box.maxZ+pad}) do points[#points+1]=Vector3.new(x,y,z) end
 end
 for _,p in ipairs(points) do
  if not near or (p.X-near.X)^2+(p.Z-near.Z)^2<0.25^2 then
  -- Destination coordinates must name the real support height, not a
  -- nearby object's base height. This also handles adjacent step blocks.
  local foot=standSurface(p.X,p.Z,y-3,false,memo)
  if foot then
   local stand=Vector3.new(p.X,foot+3,p.Z)
   local clear=true
   for _,b in ipairs(Construction.navigationBoxes(stand,stand,radius,true,memo)) do if navContains(b,stand) then clear=false; break end end
   if clear then result[#result+1]=stand end
  end
  end
 end
 local stats=Construction.navigationMemoStats
 stats.facilityCalls=(stats.facilityCalls or 0)+1
 stats.facilityBoxHits=(stats.facilityBoxHits or 0)+(memo.boxHits or 0)
 stats.facilityBoxMisses=(stats.facilityBoxMisses or 0)+(memo.boxMisses or 0)
 return result
end
-- Work positions differ from furniture use positions: a roof can be worked
-- from the floor below, and a broad piece can be reached at its near edge.
function Construction.workStanding(c,pos,radius)
 local b=aabb(c); if not b or not Construction.facilityStanding(pos,pos.Y-3,radius) then return false end
 -- Never finish a solid around the worker's own body. Allow work beneath
 -- overhead pieces and beside incomplete floors, but not inside them.
 return not (pos.X+radius>b.minX and pos.X-radius<b.maxX and pos.Z+radius>b.minZ and pos.Z-radius<b.maxZ and pos.Y+2>b.minY and pos.Y-2.8<b.maxY)
end
function Construction.workAim(c,origin)
 local b=aabb(c); if not b then return {} end
 local function inside(v,lo,hi) local pad=math.min(0.05,(hi-lo)/4); return math.clamp(v,lo+pad,hi-pad) end
 local x,y,z=inside(origin.X,b.minX,b.maxX),inside(origin.Y,b.minY,b.maxY),inside(origin.Z,b.minZ,b.maxZ)
 return {Vector3.new(x,y,z),c.position,Vector3.new(x,c.position.Y,c.position.Z),Vector3.new(c.position.X,y,z),Vector3.new(x,y,c.position.Z)}
end
function Construction.workReach(c)
 return (c.type=="grand_roof" or c.type=="tall_roof") and 9 or 8
end
function Construction.workPoints(c,origin,groundY,radius)
 local b=aabb(c); if not b then return {} end
 local pad=radius+0.35; local out,seen={},{}
 -- Synchronous search-local memo only. No result survives a world mutation.
 local memo={boxes={},surfaces={}}; local probes,checked={},{}
 local feet,footSeen={},{}
 for _,foot in ipairs({origin.Y-3,groundY or origin.Y-3,b.minY}) do
  if not footSeen[foot] then footSeen[foot]=true;feet[#feet+1]=foot end
 end
 local horizontal={}
 for _,z in ipairs({b.minZ+0.2,c.position.Z,b.maxZ-0.2}) do horizontal[#horizontal+1]={b.minX-pad,z}; horizontal[#horizontal+1]={b.maxX+pad,z} end
 for _,x in ipairs({b.minX+0.2,c.position.X,b.maxX-0.2}) do horizontal[#horizontal+1]={x,b.minZ-pad}; horizontal[#horizontal+1]={x,b.maxZ+pad} end
 -- Under a roof, a clear supported position within the footprint is useful.
 horizontal[#horizontal+1]={math.clamp(origin.X,b.minX,b.maxX),math.clamp(origin.Z,b.minZ,b.maxZ)}
 horizontal[#horizontal+1]={c.position.X,c.position.Z}
 for _,xy in ipairs(horizontal) do
  local x,z=xy[1],xy[2];local byZ=probes[x] or {};probes[x]=byZ
  if not byZ[z] then
   byZ[z]=true
   for _,foot in ipairs(feet) do
   local y=standSurface(x,z,foot,false,memo)
   if y then
    local q=Vector3.new(xy[1],y+3,xy[2]); local key=string.format("%.3f:%.3f:%.3f",q.X,q.Y,q.Z)
    local atX=checked[x] or {};checked[x]=atX;local atZ=atX[z] or {};atX[z]=atZ
    local first=not atZ[y];atZ[y]=true
    if first and not seen[key] and Construction.workStanding(c,q,radius) then
     local aim=Construction.workAim(c,q+Vector3.new(0,1.5,0))[1]
     if aim and (aim-(q+Vector3.new(0,1.5,0))).Magnitude<=Construction.workReach(c) then seen[key]=true; out[#out+1]=q end
    end
   end
  end
  end
 end
 table.sort(out,function(a,b) local da,db=(a-origin).Magnitude,(b-origin).Magnitude; if da~=db then return da<db end; if a.X~=b.X then return a.X<b.X end; if a.Y~=b.Y then return a.Y<b.Y end; return a.Z<b.Z end)
 return out
end
function Construction.furnishingCandidates(floor,kind)
 local fd,def=componentTypes[floor.type],componentTypes[kind]; if not fd or not def then return {} end
 local b=aabb(floor); local out={}
 for _,rot in ipairs({0,90}) do
  local hx=(rot==0 and def.size.X or def.size.Z)/2; local hz=(rot==0 and def.size.Z or def.size.X)/2
  local lx,ux=b.minX+hx+0.35,b.maxX-hx-0.35; local lz,uz=b.minZ+hz+0.35,b.maxZ-hz-0.35
  if lx<=ux and lz<=uz then
   for _,x in ipairs({lx,(lx+ux)/2,ux}) do for _,z in ipairs({lz,(lz+uz)/2,uz}) do
    out[#out+1]={pos=Vector3.new(x,b.maxY+def.size.Y/2,z),rotation=rot}
   end end
  end
 end
 return out
end
function Construction.facilityApproach(kind,pos,rotation,radius)
 return Construction.facilityPoints(kind,pos,rotation,radius)[1]
end
-- The floor actually underneath a standing character, not the nearest room label.
function Construction.floorAt(pos,footY)
 local best,top=nil,-math.huge
 for id,r in pairs(localRecords(pointBox(pos.X,pos.Z),0)) do
  if validProgress(r) and r.progress>=1 and isFloor(r.type) then
   local b=aabb(r)
   if onFloor(b,pos) and b.maxY<=footY+0.8 and b.maxY>=footY-1.5 and (b.maxY>top or b.maxY==top and (not best or id<best)) then best,top=id,b.maxY end
  end
 end
 return best
end

local function doorVisual(record,part,solid)
 -- Update once when authoritative state or actual collider availability changes.
 if record.doorEvidenceOpen~=(record.doorOpen==true) or record.doorEvidenceSolid~=solid then
  Construction.doorMotionSerial=(Construction.doorMotionSerial or 0)+1
  record.doorEvidenceSerial=Construction.doorMotionSerial
  if Construction.revisionEvidenceEnabled then Construction.recordRevisionEvidence("doors",record.doorEvidenceSerial,"door_state",record,aabb(record)) end
  local previousOpen,previousSolid=record.doorEvidenceOpen,record.doorEvidenceSolid
  record.doorEvidenceOpen=record.doorOpen==true; record.doorEvidenceSolid=solid
  local rows=record.doorEvidenceTransitions or {}; record.doorEvidenceTransitions=rows
  rows[#rows+1]={serial=record.doorEvidenceSerial,wall=os.clock(),open=record.doorEvidenceOpen,solid=solid,previousOpen=previousOpen,previousSolid=previousSolid}
  if #rows>8 then table.remove(rows,1) end
 end
 part.Transparency=1; part.CanQuery=false; part.CanCollide=false; part.CastShadow=false
 part:SetAttribute("DoorOpen",record.doorOpen==true)
 for _,child in ipairs(part:GetChildren()) do
  if child:IsA("BasePart") and child:GetAttribute("DoorPiece") then
   local leaf=child.Name=="Door leaf"
   local cf=part.CFrame
   local bottom=-part.Size.Y/2; local leafY=bottom+2.75; local jambX=(part.Size.X+4.5)/4
   if leaf then
    if record.doorOpen then cf=cf*CFrame.new(-2.25,leafY,0)*CFrame.Angles(0,-math.pi/2,0)*CFrame.new(2.25,0,0)
    else cf=cf*CFrame.new(0,leafY,0) end
   elseif child.Name=="Left jamb" then cf=cf*CFrame.new(-jambX,0,0)
   elseif child.Name=="Right jamb" then cf=cf*CFrame.new(jambX,0,0)
   else cf=cf*CFrame.new(0,(part.Size.Y-(part.Size.Y-5.5))/2,0) end
   child.CFrame=cf; child.Transparency=(1-record.progress)*0.7
   child.CanQuery=true; child.CanCollide=solid and (not leaf or not record.doorOpen)
   child:SetAttribute("Progress",record.progress); child:SetAttribute("DoorOpen",record.doorOpen==true)
  end
 end
end
local function applySolidState(record, part)
	part.CanCollide=false
	pendingSolid[record.id]=nil
	if isDoor(record.type) then
  -- The root reserves the full wall for construction, but is never a collider.
  local solid=solidReady and record.progress>=1
  if solid and not part:GetAttribute("DoorSolidReady") and Construction.actorClearance and not Construction.actorClearance(record,aabb(record)) then solid=false; pendingSolid[record.id]=true end
  if solid and not part:GetAttribute("DoorSolidReady") then
   for _,player in ipairs(Players:GetPlayers()) do
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if root then
     local b=aabb(record); local pos=root.Position
     if pos.X+2>b.minX and pos.X-2<b.maxX and pos.Y+3>b.minY and pos.Y-3<b.maxY and pos.Z+2>b.minZ and pos.Z-2<b.maxZ then solid=false; pendingSolid[record.id]=true; break end
    end
   end
  end
  if solid then part:SetAttribute("DoorSolidReady",true) end
  doorVisual(record,part,solid)
  return
 end
 if not solidReady or record.progress<1 or record.type=="rope_binding" then return end
	local box=aabb(record)
 if Construction.actorClearance and not isFloor(record.type) and not Construction.actorClearance(record,box) then pendingSolid[record.id]=true; return end
	for _,player in ipairs(Players:GetPlayers()) do
		local character=player.Character
		local root=character and character:FindFirstChild("HumanoidRootPart")
		if root then
			local p=root.Position
			if p.X+2>box.minX and p.X-2<box.maxX and p.Y+3>box.minY and p.Y-3<box.maxY and p.Z+2>box.minZ and p.Z-2<box.maxZ then
				pendingSolid[record.id]=true
				return
			end
		end
	end
	part.CanCollide=true
end
function Construction.navigationCollisionSerial() return Construction.colliderMotionSerial or 0 end
local function updateSolid(record,part)
 local before=part.CanCollide
 local oldDoor=part:GetAttribute("DoorSolidReady")
 applySolidState(record,part)
 if before~=part.CanCollide or oldDoor~=part:GetAttribute("DoorSolidReady") then
  Construction.colliderMotionSerial=(Construction.colliderMotionSerial or 0)+1
  record.colliderEvidenceSerial=Construction.colliderMotionSerial
  if Construction.revisionEvidenceEnabled then Construction.recordRevisionEvidence("collider",record.colliderEvidenceSerial,"solid_state",record,aabb(record)) end
 end
end
function Construction.setGardenStage(id,stage,growth,moisture)
 local p=visuals[id]; if not p then return end
 local size=stage==0 and 0 or stage==2 and 6 or math.clamp(1+math.floor((growth or 0)/24),1,5)
 local dry=stage~=0 and (moisture or .65)<.25
 if p:GetAttribute("CropSize")==size and p:GetAttribute("Wilting")==dry then return end
 p:SetAttribute("GardenStage",stage)
 p:SetAttribute("CropSize",size)
 p:SetAttribute("Wilting",dry)
 for i=1,4 do
  local crop=p:FindFirstChild("Crop"..i)
  if not crop then continue end
  local angle=(id*13+i*137)%360
  local height=(.15+.13*size)*(.9+.05*((id+i)%4))
  local base=p.CFrame*CFrame.new(i%2==0 and 1 or -1,p.Size.Y/2,i>2 and 1 or -1)*CFrame.Angles(0,math.rad(angle),0)
  crop.Transparency=stage==0 and 1 or 0
  crop.Size=Vector3.new(.085,height,.085)
  crop.CFrame=base*CFrame.new(0,height/2,0)
  local span=.17+.055*size
  for _,side in ipairs({-1,1}) do
   local leaf=crop:FindFirstChild("Leaf"..side)
   leaf.Size=Vector3.new(span*1.7,.085,span*.85)
   leaf.Transparency=crop.Transparency
   leaf.Color=dry and Color3.fromRGB(154,145,67) or side==1 and Color3.fromRGB(89,153,54) or Color3.fromRGB(58,122,56)
   leaf.CFrame=base*CFrame.new(0,height*(side==1 and .78 or .6),0)
    *CFrame.Angles(0,side*.29,side*(dry and -.32 or .44))*CFrame.new(side*span*.73,0,0)
  end
  local fruit=crop:FindFirstChild("Fruit")
  fruit.Transparency=size>=5 and 0 or 1
  fruit.Color=stage==2 and Color3.fromRGB(166,40,63) or Color3.fromRGB(181,188,89)
  fruit.CFrame=base*CFrame.new(0,height+.07,0)
 end
end
function Construction.setRainCatchment(id,capacity,stored)
 local p=visuals[id]; if not p or not p.Parent then return end
 p:SetAttribute("RainCapacity",capacity); p:SetAttribute("RainStored",stored)
 local shell=p:FindFirstChild("Rain catchment"); local water=p:FindFirstChild("Collected rain")
 if capacity<=0 then if shell then shell:Destroy() end; if water then water:Destroy() end; return end
 if not shell then shell=Instance.new("Part"); shell.Name="Rain catchment"; shell.Anchored=true; shell.CanCollide=false; shell.CanTouch=false; shell.CanQuery=false; shell.Material=Enum.Material.Wood; shell.Color=Color3.fromRGB(119,83,48); shell.Parent=p end
 if not water then water=Instance.new("Part"); water.Name="Collected rain"; water.Anchored=true; water.CanCollide=false; water.CanTouch=false; water.CanQuery=false; water.Material=Enum.Material.Glass; water.Color=Color3.fromRGB(80,160,220); water.Parent=p end
 shell.Size=Vector3.new(capacity==2 and 1.8 or 1.1,.12,.85); shell.CFrame=p.CFrame*CFrame.new(0,.30,0)
 for i=1,4 do
  local wall=shell:FindFirstChild("Side"..i)
  if not wall then wall=Instance.new("Part"); wall.Name="Side"..i; wall.Anchored=true; wall.CanCollide=false; wall.CanTouch=false; wall.CanQuery=false; wall.Material=Enum.Material.Wood; wall.Color=shell.Color; wall.Parent=shell end
  if i<=2 then wall.Size=Vector3.new(.09,.46,.85); wall.CFrame=p.CFrame*CFrame.new((i==1 and -1 or 1)*(shell.Size.X/2-.045),.59,0)
  else wall.Size=Vector3.new(shell.Size.X,.46,.09); wall.CFrame=p.CFrame*CFrame.new(0,.59,(i==3 and -1 or 1)*.38) end
 end
 water.Size=Vector3.new(shell.Size.X-.18,.06,.66); water.CFrame=p.CFrame*CFrame.new(0,.38+.40*math.clamp(stored/capacity,0,1),0); water.Transparency=stored>0 and .15 or 1
end
function Construction.retrySolidity()
	local ids={}; for id in pairs(pendingSolid) do table.insert(ids,id) end; table.sort(ids)
	for _,id in ipairs(ids) do
		local r,p=components[id],visuals[id]
		if r and p and p.Parent then updateSolid(r,p) else pendingSolid[id]=nil end
	end
end
local function furnitureDetail(base,name,size,offset,color,material)
 local part=Instance.new("Part"); part.Name=name; part.Size=size; part.CFrame=base.CFrame*CFrame.new(offset); part.Color=color; part.Material=material
 part.Anchored=true; part.CanCollide=false; part.CanTouch=false; part.CanQuery=false; part.Parent=base; return part
end
-- 127: ornament is a paid surface treatment, not a structural collider or recipe unlock.
Construction.ornamentStyles={sunburst=true,leaf=true,chevron=true}
local function ornamentEvidence(record)
 if record.ornamentStyle==nil and record.ornamentBy==nil and record.ornamentTick==nil then return true end
 return record.type=="chest" and (record.progress or 1)>=1 and Construction.ornamentStyles[record.ornamentStyle]==true and type(record.ornamentBy)=="string" and #record.ornamentBy>0 and #record.ornamentBy<=256 and type(record.ornamentTick)=="number" and record.ornamentTick>=0 and record.ornamentTick<math.huge and record.ornamentTick%1==0 and type(record.payment)=="table" and record.payment.payer==record.ornamentBy
end
local function ornamentVisual(record,part)
 if not record.ornamentStyle then return end
 local style=record.ornamentStyle
 local color=style=="sunburst" and Color3.fromRGB(230,180,88) or style=="leaf" and Color3.fromRGB(112,151,93) or Color3.fromRGB(205,191,154)
 -- Each motif occupies the chest face; all details are noncolliding and nonqueryable.
 for _,side in ipairs({-1,1}) do
  local x=side*.86
  local pieces=style=="sunburst" and {{0,0,.17,.44},{0,0,.44,.17}} or style=="leaf" and {{0,0,.18,.46},{-.13,.08,.16,.16},{.13,-.08,.16,.16}} or {{-.12,.09,.17,.17},{0,0,.17,.17},{.12,-.09,.17,.17}}
  for i,d in ipairs(pieces) do furnitureDetail(part,"HK Ornament "..side..":"..i,Vector3.new(d[3],d[4],.045),Vector3.new(x+d[1],.28+d[2],-1),color,Enum.Material.WoodPlanks) end
 end
 part:SetAttribute("OrnamentStyle",style)
 part:SetAttribute("OrnamentBy",record.ornamentBy)
end
local function applyMaterial(record,part)
 local def=componentTypes[record.type]
 if record.materialTier=="stone" then
  part.Material=Enum.Material.Slate; part.Color=Color3.fromRGB(124,126,128)
 else
  part.Material=def.material or Enum.Material.Wood; part.Color=def.color or Color3.fromRGB(120,85,50)
 end
 part:SetAttribute("MaterialTier",record.materialTier or ((record.type=="stone_foundation" or record.type=="wide_stone_foundation" or record.type=="grand_stone_foundation") and "stone" or "wood"))
end
do
 local pending=false
 function Construction.queueRoofSkin()
  if pending then return end
  pending=true
  task.defer(function()
   pending=false
   local rows={}
   for id,p in pairs(visuals) do
    local r=components[id]
    if r and p.Parent and r.progress>=1 and not r.design and isRoof(r.type) then
     local b=aabb(r)
     local key=string.format("%.2f/%.2f/%.2f",b.maxY,b.minZ,b.maxZ)
     rows[key]=rows[key] or {}
     table.insert(rows[key],{part=p,box=b})
    end
   end
   for _,row in pairs(rows) do
    table.sort(row,function(a,b)return a.box.minX<b.box.minX end)
    local first=1
    while first<=#row do
     local last=first
     while last<#row and math.abs(row[last].box.maxX-row[last+1].box.minX)<.03 do last+=1 end
     local lo,hi=row[first].box.minX,row[last].box.maxX
     local mid=(lo+hi)/2
     local slope=math.min(.46,9/(hi-lo))
     for j=first,last do
      local part,b=row[j].part,row[j].box
      local stamp=tostring(lo).."/"..tostring(hi)
      if part:GetAttribute("RoofRun")~=stamp then
       for _,v in ipairs(part:GetChildren()) do if v:GetAttribute("RoofSkin") then v:Destroy() end end
       local z=(b.minZ+b.maxZ)/2
       local length=b.maxZ-b.minZ
       local function beam(name,size,cf,color,material)
        local v=furnitureDetail(part,name,size,Vector3.zero,color,material)
        v:SetAttribute("RoofSkin",true);v.CFrame=cf
       end
       local oak=Color3.fromRGB(77,48,32)
       -- Close the triangular end of each paid span with timber infill.
       -- Only the ridge owner emits the two halves at each end.
       if b.minX<=mid and b.maxX>mid then
        local rise=(hi-lo)*slope/2
        for _,edge in ipairs({-1,1}) do
         for _,side in ipairs({-1,1}) do
          local v=Instance.new("WedgePart")
          v.Name="Gable boards";v:SetAttribute("RoofSkin",true)
          v.Size=Vector3.new(.1,rise,(hi-lo)/2)
          v.CFrame=CFrame.new(mid+side*(hi-lo)/4,b.maxY+rise/2,z+edge*(length/2-.06))*CFrame.Angles(0,-side*math.pi/2,0)
          v.Anchored=true;v.CanCollide=false;v.CanQuery=false;v.CanTouch=false
          v.Color=Color3.fromRGB(127,87,57);v.Material=Enum.Material.WoodPlanks;v.Parent=part
         end
        end
       end
       local function pitch(left,right,side)
        if right-left<.01 then return end
        local center=(left+right)/2
        local y=b.maxY+.12+((hi-lo)/2-math.abs(center-mid))*slope
        local cf=CFrame.new(center,y,z)*CFrame.Angles(0,0,side*math.atan(slope))
        local span=(right-left)*math.sqrt(1+slope*slope)
        beam("Shingles",Vector3.new(span,.23,length),cf,Color3.fromRGB(105,71,51),Enum.Material.RoofShingles)
        for _,edge in ipairs({-1,1}) do
         beam("Gable trim",Vector3.new(span,.23,.12),cf*CFrame.new(0,-.11,edge*(length/2-.06)),oak,Enum.Material.Wood)
        end
       end
       pitch(b.minX,math.min(mid,b.maxX),1)
       pitch(math.max(mid,b.minX),b.maxX,-1)
       if b.minX<=mid and b.maxX>mid then
        beam("Ridge",Vector3.new(.34,.27,length),CFrame.new(mid,b.maxY+.22+(hi-lo)*slope/2,z),oak,Enum.Material.Wood)
       end
       part:SetAttribute("RoofRun",stamp)
      end
     end
     first=last+1
    end
   end
  end)
 end
end
local function architecturalSkin(record,part,def)
 local wood=Color3.fromRGB(112,76,48)
 local trim=Color3.fromRGB(67,48,34)
 local plaster=Color3.fromRGB(211,196,160)
 local roof=Color3.fromRGB(104,72,48)
 local kind=record.type
 local x,z=def.size.X,def.size.Z
 local function detail(name,size,offset,color,material,angle)
  local d=furnitureDetail(part,name,size,offset,color,material)
  d:SetAttribute("HKArchitecturalDetail",true)
  if angle then d.CFrame=d.CFrame*CFrame.Angles(0,0,angle) end
  return d
 end
if isRoof(kind) then
  -- The paid, flat panel stays as ceiling and collision surface. Finished
  -- neighbours share a pitch instead of each growing a miniature gable.
  if not record.design then Construction.queueRoofSkin() end
 elseif isWall(kind) or kind=="full_wall" or kind=="tall_wall" then
  detail("Top beam",Vector3.new(x+.18,.24,.28),Vector3.new(0,def.size.Y/2-.18,-z/2-.02),wood,Enum.Material.WoodPlanks)
  detail("Corner post left",Vector3.new(.25,def.size.Y+.18,.3),Vector3.new(-x/2+.14,0,-z/2-.03),wood,Enum.Material.WoodPlanks)
  detail("Corner post right",Vector3.new(.25,def.size.Y+.18,.3),Vector3.new(x/2-.14,0,-z/2-.03),wood,Enum.Material.WoodPlanks)
  if not isDoor(kind) and x>=6 then
   detail("Window surround",Vector3.new(math.min(2.4,x*.32),math.min(3.1,def.size.Y*.48),.12),Vector3.new(0,.05,-z/2-.08),plaster,Enum.Material.Plaster)
   detail("Window mullion",Vector3.new(.12,2.6,.16),Vector3.new(0,.05,-z/2-.16),wood,Enum.Material.WoodPlanks)
  end
 elseif isFloor(kind) then
  detail("Foundation front",Vector3.new(x+.3,.18,.24),Vector3.new(0,-def.size.Y/2-.04,-z/2-.08),trim,Enum.Material.Slate)
  detail("Foundation back",Vector3.new(x+.3,.18,.24),Vector3.new(0,-def.size.Y/2-.04,z/2+.08),trim,Enum.Material.Slate)
 end
end
local function buildVisual(record)
		local def = componentTypes[record.type]
	if not def then return nil end
	local part = Instance.new("Part")
    visuals[record.id]=part
	part.Name = record.type .. "_" .. record.id
	part.Size = def.size
	part.CFrame = componentCFrame(record)
	part.Anchored = true
	part.CanCollide = false
	if solidReady then part.CollisionGroup="HeelKawnComponents" end
	part.Transparency=(1-record.progress)*0.7
	applyMaterial(record,part)
	part:SetAttribute("ComponentId", record.id)
	part:SetAttribute("ComponentType", record.type)
	part:SetAttribute("Progress", record.progress)
	part:SetAttribute("Creator", record.creator)
	part.Parent = ensureVisualFolder()
	visuals[record.id] = part
 architecturalSkin(record,part,def)
 if isDoor(record.type) then
  for _,piece in ipairs({{"Left jamb",(def.size.X-4.5)/2,def.size.Y},{"Right jamb",(def.size.X-4.5)/2,def.size.Y},{"Header",4.5,def.size.Y-5.5},{"Door leaf",4.5,5.5}}) do
   local child=furnitureDetail(part,piece[1],Vector3.new(piece[2],piece[3],0.5),Vector3.new(0,0,0),piece[1]=="Door leaf" and Color3.fromRGB(105,72,42) or Color3.fromRGB(145,105,64),Enum.Material.WoodPlanks)
   child:SetAttribute("DoorPiece",true); child:SetAttribute("ComponentId",record.id); child:SetAttribute("ComponentType",record.type)
   if solidReady then child.CollisionGroup="HeelKawnComponents" end
  end
 elseif record.type=="bed" then
  furnitureDetail(part,"Mattress",Vector3.new(2.8,0.45,4.6),Vector3.new(0,0.33,0),Color3.fromRGB(177,155,103),Enum.Material.Fabric)
  furnitureDetail(part,"Pillow",Vector3.new(2.4,0.2,0.8),Vector3.new(0,0.65,-1.7),Color3.fromRGB(218,211,182),Enum.Material.Fabric)
 elseif record.type=="workbench" then
  furnitureDetail(part,"Working surface",Vector3.new(4,0.2,2),Vector3.new(0,1.3,0),Color3.fromRGB(170,131,83),Enum.Material.WoodPlanks)
 elseif record.type=="hearth" then
  furnitureDetail(part,"Cooking slab",Vector3.new(2.6,0.2,2.6),Vector3.new(0,1.1,0),Color3.fromRGB(76,70,63),Enum.Material.Slate)
  furnitureDetail(part,"Firebox front",Vector3.new(1.8,0.8,0.12),Vector3.new(0,-0.25,-1.51),Color3.fromRGB(37,30,26),Enum.Material.Slate)
 elseif record.type=="gathering_table" then
  furnitureDetail(part,"Tabletop",Vector3.new(4.15,.18,2.65),Vector3.new(0,1,0),Color3.fromRGB(166,124,76),Enum.Material.WoodPlanks)
  for _,x in ipairs({-1.65,1.65}) do furnitureDetail(part,"End trim",Vector3.new(.22,1.8,2.54),Vector3.new(x,0,0),Color3.fromRGB(88,59,37),Enum.Material.WoodPlanks) end
 elseif record.type=="gathering_hall" then
  -- Paid open-sided assembly. Table is authoritative; architectural trim is noncolliding.
  local timber=Color3.fromRGB(137,96,57);local trim=Color3.fromRGB(78,55,35)
  furnitureDetail(part,"Council tabletop",Vector3.new(4.3,.2,2.8),Vector3.new(0,1,0),timber,Enum.Material.WoodPlanks)
  for _,x in ipairs({-4.4,4.4}) do for _,z in ipairs({-3.4,3.4}) do furnitureDetail(part,"Hall post",Vector3.new(.42,7,.42),Vector3.new(x,2.5,z),trim,Enum.Material.WoodPlanks) end end
  for _,side in ipairs({-1,1}) do
   local roof=furnitureDetail(part,"Pitched canopy",Vector3.new(10.2,.35,4.9),Vector3.new(0,6.15,side*2.2),timber,Enum.Material.WoodPlanks)
   roof.CFrame=roof.CFrame*CFrame.Angles(-side*.32,0,0)
   furnitureDetail(part,"Cross beam",Vector3.new(9.4,.4,.42),Vector3.new(0,5.9,side*3.4),trim,Enum.Material.WoodPlanks)
  end
  local sign=furnitureDetail(part,"Gathering hall sign",Vector3.new(4,.85,.15),Vector3.new(0,4.65,-3.7),trim,Enum.Material.WoodPlanks)
  local gui=Instance.new("SurfaceGui");gui.Face=Enum.NormalId.Front;gui.Parent=sign
  local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1;label.TextColor3=Color3.fromRGB(238,218,168);label.TextScaled=true;label.Font=Enum.Font.Garamond;label.Text="GATHERING HALL";label.Parent=gui
 elseif record.type=="stockpile_shed" then
  -- The low solid bin is the authoritative component. The canopy is cosmetic;
  -- do not count it as habitation or allow its decoration to obstruct routes.
  local timber=Color3.fromRGB(126,89,54); local trim=Color3.fromRGB(83,57,37)
  for _,x in ipairs({-3.7,3.7}) do for _,z in ipairs({-2.7,2.7}) do
   furnitureDetail(part,"Canopy post",Vector3.new(0.28,4.1,0.28),Vector3.new(x,2.65,z),timber,Enum.Material.WoodPlanks)
  end end
  furnitureDetail(part,"Weather canopy",Vector3.new(8.6,0.35,6.6),Vector3.new(0,4.8,0),trim,Enum.Material.WoodPlanks)
  for _,x in ipairs({-1.35,1.35}) do furnitureDetail(part,"Bin divider",Vector3.new(0.16,0.65,5.8),Vector3.new(x,1.25,0),timber,Enum.Material.WoodPlanks) end
  furnitureDetail(part,"Front rail",Vector3.new(8,0.4,0.18),Vector3.new(0,1.15,2.9),timber,Enum.Material.WoodPlanks)
 elseif record.type=="chest" then
  furnitureDetail(part,"Lid",Vector3.new(3.1,0.16,2.1),Vector3.new(0,0.9,0),Color3.fromRGB(151,111,67),Enum.Material.WoodPlanks)
  furnitureDetail(part,"Latch",Vector3.new(0.35,0.35,0.1),Vector3.new(0,0.3,-1.04),Color3.fromRGB(84,78,65),Enum.Material.Metal)
  ornamentVisual(record,part)
 elseif record.type=="garden_bed" then
  for i=1,4 do
   local crop=furnitureDetail(part,"Crop"..i,Vector3.new(0.65,0.8,0.65),Vector3.new(i%2==0 and 1 or -1,0.55,i>2 and 1 or -1),Color3.fromRGB(89,157,62),Enum.Material.Grass)
   crop.Transparency=1
   for _,side in ipairs({-1,1}) do
    local leaf=furnitureDetail(crop,"Leaf"..side,Vector3.new(.3,.08,.2),Vector3.zero,crop.Color,Enum.Material.Grass)
    leaf.Shape=Enum.PartType.Ball;leaf.Transparency=1
   end
   local berry=furnitureDetail(crop,"Fruit",Vector3.new(.25,.26,.25),Vector3.zero,crop.Color,Enum.Material.SmoothPlastic)
   berry.Shape=Enum.PartType.Ball;berry.Transparency=1
  end
 end
 if record.type=="stockpile_shed" or record.type=="gathering_hall" then for _,child in ipairs(part:GetChildren()) do if child:IsA("BasePart") then child.Transparency=(1-record.progress)*0.7 end end end
 if record.design and record.type=="wide_roof" then
  local v=Vector3.new;local rgb=Color3.fromRGB
  local style=record.design%10
  local tile=({rgb(62,113,89),rgb(171,78,52),rgb(51,95,139)})[style]
  local oak=rgb(80,50,38);local brass=rgb(231,177,87)
  local function detail(n,size,offset,tint,mat)
   return furnitureDetail(part,n,size,offset,tint,mat or Enum.Material.WoodPlanks)
  end
  part:SetAttribute("Homestead",record.design)
  for _,d in ipairs({-1,1}) do
   detail("Fascia",v(8.8,.4,.34),v(0,0,d*4.08),oak)
  end
  if style==1 then
   for k=1,4 do detail("Green shingle",v(10-k*1.75,.52,8.55),v(0,k*.5,0),tile) end
   detail("Ridge",v(.44,.32,8.8),v(0,2.38,0),brass)
  elseif style==2 then
   for k=1,3 do detail("Clay tile",v(8.75,.55,8.8-k*1.55),v(0,k*.5,-k*.76),tile) end
   detail("Chimney",v(1,2.8,1),v(-2.45,1.6,-2.4),rgb(98,87,80),Enum.Material.Slate)
   detail("Chimney cap",v(1.32,.3,1.32),v(-2.45,3,-2.4),oak)
  else
   detail("Blue eaves",v(8.8,.4,8.8),v(0,.36,0),tile)
   detail("Clerestory",v(5,.75,5),v(0,.92,0),brass)
   detail("Upper eaves",v(6,.4,6),v(0,1.48,0),tile)
   detail("Crown",v(3,.4,3),v(0,1.88,0),tile)
  end
  if record.design>=20 then
   for j=-3,3 do
    detail("Guild pennant",v(1,.85,.15),v(j,-.55,4.14),j%2==0 and brass or tile)
   end
  end
  detail("Lantern",v(.42,.68,.42),v(2.6,-.59,4.14),rgb(255,195,95),Enum.Material.Neon)
 end
 updateSolid(record,part)
	return part
end

local function refreshVisual(record)
 if isRoof(record.type) then Construction.queueRoofSkin() end
	local part = visuals[record.id]
	if not part or not part.Parent then
		part = buildVisual(record)
	end
	if part then
		part.CFrame = componentCFrame(record)
		part.Transparency = (1 - record.progress) * 0.7
		part:SetAttribute("Progress", record.progress)
        applyMaterial(record,part)
        if record.type=="stockpile_shed" or record.type=="gathering_hall" then for _,child in ipairs(part:GetChildren()) do if child:IsA("BasePart") then child.Transparency=(1-record.progress)*0.7 end end end
		updateSolid(record,part)
	end
end

local function destroyVisual(id)
 if visuals[id] and visuals[id]:GetAttribute("RoofRun") then Construction.queueRoofSkin() end
	pendingSolid[id]=nil
	local part = visuals[id]
	if part then
		part:Destroy()
		visuals[id] = nil
	end
end

-- Door movement uses authoritative state; no material transactions.
function Construction.setDoor(id,open,occupants,automatic)
 local r,p=components[id],visuals[id]
 if not r or not isDoor(r.type) or r.progress<1 or not p then return false,"Aim at a completed door" end
 if type(open)~="boolean" then return false,"Invalid door state" end
 if not automatic and open then r.autoDoorTick=nil end
 if (r.doorOpen==true)==open then return true,open and "Door open" or "Door closed" end
 if not open then
  for _,pos in ipairs(occupants or {}) do if doorwayNear(r,pos,3.45) then return false,"Doorway occupied" end end
  for _,player in ipairs(Players:GetPlayers()) do
   local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
   if root and doorwayNear(r,root.Position,3.45) then return false,"Doorway occupied" end
  end
 end
 if not open then r.autoDoorTick=nil end
 r.doorOpen=open; updateSolid(r,p); return true,open and "Door opened" or "Door closed"
end
function Construction.serviceDoors(actors,tick)
 local positions={}; for _,a in ipairs(actors) do table.insert(positions,a.position) end
 local opened,closed=0,0
 for _,kind in ipairs({"door_wall","grand_door","tall_door"}) do
 for id,r in pairs(typeIds[kind] or {}) do
  if isDoor(r.type) and validProgress(r) and r.progress>=1 then
   local approaching=false
   for _,a in ipairs(actors) do if a.autonomous and a.moving and (doorwayNear(r,a.position,3.4) or a.target and doorwayNear(r,a.position,9) and navDoorCross(r,a.position,a.target,.85)) then approaching=true; break end end
   if approaching then
    if not r.doorOpen then local ok=Construction.setDoor(id,true,positions,true); if ok then r.autoDoorTick=tick; opened+=1 end
    elseif r.autoDoorTick then r.autoDoorTick=tick end
   elseif r.autoDoorTick and tick-r.autoDoorTick>=16 then
    local ok=Construction.setDoor(id,false,positions,true); if ok then r.autoDoorTick=nil; closed+=1 end
   end
  end
 end
 end
 return opened,closed
end

-- ---- Type registry ----

function Construction.registerComponentType(name, def)
	assert(type(name) == "string" and name ~= "", "component type name required")
	assert(typeof(def.size) == "Vector3", name .. ": size Vector3 required")
	assert(type(def.cost) == "table", name .. ": cost table required")
	assert(type(def.durability) == "number", name .. ": durability required")
	local copy = {}
	for k, v in pairs(def) do copy[k] = v end
	copy.key = name
	local affected={}; for id,rec in pairs(typeIds[name] or {}) do affected[#affected+1]=rec end
	for _,rec in ipairs(affected) do indexRemove(rec.id) end
	componentTypes[name] = copy
	for _,rec in ipairs(affected) do indexAdd(rec) end
	return true
end

function Construction.getComponentType(name)
	return componentTypes[name]
end

function Construction.getComponentTypes()
	local names = {}
	for name in pairs(componentTypes) do table.insert(names, name) end
	table.sort(names)
	return names
end

-- ---- Resource provider (injected by host; module owns no resources) ----

-- The provider routes every component cost to whoever is building: it
-- receives the actor so a host can charge the correct settlement,
-- household or individual inventory. canConsume(cost, actor) /
-- consume(cost, actor) — the actor may be nil for world-built pieces.

function Construction.setResourceProvider(provider)
	assert(type(provider) == "table" and type(provider.canConsume) == "function" and type(provider.consume) == "function",
		"resource provider needs canConsume(cost) and consume(cost)")
	resourceProvider = provider
end

function Construction.setSiteValidator(validator) siteValidator=validator end
function Construction.setWorldRange(range) if type(range)=="number" and range>0 then WORLD_RANGE=range end end

-- ---- Placement validation ----

-- Validates a prospective placement WITHOUT mutating anything.
-- Returns (ok, reason, support). opts: { ignoreId } to exclude a component
-- (used by rotation checks).
local function validatePlacementInView(typeName, position, rotationY, opts, view, previewPlant)
	opts = opts or {}
	local def = componentTypes[typeName]
	if not def then return false, "unknown component type: " .. tostring(typeName) end
	if typeof(position) ~= "Vector3" then return false, "position must be a Vector3" end
	if not (math.abs(position.X) < math.huge and math.abs(position.Y) < math.huge and math.abs(position.Z) < math.huge) then return false, "invalid position" end
	if rotationY ~= nil and (type(rotationY) ~= "number" or not (math.abs(rotationY) < math.huge)) then return false, "invalid rotation" end

	if componentCount+(view and #view or 0) >= MAX_COMPONENTS and not (opts.ignoreId and components[opts.ignoreId]) then return false, "technical component capacity reached (" .. MAX_COMPONENTS .. ")" end

	if math.sqrt(position.X ^ 2 + position.Z ^ 2) > WORLD_RANGE then
		return false, "outside world range"
	end

	local rot = rotationY or 0
	if math.abs(rot % SNAP_DEGREES) > 0.001 and math.abs((rot % SNAP_DEGREES) - SNAP_DEGREES) > 0.001 then
		return false, string.format("rotation must snap to %d degree increments", SNAP_DEGREES)
	end

	local probe = {
		id = opts.ignoreId,
		type = typeName,
		position = position,
		rotationY = rot,
	}
	local box = aabb(probe)
	if not box then return false, "invalid component geometry" end
	if def.architecturalRole and not architecturalClearance(probe,box,view) then return false,"architectural component clips existing geometry" end

	-- Local broad phase, exact overlap narrow phase.
	for id, other in pairs(viewRecords(box,0,view)) do
		if id ~= opts.ignoreId then
			local otherBox = aabb(other)
				if otherBox and boxesOverlap(box, otherBox, OVERLAP_TOLERANCE) then
    local wallA=isWall(typeName)
    local otherWall=isWall(other.type)
    local ox=math.min(box.maxX,otherBox.maxX)-math.max(box.minX,otherBox.minX)
    local oz=math.min(box.maxZ,otherBox.maxZ)-math.max(box.minZ,otherBox.minZ)
    local corner=wallA and otherWall and rot%180~=other.rotationY%180 and ox<=0.51 and oz<=0.51 and math.abs(box.minY-otherBox.minY)<=0.12 and math.abs(box.maxY-otherBox.maxY)<=0.12
    if corner and (isDoor(typeName) or isDoor(other.type)) then
     local alongA=rot%180==0 and math.abs(position.X-other.position.X) or math.abs(position.Z-other.position.Z)
     local alongB=other.rotationY%180==0 and math.abs(position.X-other.position.X) or math.abs(position.Z-other.position.Z)
     corner=alongA>=def.size.X/2-0.51 and alongB>=componentTypes[other.type].size.X/2-0.51
    end
    -- Timber wall ends can join a vertical post; permit only the small
    -- intentional end joint, never a wall through the middle of a post.
    local postJoint=false
    if (wallA and isPost(other.type)) or (otherWall and isPost(typeName)) then
     local wp,pp,wr
     if wallA then wp,pp,wr=position,other.position,rot else wp,pp,wr=other.position,position,other.rotationY end
     local along=wr%180==0 and math.abs(wp.X-pp.X) or math.abs(wp.Z-pp.Z)
     local half=(wallA and def or componentTypes[other.type]).size.X/2
     local across=wr%180==0 and math.abs(wp.Z-pp.Z) or math.abs(wp.X-pp.X)
     postJoint=along>=half-0.51 and along<=half+0.5 and across<=0.75 and ox<=1.01 and oz<=1.01
    end
    if not corner and not postJoint then return false, "overlaps component " .. id .. " (" .. other.type .. ")" end
			end
		end
	end

	if siteValidator then local ok,reason=siteValidator(box,previewPlant,typeName); if not ok then return false,reason end end
 if isFloor(typeName) and def.size.X>=8 then
  -- Wide ground slabs must not bridge voids by a center-point test alone.
  local centerGround=groundHeightAt(position.X,position.Z,box.minY)
  if def.groundOnly or (centerGround and math.abs(box.minY-centerGround)<=GROUND_TOLERANCE) then
   for _,x in ipairs({box.minX+0.5,position.X,box.maxX-0.5}) do for _,z in ipairs({box.minZ+0.5,position.Z,box.maxZ-0.5}) do
    local gy=groundHeightAt(x,z,box.minY); if not gy or math.abs(gy-box.minY)>GROUND_TOLERANCE then return false,"wide foundation needs level ground at corners" end
   end end
  end
 end
	-- Sample the visible surface for the new aboveground slabs, not only the center.
 if def.large and isFloor(typeName) then
  for ix=0,5 do for iz=0,5 do
   local x=box.minX+0.5+(box.maxX-box.minX-1)*ix/5; local z=box.minZ+0.5+(box.maxZ-box.minZ-1)*iz/5
   local y=groundHeightAt(x,z); if y and y>box.maxY+0.1 then return false,"Terrain protrudes through slab; prepare ground first" end
  end end
 end
 -- Support check
	if def.groundOnly then
		local groundY = groundHeightAt(position.X, position.Z,box.minY)
		if not groundY then return false, "no ground found below position" end
		if math.abs(box.minY - groundY) > GROUND_TOLERANCE then
			return false, "foundations must rest directly on the terrain"
		end
	else
		local support = findSupport(def, probe, box, opts.ignoreId,view)
		if not support then
			return false, "no support: not grounded and no complete component to rest on"
			end
		return true, "ok", support
	end
	return true, "ok", "ground"
end

-- Public authority never accepts synthetic supports from a caller.
function Construction.validatePlacement(typeName,position,rotationY,opts)
 return validatePlacementInView(typeName,position,rotationY,opts,nil)
end
-- Hypothesis only. No placement, debit, or world mutation; ordinary validation remains authoritative.
function Construction.previewAfterPlantRemoval(typeName,position,rotationY,plant)
 if not plant then return false,"No plant" end
 return validatePlacementInView(typeName,position,rotationY,nil,nil,plant)
end
-- A bounded sequential prediction. Only the returned private records are synthetic.
-- Geometry uses the same overlap/support/terrain/site tests as actual placement.
-- This is NOT a payment, permission, structural load, or native movement guarantee.
function Construction.previewSequence(steps)
 if type(steps)~="table" or #steps==0 or #steps>8 then return false,"invalid preview size" end
 local view={}
 for i,step in ipairs(steps) do
  local ok,why=validatePlacementInView(step.type,step.position,step.rotationY or 0,nil,view)
  if not ok then return false,why,i end
  view[#view+1]={id=-i,type=step.type,position=step.position,rotationY=step.rotationY or 0,progress=1,connections={}}
 end
 return true,view
end

-- Longer, bounded access hypothesis. Existing unfinished blocks may be
-- virtually completed only for prediction, never for actual support/payment.
-- Test body headroom at a proposed tread without pretending its support
-- already exists. Support/placement is checked separately in the preview.
function Construction.accessHeadroom(point,radius)
 for _,box in ipairs(Construction.navigationBoxes(point,point,radius,true)) do
  if navContains(box,point) then return false end
 end
 return true
end
function Construction.previewAccessSequence(steps)
 if type(steps)~="table" or #steps==0 or #steps>21 then return false,"invalid access preview size" end
 local view={}; local seen={}
 for i,step in ipairs(steps) do
  if step.type~="wooden_step" then return false,"not an access component" end
  local id=step.completeId
  if id then
   local rec=components[id]
   if seen[id] or not rec or rec.type~=step.type or validProgress(rec) and rec.progress>=1 or (rec.position-step.position).Magnitude>0.01 or rec.rotationY~=step.rotationY then return false,"changed unfinished step" end
   seen[id]=true
  end
  local ok,why=validatePlacementInView(step.type,step.position,step.rotationY,id and {ignoreId=id} or nil,view)
  if not ok then return false,why,i end
  view[#view+1]={id=id or -i,type=step.type,position=step.position,rotationY=step.rotationY,progress=1,connections={}}
 end
 return true
end

-- S4: snap to completed component faces, or to a ground grid. No templates.
function Construction.snapPlacement(typeName, hitPosition, normal, targetId, rotationY)
 local def=componentTypes[typeName]; if not def then return nil,"Unknown component" end
 local rot=rotationY or 0
 local sx,sy,sz=def.size.X,def.size.Y,def.size.Z
 if rot%180~=0 then sx,sz=sz,sx end
 local candidates={}
 local function add(x,y,z)
  table.insert(candidates,Vector3.new(x,y,z))
 end
 local target=targetId and components[targetId]
 if not target then
  local x=math.floor(hitPosition.X*2+0.5)/2; local z=math.floor(hitPosition.Z*2+0.5)/2
  local y=normal.Y>0.5 and groundHeightAt(x,z,hitPosition.Y); if y then add(x,y+sy/2,z) end
 elseif target.progress>=1 then
  local b=aabb(target); local cx,cz=target.position.X,target.position.Z
  local function clamp(v,lo,hi) if lo>hi then return (lo+hi)/2 end; return math.clamp(v,lo,hi) end
  local function nearGrid(v,base) return base+math.floor((v-base)*2+0.5)/2 end
  local x=clamp(nearGrid(hitPosition.X,cx),b.minX+sx/2,b.maxX-sx/2)
  local z=clamp(nearGrid(hitPosition.Z,cz),b.minZ+sz/2,b.maxZ-sz/2)
  if isWall(typeName) and isWall(target.type) and rot%180==target.rotationY%180 then
   if rot%180==0 then add(b.minX-sx/2,b.minY+sy/2,cz); add(b.maxX+sx/2,b.minY+sy/2,cz)
   else add(cx,b.minY+sy/2,b.minZ-sz/2); add(cx,b.minY+sy/2,b.maxZ+sz/2)
    add(b.minX-sx/2,b.minY+sy/2,z); add(b.maxX+sx/2,b.minY+sy/2,z)
    add(x,b.minY+sy/2,b.minZ-sz/2); add(x,b.minY+sy/2,b.maxZ+sz/2) end
  end
  if normal.Y>0.5 then
   -- Walls and posts sit on the perimeter of a floor, not randomly in its center.
   if isFloor(target.type) and isWall(typeName) then
    if sx>sz then add(x,b.maxY+sy/2,b.minZ+sz/2); add(x,b.maxY+sy/2,b.maxZ-sz/2)
    else add(b.minX+sx/2,b.maxY+sy/2,z); add(b.maxX-sx/2,b.maxY+sy/2,z) end
   elseif isFloor(target.type) and isPost(typeName) then
    for _,xx in ipairs({b.minX+sx/2,b.maxX-sx/2}) do for _,zz in ipairs({b.minZ+sz/2,b.maxZ-sz/2}) do add(xx,b.maxY+sy/2,zz) end end
   elseif isRoof(typeName) and isWall(target.type) then
    -- A roof edge rests on the wall, extending towards the side actually aimed at.
    if b.maxX-b.minX>b.maxZ-b.minZ then
     local sign=hitPosition.Z>=cz and 1 or -1
     add(x,b.maxY+sy/2,cz+sign*math.max(0,sz/2-(b.maxZ-b.minZ)/2))
    else
     local sign=hitPosition.X>=cx and 1 or -1
     add(cx+sign*math.max(0,sx/2-(b.maxX-b.minX)/2),b.maxY+sy/2,z)
    end
   else add(x,b.maxY+sy/2,z); add(cx,b.maxY+sy/2,cz) end
   -- Adjacent floor tiles and roof sections can share a level and edge.
   if ((isFloor(typeName) and isFloor(target.type)) or (isRoof(typeName) and isRoof(target.type))) then
    add(b.minX-sx/2,b.minY+sy/2,cz); add(b.maxX+sx/2,b.minY+sy/2,cz)
    add(cx,b.minY+sy/2,b.minZ-sz/2); add(cx,b.minY+sy/2,b.maxZ+sz/2)
   end
   if isRoof(typeName) and not isWall(target.type) then
    add(cx-sx/2+0.25,b.maxY+sy/2,cz); add(cx+sx/2-0.25,b.maxY+sy/2,cz)
    add(cx,b.maxY+sy/2,cz-sz/2+0.25); add(cx,b.maxY+sy/2,cz+sz/2-0.25)
   end
  else
   if isRoof(typeName) and isWall(target.type) and hitPosition.Y>=b.maxY-1 then
    if b.maxX-b.minX>b.maxZ-b.minZ then add(cx,b.maxY+sy/2,cz+(normal.Z>=0 and 1 or -1)*math.max(0,sz/2-(b.maxZ-b.minZ)/2))
    else add(cx+(normal.X>=0 and 1 or -1)*math.max(0,sx/2-(b.maxX-b.minX)/2),b.maxY+sy/2,cz) end
   end
   if math.abs(normal.X)>=math.abs(normal.Z) then
    add(normal.X<0 and b.minX-sx/2 or b.maxX+sx/2,b.minY+sy/2,z)
    add(normal.X<0 and b.minX-sx/2 or b.maxX+sx/2,b.maxY-sy/2,z)
   else
    add(x,b.minY+sy/2,normal.Z<0 and b.minZ-sz/2 or b.maxZ+sz/2)
    add(x,b.maxY-sy/2,normal.Z<0 and b.minZ-sz/2 or b.maxZ+sz/2)
   end
   -- Furniture or a wall can rest on adjacent ground rather than float alongside a surface.
   local first=candidates[1]; if first then local gy=groundHeightAt(first.X,first.Z,first.Y-sy/2); if gy then add(first.X,gy+sy/2,first.Z) end end
  end
 end
 local best,bestScore,first,reason=nil,math.huge,nil,"No usable snap point"
 for _,v in ipairs(candidates) do
  local score=(v- hitPosition).Magnitude
  -- A matching floor or roof aimed near the rim should extend the existing
  -- surface instead of stacking a duplicate above the tile under the cursor.
  if target and ((isFloor(typeName) and isFloor(target.type)) or (isRoof(typeName) and isRoof(target.type))) then
   local box=aabb(target)
   local edge=math.min(math.abs(hitPosition.X-box.minX),math.abs(hitPosition.X-box.maxX),math.abs(hitPosition.Z-box.minZ),math.abs(hitPosition.Z-box.maxZ))
   if edge<1.6 and math.abs(v.Y-sy/2-box.minY)<.05 then score-=math.max(sx,sz) end
  end
  if not first or score<first.score then first={pos=v,score=score} end
  local ok,why=Construction.validatePlacement(typeName,v,rot)
  if ok and score<bestScore then best,bestScore=v,score elseif not ok then reason=why end
 end
 if best then return best,"ok",true end
 return first and first.pos or nil,reason,false
end

-- ---- Core operations ----

-- Places a new component. actor may be a Person, a player record, or nil
-- (world-built). opts: { tick, initialProgress }.
-- Capture exact receipts. Prepared kits prove a kit was spent, not its composition.
function Construction.paymentEvidence(receipt,prepared,tick)
 if type(receipt)~="table" or type(receipt.personal)~="table" or type(receipt.communal)~="table" then return nil end
 local row={personal={},communal={},prepared=prepared==true,tick=tick or 0}
 for _,side in ipairs({"personal","communal"}) do
  for k,n in pairs(receipt[side]) do
   if type(k)~="string" or type(n)~="number" or n~=n or n<0 or n>=math.huge or n%1~=0 then return nil end
   if n>0 then row[side][k]=n end
  end
 end
 if type(receipt.payer)=="string" and #receipt.payer<=256 then row.payer=receipt.payer end
 if type(receipt.settlement)=="string" or type(receipt.settlement)=="number" then row.settlement=receipt.settlement end
 return row
end
-- Bounded transaction evidence, not a title chain. Never reconstruct missing events.
function Construction.copyInvestmentReceipt(pay)
 if pay==false then return false end
 if type(pay)~="table" or type(pay.tick)~="number" or pay.tick~=pay.tick or pay.tick<0 or pay.tick>=math.huge then return nil end
 local r=Construction.paymentEvidence(pay,pay.prepared,pay.tick)
 if not r or (pay.payer~=nil and r.payer~=pay.payer) then return nil end
 if type(r.settlement)=="number" and (r.settlement~=r.settlement or math.abs(r.settlement)==math.huge) then return nil end
 return r
end
function Construction.copyInvestmentHistory(history)
 if type(history)~="table" or history.version~=1 or (history.origin~="placement" and history.origin~="legacy") or type(history.events)~="table" then return nil end
 local omitted=history.omitted
 if type(omitted)~="number" or omitted~=omitted or omitted<0 or omitted%1~=0 or omitted>=1e12 or #history.events>16 then return nil end
 local copy={version=1,origin=history.origin,omitted=omitted,events={}}
 local count=0
 for k,e in pairs(history.events) do
  count=count+1
  if type(k)~="number" or k%1~=0 or k<1 or k>#history.events or type(e)~="table" or (e.kind~="placement" and e.kind~="repair" and e.kind~="upgrade") then return nil end
  if e.kind=="placement" and (history.origin~="placement" or omitted~=0 or k~=1) then return nil end
  if history.origin=="placement" and omitted==0 and k==1 and e.kind~="placement" then return nil end
  local receipt=false
  if e.receipt~=false then
   if type(e.receipt)~="table" then return nil end
   local tick=e.receipt.tick
   if type(tick)~="number" or tick~=tick or tick<0 or tick>=math.huge then return nil end
   receipt=Construction.paymentEvidence(e.receipt,e.receipt.prepared,tick)
   if not receipt or (e.receipt.payer~=nil and receipt.payer~=e.receipt.payer) then return nil end
  end
  copy.events[k]={kind=e.kind,receipt=receipt}
 end
 if count~=#history.events or (history.origin=="placement" and count==0) or (omitted>0 and count~=16) then return nil end
 if history.baseline~=nil then
  local b=history.baseline
  if history.origin~="legacy" or type(b)~="table" or type(b.afterEvents)~="number" or b.afterEvents<0 or b.afterEvents%1~=0 or b.afterEvents>omitted+count then return nil end
  copy.baseline={afterEvents=b.afterEvents}
  for _,k in ipairs({"placement","upgrade","repair"}) do
   local pay=Construction.copyInvestmentReceipt(b[k]); if pay==nil then return nil end
   copy.baseline[k]=pay
  end
 end
 if history.evicted~=nil then
  local e=history.evicted
  if type(e)~="table" or type(e.covered)~="number" or e.covered%1~=0 or e.covered<1 or e.covered>omitted or type(e.contributors)~="table" or #e.contributors>32 or type(e.communal)~="boolean" or type(e.unattributed)~="boolean" or type(e.overflow)~="boolean" then return nil end
  local list={}; local n=0
  for k,v in pairs(e.contributors) do
   if type(k)~="number" or k%1~=0 or k<1 or k>#e.contributors or type(v)~="string" or #v==0 or #v>256 then return nil end
   n=n+1; list[k]=v
  end
  if n~=#e.contributors or (e.overflow and n~=32) then return nil end
  for i=2,n do if list[i]<=list[i-1] then return nil end end
  copy.evicted={covered=e.covered,contributors=list,communal=e.communal,unattributed=e.unattributed,overflow=e.overflow}
 end
 return copy
end
-- Preserve the receipts actually present before the first new legacy mutation.
-- afterEvents counts existing 080 events; this is not a fabricated transaction.
function Construction.captureLegacyInvestment(record)
 local h=record.investmentHistory
 if h and (h.origin~="legacy" or h.baseline) then return end
 if not h then h={version=1,origin="legacy",omitted=0,events={}}; record.investmentHistory=h end
 local function snapshot(pay) return Construction.copyInvestmentReceipt(pay) or false end
 h.baseline={afterEvents=h.omitted+#h.events,placement=snapshot(record.payment),upgrade=snapshot(record.upgradePayment),repair=snapshot(record.repairPayment)}
end
function Construction.summarizeEvictedInvestment(history,event)
 local e=history.evicted
 if not e then e={covered=0,contributors={},communal=false,unattributed=false,overflow=false}; history.evicted=e end
 e.covered=e.covered+1
 local p=event.receipt
 if not p then e.unattributed=true; return end
 if next(p.communal) then e.communal=true end
 local payer=p.payer
 if type(payer)~="string" or payer=="" then e.unattributed=true; return end
 for _,v in ipairs(e.contributors) do if v==payer then return end end
 if #e.contributors>=32 then e.overflow=true; return end
 e.contributors[#e.contributors+1]=payer; table.sort(e.contributors)
end
function Construction.recordInvestment(record,kind,receipt)
 local history=record.investmentHistory
 if not history then history={version=1,origin=kind=="placement" and "placement" or "legacy",omitted=0,events={}}; record.investmentHistory=history end
 local evidence=receipt and Construction.paymentEvidence(receipt,receipt.prepared,receipt.tick) or false
 if #history.events>=16 then Construction.summarizeEvictedInvestment(history,table.remove(history.events,1)); history.omitted=history.omitted+1 end
 history.events[#history.events+1]={kind=kind,receipt=evidence or false}
end
function Construction.investmentEvidence(id)
 local r=components[id]; if not r then return nil,"Missing component" end
 local h=r.investmentHistory and Construction.copyInvestmentHistory(r.investmentHistory) or nil
 if r.investmentHistory and not h then return nil,"Invalid investment history" end
 h=h or {version=1,origin="legacy",omitted=0,events={}}
 local function receipt(pay) return pay and Construction.paymentEvidence(pay,pay.prepared,pay.tick) or nil end
 local incomplete=h.origin=="legacy" or h.omitted>0
 local communal,unattributed=false,false; local payers={}
 local function examine(pay)
  if not pay then incomplete=true; unattributed=true; return end
  if type(pay.payer)=="string" and pay.payer~="" then payers[pay.payer]=true else unattributed=true; incomplete=true end
  if next(pay.communal) then communal=true end
  if not next(pay.personal) and not next(pay.communal) then incomplete=true end
 end
 for _,e in ipairs(h.events) do examine(e.receipt) end
 if h.baseline then
  for _,k in ipairs({"placement","upgrade","repair"}) do local pay=h.baseline[k]; if pay then examine(pay) end end
 end
 if h.evicted then
  for _,payer in ipairs(h.evicted.contributors) do payers[payer]=true end
  communal=communal or h.evicted.communal; unattributed=unattributed or h.evicted.unattributed
 end
 local latest={placement=receipt(r.payment),upgrade=receipt(r.upgradePayment),repair=receipt(r.repairPayment)}
 for _,pay in pairs(latest) do examine(pay) end
 if not latest.placement then incomplete=true end
 local contributors={}; for payer in pairs(payers) do contributors[#contributors+1]=payer end; table.sort(contributors)
 return {id=id,incarnation=r.incarnation,history=h,latest=latest,contributors=contributors,communalObserved=communal,unattributedObserved=unattributed,historyIncomplete=incomplete,authorityEstablished=false,permissionGranted=false}
end
-- Exact bounded comparison stamp for diagnostic evidence only, not authentication.
-- No timestamp or routine weather wear is included; exact rollback can replay it.
function Construction.investmentStamp(id)
 local evidence,why=Construction.investmentEvidence(id)
 if not evidence then return nil,why end
 local r=components[id]
 local chunks={}; local bytes=0
 local function add(s)
  bytes=bytes+#s; if bytes>65536 then error("Investment evidence exceeds review limit") end
  chunks[#chunks+1]=s
 end
 local function encode(v,depth)
  if depth>12 then error("Investment evidence too deep") end
  local t=type(v)
  if t=="string" then add("s"..#v..":"..v)
  elseif t=="number" then if v~=v or math.abs(v)==math.huge then error("Invalid evidence number") end; add("n"..string.format("%.17g",v)..";")
  elseif t=="boolean" then add(v and "T" or "F")
  elseif t=="table" then
   local keys={}; for k in pairs(v) do if type(k)~="string" and type(k)~="number" then error("Invalid evidence key") end; keys[#keys+1]=k end
   table.sort(keys,function(a,b) if type(a)~=type(b) then return type(a)<type(b) end; return a<b end)
   add("{"); for _,k in ipairs(keys) do encode(k,depth+1); encode(v[k],depth+1) end; add("}")
  else error("Invalid evidence value") end
 end
 local ok,err=pcall(encode,{evidence=evidence,materialTier=r.materialTier or "original"},0)
 if not ok then return nil,tostring(err) end
 return table.concat(chunks)
end
-- Narrow operational authority from original personal placement evidence.
-- Not a title, inheritance, grant, or general authority over a dwelling.
function Construction.personalPlacement(actor,record)
 local key=actor and actor.identityKey
 if type(key)~="string" or key=="" or not record then return false end
 local pay=record.payment
 if type(pay)~="table" then return false end
 local proof=Construction.copyInvestmentReceipt(pay)
 return proof~=nil and proof~=false and proof.payer==key and next(proof.personal)~=nil and next(proof.communal)==nil
end
function Construction.modificationAllowed(actor,id,kind)
 local r=components[id]
 if not Construction.personalPlacement(actor,r) then return false,"Personal placement payment not proven" end
 -- Maintenance preserves material; it does not extinguish competing interests.
 if kind=="repair" then return true end
 if kind~="upgrade" and kind~="remove" then return false,"Unknown modification" end
 local e=Construction.investmentEvidence(id)
 if not e or e.communalObserved or e.unattributedObserved then return false,"Mixed or unresolved investment requires explicit agreement" end
 for _,key in ipairs(e.contributors) do if key~=actor.identityKey then return false,"Another contributor has retained investment evidence" end end
 local h=e.history
 if h.evicted and h.evicted.overflow or h.omitted>0 and (not h.evicted or h.evicted.covered~=h.omitted) then return false,"Older contributor evidence is incomplete" end
 -- Legacy absence is not reconstructed; surviving valid personal payment
 -- supports the previous narrow operation unless conflicting evidence exists.
 for _,pay in ipairs({r.upgradePayment or {},r.repairPayment or {}}) do
  if type(pay)~="table" or (next(pay) and not Construction.personalPlacement(actor,{payment=pay})) then return false,"Unresolved later payment" end
 end
 return true
end
-- Server-only village plans. No remote accepts a position, recipe or component list.
function Construction.installPlan(actor,steps,cost,kind,tick)
 if not actor or not actor.inventory or not resourceProvider or #steps<1 or #steps>48 then return false,"Invalid plan" end
 local before={}
 for k,n in pairs(cost) do
  before[k]=actor.inventory[k] or 0
  if before[k]<n then return false,"Need "..n.." "..k end
 end
 local view={}
 for i,r in ipairs(steps) do
  local ok,why=validatePlacementInView(r.type,r.position,r.rotationY,nil,view)
  if not ok then return false,why end
  view[i]={id=-i,type=r.type,position=r.position,rotationY=r.rotationY,progress=1,connections={}}
 end
 for j,r in ipairs(steps) do
  local def=componentTypes[r.type]
  if Construction.placementGuard then
   local allowed,note=Construction.placementGuard(actor,r.type,r.position,r.rotationY,def)
   if not allowed then return false,note end
  end
  r.id=nextId+j-1;r.incarnation=Construction.newIncarnation()
  r.progress=1;r.durability=def.durability;r.creator=actor.name;r.connections={};r.createdAtTick=tick

 end
 if Construction.onAuthorizePlacementDebit then
  local allowed,note=Construction.onAuthorizePlacementDebit(actor,cost,kind)
  if not allowed then return false,note end
 end
 if not resourceProvider.canConsume(cost,actor) then return false,"Wood unavailable" end
 local function abort(reason)
  for _,r in ipairs(steps) do destroyVisual(r.id) end
  return false,reason
 end
 for _,r in ipairs(steps) do
  local made,v=pcall(buildVisual,r)
  if not made or not v or not v.Parent then return abort("Plan rendering failed") end
 end
 local paid,receipt=pcall(resourceProvider.consume,cost,actor)
 if not paid or not receipt then return abort("Payment failed") end
 -- One debit. Allocate whole units across the ordered components with the remainder on the final fixture.
 local remaining=table.clone(cost)
 for j,r in ipairs(steps) do
  local share={}
  for k,n in pairs(remaining) do
   local amount=j==#steps and n or math.floor(n/(#steps-j+1))
   if amount>0 then share[k]=amount;remaining[k]=n-amount end
  end
  r.payment={personal=share,communal={},settlement=actor.settlementId or "founding",tick=tick,prepared=false,payer=actor.identityKey}
  Construction.recordInvestment(r,"placement",r.payment)
  components[r.id]=r;indexAdd(r);nextId=nextId+1
 end
 if Construction.onPaidPlacement then pcall(Construction.onPaidPlacement,actor,steps[#steps],cost,before) end
 for _,r in ipairs(steps) do
  if Construction.autoContactJoints then pcall(Construction.linkCompletedContacts,r.id) end
  if Construction.onCompleted then pcall(Construction.onCompleted,r) end
  if Construction.onWorkCompleted then pcall(Construction.onWorkCompleted,actor,r,tick,0) end
 end
 return true,steps
end

function Construction.visualForPlan(id) return visuals[id] end
function Construction.placeComponent(actor, typeName, position, rotationY, opts)
	opts = opts or {}
	if componentCount>=MAX_COMPONENTS then return {success=false,reason="technical component capacity reached ("..MAX_COMPONENTS..")"} end
	local ok, reason, support = Construction.validatePlacement(typeName, position, rotationY, opts)
	if not ok then return { success = false, reason = reason } end

	local def = componentTypes[typeName]
 if Construction.placementGuard then
  local allowed,why=Construction.placementGuard(actor,typeName,position,rotationY or 0,def)
  if not allowed then return {success=false,reason=why or "Placement not authorized"} end
 end
	if not resourceProvider then
		return { success = false, reason = "no resource provider configured" }
	end
	local prepared=opts.prepared==true and actor and actor.inventory and (actor.inventory["kit_"..typeName] or 0)>0
	if opts.prepared and not prepared then return {success=false,reason="Need a crafted component in inventory"} end
	if not prepared and not resourceProvider.canConsume(def.cost, actor) then
		local parts = {}
		for resource, amount in pairs(def.cost) do
			table.insert(parts, amount .. " " .. resource)
		end
		table.sort(parts)
		return { success = false, reason = "insufficient resources: needs " .. table.concat(parts, ", ") }
	end
	local record = {
		id = nextId,
        incarnation = Construction.newIncarnation(),
		type = typeName,
		position = position,
		rotationY = (rotationY or 0) % 360,
		progress = math.clamp(opts.initialProgress or 0, 0, 1),
		durability = def.durability,
		creator = (actor and actor.name) or "world",
		connections = {},
		createdAtTick = opts.tick or 0,
	}
	-- Prepare a real physical result before spending. Never charge for a missing visual.
    local visualOk,visual=pcall(buildVisual,record)
    if not visualOk or not visual or not visual.Parent then destroyVisual(record.id); return {success=false,reason="Construction rendering failed; materials retained"} end
    -- Guard the original debit immediately before mutation, including prepared kits.
    -- The caller still owns validation, rendering, payment and registration.
    if Construction.onAuthorizePlacementDebit then
     local debitCost=prepared and {["kit_"..typeName]=1} or def.cost
     local checked,allowed,why=pcall(Construction.onAuthorizePlacementDebit,actor,debitCost,typeName)
     if not checked or allowed~=true then destroyVisual(record.id); return {success=false,reason=checked and (why or "Material payment not authorized") or "Material payment guard failed; materials retained"} end
    end
    local before,cost
    if Construction.onPaidPlacement and actor and actor.inventory then
     cost=prepared and {["kit_"..typeName]=1} or def.cost
     before={}; for k in pairs(cost) do before[k]=actor.inventory[k] or 0 end
    end
    local paid,materials
    if prepared then actor.inventory["kit_"..typeName]-=1; paid=true; materials={personal={["kit_"..typeName]=1},communal={},settlement=actor.settlementId or "founding"}
    else paid,materials=pcall(resourceProvider.consume,def.cost,actor) end
    if not paid or materials==false then destroyVisual(record.id); return {success=false,reason="Material transaction failed"} end
    if type(materials)=="table" then record.payment=Construction.paymentEvidence(materials,prepared,record.createdAtTick); if record.payment and actor and actor.identityKey then record.payment.payer=actor.identityKey end end
    Construction.recordInvestment(record,"placement",record.payment)
    nextId += 1
    components[record.id] = record
    indexAdd(record)
    if before and Construction.onPaidPlacement then
     local observed,err=pcall(Construction.onPaidPlacement,actor,record,cost,before)
     if not observed then warn("[Construction] Paid placement observation failed: "..tostring(err)) end
    end
    if record.progress>=1 and Construction.autoContactJoints then local linked,err=pcall(Construction.linkCompletedContacts,record.id); if not linked then warn("[Construction] Paid component retained; contact pass failed: "..tostring(err)) end end
    if record.progress>=1 and Construction.onCompleted then pcall(Construction.onCompleted,record) end
    if record.progress>=1 and Construction.onWorkCompleted and actor then pcall(Construction.onWorkCompleted,actor,record,opts.tick or 0,0) end
    return { success = true, id = record.id, support = support, materials = materials }
end

-- Personal material expenditure is irreversible surface work; no salvage credit.
-- The caller verifies supported physical contact and elapsed work before committing.
function Construction.decorateChest(actor,id,incarnation,style,tick)
 local r=components[id]; local inv=actor and actor.inventory
 if not r or r.incarnation~=incarnation or not Construction.validIncarnation(incarnation) or r.type~="chest" or r.progress<1 or r.ornamentStyle or not Construction.ornamentStyles[style] then return false end
 if not inv or not Construction.modificationAllowed(actor,id,"upgrade") then return false end
 local function available(n) return type(n)=="number" and n>=1 and n<math.huge and n%1==0 end
 if not available(inv.wood) or not available(inv.fiber) then return false end
 local candidate={type=r.type,progress=r.progress,payment=r.payment,ornamentStyle=style,ornamentBy=actor.identityKey,ornamentTick=tick}
 if not ornamentEvidence(candidate) then return false end
 local part=visuals[id]; if not part or not part.Parent then return false end
 local ok=pcall(ornamentVisual,candidate,part)
 if not ok then
  for _,child in ipairs(part:GetChildren()) do if string.sub(child.Name,1,12)=="HK Ornament " then child:Destroy() end end
  part:SetAttribute("OrnamentStyle",nil); part:SetAttribute("OrnamentBy",nil)
  return false
 end
 -- No yielding calls between final validation, visual preparation and payment.
 inv.wood=inv.wood-1; inv.fiber=inv.fiber-1
 r.ornamentStyle=style; r.ornamentBy=actor.identityKey; r.ornamentTick=tick
 return true
end
-- Material upgrades retain structural identity and exact geometry.
function Construction.upgradeMaterial(actor,id,material)
 local record=components[id]
 if not record or record.progress<1 then return {success=false,reason="Aim at a completed component"} end
 local allowed,why=Construction.modificationAllowed(actor,id,"upgrade"); if not allowed then return {success=false,reason=why} end
 local def=componentTypes[record.type]
 if not def or isDoor(record.type) or not def.supportsOthers or not def.cost.wood or record.materialTier=="stone" then return {success=false,reason="This component cannot be upgraded further"} end
 if material~=nil and material~="dressedStone" then return {success=false,reason="Unknown upgrade material"} end
 local rawCost=math.max(2,def.cost.wood*2)
 local cost=material=="dressedStone" and {dressedStone=math.ceil(rawCost/2)} or {stone=rawCost}
 local function carriedRefined()
  local n=actor and actor.inventory and actor.inventory.dressedStone
  return type(n)=="number" and n>=cost.dressedStone and n<math.huge and n%1==0
 end
 if material=="dressedStone" then
  if not carriedRefined() then return {success=false,reason="Need carried dressed stone"} end
 elseif not resourceProvider or not resourceProvider.canConsume(cost,actor) then return {success=false,reason="Need "..cost.stone.." stone"} end
 local oldTier,oldDurability=record.materialTier,record.durability
 record.materialTier="stone"; record.durability=def.durability*2
 local visualOk=pcall(refreshVisual,record)
 if not visualOk then record.materialTier=oldTier; record.durability=oldDurability; pcall(refreshVisual,record); return {success=false,reason="Upgrade visual failed; resources retained"} end
 local ok,receipt
 if material=="dressedStone" then
  -- The refined route is strictly personal; never fall back to a communal pool.
  ok=carriedRefined()
  if ok then
   actor.inventory.dressedStone=actor.inventory.dressedStone-cost.dressedStone
   receipt={personal={dressedStone=cost.dressedStone},communal={},settlement=actor.settlementId or "founding"}
  end
 else ok,receipt=pcall(resourceProvider.consume,cost,actor) end
 if not ok or receipt==false then record.materialTier=oldTier; record.durability=oldDurability; pcall(refreshVisual,record); return {success=false,reason="Upgrade payment failed"} end
 local evidence=Construction.paymentEvidence(receipt,false,0)
 Construction.captureLegacyInvestment(record)
 if evidence then evidence.payer=actor.identityKey; record.upgradePayment=evidence end
 Construction.recordInvestment(record,"upgrade",evidence)
 return {success=true,id=id,materials=receipt,durability=record.durability}
end
-- Rotates a placed component to a new snapped angle (re-validated).
function Construction.rotateComponent(id, rotationY)
	local record = components[id]
	if not record then return { success = false, reason = "no component " .. tostring(id) } end
	local newRot = (rotationY or 0) % 360
	local ok, reason = Construction.validatePlacement(record.type, record.position, newRot, { ignoreId = id })
	if not ok then return { success = false, reason = reason } end
	local oldRot=record.rotationY
 local before=componentTypes[record.type].supportsOthers and Construction.groundedSet({}) or nil
 indexRemove(id)
 record.rotationY=newRot
 indexAdd(record)
 if before then
  local after=Construction.groundedSet({})
  for supportedId in pairs(before) do if not after[supportedId] then indexRemove(id); record.rotationY=oldRot; indexAdd(record); return {success=false,reason="Rotation would remove structural support"} end end
 end
 refreshVisual(record)
	return { success = true, id = id, rotationY = newRot }
end

-- Advances construction progress toward completion (0..1).
function Construction.linkCompletedContacts(id)
 local a=components[id]; if not a or a.progress<1 then return end
 local box=aabb(a); local def=componentTypes[a.type]
 if not box or not def or a.type=="bed" or a.type=="workbench" or a.type=="garden_bed" or a.type=="chest" or a.type=="hearth" or a.type=="well" or a.type=="gathering_table" or a.type=="gathering_hall" then return end
 local ids={}; for otherId in pairs(localRecords(box,0.12)) do if otherId~=id then table.insert(ids,otherId) end end; table.sort(ids)
 for _,otherId in ipairs(ids) do
  local b=components[otherId]; local bb=b and aabb(b)
  if b and b.progress>=1 and bb and b.type~="bed" and b.type~="workbench" and b.type~="garden_bed" and b.type~="chest" and b.type~="hearth" and b.type~="well" and b.type~="gathering_table" and b.type~="gathering_hall" and boxesNear(box,bb,0.12) and not boxesOverlap(box,bb,0.1) then
   -- Use the existing verified connection API; a contact with no compatible joint remains only a contact.
   local ok,err=pcall(Construction.connectComponents,id,otherId,{kind="contact"})
   if not ok then warn("[Construction] Contact link "..id..":"..otherId.." failed: "..tostring(err)) end
  end
 end
end
function Construction.advanceProgress(id, amount, actor, tick)
	local record = components[id]
	if not record then return { success = false, reason = "no component " .. tostring(id) } end
	if type(amount) ~= "number" or amount~=amount or math.abs(amount)==math.huge or amount <= 0 then
		return { success = false, reason = "progress amount must be a positive number" }
	end
	local wasComplete=record.progress>=1
 local previous=record.progress
 record.progress=math.clamp(previous+amount,0,1)
 local ok,err=pcall(refreshVisual,record)
 if not ok then
  record.progress=previous
  pcall(refreshVisual,record)
  return {success=false,reason="Construction presentation failed; work progress retained",detail=tostring(err)}
 end
 if not wasComplete and record.progress>=1 and record.architecturalRole then
  local valid,why=validatePlacementInView(record.type,record.position,record.rotationY,{ignoreId=id},nil)
  if not valid then record.progress=previous;pcall(refreshVisual,record);return {success=false,reason="Architectural completion rejected: "..tostring(why)} end
 end
 if not wasComplete and record.progress>=1 then revision+=1; if Construction.revisionEvidenceEnabled then Construction.recordRevisionEvidence("construction",revision,"complete",record,aabb(record)) end; if Construction.autoContactJoints then local linked,err=pcall(Construction.linkCompletedContacts,id); if not linked then warn("[Construction] Completed component retained; contact pass failed: "..tostring(err)) end end; if Construction.onCompleted then pcall(Construction.onCompleted,record) end end
 if not wasComplete and record.progress>=1 and actor and Construction.onWorkCompleted then pcall(Construction.onWorkCompleted,actor,record,tick or 0,previous) end
	return { success = true, id = id, progress = record.progress }
end

-- Connects two components at their nearest connection points.
-- opts: { kind = "joint"|"rope"|custom string }.
function Construction.connectComponents(idA, idB, opts)
	opts = opts or {}
	local a = components[idA]
	local b = components[idB]
	if not a then return { success = false, reason = "no component " .. tostring(idA) } end
	if not b then return { success = false, reason = "no component " .. tostring(idB) } end
	if idA == idB then return { success = false, reason = "cannot connect a component to itself" } end

	for _, c in ipairs(a.connections) do
		if c.id == idB then
			return { success = false, reason = "components " .. idA .. " and " .. idB .. " are already connected" }
		end
	end

	local defA = componentTypes[a.type]
	local defB = componentTypes[b.type]
	if not defA or not defB then return { success = false, reason = "unknown component definition" } end
	local pointsA = defA.connectionPoints or { Vector3.zero }
	local pointsB = defB.connectionPoints or { Vector3.zero }
	local cfA = componentCFrame(a)
	local cfB = componentCFrame(b)

	-- Deterministically pick the closest point pair (lowest indices win ties)
	local bestA, bestB, bestDist = nil, nil, math.huge
	for ia, pa in ipairs(pointsA) do
		for ib, pb in ipairs(pointsB) do
			local d = (cfA:PointToWorldSpace(pa) - cfB:PointToWorldSpace(pb)).Magnitude
			if d < bestDist - 0.0001 then
				bestA, bestB, bestDist = ia, ib, d
			end
		end
	end
	if not bestA or bestDist > CONNECT_RANGE then
		return { success = false, reason = string.format("no connection points within %.1f studs (nearest: %.1f)", CONNECT_RANGE, bestDist or -1) }
	end

	local kind = opts.kind or "joint"
	table.insert(a.connections, { id = idB, kind = kind, point = bestA, targetPoint = bestB })
	table.insert(b.connections, { id = idA, kind = kind, point = bestB, targetPoint = bestA })
	return { success = true, a = idA, b = idB, kind = kind, distance = bestDist }
end

function Construction.disconnectComponents(idA, idB)
	local a = components[idA]
	local b = components[idB]
	if not a or not b then return { success = false, reason = "component missing" } end
	local removed = false
	for i = #a.connections, 1, -1 do
		if a.connections[i].id == idB then table.remove(a.connections, i); removed = true end
	end
	for i = #b.connections, 1, -1 do
		if b.connections[i].id == idA then table.remove(b.connections, i) end
	end
	if not removed then return { success = false, reason = "not connected" } end
	return { success = true }
end

-- Removes a component. Without opts.cascade it is refused while other
-- components still rely on it for support; with cascade, dependents come
-- down with it (deterministic: repeat until nothing is left unsupported).
function Construction.setRemovalGuard(fn) Construction.removalGuard=fn end
-- Ground reachability with a queue, each completed supported component
-- expands only to local adjacent candidates. No O(N^2) whole-world scan.
function Construction.groundedSet(ignore)
 local supported,queue={},{}
 for id,rec in pairs(components) do if not ignore[id] then
  local box=aabb(rec); local y=groundHeightAt(rec.position.X,rec.position.Z,box.minY)
  local mustRest=Construction.strictContact and (isRoof(rec.type) or rec.type=="wooden_wall_upper")
  if not mustRest and y and math.abs(box.minY-y)<=GROUND_TOLERANCE and (rec.type~="wooden_step" or stepGrounded(box)) then supported[id]=true; queue[#queue+1]=rec end
 end end
 local head=1
 while head<=#queue do
  local base=queue[head]; head+=1; local bd=componentTypes[base.type]; local bb=aabb(base)
  if base.progress>=1 and bd.supportsOthers then
   for id,rec in pairs(localRecords(bb,SUPPORT_GAP)) do if not ignore[id] and not supported[id] then
    local d=componentTypes[rec.type]; local box=aabb(rec)
    if not d.groundOnly and (d.attachToAny or (d.supportedByTypes and d.supportedByTypes[base.type])) then
     local ok=boxesNear(box,bb,Construction.strictContact and 0.12 or SUPPORT_GAP)
     if ok and Construction.strictContact and not d.attachToAny then
      local ox=math.min(box.maxX,bb.maxX)-math.max(box.minX,bb.minX); local oz=math.min(box.maxZ,bb.maxZ)-math.max(box.minZ,bb.minZ)
      ok=math.abs(box.minY-bb.maxY)<=0.12 and ox>0.02 and oz>0.02
     end
     if ok and rec.type=="wooden_step" then ok=stepSupported(box,bb) end
     if ok and rec.type=="wooden_wall_upper" then ok=base.type=="wooden_wall" and rec.rotationY%180==base.rotationY%180 and math.abs(rec.position.X-base.position.X)<=0.12 and math.abs(rec.position.Z-base.position.Z)<=0.12 end
     if ok then supported[id]=true; queue[#queue+1]=rec end
    end
   end end
  end
 end
 return supported
end
function Construction.removeComponent(id, opts)
	opts = opts or {}
	local record = components[id]
	if not record then return { success = false, reason = "no component " .. tostring(id) } end

 -- Determine actual loss of ground reachability, not the entire set of
 -- pre-existing invalid components. Uses the same local support geometry
 -- as placement, with complete supporters and no unsupported cycles.
 local before=Construction.groundedSet({})
 local removeSet={[id]=true}
 local after=Construction.groundedSet(removeSet)
 local direct={}
 for otherId in pairs(before) do if otherId~=id and not after[otherId] then direct[#direct+1]=otherId end end
 table.sort(direct)
 if #direct>0 and not opts.cascade then return {success=false,reason=#direct.." component(s) still rely on this for support",dependents=direct} end
 for _,dep in ipairs(direct) do removeSet[dep]=true end

	if Construction.removalGuard then
  for removeId in pairs(removeSet) do local ok,reason=Construction.removalGuard(removeId); if not ok then return {success=false,reason=reason} end end
 end
 local removed = {}
	for removeId in pairs(removeSet) do
		local r = components[removeId]
		if r then
			table.insert(removed, removeId)
			indexRemove(removeId)
			components[removeId] = nil
			destroyVisual(removeId)
	end
	end
	-- Strip dangling connections from survivors
	for _, survivor in pairs(components) do
		for i = #survivor.connections, 1, -1 do
			if removeSet[survivor.connections[i].id] then
				table.remove(survivor.connections, i)
			end
		end
	end
	table.sort(removed)
	return { success = true, removed = removed }
end

-- Material calculation is read-only, and does not authorize removal.
-- Unknown kit composition never recovers; proven personal upgrades may recover independently.
function Construction.salvageMaterials(id,payer)
 local r=components[id]; if not r or r.progress<1 or type(payer)~="string" then return nil,"Not recoverable" end
 local d=componentTypes[r.type]; local paid={}
 if not d or type(d.durability)~="number" or d.durability~=d.durability or d.durability<=0 or d.durability==math.huge or type(r.durability)~="number" or r.durability~=r.durability or math.abs(r.durability)==math.huge then return nil,"Invalid durability" end
 local function add(pay,refinedUpgrade)
  if not pay or pay.payer~=payer or pay.prepared then return false end
  local proof=Construction.paymentEvidence(pay,false,pay.tick)
  if not proof or next(proof.communal) or not next(proof.personal) then return false end
  for k,n in pairs(proof.personal) do
   if (k~="wood" and k~="stone" and k~="fiber" and not (refinedUpgrade and k=="dressedStone")) or n>1000 then return false end
  end
  for k,n in pairs(proof.personal) do paid[k]=(paid[k] or 0)+n end
  return true
 end
 local base=add(r.payment)
 local upgrade=r.materialTier=="stone" and add(r.upgradePayment,true)
 if not base and not upgrade then return nil,"Payment not proven as personal" end
 local fraction=math.clamp(r.durability/(d.durability*(r.materialTier=="stone" and 2 or 1)),0,1)
 local out={}; for k,n in pairs(paid) do local q=math.floor(n*.5*fraction); if q>0 then out[k]=q end end
 return out
end
-- Public preview still verifies support. Actual removal independently owns its support check.
function Construction.salvagePreview(id,payer)
 local out,why=Construction.salvageMaterials(id,payer); if not out then return nil,why end
 local before=Construction.groundedSet({}); local after=Construction.groundedSet({[id]=true})
 for other in pairs(before) do if other~=id and not after[other] then return nil,"Component supports other work" end end
 return out
end
-- Maintenance restores existing material, never creates or upgrades a component.
function Construction.repairQuote(actor,id)
 local r=components[id]; local d=r and componentTypes[r.type]
 if not d or r.progress<1 then return nil,"Not a completed component" end
 local allowed,why=Construction.modificationAllowed(actor,id,"repair"); if not allowed then return nil,why end
 local max=d.durability*(r.materialTier=="stone" and 2 or 1)
 local n=r.durability
 if type(n)~="number" or n~=n or n<=0 or n>=max then return nil,"No repair needed" end
 local fraction=(max-n)/max; local cost={}
 if r.materialTier=="stone" then cost.stone=math.max(1,math.ceil((d.cost.wood or 1)*2*fraction*.5))
 else
  for k,v in pairs(d.cost) do if (k=="wood" or k=="stone" or k=="fiber") and v>0 then cost[k]=math.max(1,math.ceil(v*fraction*.5)) end end
 end
 if not next(cost) then return nil,"No repair recipe" end
 return cost,max,fraction
end
function Construction.repairBalance(cost,stock)
 local due=table.clone(cost)
 if not stock or (stock.spares or 0)<1 or ((cost.wood or 0)+(cost.stone or 0))<1 then return due,false end
 for _,kind in ipairs({"wood","stone"}) do
  if (due[kind] or 0)>0 then
   if due[kind]==1 then due[kind]=nil else due[kind]=due[kind]-1 end
  end
 end
 return due,true
end
function Construction.repairComponent(actor,id,tick,stock,site)
 local cost,max=Construction.repairQuote(actor,id)
 if not cost then return {success=false,reason=max} end
 local due,use=Construction.repairBalance(cost,stock)
 local receipt={personal={},communal={}}
 if next(due) then
  if not resourceProvider or not resourceProvider.canConsume(due,actor) then return {success=false,reason="Need carried repair materials"} end
  local ok,paid=pcall(resourceProvider.consume,due,actor)
  if not ok or type(paid)~="table" then return {success=false,reason="Repair payment failed"} end
  receipt=paid
 end
 local r=components[id];local before=r.durability
 if use then
  receipt.communal=receipt.communal or {};receipt.communal.repairKit=1;receipt.settlement=site
  stock.spares=stock.spares-1;stock.usedKits=(stock.usedKits or 0)+1
  stock.lastKit={id=id,kind=r.type,life=r.incarnation,tick=tick,by=actor.identityKey,before=before,after=max,left=stock.spares}
 end
 r.durability=max
 local evidence=Construction.paymentEvidence(receipt,false,tick)
 Construction.captureLegacyInvestment(r)
 if evidence then evidence.payer=actor.identityKey; r.repairPayment=evidence end
 Construction.recordInvestment(r,"repair",evidence)
 return {success=true,id=id,durability=max,materials=receipt,fromShelf=use}
end
-- Applies wear/damage; a component destroyed by damage cascades down.
function Construction.applyDamage(id, amount)
	local record = components[id]
	if not record then return { success = false, reason = "no component " .. tostring(id) } end
	if type(amount) ~= "number" or amount~=amount or math.abs(amount)==math.huge or amount <= 0 then
		return { success = false, reason = "damage amount must be a positive number" }
	end
	record.durability -= amount
	if record.durability <= 0 then
		local r=Construction.removeComponent(id, { cascade = true }); if not r.success then record.durability=1 end; return r
	end
	return { success = true, id = id, durability = record.durability }
end

-- ---- Queries ----

function Construction.creatorBoardHost(id)
 local r,p=components[id],visuals[id]
 return r and validProgress(r) and r.progress>=1 and p and p.Parent and p or nil
end

function Construction.getComponent(id)
	local r = components[id]
	if not r then return nil end
	-- Return a copy so callers cannot mutate authoritative state directly
	local copy = {}
	for k, v in pairs(r) do copy[k] = v end
	copy.lastWeatherWear = r.lastWeatherWear and table.clone(r.lastWeatherWear) or nil
	copy.connections = {}
	for _, c in ipairs(r.connections) do table.insert(copy.connections, c) end
	return copy
end

-- HK250: on-demand audit only. Does not repair, remove, debit or alter records.
function Construction.floorIntegrityAudit()
 local rows={};local out={floorCount=0,missingIndex=0,overlapPairs=0,pairs={},indexExamples={},limit=24}
 for id,r in pairs(components) do if isFloor(r.type) then rows[#rows+1]=r end end
 table.sort(rows,function(a,b)return a.id<b.id end);out.floorCount=#rows
 for i,a in ipairs(rows) do
  local ab=aabb(a);local indexed=localRecords(ab,0)
  if indexed[a.id]~=a then out.missingIndex=out.missingIndex+1;if #out.indexExamples<out.limit then out.indexExamples[#out.indexExamples+1]=a.id end end
  for j=i+1,#rows do
   local b=rows[j];local bb=aabb(b)
   if boxesOverlap(ab,bb,OVERLAP_TOLERANCE) then
    out.overlapPairs=out.overlapPairs+1
    if #out.pairs<out.limit then out.pairs[#out.pairs+1]={a=a.id,b=b.id,aType=a.type,bType=b.type,aProgress=a.progress,bProgress=b.progress,dx=math.abs(a.position.X-b.position.X),dy=math.abs(a.position.Y-b.position.Y),dz=math.abs(a.position.Z-b.position.Z),indexedTogether=indexed[b.id]==b} end
   end
  end
 end
 out.omittedPairs=out.overlapPairs-#out.pairs;out.omittedIndex=out.missingIndex-#out.indexExamples
 return out
end
function Construction.getAllComponents()
	local ids = {}
	for id in pairs(components) do table.insert(ids, id) end
	table.sort(ids)
	local list = {}
	for _, id in ipairs(ids) do table.insert(list, Construction.getComponent(id)) end
	return list
end

-- Physical overhead protection, derived from authoritative components.
-- Does not treat a nearby roof, an unfinished part, or a slab below the head as cover.
function Construction.getOverheadCover(position, headY)
	local nearestId, nearestY = nil, math.huge
	for id, record in pairs(localRecords(pointBox(position.X,position.Z),0)) do
		local def = componentTypes[record.type]
		if record.progress >= 1 and def and (isRoof(record.type) or isFloor(record.type)) and def.size.Y <= 1 and def.size.X * def.size.Z >= 8 then
			local box = aabb(record)
			if box and position.X >= box.minX and position.X <= box.maxX
				and position.Z >= box.minZ and position.Z <= box.maxZ
				and box.minY >= headY + 0.15 and box.minY <= headY + 14 then
				if box.minY < nearestY or (box.minY == nearestY and (not nearestId or id < nearestId)) then
					nearestId, nearestY = id, box.minY
				end
			end
		end
	end
	return nearestId
end

-- Sample actual vertical precipitation paths. Only completed structural wood
-- is modeled here; stone, furnishings, and unfinished work are excluded.
-- Each ID gets one sample per 25 simulation ticks, spreading geometry work.
local function weatherWearEvidence(value)
 if type(value)~="table" then return nil end
 local function finite(n) return type(n)=="number" and n==n and math.abs(n)<math.huge end
 if not finite(value.tick) or value.tick<0 or value.tick%1~=0 or (value.weather~="rain" and value.weather~="storm") or not finite(value.exposure) or value.exposure<=0 or value.exposure>1 or not finite(value.loss) or value.loss<=0 then return nil end
 return {tick=value.tick,weather=value.weather,exposure=value.exposure,loss=value.loss}
end
function Construction.weatherWearStep(weather,tick)
 local rate=weather=="storm" and 0.001 or (weather=="rain" and 0.00025 or 0)
 if rate==0 or type(tick)~="number" or tick~=tick or tick<0 or tick%1~=0 then return 0 end
 if not groundParams then
  groundParams=RaycastParams.new(); groundParams.FilterType=Enum.RaycastFilterType.Include; groundParams:AddToFilter(Workspace.Terrain)
 end
 local changed=0
 for id,r in pairs(components) do
  local d=componentTypes[r.type]
  if id%25==tick%25 and validProgress(r) and r.progress>=1 and r.materialTier~="stone" and d and (d.material==Enum.Material.Wood or d.material==Enum.Material.WoodPlanks) and (d.supportsOthers or isRoof(r.type)) and r.durability>d.durability*.25 and (not r.lastWeatherWear or r.lastWeatherWear.tick<tick) then
   local b=aabb(r); local candidates=localRecords(b,0); local exposed=0
   for _,sample in ipairs({{.5,.5},{.15,.15},{.15,.85},{.85,.15},{.85,.85}}) do
    local x=b.minX+(b.maxX-b.minX)*sample[1]; local z=b.minZ+(b.maxZ-b.minZ)*sample[2]
    local covered=false
    for otherId,other in pairs(candidates) do
     if otherId~=id and validProgress(other) and other.progress>=1 and (isFloor(other.type) or isRoof(other.type)) then
      local roof=aabb(other)
      if roof.minY>=b.maxY-.02 and roof.maxY>b.maxY+.02 and x>=roof.minX and x<=roof.maxX and z>=roof.minZ and z<=roof.maxZ then covered=true; break end
     end
    end
    if not covered then
     local hit=Workspace:Raycast(Vector3.new(x,b.maxY+.03,z),Vector3.new(0,1000,0),groundParams)
     covered=hit~=nil and hit.Material~=Enum.Material.Water
    end
    if not covered then exposed+=1 end
   end
   if exposed>0 then
    local fraction=exposed/5
    -- Conservative non-collapse floor until native support failure and
    -- recovery can be verified. Existing direct damage remains independent.
    local loss=math.min(r.durability-d.durability*.25,d.durability*rate*fraction)
    if loss>0 then
     r.durability-=loss; r.lastWeatherWear={tick=tick,weather=weather,exposure=fraction,loss=loss}; changed+=1
    end
   end
  end
 end
 return changed
end

-- Shared earthwork clearance query. Conservative horizontal footprint test;
-- later excavation must also check vertical load paths and cave stability.
function Construction.hasComponentsNearXZ(x, z, clearance)
	for _, record in pairs(localRecords(pointBox(x,z),clearance)) do
		local box = aabb(record)
		if box then
			local dx = math.max(box.minX - x, 0, x - box.maxX)
			local dz = math.max(box.minZ - z, 0, z - box.maxZ)
			if dx * dx + dz * dz <= clearance * clearance then return true end
		end
	end
	return false
end

function Construction.count()
	return componentCount
end

function Construction.getStats()
	local byType = {}
	for _, r in pairs(components) do
		byType[r.type] = (byType[r.type] or 0) + 1
	end
	return { total = Construction.count(), byType = byType, maximum=MAX_COMPONENTS, remaining=math.max(0,MAX_COMPONENTS-componentCount), revision=revision }
end

-- Read-only contact audit. A near support is not necessarily load-bearing.
function Construction.contactAudit()
	local result = { complete = 0, joints=0, strictContact=Construction.strictContact==true, grounded = 0, exactContact = 0, nearOnly = 0, noSupport = 0, examples = {}, solid = 0, pendingSolid=0, collisionPreview=solidReady }
	for _, r in ipairs(Construction.getAllComponents()) do
		if r.progress >= 1 then
			result.complete += 1
            for _,joint in ipairs(r.connections or {}) do if joint.id>r.id then result.joints+=1 end end
			if visuals[r.id] and (visuals[r.id].CanCollide or (isDoor(r.type) and visuals[r.id]:FindFirstChild("Left jamb") and visuals[r.id]["Left jamb"].CanCollide)) then result.solid+=1 end
			if pendingSolid[r.id] then result.pendingSolid+=1 end
			local box, def = aabb(r), componentTypes[r.type]
			local groundY = groundHeightAt(r.position.X, r.position.Z,box.minY)
			if groundY and math.abs(box.minY - groundY) <= GROUND_TOLERANCE then result.grounded += 1
			else
				local near, contact = false, false
				for id, other in pairs(localRecords(box,SUPPORT_GAP)) do
					local od = componentTypes[other.type]
					if id ~= r.id and other.progress >= 1 and od and od.supportsOthers and (def.attachToAny or (def.supportedByTypes and def.supportedByTypes[other.type])) then
						local ob = aabb(other)
						if boxesNear(box, ob, SUPPORT_GAP) then near = true end
						if boxesNear(box, ob, 0.2) then contact = true end
					end
				end
				if contact then result.exactContact += 1
				elseif near then result.nearOnly += 1
				else result.noSupport += 1 end
				if not contact and #result.examples < 8 then table.insert(result.examples, { id = r.id, type = r.type, near = near }) end
			end
		end
	end
	return result
end

-- Audit only direct validator supports. A post without a sole direct
-- dependent is NOT certified safe to dismantle; the graph is checked on removal.
function Construction.supportAudit()
 local out={posts=0,soleDirectSupportPosts=0,dependentComponents=0,otherPosts=0,note="Direct validator evidence, not engineering load analysis or permission to remove"}
 local sole={}; for _,rec in pairs(components) do if validProgress(rec) and rec.progress>=1 then
  if isPost(rec.type) then out.posts+=1 end
  local def=componentTypes[rec.type]; local box=aabb(rec); local id=findSupport(def,rec,box,rec.id)
  if type(id)=="number" and components[id] and isPost(components[id].type) and not findSupport(def,rec,box,{[rec.id]=true,[id]=true}) then sole[id]=true; out.dependentComponents+=1 end
 end end
 for _ in pairs(sole) do out.soleDirectSupportPosts+=1 end; out.otherPosts=out.posts-out.soleDirectSupportPosts
 return out
end

-- ---- Persistence ----

function Construction.exportState()
	local list = {}
	for _, r in ipairs(Construction.getAllComponents()) do
		local conns = {}
		for _, c in ipairs(r.connections) do
				table.insert(conns, { id = c.id, kind = c.kind })
		end
		table.insert(list, {
			id = r.id,
            incarnation = r.incarnation,
			type = r.type,
			position = { r.position.X, r.position.Y, r.position.Z },
			rotationY = r.rotationY,
			progress = r.progress,
			durability = r.durability, materialTier=r.materialTier, doorOpen=isDoor(r.type) and r.doorOpen==true or nil,
			creator = r.creator,
            design=r.design,ornamentStyle=r.ornamentStyle, ornamentBy=r.ornamentBy, ornamentTick=r.ornamentTick,
			createdAtTick = r.createdAtTick,
            payment=r.payment and Construction.paymentEvidence(r.payment,r.payment.prepared,r.payment.tick),
            upgradePayment=r.upgradePayment and Construction.paymentEvidence(r.upgradePayment,false,r.upgradePayment.tick),
            repairPayment=r.repairPayment and Construction.paymentEvidence(r.repairPayment,false,r.repairPayment.tick),
            investmentHistory=r.investmentHistory and assert(Construction.copyInvestmentHistory(r.investmentHistory),"Invalid component investment history"),
            lastWeatherWear=weatherWearEvidence(r.lastWeatherWear),
			connections = conns,
		})
	end
	return { nextId = nextId, components = list }
end

function Construction.validateImport(state)
 local function finite(v) return type(v)=="number" and v==v and math.abs(v)<math.huge end
 local function id(v) return finite(v) and v>=1 and v%1==0 and v<1e12 end
 if type(state)~="table" or type(state.components)~="table" then return false,"Missing component array" end
 if state.nextId~=nil and not id(state.nextId) then return false,"Invalid next component ID" end
 if #state.components>MAX_COMPONENTS then return false,"Component capacity exceeded" end
 local seen,incarnations={},{}; local count=0
 for k,r in pairs(state.components) do
  count+=1
  if not id(k) or k>#state.components or type(r)~="table" or not id(r.id) or seen[r.id] or not componentTypes[r.type] then return false,"Invalid or duplicate component identity" end
  seen[r.id]=true
  if r.incarnation~=nil then
   if not Construction.validIncarnation(r.incarnation) or incarnations[r.incarnation] then return false,"Invalid or duplicate component incarnation" end
   incarnations[r.incarnation]=true
  end
  if r.design~=nil and (r.type~="wide_roof" or not ({[11]=true,[12]=true,[13]=true,[21]=true,[22]=true,[23]=true})[r.design]) then return false,"Invalid preset" end
  if r.investmentHistory~=nil and (not r.incarnation or not Construction.copyInvestmentHistory(r.investmentHistory)) then return false,"Invalid component investment history" end
  if type(r.position)~="table" or #r.position~=3 or not finite(r.position[1]) or not finite(r.position[2]) or not finite(r.position[3]) then return false,"Invalid component position" end
  if r.rotationY~=nil and (not finite(r.rotationY) or math.min(r.rotationY%SNAP_DEGREES,SNAP_DEGREES-r.rotationY%SNAP_DEGREES)>0.001) then return false,"Invalid component rotation" end
  if r.progress~=nil and (not finite(r.progress) or r.progress<0 or r.progress>1) then return false,"Invalid component progress" end
  if r.durability~=nil and (not finite(r.durability) or r.durability<0) then return false,"Invalid component durability" end
  if r.creator~=nil and type(r.creator)~="string" then return false,"Invalid component creator" end
  if not ornamentEvidence(r) then return false,"Invalid chest ornament evidence" end
  if r.connections~=nil then
   if type(r.connections)~="table" then return false,"Invalid component connections" end
   for _,c in ipairs(r.connections) do if type(c)~="table" or not id(c.id) or (c.kind~=nil and type(c.kind)~="string") then return false,"Invalid component connection" end end
  end
 end
 if count~=#state.components then return false,"Sparse component array" end
 return true
end
function Construction.importState(state)
 local ok,why=Construction.validateImport(state)
 if not ok then return {restored=0,skipped=0,success=false,reason=why} end
 -- Stage legacy migrations before deleting existing physical state.
 local tokens,used={},{}
 for _,saved in ipairs(state.components) do if saved.incarnation then used[saved.incarnation]=true end end
 for _,saved in ipairs(state.components) do
  local token=saved.incarnation
  if not token then
   local generated,value=pcall(Construction.newIncarnation)
   if not generated or used[value] then return {restored=0,skipped=0,success=false,reason="Component identity migration failed"} end
   token=value; used[token]=true
  end
  tokens[saved.id]=token
 end
 -- Stage a replacement without touching the previous records, index or visuals.
 -- No yielding operations in this transaction; callers must not reenter it.
 if stagingImport then return {restored=0,skipped=0,success=false,reason="Reentrant component import"} end
 local previous={components=components,visuals=visuals,buckets=buckets,recordCells=recordCells,typeIds=typeIds,
  count=componentCount,revision=revision,nextId=nextId,folder=visualFolder,pending=pendingSolid}
 local made,folder=pcall(function()
  local f=Instance.new("Folder"); f.Name="ConstructionComponents"; return f
 end)
 if not made then return {restored=0,skipped=0,success=false,reason=tostring(folder)} end
 components,visuals,buckets,recordCells,typeIds,pendingSolid={},{},{},{},{},{}
 componentCount,nextId,visualFolder=0,1,folder
 stagingImport=true
 local built,result=pcall(function()
	local restored, skipped = 0, 0
	for _, saved in ipairs(state.components or {}) do
		if componentTypes[saved.type] and typeof(saved.position) == "table" and #saved.position == 3 then
			local record = {
				id = saved.id,
                incarnation = tokens[saved.id],
				type = saved.type,
			position = Vector3.new(saved.position[1], saved.position[2], saved.position[3]),
				rotationY = saved.rotationY or 0,
				progress = math.clamp(saved.progress or 1, 0, 1),
				durability = saved.durability or componentTypes[saved.type].durability, materialTier=saved.materialTier=="stone" and "stone" or nil,
				doorOpen=isDoor(saved.type) and saved.doorOpen==true or nil,
                creator = saved.creator or "world",
                design=saved.design,ornamentStyle=saved.ornamentStyle, ornamentBy=saved.ornamentBy, ornamentTick=saved.ornamentTick,
				connections = {},
				createdAtTick = saved.createdAtTick or 0,
                payment=type(saved.payment)=="table" and Construction.paymentEvidence(saved.payment,saved.payment.prepared,saved.payment.tick) or nil,
                upgradePayment=type(saved.upgradePayment)=="table" and Construction.paymentEvidence(saved.upgradePayment,false,saved.upgradePayment.tick) or nil,
                repairPayment=type(saved.repairPayment)=="table" and Construction.paymentEvidence(saved.repairPayment,false,saved.repairPayment.tick) or nil,
                investmentHistory=saved.investmentHistory and Construction.copyInvestmentHistory(saved.investmentHistory),
                lastWeatherWear=weatherWearEvidence(saved.lastWeatherWear),
			}
			for _, c in ipairs(saved.connections or {}) do
				table.insert(record.connections, { id = c.id, kind = c.kind or "joint" })
			end
			if components[record.id] then indexRemove(record.id) end
			components[record.id] = record
			indexAdd(record)
			assert(buildVisual(record),"Missing component visual")
		restored += 1
		else
			error("Validated component could not be restored")
		end
	end
	nextId = state.nextId or 1
	local maxId = 0
	for id in pairs(components) do if id > maxId then maxId = id end end
	if nextId <= maxId then nextId = maxId + 1 end
  assert(restored==#state.components and skipped==0,"Incomplete component restoration")
  -- The new folder is detached until all records and visuals are ready.
  folder.Parent=Workspace:FindFirstChild("HeelKawnWorld") or Workspace
  return {restored=restored,skipped=0,success=true}
 end)
 stagingImport=false
 if not built then
  local abandoned=visuals
  components,visuals,buckets,recordCells,typeIds,pendingSolid=previous.components,previous.visuals,previous.buckets,previous.recordCells,previous.typeIds,previous.pending
  componentCount,revision,nextId,visualFolder=previous.count,previous.revision,previous.nextId,previous.folder
  Construction.revisionEvidence={}
  -- A visual can fail before being parented; clean it explicitly as well.
  for _,part in pairs(abandoned) do pcall(function() part:Destroy() end) end
  pcall(function() folder:Destroy() end)
  return {restored=0,skipped=0,success=false,reason=tostring(result)}
 end
 revision=math.max(revision,previous.revision+1)
 -- Imports can reuse revision numbers after rollback; discard ambiguous journal history.
 Construction.revisionEvidence={}
 -- All new state has been committed; discard only the previous visuals.
 for _,part in pairs(previous.visuals) do part:Destroy() end
 if previous.folder then previous.folder:Destroy() end
 return result
end

-- Removes every component and its visuals (used by tests and on load).
function Construction.clearAll()
	for id in pairs(components) do
		destroyVisual(id)
	end
	components = {}
	buckets,recordCells,typeIds={}, {}, {}
	componentCount=0; revision+=1
 Construction.revisionEvidence={}
	visuals = {}
	nextId = 1
	if visualFolder and visualFolder.Parent then
		visualFolder.Parent = nil
	end
	visualFolder = nil
end

-- ---- Initialization ----

-- Registers built-in component types from Config and prepares visuals.
-- Safe to call repeatedly; does not clear existing components.
function Construction.init()
	if Config.CONSTRUCTION_SOLID_PREVIEW then
		pcall(function() PhysicsService:RegisterCollisionGroup("HeelKawnComponents") end)
		solidReady=pcall(function()
			PhysicsService:CollisionGroupSetCollidable("HeelKawnComponents","NPC",Config.NPC_CONSTRUCTION_COLLISION==true) -- F4.2.2-R1: default OFF (F4.2.1 behaviour); opt-in experimental
			PhysicsService:CollisionGroupSetCollidable("HeelKawnComponents","Default",true)
		end)
	end
	for name, def in pairs(Config.CONSTRUCTION_COMPONENTS or {}) do
		if not componentTypes[name] then
			Construction.registerComponentType(name, def)
		end
	end
	ensureVisualFolder()
	return true
end

return Construction