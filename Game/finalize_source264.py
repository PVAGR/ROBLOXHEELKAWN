from pathlib import Path
P=Path(__file__).parent;w=P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau';s=w.read_text()
def r(a,b):
 global s
 assert s.count(a)==1,(a[:100],s.count(a));s=s.replace(a,b)
r(' local r=state.chestFood and state.chestFood[tostring(c.id)]\n if r and r.incarnation==c.incarnation and ((r.retryAfter or 0)>simTick or simTick-(r.tick or 0)<120) then return nil end',' local deferred=actor.ownedChestSurveyRetry\n if deferred and deferred.id==c.id and deferred.incarnation==c.incarnation and deferred.untilTick>simTick then return nil end\n local r=state.chestFood and state.chestFood[tostring(c.id)]\n if r and r.incarnation==c.incarnation and ((r.retryAfter or 0)>simTick or simTick-(r.tick or 0)<120) then return nil end')
r(' if r and r.incarnation==t.componentIncarnation then r.retryAfter=simTick+40 end\nend\nfunction Survival.hungerStep',' if r and r.incarnation==t.componentIncarnation then r.retryAfter=simTick+40 end\n local state=p.spark\n if state and state.storageId==t.componentId and state.storageIncarnation==t.componentIncarnation then p.ownedChestSurveyRetry={id=t.componentId,incarnation=t.componentIncarnation,untilTick=simTick+40} end\nend\nfunction Survival.hungerStep')
r('  if available and d<=64 and (d<dist or d==dist and (not best or c.id<best.componentId)) then','  local inRange=d<=64 or (p.spark.storageId==c.id and p.spark.storageIncarnation==c.incarnation and Survival.domesticChestOwner(p,c) and d<=128)\n  if available and inRange and (d<dist or d==dist and (not best or c.id<best.componentId)) then')
r(' local c=Construction.getComponent(t.componentId); local g=Survival.cwMember(p)\n if (t.cwGroup',' local c=Construction.getComponent(t.componentId); local g=Survival.cwMember(p)\n local deadline=(t.supplyReserve or t.storageSurvey) and 180 or 100\n if (t.cwGroup')
a=s.index('function Survival.personalStorage(p,t)');b=s.index('function Survival.',a+10);q=s[a:b].replace('simTick-(p.taskStart or simTick)>100','simTick-(p.taskStart or simTick)>deadline');s=s[:a]+q+s[b:]
r('  if not pool or not node or simTick-(person.taskStart or simTick)>100 or (Survival.resourceDeferred(person,node) and not Survival.sharedFoodContact(person,node)) then person.task=nil; Survival.routeStop(person)','  if not pool or not node or simTick-(person.taskStart or simTick)>(t.direction=="withdraw" and 180 or 100) or (Survival.resourceDeferred(person,node) and not Survival.sharedFoodContact(person,node)) then person.task=nil; Survival.routeStop(person)')
r('function Survival.surplus(p)\n for _,item','function Survival.surplus(p)\n local reserve=Survival.deliveryReserve(p)\n for _,item')
r('  if cost then keep=math.max(keep,cost[item] or 0) end\n  local extra','  if cost then keep=math.max(keep,cost[item] or 0) end\n  keep=math.max(keep,reserve[item] or 0)\n  local extra')
r('  if not Survival.furnitureDepositAllowed(person,p.item,p.amount,simTick) then return fail("Keep materials for selected furnishing project") end','''  if not Survival.furnitureDepositAllowed(person,p.item,p.amount,simTick) then return fail("Keep materials for selected furnishing project") end
  if person.task and person.task.type=="personalStorage" and person.task.direction=="deposit" and (not person.isPlayer or person.observerMode) and (p.item=="wood" or p.item=="stone") then
   local keep=Survival.deliveryReserve(person)[p.item] or 0
   if (person.inventory[p.item] or 0)-p.amount<keep then return fail("Keep materials for outstanding construction or production") end
  end''')
r('  local need=math.max(0,cost[k]-p.inventory[k])\n  if need>0 and projected:addItem','  local need=math.max(0,cost[k]-(p.inventory[k] or 0))\n  if need>0 and projected:addItem')
# Preserve the actual failed inspection reason and allow a new source after it rather than blame global scarcity.
r('t.materialFailure=why=="shortage" and "Insufficient stock at inspected supply source"','t.materialFailure=why=="shortage" and "Missing material at inspected communal supply source"')
# Keep old selected reference assertions intact, separate helper for known public stock inspection.
r('function Survival.collectCommunalMaterial(p,t,pool,node,id)','''function Survival.communalSurveyOption(p,item)
 if item~="wood" and item~="stone" then return nil end
 local _,node=Survival.sharedFoodSource(p);local root=p.model and p.model.PrimaryPart
 if not node or not root or (root.Position-node.Position).Magnitude>128 or Survival.resourceDeferred(p,node) or simTick-(p.lastSupplyVisit or -999)<180 then return nil end
 local _,seen=Survival.believedSupply(p)
 if seen and simTick-(seen.tick or 0)<=180 then return nil end
 return {type="storageApproach",target=node.Position,supplyReview=true,prerequisiteItem=item}
end
function Survival.collectCommunalMaterial(p,t,pool,node,id)''')
r('   option=option or Survival.communalMaterialOption(person,item,need) or Survival.prerequisiteGather(person,item) or Survival.prerequisiteSearchOption(person,item)','   option=option or Survival.communalMaterialOption(person,item,need) or Survival.prerequisiteGather(person,item) or Survival.communalSurveyOption(person,item) or Survival.prerequisiteSearchOption(person,item)')
r(' if Footpaths.traffic[key]>=Config.FOOTPATH_TRAFFIC_THRESHOLD and (Footpaths.paintedCount or 0)<Config.FOOTPATH_MAX_CELLS then\n  Footpaths.paint(key)',' if Footpaths.traffic[key]>=Config.FOOTPATH_TRAFFIC_THRESHOLD and (Footpaths.paintedCount or 0)<Config.FOOTPATH_MAX_CELLS then\n  Footpaths.paintRetry=Footpaths.paintRetry or {};if (Footpaths.paintRetry[key] or 0)>simTick then return end\n  Footpaths.paint(key);Footpaths.paintRetry[key]=not Footpaths.cells[key] and simTick+80 or nil')
r('Footpaths.traffic = {}; Footpaths.subTraffic={};Footpaths.paintInfo={};Footpaths.trafficCount=0','Footpaths.traffic = {}; Footpaths.subTraffic={};Footpaths.paintInfo={};Footpaths.paintRetry={};Footpaths.trafficCount=0')
w.write_text(s)
p=P/'test262.py';t=p.read_text().replace('Survival.communalMaterialOption=function()return nil end','Survival.communalMaterialOption=function()return nil end;Survival.communalSurveyOption=function()return nil end');p.write_text(t)
