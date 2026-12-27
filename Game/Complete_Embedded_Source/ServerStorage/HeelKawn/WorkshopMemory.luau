-- A resident can see a bench, leave to get materials, and remember the way back.
-- Seeing it is not proof of access, use, public ownership or payment.
local Memory={}
function Memory.see(p,c,tick)
 if not p.identityKey or c.type~="workbench" or c.progress<1 then return end
 local s=p:sparkState()
 local r=s.benchSightings or {}
 s.benchSightings=r
 local index
 for i,v in ipairs(r) do if v.id==c.id then index=i; break end end
 if index then table.remove(r,index) end
 table.insert(r,1,{id=c.id,incarnation=c.incarnation,tick=tick})
 while #r>4 do table.remove(r) end
end
function Memory.recall(p,tick,C,consider)
 local r=p.spark and p.spark.benchSightings
 if type(r)~="table" then return end
 for i=1,math.min(#r,4) do
  local v=r[i]
  if type(v)=="table" and type(v.id)=="number" and type(v.tick)=="number" and tick>=v.tick
   and tick-v.tick<=1200 and C.validIncarnation(v.incarnation) then
   local c=C.getComponent(v.id)
   if c and c.incarnation==v.incarnation and c.type=="workbench" and c.progress>=1 then consider(c,true) end
  end
 end
end
-- Loss of the exact facility invalidates the return plan. Nothing is claimed.
function Memory.plan(p,d,tick)
 if d.productionKind~="tool" or not d.productionCost then return end
 if not d.returnBenchId then return end
 local inv=p.inventory
 local function amount(k)return math.min(d.productionCost[k] or 0,inv[k] or 0)end
 p.benchReturn={id=d.returnBenchId,incarnation=d.returnBenchIncarnation,tick=tick,
  body=p.bodyEpoch,control=p.controlEpoch,owner=p.identityKey,have=amount("stone")+amount("fiber")+amount("wood")}
end
function Memory.current(p,tick,C)
 local r=p.benchReturn
 if not r or tick<r.tick or tick-r.tick>150 or r.body~=p.bodyEpoch or r.control~=p.controlEpoch or r.owner~=p.identityKey then return end
 local c=C.getComponent(r.id)
 if not c or c.type~="workbench" or c.progress<1 or not C.validIncarnation(r.incarnation) or c.incarnation~=r.incarnation then return end
 local inv=p.inventory
 local have=math.min(inv.stone or 0,2)+math.min(inv.wood or 0,1)+math.min(inv.fiber or 0,1)
 if have>r.have then return c,have end
end
-- Offer one follow-up only on improved holdings. Remove stale explanations,
-- keep the original costs, capacity, interests and bodily constraints.
function Memory.followUp(p,traits,tick,C,S,needs)
 local bench,have=Memory.current(p,tick,C)
 if not bench or not S.helpAutonomous(p) or p.isChild or needs.hunger<.55 or needs.energy<.45 or needs.warmth<.25 then return end
 if tick<(p.benchRevisitAfter or 0) or tick-(p.lastBenchExperiment or -999)<60 then return end
 local a=p.spark and p.spark.artisan
 if a and ((a.order and a.order.status=="accepted") or (a.request and a.request.status=="accepted")) then return end
 local root=p.model and p.model.PrimaryPart
 if not root or (root.Position-bench.position).Magnitude>96 or S.facilityDeferred(p,bench) then return end
 if p:hasTool() and (p:knowsTechnique("haftedTool") or (traits.curiosity or 0)<=.65) then return end
 p.benchRevisitAfter=tick+12
 local cost={wood=1,stone=2,fiber=1}
 local d
 if have==4 and S.productionCapacity(p,cost,nil) then
  d={type="benchCraft",componentId=bench.id,componentIncarnation=bench.incarnation,productionKind="tool",productionCost=cost,weight=1.4+.65*(traits.industriousness or .5)}
 elseif have<4 then
  d=S.productionMaterial(p,cost,"tool",1+.45*(traits.industriousness or .5),false)
 end
 if d then
  d.returnBenchId=bench.id;d.returnBenchIncarnation=bench.incarnation;d.benchFollowUp=true
  return d
 end
end
return Memory
