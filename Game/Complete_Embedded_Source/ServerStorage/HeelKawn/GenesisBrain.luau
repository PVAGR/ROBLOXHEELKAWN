-- Genesis 059 R3 finite-choice controller, adapted to already legal NPC actions.
-- No authority over inventory, movement, relationships, knowledge or the scheduler.
local B={}
local function finite(n) return type(n)=='number' and n==n and math.abs(n)<math.huge end
local function compare(a,op,b)
 if op=='>=' then return a>=b elseif op=='<=' then return a<=b elseif op=='>' then return a>b elseif op=='<' then return a<b elseif op=='==' then return a==b end
 return false
end
function B.selectExact(rows,constraints,objective,direction)
 if direction~='maximize' and direction~='minimize' then return nil end
 local best,score
 for _,r in ipairs(rows) do
  local n=r[objective]; local valid=finite(n)
  for _,c in ipairs(constraints) do local v=r[c.field]; if not finite(v) or not finite(c.bound) or not compare(v,c.op,c.bound) then valid=false; break end end
  if valid and (not best or (direction=='maximize' and n>score) or (direction=='minimize' and n<score) or (n==score and r.id<best.id)) then best,score=r,n end
 end
 return best
end
function B.rows(options)
 local rows={}
 for i,d in ipairs(options) do
  if type(d.type)=='string' and finite(d.weight) and d.weight>0 then
   rows[#rows+1]={id=i,action=d.type,priority=d.weight,eligible=1}
  end
 end
 return rows
end
function B.plan(rows,focus)
 local rules={{field='eligible',op='==',bound=1},{field='priority',op='>',bound=0}}
 local best=B.selectExact(rows,rules,'priority','maximize')
 if not best or type(focus)~='string' then return best,false end
 local permitted={}
 for _,r in ipairs(rows) do if r.action==focus then permitted[#permitted+1]=r end end
 rules[#rules+1]={field='priority',op='>=',bound=best.priority*.8}
 local advised=B.selectExact(permitted,rules,'priority','maximize')
 return advised or best,advised~=nil
end
function B.choose(options,random,legacy,focus,exploration)
 local rows=B.rows(options); local best,advised=B.plan(rows,focus)
 if not best then return nil,nil,0,'no feasible options' end
 local rate=finite(exploration) and math.max(.15,math.min(.65,exploration)) or .35
 local r=math.max(0,math.min(1,random()))
 if r<rate then
  local choice,roll,total=legacy(options,function() return r/rate end)
  return choice,roll,total,'exploration'
 end
 local total=0; for _,row in ipairs(rows) do total=total+row.priority end
 if not finite(total) then return legacy(options,function() return r end) end
 return options[best.id],r*total,total,advised and 'model-advised feasible choice' or 'evaluated feasible choices'
end
function B.state(p)
 local s=p:sparkState(); if type(s.genesis)~='table' then s.genesis={} end; return s.genesis
end
-- Recall applies only to tasks the resident actually tried. Failure on a
-- particular trip has a short lifetime and never removes an offered action.
local function sourceName(t)
 local obj=t and (t.resourceTarget or t.supplyBush or t.target)
 if not obj then return end
 if typeof(obj)=="Instance" then return obj.Name end
 if type(obj)=="table" then return obj.name or obj.identityKey end
end
local function recall(s,t,action,success,tick,stage)
 local events=s.workJournal or {};s.workJournal=events
 local object=sourceName(t);local streak=0
 if not success then
  streak=1
  for _,old in ipairs(events) do
   if tick-old.tick>360 then break end
   if old.action==action and old.target==object then
    if old.success then break end
    streak=streak+1
   end
  end
 end
 local row={tick=tick,action=action,success=success,stage=stage,target=object,streak=streak}
 table.insert(events,1,row)
 if #events>8 then table.remove(events) end
 if s.intention and t and t.genesisProposal and t.genesisProposal.id==s.intention.proposal then
  s.intention.observed=success;s.intention.observedAt=tick
 end
end
function B.reflect(p,options,tick)
 local brain=B.state(p)
 local hunger=p.needs and p.needs.hunger
 if not finite(hunger) or hunger<.35 or (p.needs.energy or 1)<.2 then return end
 local q=p.spark.projects and p.spark.projects.shelter
 local cost=q and q.status~="completed" and q.status~="abandoned" and q.imagination and q.imagination.pendingCost
 local motivation
 local count=0
 for _,d in ipairs(options) do if finite(d.weight) and d.weight>0 then count=count+1 end end
 if count<2 then return end
 for _,d in ipairs(options) do
  if finite(d.weight) and d.weight>0 then
   local target=sourceName(d)
   local item=d.type=="chop" and "wood" or d.type=="mine" and "stone"
   if item and type(cost)=="table" and finite(cost[item]) and (p.inventory[item] or 0)<cost[item] then
    d.weight=d.weight*1.32
    motivation="Gather "..item.." for the next shelter component"
   end
   for _,e in ipairs(brain.workJournal or {}) do
    if tick-e.tick>360 then break end
    if e.action==d.type and e.target==target then
     if not e.success and e.streak>=2 and (target or d.type=="construct" or item) then
      d.weight=d.weight*(.46+.54*math.max(0,tick-e.tick)/360)
      motivation="Reconsider "..e.action..(target and " at "..target or "").." after "..e.streak.." failed attempts"
     end
     break
    end
   end
  end
 end
 if motivation then brain.adjustment={tick=tick,reason=motivation} end
end
function B.outcome(p,action,success,tick,weather,stage)
 if B.resident and not p.soul then B.resident.finish(p,p.task,action,success,tick) end
 local s=B.state(p); s.lastOutcome={action=action,success=success,tick=tick}
 if stage or p.soul then recall(s,p.task,action,success,tick,stage or "hall") end
 s.outcomes=math.min(100000000,(tonumber(s.outcomes) or 0)+1)
 if weather then B.observeContext(p,action,success,tick,weather) end
 if B.receiptOutcome then B.receiptOutcome(p,action,success,tick) end
end
function B.record(p,action,reason,tick,options)
 local s=B.state(p); s.decisions=math.min(100000000,(tonumber(s.decisions) or 0)+1)
 local rows=B.rows(options); local best=B.plan(rows)
 s.lastDecision={action=action,reason=reason,tick=tick,alternatives=#rows,highestPriority=best and best.action or nil}
end
function B.exploration(p)
 -- Curiosity and observed unsuccessful work encourage reconsideration, not a forced job.
 local curiosity=p.traits and p.traits.curiosity or .5; if not finite(curiosity) then curiosity=.5 end
 local s=p.spark and p.spark.genesis; local last=s and s.lastOutcome
 return .25+.25*math.max(0,math.min(1,curiosity))+(last and last.success==false and .1 or 0)
end
-- Genesis Experiment 001: candidate -> prospective comparison -> application/retraction.
-- Context is firsthand local weather and the first recorded work result of a selected task.
-- This learns predictive associations, not causal laws or new actions.
local work={chop=true,mine=true,forage=true,deliver=true,construct=true}
local climates={clear=true,rain=true,storm=true,fog=true,drought=true}
local function count(v) return finite(v) and math.max(0,math.min(64,math.floor(v))) or 0 end
local function stats(r)
 if type(r)~='table' then return 0,0 end
 local n=count(r.n);return n,math.min(n,count(r.y))
end
local function estimate(r) local n,y=stats(r);return (y+1)/(n+2) end
local function update(r,y,tick)
 local n,s=stats(r);if n>=64 then n=math.floor(n/2);s=math.floor(s/2) end
 r.n=n+1;r.y=s+y;r.tick=tick
end
local function learning(p,create)
 local s=create and B.state(p) or (p.spark and p.spark.genesis)
 if type(s)~='table' then return nil end
 if type(s.contextLearning)~='table' and create then s.contextLearning={} end
 return type(s.contextLearning)=='table' and s.contextLearning or nil
end
local function evidenceActive(r)
 return type(r)=='table' and stats(r)>=4 and count(r.comparisons)>=8 and finite(r.advantage) and r.advantage>.04
end
function B.beginContext(p,t,weather,tick)
 if type(t)~='table' or not work[t.type] or not climates[weather] or not finite(tick) or (p.isPlayer and not p.observerMode) then return end
 t.genesisObservation={action=t.type,weather=weather,tick=tick,epoch=p.controlEpoch or 0,bodyEpoch=p.bodyEpoch or 0}
end
function B.observeContext(p,action,success,tick,weather)
 local t=p.task;local o=t and t.genesisObservation
 if not work[action] or not climates[weather] or type(success)~='boolean' or not finite(tick) or not o or o.done or t.type~=action or o.action~=action or o.weather~=weather or tick<o.tick or tick-o.tick>300 or o.epoch~=(p.controlEpoch or 0) or o.bodyEpoch~=(p.bodyEpoch or 0) or (p.isPlayer and not p.observerMode) then return false end
 o.done=true
 local store=learning(p,true);if type(store[action])~='table' then store[action]={} end
 local a=store[action];if type(a.all)~='table' then a.all={} end
 if type(a[weather])~='table' then a[weather]={} end
 local r=a[weather];local y=success and 1 or 0; local priorActive=evidenceActive(r)
 -- Score both forecasts BEFORE incorporating the current outcome. One paired result, not two experiments.
 if stats(r)>=3 and stats(a.all)>=4 then
  local base,context=estimate(a.all),estimate(r)
  local gain=(base-y)^2-(context-y)^2
  local n=count(r.comparisons);local prev=finite(r.advantage) and math.max(-1,math.min(1,r.advantage)) or 0
  local window=math.min(16,n+1)
  r.advantage=prev+(gain-prev)/window;r.comparisons=math.min(64,n+1)
 end
 update(a.all,y,tick);update(r,y,tick)
 local active=evidenceActive(r);local status=active and 'validated association' or (priorActive and 'withdrawn' or 'observing')
 B.state(p).lastReview={action=action,weather=weather,status=status,samples=r.n,comparisons=count(r.comparisons),tick=tick}
 if active~=priorActive then
  local s=B.state(p);local key=active and 'contextAdoptions' or 'contextWithdrawals';s[key]=math.min(100000000,(tonumber(s[key]) or 0)+1)
 end
 return true
end
function B.applyContext(p,options,weather,tick)
 local store=learning(p,false);if not store or not climates[weather] or not finite(tick) then return 0 end
 local changed,summary=0,{}
 for _,d in ipairs(options) do
  local a=work[d.type] and store[d.type];local r=type(a)=='table' and a[weather]
  if evidenceActive(r) and finite(r.tick) and r.tick<=tick and tick-r.tick<=2400 and finite(d.weight) and d.weight>0 then
   local delta=math.max(-.20,math.min(.20,(estimate(r)-estimate(a.all))*.4))
   if math.abs(delta)>.001 then d.weight=d.weight*(1+delta);changed=changed+1;if #summary<5 then summary[#summary+1]=d.type..' '..string.format('%+.0f%%',delta*100) end end
  end
 end
 if changed>0 then local s=B.state(p);s.lastApplication={tick=tick,weather=weather,summary=table.concat(summary,', ')};s.contextApplications=math.min(100000000,(tonumber(s.contextApplications) or 0)+1) end
 return changed
end

-- Genesis Truman embodiment: model selects a legal elective, engine executes it.
-- Distinct session namespace prevents memories from leaking across fresh worlds or save rollback.
local advisory=setmetatable({},{__mode='k'}); local busy=false; local nextRequest=0
local sessionId
local lastKind,lastRelease=nil,-100
local demand=setmetatable({},{__mode='k'})
local lastServed=nil
B.stats={requested=0,received=0,applied=0,discarded=0,failed=0}
-- Stage 1 diagnostics only. No shadow value is used to choose/execute a task.
local S={capacity=2048,ring={},head=1,size=0,serial=0,requestSerial=0,taskSerial=0,counts={},active={},latencies={},errors=0,enabled=false}
B.shadow=S
local function scount(k) S.counts[k]=(S.counts[k] or 0)+1 end
local function emit(kind,tick,scope,data)
 S.serial=S.serial+1;scount(kind)
 local r={eventId=S.serial,kind=kind,tick=tick,scope=scope,data=data}
 if S.size<S.capacity then local i=(S.head+S.size-1)%S.capacity+1;S.ring[i]=r;S.size=S.size+1
 else S.ring[S.head]=r;S.head=S.head%S.capacity+1;scount('evicted') end
end
-- HK252: exact option authority, enabled in the normal Studio run.
local Exact=(function()
-- Isolated executable candidate. Not required by the running world.
-- Host supplies trusted opaque token issuance and current eligible concrete options.
-- Only primitive descriptors cross the model boundary; a token is never authority.
local M={}
local fields={"world","run","actor","body","control"}
local optionFields={"action","target","incarnation","preconditions"}
local function same(a,b,keys)
 if type(a)~="table" or type(b)~="table" then return false end
 for _,key in ipairs(keys) do if a[key]==nil or a[key]~=b[key] then return false end end
 return true
end
local function copy(a,keys)
 local b={};for _,k in ipairs(keys) do local v=a[k];assert(type(v)=="string" or type(v)=="number","missing primitive field: "..k);b[k]=v end;return b
end
function M.freeze(scope,options,observed,expires,issue)
 assert(type(observed)=="number" and type(expires)=="number" and expires>=observed and #options>=1 and #options<=40)
 local registry={scope=copy(scope,fields),observed=observed,expires=expires,options={}}
 local offer={};for _,option in ipairs(options) do
  local d=copy(option,optionFields);local token=issue();assert(type(token)=="string" and #token>0 and not registry.options[token],"invalid or duplicate token")
  registry.options[token]=d;local visible=copy(d,optionFields);visible.token=token;offer[#offer+1]=visible
 end
 return registry,offer
end
function M.resolve(registry,token,liveScope,tick,eligible)
 if not registry or type(token)~="string" or not registry.options[token] then return nil,"unknown_option" end
 if not same(registry.scope,liveScope,fields) then return nil,"scope_changed" end
 if type(tick)~="number" or tick<registry.observed or tick>registry.expires then return nil,"expired_or_invalid_tick" end
 local chosen=registry.options[token];local matched
 for _,candidate in ipairs(eligible) do
  if same(chosen,candidate,optionFields) then if matched then return nil,"ambiguous_exact_option" end;matched=candidate end
 end
 if not matched then return nil,"no_longer_eligible" end
 return matched,"exact_match_only"
end
return M

end)()
local exactQueue,exactSync={},false
local exactSerial,objectSerial=0,0
local objects=setmetatable({},{__mode='k'})
local function exactId(prefix) exactSerial=exactSerial+1;return prefix..tostring(exactSerial) end
local function objectId(v) if not objects[v] then objectSerial=objectSerial+1;objects[v]=objectSerial end;return tostring(objects[v]) end
local function exactScope(p)
 local run=B.session();return {world=run,run=run,actor=p.identityKey,body=p.bodyEpoch or 0,control=p.controlEpoch or 0}
end
-- Freeze every executor-affecting field, not just the action name. References
-- stay server-side; opaque identity is stable only for this live session.
local function encodeOption(v,depth,seen,budget)
 budget.n=budget.n+1;if budget.n>160 or depth>5 then error('option too complex') end
 local k=type(v);local rt=typeof and typeof(v) or k
 if k=='string' then if #v>512 then error('option string too long') end;return 's'..#v..':'..v end
 if k=='number' then if not finite(v) then error('nonfinite option') end;return 'n'..string.format('%.17g',v) end
 if k=='boolean' then return v and 'true' or 'false' end
 if rt=='Vector3' then return 'v:'..string.format('%.17g,%.17g,%.17g',v.X,v.Y,v.Z) end
 if rt=='Instance' then return 'i:'..objectId(v) end
 if rt=='CFrame' then local a={v:GetComponents()};return 'c:'..encodeOption(a,depth+1,seen,budget) end
 if k~='table' then error('unsupported option value') end
 if v.identityKey or v.model or getmetatable(v) then return 'r:'..objectId(v)..':'..tostring(v.identityKey or '')..':'..tostring(v.bodyEpoch or '') end
 if seen[v] then error('cyclic option') end;seen[v]=true
 local rows={};for key,val in pairs(v) do
  if type(key)~='string' and type(key)~='number' then error('unsupported key') end
  rows[#rows+1]=encodeOption(key,depth+1,seen,budget)..'='..encodeOption(val,depth+1,seen,budget)
 end
 table.sort(rows);seen[v]=nil;return '{'..table.concat(rows,';')..'}'
end
local function describe(d)
 local copy={};for k,v in pairs(d) do if k~='weight' and k~='intentReason' then copy[k]=v end end
 local ok,frozen=pcall(encodeOption,copy,0,{}, {n=0});if not ok or #frozen>2400 then return nil end
 local target=d.resourceTarget or d.target or d.site or d.peer or (type(d.action)=='table' and d.action.position)
 local label=''
 if target then
  local rt=typeof and typeof(target) or type(target)
  if rt=='Vector3' then label=string.format('(%.1f, %.1f, %.1f)',target.X,target.Y,target.Z)
  elseif rt=='Instance' then label=target.Name
  elseif type(target)=='table' then label=tostring(target.identityKey or target.name or target.id or '') end
 end
 local parts={}
 -- Prioritize material, direction and exact quantity before general labels.
 -- Previously two opposite chest actions could look identical to the model.
 for _,k in ipairs({'direction','item','amount','targetQuantity','prerequisiteItem','kind','intentKind','workshopIndex','componentId','toolKind','recipe','seekResource','resource','op','supplyItem','role','gardenMode','fieldTrace','fieldSeedTrace','workTrace','lessonTechnique','lessonTeacher','lessonWitnessTick'}) do
  local v=d[k];if type(v)=='string' or type(v)=='number' then parts[#parts+1]=k..'='..tostring(v) end
 end
 if d.workshopExpansion then parts[#parts+1]='optional workshop expansion' end
 if d.forestryChoice then parts[#parts+1]=tostring(d.forestryReason or 'renew local timber') end
 if d.berryChoice then parts[#parts+1]='invest carried seed in local food supply' end
 if d.commissionFiber then parts[#parts+1]='gather=fiber' end
 if d.quarry then
  local q={'shallow quarry: exposed soil or stone from supported rim','face='..tostring(d.quarryResource or 'unobserved'),'tool='..tostring(d.quarryToolType or 'unknown')}
  if d.quarryToolId then q[#q+1]='artifact='..tostring(d.quarryToolId) end
  if d.quarryCell then q[#q+1]='cell='..tostring(d.quarryCell) end
  if d.quarryBatch then q[#q+1]='stoneTarget='..tostring(d.quarryTarget or 6) end
  -- All original preconditions remain frozen, even if display text is bounded.
  for i=#q,1,-1 do table.insert(parts,1,q[i]) end
 end
 if d.communityHearth then parts[#parts+1]='shared local warming point' end
 if d.hearthVisit then parts[#parts+1]='visit warming hearth for warmth/rest and possible voluntary discussion' end
 if d.domesticSupply or d.domesticFacility then parts[#parts+1]='residential=true' end
 return {action=d.type,target=(label~='' and label or table.concat(parts,', ')):sub(1,180),incarnation=tostring(d.componentIncarnation or (target and ((typeof and typeof(target)=='Instance') or type(target)=='table') and objectId(target)) or 'none'),preconditions=frozen,detail=table.concat(parts,', '):sub(1,360),choice=d}
end
-- Use scarce tutor turns for consequential alternatives. Ordinary residents
-- still evaluate every feasible choice locally; exact response validation is unchanged.
local consequential={furnish=true,gardenTend=true,craftFieldTool=true,craftPack=true,plantTree=true,sowBerry=true,construct=true,workshopBuild=true,homeSurvey=true,workSurvey=true,workshopSurvey=true,benchCraft=true,repairTool=true,trade=true,materialTrade=true,familyDecision=true,lesson=true,teach=true,experiment=true,reflectiveExperiment=true,gardenResearch=true,agricultureOffer=true,clearVegetation=true,maintainStructure=true}
function B.consequential(d)
 return consequential[d.type]==true or d.workTrace~=nil or d.fieldTrace~=nil or d.fieldSeedTrace~=nil or d.lessonTechnique~=nil or d.productionCost~=nil or d.commissionFiber~=nil
end
local function exactEligible(options,plannerOffers)
 local rows={};for _,d in ipairs(options) do if type(d.type)=='string' and finite(d.weight) and d.weight>0 then local r=describe(d);if r then rows[#rows+1]=r end end end
 if not plannerOffers then return rows end
 -- Independent ordinary planners can propose the same undertaking. Collapse
 -- only matching concrete descriptors AND identical non-weight fields.
 -- In particular, distinct tables are not merged by structural similarity.
 -- Keep conflicting groups intact, so strict ambiguity rejection still applies.
 local groups={};local order={}
 for _,r in ipairs(rows) do
  local g=groups[r.preconditions]
  if not g then g={first=r,best=r,rows={},conflict=false};groups[r.preconditions]=g;order[#order+1]=g end
  g.rows[#g.rows+1]=r
  local f=g.first
  if r.action~=f.action or r.target~=f.target or r.incarnation~=f.incarnation or r.detail~=f.detail then g.conflict=true end
  if r~=f and not g.conflict then
   for k,v in pairs(r.choice) do if k~='weight' then
    local original=f.choice[k]
    if (type(v)=='table' and not rawequal(v,original)) or (type(v)~='table' and v~=original) then g.conflict=true;break end
   end end
   if not g.conflict then for k in pairs(f.choice) do if k~='weight' and r.choice[k]==nil then g.conflict=true;break end end end
  end
  if r.choice.weight>g.best.choice.weight then g.best=r end
 end
 local canonical={}
 for _,g in ipairs(order) do
  if g.conflict then for _,r in ipairs(g.rows) do canonical[#canonical+1]=r end
  else canonical[#canonical+1]=g.best end
 end
 return canonical
end
-- Use prior eligibility only for ranking. Authority always comes from fresh options.
local history=setmetatable({},{__mode="k"})
local function rankOffers(p,rows,tick)
 local prev=history[p]
 local now={body=p.bodyEpoch,control=p.controlEpoch,tick=tick,keys={}}
 local recent=prev and prev.body==now.body and prev.control==now.control and tick>=prev.tick and tick-prev.tick<=240
 for _,r in ipairs(rows) do
  local since=recent and prev.keys[r.preconditions] or tick
  now.keys[r.preconditions]=since
  r.stable=tick-since>=15
 end
 history[p]=now
end
local function exactOffer(options,p,tick,eligible)
 local rows=eligible or exactEligible(options);local selected={};local counts={}
 for _,r in ipairs(rows) do local key=r.preconditions;counts[key]=(counts[key] or 0)+1 end
 for _,r in ipairs(rows) do if counts[r.preconditions]==1 then selected[#selected+1]=r end end
 table.sort(selected,function(a,b) if a.choice.weight==b.choice.weight then return a.preconditions<b.preconditions end;return a.choice.weight>b.choice.weight end)
 -- Keep the highest-weight eligible concrete option in each action family
 -- before filling remaining slots with alternatives. The twelve-token bound
 -- and final exact revalidation remain unchanged. No category is executed
 -- merely because it is represented; when >12 families, weight decides.
 -- A tutor reply can arrive after a short gather or walk has already finished.
 -- Prefer projects of different kinds, without selecting an action for the resident.
 -- Keep the original range when there is only one kind of project available.
 local projects,stable={},{}
 local function varied(list)
  for i=2,#list do if list[i].action~=list[1].action then return true end end
  return false
 end
 for _,r in ipairs(selected) do
  if B.consequential(r.choice) then
   projects[#projects+1]=r
   if r.stable then stable[#stable+1]=r end
  end
 end
 if varied(stable) then selected=stable elseif varied(projects) then selected=projects end
 local limit=p.soul and 20 or 12 -- bridge accepts at most 20 exact offers
 if #selected>limit then
  local picked,used,families={},{},{}
  for i,r in ipairs(selected) do
   if not families[r.action] then picked[#picked+1]=r;used[i]=true;families[r.action]=true;if #picked==limit then break end end
  end
  if #picked<limit then for i,r in ipairs(selected) do if not used[i] then picked[#picked+1]=r;if #picked==limit then break end end end end
  table.sort(picked,function(a,b) if a.choice.weight==b.choice.weight then return a.preconditions<b.preconditions end;return a.choice.weight>b.choice.weight end)
  selected=picked
 end
 if #selected<1 then return nil end
 local reg,offers=Exact.freeze(exactScope(p),selected,tick,tick+2400,function()return exactId('o') end)
 local visible={};for i,o in ipairs(offers) do visible[i]={token=o.token,action=o.action,target=o.target,incarnation=o.incarnation,detail=selected[i].detail,priority=selected[i].choice.weight} end
 return reg,visible
end
local function queueExact(meta,kind,tick,reason)
 if not meta or meta.terminal then return end
 if #exactQueue>=1024 then B.stats.exactReceiptOverflow=(B.stats.exactReceiptOverflow or 0)+1;meta.terminal=true;return end
 meta.seq=meta.seq+1
 exactQueue[#exactQueue+1]={schema='heelkawn.receipt/1',event=B.session()..':'..exactId('e'),proposal=meta.proposal,scope=meta.scope,option=meta.token,seq=meta.seq,tick=tick,kind=kind,reason=reason:sub(1,150)}
 if kind~='bound' and kind~='entered' then meta.terminal=true end
 B.stats.exactQueued=#exactQueue
end
local function scope(p)
 return {worldRun=sessionId or 'not_yet_assigned',actor=p.identityKey or p.name or 'unknown',bodyEpoch=p.bodyEpoch or 0,controlEpoch=p.controlEpoch or 0}
end
local function option(d,i,token)
 local o={ordinal=i,token=token,action=d.type,weight=d.weight,kind=d.kind,intent=d.intentKind,componentId=d.componentId,incarnation=d.componentIncarnation,seekResource=d.seekResource}
 if typeof(d.target)=='Vector3' then o.target={x=d.target.X,y=d.target.Y,z=d.target.Z} end
 return o
end
local function optionsCopy(options,prefix)
 local rows={};local omitted=0
 for i,d in ipairs(options) do if finite(d.weight) and d.weight>0 then if #rows<64 then rows[#rows+1]=option(d,i,prefix..':'..i) else omitted=omitted+1 end end end
 return rows,omitted
end
function S.request(p,row,options,tick)
 S.requestSerial=S.requestSerial+1;local id='observation:'..S.requestSerial;row.shadowId=id;row.shadowScope=scope(p)
 local rows=row.offers or {};emit('requested',tick,row.shadowScope,{observation=id,mode='exact_option',options=rows,omitted=math.max(0,#options-#rows)})
end
function S.response(row,result,valid,tick,elapsed)
 if not row.shadowId then return end
 local d={observation=row.shadowId,seconds=elapsed,valid=valid,proposal=type(result)=='table' and result.proposal or nil,focus=type(result)=='table' and result.focus or nil,exactToken=type(result)=='table' and result.exactToken or nil}
 if not valid then d.reason=type(result)=='table' and tostring(result.error or 'invalid or superseded response'):sub(1,220) or 'request failed' end
 S.latencies[#S.latencies+1]=elapsed;if #S.latencies>256 then table.remove(S.latencies,1) end
 d.observedTick=tick;emit(valid and 'generated' or 'response_unavailable',S.lastTick or tick,row.shadowScope,d)
end
function S.attachRejected(p,tick,proposal) local row=advisory[p];if row and row.binding and row.binding.proposal==proposal then queueExact(row.binding,'rejected',tick,'task binding declined');row.binding=nil end;emit('not_applied',tick,scope(p),{proposal=proposal,reason='legacy attachDecision declined'}) end
function S.rejected(row,tick,proposal,reason)
 if row.shadowId then
  local why=reason or 'exact feasibility or freshness check failed'
  S.rejections=S.rejections or {};local n=0;for _ in pairs(S.rejections) do n+=1 end
  local key=string.sub(tostring(why),1,120);if not S.rejections[key] and n>=24 then key='other' end
  S.rejections[key]=(S.rejections[key] or 0)+1
  emit('not_applied',tick,row.shadowScope,{observation=row.shadowId,proposal=proposal,reason=why})
 end
end
local function closeTask(p,a,tick,reason,explicit)
 if not a then return end
 local status=a.outcome~=nil and 'observed_outcome_then_end' or explicit and 'interrupted' or 'terminal_unknown'
 emit(status,tick,a.scope,{proposal=a.proposal,taskId=a.id,reason=reason,phase=a.phase,phaseTicks=a.phaseTicks,activityCounts=a.activityCounts,motion=a.motion,lastFact=a.lastFact,observed=a.outcome})
 if a.exact then
  if a.outcome~=nil then reason=(a.outcome and "work succeeded, " or "work failed, ")..reason end
  queueExact(a.exact,explicit and a.outcome==nil and 'interrupted' or 'unknown',tick,reason)
 end
 S.active[p]=nil
end
function S.bind(p,t,proposal,selected,options,tick)
 if not t then return end
 if S.active[p] then closeTask(p,S.active[p],tick,'new binding replaced tracked task',false) end
 S.taskSerial=S.taskSerial+1;local id='task:'..S.taskSerial;local row=advisory[p];local prefix=id..':host';local actual
 for i,d in ipairs(options or {}) do if d==selected then actual=option(d,i,prefix..':'..i);break end end
 local a={id=id,task=t,body=p.model,scope=scope(p),proposal=proposal,phaseTicks={},started=false,exact=t.genesisExact}
 S.active[p]=a
 emit('bound',tick,a.scope,{proposal=proposal,taskId=id,observation=row and row.shadowId,mode=t.genesisExact and 'exact_option' or 'legacy_category_advisory',exactToken=t.genesisExact and t.genesisExact.token,hostOption=actual,action=t.type})
end
function S.phase(p,t)
 if p.navigationState=='budget_wait' or (t.navigationDeferredTick and S.lastTick and S.lastTick-t.navigationDeferredTick<=8) then return 'computational_wait' end
 if p.navigationState=='retry_wait' then return 'route_retry_wait' end
 if t.foodReserve or t.supplyReserve or t.storageSurvey or t.resourceApproach then return 'material_fetch_or_resource_approach' end
 if t.placementApproach or t.workApproach then return 'placement_approach' end
 if p.moveTarget or p.navigationState=='active_route' or p.navigationState=='direct_travel' then return 'physical_travel' end
 return 'executor_other_or_work' -- no claim that work physically occurred
end
function S.sample(p,t,tick)
 scount('executor_samples')
 local a=S.active[p];if not a or a.task~=t or (a.exact and not a.exact.entered) then return end
 if not a.started then a.started=true;emit('executor_entered',tick,a.scope,{proposal=a.proposal,taskId=a.id}) end
 local m=p.motionSample;if m and m.task==t then a.motion={travelCommandTicks=m.travelTicks,stationaryCommandTicks=m.stalledTravelTicks,routeWaitTicks=m.routeWaitTicks} end
 local phase=S.phase(p,t);a.phaseTicks[phase]=(a.phaseTicks[phase] or 0)+1
 if a.phase~=phase then a.phase=phase;emit('phase',tick,a.scope,{proposal=a.proposal,taskId=a.id,phase=phase}) end
end
function S.activity(p,t,tick,phase,detail)
 local a=S.active[p];if not a or a.task~=t then return end
 if a.activityTick~=tick or a.activityPhase~=phase then
  a.activityTick=tick;a.activityPhase=phase
  a.activityCounts=a.activityCounts or {};a.activityCounts[phase]=(a.activityCounts[phase] or 0)+1
  if a.lastActivity~=phase then a.lastActivity=phase;emit('executor_activity',tick,a.scope,{proposal=a.proposal,taskId=a.id,phase=phase,detail=detail}) end
 end
end
function S.fact(p,t,tick,kind,c,success,progress)
 local a=S.active[p];if not a or a.task~=t then return end
 local d={proposal=a.proposal,taskId=a.id,action=t.type,componentId=c.id,incarnation=c.incarnation,kind=kind,success=success,progress=progress}
 a.lastFact=d;emit('executor_fact',tick,a.scope,d)
end
function S.workEvidence(p,t,tick,action,success,stage)
 local a=S.active[p];if a and a.task==t then emit('work_evidence',tick,a.scope,{proposal=a.proposal,taskId=a.id,action=action,success=success,stage=stage,semantics='legacy observation; not necessarily terminal'}) end
end
function S.outcome(p,t,success,tick)
 local a=S.active[p];if not a or a.task~=t or a.outcome~=nil then return end
 a.outcome=success;emit('legacy_outcome',tick,a.scope,{proposal=a.proposal,taskId=a.id,success=success,semantics='existing work evidence boolean; not verified purpose or causal prediction'})
end
function S.transition(p,t,tick,reason,explicit)
 scount('transition_hooks')
 local a=S.active[p];if a and a.task==t then closeTask(p,a,tick,reason,explicit) end
end
local answered={}
local function reportReview(row,state)
 local r=answered[row.identity]
 if r and r.id==row.proposal then r.review=state end
end
function S.sweep(people,tick)
 S.lastTick=tick
 for p,row in pairs(advisory) do
  if row.focus and (not p.alive or p.isPlayer or p.model~=row.body or (p.bodyEpoch or 0)~=row.bodyEpoch or (p.controlEpoch or 0)~=row.epoch or tick>row.registry.expires or (row.recheckUntil and tick>row.recheckUntil) or os.clock()-row.completed>60 or os.clock()-row.started>300) then
   local reason=not p.alive and 'resident no longer alive' or p.isPlayer and 'resident now player-controlled' or p.model~=row.body and 'body changed' or (p.bodyEpoch or 0)~=row.bodyEpoch and 'body epoch changed' or (p.controlEpoch or 0)~=row.epoch and 'control epoch changed' or tick>row.registry.expires and 'offer expired before binding' or (row.recheckUntil and tick>row.recheckUntil) and 'recheck expired' or os.clock()-row.completed>60 and 'response expired' or 'request exceeded 300-second selection freshness'
   reportReview(row,'expired')
   queueExact({proposal=row.proposal,token=row.token,scope=row.registry.scope,seq=0},'rejected',tick,reason);S.rejected(row,tick,row.proposal,reason);row.focus=nil;B.stats.discarded=B.stats.discarded+1
   if B.proposalStatus then pcall(B.proposalStatus,row.proposal,'Not applied: '..reason) end
  end
 end
 if not S.enabled then return end
 if not S.lastFlush or os.clock()-S.lastFlush>=5 then S.lastFlush=os.clock();B.flushExact() end
 local present={};for _,p in ipairs(people) do present[p]=true end
 for p,a in pairs(S.active) do
  if not present[p] or not p.alive then closeTask(p,a,tick,'resident absent or dead',true)
  elseif p.model~=a.body or (p.bodyEpoch or 0)~=a.scope.bodyEpoch or (p.controlEpoch or 0)~=a.scope.controlEpoch or p.isPlayer then closeTask(p,a,tick,'body or control changed',true)
  elseif p.task~=a.task then closeTask(p,a,tick,'task changed outside observed transition',false) end
 end
end
function B.shadowCall(name,...)
 if not S.enabled and name~='sweep' then return end
 local at=os.clock();local ok=pcall(S[name],...);local ms=(os.clock()-at)*1000;S.callCount=(S.callCount or 0)+1;S.callMs=(S.callMs or 0)+ms;S.maxCallMs=math.max(S.maxCallMs or 0,ms);if not ok then S.errors=S.errors+1 end
end
function B.shadowReport(includeEvents)
 local rows={};if includeEvents then for i=1,S.size do rows[i]=S.ring[(S.head+i-2)%S.capacity+1] end end
 local times=table.clone(S.latencies);table.sort(times);local active={}
 for _,a in pairs(S.active) do active[#active+1]={scope=a.scope,proposal=a.proposal,taskId=a.id,phase=a.phase,phaseTicks=a.phaseTicks,activityCounts=a.activityCounts,motion=a.motion,lastFact=a.lastFact,observed=a.outcome,started=a.started} end
 return {schema='heelkawn.shadow/1',enabled=S.enabled,retained=S.size,capacity=S.capacity,errors=S.errors,callCount=S.callCount or 0,callMs=S.callMs or 0,maxCallMs=S.maxCallMs or 0,counts=table.clone(S.counts),rejectionReasons=table.clone(S.rejections or {}),active=active,latencySamples=#times,requestRoundTripP50=times[math.ceil(#times*.5)],requestRoundTripP95=times[math.ceil(#times*.95)],events=rows,note='Volatile diagnostics; request wall time includes transport and inference. Legacy category advice only. Missing terminal evidence remains unknown. Not durable or typed prediction validation.'}
end

-- Keep the turn history even while someone is travelling. A resident
-- who has never received a turn wins over repeat requests when both wait.
local turnAt=setmetatable({},{__mode="k"})

function B.audit(roster,page,tick)
 local a={type="worldAudit",tick=tick,rows={},total=0,actions=0,started=0,observed=0,letters=0}
 a.minds={};a.liveMinds={}
 a.guidance=B.resident and B.resident.adviceCounts or nil
 a.runner=B.stats.activeKind and (tostring(B.stats.activeKind).."  "..math.floor(os.clock()-(B.stats.activeSince or os.clock())).."s") or "idle"
 if game:GetService("Workspace"):GetAttribute("HeelKawnGenesisModel")==false then a.runner="disabled" end
 if B.resident and not B.resident.tutor then a.runner="optional • off" elseif B.offline then a.runner="paused" end
 a.deferred=B.stats.deferred or 0;a.recovered=B.stats.recovered or 0
 a.failed=B.stats.failed or 0;a.discarded=B.stats.discarded or 0
 local living={}
 for _,p in ipairs(roster) do
  if p.alive and not p.isPlayer then
   living[#living+1]=p
   local r=answered[p.identityKey] or {}
   if r.action then a.actions=a.actions+1 end
   if r.everStarted then a.started=a.started+1 end
   if r.everObserved then a.observed=a.observed+1 end
   if r.letter then a.letters=a.letters+1 end
  end
 end
 a.total=#living;a.pages=math.max(1,math.ceil(a.total/8));a.page=math.clamp(page,1,a.pages)
 for i=(a.page-1)*8+1,math.min(a.page*8,a.total) do
  local p=living[i];local r=answered[p.identityKey] or {}
  local choice=p.task and p.task.type or p.observedDecision and p.observedDecision.selected or p.soul and p.soul.mode or "idle"
  if B.resident then table.insert(a.minds,B.resident.audit(p,choice));table.insert(a.liveMinds,B.resident.view(p,choice,tick)) end
  local req=advisory[p]
  a.rows[#a.rows+1]={tostring(p.identityKey or p.name),tostring(choice),r.action or (req and req.pending and "requesting" or req and req.missed and "no valid reply" or "waiting"),r.entry or r.review or "–",r.outcome or "–",r.letter or "–"}
 end
 return a
end
function B.reply(p,result,tick,kind)
 if not p or not p.identityKey or type(result)~="table" or result.unavailable or type(result.traceId)~="string" or #result.traceId~=32 then return end
 local r=answered[p.identityKey] or {};answered[p.identityKey]=r
 if kind=="action" then
  r.action=tostring(result.focus).."  #"..string.sub(result.traceId,1,7)
  r.id=result.proposal;r.entry=nil;r.outcome=nil;r.started=nil;r.review="review"
 elseif kind=="letter" then r.letter="t"..tostring(tick) end
 game:GetService("Workspace"):SetAttribute("HKLastMind",p.name.."  /  "..kind.."  /  tick "..tick)
end
function B.coverage(roster)
 local total,n=0,0;local alive={}
 for _,p in ipairs(roster) do
  if p.identityKey and p.alive then alive[p.identityKey]=true end
  if p.alive and not p.isPlayer and p.identityKey and p.model then
   total=total+1
   if answered[p.identityKey] then n=n+1 end
  end
 end
 local w=game:GetService("Workspace")
 for key in pairs(answered) do if not alive[key] then answered[key]=nil end end
 w:SetAttribute("HKResponses",n);w:SetAttribute("HKEligible",total)
end
function B.fairTurn(p,now)
 -- Only consider recent demand. Never block the simulation or wait for an absent resident.
 for other,entry in pairs(demand) do
  if now-entry.seen>5 or not other.alive or other.isPlayer then demand[other]=nil end
 end
 local entry=demand[p] or {since=now};entry.seen=now;demand[p]=entry
 -- Oldest recent demand wins, deterministic identity tie-break. No stored action
 -- offers or execution queue; an absent candidate expires within five seconds.
 for other,r in pairs(demand) do
  local earlier=(turnAt[other] or -1)<(turnAt[p] or -1)
  local tied=turnAt[other]==turnAt[p]
  if other~=p and (earlier or tied and (r.since<entry.since or r.since==entry.since and tostring(other.identityKey)<tostring(p.identityKey))) then return false end
 end
 return true
end
function B.session()
 if not sessionId then sessionId=game:GetService('HttpService'):GenerateGUID(false):gsub('-',''):lower() end
 return sessionId
end
-- HK257J: server-generated provenance. A restored copy always forks; never
-- resume a prior run's receipt scope. No claim of authenticated or durable mutation storage.
local hostContext
local function hostGuid(v)
 return type(v)=='string' and #v==32 and v:match('^[0-9a-f]+$')~=nil
end
local function hostTick(v) return type(v)=='number' and v>=0 and v<10^12 and v%1==0 end
local function hostValidate(c,at,checkpoint)
 if type(c)~='table' or c.schema~='heelkawn.host-context/1' then return false end
 if not hostGuid(c.world) or not hostGuid(c.branch) or not hostGuid(c.run) or c.world==c.branch or c.world==c.run or c.branch==c.run then return false end
 if c.snapshotStorage~='unavailable' and c.snapshotStorage~='available_not_verified' then return false end
 if c.mutationJournal~='unavailable' then return false end
 local allowed={schema=true,world=true,branch=true,run=true,origin=true,snapshotStorage=true,mutationJournal=true}
 if checkpoint then allowed.checkpointTick=true; if c.checkpointTick~=at then return false end end
 if c.origin=='fork' or c.origin=='legacy_restore' then
  allowed.restoredTick=true; if not hostTick(c.restoredTick) or c.restoredTick>at then return false end
 elseif c.origin~='fresh' then return false end
 if c.origin=='fork' then
  allowed.parentBranch=true; allowed.parentRun=true
  if not hostGuid(c.parentBranch) or not hostGuid(c.parentRun) or c.parentBranch==c.parentRun then return false end
  for _,id in ipairs({c.world,c.branch,c.run}) do if id==c.parentBranch or id==c.parentRun then return false end end
 end
 for k in pairs(c) do if not allowed[k] then return false end end
 return true
end
function B.beginHost(saved,snapshotAvailable)
 assert(not hostContext,'Host context already initialized; restart to restore another world')
 assert(type(snapshotAvailable)=='boolean','Unknown snapshot capability')
 local old,at
 if saved~=nil then
  assert(type(saved)=='table','Invalid restore source')
  at=saved.simTick or (saved.time and saved.time.tick) or 0
  assert(hostTick(at),'Invalid restore tick')
  old=saved.hostLineage
  if old~=nil then assert(hostValidate(old,at,true),'Invalid saved host lineage') end
 end
 local function guid() return game:GetService('HttpService'):GenerateGUID(false):gsub('-',''):lower() end
 local c={schema='heelkawn.host-context/1',world=old and old.world or guid(),branch=guid(),run=B.session(),origin=old and 'fork' or saved and 'legacy_restore' or 'fresh',snapshotStorage=snapshotAvailable and 'available_not_verified' or 'unavailable',mutationJournal='unavailable'}
 if saved then c.restoredTick=at end
 if old then c.parentBranch=old.branch;c.parentRun=old.run end
 assert(hostValidate(c,at or 0,false),'Invalid generated host lineage')
 hostContext=c
 return table.clone(c)
end
function B.hostContext() return hostContext and table.clone(hostContext) or nil end
function B.hostCheckpoint(tick)
 local c=B.hostContext();assert(c and hostTick(tick) and hostValidate(c,tick,false),'Host checkpoint unavailable')
 c.checkpointTick=tick;return c
end
function B.hostObservation(snapshot)
 if not hostContext or snapshot.worldSession~=hostContext.run or not hostTick(snapshot.tick) or not hostValidate(hostContext,snapshot.tick,false) then return nil end
 local out=table.clone(snapshot);out.hostContext=B.hostContext();return out
end
function B.available(kind)
 local connection=workspace:GetAttribute("HKQwenConnectionState")
 if connection=="hold" or connection=="connecting" then
  if B.probeConnection then B.probeConnection() end
  return false
 end
 if B.resident and (B.offline or not B.resident.tutor) then return false end
 if os.clock()<(B.cooldownUntil or 0) then return false end
 local w=game:GetService("Workspace")
 if kind~="meeting" and (w:GetAttribute("HearthSaving") or os.clock()<(w:GetAttribute("HearthReliefUntil") or 0)) then return false end
 return not busy and (kind=='meeting' or (not B.meetingActive and os.clock()>=(B.meetingWantedUntil or 0))) and (kind=='meeting' or kind~=lastKind or os.clock()-lastRelease>=2) end
function B.reserve(kind) if not B.available(kind) then return false end;busy=true;lastKind=kind;B.stats.activeKind=kind;B.stats.activeSince=os.clock();return true end
function B.release() busy=false;lastRelease=os.clock();B.stats.activeKind=nil;B.stats.activeSince=nil end
function B.enabled()
 if B.resident and (B.offline or not B.resident.tutor) then return false end
 local w=game:GetService("Workspace")
 if w:GetAttribute("HearthResting")==true or os.clock()<(w:GetAttribute("HearthInferenceAfter") or 0) then return false end
 return game:GetService('RunService'):IsStudio() and #game:GetService('Players'):GetPlayers()==1 and game:GetService('Workspace'):GetAttribute('HeelKawnGenesisModel')~=false
end
-- Only the launcher configures an optional HTTPS endpoint. Never publish that temporary place.
local relayUrl = ""
local relayToken = ""
local function studioSocket(http)
 local ok,ws=pcall(function()return http:CreateWebStreamClient(Enum.WebStreamClientType.WebSocket,{Url='ws://localhost:8767'})end)
 if not ok then return nil,tostring(ws) end
 local err,closed,reply,waiting=nil,false,nil,nil
 local links={}
 local function close()
  for _,c in ipairs(links) do c:Disconnect() end
  pcall(function()ws:Close()end)
 end
 links[#links+1]=ws.Error:Connect(function(_,e)err=tostring(e)end)
 links[#links+1]=ws.Closed:Connect(function()closed=true end)
 links[#links+1]=ws.MessageReceived:Connect(function(raw)
  local good,r=pcall(function()return http:JSONDecode(raw)end)
  if good and type(r)=='table' and r.id==waiting and type(r.result)=='table' then reply=r.result end
 end)
 local deadline=os.clock()+8
 while ws.ConnectionState~=Enum.WebStreamClientState.Open and not err and not closed and os.clock()<deadline do task.wait(.1) end
 if ws.ConnectionState~=Enum.WebStreamClientState.Open or err or closed then close();return nil,err or 'Studio WebSocket connection unavailable' end
 local function post(path,data)
  waiting=http:GenerateGUID(false);reply=nil
  local sent,e=pcall(function()ws:Send(http:JSONEncode({id=waiting,path=path,data=data,run=B.playRun}))end)
  if not sent then return nil,tostring(e) end
  local untilTime=os.clock()+10
  while not reply and not err and not closed and os.clock()<untilTime do task.wait(.1) end
  if not reply then return nil,err or 'Studio WebSocket response unavailable' end
  local r=reply;waiting=nil;return r
 end
 local hello,e=post('hello',{})
 if not hello or hello.ready~=true or hello.protocol~=242 or hello.exactDecision~=true then close();return nil,e or 'Incompatible Studio WebSocket bridge' end
 if hello.connectionState then
  workspace:SetAttribute("HKQwenConnectionState",hello.connectionState)
  workspace:SetAttribute("HKQwenConnectionError",hello.connectionError)
 end
 return {post=post,close=close}
end
local nextProbe=0
function B.probeConnection()
 if relayUrl~="" or os.clock()<nextProbe then return end
 nextProbe=os.clock()+12
 task.spawn(function()
  local transport=studioSocket(game:GetService("HttpService"))
  if transport then transport.close() end
 end)
end
-- HK374: forward measured startup stage timing to the launcher console.
-- Reporting only. It requests no inference, opens no model job and changes no
-- world, save or resident state. A missing or refused bridge is ignored.
function B.reportStartup(payload)
 task.spawn(function()
  local ok,transport=pcall(studioSocket,game:GetService('HttpService'))
  if not ok or not transport then return end
  pcall(function() transport.post('startup',payload) end)
  pcall(function() transport.close() end)
 end)
end
-- HK340 manual reconnect: clears cooldown/hold state and probes immediately.
-- Triggered from the title-screen reconnect button via the qwenReconnect action.
function B.reconnect()
 nextProbe=0;B.cooldownUntil=nil;B.lastProblem=nil
 workspace:SetAttribute("HKQwenConnectionState","connecting")
 workspace:SetAttribute("HKQwenConnectionError",nil)
 workspace:SetAttribute("HKModelError",nil)
 task.spawn(function()
  local transport=studioSocket(game:GetService("HttpService"))
  if transport then transport.close() end
 end)
end
function B.request(kind,snapshot)
 if game:GetService("Workspace"):GetAttribute("HeelKawnQualificationNoInference")==true then return {unavailable=true,error="Isolated no-inference qualification"} end
 if kind~='receipt' then snapshot=B.hostObservation(snapshot); if not snapshot then return {unavailable=true,error='Host lineage unavailable or mismatched'} end end
 local http=game:GetService('HttpService')
 local function note(msg)
  pcall(function() game:GetService('Workspace'):SetAttribute('HeelKawnGenesisConnection',msg) end)
 end
 local transport,wsError
 if relayUrl=='' then transport,wsError=studioSocket(http) end
 local function close() if transport then transport.close() end end
 local function fail(msg)
  close();msg=string.sub(tostring(msg or 'Unknown bridge failure'),1,220)
  note(msg)
  B.lastProblem=msg
  local why=msg:lower()
  if B.resident and (why:find("on hold",1,true) or why:find("uncertain",1,true) or why:find("terminal completion",1,true)) then
   workspace:SetAttribute("HKQwenConnectionState","hold")
   workspace:SetAttribute("HKQwenConnectionError",msg)
  end
  B.cooldownUntil=os.clock()+(msg:lower():find("hold",1,true) and 45 or 7)
  workspace:SetAttribute("HKModelError",msg)
  return {unavailable=true,error=msg}
 end
 local host='http://127.0.0.1:8766'
 if relayUrl~='' then host=relayUrl end
 local function post(path,data)
  if transport then return transport.post(path,data) end
  if B.playRun and relayUrl=="" then return nil,wsError or "Waiting for local tutor" end
  local function send()
   local headers={['Content-Type']='application/json'}
   if relayUrl~='' then headers.Authorization='Bearer '..relayToken end
   return http:RequestAsync({Url=host..'/'..path,Method='POST',Headers=headers,Body=http:JSONEncode(data)})
  end
  local ok,result=pcall(send)
  if not ok then return nil,tostring(result)..(wsError and (' | WebSocket: '..wsError) or '') end
  local decoded,r=pcall(function()return http:JSONDecode(result.Body)end)
  if not result.Success then return nil,(decoded and type(r)=='table' and r.error) or ('Bridge HTTP '..tostring(result.StatusCode)) end
  if not decoded or type(r)~='table' then return nil,'Invalid bridge JSON' end
  return r
 end
 if kind=='receipt' then
  local result,err=post('receipt',{events=snapshot});close();return result or {unavailable=true,error=err}
 end
 local start,err=post('submit',{kind=kind,record=snapshot})
 if not start then return fail(err) end
 if start.busy==true then return fail(start.error or 'Model busy') end
 if type(start.job)~='string' then return fail(start.error or 'Bridge did not accept request') end
 note('Qwen inference pending')
 local deadline=os.clock()+300
 while os.clock()<deadline do
  task.wait(1)
  local r,e=post('poll',{job=start.job})
  if not r and transport and relayUrl=="" then
   -- Recover a lost response by polling the same job. Never submit a second inference.
   transport.close();transport=nil
   note("Reconnecting to the pending Qwen job")
   transport,wsError=studioSocket(http)
   r,e=post("poll",{job=start.job})
  end
  if not r then return fail(e) end
  if r.pending~=true then
   if r.unavailable then return fail(r.error or 'Bridge job unavailable') end
   close();B.lastProblem=nil;B.cooldownUntil=nil;workspace:SetAttribute('HKModelError',nil);workspace:SetAttribute('HKQwenConnectionState','ready');workspace:SetAttribute('HKQwenConnectionError',nil);note('Qwen response received');return r
  end
 end
 return fail('Qwen inference exceeded the 300-second polling budget')
end
local function signature(p)
 local n=p.needs or {}; local function band(v) return finite(v) and math.floor(v*5) or -1 end
 return table.concat({band(n.hunger),band(n.energy),band(n.warmth)},':')
end
local function validId(s) return type(s)=='string' and #s==32 and s:match('^[0-9a-f]+$')~=nil end
local function receipt(p,row)
 local s=B.state(p)
 if s.receiptSession~=sessionId then s.receiptSession=sessionId;s.actionReceipts={} end
 if type(s.actionReceipts)~='table' then s.actionReceipts={} end
 table.insert(s.actionReceipts,row);if #s.actionReceipts>24 then table.remove(s.actionReceipts,1) end
end
function B.receipts(p)
 local s=p.spark and p.spark.genesis;local rows={}
 if s and s.receiptSession==B.session() and type(s.actionReceipts)=='table' then
  for _,r in ipairs(s.actionReceipts) do if type(r)=='table' then rows[#rows+1]=table.clone(r) end end
 end
 return rows
end
function B.flushExact()
 if exactSync or #exactQueue==0 then return end
 exactSync=true;local batch={};for i=1,math.min(20,#exactQueue) do batch[i]=exactQueue[i] end
 task.spawn(function()
  local ok,r=pcall(B.request,'receipt',batch)
  if ok and type(r)=='table' and type(r.acked)=='table' then
   local sent={};for _,event in ipairs(batch) do sent[event.event]=true end
   local ids={};for _,id in ipairs(r.acked) do if type(id)=='string' and sent[id] then ids[id]=true end end
   for i=#exactQueue,1,-1 do if ids[exactQueue[i].event] then table.remove(exactQueue,i);B.stats.exactAcked=(B.stats.exactAcked or 0)+1 end end
  end
  B.stats.exactQueued=#exactQueue;B.stats.exactReceiptError=ok and type(r)=='table' and r.error or (not ok and tostring(r) or nil);exactSync=false
 end)
end
function B.enterExact(p,t,tick)
 local m=t.genesisExact;if not m then return true end;if m.terminal then return false end
 local live=exactScope(p);local same=true;for k,v in pairs(m.scope) do if live[k]~=v then same=false end end
 if not same or p.isPlayer or p.alive~=true or p.model~=m.body or (not m.entered and tick>m.expires) then
  queueExact(m,'interrupted',tick,'scope changed or exact entry expired');return false
 end
 if not m.entered and t.resourceTarget and typeof and typeof(t.resourceTarget)=='Instance' and not t.resourceTarget.Parent then queueExact(m,'interrupted',tick,'offered resource target removed before entry');return false end
 if not m.entered then
  local r=answered[p.identityKey]
  if r and r.id==m.proposal then r.entry=t.type.."  t"..tostring(tick);r.started=m.proposal;r.everStarted=true end
  m.entered=true;queueExact(m,'entered',tick,'actual executor dispatcher entered');B.stats.exactEntered=(B.stats.exactEntered or 0)+1 end
 return true
end
function B.attachDecision(p,t,proposal,action,tick)
 if type(t)~='table' or t.type~=action or not validId(proposal) or p.isPlayer then return false end
 t.genesisProposal={id=proposal,action=action,epoch=p.controlEpoch or 0,bodyEpoch=p.bodyEpoch or 0,session=B.session()}
 local row=advisory[p];local m=row and row.binding
 if m and m.proposal==proposal and row.goal then
  B.state(p).intention={proposal=proposal,action=action,goal=row.goal,prediction=row.prediction,tick=tick}
 end
 if m and m.proposal==proposal then row.binding=nil;t.genesisExact=m;queueExact(m,'bound',tick,'live exact option selected');B.stats.exactBound=(B.stats.exactBound or 0)+1 end
 receipt(p,{kind='applied',proposal=proposal,action=action,tick=tick});B.stats.applied=B.stats.applied+1;if B.proposalStatus then pcall(B.proposalStatus,proposal,'Applied at tick '..tostring(tick)..'; outcome not confirmed') end;return true
end
function B.receiptOutcome(p,action,success,tick)
 local t=p.task;local r=t and t.genesisProposal
 if not r or r.done or r.session~=sessionId or r.action~=action or t.type~=action or p.isPlayer or r.epoch~=(p.controlEpoch or 0) or r.bodyEpoch~=(p.bodyEpoch or 0) then return end
 -- A pre-entry failure is not an observed result of an exact model choice.
 if t.genesisExact and not t.genesisExact.entered then return end
 local history=answered[p.identityKey]
 if history and history.started==r.id and t.genesisExact then history.everObserved=true;history.outcome=(success and "OK " or "Failed ")..action.."  t"..tostring(tick) end
 B.shadowCall("outcome",p,t,success,tick);r.done=true;receipt(p,{kind='outcome',proposal=r.id,action=action,tick=tick,success=success});if B.proposalStatus then pcall(B.proposalStatus,r.id,(success and 'Observed success' or 'Observed failure')..' at tick '..tostring(tick)) end
end
function B.modelChoice(options,focus)
 if type(focus)~='string' then return nil end
 local best,total=nil,0
 for _,d in ipairs(options) do
  if finite(d.weight) and d.weight>0 then
   total=total+d.weight
   if d.type==focus and (not best or d.weight>best.weight) then best=d end
  end
 end
 return best,total
end
function B.reflection(p,id)
 local row=advisory[p]
 if row and row.proposal==id then return row.reflection end
end
function B.waitingFor(p)
 local row=advisory[p]
 if B.resident and (B.offline or not B.resident.tutor or (row and row.pending and os.clock()-row.started>12)) then return false end
 return row and (row.pending or row.focus)
end
function B.pendingReview(p,tick,weather)
 local row=advisory[p];local now=os.clock()
 if not row or row.focus==nil then return false,'no pending response' end
 if row.identity~=p.identityKey or row.epoch~=(p.controlEpoch or 0) or row.bodyEpoch~=(p.bodyEpoch or 0) or row.body~=p.model then return false,'resident identity or control changed' end
 if row.recheckUntil and tick>row.recheckUntil then return false,'recheck expired' end
 if tick<row.tick or tick-row.tick>2400 then return false,'observation tick expired' end
 if now-row.started>300 then return false,'request exceeded 300-second selection freshness' end
 if now-row.completed>60 then return false,'response not selected within 60 seconds' end
 if row.signature~=signature(p) then
  -- Small changes within safe elective conditions need not discard a completed answer.
  -- The exact current option must still resolve, and any material deterioration rejects.
  local n=p.needs or {};local old=row.needs
  if not old or not finite(n.hunger) or not finite(n.energy) or not finite(n.warmth) or n.hunger<.55 or n.energy<.35 or n.warmth<.35 or old.hunger-n.hunger>.15 or old.energy-n.energy>.15 or old.warmth-n.warmth>.15 then return false,'needs band changed' end
 end
 -- Only bench work can survive an ordinary clear/rain change. The same
 -- option must still be offered, with identical requirements, at execution.
 if row.weather~=weather then
  local option=row.registry and row.registry.options[row.token]
  local mild={clear=true,rain=true}
  if not (option and (option.action=="benchCraft" or option.action=="repairTool") and mild[row.weather] and mild[weather]) then return false,"weather changed" end
 end
 return true
end
function B.advice(p,options,tick,board,weather,plannerOffers)
 if not B.enabled() or type(p.identityKey)~='string' or p.alive~=true or p.isPlayer or not p.model then return nil end
 local row=advisory[p];local now=os.clock();local sig=signature(p);local epoch=p.controlEpoch or 0;local bodyEpoch=p.bodyEpoch or 0
 if row and row.focus then
  local fresh,freshReason=B.pendingReview(p,tick,weather);local proposal=row.proposal
  local match,reason
  if fresh then match,reason=Exact.resolve(row.registry,row.token,exactScope(p),tick,exactEligible(options,plannerOffers)) end
  local meta={proposal=proposal,token=row.token,scope=row.registry.scope,expires=row.registry.expires,body=p.model,seq=0}
  B.stats.ageTicks=tick-row.tick
  B.stats.waitMs=math.floor((row.completed-row.started)*1000)
  B.stats.reviewMs=math.floor((now-row.completed)*1000)
  -- One later planning boundary can recover the same bench job without blocking other work.
  if fresh and reason=="no_longer_eligible" and (row.focus=="benchCraft" or row.focus=="repairTool") and #exactQueue<980 then
   if not row.recheckUntil then
    row.recheckTick=tick;row.recheckUntil=math.min(tick+30,row.registry.expires)
    B.stats.deferred=(B.stats.deferred or 0)+1;reportReview(row,"recheck")
    return nil
   elseif row.recheckTick==tick then return nil end
  end
  row.focus=nil
  if fresh and match and #exactQueue<980 then
   if row.recheckUntil then B.stats.recovered=(B.stats.recovered or 0)+1 end
   reportReview(row,"matched")
   B.stats.lastResult="matched "..match.action
   if row.weather~=weather then B.stats.weatherRechecks=(B.stats.weatherRechecks or 0)+1 end
   row.binding=meta;return match.choice,proposal
  end
  if fresh and reason=="no_longer_eligible" and B.resident and B.resident.interest then
   local offered=row.registry.options[row.token]
   if offered then B.resident.interest(p,offered.action,tick) end
  end
  reportReview(row,"rejected")
  B.stats.lastResult=not fresh and freshReason or reason or "receipt queue pressure"
  queueExact(meta,'rejected',tick,not fresh and freshReason or reason or 'receipt queue pressure');B.shadowCall('rejected',row,tick,proposal,not fresh and freshReason or reason or 'receipt queue pressure');B.stats.discarded=B.stats.discarded+1
  if B.proposalStatus then pcall(B.proposalStatus,proposal,'Not applied: '..(not fresh and freshReason or reason or 'receipt queue pressure')) end
  demand[p]=nil;return nil -- never re-encode offers at this rejected response boundary
 end
 if row and (row.pending or now-row.started<45) then return nil end
 -- Only residents with at least one unambiguous executable offer can hold a fair turn.
 -- This does not freeze tokens while another job is active.
 local candidatesNow=exactEligible(options,plannerOffers);local important={}
 rankOffers(p,candidatesNow,tick)
 for _,o in ipairs(candidatesNow) do if B.consequential(o.choice) then important[#important+1]=o end end
 if #important==0 then demand[p]=nil;return nil end
 -- Keep the complete exact candidate set to preserve ambiguity detection and alternatives.
 local unique={}
 for _,o in ipairs(candidatesNow) do unique[o.preconditions]=(unique[o.preconditions] or 0)+1 end
 local feasible=false;for _,o in ipairs(important) do if unique[o.preconditions]==1 then feasible=true;break end end
 if not feasible then demand[p]=nil;return nil end
 if not B.fairTurn(p,now) or not B.available('action') or now<nextRequest or #exactQueue>=980 then return nil end
 local registry,offers=exactOffer(options,p,tick,candidatesNow);if not registry then demand[p]=nil;return nil end
 local candidates,seen={},{};for _,o in ipairs(offers) do if not seen[o.action] then seen[o.action]=true;candidates[#candidates+1]={action=o.action,priority=o.priority} end end
 local payload=board.snapshot(p,tick,{});if board.council and board.council.brief then payload.publicWorks=board.council.brief(p,tick,false) end;payload.worldSession=B.session();payload.actionReceipts=B.receipts(p);payload.candidates=candidates;payload.weather=weather
 if B.resident and B.resident.brief then
  payload.perspective=payload.perspective or {}
  payload.perspective.recentActivity=B.resident.brief(p,tick)
 end
 payload.exactOptions=offers;payload.exactScope=registry.scope;payload.exactExpires=registry.expires
 if not B.reserve('action') then return nil end
 row={identity=p.identityKey,epoch=epoch,bodyEpoch=bodyEpoch,body=p.model,signature=sig,needs={hunger=p.needs.hunger,energy=p.needs.energy,warmth=p.needs.warmth},weather=weather,tick=tick,started=now,pending=true,registry=registry,offers=offers};advisory[p]=row
 turnAt[p]=now;nextRequest=now+3;lastServed=p;demand[p]=nil;B.stats.requested=B.stats.requested+1
 local village=board.village(p);B.shadowCall('request',p,row,options,tick)
 task.spawn(function()
  local ok,result=pcall(B.request,'action',payload)
  row.pending=nil
  if ok and type(result)=='table' and B.proposalObserver then pcall(B.proposalObserver,payload,result,village) end
  local chosen=ok and type(result)=='table' and registry.options[result.exactToken]
  local valid=chosen and result.focus==chosen.action and validId(result.proposal) and advisory[p]==row or false
  B.shadowCall('response',row,result,valid,tick,os.clock()-row.started)
  if valid then
   B.reply(p,result,tick,"action")
   if type(result.advice)=="table" and type(result.advice.goal)=="string" and #result.advice.goal<=1000 and type(result.advice.prediction)=="string" and #result.advice.prediction<=1000 then
    row.goal=result.advice.goal;row.prediction=result.advice.prediction
   end
   if p.soul and type(result.advice)=="table" and type(result.advice.reflection)=="string" and #result.advice.reflection<=1200 then row.reflection=result.advice.reflection end
   row.focus=result.focus;row.token=result.exactToken;row.proposal=result.proposal;row.completed=os.clock();B.stats.received=B.stats.received+1 else row.missed=true;B.stats.failed=B.stats.failed+1 end
  B.release()
 end)
 return nil
end
return B
