from pathlib import Path
P=Path(__file__).parent
w=P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau';s=w.read_text()
def r(a,b):
 global s
 assert s.count(a)==1,(a[:100],s.count(a));s=s.replace(a,b)
r('(root.Position-c.position).Magnitude<=128 and (r.retryAfter or 0)<=simTick','((root.Position-c.position).Magnitude<=64 or actor.spark.storageId==c.id and actor.spark.storageIncarnation==c.incarnation and (root.Position-c.position).Magnitude<=128) and (r.retryAfter or 0)<=simTick')
r('local rememberedPlant=ownPlant and d<=128 and (not known or known.amount>0 or simTick-known.tick>=120)','local rememberedPlant=ownPlant and d<=128 and (ownPlant.wood and ownPlant.wood>0 or simTick>=(ownPlant.expectedMatureTick or math.huge)) and (not known or known.amount>0 or simTick-known.tick>=120)')
# Preserve movement threshold and chord validation, but let genuine within-cell travel inform the trail.
r(' if math.floor(old.X/cell)==math.floor(pos.X/cell) and math.floor(old.Z/cell)==math.floor(pos.Z/cell) then return nil end',' if math.floor(old.X/4)==math.floor(pos.X/4) and math.floor(old.Z/4)==math.floor(pos.Z/4) then return nil end')
r(' local previous=math.floor(old.X/cell)..","..math.floor(old.Z/cell)',' local previous=math.floor(old.X/4)..","..math.floor(old.Z/4)')
r('  if key~=previous then\n   if not seen[key] then seen[key]=true; keys[#keys+1]=key;subcells[key]={} end\n   subcells[key][math.floor(q.X/4)..","..math.floor(q.Z/4)]=true','  local sub=math.floor(q.X/4)..","..math.floor(q.Z/4)\n  if sub~=previous then\n   if not seen[key] then seen[key]=true; keys[#keys+1]=key;subcells[key]={} end\n   subcells[key][sub]=true')
# Avoid false capacity refusal if already at the pool. Contact remains compulsory.
r(' if not pool or not node or Survival.resourceDeferred(p,node) then t.materialFailure="Supply source unavailable or approach deferred";return "blocked" end\n if not Survival.sharedFoodContact(p,node) then',' if not pool or not node then t.materialFailure="Supply source unavailable";return "blocked" end\n if not Survival.sharedFoodContact(p,node) then\n  if Survival.resourceDeferred(p,node) then t.materialFailure="Supply approach deferred after a failed journey";return "blocked" end')
# Public stockpile choice can be used by construction, tool, cooking and other practical acquisition planners.
r('function Survival.prerequisiteGather(p,item)','''function Survival.communalMaterialOption(p,item,targetQuantity)
 if (item~="wood" and item~="stone") or not Survival.stockQuantity(targetQuantity) or (p.inventory[item] or 0)>=targetQuantity or p:freeFor(item)<1 then return nil end
 local _,node,id=Survival.sharedFoodSource(p)
 if not node or Survival.resourceDeferred(p,node) then return nil end
 local memory,seen=Survival.believedSupply(p)
 if not seen or simTick-(seen.tick or 0)>180 or (memory[item] or 0)<=0 then return nil end
 return {type="storageApproach",target=node.Position,item=item,targetQuantity=targetQuantity,direction="withdraw",supplySettlement=id,supplyReview=true}
end
function Survival.collectCommunalMaterial(p,t,pool,node,id)
 if t.supplySettlement~=id or (t.item~="wood" and t.item~="stone") or not Survival.stockQuantity(t.targetQuantity) or not Survival.sharedFoodContact(p,node) then return false end
 local item=t.item;local before=p.inventory[item] or 0;local stored=pool[item] or 0
 if not Survival.stockQuantity(before) or not Survival.stockQuantity(stored) then return false end
 local take=math.min(math.max(0,t.targetQuantity-before),stored,p:freeFor(item))
 if take<1 then return false end
 local moved=Survival.collectProjectMaterials(p,pool,{[item]=before+take})
 if not moved or moved[item]~=take then return false end
 Survival.count("communalMaterialWithdrawals");Survival.count("communalMaterialUnits",take)
 if pool==stockpile then pcall(updateStockpileVisuals) end
 pcall(function()p:sparkEvent(simTick,"communalMaterialReceipt",{item=item,amount=take,beforeCarried=before,afterCarried=p.inventory[item],beforeStored=stored,afterStored=pool[item],settlement=id,project=t.intentProjectKind or t.productionKind})end)
 return true
end
function Survival.prerequisiteGather(p,item)''')
r('   local gather,canGather=Survival.prerequisiteGather(person,k)\n    if gather then','   local shared=Survival.communalMaterialOption(person,k,n);if shared then return shared end\n    local gather,canGather=Survival.prerequisiteGather(person,k)\n    if gather then')
r('   local reserve=Survival.reservePossessionPlan(p,item,n)\n   if reserve then reserve.weight=weight; reserve.productionKind=kind; reserve.productionCost=cost; return reserve end\n   local gather,canGather=Survival.prerequisiteGather(p,item)','''   local reserve=Survival.reservePossessionPlan(p,item,n)
   if not reserve then local c=Survival.ownedChestSurvey(p);if c then reserve={type="personalStorage",componentId=c.id,componentIncarnation=c.incarnation,direction="refresh",storageSurvey=true} end end
   reserve=reserve or Survival.communalMaterialOption(p,item,n)
   if reserve then reserve.weight=weight; reserve.productionKind=kind; reserve.productionCost=cost; return reserve end
   local gather,canGather=Survival.prerequisiteGather(p,item)''')
r('   option=option or Survival.prerequisiteGather(person,item) or Survival.prerequisiteSearchOption(person,item)','   option=option or Survival.communalMaterialOption(person,item,need) or Survival.prerequisiteGather(person,item) or Survival.prerequisiteSearchOption(person,item)')
r('  elseif Survival.sharedFoodContact(person,node) or (Survival.resourceApproach(person,node,6,"walk") and Survival.sharedFoodContact(person,node)) then\n   person.task=nil; Survival.routeStop(person); person.lastSupplySenseTick=nil','''  elseif Survival.sharedFoodContact(person,node) or (Survival.resourceApproach(person,node,6,"walk") and Survival.sharedFoodContact(person,node)) then
   if t.direction=="withdraw" then Survival.collectCommunalMaterial(person,t,pool,node,id) end
   person.task=nil; Survival.routeStop(person); person.lastSupplySenseTick=nil;person.lastSupplyVisit=simTick''')
r(' if not Survival.abilityRetry(p,"chest") then return nil end\n local state=p:sparkState(); local item,amount=Survival.surplus(p)',' local state=p:sparkState(); local item,amount=Survival.surplus(p)')
r(' if not crowded or not item or deferredExisting then return nil end\n -- One pending personal chest',' if not crowded or not item or deferredExisting or not Survival.abilityRetry(p,"chest") then return nil end\n -- One pending personal chest')
# Do not abandon acquisition because a prior material failure is on placement cooldown.
r('  if Survival.abilityRetry(person,kind) and (kind~="garden_bed" or Survival.foodDemand(person))','''  local retry=Survival.abilityRetry(person,kind)
  if not retry and continuing and (not nearby or nearby.progress<1) then
   local blocker=person:sparkState().blockedCapabilities and person:sparkState().blockedCapabilities[kind]
   if blocker and blocker.code=="missing_material" and simTick-(blocker.tick or simTick)>=15 then
    local def=Construction.getComponentType(kind)
    if def and def.cost then local recovery=Survival.furnishingSupplyOption(person,def.cost,kind,q.reason or "Obtain remaining project materials",.8);if recovery then desires[#desires+1]=recovery end end
   end
  end
  if retry and (kind~="garden_bed" or Survival.foodDemand(person))''')
# Preserve active goal provenance on direct stockpile collection for Qwen's active project budget.
r('local acquiring=t.type=="chop" or t.type=="mine" or (t.type=="personalStorage" and t.supplyReserve and t.direction=="withdraw" and not t.toolKind)','local acquiring=t.type=="chop" or t.type=="mine" or (t.type=="personalStorage" and t.supplyReserve and t.direction=="withdraw" and not t.toolKind) or (t.type=="storageApproach" and t.direction=="withdraw")')
w.write_text(s)
# Add no-op dependency stubs to OLD fixture, not to production or expectations.
p=P/'test262.py';s=p.read_text();s=s.replace('Survival.reservePossessionPlan=function()return withdraw end','Survival.reservePossessionPlan=function()return withdraw end\nSurvival.ownedChestSurvey=function()return nil end;Survival.communalMaterialOption=function()return nil end');p.write_text(s)
# Avoid report schema tick ceiling below host's valid ticks.
p=P/'model_bridge.py';s=p.read_text().replace("any(type(v) is not int or v<0 or v>24_000_000 for v in supply.values()) or supply['observedTick']>p['tick']","any(type(supply[k]) is not int or not 0<=supply[k]<=24_000_000 for k in ('wood','stone','food')) or type(supply['observedTick']) is not int or not 0<=supply['observedTick']<=p['tick']");p.write_text(s)
