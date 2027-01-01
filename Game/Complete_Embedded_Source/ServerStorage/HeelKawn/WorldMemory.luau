-- WorldMemory: the world remembers.
-- Memory unit framework: structured storage for facts, narrative beats, and personal histories.
-- Maps to the vertical hierarchy of responsibility (Individual -> Family -> Clan -> ... -> God).
--
-- Philosophical role: stores the FACTS of the world — lineage, oaths, debts, achievements,
-- interpersonal histories. When a person acts, this layer RECORDS THE CONTEXT.
-- Allows WorldMeaning to interpret action significance.
-- Allows WorldPersistence to enforce consequences across social structures.
--
-- Cyclical feedback loop position: SECOND LAYER
--   Action -> WorldPersistence (execute) -> WorldMemory (store) -> WorldMeaning (interpret)
--
-- API:
--   -- Existing (retained):
--   WorldMemory.log(msg)
--   WorldMemory.record(person, tick, msg)
--   WorldMemory.flushLogs()
--   WorldMemory.exportChronicle(maxLines)
--   WorldMemory.getRecent(count)
--   WorldMemory.getWorldState()
--   WorldMemory.getChronicleCount()
--   WorldMemory.setWorldState(state)
--
--   -- New — Memory Unit Framework:
--   WorldMemory.storeMemoryUnit(unit) -> id
--   WorldMemory.queryMemory(filters) -> memoryUnits[]
--   WorldMemory.getMemoryUnit(id) -> unit
--
--   -- New — Narrative Beats:
--   WorldMemory.recordNarrativeBeat(tick, text, metadata)
--   WorldMemory.getNarrativeBeats(count)
--
--   -- New — Personal History:
--   WorldMemory.recordOath(person, target, tick, description, metadata)
--   WorldMemory.recordDebt(person, target, tick, description, metadata)
--   WorldMemory.getOaths(personName)
--   WorldMemory.getDebts(personName)
--   WorldMemory.recordPersonalMemory(observer, target, tick, description)
--   WorldMemory.getMemoriesOf(targetName)
--   WorldMemory.getPersonalHistory(personName)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local logEvent = ReplicatedStorage:FindFirstChild("HeelKawnLog")
if not logEvent then
	logEvent = Instance.new("RemoteEvent")
	logEvent.Name = "HeelKawnLog"
	logEvent.Parent = ReplicatedStorage
end

-- Ensure civ data and player action events exist for observer menu
local civDataEvent = ReplicatedStorage:FindFirstChild("HeelKawnCivData")
if not civDataEvent then
	civDataEvent = Instance.new("RemoteEvent")
	civDataEvent.Name = "HeelKawnCivData"
	civDataEvent.Parent = ReplicatedStorage
end

local playerActionEvent = ReplicatedStorage:FindFirstChild("HeelKawnPlayerAction")
if not playerActionEvent then
	playerActionEvent = Instance.new("RemoteEvent")
	playerActionEvent.Name = "HeelKawnPlayerAction"
	playerActionEvent.Parent = ReplicatedStorage
end

-- Legacy observer must never wait indefinitely for this compatibility remote.
if not ReplicatedStorage:FindFirstChild("HeelKawnMode") then
 local mode=Instance.new("RemoteEvent");mode.Name="HeelKawnMode";mode.Parent=ReplicatedStorage
end
local WorldMemory = {}
local authoredReports={};local reportLimit=160
local Chronicle = {}  -- recent raw log, bounded to 500 lines
local worldState = { year = 1, season = "Spring", day = 1, tick = 0, population = 0 }

-- Update the world state snapshot (called by main loop)
function WorldMemory.setWorldState(state)
	for k, v in pairs(state) do
		worldState[k] = v
	end
end

-- Log a factual world event to the Chronicle.
-- Batches logs for periodic client broadcast instead of firing per-event.
local pendingLogs = {}
function WorldMemory.log(msg)
	local text = "[WorldMemory] " .. msg
	table.insert(Chronicle, text)
	if #Chronicle > 500 then table.remove(Chronicle, 1) end
	table.insert(pendingLogs, text)
end

-- Log a factual event AND attach it to the individual's personal memory.
function WorldMemory.record(person, tick, msg)
	WorldMemory.log(msg)
	if person and person.addMemory then
		person:addMemory(tick, msg)
	end
 if type(person)=="table" and person.fullName then
  local root=person.model and person.model.PrimaryPart; local pos=root and root.Position
  WorldMemory.storeMemoryUnit({type="personal_event",category="personal",tick=tick,actor=person:fullName(),actorIdentity=person.identityKey,description=msg,position=pos and {x=pos.X,y=pos.Y,z=pos.Z} or nil})
 end
end

-- Batch-send only to recipients authorized by the server host. Fail closed.
function WorldMemory.flushLogs(recipients)
	if #pendingLogs == 0 then return end
	local batch = table.concat(pendingLogs, "\n")
	pendingLogs = {}
	for _,player in ipairs(recipients or {}) do
		if player.Parent then logEvent:FireClient(player,batch) end
	end
end

-- Export the full chronicle as a single text block for the observer/debug menu
function WorldMemory.exportChronicle(maxLines)
	maxLines = maxLines or 100
	local start = math.max(1, #Chronicle - maxLines + 1)
	local lines = {}
	for i = start, #Chronicle do
		table.insert(lines, Chronicle[i])
	end
	return table.concat(lines, "\n")
end

-- Get a formatted world state summary for debug export
function WorldMemory.getWorldState()
	return string.format("Year %d, %s, Day %d | Tick %d | Pop %d",
		worldState.year or 1, worldState.season or "Spring", worldState.day or 1,
		worldState.tick or 0, worldState.population or 0)
end

-- Get recent chronicle lines (for live display)
function WorldMemory.getRecent(count)
	count = count or 10
	local start = math.max(1, #Chronicle - count + 1)
	local lines = {}
	for i = start, #Chronicle do
		table.insert(lines, Chronicle[i])
	end
	return lines
end

-- Get total chronicle line count
function WorldMemory.getChronicleCount()
	return #Chronicle
end

-- ============================================================
-- MEMORY UNIT FRAMEWORK
-- ============================================================
-- Memory units are the structured storage layer. Each unit captures a
-- single factual event with enough context for WorldMeaning to interpret
-- its significance. Units are typed and queryable.
--
-- Memory unit structure:
--   {
--     id          = number,    — unique sequential ID
--     tick        = number,    — simulation tick when recorded
--     type        = string,    — "action" | "event" | "narrative_beat" | "relationship" | "oath" | "debt" | "achievement" | "death" | "birth"
--     actor       = string,    — who performed the action (fullName or entity name)
--     subject     = string,    — who/what was affected (optional)
--     description = string,    — human-readable description of the fact
--     category    = string,    — semantic category: "birth", "death", "build", "forage", "social", "conflict", "alignment", etc.
--     metadata    = table,     — additional structured data (amounts, locations, etc.)
--     alignment   = number,    — alignment impact of this event (optional, default 0)
--   }

local memoryUnits = {}
-- Observer minutes survive ordinary history turnover without reintroducing
-- expired facts to a resident's memory or any decision-making index.
local olderMeetings={}
local MEETING_MAX=256
local function archiveMeeting(row)
 if row.category~="meeting" then return end
 olderMeetings[#olderMeetings+1]=row
 if #olderMeetings>MEETING_MAX then table.remove(olderMeetings,1) end
end
local memoryUnitById = {}
local nextMemoryId = 1
local decisionUnits, nextDecisionId = {}, 1
local DECISION_MAX = 240
local MEMORY_UNIT_MAX = 5000  -- ring buffer cap to prevent unbounded growth
local oathIndex = {}       -- personName -> array of oath memory unit IDs
local debtIndex = {}       -- personName -> array of debt memory unit IDs
local memoriesOfIndex = {} -- targetName -> array of personal memory unit IDs
local function factIndex(unit)
 if unit.type=="oath" then return oathIndex,unit.actor end
 if unit.type=="debt" then return debtIndex,unit.actor end
 if unit.type=="personal_memory" then return memoriesOfIndex,unit.subject end
end
local function indexFact(unit)
 local index,key=factIndex(unit)
 if not index or key==nil then return end
 local ids=index[key] or {}; index[key]=ids; ids[#ids+1]=unit.id
end
local function unindexFact(unit)
 local index,key=factIndex(unit); local ids=index and key~=nil and index[key]
 if not ids then return end
 for i,id in ipairs(ids) do if id==unit.id then table.remove(ids,i); break end end
 if #ids==0 then index[key]=nil end
end
-- Take a snapshot of fact payloads, not mutable caller-owned tables.
local function copyFactValue(value,seen)
 if type(value)~="table" then return value end
 seen=seen or {}; if seen[value] then return seen[value] end
 local copy={}; seen[value]=copy
 for k,v in pairs(value) do copy[k]=copyFactValue(v,seen) end
 return copy
end

-- Store a memory unit. Returns the assigned ID.
function WorldMemory.storeMemoryUnit(unit)
	unit.id = nextMemoryId
	nextMemoryId += 1

	local stored = {
		id = unit.id,
		tick = unit.tick or 0,
		type = unit.type or "event",
		actor = unit.actor or "unknown",
        actorIdentity = unit.actorIdentity, position = copyFactValue(unit.position), success = unit.success,
		subject = unit.subject,
		description = unit.description or "",
		category = unit.category or "general",
		metadata = copyFactValue(unit.metadata or {}),
		alignment = unit.alignment or 0,
	}

	table.insert(memoryUnits, stored)
	memoryUnitById[stored.id] = stored
 indexFact(stored)

	-- Ring buffer: trim oldest when over cap
	if #memoryUnits > MEMORY_UNIT_MAX then
		local oldest = table.remove(memoryUnits, 1)
		if oldest then archiveMeeting(oldest);memoryUnitById[oldest.id] = nil; unindexFact(oldest) end
	end

	return stored.id
end

-- Retrieve a single memory unit by ID.
function WorldMemory.getMemoryUnit(id)
	return memoryUnitById[id]
end

-- Query memory units with filters.
-- Supported filters:
--   type      = string      — exact type match
--   category  = string      — exact category match
--   actor     = string      — exact actor name match
--   subject   = string      — exact subject name match
--   tickMin   = number      — units with tick >= tickMin
--   tickMax   = number      — units with tick <= tickMax
--   limit     = number      — max results (most recent first)
--   alignmentMin = number   — units with alignment >= alignmentMin
--   alignmentMax = number   — units with alignment <= alignmentMax
-- Returns array of memory units (most recent first).
function WorldMemory.queryMemory(filters)
 filters=filters or {}; local results={}
 for i=#memoryUnits,1,-1 do
  local unit=memoryUnits[i]
  if (not filters.type or unit.type==filters.type) and (not filters.category or unit.category==filters.category)
   and (not filters.actor or unit.actor==filters.actor) and (not filters.subject or unit.subject==filters.subject)
   and (not filters.tickMin or unit.tick>=filters.tickMin) and (not filters.tickMax or unit.tick<=filters.tickMax)
   and (not filters.alignmentMin or unit.alignment>=filters.alignmentMin) and (not filters.alignmentMax or unit.alignment<=filters.alignmentMax) then
   results[#results+1]=unit
   if filters.limit and #results>=filters.limit then break end
  end
 end
 return results
end

-- Read-only bounded projection of the existing factual memory, not a second ledger.
local function pageUnits(units,nextId,capacity,before,search,history)
 local rows={}; local more=false
 before=type(before)=="number" and before or math.huge
 local personKey=type(search)=="string" and search:match("^#(.+)$")
 search=type(search)=="string" and string.lower(string.sub(search,1,80)) or ""
 local tickLimit=tonumber(search:match("^@(%d+)$"))
 local exact=search:match("^=(.+)$")
 local extras=history and #history or 0
 local retained=#units+extras
 for i=retained,1,-1 do
  local v=i>extras and units[i-extras] or history[i]
  if v.id>=before then continue end
  if search=="!meeting" and v.category~="meeting" then continue end
  if tickLimit and (type(v.tick)~="number" or v.tick>tickLimit) then continue end
  local label=tostring(v.actor or "unknown").." | "..tostring(v.type or "event").." | "..tostring(v.description or "")
  local meta=v.metadata or {}; local other=type(meta.otherName)=="string" and meta.otherName or ""
  local outcome=type(meta.outcome)=="string" and meta.outcome or ""
  local haystack=string.lower(label.." "..tostring(v.category or "").." "..other.." "..tostring(v.subject or "").." "..tostring(meta.said or "").." "..tostring(meta.reply or "").." "..outcome.." "..tostring(meta.attempt or "").." "..tostring(meta.relatedAttempt or ""))
  local match
  if personKey then match=v.actorIdentity==personKey or meta.otherIdentity==personKey
  elseif tickLimit then match=type(v.tick)=="number" and v.tick<=tickLimit
  elseif exact then match=string.lower(tostring(meta.attempt or ""))==exact or string.lower(tostring(meta.relatedAttempt or ""))==exact
  elseif search=="!meeting" then match=v.category=="meeting"
  elseif search=="!talk" then match=type(meta.said)=="string" and meta.said~=""
  else match=search=="" or string.find(haystack,search,1,true) end
  if v.id<before and match then
   if #rows>=30 then more=true; break end
   local position=v.position
   rows[#rows+1]={id=v.id,tick=v.tick,actor=v.actor,actorIdentity=v.actorIdentity,kind=v.type,category=v.category,text=string.sub(label,1,320),success=v.success,
    position=type(position)=="table" and {x=position.x,y=position.y,z=position.z} or nil,
    detail=v.category=="meeting" and string.sub(tostring(v.description or ""),1,1600) or nil,participants=v.category=="meeting" and copyFactValue(meta.participants) or nil,other=other,otherIdentity=type(meta.otherIdentity)=="string" and meta.otherIdentity or nil,outcome=string.sub(outcome,1,320),attempt=type(meta.attempt)=="string" and string.sub(meta.attempt,1,256) or nil,said=type(meta.said)=="string" and string.sub(meta.said,1,v.category=="meeting" and 1600 or 320) or nil,reply=type(meta.reply)=="string" and string.sub(meta.reply,1,320) or nil}
  end
 end
 return {rows=rows,more=more,oldest=extras>0 and history[1].id or units[1] and units[1].id or 0,retained=retained,nextId=nextId,capacity=capacity,evicted=math.max(0,nextId-1-retained)}
end
function WorldMemory.chroniclePage(before,search)
 return pageUnits(memoryUnits,nextMemoryId,MEMORY_UNIT_MAX+MEETING_MAX,before,search,olderMeetings)
end
-- Existing diagnostic decisions, persisted separately so they do not evict world facts.
function WorldMemory.recordDecision(person,decision)
 if not person or person.isPlayer or type(person.identityKey)~="string" or not person.fullName then return end
 local root=person.model and person.model.PrimaryPart;local pos=root and root.Position
 decisionUnits[#decisionUnits+1]={id=nextDecisionId,tick=decision.tick,type="observed_decision",category="decision",actor=person:fullName(),actorIdentity=person.identityKey,description=tostring(decision.selected).." / "..tostring(decision.reason),position=pos and {x=pos.X,y=pos.Y,z=pos.Z} or nil,metadata={provenance=decision.provenance,outcome="Selected action only; completion not established"}}
 nextDecisionId+=1
 if #decisionUnits>DECISION_MAX then table.remove(decisionUnits,1) end
end
function WorldMemory.decisionPage(before,search)
 return pageUnits(decisionUnits,nextDecisionId,DECISION_MAX,before,search)
end
-- Projection of accepted council lifecycle events, not another council authority.
function WorldMemory.recordMeeting(kind,m,data,tick,report)
 if not m or (kind~="start" and kind~="turn" and kind~="report" and kind~="end") then return end
 local member=kind=="turn" and m.people[m.index] or kind=="report" and m.people[m.reporter or m.index] or m.people[1]
 local person=member and member.person;local root=person and person.model and person.model.PrimaryPart;local pos=root and root.Position
 local names={};for _,a in ipairs(m.people) do names[#names+1]=a.name end
 local description,said,outcome,success
 if kind=="start" then description="Meeting opened: "..table.concat(names,", ");outcome="Attendance verified; no decision yet"
 elseif kind=="turn" then description=data.text;said=data.text;outcome="Recorded contribution ("..tostring(data.origin or "Model")..")"
 elseif kind=="report" then description=tostring(data);outcome="Report accepted by Creator Board"..(report and report.priority and ("; priority: "..report.priority) or "");if report and report.ballot and type(report.ballot.votes)=="number" and type(report.ballot.total)=="number" then outcome=outcome.."; recorded ballot: "..report.ballot.votes.." / "..report.ballot.total end;success=true
 else description=tostring(data);outcome=description;success=data=="report received" end
 return WorldMemory.storeMemoryUnit({tick=tick,type="village_meeting_"..kind,category="meeting",actor=kind=="turn" and data.name or member and member.name or "Council",actorIdentity=member and member.identity,description=description,success=success,position=pos and {x=pos.X,y=pos.Y,z=pos.Z} or nil,metadata={attempt=m.id,componentId=m.componentId,outcome=outcome,said=said,participants=names,origin=kind=="turn" and data.origin or report and report.origin,traceId=kind=="turn" and data.traceId or report and report.traceId}})
end

-- Get total memory unit count.
function WorldMemory.getMemoryUnitCount()
	return #memoryUnits
end

-- ============================================================
-- NARRATIVE BEATS
-- ============================================================
-- Narrative beats are significant story moments — the "chapter titles"
-- of the world's history. They are flagged memory units with type =
-- "narrative_beat". Examples: "the king is dead", "the pact between the
-- clans was broken", "the first shelter was raised".
-- These are what WorldMeaning uses to identify narrative patterns and
-- generate thematic significance.

-- Record a narrative beat. Stores it as a typed memory unit AND logs to chronicle.
function WorldMemory.recordUndertaking(person,tick,kind,state,undertaking,evidence)
 if type(person)~="table" or type(undertaking)~="table" then return nil end
 return WorldMemory.storeMemoryUnit({tick=tick,type="undertaking_"..tostring(state),category=kind or "undertaking",actor=person:fullName(),actorIdentity=person.identityKey,description=tostring(undertaking.objective or kind).." / "..tostring(state),success=state=="completed" or state=="verified",metadata={undertakingId=undertaking.id,evidence=evidence,stage=undertaking.stage,progress=undertaking.progress,participants=undertaking.participants}})
end
function WorldMemory.authorReport(person,tick,subject,text,audience,evidence)
 if type(person)~="table" or type(person.identityKey)~="string" or type(text)~="string" or #text<1 or #text>800 then return nil end
 local row={id=tostring(person.identityKey)..":"..tostring(tick)..":"..tostring(#authoredReports+1),author=person.identityKey,authorName=person:fullName(),tick=tick,subject=tostring(subject or "report"):sub(1,128),text=text,audience=tostring(audience or "public"):sub(1,64),evidence=evidence,uncertainty="reported"}
 authoredReports[#authoredReports+1]=row;while #authoredReports>reportLimit do table.remove(authoredReports,1) end
 WorldMemory.storeMemoryUnit({tick=tick,type="authored_report",category="writing",actor=person:fullName(),actorIdentity=person.identityKey,description=row.subject..": "..text,metadata={reportId=row.id,audience=row.audience,evidence=evidence,uncertainty=row.uncertainty}})
 return row
end
function WorldMemory.deliverReport(report,recipient,tick)
 if type(report)~="table" or type(recipient)~="table" or type(recipient.identityKey)~="string" then return false end
 report.deliveries=report.deliveries or {};for _,d in ipairs(report.deliveries) do if d.recipient==recipient.identityKey then return true end end
 report.deliveries[#report.deliveries+1]={recipient=recipient.identityKey,tick=tick,status="delivered",understood=false};return true
end
function WorldMemory.acknowledgeReport(report,recipient,tick)
 if type(report)~="table" or type(recipient)~="table" then return false end
 for _,d in ipairs(report.deliveries or {}) do if d.recipient==recipient.identityKey then d.understood=true;d.understoodTick=tick;return true end end
 return false
end
function WorldMemory.authoredReports(limit)
 local out={};for i=math.max(1,#authoredReports-(limit or 20)+1),#authoredReports do out[#out+1]=authoredReports[i] end;return out
end
function WorldMemory.councilAgendaFromReports(limit)
 local out={};for _,r in ipairs(WorldMemory.authoredReports(limit or 20)) do if r.audience=="council" or r.audience=="public" then out[#out+1]={reportId=r.id,author=r.author,subject=r.subject,text=r.text,evidence=r.evidence,uncertainty=r.uncertainty,status="received"} end end;return out
end
function WorldMemory.recordNarrativeBeat(tick, text, metadata)
	local id = WorldMemory.storeMemoryUnit({
		tick = tick,
		type = "narrative_beat",
		description = text,
		category = (metadata and metadata.category) or "narrative",
		metadata = metadata or {},
	})
	WorldMemory.log("[Narrative] " .. text)
	return id
end

-- Get recent narrative beats (most recent first).
function WorldMemory.getNarrativeBeats(count)
	count = count or 20
	return WorldMemory.queryMemory({ type = "narrative_beat", limit = count })
end

-- ============================================================
-- FORWARD DECLARATIONS FOR PERSONAL HISTORY INDEXES
-- ============================================================
-- These must be declared before importState so it can capture them
-- as upvalues. They are used by the personal history functions below.


-- ============================================================
-- SAVE/LOAD SUPPORT
-- ============================================================
-- Exports the full internal state for DataStore persistence.
-- Returns a serializable table containing chronicle, memory units,
-- and all indexes.

-- 128: an observer-side register of first evidenced accomplishments.
-- Separate from the rolling narrative and never consulted as personal knowledge.
local archiveLimit=768
local archiveRows,archiveIndex={},{}
local archiveOmitted=0

local archiveKinds={techniqueDiscovery=true,techniqueTeaching=true,techniqueObservationLearned=true,techniqueApplication=true,artifactCreation=true,artifactNamed=true,chestOrnamented=true,materialTrial=true,miningComparison=true,cropObservation=true,rainCatchmentBuilt=true,rainWaterApplied=true,rainExperiment=true,rainImprovement=true,rainReportReceived=true,rainHarvest=true,familyRelationship=true,familyBirth=true,familyDeath=true,familyInheritance=true,familyVocation=true,familyMaturation=true}
local function archiveText(v,max) return type(v)=="string" and #v>0 and #v<=max end
local function archiveInteger(v) return type(v)=="number" and v>=0 and v<9007199254740991 and v%1==0 end
local function archiveKey(r)
 local function field(s) return tostring(#s)..":"..s end
 if r.kind:sub(1,6)=="family" then return field(r.actor)..field(r.kind)..field(r.subject)..field(r.detail or "")..field(tostring(r.tick)) end
 if r.kind=="miningComparison" then return field(r.actor)..field(r.kind)..field(r.subject)..field(tostring(r.tick)) end
 return field(r.actor)..field(r.kind)..field(r.subject)..field(r.detail or "")
end
-- 147: structured observed quantities, never inferred knowledge or copied possessions.
local function miningTotals(e)
 if type(e)~="table" or not archiveInteger(e.count) or e.count<2 or e.count>3 or e.toolCount~=2 or not archiveInteger(e.amount) or e.amount<e.count or not archiveInteger(e.toolAmount) or e.toolAmount<2 then return false end
 return e.result==(e.toolAmount/e.toolCount>e.amount/e.count and "higher_observed_yield" or "no_higher_observed_yield")
end
local function miningEvidenceValid(e,tick)
 if not miningTotals(e) or not archiveText(e.site,256) or not archiveText(e.pack,64) or type(e.mult)~="number" or not (e.mult>0 and e.mult<math.huge) or not archiveText(e.revision,128) or not archiveText(e.build,128) or not archiveInteger(e.baselineTick) or not archiveInteger(e.craftedTick) or e.baselineTick>e.craftedTick or e.craftedTick>tick then return false end
 for k in pairs(e) do if k~="site" and k~="pack" and k~="mult" and k~="revision" and k~="build" and k~="baselineTick" and k~="craftedTick" and k~="count" and k~="amount" and k~="toolCount" and k~="toolAmount" and k~="result" then return false end end
 return true
end
local function miningComparisonValid(c,e,tick)
 if not miningTotals(c) or not archiveInteger(c.reportTick) or not archiveInteger(c.receivedTick) or c.reportTick>c.receivedTick or c.receivedTick>e.craftedTick or c.receivedTick>tick then return false end
 if c.status~=(c.result==e.result and "consistent" or "different") then return false end
 for k in pairs(c) do if k~="reportTick" and k~="receivedTick" and k~="count" and k~="amount" and k~="toolCount" and k~="toolAmount" and k~="result" and k~="status" then return false end end
 return true
end
local function cropEvidenceValid(e,tick)
 if type(e)~="table" or not archiveText(e.build,128) or not archiveText(e.season,64) or not archiveText(e.weather,64) or not archiveText(e.pack,64) or type(e.prepared)~="boolean" then return false end
 for _,k in ipairs({"sown","scheduled","rainAdvance","waterAdvance","firstFruit","firstFruitAmount","harvestAmount"}) do if not archiveInteger(e[k]) then return false end end
 if e.scheduled<1 or e.firstFruit<e.sown or e.firstFruit>tick or e.firstFruitAmount<1 or e.firstFruitAmount>12 or e.harvestAmount<1 or e.harvestAmount>12 then return false end
 for k in pairs(e) do if k~="build" and k~="season" and k~="weather" and k~="pack" and k~="prepared" and k~="sown" and k~="scheduled" and k~="rainAdvance" and k~="waterAdvance" and k~="firstFruit" and k~="firstFruitAmount" and k~="harvestAmount" then return false end end
 return true
end
local function rainArchiveValid(e,tick,actor)
 if type(e)~="table" or e.source~=actor or e.method~="endpointObservation" or e.toTick~=tick or not archiveText(e.incarnation,256) or not archiveText(e.model,128) then return false end
 for _,k in ipairs({"componentId","crop","fromTick","toTick"}) do if not archiveInteger(e[k]) then return false end end
 if e.componentId<1 or e.crop>e.fromTick or e.fromTick>=e.toTick or (e.capacity~=1 and e.capacity~=2) then return false end
 for _,k in ipairs({"before","applied","after"}) do if type(e[k])~="number" or not (e[k]>=0 and e[k]<=1) then return false end end
 if e.before>.60 or math.abs(e.applied-math.min(1,e.before+.25))>1e-8 or type(e.storedBefore)~="number" or not (e.storedBefore>=1 and e.storedBefore<=e.capacity) or type(e.growthBefore)~="number" or type(e.growthAfter)~="number" or not (e.growthBefore>=0 and e.growthAfter>=e.growthBefore and e.growthAfter<=120) then return false end
 for _,k in ipairs({"weatherBefore","weatherAfter","season"}) do if not archiveText(e[k],32) then return false end end
 if e.parentSource~=nil then if not archiveText(e.parentSource,256) or e.parentSource==actor or not archiveInteger(e.parentTick) or e.parentTick>e.fromTick then return false end elseif e.parentTick~=nil then return false end
 local fields={source=true,method=true,incarnation=true,model=true,componentId=true,crop=true,fromTick=true,toTick=true,capacity=true,storedBefore=true,before=true,applied=true,after=true,growthBefore=true,growthAfter=true,weatherBefore=true,weatherAfter=true,season=true,parentSource=true,parentTick=true}
 for k in pairs(e) do if not fields[k] then return false end end
 return true
end
local function archiveValid(r)
 if type(r)~="table" or not archiveKinds[r.kind] or not archiveText(r.actor,256) or not archiveText(r.name,256) or not archiveText(r.subject,256) or not archiveInteger(r.tick) then return false end
 if r.detail~=nil and not archiveText(r.detail,128) then return false end
 if r.source~=nil and not archiveText(r.source,256) then return false end
 if r.kind=="artifactCreation" or r.kind=="artifactNamed" or r.kind=="chestOrnamented" then if not r.detail then return false end end
 if r.kind=="materialTrial" then
  if not r.subject:match("^%d+:%d+:%d+$") or (r.detail~="unmatched_combination" and r.detail~="discovery_trial_failed" and r.detail~="crafted") or not r.source then return false end
 end
 if r.kind=="miningComparison" then
  if not miningEvidenceValid(r.evidence,r.tick) or r.detail~=r.evidence.result then return false end
  if r.comparison~=nil then
   if not r.source or r.source==r.actor or not miningComparisonValid(r.comparison,r.evidence,r.tick) then return false end
  elseif r.source~=nil then return false end
 elseif r.kind=="cropObservation" then
  if not r.subject:match("^crop:%d+$") or r.detail~="first_personal_harvest" or r.source~=nil or r.comparison~=nil or not cropEvidenceValid(r.evidence,r.tick) then return false end
 elseif r.kind=="rainExperiment" then if not rainArchiveValid(r.evidence,r.tick,r.actor) or r.comparison~=nil then return false end
 elseif r.evidence~=nil or r.comparison~=nil then return false end
 for k in pairs(r) do if k~="kind" and k~="actor" and k~="name" and k~="subject" and k~="tick" and k~="detail" and k~="source" and k~="evidence" and k~="comparison" then return false end end
 return true
end
local function archiveCopy(r)
 local copy={kind=r.kind,actor=r.actor,name=r.name,subject=r.subject,tick=r.tick,detail=r.detail,source=r.source}
 for _,k in ipairs({"evidence","comparison"}) do
  if r[k] then local nested={}; for a,b in pairs(r[k]) do nested[a]=b end; copy[k]=nested end
 end
 return copy
end
local function archiveAppend(row)
 if not archiveValid(row) then return false end
 local key=archiveKey(row)
 if archiveIndex[key] then return false end
 if #archiveRows>=archiveLimit then archiveOmitted=math.min(9007199254740990,archiveOmitted+1); return false end
 archiveRows[#archiveRows+1]=archiveCopy(row); archiveIndex[key]=true
 return true
end
-- Only called at the resolved mining observation boundary. Testimony is embedded as
-- reported evidence; the recipient's own quantities remain distinct.
function WorldMemory.archiveMiningResult(person,tick,build,row,report)
 if type(person)~="table" or type(row)~="table" or row.status~="tested" or row.testedTick~=tick then return false end
 local e={site=row.site,pack=row.pack,mult=row.mult,revision=row.revision,build=build,baselineTick=row.lastTick,craftedTick=row.craftedTick,count=row.count,amount=row.amount,toolCount=row.toolCount,toolAmount=row.toolAmount,result=row.result}
 local record={kind="miningComparison",actor=person.identityKey,name=person:fullName(),subject=row.artifactId,tick=tick,detail=row.result,evidence=e}
 local check=type(report)=="table" and report.check
 if type(check)=="table" and check.tick==tick and check.source==person.identityKey and check.artifactId==row.artifactId then
  if report.method~="reported" or report.source~=row.reportSource or report.tick~=row.reportTick or report.site~=row.site or report.pack~=row.pack or report.mult~=row.mult or check.count~=row.count or check.amount~=row.amount or check.toolCount~=row.toolCount or check.toolAmount~=row.toolAmount or check.result~=row.result then return false end
  record.source=report.source
  record.comparison={reportTick=report.tick,receivedTick=report.receivedTick,count=report.count,amount=report.amount,toolCount=report.toolCount,toolAmount=report.toolAmount,result=report.result,status=check.status}
 end
 return archiveAppend(record)
end
function WorldMemory.archiveCropObservation(person,tick,build,crop)
 local t=type(crop)=="table" and crop.trial
 if type(person)~="table" or type(t)~="table" or t.actor~=person.identityKey or t.harvestTick~=tick or not archiveInteger(crop.id) then return false end
 local e={build=build,sown=t.sown,scheduled=t.scheduled,prepared=t.prepared,season=t.season,weather=t.weather,pack=t.pack,rainAdvance=t.rainAdvance,waterAdvance=t.waterAdvance,firstFruit=t.firstFruit,firstFruitAmount=t.firstFruitAmount,harvestAmount=t.harvestAmount}
 return archiveAppend({kind="cropObservation",actor=person.identityKey,name=person:fullName(),subject="crop:"..tostring(crop.id),tick=tick,detail="first_personal_harvest",evidence=e})
end
function WorldMemory.archiveAccomplishment(person,tick,kind,e)
 if type(person)~="table" or type(e)~="table" then return false end
 local subject,detail,source
 -- Only resolved material experiments, never approach failures or intentions.
 if kind=="survivalCraft" and e.category=="experiment" then
  local mix=e.ingredients
  if type(mix)~="table" or type(e.success)~="boolean" then return false end
  for _,k in ipairs({"wood","stone","fiber"}) do if not archiveInteger(mix[k]) or mix[k]>100 then return false end end
  if mix.wood+mix.stone+mix.fiber==0 then return false end
  if e.success and not archiveText(e.recipe,128) then return false end
  if e.attempted~=nil and not archiveText(e.attempted,128) then return false end
  kind="materialTrial"; subject=string.format("%d:%d:%d",mix.wood,mix.stone,mix.fiber)
  detail=e.success and "crafted" or (e.attempted and "discovery_trial_failed" or "unmatched_combination")
  source=e.recipe or e.attempted or "unmatched"
 elseif kind=="materialTrial" or kind=="miningComparison" or kind=="cropObservation" then return false end
 if not archiveKinds[kind] then return false end
 if kind=="techniqueDiscovery" then subject=e.recipe
 elseif kind=="techniqueTeaching" then subject=e.technique; source=e.teacherIdentity or e.teacher
 elseif kind=="techniqueObservationLearned" then subject=e.technique; source=e.sourceIdentity or e.source
 elseif kind=="techniqueApplication" then subject=e.technique; detail=e.method
 elseif kind=="artifactCreation" then subject=e.id; detail=e.kind; source=e.creator
 elseif kind=="artifactNamed" then subject=e.id; detail=e.title
 elseif kind=="chestOrnamented" then subject=e.incarnation; detail=e.style
 elseif kind=="rainCatchmentBuilt" or kind=="rainWaterApplied" or kind=="rainExperiment" or kind=="rainImprovement" or kind=="rainReportReceived" or kind=="rainHarvest" or kind:sub(1,6)=="family" then subject=e.subject; detail=e.detail; source=e.source end
 local row={kind=kind,actor=person.identityKey,name=person:fullName(),subject=subject,tick=tick,detail=detail,source=source}
 if kind=="rainExperiment" then local ev={}; for _,k in ipairs({"source","method","incarnation","model","componentId","crop","fromTick","toTick","capacity","storedBefore","before","applied","after","growthBefore","growthAfter","weatherBefore","weatherAfter","season","parentSource","parentTick"}) do ev[k]=e[k] end; row.evidence=ev end
 return archiveAppend(row)
end
function WorldMemory.recordsPage(before,search)
 local rows={}; local more=false; before=type(before)=="number" and before or math.huge; search=type(search)=="string" and string.lower(string.sub(search,1,80)) or ""
 for i=#archiveRows,1,-1 do
  local r=archiveRows[i]; local text=r.name.." | "..r.kind.." | "..r.subject..(r.detail and " | "..r.detail or "")..(r.source and " | Source: "..r.source or "")
  if r.kind=="rainExperiment" and r.evidence then local e=r.evidence; text=text..string.format(" | Observed %d ticks; %s to %s; %s",e.toTick-e.fromTick,e.weatherBefore,e.weatherAfter,e.season)..(e.parentSource and (" | Earlier report: "..e.parentSource.." at "..e.parentTick) or "") end
  if i<before and (search=="" or string.find(string.lower(text.." "..r.actor),search,1,true)) then
   if #rows>=30 then more=true; break end
   rows[#rows+1]={id=i,tick=r.tick,actor=r.name,actorIdentity=r.actor,kind=r.kind,text=string.sub(text,1,800)}
  end
 end
 return {rows=rows,more=more,retained=#archiveRows,nextId=#archiveRows+1,omitted=archiveOmitted,capacity=archiveLimit}
end
function WorldMemory.archiveSummary()
 return {retained=#archiveRows,capacity=archiveLimit,omittedAttempts=archiveOmitted}
end
function WorldMemory.archiveRecent(limit,actor)
 local result={}; limit=math.min(archiveLimit,math.max(0,math.floor(tonumber(limit) or 20)))
 for i=#archiveRows,1,-1 do
  if #result>=limit then break end
  local row=archiveRows[i]
  if actor==nil or row.actor==actor then result[#result+1]=archiveCopy(row) end
 end
 return result
end
local function archiveExport()
 local rows={}; for i,r in ipairs(archiveRows) do rows[i]=archiveCopy(r) end
 return {version=1,rows=rows,omittedAttempts=archiveOmitted}
end
local function archiveImport(state)
 local rows,index={},{}; local omitted=0
 if state~=nil then
  assert(type(state)=="table" and state.version==1 and type(state.rows)=="table" and archiveInteger(state.omittedAttempts),"Invalid historical archive")
  assert(#state.rows<=archiveLimit,"Historical archive exceeds capacity")
  local n=0; for k in pairs(state.rows) do assert(archiveInteger(k) and k>=1 and k<=#state.rows,"Invalid archive row index"); n=n+1 end
  assert(n==#state.rows,"Sparse archive")
  for i,r in ipairs(state.rows) do
   assert(archiveValid(r),"Invalid historical record")
   local key=archiveKey(r); assert(not index[key],"Duplicate historical record")
   rows[i]=archiveCopy(r); index[key]=true
  end
  omitted=state.omittedAttempts
 end
 archiveRows,archiveIndex,archiveOmitted=rows,index,omitted
end
function WorldMemory.exportState()
	return {
		chronicle = Chronicle,
        historicalArchive = archiveExport(),
		memoryUnits = memoryUnits,
        olderMeetings = olderMeetings,
        decisionUnits = decisionUnits, nextDecisionId = nextDecisionId,
		nextMemoryId = nextMemoryId,
		worldState = worldState,
	}
end

-- Imports state from a saved data table. Rebuilds all internal indexes
-- (memoryUnitById, oathIndex, debtIndex, memoriesOfIndex) from the
-- stored memory units.
function WorldMemory.importState(state)
	if not state then return end
    archiveImport(state.historicalArchive)
 pendingLogs={}
 decisionUnits={};nextDecisionId=1
 for _,row in ipairs(type(state.decisionUnits)=="table" and state.decisionUnits or {}) do
  if type(row)=="table" and type(row.id)=="number" and row.id>=nextDecisionId and row.id%1==0 and row.id<9007199254740990 and row.type=="observed_decision" then
   decisionUnits[#decisionUnits+1]=copyFactValue(row);nextDecisionId=row.id+1
   if #decisionUnits>DECISION_MAX then table.remove(decisionUnits,1) end
  end
 end
 if type(state.nextDecisionId)=="number" and state.nextDecisionId%1==0 and state.nextDecisionId>=nextDecisionId and state.nextDecisionId<9007199254740990 then nextDecisionId=state.nextDecisionId end
	Chronicle = state.chronicle or {}
	memoryUnits = state.memoryUnits or {}
	nextMemoryId = state.nextMemoryId or 1
 olderMeetings={}
 local cutoff=memoryUnits[1] and memoryUnits[1].id or nextMemoryId
 local previous=0
 for _,row in ipairs(type(state.olderMeetings)=="table" and state.olderMeetings or {}) do
  if type(row)=="table" and row.category=="meeting" and type(row.id)=="number" and row.id%1==0 and row.id>previous and row.id<cutoff and type(row.metadata)=="table" then
   archiveMeeting(copyFactValue(row));previous=row.id
  end
 end
	if state.worldState then
		for k, v in pairs(state.worldState) do
			worldState[k] = v
		end
	end

	-- Rebuild lookup indexes
	memoryUnitById = {}
	oathIndex = {}
	debtIndex = {}
	memoriesOfIndex = {}

	for _, unit in ipairs(memoryUnits) do
		memoryUnitById[unit.id] = unit
		indexFact(unit)
	end

	print(string.format("[WorldMemory] Imported %d chronicle lines, %d memory units", #Chronicle, #memoryUnits))
end

-- ============================================================
-- PERSONAL HISTORY: OATHS, DEBTS, INTERPERSONAL MEMORIES
-- ============================================================
-- These store the vertical hierarchy of responsibility — the web of
-- obligations and memories that give player choices genuine weight.
-- An act of betrayal is NOT forgotten; its memory persists and influences
-- future interactions. Nothing is ephemeral.

-- Record an oath: a promise made by `person` to `target`.
-- Oaths are stored as memory units AND in a per-person index for fast lookup.

function WorldMemory.recordOath(person, target, tick, description, metadata)
	local personName = type(person) == "string" and person or person:fullName()
	local targetName = type(target) == "string" and target or target:fullName()

	local id = WorldMemory.storeMemoryUnit({
		tick = tick,
		type = "oath",
		actor = personName,
		subject = targetName,
		description = description,
		category = "oath",
		metadata = metadata or {},
	})


	WorldMemory.log(personName .. " swore an oath to " .. targetName .. ": " .. description)
	return id
end

-- Record a debt: an obligation owed by `person` to `target`.

function WorldMemory.recordDebt(person, target, tick, description, metadata)
	local personName = type(person) == "string" and person or person:fullName()
	local targetName = type(target) == "string" and target or target:fullName()

	local id = WorldMemory.storeMemoryUnit({
		tick = tick,
		type = "debt",
		actor = personName,
		subject = targetName,
		description = description,
		category = "debt",
		metadata = metadata or {},
	})


	WorldMemory.log(personName .. " owes a debt to " .. targetName .. ": " .. description)
	return id
end

-- Get all oaths made by a person.
function WorldMemory.getOaths(personName)
	local name = type(personName) == "string" and personName or personName:fullName()
	local ids = oathIndex[name] or {}
	local results = {}
	for _, id in ipairs(ids) do
		local unit = memoryUnitById[id]
		if unit then table.insert(results, unit) end
	end
	return results
end

-- Get all debts owed by a person.
function WorldMemory.getDebts(personName)
	local name = type(personName) == "string" and personName or personName:fullName()
	local ids = debtIndex[name] or {}
	local results = {}
	for _, id in ipairs(ids) do
		local unit = memoryUnitById[id]
		if unit then table.insert(results, unit) end
	end
	return results
end

-- Record a personal memory: how `observer` remembers `target`.
-- This is the interpersonal memory layer — characters react based on
-- their unique history with others.

function WorldMemory.recordPersonalMemory(observer, target, tick, description)
	local observerName = type(observer) == "string" and observer or observer:fullName()
	local targetName = type(target) == "string" and target or target:fullName()

	local id = WorldMemory.storeMemoryUnit({
		tick = tick,
		type = "personal_memory",
		actor = observerName,
		subject = targetName,
		description = description,
		category = "interpersonal",
	})


	return id
end

-- Get all memories that others have of a target person.
function WorldMemory.getMemoriesOf(targetName)
	local name = type(targetName) == "string" and targetName or targetName:fullName()
	local ids = memoriesOfIndex[name] or {}
	local results = {}
	for _, id in ipairs(ids) do
		local unit = memoryUnitById[id]
		if unit then table.insert(results, unit) end
	end
	return results
end

-- Get the complete personal history for a person: oaths, debts, and
-- memories others have of them. This is the "dossier" that WorldMeaning
-- uses to interpret how the community perceives this individual.
function WorldMemory.getPersonalHistory(personName)
	local name = type(personName) == "string" and personName or personName:fullName()
	return {
		oaths = WorldMemory.getOaths(name),
		debts = WorldMemory.getDebts(name),
		memoriesOf = WorldMemory.getMemoriesOf(name),
		actions = WorldMemory.queryMemory({ actor = name, limit = 50 }),
	}
end

return WorldMemory