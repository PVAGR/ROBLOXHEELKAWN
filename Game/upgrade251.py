from pathlib import Path
P=Path(__file__).parent
R=P/'Complete_Embedded_Source'; cp=R/'ServerStorage/HeelKawn/Construction.luau';wp=R/'ServerScriptService/HeelKawnWorld.luau'
c=cp.read_text();w=wp.read_text()
def rep(s,a,b,n=1):
 assert s.count(a)==n,(a[:100],s.count(a));return s.replace(a,b)
c=rep(c,'local componentCount,revision=0,0','''local componentCount,revision=0,0
-- HK251 Studio-only bounded change journal. Diagnostic, never route authority.
Construction.revisionEvidenceEnabled=false
Construction.revisionEvidence={}
function Construction.recordRevisionEvidence(kind,serial,operation,record,box)
 if not Construction.revisionEvidenceEnabled then return end
 local lane=Construction.revisionEvidence[kind]
 if not lane then lane={};Construction.revisionEvidence[kind]=lane end
 lane[serial%128]={serial=serial,operation=operation,id=record and record.id,incarnation=record and record.incarnation,componentType=record and record.type,box=box}
end
function Construction.revisionEvidenceBetween(kind,old,new)
 local rows={};local lane=Construction.revisionEvidence[kind] or {};local missing=0
 if new<old then return rows,1 end
 local first=math.max(old+1,new-127);missing=first-old-1
 for serial=first,new do local row=lane[serial%128];if row and row.serial==serial then rows[#rows+1]=row else missing=missing+1 end end
 return rows,missing
end
function Construction.observeStandingFootprint(memo,minX,maxX,minZ,maxZ)
 if not memo or not memo.diagnosticJob then return end
 local job=memo.diagnosticJob;local b=job.sampledBounds
 if not b then job.sampledBounds={minX=minX,maxX=maxX,minZ=minZ,maxZ=maxZ};return end
 b.minX=math.min(b.minX,minX);b.maxX=math.max(b.maxX,maxX);b.minZ=math.min(b.minZ,minZ);b.maxZ=math.max(b.maxZ,maxZ)
end''')
c=rep(c,'recordCells[id]=nil; componentCount-=1; revision+=1','''recordCells[id]=nil; componentCount-=1; revision+=1
 if Construction.revisionEvidenceEnabled then Construction.recordRevisionEvidence("construction",revision,"remove",rec,rec and aabb(rec)) end''')
c=rep(c,'componentCount+=1; revision+=1','''componentCount+=1; revision+=1
 if Construction.revisionEvidenceEnabled then Construction.recordRevisionEvidence("construction",revision,"add",rec,aabb(rec)) end''')
c=rep(c,'local key,cache\n if memo then\n  -- localRecords','''local key,cache
 if memo and memo.diagnosticJob then
  Construction.observeStandingFootprint(memo,math.floor((query.minX-12)/CELL)*CELL,(math.floor((query.maxX+12)/CELL)+1)*CELL,math.floor((query.minZ-12)/CELL)*CELL,(math.floor((query.maxZ+12)/CELL)+1)*CELL)
 end
 if memo then
  -- localRecords''')
c=rep(c,'local function standSurface(x,z,foot,highest,memo)\n local key,cache','''local function standSurface(x,z,foot,highest,memo)
 if memo and memo.diagnosticJob then Construction.observeStandingFootprint(memo,x-4,x+4,z-4,z+4) end
 local key,cache''')
c=rep(c,'local job={used=0,total=0,done=false}\n local memo={boxes={},surfaces={}}','''local job={used=0,total=0,done=false}
 local memo={boxes={},surfaces={},diagnosticJob=Construction.revisionEvidenceEnabled and job or nil}''')
c=rep(c,'record.doorEvidenceSerial=Construction.doorMotionSerial','''record.doorEvidenceSerial=Construction.doorMotionSerial
  if Construction.revisionEvidenceEnabled then Construction.recordRevisionEvidence("doors",record.doorEvidenceSerial,"door_state",record,aabb(record)) end''')
c=rep(c,'record.colliderEvidenceSerial=Construction.colliderMotionSerial','''record.colliderEvidenceSerial=Construction.colliderMotionSerial
  if Construction.revisionEvidenceEnabled then Construction.recordRevisionEvidence("collider",record.colliderEvidenceSerial,"solid_state",record,aabb(record)) end''')
c=rep(c,'if not wasComplete and record.progress>=1 then revision+=1;','''if not wasComplete and record.progress>=1 then revision+=1; if Construction.revisionEvidenceEnabled then Construction.recordRevisionEvidence("construction",revision,"complete",record,aabb(record)) end;''')
c=rep(c,'revision=math.max(revision,previous.revision+1)','''revision=math.max(revision,previous.revision+1)
 -- Imports can reuse revision numbers after rollback; discard ambiguous journal history.
 Construction.revisionEvidence={}''')
c=rep(c,'componentCount,revision,nextId,visualFolder=previous.count,previous.revision,previous.nextId,previous.folder','''componentCount,revision,nextId,visualFolder=previous.count,previous.revision,previous.nextId,previous.folder
  Construction.revisionEvidence={}''')
c=rep(c,'componentCount=0; revision+=1','''componentCount=0; revision+=1
 Construction.revisionEvidence={}''')
w=rep(w,'version = "HK250-evidence-integration"','version = "HK251-executor-evidence"')
w=rep(w,'HKDiag.wildlifeState = require','''HKDiag.routeEvidenceEnabled=HKDiag.enabled and Workspace:GetAttribute("HeelKawnRouteEvidenceDisabled")~=true
Construction.revisionEvidenceEnabled=HKDiag.routeEvidenceEnabled
HKDiag.wildlifeState = require''')
# preserve revision increments; journal approximate trench bounds, voxel exact bounds
old='if LandWorks then LandWorks.terrainRevision=(LandWorks.terrainRevision or 0)+1 end'
assert w.count(old)==3
for operation,pad in [('trench_carve','S/2'),('trench_fill','S/2'),('trench_banks','S/2+band')]:
 w=w.replace(old,'''if LandWorks then LandWorks.terrainRevision=(LandWorks.terrainRevision or 0)+1; if HKDiag.routeEvidenceEnabled then Construction.recordRevisionEvidence("terrain",LandWorks.terrainRevision,"'''+operation+'''",nil,{minX=cell.x-('''+pad+'''),maxX=cell.x+('''+pad+'''),minZ=cell.z-('''+pad+'''),maxZ=cell.z+('''+pad+''')}) end end''',1)
w=rep(w,' LandWorks.terrainRevision=(LandWorks.terrainRevision or 0)+1\nend',''' LandWorks.terrainRevision=(LandWorks.terrainRevision or 0)+1
 if HKDiag.routeEvidenceEnabled then Construction.recordRevisionEvidence("terrain",LandWorks.terrainRevision,"voxel_write",nil,{minX=x*4,maxX=x*4+4,minZ=z*4,maxZ=z*4+4,minY=y*4,maxY=y*4+4}) end
end''')
w=rep(w,'function Survival.standingRemove(r,why)','''-- HK251: cancellation accounting uses sampled query bounds, NOT a proof of local independence.
function Survival.standingEvidence(r,why)
 if not HKDiag.routeEvidenceEnabled then return end
 local s=Survival.standingWork
 local e=s.evidence or {admitted=0,consumed=0,cancelled=0,byReason={},byLane={},geometry={intersects=0,outsideSample=0,unknown=0},recent={},omitted=0};s.evidence=e
 if why=="admitted" then e.admitted=e.admitted+1;return end
 if why=="consumed" then e.consumed=e.consumed+1;return end
 e.cancelled=e.cancelled+1;e.byReason[why]=(e.byReason[why] or 0)+1;e.byLane[r.lane]=(e.byLane[r.lane] or 0)+1
 local old={construction=r.rev,terrain=r.terrain,doors=r.doors,collider=r.collider}
 local rev,terrain,doors,collider=Survival.standingDependencies();local new={construction=rev,terrain=terrain,doors=doors,collider=collider}
 local bounds=r.job and r.job.sampledBounds or r.sampledBounds
 local row={tick=simTick,actor=r.actor.identityKey or r.actor.name,body=r.bodyEpoch,control=r.controlEpoch,lane=r.lane,caller=r.caller,task=r.task and r.task.type,age=simTick-r.created,work=r.job and r.job.total or r.workUnits,done=r.done==true,reason=why,old=old,new=new,radius=r.radius,origin={x=r.a.X,y=r.a.Y,z=r.a.Z},target={x=r.b.X,y=r.b.Y,z=r.b.Z},sampledBounds=bounds,changes={},missing=0,omittedChanges=0}
 if why=="geometry_changed" then
  local hit=false;local unknown=not bounds
  for _,k in ipairs({"construction","terrain","doors","collider"}) do
   local changes,missing=Construction.revisionEvidenceBetween(k,old[k],new[k]);row.missing=row.missing+missing
   for _,change in ipairs(changes) do
    local b=change.box;if not b then unknown=true elseif bounds and b.maxX>=bounds.minX and b.minX<=bounds.maxX and b.maxZ>=bounds.minZ and b.minZ<=bounds.maxZ then hit=true end
    if #row.changes<12 then row.changes[#row.changes+1]={kind=k,serial=change.serial,operation=change.operation,id=change.id,incarnation=change.incarnation,componentType=change.componentType,box=b} else row.omittedChanges=row.omittedChanges+1 end
   end
  end
  row.classification=hit and "intersects" or ((unknown or row.missing>0) and "unknown" or "outsideSample")
  e.geometry[row.classification]=e.geometry[row.classification]+1
 end
 if #e.recent>=64 then table.remove(e.recent,1);e.omitted=e.omitted+1 end;e.recent[#e.recent+1]=row
end
function Survival.standingRemove(r,why)''')
w=rep(w,'local s=Survival.standingWork\n for i=#s.rows,1,-1 do if s.rows[i]==r','''local s=Survival.standingWork
 Survival.standingEvidence(r,why or "consumed")
 for i=#s.rows,1,-1 do if s.rows[i]==r''')
w=rep(w,'if done then r.done=true; r.path=path; r.why=reason; r.job=nil;','''if done then r.done=true; r.path=path; r.why=reason; r.sampledBounds=r.job.sampledBounds;r.workUnits=r.job.total;r.job=nil;''')
w=rep(w,'s.rows[#s.rows+1]=row; s.queue[#s.queue+1]=row;','''s.rows[#s.rows+1]=row; s.queue[#s.queue+1]=row; Survival.standingEvidence(row,"admitted");''')
# cumulative motion samples, distinguish actual command from blocker-only heuristic; no modification to existing recovery.
w=rep(w,' m.tick=simTick\n if waiting then m.routeWaitTicks',''' if HKDiag.routeEvidenceEnabled then
  local e=HKDiag.motionEvidence251 or {samples=0,commanded=0,commandedWithoutSampledDisplacement=0,computationWait=0,retryWait=0,blockerWithoutCommand=0,other=0};HKDiag.motionEvidence251=e
  e.samples=e.samples+1
  if p.navigationState=="budget_wait" then e.computationWait=e.computationWait+1
  elseif p.navigationState=="retry_wait" then e.retryWait=e.retryWait+1
  elseif p.moveTarget~=nil then e.commanded=e.commanded+1;if not travelled then e.commandedWithoutSampledDisplacement=e.commandedWithoutSampledDisplacement+1 end
  elseif p.navigation and p.navigation.blocker~=nil then e.blockerWithoutCommand=e.blockerWithoutCommand+1
  else e.other=e.other+1 end
 end
 m.tick=simTick
 if waiting then m.routeWaitTicks''')
# detailed export independent from existing 250 export; no 85 KB truncation on usual report; small aggregate
w=rep(w,'function HKDiag.settlementReport()','''function HKDiag.routeEvidence251(includeRows)
 local s=Survival.standingWork;local e=s.evidence
 local out={schema="heelkawn.route.evidence/1",build=HKDiag.version,tick=simTick,seed=WorldGeo.getSeed(),enabled=HKDiag.routeEvidenceEnabled,active=#s.rows,queued=#s.queue,stats=table.clone(s.stats),motion=HKDiag.motionEvidence251,note="Sampled bounds are not a dependency proof. All original cancellation and collision rules remain active. Commanded samples describe existing moveTarget, not actual physics authority."}
 if e then out.admitted=e.admitted;out.consumed=e.consumed;out.cancelled=e.cancelled;out.byReason=e.byReason;out.byLane=e.byLane;out.geometry=e.geometry;out.omitted=e.omitted;out.retained=#e.recent;if includeRows then out.recent=e.recent end end
 return out
end
if HKDiag.enabled then
 pcall(function() local export=Instance.new("BindableFunction");export.Name="HeelKawnRouteEvidence251";export.OnInvoke=HKDiag.routeEvidence251;export.Parent=ServerStorage end)
end
function HKDiag.settlementReport()''')
w=rep(w,'if ok then report.integration={schema=e.schema,shadow=e.shadow,','''if ok then report.integration={routeEvidence=HKDiag.routeEvidence251(false),schema=e.schema,shadow=e.shadow,''')
# Observe actual final construction status per executor visit; no inferred success.
w=rep(w,'\tHKDiag.construct(person, status, detail)',''' if HKDiag.routeEvidenceEnabled and person.task and person.task.type=="construct" then
  person.task.evidencePhase251=status;person.task.evidenceDetail251=detail
 end
 HKDiag.construct(person, status, detail)''')
w=rep(w,'  executeTask(p)\n end\n if old and old.careProvision','''  if HKDiag.routeEvidenceEnabled and old and old.type=="construct" then old.evidencePhase251=nil;old.evidenceDetail251=nil end
  executeTask(p)
  if HKDiag.routeEvidenceEnabled and old and old.type=="construct" then
   local e=HKDiag.constructionEvidence251 or {samples=0,byPhase={},taskCleared=0};HKDiag.constructionEvidence251=e
   local phase=old.evidencePhase251 or "no_status_observed"
   e.samples=e.samples+1;e.byPhase[phase]=(e.byPhase[phase] or 0)+1
   if p.task~=old then e.taskCleared=e.taskCleared+1 end
  end
 end
 if old and old.careProvision''')
w=rep(w,'motion=HKDiag.motionEvidence251,note=','motion=HKDiag.motionEvidence251,constructionPhases=HKDiag.constructionEvidence251,note=')
cp.write_text(c);wp.write_text(w)
