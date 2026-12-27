from pathlib import Path
P=Path(__file__).parent
w=P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau'
s=w.read_text()
def replace(a,b):
 global s
 assert s.count(a)==1,(a[:100],s.count(a));s=s.replace(a,b)
replace('HK263-phase-continuity','HK264-natural-paths-and-supply')
# Existing terrain geometry remains unchanged: paint only the surface material of observed grass voxels.
a=s.index('Footpaths.paint = function(key)');b=s.index('-- Sample actual ground travel',a)
s=s[:a]+'''-- HK264: wear actual grass terrain, not visible cylinder props. The invisible
-- cell marker preserves existing cultivation clearance, cleanup and save indexing.
Footpaths.surface = function(vx,vz)
 local x,z=vx*4+2,vz*4+2
 local ground=groundPos(x,z); if not ground or Construction.hasComponentsNearXZ(x,z,2.6) then return nil end
 local e,w,n,s=groundPos(x+2,z),groundPos(x-2,z),groundPos(x,z+2),groundPos(x,z-2)
 if not e or not w or not n or not s or math.abs(e.Y-w.Y)>2 or math.abs(n.Y-s.Y)>2 then return nil end
 for offset=0,1 do
  local y=math.floor((ground.Y-.1)/4)-offset
  local key=LandWorks.key(vx,y,vz)
  if not LandWorks.edits[key] and not LandWorks.fills[key] and not LandWorks.rainCells[key] then
   local mat,occ=LandWorks.read(vx,y,vz)
   if occ>.15 then
    if mat==Enum.Material.Ground then return {x=vx,y=y,z=vz,occupancy=occ,original=mat,changed=false},ground end
    if mat~=Enum.Material.Grass and mat~=Enum.Material.LeafyGrass then return nil end
    -- Only material changes; occupancy, collision volume, terrain height and water stay identical.
    Workspace.Terrain:WriteVoxels(LandWorks.region(vx,y,vz),4,{{{Enum.Material.Ground}}},{{{occ}}})
    return {x=vx,y=y,z=vz,occupancy=occ,original=mat,changed=true},ground
   end
  else return nil end
 end
end
Footpaths.erase = function(key)
 local part=Footpaths.cells[key]
 for _,v in ipairs((Footpaths.paintInfo or {})[key] or {}) do
  if v.changed then
   local k=LandWorks.key(v.x,v.y,v.z)
   if not LandWorks.edits[k] and not LandWorks.fills[k] and not LandWorks.rainCells[k] then
    pcall(function()
     local mat,occ=LandWorks.read(v.x,v.y,v.z)
     if mat==Enum.Material.Ground and math.abs(occ-v.occupancy)<.0001 then Workspace.Terrain:WriteVoxels(LandWorks.region(v.x,v.y,v.z),4,{{{v.original}}},{{{occ}}}) end
    end)
   end
  end
 end
 if part then part:Destroy() end
 Footpaths.cells[key]=nil; if Footpaths.paintInfo then Footpaths.paintInfo[key]=nil end
 if Footpaths.subTraffic then Footpaths.subTraffic[key]=nil end
end
Footpaths.paint = function(key,saved)
 if Footpaths.cells[key] then return end
 local cx,cz=key:match("^(-?%d+),(-?%d+)$"); if not cx then return end
 cx,cz=tonumber(cx),tonumber(cz)
 local cell=Config.FOOTPATH_CELL_SIZE; local x,z=(cx+.5)*cell,(cz+.5)*cell
 local ground=groundPos(x,z); if not ground or Construction.hasComponentsNearXZ(x,z,cell*.65) then return end
 local choices={};local votes=(Footpaths.subTraffic or {})[key] or {}
 if type(saved)=="table" then
  for _,v in ipairs(saved) do if type(v)=="table" and type(v.x)=="number" and type(v.z)=="number" and v.x%1==0 and v.z%1==0 and math.floor((v.x*4+2)/cell)==cx and math.floor((v.z*4+2)/cell)==cz then choices[#choices+1]={x=v.x,z=v.z,votes=1} end end
 else
  for k,n in pairs(votes) do local vx,vz=k:match("^(-?%d+),(-?%d+)$"); if vx then choices[#choices+1]={x=tonumber(vx),z=tonumber(vz),votes=n} end end
 end
 table.sort(choices,function(a,b) if a.votes~=b.votes then return a.votes>b.votes end;if a.x~=b.x then return a.x<b.x end;return a.z<b.z end)
 -- Legacy saves have no sampled direction. Restore only the center voxel, not a disc.
 if #choices==0 then choices[1]={x=math.floor(x/4),z=math.floor(z/4),votes=1} end
 local painted,seen={},{}
 for _,v in ipairs(choices) do
  if #painted>=2 then break end
  local k=v.x..","..v.z
  if not seen[k] and (#painted==0 or saved or v.votes>=math.max(3,choices[1].votes*.45)) then
   seen[k]=true
   local ok,row=pcall(Footpaths.surface,v.x,v.z)
   if ok and row then painted[#painted+1]=row end
  end
 end
 if #painted==0 then return end
 local patch=Instance.new("Part");patch.Name="FootpathCellMarker";patch.Size=Vector3.new(.1,.1,.1);patch.Transparency=1;patch.Anchored=true;patch.CanCollide=false;patch.CanQuery=false;patch.CanTouch=false;patch.CastShadow=false;patch.Position=ground;patch.Parent=world
 Footpaths.cells[key]=patch;Footpaths.paintInfo=Footpaths.paintInfo or {};Footpaths.paintInfo[key]=painted
 if Footpaths.subTraffic then Footpaths.subTraffic[key]=nil end
end

'''+s[b:]
replace('function Footpaths.credit(key)\n if Footpaths.cells[key] then return end','''function Footpaths.credit(key,subcells)
 if Footpaths.cells[key] then return end''')
replace(' Footpaths.traffic[key]=math.min(Config.FOOTPATH_TRAFFIC_THRESHOLD,(Footpaths.traffic[key] or 0)+1)',''' Footpaths.subTraffic=Footpaths.subTraffic or {}; local votes=Footpaths.subTraffic[key] or {};Footpaths.subTraffic[key]=votes
 for sub in pairs(subcells or {}) do votes[sub]=math.min(Config.FOOTPATH_TRAFFIC_THRESHOLD,(votes[sub] or 0)+1) end
 Footpaths.traffic[key]=math.min(Config.FOOTPATH_TRAFFIC_THRESHOLD,(Footpaths.traffic[key] or 0)+1)''')
replace('local seen,keys={},{}\n local previous=','local seen,keys,subcells={},{},{}\n local previous=')
replace('  if key~=previous and not seen[key] then seen[key]=true; keys[#keys+1]=key end\n end\n return keys','''  if key~=previous then
   if not seen[key] then seen[key]=true; keys[#keys+1]=key;subcells[key]={} end
   subcells[key][math.floor(q.X/4)..","..math.floor(q.Z/4)]=true
  end
 end
 return keys,subcells''')
replace('local keys=Footpaths.segmentCells(old,pos); if not keys then return end\n for _,key in ipairs(keys) do Footpaths.credit(key) end','local keys,subcells=Footpaths.segmentCells(old,pos); if not keys then return end\n for _,key in ipairs(keys) do Footpaths.credit(key,subcells and subcells[key]) end')
replace('if part.Parent then part:Destroy() end; Footpaths.cells[key]=nil else count+=1 end','Footpaths.erase(key) else count+=1 end')
replace('table.insert(serializedFootpaths, { cellX = tonumber(cx), cellZ = tonumber(cz) })','''local voxels={};for _,v in ipairs((Footpaths.paintInfo or {})[key] or {}) do voxels[#voxels+1]={x=v.x,z=v.z} end
            table.insert(serializedFootpaths, { cellX = tonumber(cx), cellZ = tonumber(cz), voxels=voxels })''')
replace('for _, patch in pairs(Footpaths.cells) do\n\t\tif patch then patch.Parent = nil end\n\tend','for key in pairs(Footpaths.cells) do Footpaths.erase(key) end')
replace('Footpaths.traffic = {}; Footpaths.trafficCount=0; Footpaths.paintedCount=0','Footpaths.traffic = {}; Footpaths.subTraffic={};Footpaths.paintInfo={};Footpaths.trafficCount=0; Footpaths.paintedCount=0')
replace('Footpaths.paint(fp.cellX .. "," .. fp.cellZ)','Footpaths.paint(fp.cellX .. "," .. fp.cellZ,fp.voxels)')
replace('Observed sampled ground chords only; dirt patches are not constructed roads or proof of successful arrival','Observed sampled ground chords wear grass surface material; not constructed roads or proof of successful arrival')
# Material source reinspection: use bound owned chest even if no earlier interaction; never read contents remotely.
replace('function Survival.personalChestMemories(actor)','''function Survival.ownedChestSurvey(actor)
 local root=actor.model and actor.model.PrimaryPart;if not root then return nil end
 local state=actor:sparkState();local c=state.storageId and Construction.getComponent(state.storageId)
 if not Survival.chestScope(c,state.storageIncarnation) or not Survival.domesticChestOwner(actor,c) then return nil end
 local group,conflict=Survival.chestGroup(c)
 if group or conflict or (root.Position-c.position).Magnitude>128 or Survival.facilityDeferred(actor,c) then return nil end
 local r=state.chestFood and state.chestFood[tostring(c.id)]
 if r and r.incarnation==c.incarnation and ((r.retryAfter or 0)>simTick or simTick-(r.tick or 0)<120) then return nil end
 return c
end
function Survival.personalChestMemories(actor)''')
replace('(root.Position-c.position).Magnitude<=64 and (r.retryAfter or 0)<=simTick','(root.Position-c.position).Magnitude<=128 and (r.retryAfter or 0)<=simTick')
replace('  if not target then return nil end\n  t.personalMaterialChest=target','''  if not target then
   local c=Survival.ownedChestSurvey(p)
   if c then target={id=c.id,incarnation=c.incarnation};Survival.count("constructionOwnedChestSurveys") end
  end
  if not target then return nil end
  t.personalMaterialChest=target''')
# Keep existing all-or-nothing function for its other callers. Collect whatever relevant stock is physically present, atomically.
replace('function Survival.buildBundleCapacity(p,cost)','''function Survival.availableConstructionSlice(p,pool,cost)
 local partial={}
 for k,n in pairs(cost) do
  if not Survival.stockQuantity(n) or not Survival.stockQuantity(p.inventory[k]) or not Survival.stockQuantity(pool[k] or 0) then return nil,"invalid" end
  local qty=math.min(math.max(0,n-p.inventory[k]),pool[k] or 0)
  if qty>0 then partial[k]=p.inventory[k]+qty end
 end
 if next(partial)==nil then return nil,"shortage" end
 return partial
end
function Survival.buildBundleCapacity(p,cost)''')
replace(' if not Survival.sharedFoodContact(p,node) then\n  if not Survival.resourceApproach(p,node,6,"walk") then if p.task~=t then t.materialFailure="Supply approach ended before contact" end;return p.task==t and "travelling" or "blocked" end',''' if not Survival.sharedFoodContact(p,node) then
  local remembered,seen=Survival.believedSupply(p)
  local useful=false;local stockItem=false
  for k,n in pairs(cost) do if p.inventory[k]<n and (k=="wood" or k=="stone") then stockItem=true;if (remembered[k] or 0)>0 then useful=true end end end
  if not stockItem or (seen and simTick-(seen.tick or 0)<=120 and not useful) then
   t.materialFailure="No relevant communal material in recent observation; seek harvest or owned storage";Survival.count("constructionEmptySupplyTripsAvoided");return "blocked"
  end
  if not Survival.resourceApproach(p,node,6,"walk") then if p.task~=t then t.materialFailure="Supply approach ended before contact" end;return p.task==t and "travelling" or "blocked" end''')
replace(' local amounts,why=Survival.collectProjectMaterials(p,pool,cost)\n pcall(Person.Reason.observeSupply,p,id,simTick,pool',''' local slice,why=Survival.availableConstructionSlice(p,pool,cost)
 local amounts;if slice then amounts,why=Survival.collectProjectMaterials(p,pool,slice) end
 pcall(Person.Reason.observeSupply,p,id,simTick,pool''')
replace(' if pool==stockpile and not pcall(updateStockpileVisuals) then Survival.count("stockpileVisualFailures") end\n return "ready"',''' if pool==stockpile and not pcall(updateStockpileVisuals) then Survival.count("stockpileVisualFailures") end
 for k,n in pairs(cost) do if p.inventory[k]<n then Survival.count("constructionPartialSupplyTrips");t.materialFailure="Collected available communal supplies; other materials still needed";return "blocked" end end
 return "ready"''')
# Prefer actual owned chest inspection and local harvest before blind exploration; use memory of own planted trees without remote current quantity.
replace('    local emergency,emergencyD=nil,math.huge\n    for _,node in ipairs(list) do','''    local emergency,emergencyD=nil,math.huge
    local planted={}
    if resource=="wood" then
     local forestry=person:sparkState().forestry
     for _,r in ipairs(forestry and forestry.trees or {}) do if r.id then planted["PlantedTree"..r.id]=r end end
    end
    for _,node in ipairs(list) do''')
replace('local available=(d<=40 and v.Value>0) or (d>40 and known and (known.amount>0 or simTick-known.tick>=120))','''local ownPlant=planted[node.Name]
                local rememberedPlant=ownPlant and d<=128 and (not known or known.amount>0 or simTick-known.tick>=120)
                local available=(d<=40 and v.Value>0) or (d>40 and ((known and (known.amount>0 or simTick-known.tick>=120)) or rememberedPlant))''')
# Avoid selected furniture being regarded as unaffordable solely because uninspected owned storage is not counted.
replace('   local reserve=Survival.reservePossessionPlan(person,k,n)\n   if reserve then return reserve end','''   local reserve=Survival.reservePossessionPlan(person,k,n)
   if reserve then return reserve end
   local chest=Survival.ownedChestSurvey(person)
   if chest then return {type="personalStorage",componentId=chest.id,componentIncarnation=chest.incarnation,direction="refresh",storageSurvey=true} end''')
replace(' local supply,observation=Survival.believedSupply(person); local _,center=Survival.settlementSupply(person)',' local _,observation=Survival.believedSupply(person);local supply=Survival.constructionSupplyMemory(person); local _,center=Survival.settlementSupply(person)')
replace('   local option=Survival.reservePossessionPlan(person,item,need) or Survival.prerequisiteGather(person,item) or Survival.prerequisiteSearchOption(person,item)','''   local option=Survival.reservePossessionPlan(person,item,need)
   if not option then local c=Survival.ownedChestSurvey(person);if c then option={type="personalStorage",componentId=c.id,componentIncarnation=c.incarnation,direction="refresh",storageSurvey=true} end end
   option=option or Survival.prerequisiteGather(person,item) or Survival.prerequisiteSearchOption(person,item)''')
replace('(p.inventory[missing] or 0)+(Survival.personalStoredEvidence(p)[missing] or 0)>=cost','Survival.planFunds(p,missing)>=cost')
# Carry capacity recovery: storage before dropping, specifically to make space for needed inputs. Existing deposit guard remains.
replace(' local crowded=p:slotsUsed()>=p:slotCapacity()-2\n if not crowded and (p.inventory.berries or 0)>=3 then return nil end',''' local crowded=p:slotsUsed()>=p:slotCapacity()-2
 local goal=p.furnishGoal;local project=state.projects and state.projects.shelter
 local def=goal and Construction.getComponentType(goal.kind)
 local need=(def and def.cost) or (project and project.imagination and project.imagination.pendingCost)
 if need and not Survival.buildBundleCapacity(p,need) then crowded=true end
 if not crowded and (p.inventory.berries or 0)>=3 then return nil end''')
w.write_text(s)
# Provide actual remembered shared quantities and age in current resident observations (through an already validated movement field? use dedicated field).
b=P/'Complete_Embedded_Source/ServerStorage/HeelKawn/CreatorBoard.luau';t=b.read_text();old=' local previous\n';assert t.count(old)==1;t=t.replace(old,''' local shared=spark.reason and spark.reason.supplies -- provider below supplies authoritative personal memory, not global state
 local supply=B.supplyProvider and B.supplyProvider(p,tick) or nil
 local previous
''').replace('local shared=spark.reason and spark.reason.supplies -- provider below supplies authoritative personal memory, not global state\n ','').replace('storedInventory=B.storedProvider and B.storedProvider(p) or {},projectEvidence=', 'storedInventory=B.storedProvider and B.storedProvider(p) or {},supplyMemory=supply,projectEvidence=');b.write_text(t)
s=w.read_text();old='HKDiag.creatorBoard.storedProvider=Survival.personalStoredEvidence';assert s.count(old)==1;s=s.replace(old,old+'''
HKDiag.creatorBoard.supplyProvider=function(p,tick)
 local _,r=Person.Reason.supply(p,p.settlementId or "founding")
 if not r or not Survival.stockQuantity(r.tick) or r.tick>tick then return nil end
 return {observedTick=r.tick,wood=r.quantities.wood or 0,stone=r.quantities.stone or 0,food=r.quantities.food or 0}
end''');w.write_text(s)
m=P/'model_bridge.py';s=m.read_text();s=s.replace('BUILD=263','BUILD=264').replace("'storedInventory','knownPlaces'","'storedInventory','supplyMemory','knownPlaces'")
old="    stored=p.get('storedInventory',{})";assert s.count(old)==1;s=s.replace(old,"""    supply=p.get('supplyMemory')
    if supply is not None:
        if not isinstance(supply,dict) or set(supply)!={'observedTick','wood','stone','food'} or any(type(v) is not int or v<0 or v>24_000_000 for v in supply.values()) or supply['observedTick']>p['tick']:raise ValueError('invalid supply memory')
    stored=p.get('storedInventory',{})""")
old="            row['storageNote']='Remembered personal chest quantities are not payment or verified current access.'";assert s.count(old)==1;s=s.replace(old,"""                supply=p.get('supplyMemory')
                if supply is not None and key in ('wood','stone'):
                    amount['communalLastObserved']=supply[key];amount['communalObservedTick']=supply['observedTick'];amount['communalAgeTicks']=p['tick']-supply['observedTick']
            row['storageNote']='Remembered personal chest and communal observations are not payment or verified current access. A zero stockpile observation does not establish a world-wide scarcity.'""")
s=s.replace('Stored stock is remembered, not guaranteed; describe actual transfers only if observed.','Stored stock is remembered, not guaranteed; describe actual transfers only if observed. For each material complaint name the particular project or recipe and its actual missing quantity if supplied; distinguish a lack of carried goods from stored goods, a failed route, an empty inspected stockpile, and world-wide scarcity. Consider remembered own chests, communal stock, and known harvestable trees as distinct alternatives. Do not ask the Creator to spawn new resources unless the supplied evidence supports a broader scarcity; do not say the world rejects valid payment just because a site or source failed.')
m.write_text(s)
for name in ('launch_heelkawn.py','verify_release.py'):
 p=P/name;p.write_text(p.read_text().replace('263_Phase_Continuity','264_Natural_Paths_Supply').replace('263_HTTPS_PRIVATE','264_HTTPS_PRIVATE').replace('MANIFEST_263.json','MANIFEST_264.json'))
