from pathlib import Path
P=Path(__file__).parent; R=P/'Complete_Embedded_Source'; world=R/'ServerScriptService/HeelKawnWorld.luau'; person=R/'ServerStorage/HeelKawn/Person.luau'; board=R/'ServerStorage/HeelKawn/CreatorBoard.luau'
def replace(s,a,b):
 assert s.count(a)==1,(a,s.count(a));return s.replace(a,b)
s=world.read_text();s=replace(s,'version = "HK257J-host-provenance"','version = "HK258-measured-use"')
# Actual tool extraction sample after committed stock and carried changes; no assumed link to production.
s=replace(s,'function Survival.commitNodeMine(p,node,tool,cost,mult)', '''function Survival.recordMiningMeasurement(p,node,tool,amount,before,stock,energy,durability)
 if not tool or type(tool.id)~="string" or not p.model or not p.alive or type(p.identityKey)~="string" then return end
 if (p.inventory.stone or 0)-before~=amount or stock-node.Stone.Value~=amount or durability-tool.durability~=1 or amount<=0 then return end
 local prior=p.lastMiningMeasurement
 if prior and prior.artifact==tool.id and prior.body==p.model and prior.bodyEpoch==(p.bodyEpoch or 0) and prior.control==(p.controlEpoch or 0) and simTick-prior.tick<25 then return end
 p.lastMiningMeasurement={artifact=tool.id,body=p.model,bodyEpoch=p.bodyEpoch or 0,control=p.controlEpoch or 0,tick=simTick}
 p:sparkEvent(simTick,"physicalMiningObserved",{artifact=tool.id,toolType=tool.type,source=node.Name,amount=amount,carriedBefore=before,carriedAfter=p.inventory.stone,stockBefore=stock,stockAfter=node.Stone.Value,energyBefore=energy,energyAfter=p.needs.energy,durabilityBefore=durability,durabilityAfter=tool.durability,bodyEpoch=p.bodyEpoch or 0,controlEpoch=p.controlEpoch or 0})
 Survival.count("physicalMiningObserved")
end
function Survival.commitNodeMine(p,node,tool,cost,mult)''')
s=replace(s,' Survival.workbenchPurposeMine(p,tool,node,amount,energy,durability,capacity,stock,mult)',' if tool and not pcall(Survival.recordMiningMeasurement,p,node,tool,amount,before,stock,energy,durability) then Survival.count("physicalMeasurementErrors") end\n Survival.workbenchPurposeMine(p,tool,node,amount,energy,durability,capacity,stock,mult)')
s=replace(s,'function Survival.bedPurposeResult(p,session,completed,reason)', '''function Survival.bedMeasurementScope(p,session)
 return p.alive and session.body==p.model and session.bodyEpoch==(p.bodyEpoch or 0) and session.controlEpoch==(p.controlEpoch or 0) and session.actor==p.identityKey
end
function Survival.recordBedMeasurement(p,session,completed,reason)
 if session.measurementRecorded then return end
 session.measurementRecorded=true
 if not Survival.bedMeasurementScope(p,session) then Survival.count("bedMeasurementScopeInvalidated"); return end
 p:sparkEvent(simTick,"physicalBedRestObserved",{component=session.id,incarnation=session.incarnation,began=session.began,steps=session.steps or 0,energyBefore=session.energyBefore,energyAfter=p.needs.energy,recovered=session.recovered or 0,completed=completed,reason=reason,bodyEpoch=session.bodyEpoch,controlEpoch=session.controlEpoch,projectId=session.projectId})
 Survival.count(completed and "physicalBedRestCompleted" or "physicalBedRestInterrupted")
end
function Survival.bedPurposeResult(p,session,completed,reason)''')
s=replace(s,' Survival.bedPurposeResult(p,session,false,reason or "Rest interrupted before recovery completed")',' if not pcall(Survival.recordBedMeasurement,p,session,false,reason or "Rest interrupted before recovery completed") then Survival.count("physicalMeasurementErrors") end\n if Survival.bedMeasurementScope(p,session) then Survival.bedPurposeResult(p,session,false,reason or "Rest interrupted before recovery completed") end')
s=replace(s,'old.incarnation~=c.incarnation or old.body~=person.model','old.incarnation~=c.incarnation or not Survival.bedMeasurementScope(person,old)')
s=replace(s,'body=person.model,claimKey=claimKey,began=simTick,lastTick=simTick-1,energyBefore=person.needs.energy,recovered=0,projectId=projectId','body=person.model,actor=person.identityKey,bodyEpoch=person.bodyEpoch or 0,controlEpoch=person.controlEpoch or 0,claimKey=claimKey,began=simTick,lastTick=simTick-1,steps=0,energyBefore=person.needs.energy,recovered=0,projectId=projectId')
s=replace(s,'session.incarnation~=c.incarnation or session.body~=person.model or session.claimKey','session.incarnation~=c.incarnation or not Survival.bedMeasurementScope(person,session) or session.claimKey')
s=replace(s,' session.lastTick=simTick\n local amount=math.min(0.125',' session.lastTick=simTick; session.steps=(session.steps or 0)+1\n local amount=math.min(0.125')
s=replace(s,'  Survival.bedPurposeResult(person,session,true,"Completed rest session; energy measured");','  if not pcall(Survival.recordBedMeasurement,person,session,true,"Completed rest session; energy measured") then Survival.count("physicalMeasurementErrors") end; Survival.bedPurposeResult(person,session,true,"Completed rest session; energy measured");')
world.write_text(s)
s=person.read_text();s=replace(s,"or kind=='purposeFulfilled')", "or kind=='purposeFulfilled' or kind=='physicalBedRestObserved' or kind=='physicalMiningObserved')");person.write_text(s)
s=board.read_text();s=replace(s,'local function eligible(p)', '''-- Typed evidence needs intact scalar fields and dense artifact arrays. Do not
-- truncate a measurement to an arbitrary subset of twelve hash keys.
local function evidenceData(r)
 if r.kind=="physicalBenchOutputObserved" or r.kind=="physicalBedRestObserved" or r.kind=="physicalMiningObserved" then
  if type(r.data)~="table" then return nil end
  local out={}; local n=0
  for k,v in pairs(r.data) do
   n=n+1; if n>24 or type(k)~="string" or #k>64 then return nil end
   if k=="artifactsBefore" or k=="artifactsAfter" then
    if type(v)~="table" or #v>32 then return nil end
    local a={};local count=0
    for i,id in pairs(v) do
     if type(i)~="number" or i%1~=0 or i<1 or i>#v or not text(id,160) then return nil end
     a[i]=id;count=count+1
    end
    if count~=#v then return nil end;out[k]=a
   elseif type(v)=="table" then out[k]=clean(v,1)
   else out[k]=scalar(v) end
  end
  return out
 end
 return clean(r.data,2)
end
local function eligible(p)''');s=replace(s,"or r.kind=='physicalBenchOutputObserved') then older", "or r.kind=='physicalBenchOutputObserved' or r.kind=='physicalBedRestObserved' or r.kind=='physicalMiningObserved') then older");assert s.count('data=clean(r.data,2)')==2;s=s.replace('data=clean(r.data,2)','data=evidenceData(r)');board.write_text(s)
# Synchronize existing mirrors, no changes to other historical source copies.
for f,src in [('CreatorBoard.luau',board),('host_candidate/CreatorBoard.luau',board),('host_candidate/HeelKawnWorld.luau',world)]:
 if (P/f).exists():(P/f).write_bytes(src.read_bytes())
