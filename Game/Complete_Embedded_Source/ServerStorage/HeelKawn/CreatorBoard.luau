-- Private Creator correspondence. Authored resident turns and verified model turns have separate origins.
local B={}
local LIMIT=128
local PROPOSAL_LIMIT=256
-- Fixed issue families are a presentation index, never a verdict about model accuracy.
local TOPICS={navigation=true,terrain=true,construction=true,materials=true,storage=true,food=true,shelter=true,forestry=true,gathering=true,coordination=true,tools=true,learning=true,economy=true,other=true}
local function progress(r)
 if r.evidence and r.evidence.meeting then return true end
 local t=(r.text or ""):lower()
 return r.adviceTopic~="observation" and t:find("evidence",1,true) and t:find("proposal",1,true) and t:find("test",1,true)
end
local function topicOf(r)
 if r.evidence and r.evidence.meeting then return 'meeting' end
 if not progress(r) then return nil end
 return TOPICS[r.adviceTopic] and r.adviceTopic or 'unclassified'
end
local function validVillage(v) return type(v)=='string' and #v>0 and #v<=160 end
local function text(v,n)
 if type(v)~='string' then return nil end
 if #v>n then return nil end
 if utf8.len(v)==nil then return nil end
 return v
end
local function number(v)
 return type(v)=='number' and v==v and math.abs(v)<1e12 and v or nil
end
local function scalar(v)
 if type(v)=='boolean' then return v end
 return number(v) or text(v,240)
end
-- Limit and detach personal observations; never read settlement-global knowledge.
local function clean(v,depth)
 if type(v)~='table' then return scalar(v) end
 if depth<=0 then return nil end
 local out,n={},0
 for k,x in pairs(v) do
  if type(k)=='string' and #k<=64 then
   local value=clean(x,depth-1)
   if value~=nil then out[k]=value;n=n+1;if n>=12 then break end end
  end
 end
 return out
end
-- Typed evidence needs intact scalar fields and dense artifact arrays. Do not
-- truncate a measurement to an arbitrary subset of twelve hash keys.
local function evidenceData(r)
 if r.kind=="quarryObservation" or r.kind=="physicalBenchOutputObserved" or r.kind=="physicalBedRestObserved" or r.kind=="physicalMiningObserved" or r.kind=="physicalChestTransferObserved" or r.kind=="physicalCookingObserved" or r.kind=="physicalPileToolObserved" or r.kind=="physicalPersonToolObserved" or r.kind=="physicalPersonStackObserved" or r.kind=="physicalRepairObserved" or r.kind=="physicalEatingObserved" or r.kind=="physicalToolExhaustedObserved" then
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
local function eligible(p)
 return p and p.alive==true and not p.isPlayer and type(p.identityKey)=='string' and #p.identityKey>0 and #p.identityKey<=160 and p.model~=nil
end
function B.new()
 return {mounts={},mountRefs={},rows={},proposals={},proposalNext=1,proposalEvicted=0,nextId=1,evicted=0,attempts=0,silence=0,errors=0,discarded=0,cursor=0,readyAt=0,personal=setmetatable({},{__mode='k'}),letterSignals=setmetatable({},{__mode='k'}),status='Awaiting local intelligence'}
end
local function perspective(p,brain)
 local family=p.familyLife or {}
 local out={partner=family.partner,parents={},children={},bonds={},profession=p.profession,adjustment=clean(brain.adjustment,1),intention=clean(brain.intention,1),recentWork={}}
 for i,key in ipairs(family.parents or {}) do if i<=2 then out.parents[i]=key end end
 for i,key in ipairs(family.children or {}) do if i<=4 then out.children[i]=key end end
 for i,e in ipairs(brain.workJournal or {}) do if i<=4 then out.recentWork[i]=clean(e,1) end end
 for k,r in pairs(p.relationships or {}) do
  if type(r)=="table" and type(r.identityKey)=="string" and r.identityKey==k then
   out.bonds[#out.bonds+1]={name=text(r.lastName,100),identity=k,trust=number(r.trust),bond=number(r.bond) or 0}
  end
 end
 table.sort(out.bonds,function(a,b) if a.bond==b.bond then return a.identity<b.identity end;return a.bond>b.bond end)
 while #out.bonds>3 do table.remove(out.bonds) end
 return out
end
function B.snapshot(p,tick,rows)
 if p.settlementId=="varkesh" and p.snapshot then return p.snapshot(p,tick) end
 local spark=p.spark or {};local brain=spark.genesis or {};local e={}
 -- Include up to two older measured transfers as well as the six latest events.
 -- This is still bounded personal memory, never a durable or fabricated receipt.
 local events=spark.events or {};local first=math.max(1,#events-5);local older={}
 local pairIndex
 for j=#events,first,-1 do
  local r=events[j];local d=type(r)=="table" and r.data
  if type(r)=="table" and r.kind=="physicalMiningObserved" and type(d)=="table" and (d.mode=="hand" or d.mode=="tool") and d.nodeIncarnation and r.hostRun and r.hostBranch then
   for i=first-1,1,-1 do
    local q=events[i];local a=type(q)=="table" and q.data
    if type(q)=="table" and q.kind=="physicalMiningObserved" and type(a)=="table" and ((d.mode=="hand" and a.mode=="tool") or (d.mode=="tool" and a.mode=="hand")) and a.nodeIncarnation==d.nodeIncarnation and a.multiplier==d.multiplier and a.pack==d.pack and a.bodyEpoch==d.bodyEpoch and a.controlEpoch==d.controlEpoch and q.hostRun==r.hostRun and q.hostBranch==r.hostBranch then pairIndex=i;break end
   end
   if pairIndex then break end
  end
 end
 if pairIndex then older[1]=pairIndex end
 for i=first-1,1,-1 do
  local r=events[i];if i~=pairIndex and type(r)=='table' and (r.kind=='projectMaterialReceipt' or r.kind=='physicalPaymentObserved' or r.kind=='physicalGeometryObserved' or r.kind=='physicalAccessObserved' or r.kind=='physicalBenchOutputObserved' or r.kind=='physicalBedRestObserved' or r.kind=='physicalMiningObserved' or r.kind=='physicalChestTransferObserved' or r.kind=='physicalCookingObserved' or r.kind=='physicalPileToolObserved' or r.kind=='physicalPersonToolObserved' or r.kind=='physicalPersonStackObserved' or r.kind=='physicalRepairObserved' or r.kind=='physicalEatingObserved' or r.kind=='physicalToolExhaustedObserved' or r.kind=='quarryObservation' or r.kind=='hearthWarmthObserved' or r.kind=='hearthFuelObserved' or r.kind=='hearthRestObserved') then older[#older+1]=i;if #older>=2 then break end end
 end
 -- Preserve the most recent observed construction/furniture deadline even
 -- after routine events have pushed it out of the latest six.
 local firstDeadlineInRecent=false
 for i=#events,first,-1 do if type(events[i])=='table' and events[i].kind=='buildDeadlineObserved' then firstDeadlineInRecent=true;break end end
 if not firstDeadlineInRecent then
  for i=first-1,1,-1 do if type(events[i])=='table' and events[i].kind=='buildDeadlineObserved' then older[#older+1]=i;break end end
 end
 table.sort(older,function(a,b)return a>b end)
 for i=#older,1,-1 do local r=events[older[i]];e[#e+1]={tick=number(r.tick),kind=text(r.kind,100),data=evidenceData(r),hostRun=text(r.hostRun,32),hostBranch=text(r.hostBranch,32)} end
 for i=first,#events do
  local r=events[i];if type(r)=='table' then e[#e+1]={tick=number(r.tick),kind=text(r.kind,100),data=evidenceData(r),hostRun=text(r.hostRun,32),hostBranch=text(r.hostBranch,32)} end
 end
 local known={};for _,r in pairs(spark.places or {}) do
  if type(r)=='table' and number(r.tick) then known[#known+1]={tick=r.tick,resource=text(r.resource,80),name=text(r.name,100),amount=number(r.amount),visits=number(r.visits),x=number(r.x),y=number(r.y),z=number(r.z)} end
 end
 table.sort(known,function(a,b)return a.tick>b.tick end);while #known>6 do table.remove(known) end
 local supply=B.supplyProvider and B.supplyProvider(p,tick) or nil
 local previous
 for i=#rows,1,-1 do if rows[i].authorId==p.identityKey then previous={tick=rows[i].observedTick};break end end
 local projects,keys={},{};for k,v in pairs(spark.projects or {}) do if type(k)=='string' and #k<=64 and type(v)=='table' then keys[#keys+1]=k end end
 table.sort(keys);for i=1,math.min(24,#keys) do local k=keys[i];local v=spark.projects[k];projects[k]={id=number(v.id),status=text(v.status,80),purpose=text(v.reason,240),detail=text(v.detail,240),blocker=type(v.blocker)=='table' and clean(v.blocker,1) or text(v.blocker,240),failures=number(v.failures),lastTick=number(v.lastTick),reconsideration=clean(v.reconsideration,1)} end
 local costs={}
 if B.costProvider then for kind in pairs(projects) do local cost=B.costProvider(kind);if type(cost)=='table' then costs[kind]=clean(cost,1) end end end
 local shelter=spark.projects and spark.projects.shelter
 local step=shelter and shelter.nextStep
 local pending=shelter and shelter.imagination and shelter.imagination.pendingStep
 if not step and type(pending)=='table' and type(pending.cost)=='table' and type(pending.kind)=='string' then
  step={kind='planned_unpaid',component=pending.kind,cost=pending.cost}
 end
 if projects.shelter and shelter.status~='completed' and shelter.status~='abandoned' and type(step)=='table' then
  projects.shelter.nextStep={kind=text(step.kind,80),component=text(step.component,80),cost=clean(step.cost,1)}
  if type(step.cost)=='table' and next(step.cost) then costs.shelter=clean(step.cost,1) end
 end
 -- Keep the prior failure separately, and do not treat stale nominal costs as a live paid step.
 if projects.shelter then
  local current=B.currentShelterProvider and B.currentShelterProvider(p,tick)
  if current then projects.shelter.currentConstruction=current;costs.shelter=table.clone(current.required) end
  if type(shelter.lastMaterialFailure)=='table' then projects.shelter.lastMaterialFailure=clean(shelter.lastMaterialFailure,1) end
 end
 local inventory={};local invKeys={};local used=0
 local exact=projects.shelter and projects.shelter.currentConstruction
 if exact and type(exact.carried)=='table' then
  for k,v in pairs(exact.carried) do if type(k)=='string' and #k<=64 and number(v) and v>=0 and v%1==0 then inventory[k]=v;used=used+1 end end
 end
 -- Include known recipe stack quantities even if absent from the sparse
 -- inventory. Unrecognized items and malformed values remain unknown, not zero.
 local required={}
 for _,cost in pairs(costs) do if type(cost)=='table' then for k,n in pairs(cost) do
  if type(k)=='string' and #k<=64 and number(n) and n>=0 and n%1==0 and B.stackItemProvider and B.stackItemProvider(k) then required[k]=true end
 end end end
 local recipeKeys={};for k in pairs(required) do recipeKeys[#recipeKeys+1]=k end;table.sort(recipeKeys)
 for _,k in ipairs(recipeKeys) do
  if used>=48 then break end
  if inventory[k]==nil then local v=(p.inventory or {})[k];if v==nil then v=0 end
   if number(v) and v>=0 and v%1==0 then inventory[k]=v;used=used+1 end
  end
 end
 for k,v in pairs(p.inventory or {}) do if type(k)=='string' and #k<=64 and not required[k] and scalar(v)~=nil and inventory[k]==nil then invKeys[#invKeys+1]=k end end
 table.sort(invKeys);for i=1,math.min(math.max(0,48-used),#invKeys) do local k=invKeys[i];inventory[k]=scalar(p.inventory[k]) end
 -- If the exact current cost is funded, the old generic shortage is history,
 -- not an active access failure. Do not rewrite the resident project here.
 local q=projects.shelter
 if exact and exact.funded==true and q and (q.detail=='Missing material' or q.detail=='Missing material for planned component') and (q.blocker==nil or type(q.blocker)=='table' and q.blocker.code=='missing_material' and q.blocker.detail==q.detail) then
  q.lastMaterialFailure={detail=q.detail,code='missing_material',tick=type(q.blocker)=='table' and q.blocker.tick or nil};q.detail=nil;q.blocker=nil
 end
 local blockers={};for k,v in pairs(spark.blockedCapabilities or {}) do if type(k)=='string' and type(v)=='table' and number(v.retryTick) and v.retryTick>tick then blockers[k]=clean(v,1) end end
 local tools={};for _,tool in ipairs((p.inventory or {}).tools or {}) do if #tools<12 and type(tool)=='table' then tools[#tools+1]={artifact=text(tool.id,160),type=text(tool.type,80),durability=number(tool.durability),maxDurability=number(tool.maxDurability)} end end
 local preparation=spark.terrainPreparation;local terrain=type(preparation)=='table' and {stage=text(preparation.stage,80),obstacle=text(preparation.obstacle,240),remainingCuts=number(preparation.remainingCuts),remainingFills=number(preparation.remainingFills),operations=number(preparation.operations),requiredMaterials=clean(preparation.requiredMaterials,1)} or nil
 local m=p.motionSample;local movement={state=text(p.navigationState,80),blocker=p.navigation and text(p.navigation.blocker,240),stationaryTicks=m and number(m.stationary),routeWaitTicks=m and number(m.routeWaitTicks),lastRecovery=clean(spark.lastStallRecovery,1)}
 if p.task then movement.taskAge=p.taskStart and number(tick-p.taskStart);movement.buildPhase=number(p.task.buildPhase);movement.buildPhaseAge=p.task.buildPhaseTick and number(tick-p.task.buildPhaseTick) end
 if m then movement.travelTicks=number(m.travelTicks);movement.stationaryTravelTicks=number(m.stalledTravelTicks) end
 -- Optional for old fixtures; actual capacity is measured by the inventory authority.
 if p.slotCapacity and p.slotsUsed and p.freeFor then
  movement.carrySlots=number(p:slotCapacity());movement.usedSlots=number(p:slotsUsed());movement.freeWood=number(p:freeFor('wood'));movement.freeStone=number(p:freeFor('stone'));movement.freeFiber=number(p:freeFor('fiber'))
 end
 return {perspective=perspective(p,brain),identity=p.identityKey,name=text(p:fullName(),160) or p.identityKey,tick=tick,needs=clean(p.needs,1),traits=clean(p.traits,1),skills=clean(p.skills,1),activity=p.task and text(p.task.type,80),ownInventory=inventory,storedInventory=B.storedProvider and B.storedProvider(p,true) or {},supplyMemory=supply,projectEvidence=B.projectEvidenceProvider and B.projectEvidenceProvider(p,tick) or nil,materialCosts=costs,knownPlaces=known,projects=projects,currentBlockers=clean(blockers,2),movement=movement,tools=tools,terrainPreparation=terrain,personalEvents=e,lastDecision=clean(brain.lastDecision,1),lastOutcome=clean(brain.lastOutcome,1),lastReview=clean(brain.lastReview,1),previousLetter=previous}
end
function B.letterSignal(p)
 -- A changed blocker or project state may justify a fresh opportunity; no preselected content.
 local spark=p.spark or {};local rows={}
 for k,v in pairs(spark.projects or {}) do if type(v)=='table' then rows[#rows+1]=tostring(k)..':'..tostring(v.status)..':'..tostring(v.detail or '') end end
 for k,v in pairs(spark.blockedCapabilities or {}) do if type(v)=='table' then rows[#rows+1]='block:'..tostring(k)..':'..tostring(v.reason) end end
 table.sort(rows);return table.concat(rows,'|')
end
function B.choose(s,people,now,available)
 if s.pending or now<s.readyAt or #people==0 then return nil end
 for i=1,#people do
  s.cursor=s.cursor%#people+1;local p=people[s.cursor]
  if not p.councilDuty and eligible(p) and (not available or available(p)) then
   local recent=s.letterSignals[p]
   if now>=(s.personal[p] or 0) or (recent and now-recent.at>=180 and recent.value~=B.letterSignal(p)) then return p end
  end
 end
 return nil
end
function B.begin(s,p,tick,now)
 if s.pending or not eligible(p) then return nil end
 local snapshot=B.snapshot(p,tick,s.rows)
 if B.council and p.settlementId~='varkesh' then snapshot.councilNotice=B.council.bulletin(p,tick) end
 if B.council and B.council.brief then snapshot.publicWorks=B.council.brief(p,tick,true) end
 local r={person=p,village=B.village(p),identity=p.identityKey,body=p.model,epoch=p.controlEpoch or 0,bodyEpoch=p.bodyEpoch or 0,snapshot=snapshot}
 s.pending=r;s.attempts=s.attempts+1;s.personal[p]=now+480;s.letterSignals[p]={at=now,value=B.letterSignal(p)};s.readyAt=now+(B.council and B.council.hall and 18 or B.council and 32 or 75);s.status='Local model preparing requested feedback'
 return r
end
function B.finish(s,r,result,now,enabled)
 if s.pending~=r then return false end
 s.pending=nil;s.readyAt=math.max(s.readyAt,now+5)
 local p=r.person
 if not enabled or not eligible(p) or B.village(p)~=r.village or p.identityKey~=r.identity or p.model~=r.body or (p.controlEpoch or 0)~=r.epoch or (p.bodyEpoch or 0)~=r.bodyEpoch then
  s.discarded=s.discarded+1;s.status='Stale response discarded';return false
 end
 if type(result)~='table' or type(result.write)~='boolean' or not text(result.model,100) or result.model=='' or not text(result.text,1600) or (result.write and not result.text:match('%S')) or (not result.write and result.text~='') then
  s.errors=s.errors+1;s.readyAt=math.max(s.readyAt,now+30);local detail=type(result)=='table' and type(result.error)=='string' and string.sub(result.error,1,180) or 'Invalid or missing model response';s.status='Unavailable: '..detail;return false
 end
 if not result.write then s.errors=s.errors+1;s.status='Unavailable: requested feedback missing';return false end
 -- Repeated advice is still a real response; retain it and label it.
 if not r.snapshot.meeting then
  for i=#s.rows,1,-1 do local old=s.rows[i];if old.authorId==r.identity and not (old.evidence and old.evidence.meeting) then
   if old.text==result.text then s.repeated=(s.repeated or 0)+1;r.repeated=true end;break
  end end
 end
 -- Keep the exact model output and detached input for inspection. No factual endorsement.
 local row={id=s.nextId,civicPreference=r.snapshot.councilNotice and result.civicPreference or nil,adviceTopic=(TOPICS[result.adviceTopic] or result.adviceTopic=='observation') and result.adviceTopic or 'unclassified',repeated=r.repeated,village=r.forum or r.village,authorId=r.identity,author=r.snapshot.name,observedTick=r.snapshot.tick,text=result.text,model=result.model,evidence=r.snapshot,traceId=text(result.traceId,32),contextDigest=text(result.contextDigest,64)}
 s.nextId=s.nextId+1;s.rows[#s.rows+1]=row
 if #s.rows>LIMIT then
  -- Retain the newest signed record for every forum during ordinary archive rotation.
  local pinned={}
  for j=#s.rows,1,-1 do
   local e=s.rows[j]
   if e.evidence.meeting and not pinned[e.village] then pinned[e.village]=e end
  end
  for j,e in ipairs(s.rows) do
   if pinned[e.village]~=e then table.remove(s.rows,j);s.evicted=s.evicted+1;break end
  end
 end
 s.status=row.adviceTopic=='observation' and 'Routine observation archived' or 'Available; feedback received';return true
end
function B.export(s)
 if #s.rows==0 and s.evicted==0 and next(s.mountRefs)==nil and #s.proposals==0 then return nil end
 local recent={}
 for k=math.max(1,#s.proposals-8),#s.proposals do recent[#recent+1]=s.proposals[k] end
 return {version=1,recent=recent,proposalNext=s.proposalNext,nextId=s.nextId,evicted=s.evicted,rows=table.clone(s.rows),mountRefs=table.clone(s.mountRefs)}
end
function B.restore(s,data)
 if data==nil then return true end
 if type(data)~='table' or data.version~=1 or type(data.rows)~='table' or #data.rows>LIMIT or not number(data.nextId) or data.nextId%1~=0 or data.nextId<1 or not number(data.evicted) or data.evicted%1~=0 or data.evicted<0 then return false end
 local prev=0;local rows={}
 for _,r in ipairs(data.rows) do
  if type(r)~='table' or not number(r.id) or r.id%1~=0 or r.id<=prev or r.id>=data.nextId or not text(r.authorId,160) or not text(r.author,160) or not text(r.text,1600) or not r.text:match('%S') or not text(r.model,100) or not number(r.observedTick) or type(r.evidence)~='table' or r.evidence.identity~=r.authorId or r.evidence.tick~=r.observedTick then return false end
  rows[#rows+1]=r;prev=r.id
 end
 if data.nextId~=(#rows>0 and prev+1 or 1) or data.evicted+#rows~=data.nextId-1 then return false end
 local refs={};if data.mountRefs~=nil then
  if type(data.mountRefs)~='table' then return false end
  local n=0;for v,r in pairs(data.mountRefs) do n=n+1;if n>128 or not validVillage(v) or type(r)~='table' or not number(r.id) or r.id<1 or r.id%1~=0 or not text(r.incarnation,160) or (r.kind~=nil and r.kind~='wall' and r.kind~='post' and r.kind~='stockpile_shed') or (r.side~=nil and r.side~=1 and r.side~=-1) then return false end;refs[v]={id=r.id,incarnation=r.incarnation,kind=r.kind,side=r.side} end
 end
 if data.recent~=nil then
  if type(data.recent)~="table" or #data.recent>9 or not number(data.proposalNext) or data.proposalNext<=#data.recent then return false end
  for i,r in ipairs(data.recent) do
   if type(r)~="table" or r.id~=data.proposalNext-#data.recent+i-1 or not r.actionProposal or type(r.evidence)~="table" or type(r.text)~="string" then return false end
  end
  s.proposals=table.clone(data.recent);s.proposalNext=data.proposalNext;s.proposalEvicted=s.proposalNext-1-#s.proposals
 end
 s.mountRefs=refs;s.rows=rows;s.nextId=data.nextId;s.evicted=data.evicted;return true
end
-- Separate bounded live projection. Complete original proposals remain in the local SQLite ledger.
function B.recordProposal(s,payload,result,village)
 local a=result.advice
 if type(a)~='table' or a.action~=result.focus or not text(a.action,64) or not text(a.goal,1000) or not text(a.prediction,1000) or not text(a.reflection,1000) or not text(result.model,100) or not text(result.traceId,32) or result.traceId~=result.proposal or not text(result.contextDigest,64) then return false end
 local chosen;for _,o in ipairs(payload.exactOptions or {}) do if o.token==result.exactToken then chosen=o;break end end
 local extra=chosen and ('\nExact option: '..chosen.token..' | '..(chosen.target~='' and chosen.target or 'target determined by executor')..(chosen.detail~='' and (' | '..chosen.detail) or '')) or ''
 local rows=s.proposals
 for _,old in ipairs(rows) do if old.traceId==result.traceId then return false end end
 rows[#rows+1]={id=s.proposalNext,village=village,authorId=payload.identity,author=payload.name,observedTick=payload.tick,model=result.model,traceId=result.traceId,contextDigest=result.contextDigest,evidence=payload,actionProposal=true,proposalStatus='Generated; application not confirmed',text='Action: '..a.action..extra..'\nGoal: '..a.goal..'\nPrediction: '..a.prediction..'\nReflection: '..a.reflection}
 s.proposalNext=s.proposalNext+1
 if #rows>PROPOSAL_LIMIT then table.remove(rows,1);s.proposalEvicted=s.proposalEvicted+1 end
 return true
end
function B.proposalStatus(s,id,status)
 for i=#s.proposals,1,-1 do local r=s.proposals[i];if r.traceId==id then r.proposalStatus=status;return true end end
 return false
end
function B.page(s,before,village,mode)
 local rows={};local total=0;local more=false
 local source=mode=='proposals' and s.proposals or s.rows
 local reportCount,observations=0,0
 if mode=='advice' then
  local groups,ordered={},{}
  for i=#s.rows,1,-1 do
   local r=s.rows[i]
   if not village or (r.village or 'founding')==village then
    reportCount=reportCount+1
    local topic=topicOf(r)
    if topic then
     local group=groups[topic]
     if not group then
      group=table.clone(r);group.issueTopic=topic;group.relatedCount=0
      groups[topic]=group;ordered[#ordered+1]=group
     end
     group.relatedCount=group.relatedCount+1
    else observations=observations+1 end
   end
  end
  -- Oldest-to-newest source, so normal descending pagination stays intact.
  source={};for i=#ordered,1,-1 do source[#source+1]=ordered[i] end
 end
 for i=#source,1,-1 do local r=source[i];if (mode~='letters' or progress(r)) and (not village or (r.village or 'founding')==village) then total=total+1;if not before or r.id<before then if #rows<8 then rows[#rows+1]=r else more=true end end end end
 return {rows=rows,reportCount=reportCount,observations=observations,nextBefore=more and rows[#rows].id or nil,total=total,evicted=mode=='proposals' and s.proposalEvicted or s.evicted,attempts=s.attempts,silence=s.silence,errors=s.errors,discarded=s.discarded,repeated=s.repeated or 0,status=s.status}
end
function B.enabled()
 return game:GetService('RunService'):IsStudio() and #game:GetService('Players'):GetPlayers()==1 and game:GetService('Workspace'):GetAttribute('HeelKawnCreatorBoardDisabled')~=true
end
function B.step(s,people,tick,brain,weather,available)
 -- In the resident build only a physical council can publish a dispatch.
 if brain.resident then return end
 if not B.enabled() then s.status='Disabled';return end
 if (B.council and not brain.enabled()) or not brain.available('letter') then return end
 local now=os.clock();local p
 if B.council then
  if s.pending or now<s.readyAt or brain.meetingActive then return end
  local total=B.council.hall and 4 or 3
  if not s.rounds then
   s.rounds={}
   -- Resume the last village and individual rotation from accepted reports.
   for i=#s.rows,1,-1 do
    local prior=s.rows[i]
    local idx=B.council.active(prior.village)
    if idx and not s.rounds[idx] then
     s.councilCursor=s.councilCursor or idx
     for j,author in ipairs(B.council.census(idx)) do
      if author.identityKey==prior.authorId then s.rounds[idx]=j;break end
     end
    end
   end
  end
  for _=1,total do
   s.councilCursor=(s.councilCursor or 0)%total+1
   local candidates=B.council.census(s.councilCursor)
   s.cursor=s.rounds[s.councilCursor] or 0
   p=B.choose(s,candidates,now,available)
   s.rounds[s.councilCursor]=s.cursor
   if p then break end
  end
 else p=B.choose(s,people,now,available) end
 if not p then return end
 local r=B.begin(s,p,tick,now);if not r then return end
 r.snapshot.worldSession=brain.session();r.snapshot.actionReceipts=brain.receipts(p);r.snapshot.weather=weather
 if not brain.reserve('letter') then B.finish(s,r,nil,now,B.enabled());return end
 task.spawn(function()
  local ok,result=pcall(brain.request,'letter',r.snapshot)
  brain.release()
  local delivered=B.finish(s,r,ok and result or {unavailable=true,error=tostring(result)},os.clock(),B.enabled() and not game:GetService('Workspace'):GetAttribute('HearthResting') and (not available or available(p)))
  if delivered and brain.reply then brain.reply(p,result,tick,"letter") end
 end)
end
-- Meeting coordinator. All callbacks run on simulation ticks except the HTTP worker,
-- which only stores its response. No fabricated dialogue or world actions.
function B.meetingStep(s,attendees,tick,brain,weather,valid,emit)
 local now=os.clock();local m=s.meeting
 local mind=brain.resident
 local function localize(reason)
  m.embedded=true;m.waiting=false;m.response=nil;m.delay=nil;m.resume=nil
  m.why=reason;brain.meetingActive=false;brain.meetingWantedUntil=nil
  emit("local",m,reason)
 end
 local function finish(reason)
  s.meeting=nil;s.meetingRetry=now+10;s.readyAt=math.max(s.readyAt,now+8);brain.meetingActive=false;brain.meetingWantedUntil=nil
  s.status='Meeting: '..reason
  if m then for _,a in ipairs(m.people) do if a.person.task==a.task then a.task.meetingDone=true end end end
  emit('end',m,reason)
 end
 if m then
  if not B.enabled() or (not mind and not brain.enabled()) or now-m.started>1500 or tick-m.tick>8500 then finish('ended before report (time or availability)');return false end
  for _,a in ipairs(m.people) do if not valid(a,m) then finish('ended before report (participant left or needs changed)');return false end end
  if mind and m.waiting and not m.embedded then
   local r=m.response
   local ready=type(r)=="table" and not r.unavailable and r.write==true and r.model=="qwen3.5:9b"
    and text(r.traceId,32) and #r.traceId==32 and text(r.contextDigest,64) and #r.contextDigest==64
    and text(r.text,1600) and r.text:match("%S") and ({Fields=true,Homes=true,Works=true,Repairs=true})[r.priority]
    and type(r.quote)=="string" and ((#m.turns==0 and r.quote=="") or (#m.turns>0 and #r.quote>0 and string.find((m.turns[#m.turns].text:gsub("%s+"," ")),r.quote,1,true)))
   local agenda=m.requestSnapshot and m.requestSnapshot.publicWorks and m.requestSnapshot.publicWorks.agenda
   if ready and agenda and ((agenda.vote and r.priority~=agenda.vote) or (agenda.localJobs and not agenda.localJobs[r.priority])) then
    localize("Reply disagreed with the recorded ballot or offered a job that was unavailable")
   elseif r~=nil and not ready then localize("Invalid or incomplete tutor reply")
   elseif not r and (now-m.sent>=108 or not brain.enabled()) then localize("Tutor unavailable or late") end
  end
  if m.waiting then
   if not m.response or (m.delay and tick<m.delay) then return true end
   m.delay=nil
   local r=m.response;local a=m.people[m.index];m.response=nil;m.waiting=false
   if type(r)~='table' or r.unavailable then
    local why=tostring(type(r)=='table' and r.error or 'No Qwen reply')
    m.retries=(m.retries or 0)+1
    local uncertain=why:lower():find("uncertain",1,true) or why:lower():find("on hold",1,true) or why:find("polling budget",1,true)
    if m.retries>3 or uncertain then finish(a.name.." • "..why);return false end
    m.resume=now+({8,20,35})[m.retries];m.why=why
    emit("retry",m,why);return true
   end
   m.retries=0;m.resume=nil;m.why=nil
   if type(r)~='table' or type(r.write)~='boolean' or not text(r.model,100) or not text(r.traceId,32) or not text(r.contextDigest,64) or not text(r.text,1600) or (r.write and not r.text:match('%S')) or (not r.write and r.text~='') then finish('inference unavailable; no substitute report');return false end
   if not m.embedded and m.componentId>=90001 and m.componentId<=90005 and (r.model~="qwen3.5:9b" or #r.traceId~=32 or #r.contextDigest~=64) then
    finish("Unverified model response. No dispatch.");return false
   end
   if m.protocol and (not ({Fields=true,Homes=true,Works=true,Repairs=true})[r.priority] or type(r.quote)~="string"
    or (#m.turns>0 and (#r.quote==0 or not string.find((m.turns[#m.turns].text:gsub("%s+"," ")),r.quote,1,true)))) then
    finish("Missing project or reply link. No dispatch.");return false
   end
   if not r.write then finish('requested meeting feedback missing; no substitute report');return false end
   if not m.embedded and brain.reply then brain.reply(a.person,r,tick,"letter") end
   if m.phase=='report' then
    local pending=B.begin(s,a.person,tick,now)
    if not pending then finish('board busy; report not published');return false end
    pending.forum=m.village;pending.snapshot=m.requestSnapshot
    if not B.finish(s,pending,r,now,true) then finish('report not accepted');return false end
    local row=s.rows[#s.rows];row.priority=r.priority;row.quote=r.quote
    if m.embedded then row.origin="Resident";row.prior=#m.turns end
    emit('report',m,r.text);finish('report received')
    return false
   end
   m.turns[#m.turns+1]={identity=a.identity,name=a.name,text=r.text,priority=r.priority,quote=r.quote,traceId=r.traceId,contextDigest=r.contextDigest,tick=tick}
   m.books=m.books or {};m.books[#m.turns]=m.requestSnapshot and m.requestSnapshot.publicWorks
   if mind then mind.heard(m,r) end
   if m.embedded then
    local spoken=m.turns[#m.turns];spoken.origin="Resident";spoken.prior=#m.turns-1
    spoken.register=m.requestSnapshot.publicWorks
   end
   if not m.reporter then m.reporter=m.index end
   emit('turn',m,m.turns[#m.turns])
   m.index=m.index+1
   if m.index>#m.people then
    if #m.turns<2 then finish('fewer than two contributors; no collective report');return false end
    m.phase='report';m.index=m.reporter
    if emit('write',m) then return true end
   end
  end
 else
  if s.pending or now<(s.meetingRetry or 0) or not B.enabled() or (not mind and not brain.enabled()) or #attendees<2 then brain.meetingWantedUntil=nil;return false end
  local first=attendees[1];m={protocol=first.q and "covenant1" or nil,id=brain.session()..':'..tostring(tick)..':'..tostring(first.componentId),componentId=first.componentId,incarnation=first.incarnation,village=first.village,people={},turns={},index=1,phase='turn',tick=tick,started=now}
  for _,a in ipairs(attendees) do if #m.people<(m.village=="concord" and 4 or 8) and a.componentId==m.componentId and a.incarnation==m.incarnation and a.village==m.village and valid(a,m) then m.people[#m.people+1]=a end end
  if #m.people<(m.village=='concord' and 4 or 2) then brain.meetingWantedUntil=nil;return false end
  m.embedded=mind and (not mind.qwenFirst or not brain.enabled())
  if not m.embedded and not brain.available('meeting') then
   if not mind then brain.meetingWantedUntil=now+12;return true end
   s.tutorSince=s.tutorSince or now
   if now-s.tutorSince<18 then brain.meetingWantedUntil=now+8;return true end
   m.embedded=true;m.why="Tutor busy"
  end
  s.tutorSince=nil
  brain.meetingWantedUntil=nil;s.meeting=m;brain.meetingActive=not m.embedded;emit('start',m)
 end
 if m.resume and now<m.resume then return true end
 if not m.embedded and not brain.available('meeting') then
  if not mind then return true end
  m.queuedSince=m.queuedSince or now
  if brain.enabled() and now-m.queuedSince<18 then return true end
  localize("Tutor unavailable")
 end
 m.queuedSince=nil
 -- Build first so a malformed observation cannot leave the model reservation locked.
 local a=m.people[m.index];local snapshot=B.snapshot(a.person,tick,{})
 if mind and mind.brief then
  snapshot.perspective=snapshot.perspective or {}
  snapshot.perspective.recentActivity=mind.brief(a.person,tick)
 end
 if B.council and B.council.brief then snapshot.publicWorks=B.council.brief(a.person,tick,true) end
 if m.protocol and mind and mind.options and snapshot.publicWorks then
  snapshot.publicWorks.summit=m.village=="concord"
  snapshot.publicWorks.agenda=mind.options(m,snapshot.publicWorks)
 end
 if m.challenge and snapshot.publicWorks then
  snapshot.publicWorks.creatorQuestion="Richard asks for another approach after "..m.challenge.kind.." recorded "..m.challenge.count.." steps. Compare a different project or justify continuing."
 end
 local participants={};for _,v in ipairs(m.people) do participants[#participants+1]={identity=v.identity,name=v.name} end
 if B.council and a.person.settlementId~="varkesh" then snapshot.councilNotice=B.council.bulletin(a.person,tick) end
 snapshot.worldSession=brain.session();snapshot.actionReceipts=brain.receipts(a.person);snapshot.weather=weather
 snapshot.meeting={protocol=m.protocol,id=m.id,phase=m.phase,participants=participants,turns=table.clone(m.turns),componentId=m.componentId}
 if m.embedded then
  m.requestSnapshot=snapshot;m.sent=now;m.delay=tick+(m.phase=="report" and 12 or 15);m.waiting=true
  m.response=mind.reply(m,snapshot)
  return true
 end
 if not brain.reserve('meeting') then return true end
 m.requestSnapshot=snapshot;m.waiting=true;m.sent=now;m.sentTick=tick;m.delay=tick+(m.phase=="report" and 12 or 15);m.resume=nil;s.status=m.phase=='report' and 'Meeting: preparing concise report' or 'Meeting: preparing contribution'
 task.spawn(function()
  local ok,r=pcall(brain.request,'letter',snapshot);brain.release()
  if s.meeting==m and not m.embedded then m.response=ok and r or {unavailable=true,error=tostring(r)} end
 end)
 return true
end

-- A single physical correspondence fixture per actual settlement. No jobs,
-- resources, or fabricated resident actions. Mounts only follow completed buildings.
function B.village(p) return tostring(p.settlementId or 'founding') end
function B.mountLive(s,v,construction)
 if B.council and B.council.boardReady then return B.council.boardReady(v) end
 if B.council and B.council.active(v) then return true end
 local m=s.mounts[v]
 if not m or not m.part or not m.part.Parent then return false end
 local c=construction.getComponent(m.id)
 return c~=nil and c.progress>=1 and c.incarnation==m.incarnation and construction.creatorBoardHost(c.id)==m.part.Parent
end
function B.mountPlan(s,candidates,construction,create)
 -- The first accepted host wins. Later houses never replace a valid board.
 for v,m in pairs(s.mounts) do
  if not B.mountLive(s,v,construction) then if m.part then m.part:Destroy() end;s.mounts[v]=nil end
 end
 table.sort(candidates,function(a,b)
  local ar=s.mountRefs[a.village];local br=s.mountRefs[b.village]
  local ap=ar and ar.id==a.id and ar.incarnation==a.incarnation and 0 or 1
  local bp=br and br.id==b.id and br.incarnation==b.incarnation and 0 or 1
  if ap~=bp then return ap<bp end
  if a.order~=b.order then return a.order<b.order end
  if a.id~=b.id then return a.id<b.id end
  return a.village<b.village
 end)
 local occupied={};for _,m in pairs(s.mounts) do occupied[m.id]=true end
 for _,a in ipairs(candidates) do
  if not (B.council and B.council.active(a.village)) and validVillage(a.village) and not s.mounts[a.village] and not occupied[a.id] then
   local c=construction.getComponent(a.id);local host=construction.creatorBoardHost(a.id)
   if c and c.progress>=1 and c.incarnation==a.incarnation and host and host.Parent then
    local part=create(host,a)
    if part and part.Parent==host then
     s.mounts[a.village]={id=a.id,incarnation=a.incarnation,part=part};s.mountRefs[a.village]={id=a.id,incarnation=a.incarnation,kind=a.kind,side=a.side or 1};occupied[a.id]=true
    end
   end
  end
 end
end
function B.mountVisual(host,a,onClick)
 local old=host:FindFirstChild('HeelKawnCreatorBoardFixture')
 if old then old:Destroy() end
 local part=Instance.new('Part');part.Name='HeelKawnCreatorBoardFixture';part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=true;part.Material=Enum.Material.WoodPlanks;part.Color=Color3.fromRGB(105,73,42)
 local shed=a.kind=='stockpile_shed';local post=a.kind=='post';local width=math.min(5.2,host.Size.X*.78);if shed or post then width=4.2 end
 part.Size=Vector3.new(width,2.55,.18)
 local y=math.clamp(3.1-host.Size.Y/2,-host.Size.Y/2+1.3,math.max(-host.Size.Y/2+1.3,host.Size.Y/2-1.3))
 local side=a.side or 1
 if shed then part.CFrame=host.CFrame*CFrame.new(host.Size.X/2+.16,2.25,0)*CFrame.Angles(0,-math.pi/2,0)
 else part.CFrame=host.CFrame*CFrame.new(0,y,side*(host.Size.Z/2+.13))*CFrame.Angles(0,side==1 and math.pi or 0,0) end
 part:SetAttribute('CreatorBoardVillage',a.village);part:SetAttribute('CreatorBoardHost',a.id)
 local surface=Instance.new('SurfaceGui');surface.Name='Inscription';surface.Face=Enum.NormalId.Front;surface.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;surface.PixelsPerStud=65;surface.LightInfluence=.15;surface.Parent=part
 local background=Instance.new('Frame');background.Size=UDim2.fromScale(1,1);background.BackgroundColor3=Color3.fromRGB(68,45,27);background.BorderSizePixel=0;background.Parent=surface
 local inset=Instance.new('Frame');inset.Position=UDim2.fromScale(.04,.07);inset.Size=UDim2.fromScale(.92,.86);inset.BackgroundColor3=Color3.fromRGB(185,149,96);inset.BorderSizePixel=0;inset.Parent=background
 local label=Instance.new('TextLabel');label.Size=UDim2.fromScale(1,.68);label.BackgroundTransparency=1;label.Font=Enum.Font.Garamond;label.TextColor3=Color3.fromRGB(55,36,21);label.TextScaled=true;label.TextWrapped=true;label.Text="CREATOR'S\nBOARD";label.Parent=inset
 local hint=Instance.new('TextLabel');hint.Position=UDim2.fromScale(0,.7);hint.Size=UDim2.fromScale(1,.22);hint.BackgroundTransparency=1;hint.Text='Read correspondence';hint.Font=Enum.Font.GothamMedium;hint.TextScaled=true;hint.TextColor3=Color3.fromRGB(55,36,21);hint.Parent=inset
 local detector=Instance.new('ClickDetector');detector.MaxActivationDistance=160;detector.Parent=part;detector.MouseClick:Connect(function(player)onClick(player,a.village)end)
 local offset=host.CFrame:ToObjectSpace(part.CFrame)
 local connection=host:GetPropertyChangedSignal('CFrame'):Connect(function() if part.Parent==host then part.CFrame=host.CFrame*offset end end)
 part.Destroying:Connect(function() connection:Disconnect() end)
 part.Parent=host;return part
end

return B
