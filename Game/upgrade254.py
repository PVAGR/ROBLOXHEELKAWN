from pathlib import Path
P=Path(__file__).resolve().parent
w=P/'host_candidate/HeelKawnWorld.luau'
s=w.read_text()
def replace(old,new):
 global s
 assert s.count(old)==1, (s.count(old),old[:100]);s=s.replace(old,new)
replace('version = "HK253-personal-storage"','version = "HK254-project-continuity"')
# Acquisition actions selected for a furniture project carry the same identity and cost observation.
replace(''' if not q or q.id~=t.intentProjectId or q.status~="active" or t.type~="furnish" or t.reviewFacility or t.cwGroup or t.accessTargetId then return nil end
 if not HKDiag.genesis or not HKDiag.genesis.session then return nil end
 local cost={}
 if t.componentId then''',''' if not q or q.id~=t.intentProjectId or q.status~="active" or t.reviewFacility or t.cwGroup or t.accessTargetId then return nil end
 local acquiring=t.type=="chop" or t.type=="mine" or (t.type=="personalStorage" and t.supplyReserve and t.direction=="withdraw" and not t.toolKind)
 if t.type~="furnish" and not acquiring then return nil end
 local kind=t.type=="furnish" and t.kind or t.intentProjectKind
 if acquiring then
  if kind~="bed" and kind~="workbench" and kind~="chest" and kind~="hearth" and kind~="garden_bed" then return nil end
  local g=p.furnishGoal
  if not g or g.projectId~=q.id or g.kind~=kind or g.componentId then return nil end
 end
 if not HKDiag.genesis or not HKDiag.genesis.session then return nil end
 local cost={}
 if t.type=="furnish" and t.componentId then''')
replace('''  local def=Construction.getComponentType(t.kind);if not def or not def.cost then return nil end
  if Survival.furnishingPrepared(p,t) then cost["kit_"..t.kind]=1 else cost=table.clone(def.cost) end''','''  local def=Construction.getComponentType(kind);if not def or not def.cost then return nil end
  local kit=(not acquiring and Survival.furnishingPrepared(p,t)) or (acquiring and Survival.prefabHasKit(p,kind))
  if kit then cost["kit_"..kind]=1 else cost=table.clone(def.cost) end''')
# Record observed physical transfers on the ordinary storage task path as well.
replace(''' local limit=t.foodReserve and 1 or nil
 if t.supplyReserve then''',''' local limit=t.foodReserve and 1 or nil
 local materialReceiptRow,materialReceiptRevision
 if t.supplyReserve then''')
replace('''  t.row=row; t.revision=box.revision
 end
 local before=t.toolKind and #(p.inventory.tools or {}) or (p.inventory[t.item] or 0)''','''  t.row=row; t.revision=box.revision
  if t.intentProjectId and t.genesisProposal and t.genesisProposal.id and not t.toolKind and t.direction=="withdraw" then
   materialReceiptRow=box.rows[row];materialReceiptRevision=box.revision
  end
 end
 local materialBeforeStored=materialReceiptRow and materialReceiptRow.amount
 local before=t.toolKind and #(p.inventory.tools or {}) or (p.inventory[t.item] or 0)''')
replace(''' if ok then
  if p.journeyFailures then p.journeyFailures.personalStorage=nil end''',''' if ok then
  if materialReceiptRow then
   -- The row reference remains valid even when the transfer removes its empty slot.
   local observedBox=Survival.chests[c.id]
   -- Use the same box captured by the authoritative storage path, not a new remote observation.
   if observedBox and observedBox.revision==materialReceiptRevision+1 then
    p:sparkEvent(simTick,"projectMaterialReceipt",{projectId=t.intentProjectId,proposal=t.genesisProposal.id,chest=c.id,incarnation=c.incarnation,item=t.item,beforeCarried=before,afterCarried=p.inventory[t.item] or 0,beforeStored=materialBeforeStored,afterStored=materialReceiptRow.amount,requested=limit,revisionBefore=materialReceiptRevision,revisionAfter=observedBox.revision})
   end
  end
  if p.journeyFailures then p.journeyFailures.personalStorage=nil end''')
# Avoid dependence on the backing registry name: retain actual authorized box object.
replace('local materialReceiptRow,materialReceiptRevision','local materialReceiptRow,materialReceiptRevision,materialReceiptBox')
replace('materialReceiptRow=box.rows[row];materialReceiptRevision=box.revision','materialReceiptRow=box.rows[row];materialReceiptRevision=box.revision;materialReceiptBox=box')
replace('local observedBox=Survival.chests[c.id]','local observedBox=materialReceiptBox')
# The existing early storage path bypassed taskFromDesire entirely. Link its own construction and acquisition, not routine storage or shared projects.
replace('''if c.progress<1 and Survival.furnishingWorkAllowed(p,c) then return {type="furnish",kind="chest",componentId=c.id,componentIncarnation=c.incarnation},"Finish existing storage" end''','''if c.progress<1 and Survival.furnishingWorkAllowed(p,c) then
    local own=not Survival.groupChest(g,c) and Survival.paidWorkActor(p,c)
    return {type="furnish",kind="chest",componentId=c.id,componentIncarnation=c.incarnation,intentKind=own and "chest" or nil,intentReason=own and "Finish personal storage" or nil},"Finish existing storage"
   end''')
replace('''if node and p:freeFor(k)>0 then return {type=k=="stone" and "mine" or "chop",resourceTarget=node},"Obtain missing storage material" end''','''if node and p:freeFor(k)>0 then return {type=k=="stone" and "mine" or "chop",resourceTarget=node,intentKind="chest",intentReason="Obtain missing storage material"},"Obtain missing storage material" end''')
replace('''return {type="furnish",kind="chest",cwGroup=group,domesticFacility=home~=nil,domesticSite=home and table.clone(home) or nil},"Construct needed storage"''','''return {type="furnish",kind="chest",cwGroup=group,domesticFacility=home~=nil,domesticSite=home and table.clone(home) or nil,intentKind=not group and "chest" or nil,intentReason=not group and "Preserve surplus possessions; inventory congestion" or nil},"Construct needed storage"''')
replace('''then person.task=storageTask; Survival.noteEarlyAmbition(person); HKDiag.decision(person,"plan: "..storageReason); return end''','''then person.task=storageTask.intentKind and Survival.taskFromDesire(person,storageTask) or storageTask; Survival.noteEarlyAmbition(person); HKDiag.decision(person,"plan: "..storageReason); return end''')
# Require all corners of domestic furniture to be within the assigned home's bounds and supported/covered.
replace('''function Survival.placeFurnishing(p,t)''','''-- HK254: verify the whole domestic footprint, not merely its center. No geometry is changed.
function Survival.domesticFurnishingFits(p,t,pos,rotation)
 if not t.domesticFacility then return true end
 local home=p.homeSite
 if not home or not Survival.homeAssessmentSame(home,t.domesticSite) or not pos then return false end
 local def=Construction.getComponentType(t.kind)
 if not def or not def.size then return false end
 local sideways=(rotation or 0)%180==90
 local hx=(sideways and def.size.Z or def.size.X)/2
 local hz=(sideways and def.size.X or def.size.Z)/2
 if math.abs(pos.X-home.x)+hx>=home.hx or math.abs(pos.Z-home.z)+hz>=home.hz then return false end
 local foot=pos.Y-def.size.Y/2
 for _,dx in ipairs({-hx,hx}) do for _,dz in ipairs({-hz,hz}) do
  local corner=Vector3.new(pos.X+dx,foot,pos.Z+dz)
  if not Construction.floorAt(corner,foot) or not Construction.getOverheadCover(corner,foot+4.7) then return false end
 end end
 return true
end
function Survival.placeFurnishing(p,t)''')
replace('''and LandWorks.furnishingClear(person,t.kind,pos,rot) then
       for _,stand''','''and LandWorks.furnishingClear(person,t.kind,pos,rot) and Survival.domesticFurnishingFits(person,t,pos,rot) then
       for _,stand''')
replace(''' if reached then
  if (t.kind=="gathering_table" or t.kind=="gathering_hall")''',''' if reached then
  if not Survival.domesticFurnishingFits(person,t,t.site,t.rotation or 0) then
   Survival.deferFurnishingSite(person,t,"Residential footprint or cover changed"); Survival.abilityBlocked(person,t.kind,"Clearance changed"); person.task=nil; person.lastFurnish=simTick; Survival.routeStop(person); Survival.count("domesticFootprintRefusals"); return
  end
  if (t.kind=="gathering_table" or t.kind=="gathering_hall")''')
w.write_text(s)
