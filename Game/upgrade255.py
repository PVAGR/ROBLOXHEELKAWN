from pathlib import Path
P=Path(__file__).parent
W=P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau'
C=P/'Complete_Embedded_Source/ServerStorage/HeelKawn/Construction.luau'
B=P/'Complete_Embedded_Source/ServerStorage/HeelKawn/CreatorBoard.luau'
def sub(s,a,b,count=1):
 assert s.count(a)==count,(a[:100],s.count(a),count)
 return s.replace(a,b)
w=W.read_text();c=C.read_text();b=B.read_text()
# The actual paid component receipt is the source; never spend through an evidence callback.
c=sub(c,'    local paid,materials\n    if prepared then actor.inventory["kit_"..typeName]-=1;', '''    local before,cost
    if Construction.onPaidPlacement and actor and actor.inventory then
     cost=prepared and {["kit_"..typeName]=1} or def.cost
     before={}; for k in pairs(cost) do before[k]=actor.inventory[k] or 0 end
    end
    local paid,materials
    if prepared then actor.inventory["kit_"..typeName]-=1;''')
c=sub(c,'    indexAdd(record)\n    if record.progress>=1 and Construction.autoContactJoints', '''    indexAdd(record)
    if before and Construction.onPaidPlacement then
     local observed,err=pcall(Construction.onPaidPlacement,actor,record,cost,before)
     if not observed then warn("[Construction] Paid placement observation failed: "..tostring(err)) end
    end
    if record.progress>=1 and Construction.autoContactJoints''')
c=sub(c,'    if record.progress>=1 and Construction.onCompleted then pcall(Construction.onCompleted,record) end\n    return { success = true, id = record.id', '''    if record.progress>=1 and Construction.onCompleted then pcall(Construction.onCompleted,record) end
    if record.progress>=1 and Construction.onWorkCompleted and actor then pcall(Construction.onWorkCompleted,actor,record,opts.tick or 0,0) end
    return { success = true, id = record.id''')
c=sub(c,'function Construction.advanceProgress(id, amount)','function Construction.advanceProgress(id, amount, actor, tick)')
c=sub(c,'\treturn { success = true, id = id, progress = record.progress }',''' if not wasComplete and record.progress>=1 and actor and Construction.onWorkCompleted then pcall(Construction.onWorkCompleted,actor,record,tick or 0,previous) end
\treturn { success = true, id = id, progress = record.progress }''')
# Actual unpaid furniture path; old goal can remain paused through a supply trip. No remote stock.
helper='''-- HK255: one current selected furnishing goal, with actual unpaid recipe or kit.
-- A planning preference, not an exclusive lock over every inventory mutation.
function Survival.unpaidFurnitureCost(p,tick)
 local g=p.furnishGoal
 if not g or tick-(g.since or tick)>650 then return nil end
 local q=p.spark and p.spark.projects and p.spark.projects[g.kind]
 if not q or q.id~=g.projectId or q.status=="completed" or q.status=="abandoned" then return nil end
 local t=p.task
 if t and t.intentProjectId and (t.intentProjectId~=q.id or t.intentProjectKind~=g.kind) then return nil end
 if t and (t.cwGroup or t.accessTargetId or t.reviewFacility) then return nil end
 if g.componentId then
  local rec=Construction.getComponent(g.componentId)
  if rec and rec.incarnation==g.componentIncarnation and rec.type==g.kind then return {} end
  -- A lost target is a new planning question, not permission to reserve a second recipe.
  return nil
 end
 local def=Construction.getComponentType(g.kind)
 if not def or not def.cost then return nil end
 if Survival.prefabHasKit(p,g.kind) then return {["kit_"..g.kind]=1} end
 return def.cost
end
function Survival.furnitureDepositAllowed(p,item,amount,tick)
 if p.isPlayer and not p.observerMode then return true end
 if not p.needs or p.needs.hunger<.2 or p.needs.energy<.08 or p.needs.warmth<.12 then return true end
 local cost=Survival.unpaidFurnitureCost(p,tick)
 local need=cost and cost[item] or 0
 if need<=0 then return true end
 local have=p.inventory[item] or 0
 return Survival.stockQuantity(have) and Survival.stockQuantity(amount) and amount<=math.max(0,have-need)
end
'''
w=sub(w,'function Survival.deliveryReserve(p)',helper+'function Survival.deliveryReserve(p)')
old=''' local goal=p.furnishGoal
 if goal and simTick-(goal.since or simTick)<=650 then
  local def=Construction.getComponentType(goal.kind)
  local qf=p.spark and p.spark.projects and p.spark.projects[goal.kind]
  if def and def.cost and qf and qf.status~="completed" and qf.status~="abandoned" then
   for k in pairs(r) do r[k]=math.max(r[k],def.cost[k] or 0) end
  end
 end'''
w=sub(w,old,''' local furnitureCost=Survival.unpaidFurnitureCost(p,simTick)
 if furnitureCost then for k in pairs(r) do r[k]=math.max(r[k],furnitureCost[k] or 0) end end''')
w=sub(w,'''  local goal=p.furnishGoal
  local def=goal and simTick-(goal.since or simTick)<=650 and Construction.getComponentType(goal.kind)
  local q=goal and p.spark and p.spark.projects and p.spark.projects[goal.kind]
  if def and def.cost and q and q.status~="completed" and q.status~="abandoned" then keep=math.max(keep,def.cost[item] or 0) end''','''  local cost=Survival.unpaidFurnitureCost(p,simTick)
  if cost then keep=math.max(keep,cost[item] or 0) end''')
w=sub(w,'''  -- No mutation until all capacity and identity checks pass.
  Survival.takePayload(person,p,index)''','''  -- Recheck selected material need at the actual deposit boundary, not only when planning.
  if not Survival.furnitureDepositAllowed(person,p.item,p.amount,simTick) then return fail("Keep materials for selected furnishing project") end
  -- No mutation until all capacity and identity checks pass.
  Survival.takePayload(person,p,index)''')
# Do not let a stale linked undertaking make a new paid furnishing placement.
w=sub(w,'''function Survival.placeFurnishing(p,t)
 -- Recompute''','''function Survival.placeFurnishing(p,t)
 if t.intentProjectId then
  local q=p.spark and p.spark.projects and p.spark.projects[t.intentProjectKind]
  if p.task~=t or t.intentProjectKind~=t.kind or not q or q.id~=t.intentProjectId or q.status~="active" then return {success=false,reason="Selected furnishing project changed"},false end
 end
 -- Recompute''')
# Emit actual measured debit and crossing; exact ledger remains separate, no promotion.
obs='''-- HK255: physical mutation observations. These are not exact-terminal stage bindings.
function Survival.placementObservation(actor,rec,cost,before)
 if not actor or not actor.inventory or not actor.sparkEvent or not Construction.personalPlacement(actor,rec) then return false end
 local paid,after={},{}
 for k,n in pairs(cost) do
  local old=before[k];local new=actor.inventory[k] or 0
  if not Survival.stockQuantity(n) or not Survival.stockQuantity(old) or not Survival.stockQuantity(new) or old-new~=n or (rec.payment.personal[k] or 0)~=n then return false end
  if n>0 then paid[k]=n;after[k]=new end
 end
 for k,n in pairs(rec.payment.personal) do if paid[k]~=n then return false end end
 if not next(paid) then return false end
 local t=actor.task;local q=t and t.intentProjectKind and actor.spark and actor.spark.projects and actor.spark.projects[t.intentProjectKind]
 local project=q and q.id==t.intentProjectId and t.intentProjectKind==rec.type and t.type=="furnish" and q.status=="active" and q.id or nil
 actor:sparkEvent(simTick,"physicalPaymentObserved",{component=rec.id,incarnation=rec.incarnation,kind=rec.type,paid=paid,before=before,after=after,projectId=project,proposal=t and t.genesisProposal and t.genesisProposal.id or nil,prepared=rec.payment.prepared==true})
 Survival.count("physicalPaymentsObserved")
 return true
end
function Survival.geometryObservation(actor,rec,tick,previous)
 if not actor or not actor.sparkEvent or type(previous)~="number" or previous>=1 or rec.progress<1 or not Construction.validIncarnation(rec.incarnation) then return false end
 local t=actor.task
 actor:sparkEvent(tick,"physicalGeometryObserved",{component=rec.id,incarnation=rec.incarnation,kind=rec.type,beforeProgress=previous,afterProgress=rec.progress,geometryRevision=Construction.geometryRevision(),proposal=t and t.genesisProposal and t.genesisProposal.id or nil})
 Survival.count("physicalGeometryObserved")
 return true
end
'''
w=sub(w,'Construction.onCompleted=function(rec)',obs+'Construction.onPaidPlacement=Survival.placementObservation\nConstruction.onWorkCompleted=Survival.geometryObservation\nConstruction.onCompleted=function(rec)')
for old,new in [ ('Construction.advanceProgress(id,0.25)','Construction.advanceProgress(id,0.25,person,simTick)'),('Construction.advanceProgress(t.workId, Config.CONSTRUCT_PROGRESS_PER_TICK*(comp.type:sub(1,6)=="grand_" and 0.5 or 1))','Construction.advanceProgress(t.workId, Config.CONSTRUCT_PROGRESS_PER_TICK*(comp.type:sub(1,6)=="grand_" and 0.5 or 1),person,simTick)'),('Construction.advanceProgress(c.id,Config.CONSTRUCT_PROGRESS_PER_TICK*(c.type:sub(1,6)=="grand_" and 0.5 or 1))','Construction.advanceProgress(c.id,Config.CONSTRUCT_PROGRESS_PER_TICK*(c.type:sub(1,6)=="grand_" and 0.5 or 1),p,simTick)'),('Construction.advanceProgress(c.id,Config.CONSTRUCT_PROGRESS_PER_TICK)','Construction.advanceProgress(c.id,Config.CONSTRUCT_PROGRESS_PER_TICK,p,simTick)'),('Construction.advanceProgress(c.id,0.25)','Construction.advanceProgress(c.id,0.25,person,simTick)')]: w=sub(w,old,new,2 if old=='Construction.advanceProgress(c.id,Config.CONSTRUCT_PROGRESS_PER_TICK)' else 1)
w=sub(w,'version = "HK254-project-continuity"','version = "HK255-measured-development"')
# Keep the two older high-value evidence slots, not extra unbounded prompt data.
b=sub(b,"r.kind=='projectMaterialReceipt' then", "(r.kind=='projectMaterialReceipt' or r.kind=='physicalPaymentObserved' or r.kind=='physicalGeometryObserved') then")
for path,s in [(W,w),(C,c),(B,b)]:path.write_text(s)
for path,s in [(P/'host_candidate/HeelKawnWorld.luau',w),(P/'host_candidate/CreatorBoard.luau',b),(P/'CreatorBoard.luau',b)]:path.write_text(s)
# Update model instructions with actual event semantics; no claim that the whole project is complete.
m=P/'model_bridge.py';s=m.read_text();s=sub(s,'BUILD=254','BUILD=255');s=sub(s,'Transfer arithmetic with unverified project binding is not a verified prediction, payment, geometry, access or use.', 'Transfer arithmetic with unverified project binding is not a verified prediction, payment, geometry, access or use. physicalPaymentObserved records a measured personal debit at actual placement; physicalGeometryObserved records a completed component, not a completed home, reachable access, or successful use. Match component and incarnation. Do not buy already-paid work again.');m.write_text(s)
l=P/'launch_heelkawn.py';s=l.read_text();s=sub(s,'HeelKawn_254_Project_Continuity.rbxlx','HeelKawn_255_Measured_Development.rbxlx');s=sub(s,'HeelKawn_254_HTTPS_PRIVATE.rbxlx','HeelKawn_255_HTTPS_PRIVATE.rbxlx');l.write_text(s)
