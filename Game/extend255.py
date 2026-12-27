from pathlib import Path
P=Path(__file__).parent
W=P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau'; B=P/'Complete_Embedded_Source/ServerStorage/HeelKawn/CreatorBoard.luau'
w=W.read_text();b=B.read_text()
def rep(s,a,z,n=1):
 assert s.count(a)==n,(a[:120],s.count(a));return s.replace(a,z)
w=rep(w,'if rec and rec.incarnation==g.componentIncarnation and rec.type==g.kind then return {} end','if rec and rec.incarnation==g.componentIncarnation and rec.type==g.kind and Construction.personalPlacement(p,rec) then return {} end')
w=rep(w,'local paid,after={},{}\n for k,n in pairs(cost) do','local paid,after,prior={},{},{}\n for k,n in pairs(cost) do')
w=rep(w,'if n>0 then paid[k]=n;after[k]=new end','if n>0 then paid[k]=n;prior[k]=old;after[k]=new end')
w=rep(w,'kind=rec.type,paid=paid,before=before,after=after,projectId=project','kind=rec.type,paid=paid,before=prior,after=after,projectId=project')
# Access source: both actual ray-and-support success branches. Once per approach incarnation.
access='''function Survival.recordPhysicalAccess(p,t,c,a)
 if a.physicalAccessObserved or not Construction.validIncarnation(c.incarnation) or a.id~=c.id or a.incarnation~=c.incarnation then return end
 a.physicalAccessObserved=true
 p:sparkEvent(simTick,"physicalAccessObserved",{component=c.id,incarnation=c.incarnation,kind=c.type,geometryRevision=Construction.geometryRevision(),activity=t.type,proposal=t.genesisProposal and t.genesisProposal.id or nil})
 Survival.count("physicalAccessObserved")
end
'''
w=rep(w,'function Survival.approachFacility(p,t,c)',access+'function Survival.approachFacility(p,t,c)')
w=rep(w,'Survival.count("facilityArrivals"); return true','Survival.count("facilityArrivals"); pcall(Survival.recordPhysicalAccess,p,t,c,a); return true',2)
# Workbench output: capture exact materials and new carried artifact at the successful experiment commit.
start=w.index('function Survival.experiment(person,ingredients,componentId)');end=w.index('\nend\n',start)+5
f=w[start:end]
f=rep(f,' local stationId\n',' local stationId,stationIncarnation\n')
f=rep(f,'  stationId=bench.id\n','  stationId=bench.id; stationIncarnation=bench.incarnation\n')
f=rep(f,'  for _,item in ipairs({"wood","stone","fiber"}) do inv[item]=(inv[item] or 0)-ingredients[item] end','  local paidBefore={}; for _,item in ipairs({"wood","stone","fiber"}) do paidBefore[item]=inv[item] or 0; inv[item]=paidBefore[item]-ingredients[item] end')
f=rep(f,'  table.insert(inv.tools,tool)\n  if stationId then Survival.workbenchPurposeCraft(person,tool,stationId) end','  table.insert(inv.tools,tool)\n  if stationId then pcall(Survival.recordPhysicalBenchOutput,person,stationId,stationIncarnation,tool,ingredients,paidBefore); Survival.workbenchPurposeCraft(person,tool,stationId) end')
w=w[:start]+f+w[end:]
bench='''function Survival.recordPhysicalBenchOutput(p,id,incarnation,tool,cost,before)
 local c=Construction.getComponent(id)
 if not c or c.type~="workbench" or c.progress<1 or c.incarnation~=incarnation or not Construction.validIncarnation(incarnation) or not tool or type(tool.id)~="string" or tool.lastWorkshop~=id then return false end
 local found=0;for _,v in ipairs(p.inventory.tools or {}) do if v.id==tool.id then if v~=tool then return false end;found=found+1 end end
 if found~=1 then return false end
 local paid,prior,after={},{},{}
 for k,n in pairs(cost) do
  local a,b=before[k],p.inventory[k] or 0
  if not Survival.stockQuantity(a) or not Survival.stockQuantity(b) or not Survival.stockQuantity(n) or a-b~=n then return false end
  if n>0 then paid[k]=n;prior[k]=a;after[k]=b end
 end
 if not next(paid) then return false end
 local t=p.task
 p:sparkEvent(simTick,"physicalBenchOutputObserved",{component=id,incarnation=incarnation,kind="workbench",artifact=tool.id,toolType=tool.type,paid=paid,before=prior,after=after,proposal=t and t.genesisProposal and t.genesisProposal.id or nil})
 Survival.count("physicalBenchOutputObserved")
 return true
end
'''
w=rep(w,'function Survival.placementObservation(actor,rec,cost,before)',bench+'function Survival.placementObservation(actor,rec,cost,before)')
b=rep(b,"r.kind=='physicalGeometryObserved') then","r.kind=='physicalGeometryObserved' or r.kind=='physicalAccessObserved' or r.kind=='physicalBenchOutputObserved') then")
W.write_text(w); B.write_text(b);(P/'host_candidate/HeelKawnWorld.luau').write_text(w);(P/'host_candidate/CreatorBoard.luau').write_text(b);(P/'CreatorBoard.luau').write_text(b)
m=P/'model_bridge.py';s=m.read_text();s=rep(s,'Match component and incarnation. Do not buy already-paid work again.','physicalAccessObserved records a supported, ray-confirmed approach at that tick, not lasting accessibility. physicalBenchOutputObserved records a newly carried tool with paid inputs, not later productivity. Match component and incarnation. Do not buy already-paid work again.');m.write_text(s)
# Preserve inherited fixtures while adapting their expected release label and loading the new real dependency.
t=P/'test254.py';s=t.read_text();s=rep(s,"'version = \"HK254-project-continuity\"'","'version = \"HK255-measured-development\"'");t.write_text(s)
t=P/'test253.py';s=t.read_text();s=rep(s,'run(PRE+MERGE+payload+transfer+','run(PRE+MERGE+payload+part(\'function Survival.unpaidFurnitureCost\',\'function Survival.deliveryReserve\')+transfer+');t.write_text(s)
