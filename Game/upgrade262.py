from pathlib import Path
P=Path(__file__).resolve().parent
W=P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau'
B=P/'Complete_Embedded_Source/ServerStorage/HeelKawn/GenesisBrain.luau'
s=W.read_text()
def replace(old,new):
 global s
 assert s.count(old)==1,old[:120]
 s=s.replace(old,new,1)
# Keep original version tests historically valid via explicit new version check, not a hidden old label.
replace('version = "HK260-transfer-evidence"','version = "HK262-domestic-continuity"')
replace('''     break
    end
   end
  end
 end
 clear();return "travelling"
end
function Survival.fetchConstructionBundle''','''     -- A rejected row is not a transfer. Reinspect the next eligible row.
    end
   end
  end
 end
 -- This chest was physically inspected but yielded none of the outstanding
 -- material. Do not immediately pick the same unchanged memory again.
 Survival.deferReserveFood(p,{componentId=c.id,componentIncarnation=c.incarnation})
 clear();return "travelling"
end
function Survival.fetchConstructionBundle''')
# A common actual prerequisite selection, for the standard furnishing planner
# and for personal residential storage. No material is awarded by planning.
start=s.index('function Survival.domesticFacilityOption(');end=s.index('function Survival.furnishingDesires(',start)
s=s[:start]+'''-- HK262: choose a feasible prerequisite rather than silently discarding a
-- furnishing ambition when the recipe cannot yet be funded.
function Survival.furnishingSupplyOption(person,cost,kind,reason,weight)
 for _,item in ipairs(Person.Reason.sortedKeys(cost)) do
  local need=cost[item]
  if Survival.planFunds(person,item)<need and person:freeFor(item)>0 then
   local option=Survival.reservePossessionPlan(person,item,need) or Survival.prerequisiteGather(person,item) or Survival.prerequisiteSearchOption(person,item)
   if option then
    option.intentKind=kind;option.intentReason=reason;option.weight=weight
    option.prerequisiteItem=item
    return option
   end
  end
 end
 return nil
end
function Survival.domesticFacilityOption(person,kind,traits,decision)
 local home=person.homeSite; local root=person.model and person.model.PrimaryPart
 if not home or not root or home.hx*home.hz*4<384 or not Survival.homeAssessmentNear(person,home) or not Survival.abilityRetry(person,kind) then return nil end
 local state=person:sparkState();local known=kind=="chest" and state.storageId or nil
 local weight=.45+(traits.industriousness or .5)*.45
 local reason="Equip spacious residence for personal work and storage"
 local function personal(c)
  if not c or c.type~=kind or not Construction.validIncarnation(c.incarnation) or not Construction.personalPlacement(person,c) then return false end
  if kind=="chest" then local group,conflict=Survival.chestGroup(c);if group or conflict then return false end end
  return true
 end
 local function resume(c)
  if c.progress>=1 or not Survival.furnishingWorkAllowed(person,c) or Survival.facilityDeferred(person,c) then return nil end
  return {type="furnish",kind=kind,componentId=c.id,componentIncarnation=c.incarnation,intentKind=kind,intentReason="Finish already-paid residential "..kind,domesticFacility=true,domesticSite=table.clone(home),weight=weight+.5}
 end
 -- A valid private paid chest suppresses duplicates, not its own completion.
 local remembered=known and Construction.getComponent(known)
 if Survival.chestScope(remembered,state.storageIncarnation) and personal(remembered) then
  if (remembered.position-root.Position).Magnitude<=64 then return resume(remembered) end
  return nil
 end
 local rows=decision and decision.rows
 if not rows then rows=Construction.getNearXZ(home.x,home.z,home.hx+home.hz);if decision then decision.rows=rows end end
 local pending,complete
 for _,c in ipairs(rows) do
  if personal(c) and math.abs(c.position.X-home.x)<home.hx and math.abs(c.position.Z-home.z)<home.hz then
   if c.progress>=1 then complete=true
   elseif not pending or c.id<pending.id then pending=c end
  end
 end
 -- Existing paid work has priority over a new purchase. The executor still
 -- validates its incarnation, permission, work point and entrance clearance.
 if pending then return resume(pending) end
 if complete then return nil end
 local ev=decision and decision.evaluated and decision.ev
 if not decision or not decision.evaluated then ev=ConstructionMind.evaluateSite(home);if decision then decision.evaluated=true;decision.ev=ev end end
 if not ev or ev.coverage<.9 or ev.floor<.9 or ev.walls<.95 or (ev.walkArea or 0)<180 then return nil end
 local def=Construction.getComponentType(kind);if not def or not def.cost then return nil end
 if not Survival.prefabHasKit(person,kind) then
  local missing=false
  for item,n in pairs(def.cost) do if Survival.planFunds(person,item)<n then missing=true;break end end
  if missing then
   local option=Survival.furnishingSupplyOption(person,def.cost,kind,reason,weight*.8)
   if option then option.domesticSupply=true end
   return option
  end
 end
 return {type="furnish",kind=kind,intentKind=kind,intentReason=reason,domesticFacility=true,domesticSite=table.clone(home),weight=weight}
end
'''+s[end:]
replace('''    elseif person:freeFor(missing)>0 then
     local supply=Survival.reservePossessionPlan(person,missing,def.cost[missing]) or Survival.prerequisiteGather(person,missing) or Survival.prerequisiteSearchOption(person,missing)
     if supply then supply.intentKind=kind;supply.intentReason=reason;supply.weight=weight*.65;table.insert(desires,supply) end
''','''    else
     local supply=Survival.furnishingSupplyOption(person,def.cost,kind,reason,weight*.65)
     if supply then table.insert(desires,supply) end
''')
# Storage congestion path also gets search and known storage retrieval rather
# than treating no tree in immediate sight as a permanent chest blocker.
replace('''   local node=k=="wood" and nearestTree(p) or k=="stone" and nearestStone(p) or nil
   if node and p:freeFor(k)>0 then return {type=k=="stone" and "mine" or "chop",resourceTarget=node,intentKind="chest",intentReason="Obtain missing storage material"},"Obtain missing storage material" end
''','''   local option=Survival.furnishingSupplyOption(p,def.cost,"chest","Obtain missing storage material",1)
   if option then return option,"Obtain missing storage material" end
''')
W.write_text(s)
# Expose what the offered action actually does; the frozen executor contract
# remains exactly as before. Short action-specific details are not receipts.
b=B.read_text();old=" local parts={};for _,k in ipairs({'kind','intentKind','componentId','seekResource','resource','op','recipe','supplyItem','role'}) do local v=d[k];if type(v)=='string' or type(v)=='number' then parts[#parts+1]=k..'='..tostring(v) end end"
new=""" local parts={}
 -- Prioritize material, direction and exact quantity before general labels.
 -- Previously two opposite chest actions could look identical to the model.
 for _,k in ipairs({'direction','item','amount','targetQuantity','prerequisiteItem','kind','intentKind','componentId','toolKind','recipe','seekResource','resource','op','supplyItem','role'}) do
  local v=d[k];if type(v)=='string' or type(v)=='number' then parts[#parts+1]=k..'='..tostring(v) end
 end
 if d.commissionFiber then parts[#parts+1]='gather=fiber' end
 if d.domesticSupply or d.domesticFacility then parts[#parts+1]='residential=true' end"""
assert b.count(old)==1;b=b.replace(old,new,1);B.write_text(b)
# Keep duplicate source mirrors used by regression harnesses consistent.
(P/'host_candidate/HeelKawnWorld.luau').write_bytes(W.read_bytes())
(P/'GenesisBrain.luau').write_bytes(B.read_bytes())
p=P/'test254.py';t=p.read_text();assert t.count('version = "HK260-transfer-evidence"')==1;p.write_text(t.replace('version = "HK260-transfer-evidence"','version = "HK262-domestic-continuity"'))
p=P/'launch_heelkawn.py';t=p.read_text();assert t.count('HeelKawn_260_Transfer_Evidence.rbxlx')==1;p.write_text(t.replace('HeelKawn_260_Transfer_Evidence.rbxlx','HeelKawn_262_Residential_Continuity.rbxlx').replace('HeelKawn_260_HTTPS_PRIVATE.rbxlx','HeelKawn_262_HTTPS_PRIVATE.rbxlx'))
p=P/'verify_release.py';t=p.read_text();p.write_text(t.replace('MANIFEST_261.json','MANIFEST_262.json'))
