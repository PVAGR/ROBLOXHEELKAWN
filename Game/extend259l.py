from pathlib import Path
P=Path(__file__).resolve().parent;R=P/'Complete_Embedded_Source';W=R/'ServerScriptService/HeelKawnWorld.luau';B=R/'ServerStorage/HeelKawn/CreatorBoard.luau';S=R/'ServerStorage/HeelKawn/Person.luau'
s=W.read_text().replace('version = "HK259-comparable-experience"','version = "HK259L-personal-experience"');old=' p:ensureArtifact(t,base); t.durability=math.max(0,t.durability-1); t.uses+=1; t.lastUse=simTick'
assert s.count(old)==1
s=s.replace(old,''' p:ensureArtifact(t,base)
 local before
 if t.durability==1 then
  local measured,snapshot=pcall(Survival.captureExhaustion,p,t)
  if measured then before=snapshot else Survival.count("physicalMeasurementErrors") end
 end
 t.durability=math.max(0,t.durability-1); t.uses+=1; t.lastUse=simTick
 if before and not pcall(Survival.recordExhaustion,p,t,before) then Survival.count("physicalMeasurementErrors") end''')
old='function Survival.captureRepairMeasurement(p,t,bench,cost)';assert s.count(old)==1
s=s.replace(old,'''-- Exhaustion is a zero-durability transition, not disappearance or destruction.
function Survival.captureExhaustion(p,t)
 local b=Survival.experienceScope(p);if not b or type(t.id)~="string" or t.id=="" or t.durability~=1 then return nil end
 local n=0;for _,v in ipairs(p.inventory.tools or {}) do if v.id==t.id then if v~=t then return nil end;n+=1 end end
 if n~=1 then return nil end;b.artifact=t.id;b.toolType=t.type;b.uses=t.uses;b.max=t.maxDurability;return b
end
function Survival.recordExhaustion(p,t,b)
 if not Survival.experienceScopeMatches(p,b) or t.id~=b.artifact or t.type~=b.toolType or t.durability~=0 or t.maxDurability~=b.max or t.uses~=b.uses+1 then return end
 local n=0;for _,v in ipairs(p.inventory.tools or {}) do if v.id==t.id then if v~=t then return end;n+=1 end end
 if n~=1 then return end
 Survival.experienceEmit(p,"physicalToolExhaustedObserved",{artifact=t.id,toolType=t.type,durabilityBefore=1,durabilityAfter=0,maxDurability=b.max,usesBefore=b.uses,usesAfter=t.uses,bodyEpoch=b.bodyEpoch,controlEpoch=b.controlEpoch})
end
function Survival.captureRepairMeasurement(p,t,bench,cost)''');W.write_text(s)
for path in (B,S):
 s=path.read_text().replace("or r.kind=='physicalEatingObserved')", "or r.kind=='physicalEatingObserved' or r.kind=='physicalToolExhaustedObserved')").replace("or kind=='physicalEatingObserved')", "or kind=='physicalEatingObserved' or kind=='physicalToolExhaustedObserved')").replace('or r.kind=="physicalEatingObserved" then','or r.kind=="physicalEatingObserved" or r.kind=="physicalToolExhaustedObserved" then')
 if path==B:
  old='tools[#tools+1]={type=text(tool.type,80),durability=number(tool.durability),maxDurability=number(tool.maxDurability)}';assert s.count(old)==1
  s=s.replace(old,'tools[#tools+1]={artifact=text(tool.id,160),type=text(tool.type,80),durability=number(tool.durability),maxDurability=number(tool.maxDurability)}')
 path.write_text(s)
for dst,src in [('host_candidate/HeelKawnWorld.luau',W),('host_candidate/CreatorBoard.luau',B),('CreatorBoard.luau',B)]: (P/dst).write_bytes(src.read_bytes())
