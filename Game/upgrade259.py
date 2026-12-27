from pathlib import Path
P=Path(__file__).resolve().parent
R=P/'Complete_Embedded_Source'; W=R/'ServerScriptService/HeelKawnWorld.luau'; B=R/'ServerStorage/HeelKawn/CreatorBoard.luau'; S=R/'ServerStorage/HeelKawn/Person.luau'
def replace(s,a,b):
 assert s.count(a)==1,(a[:90],s.count(a));return s.replace(a,b,1)
s=W.read_text();s=replace(s,'HK258K-measured-storage','HK259-comparable-experience')
a=s.index('function Survival.recordMiningMeasurement(');b=s.index('function Survival.commitNodeMine(',a)
s=s[:a]+'''function Survival.recordMiningMeasurement(p,node,tool,amount,before,stock,energy,durability,capacity,mult)
 if not p.model or not p.alive or type(p.identityKey)~="string" or p.identityKey=="" then return end
 if type(capacity)~="number" or capacity<amount or type(mult)~="number" or not (mult>0 and mult<math.huge) then return end
 if (p.inventory.stone or 0)-before~=amount or stock-node.Stone.Value~=amount or amount<=0 then return end
 if tool and (type(tool.id)~="string" or type(durability)~="number" or durability-tool.durability~=1) then return end
 if not tool and p.needs.energy~=energy then return end
 -- Identity belongs to this actual resource instance, not a name/position. Never persisted across runs.
 Survival.miningMeasurementNodes=Survival.miningMeasurementNodes or setmetatable({},{__mode="k"})
 local key=Survival.miningMeasurementNodes[node]
 if not key then
  Survival.miningMeasurementNext=(Survival.miningMeasurementNext or 0)+1
  key="node:"..tostring(Survival.miningMeasurementNext);Survival.miningMeasurementNodes[node]=key
 end
 local mode=tool and "tool" or "hand"
 p.lastMiningMeasurements=p.lastMiningMeasurements or {}
 local prior=p.lastMiningMeasurements[mode]
 if prior and prior.node==key and prior.artifact==(tool and tool.id) and prior.body==p.model and prior.bodyEpoch==(p.bodyEpoch or 0) and prior.control==(p.controlEpoch or 0) and simTick>=prior.tick and simTick-prior.tick<25 then return end
 p.lastMiningMeasurements[mode]={node=key,artifact=tool and tool.id,body=p.model,bodyEpoch=p.bodyEpoch or 0,control=p.controlEpoch or 0,tick=simTick}
 p:sparkEvent(simTick,"physicalMiningObserved",{mode=mode,nodeIncarnation=key,pack=p.inventory.packKind or "none",multiplier=mult,capacityBefore=capacity,artifact=tool and tool.id,toolType=tool and tool.type,source=node.Name,amount=amount,carriedBefore=before,carriedAfter=p.inventory.stone,stockBefore=stock,stockAfter=node.Stone.Value,energyBefore=energy,energyAfter=p.needs.energy,durabilityBefore=durability,durabilityAfter=tool and tool.durability,bodyEpoch=p.bodyEpoch or 0,controlEpoch=p.controlEpoch or 0})
 Survival.count("physicalMiningObserved")
end
'''+s[b:]
s=replace(s,'if tool and not pcall(Survival.recordMiningMeasurement,p,node,tool,amount,before,stock,energy,durability) then','if not pcall(Survival.recordMiningMeasurement,p,node,tool,amount,before,stock,energy,durability,capacity,mult) then')
s=replace(s,'artifactsAfter=artifactsAfter,paid=paid,before=prior,after=after,proposal=t and t.genesisProposal and t.genesisProposal.id or nil','artifactsAfter=artifactsAfter,paid=paid,before=prior,after=after,bodyEpoch=p.bodyEpoch,controlEpoch=p.controlEpoch,artifactCreator=tool.creatorKey,artifactCreated=tool.created,proposal=t and t.genesisProposal and t.genesisProposal.id or nil')
# Cooking records commit deltas, not nutritional effects or current inventory.
s=replace(s,'-- First cooking station: actual ingredients, fuel, access and a completed result.\nfunction Survival.cookMeal','''-- First cooking station: actual ingredients, fuel, access and a completed result.
function Survival.recordCookingMeasurement(p,c,kitchen,before,energy)
 if not p.alive or not p.model or type(p.identityKey)~="string" or p.identityKey=="" or not Construction.validIncarnation(c.incarnation) then return end
 local after={berries=p.inventory.berries or 0,wood=p.inventory.wood or 0,food=p.inventory.food or 0}
 for k,n in pairs(before) do if not Survival.stockQuantity(n) or not Survival.stockQuantity(after[k]) then return end end
 if before.berries-after.berries~=1 or before.wood-after.wood~=1 or after.food-before.food~=1 then return end
 if math.abs((energy-p.needs.energy)-(kitchen and .015 or .025))>1e-8 then return end
 p:sparkEvent(simTick,"physicalCookingObserved",{component=c.id,incarnation=c.incarnation,kitchen=kitchen,before=before,after=after,energyBefore=energy,energyAfter=p.needs.energy,bodyEpoch=p.bodyEpoch or 0,controlEpoch=p.controlEpoch or 0})
 Survival.count("physicalCookingObserved")
end
function Survival.cookMeal''')
s=replace(s,' local ok,msg=Survival.craftStack(p,"food",{berries=1,wood=1})\n if not ok then return false,msg end\n p.needs.energy=math.max(0,p.needs.energy-(kitchen and .015 or .025))',''' local before={berries=p.inventory.berries or 0,wood=p.inventory.wood or 0,food=p.inventory.food or 0};local energy=p.needs.energy
 local ok,msg=Survival.craftStack(p,"food",{berries=1,wood=1})
 if not ok then return false,msg end
 p.needs.energy=math.max(0,p.needs.energy-(kitchen and .015 or .025))
 if not pcall(Survival.recordCookingMeasurement,p,c,kitchen,before,energy) then Survival.count("physicalMeasurementErrors") end''')
W.write_text(s)
s=B.read_text().replace('or r.kind=="physicalChestTransferObserved" then','or r.kind=="physicalChestTransferObserved" or r.kind=="physicalCookingObserved" then').replace("or r.kind=='physicalChestTransferObserved') then","or r.kind=='physicalChestTransferObserved' or r.kind=='physicalCookingObserved') then");B.write_text(s)
s=S.read_text().replace("or kind=='physicalChestTransferObserved') then","or kind=='physicalChestTransferObserved' or kind=='physicalCookingObserved') then");S.write_text(s)
# Keep copies used by prior tooling aligned with the embedded source.
for dst,src in [('host_candidate/HeelKawnWorld.luau',W),('host_candidate/CreatorBoard.luau',B),('CreatorBoard.luau',B)]: (P/dst).write_bytes(src.read_bytes())
s=(P/'launch_heelkawn.py').read_text().replace('HeelKawn_258K_Measured_Storage','HeelKawn_259_Comparable_Experience').replace('HeelKawn_258K_HTTPS_PRIVATE','HeelKawn_259_HTTPS_PRIVATE');(P/'launch_heelkawn.py').write_text(s)
