-- WorldSave: the world remembers across sessions.
-- Maps to the WorldPersistence kernel layer — the deterministic foundation
-- that ensures every action has a PERMANENT CONSEQUENCE.
--
-- Handles DataStore I/O for the entire world state: time, resources,
-- structures, people (with all properties/relationships), clans, legends,
-- chronicle, memory units, and Frashokereti tracking.
--
-- API:
--   WorldSave.saveData(key, data) -> success, err
--   WorldSave.loadData(key) -> data or nil, err
--   WorldSave.startAutoSave(intervalSeconds, getSaveDataFunc)
--   WorldSave.bindToClose(getSaveDataFunc)
--   WorldSave.getSaveInfo() -> { lastSaveTick, lastSaveTime, saveCount }
--   WorldSave.isAvailable() -> bool

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local WorldSave = {}
local storageAudit={opens=0,legacyCalls=0}
function WorldSave.storageAudit() return {opens=storageAudit.opens,legacyCalls=storageAudit.legacyCalls} end

-- ============================================================
-- DATASTORE INITIALIZATION
-- ============================================================
-- In Studio edit mode, DataStores may not be available (requires API access).
-- We gracefully degrade: if DataStore fails, the simulation runs without
-- persistence (same as before this feature existed).

local store = nil
local storeAvailable = false
local initError = nil

-- This candidate is a disposable Studio playtest. Never read or write live saves in Studio.
-- Published-server persistence retains the guarded A4 path; no writer migration is active.
local cfg=require(script.Parent.Config)
local studio=RunService.IsStudio and RunService:IsStudio()
local testNamespace=cfg.STUDIO_SAVE_TEST_NAMESPACE
if cfg.LOCAL_CHECKPOINT_TOKEN~=nil then
 assert(studio and testNamespace==nil and not cfg.RESIDENT_PREVIEW and not cfg.RESIDENT_RESTORE_FIXTURE,'Local checkpoint requires isolated ordinary Studio world')
 assert(type(cfg.LOCAL_CHECKPOINT_TOKEN)=='string' and #cfg.LOCAL_CHECKPOINT_TOKEN==64 and cfg.LOCAL_CHECKPOINT_TOKEN:match('^[0-9a-f]+$'),'Invalid local checkpoint token')
end
if studio and testNamespace~=nil then
 assert(not cfg.RESIDENT_PREVIEW and not cfg.RESIDENT_RESTORE_FIXTURE,'resident preview cannot open storage')
 assert(type(testNamespace)=='string' and #testNamespace>=8 and #testNamespace<=40 and testNamespace:match('^[%w_%-]+$'),'invalid isolated Studio namespace')
 pcall(function()
  storageAudit.opens=storageAudit.opens+1
  store=DataStoreService:GetDataStore("HeelKawnStudioTest_v1",testNamespace)
  storeAvailable=store~=nil
 end)
elseif not studio then
 assert(not cfg.RESIDENT_PREVIEW and not cfg.RESIDENT_RESTORE_FIXTURE,'resident preview cannot open legacy storage')
 assert(testNamespace==nil,'Studio test namespace must not be published')
 pcall(function()
  storageAudit.opens=storageAudit.opens+1
  store = DataStoreService:GetDataStore("HeelKawnWorld_v1")
  storeAvailable = store~=nil
 end)
end

if not storeAvailable then
	initError = "DataStore not available (Studio without API access, or service error)"
	if not cfg.LOCAL_CHECKPOINT_TOKEN then warn("[WorldSave] " .. initError) end
end

-- ============================================================
-- SAVE METADATA
-- ============================================================

local saveInfo = {
	lastSaveTick = 0,
	lastSaveTime = 0,
	saveCount = 0,
	lastError = nil,
}

function WorldSave.getSaveInfo()
	return {
		lastSaveTick = saveInfo.lastSaveTick,
		lastSaveTime = saveInfo.lastSaveTime,
		saveCount = saveInfo.saveCount,
		lastError = saveInfo.lastError,
        projectionFailures=saveInfo.projectionFailures or 0,
        isolatedStudioTest=studio and testNamespace~=nil or false,
		available = storeAvailable,
        localCheckpoint=WorldSave.localInfo and WorldSave.localInfo() or nil,
	}
end

function WorldSave.isAvailable()
	return storeAvailable
end

-- ============================================================
-- DATA I/O
-- ============================================================
-- Wraps DataStore calls with error handling, retry logic, and metadata.
-- All data includes a schema version for future migrations.

local SCHEMA_VERSION = 1
local MAX_RETRIES = 3
local RETRY_BASE_DELAY = 2  -- seconds, exponential backoff base

-- ============================================================
-- SCHEMA MIGRATION
-- ============================================================
-- Stubs for future version upgrades. When the schema changes,
-- add migration functions here and call them from migrateSchema.

local migrations = {
	-- [1] = function(data) ... end,  -- v0 -> v1 (if ever needed)
	-- [2] = function(data) ... end,  -- v1 -> v2
}

local function migrateSchema(data)
	if not data or not data.version then return data end
	local v = data.version
	while v < SCHEMA_VERSION and migrations[v + 1] do
		local ok, result = pcall(migrations[v + 1], data)
		if ok and result then
			data = result
			data.version = v + 1
			v = v + 1
			print("[WorldSave] Migrated save data from v" .. tostring(v - 1) .. " to v" .. tostring(v))
		else
			warn("[WorldSave] Schema migration v" .. tostring(v) .. " -> v" .. tostring(v + 1) .. " failed: " .. tostring(result))
			break
		end
	end
	return data
end

-- ============================================================
-- RETRY HELPER
-- ============================================================
-- Retries a DataStore operation with exponential backoff.
-- Returns (success, result) from the operation function.

local function retryOperation(operationName, operationFunc)
	local lastErr = nil
	for attempt = 1, MAX_RETRIES do
		local success, result = pcall(operationFunc)
		if success then
			return true, result
		end
		lastErr = tostring(result)
		warn("[WorldSave] " .. operationName .. " attempt " .. attempt .. "/" .. MAX_RETRIES .. " failed: " .. lastErr)
		if attempt < MAX_RETRIES then
			local delay = RETRY_BASE_DELAY * (2 ^ (attempt - 1))  -- 2s, 4s, 8s
			task.wait(delay)
		end
	end
	return false, lastErr
end

local CHECKSUM_FORMAT="typed-v2"
local function computeChecksum(data,slice)
 local hash=0; local seen={}
 local function emit(v)
  for i=1,#v do hash=(hash*131+string.byte(v,i))%2147483647 end
 end
 local function scalar(v)
  local kind=type(v)
  if kind=="string" then return "s"..#v..":"..v end
  if kind=="boolean" then return v and "b1" or "b0" end
  if kind=="number" then assert(v==v and math.abs(v)<math.huge,"nonfinite save number"); if v==0 then v=0 end; return "n"..string.format("%.17g",v)..";" end
  error("unsupported save scalar: "..kind)
 end
 local function walk(t,depth)
  assert(type(t)=="table" and not seen[t] and depth<=80,"invalid save table")
  if slice then slice() end
  seen[t]=true
  -- The common wire forms have fixed canonical order. Check the complete key
  -- set before using that order, including for data decoded from disk.
  if depth>0 and getmetatable(t)==nil then
   local first=next(t)
   if first=="rows" and next(t,first)==nil and type(t.rows)=="table" then
    emit("t1{s4:rows");walk(t.rows,depth+1);emit("}");seen[t]=nil;return
   elseif first==1 and next(t,1)==2 and next(t,2)==nil then
    local left,right=t[1],t[2]
    emit("t2{n1;")
    if type(left)=="table" then walk(left,depth+1) else emit(scalar(left)) end
    emit("n2;")
    if type(right)=="table" then walk(right,depth+1) else emit(scalar(right)) end
    emit("}");seen[t]=nil;return
   end
  end
  local keys={}
  for k in pairs(t) do
   if depth~=0 or k~="checksum" then
    assert(type(k)=="string" or type(k)=="number","invalid save key")
    keys[#keys+1]={key=k,encoded=scalar(k)}
   end
  end
  table.sort(keys,function(a,b) return a.encoded<b.encoded end)
  emit("t"..#keys.."{")
  for _,entry in ipairs(keys) do
   emit(entry.encoded); local v=t[entry.key]
   if type(v)=="table" then walk(v,depth+1) else emit(scalar(v)) end
  end
  emit("}"); seen[t]=nil
 end
 walk(data,0); return hash
end
local function prepareSave(data)
 if type(data)~="table" then return false,"Invalid save projection" end
 data.version=SCHEMA_VERSION; data.savedAt=os.time(); data.checksumFormat=CHECKSUM_FORMAT; data.checksum=nil
 local ok,hash=pcall(computeChecksum,data)
 if not ok then return false,tostring(hash) end
 data.checksum=hash; return true
end
local function verifySave(data)
 if type(data)~="table" or data.version~=SCHEMA_VERSION or data.checksumFormat~=CHECKSUM_FORMAT or type(data.checksum)~="number" then return false,"Unverified legacy or incompatible save; recovery required" end
 local ok,hash=pcall(computeChecksum,data)
 if not ok or hash~=data.checksum then return false,"Checksum mismatch" end
 return true
end

function WorldSave.saveData(key, data)
	storageAudit.legacyCalls=storageAudit.legacyCalls+1
	if WorldSave.localEnabled and WorldSave.localEnabled() then return false,"Canonical local checkpoint provider active; legacy DataStore writer refused" end
	if not storeAvailable then
		return false, "DataStore not available"
	end

	local valid,why=prepareSave(data)
	if not valid then return false,why end

	local success, result = retryOperation("SaveData(" .. key .. ")", function()
		store:SetAsync(key, data)
	end)

	if success then
		saveInfo.lastSaveTime = os.time()
		saveInfo.saveCount += 1
		saveInfo.lastError = nil
		return true
	else
		saveInfo.lastError = tostring(result)
		warn("[WorldSave] Save failed for key '" .. key .. "' after " .. MAX_RETRIES .. " attempts: " .. tostring(result))
		return false, tostring(result)
	end
end

function WorldSave.loadData(key)
 storageAudit.legacyCalls=storageAudit.legacyCalls+1
	if not storeAvailable then
		return nil, "DataStore not available"
	end

	local success, data = retryOperation("LoadData(" .. key .. ")", function()
		return store:GetAsync(key)
	end)

	if not success then
		saveInfo.lastError = tostring(data)
		warn("[WorldSave] Load failed for key '" .. key .. "' after " .. MAX_RETRIES .. " attempts: " .. tostring(data))
		return nil, tostring(data)
	end

	if data==nil then
		-- No save data exists (first run)
		return nil, nil
	end

 local valid,why=verifySave(data)
 if not valid then return nil,why end

	return data, nil
end

-- ============================================================
-- BACKUP SAVE
-- ============================================================
-- Before overwriting the primary save, write to a backup key.
-- This provides one level of rollback if the primary save is corrupted.

function WorldSave.saveWithBackup(key, data)
 storageAudit.legacyCalls=storageAudit.legacyCalls+1
	if not storeAvailable then
		return false, "DataStore not available"
	end

 local valid,why=prepareSave(data); if not valid then return false,why end
	-- First, try to load existing primary save to back it up
	local existing,readErr = WorldSave.loadData(key)
 if readErr then return false,"Existing save not verified: "..tostring(readErr) end
 if not existing then
  local backup,backupErr=WorldSave.loadData(key.."_Backup")
  if backup or backupErr then return false,"Backup exists or is unverified; explicit recovery required" end
 end
	if existing then
		local backupKey = key .. "_Backup"
		local bkSuccess, bkErr = WorldSave.saveData(backupKey, existing)
		if not bkSuccess then
			warn("[WorldSave] Failed to create backup: " .. tostring(bkErr))
			return false,"Backup failed; primary retained"
		end
	end

	-- Now save the new data to primary key
	return WorldSave.saveData(key, data)
end

-- ============================================================
-- AUTO-SAVE
-- ============================================================
-- Periodic save loop. getSaveDataFunc should return a serializable table
-- containing the full world state.

-- One protected attempt; never replaces a verified backup after a failed projection.
function WorldSave.captureAndSave(getSaveDataFunc, saveKey, writer)
 local ok,data=pcall(getSaveDataFunc)
 if not ok or type(data)~="table" then
  saveInfo.lastError="Save projection failed: "..tostring(data)
  saveInfo.projectionFailures=(saveInfo.projectionFailures or 0)+1
  warn("[WorldSave] "..saveInfo.lastError); return false,saveInfo.lastError
 end
 local valid,why=prepareSave(data)
 if not valid then
  saveInfo.lastError="Save projection invalid: "..tostring(why)
  saveInfo.projectionFailures=(saveInfo.projectionFailures or 0)+1
  warn("[WorldSave] "..saveInfo.lastError); return false,saveInfo.lastError
 end
 local called,success,err=pcall(writer or WorldSave.saveWithBackup,saveKey,data)
 if not called or success~=true then
  saveInfo.lastError=tostring(called and err or success)
  warn("[WorldSave] Save failed: "..saveInfo.lastError); return false,saveInfo.lastError
 end
 saveInfo.lastError=nil; saveInfo.lastSaveTick=data.simTick or saveInfo.lastSaveTick
 return true,data
end
function WorldSave.startAutoSave(intervalSeconds, getSaveDataFunc, saveKey)
 storageAudit.legacyCalls=storageAudit.legacyCalls+1
	saveKey = saveKey or "HeelKawnWorld"
	if not storeAvailable then
		warn("[WorldSave] Auto-save disabled — DataStore not available")
		return
	end

	task.spawn(function()
		while true do
			task.wait(intervalSeconds)
			local success,data=WorldSave.captureAndSave(getSaveDataFunc,saveKey)
   if success then print("[WorldSave] Auto-saved at tick "..tostring(data.simTick)) end
		end
	end)
end

-- ============================================================
-- BIND TO CLOSE
-- ============================================================
-- Save when the server shuts down. This must be fast (30 second limit).
-- Uses BindToClose which fires before the server fully shuts down.

function WorldSave.bindToClose(getSaveDataFunc, saveKey)
 storageAudit.legacyCalls=storageAudit.legacyCalls+1
	saveKey = saveKey or "HeelKawnWorld"
	if not storeAvailable then
		return
	end

	game:BindToClose(function()
  local success,data=WorldSave.captureAndSave(getSaveDataFunc,saveKey)
  if success then print("[WorldSave] Saved on server close (tick "..tostring(data.simTick)..")") end
	end)
end

-- ============================================================
-- PLAYER DATA I/O
-- ============================================================
-- Per-player save/load using the same DataStore with a "Player_" key prefix.
-- This persists player HeelKawnian state (alignment, skills, inventory,
-- relationships, clan, memories) across sessions.

function WorldSave.savePlayerData(userId, data)
 storageAudit.legacyCalls=storageAudit.legacyCalls+1
	if not storeAvailable then
		return false, "DataStore not available"
	end

	local valid,why=prepareSave(data)
	if not valid then return false,why end

	local key = "Player_" .. tostring(userId)
	local success, result = retryOperation("SavePlayerData(" .. key .. ")", function()
		store:SetAsync(key, data)
	end)

	if success then
		return true
	else
		warn("[WorldSave] Player save failed for " .. tostring(userId) .. " after " .. MAX_RETRIES .. " attempts: " .. tostring(result))
		return false, tostring(result)
	end
end

function WorldSave.loadPlayerData(userId)
 storageAudit.legacyCalls=storageAudit.legacyCalls+1
	if not storeAvailable then
		return nil, "DataStore not available"
	end

	local key = "Player_" .. tostring(userId)
	local success, data = retryOperation("LoadPlayerData(" .. key .. ")", function()
		return store:GetAsync(key)
	end)

	if not success then
		return nil, tostring(data)
	end

	if data==nil then
		return nil, nil  -- No save data for this player (first join)
	end

 local valid,why=verifySave(data)
 if not valid then return nil,why end

	return data, nil
end

-- ============================================================
-- LOAD OR NEW
-- ============================================================
-- Attempts to load saved data. Returns (data, true) if loaded,
-- (nil, false) if no save exists or DataStore unavailable.

function WorldSave.loadOrNew(saveKey)
 storageAudit.legacyCalls=storageAudit.legacyCalls+1
	saveKey = saveKey or "HeelKawnWorld"
	if not storeAvailable then
		return nil, false, "DataStore not available"
	end

	local data, err = WorldSave.loadData(saveKey)
	if data then
		print("[WorldSave] Loaded saved world from '" .. saveKey .. "' (version " ..
			tostring(data.version) .. ", saved at " .. os.date("%Y-%m-%d %H:%M:%S", data.savedAt or 0) .. ")")
		return data, true, nil
	end

 -- Backup is evidence for an explicit recovery, not a silently adopted world.
 local backup,bErr=WorldSave.loadData(saveKey.."_Backup")
 if backup then return nil,false,"Verified backup available; explicit recovery required" end
 if bErr and not err then return nil,false,"Backup not verified: "..tostring(bErr) end

	return nil, false, err
end

-- Insert inside WorldSave.lua before return WorldSave. Uses existing private
-- store, verifySave, computeChecksum, retryOperation and saveInfo.
-- Same primary/backup keys; v2 envelope deliberately refused by A4 readers.
do
 local V={}; WorldSave.Continuity=V
 local function integer(n) return type(n)=='number' and n>=0 and n<9007199254740991 and n%1==0 end
 local function scalar(v) local t=type(v); if t=='number' then assert(v==v and math.abs(v)<math.huge,'nonfinite') elseif t~='string' and t~='boolean' then error('unsupported scalar '..t) end; return v end
 local function eq(a,b)
  if type(a)~=type(b) then return false end
  if type(a)~='table' then return a==b end
  for k,v in pairs(a) do if not eq(v,b[k]) then return false end end; for k in pairs(b) do if a[k]==nil then return false end end; return true
 end
 -- A table is encoded as sorted dense rows; preserves sparse/mixed/numeric keys
 -- without depending on Roblox's JSON object key coercion. No live table aliases.
 local function keyBefore(a,b)
  if type(a)==type(b) then return a<b end
  return type(a)<type(b)
 end
 local function encode(v,seen,depth)
  if type(v)~='table' then return scalar(v) end
  assert(depth<=80 and not seen[v] and getmetatable(v)==nil,'invalid table'); seen[v]=true
  local keys={};local ordered=true
  for k in pairs(v) do
   assert(type(k)=='string' or type(k)=='number','invalid key');scalar(k)
   if ordered and #keys>0 and keyBefore(k,keys[#keys]) then ordered=false end
   keys[#keys+1]=k
  end
  if not ordered then table.sort(keys,keyBefore) end
  local rows=table.create(#keys)
  for i,k in ipairs(keys) do rows[i]={k,encode(v[k],seen,depth+1)} end
  seen[v]=nil; return {rows=rows}
 end
 local function decode(v,depth)
  if type(v)~='table' then return scalar(v) end
  assert(depth<=80 and type(v.rows)=='table','invalid wire table'); for k in pairs(v) do assert(k=='rows','unknown wire field') end
  local n=0; for k in pairs(v.rows) do assert(integer(k) and k>=1,'invalid row index'); n=n+1 end
  local t={}; for i=1,n do local r=v.rows[i]; assert(type(r)=='table' and r[1]~=nil and r[2]~=nil,'missing row'); for k in pairs(r) do assert(k==1 or k==2,'invalid row') end
   local k=scalar(r[1]); assert(type(k)=='number' or type(k)=='string','bad key'); assert(t[k]==nil,'duplicate key'); t[k]=decode(r[2],depth+1)
  end; return t
 end
 function V.encode(data) return encode(data,{},0) end
 function V.decode(data) return decode(data,0) end
 local function copy(v) return V.decode(V.encode(v)) end
 function V.clone(data) return copy(data) end
 local function payload(data) local d=copy(data); d.version=nil; d.savedAt=nil; d.checksumFormat=nil; d.checksum=nil; return d end
 local function validWorld(data)
  assert(type(data)=='table' and integer(data.simTick) and type(data.people)=='table' and type(data.time)=='table','not world snapshot')
 end
 local function unpackRaw(raw)
  if raw==nil then return nil,0 end
  assert(type(raw)=='table','invalid raw save')
  if raw.version==1 then local ok,why=verifySave(raw); assert(ok,why); local data=payload(raw); validWorld(data); return data,0 end
  assert(raw.version==2 and raw.checksumFormat=='typed-wire-v1' and integer(raw.revision) and raw.revision>=1 and type(raw.writer)=='string' and #raw.writer>0 and integer(raw.savedAt),'incompatible envelope')
  for k in pairs(raw) do assert(k=='version' or k=='checksumFormat' or k=='revision' or k=='writer' or k=='savedAt' or k=='wire' or k=='checksum','unknown envelope field') end
  assert(raw.checksum==computeChecksum(raw),'checksum mismatch'); local data=V.decode(raw.wire); validWorld(data); assert(eq(V.encode(data),raw.wire),'noncanonical wire'); return data,raw.revision
 end
 function V.inspect(raw) local ok,d,rev=pcall(unpackRaw,raw); if not ok then return nil,nil,tostring(d) end; return d,rev end
 local function envelope(data,rev,writer)
  validWorld(data); local raw={version=2,checksumFormat='typed-wire-v1',revision=rev,writer=writer,savedAt=os.time(),wire=V.encode(payload(data))}; raw.checksum=computeChecksum(raw); return raw
 end
 -- Explicit local fixture export; no DataStore writes.
 function V.fixture(data) return envelope(data,1,'studio-fixture') end
 function V.localEnvelope(data,revision,onDetached)
  validWorld(data)
  assert(integer(revision) and revision>0 and data.continuity==nil,"Invalid local revision")
  -- V.encode constructs detached scalar/key rows. No deep-copy-decode-reencode loop.
  local env={version=2,checksumFormat='typed-wire-v1',revision=revision,writer='hearth',savedAt=os.time(),wire=V.encode(data)}
  -- All game state is detached at this point. Never yield over live tables.
  local slice=onDetached and onDetached()
  env.checksum=computeChecksum(env,slice)
  return env
 end
 -- Backend contract: read(key)->ok,raw; cas(key,callback)->ok,committedRaw.
 -- callback returns nil to cancel; may be retried by Roblox; must not yield.
 local function authority(backend,data)
  if type(backend.validate)~='function' then return false end
  local co=coroutine.create(backend.validate); local ok,result=coroutine.resume(co,copy(data)); return ok and coroutine.status(co)=='dead' and result==true
 end
 function V.open(backend,key,writer)
  assert(type(writer)=='string' and #writer>0,'writer token required')
  if type(backend.validate)~='function' then return nil,'canonical validator required' end
  local ok,raw=backend.read(key); if not ok then return nil,'primary read failed' end
  local data,rev,err=V.inspect(raw); if err then return nil,err end
  local bkOK,bk=backend.read(key..'_Backup'); if not bkOK then return nil,'backup read failed' end
  local bData,bRev,bErr=V.inspect(bk); if bErr then return nil,'backup unverified: '..bErr end
  if (raw and raw.version~=2) or (bk and bk.version~=2) then return nil,'verified legacy snapshot requires explicit migration; writer not opened' end
  if (raw==nil and bk~=nil) or (bRev and bRev>rev) or (bRev==rev and rev>0 and not eq(raw,bk)) then return nil,'explicit recovery required' end
  if (data and not authority(backend,data)) or (bData and not authority(backend,bData)) then return nil,'canonical population validation failed' end
  return {backend=backend,key=key,writer=writer,expected=raw and copy(raw),revision=rev,loaded=data,busy=false,fenced=false},nil
 end
 function V.save(h,data)
  if h.busy or h.fenced then return false,'writer busy or fenced' end
  h.busy=true
  local ok,success,why=pcall(function()
   assert(integer(h.revision+1),'revision exhausted')
   if h.expected then local previous=assert(V.inspect(h.expected)); assert(data.simTick>=previous.simTick,'simulation tick regression'); assert(previous.continuity and data.continuity and data.continuity.world==previous.continuity.world and data.continuity.authorityMode==previous.continuity.authorityMode,'world namespace or authority changed') end
   assert(type(data.continuity)=='table' and type(data.continuity.world)=='string' and #data.continuity.world>0 and data.continuity.authorityMode=='fresh-alias-v1','canonical snapshot required')
   local candidate=envelope(data,h.revision+1,h.writer) -- frozen before I/O
   local frozen=assert(V.inspect(candidate)); assert(authority(h.backend,frozen),'canonical population validation failed')
   if h.backend.check then assert(h.backend.check(candidate)==true,'wire preflight refused') end
   local expected=h.expected
   -- Backup cannot move backwards, nor silently replace an invalid backup.
   if expected then
    h.inBackup=true
    local bOK,back=h.backend.cas(h.key..'_Backup',function(cur)
     local _,rev,err=V.inspect(cur); if err or rev>h.revision or (cur and cur.version~=2) then return nil end
     if cur~=nil and rev==h.revision and rev>0 and not eq(cur,expected) then return nil end
     return copy(expected)
    end)
    h.inBackup=false; if not bOK or not eq(back,expected) then h.fenced=true; return false,'backup refused or uncertain; stop writer' end
   else
    local bOK,back=h.backend.read(h.key..'_Backup'); if not bOK or back~=nil then h.fenced=true; return false,'backup absence no longer verified' end
   end
   h.inPrimary=true -- an exception/uncertain primary call must fence the handle
   local pOK,written=h.backend.cas(h.key,function(cur)
    if eq(cur,candidate) then return copy(cur) end -- retry after committed response lost
    if not eq(cur,expected) then return nil end
    local _,_,err=V.inspect(cur); if err then return nil end
    return copy(candidate)
   end)
   if not pOK or not eq(written,candidate) then h.fenced=true; return false,'primary conflict or uncertain commit; stop writer' end
   h.expected=copy(candidate); h.revision=candidate.revision; h.inPrimary=false; h.fenced=false; return true
  end)
  h.busy=false
  if not ok then if h.inPrimary or h.inBackup then h.fenced=true end; return false,tostring(success) end
  return success,why
 end
end

-- HK280 isolated local physical checkpoint, disabled in the shared place.
-- Separate loopback service; never use the Qwen transport, live DataStore, or player saves.
do
 local token=cfg.LOCAL_CHECKPOINT_TOKEN
 local generation=nil;local loadedTick=nil;local fenced=false;local busy=false
 local committedBytes,deltaBytes,peakBytes=0,0,0
 local limit=32*1024*1024;local chunk=24000
 if token~=nil then
  assert(studio and not cfg.RESIDENT_PREVIEW and not cfg.RESIDENT_RESTORE_FIXTURE and testNamespace==nil and not storeAvailable,'Local checkpoint must be isolated Studio')
  assert(type(token)=='string' and #token==64 and token:match('^[0-9a-f]+$'),'Invalid local checkpoint token')
 end
 -- HK340 service-aware fallback: probe the local checkpoint service once at startup.
 -- If the launcher is not running, Studio continues in a temporary direct-mode world
 -- instead of hard-erroring. Saved worlds require the launcher; never pretend otherwise.
 local checkpointURL='ws://localhost:8768'
 local playRun=cfg.LOCAL_WORLD_MENU and game:GetService('HttpService'):GenerateGUID(false) or nil
 WorldSave.playRun=playRun
 local serviceUp=false
 if token~=nil and studio then
  local probeOK=pcall(function()
   local http=game:GetService('HttpService')
   local ws=http:CreateWebStreamClient(Enum.WebStreamClientType.WebSocket,{Url=checkpointURL})
   local links={};local err,closed=false,false
   links[#links+1]=ws.Error:Connect(function()err=true end)
   links[#links+1]=ws.Closed:Connect(function()closed=true end)
   local deadline=os.clock()+8
   while ws.ConnectionState~=Enum.WebStreamClientState.Open and not err and not closed and os.clock()<deadline do task.wait(.05) end
   local up=ws.ConnectionState==Enum.WebStreamClientState.Open and not err and not closed
   for _,c in ipairs(links) do c:Disconnect() end
   pcall(function()ws:Close()end)
   assert(up)
  end)
  serviceUp=probeOK
  if not serviceUp then
   print('[HeelKawn][WorldSave] Local checkpoint service unreachable. Continuing in temporary Studio world; progress will NOT be saved. Start the launcher for saved worlds.')
  end
 end
 function WorldSave.localEnabled() return token~=nil and serviceUp end
 function WorldSave.localInfo() return {enabled=token~=nil and serviceUp,serviceConfigured=token~=nil,available=token~=nil and serviceUp and generation~=nil and not fenced,generation=generation or 0,fenced=fenced,busy=busy,lastLoadedTick=loadedTick,bytes=committedBytes,deltaBytes=deltaBytes,peakBytes=peakBytes,byteLimit=limit} end
 local function int(n) return type(n)=='number' and n>=0 and n<9007199254740991 and n%1==0 end
 local toHex={}
 for n=0,255 do toHex[string.char(n)]=string.format('%02x',n) end
 local function hex(s) return (s:gsub('.',toHex)) end
 local function unhex(s,n)
  assert(type(s)=='string' and #s==2*n and not s:find('[^0-9a-f]'),'Invalid checkpoint chunk')
  return (s:gsub('..',function(c)return string.char(tonumber(c,16))end))
 end
 local function exchange(operation)
  assert(token~=nil and studio,'Local checkpoint disabled')
  local http=game:GetService('HttpService')
  local ws=http:CreateWebStreamClient(Enum.WebStreamClientType.WebSocket,{Url=checkpointURL})
  local links={};local err,closed,reply,waiting=nil,false,nil,nil
  local function close() for _,c in ipairs(links) do c:Disconnect() end;pcall(function()ws:Close()end) end
  local ok,result=pcall(function()
   links[#links+1]=ws.Error:Connect(function()err=true end)
   links[#links+1]=ws.Closed:Connect(function()closed=true end)
   links[#links+1]=ws.MessageReceived:Connect(function(raw)
    local good,r=pcall(function()return http:JSONDecode(raw)end)
    if good and type(r)=='table' and r.id==waiting and type(r.result)=='table' then reply=r.result end
   end)
   local deadline=os.clock()+8
   while ws.ConnectionState~=Enum.WebStreamClientState.Open and not err and not closed and os.clock()<deadline do task.wait(.05) end
   assert(ws.ConnectionState==Enum.WebStreamClientState.Open and not err and not closed,'Local checkpoint connection unavailable')
   local sessionDeadline=os.clock()+180
   local function call(op,data)
    assert(os.clock()<sessionDeadline and not err and not closed,'Local checkpoint transaction interrupted')
    data=data or {};waiting=http:GenerateGUID(false);reply=nil;data.id=waiting;data.op=op;data.token=token;data.run=playRun
    ws:Send(http:JSONEncode(data))
    local stop=math.min(sessionDeadline,os.clock()+((op=="chamber" or op=="audit" or op=="commit" or op=="load" or op:sub(1,5)=="menu_") and 55 or 10))
    while not reply and not err and not closed and os.clock()<stop do task.wait() end
    assert(reply and not err and not closed,'Local checkpoint response unavailable')
    local r=reply;waiting=nil;assert(not r.error,tostring(r.error));return r
   end
   return operation(call,http)
  end)
  close();if not ok then error(result,0) end;return result
 end
 function WorldSave.worldMenu(op,mode,name,page)
  assert(cfg.LOCAL_WORLD_MENU==true and generation==nil,"World selection is closed")
  return exchange(function(call)
   if op=="list" then return call("menu_list",{page=page}) end
   if op=="select" then return call("menu_select",{mode=mode,name=name}) end
   -- HK340 world management: forwarded to the local checkpoint service.
   -- The launcher must implement these ops; unknown ops return an honest error.
   if op=="rename" then return call("menu_rename",{name=name,to=mode}) end
   if op=="deleteMany" then return call("menu_delete_many",{names=name,confirm=mode}) end
   if op=="delete" then return call("menu_delete",{name=name,confirm=mode}) end
   if op=="backup" then return call("menu_backup",{name=name}) end
   if op=="info" then return call("menu_info",{name=name}) end
   error("Unknown world menu operation")
  end)
 end
 function WorldSave.checkIdle()
  return exchange(function(call)return call("idle")end).idle==true
 end
 function WorldSave.keeperProof(site)
  return exchange(function(call)return call("keeper",{site=site})end)
 end
 function WorldSave.councilProof(site)
  return exchange(function(call)return call("chamber",{site=site})end)
 end
 function WorldSave.checkReceipts(run)
  local ok,r=pcall(exchange,function(call)return call("audit")end)
  if not ok then return "Check unavailable. Save first and check that the launcher is running." end
  if r.run~=run then return "That checkpoint belongs to an earlier session. Save and check again." end
  if r.learners then
   return "Snapshot "..r.generation.." at tick "..r.tick.."    /    "..r.learners.."/"..r.total.." residents with outcomes    •    "..r.samples.." results    •    "..r.forums.."/5 boards\nQwen this run    /    "..r.entered.."/"..r.total.." entered a choice    •    "..(r.online and "session matched" or "live session unconfirmed")
  end
  return "Save "..r.generation.."  •  tick "..r.tick.."  /  "..(r.online and "Qwen session matched" or "Live Qwen unconfirmed").."  /  "..r.entered.."/"..r.total.." starts  •  "..r.letters.." authors"..(r.entered<r.total and "  /  Awaiting "..r.missing or "")
 end
 function WorldSave.noteFault(tick,detail)
  if not token then return end
  task.spawn(function()
   pcall(exchange,function(call) return call("fault",{tick=tick,detail=tostring(detail):sub(1,1800)}) end)
  end)
 end
 function WorldSave.loadLocalCheckpoint()
  assert(token and generation==nil and not fenced,'Local checkpoint already initialized or fenced')
  local ok,result=pcall(exchange,function(call,http)
   local info=call('load');assert(int(info.generation) and int(info.tick) and int(info.bytes) and info.bytes<=limit,'Invalid checkpoint header')
   if info.generation==0 then assert(info.bytes==0 and info.tick==0,'Invalid empty checkpoint');return {generation=0} end
   assert(info.bytes>0,'Empty checkpoint body')
   local parts={}
   for at=0,info.bytes-1,chunk do local r=call('read',{offset=at});assert(r.offset==at,'Checkpoint offset mismatch');parts[#parts+1]=unhex(r.hex,math.min(chunk,info.bytes-at)) end
   local raw=http:JSONDecode(table.concat(parts));local data,rev,why=WorldSave.Continuity.inspect(raw)
   assert(data and rev and not why and data.simTick==info.tick and not data.continuity,'Local checkpoint envelope or world mismatch')
   return {data=data,generation=info.generation,tick=info.tick,bytes=info.bytes}
  end)
  if not ok then fenced=true;saveInfo.lastError=tostring(result);return nil,false,saveInfo.lastError end
  generation=result.generation;loadedTick=result.tick
  committedBytes=result.bytes or 0;peakBytes=committedBytes
  game:GetService("Workspace"):SetAttribute("HKVerifiedBytes",committedBytes)
  if loadedTick then
   local ws=game:GetService('Workspace')
   ws:SetAttribute('HKLoadedTick',loadedTick);ws:SetAttribute('HKLoadedGen',generation)
  end
  saveInfo.lastSaveTick=loadedTick or 0
  return result.data,result.data~=nil,nil
 end
 local function exactJSON(env,slice)
  local http=game:GetService("HttpService")
  local bytes=http:JSONEncode(env)
  local check=http:JSONDecode(bytes)
  if check.checksum==computeChecksum(check,slice) then return bytes end
  check=nil;bytes=nil
  -- Some JSON implementations round floating point values. Emit the sealed data with 17 significant digits.
  local cache={}
  local function emit(t)
   if type(t)=="number" then return string.format("%.17g",t) end
   if type(t)~="table" then
    if not cache[t] then cache[t]=http:JSONEncode(t) end
    return cache[t]
   end
   if slice then slice() end
   local a={}
   if t[1]~=nil or next(t)==nil then
    for i,v in ipairs(t) do a[i]=emit(v) end
    return "["..table.concat(a,",").."]"
   end
   for k,v in pairs(t) do a[#a+1]=emit(k)..":"..emit(v) end
   return "{"..table.concat(a,",").."}"
  end
  bytes=emit(env)
  check=http:JSONDecode(bytes)
  assert(check.checksum==computeChecksum(check,slice),"Local JSON precision loss")
  return bytes
 end
 function WorldSave.saveLocalCheckpoint(getSaveDataFunc)
  if not token or generation==nil or fenced or busy then return false,'Local checkpoint unavailable, fenced or busy' end
  busy=true
  -- Capture the same guarded complete-tick world projection. Freeze all tables
  -- before the first transport yield. No physical action is retried on failure.
  local began=os.clock()
  local ws=game:GetService("Workspace")
  ws:SetAttribute("HKSavePhase","Capturing")
  local pausedAt,peak,frames=began,0,0
  local visits=0
  local function slice(force)
   visits+=1
   if not force and visits%256~=0 then return end
   local spent=os.clock()-pausedAt
   if spent<.005 then return end
   peak=math.max(peak,spent)
   frames+=1
   task.wait()
   pausedAt=os.clock()
  end
  local function detached()
   ws:SetAttribute("HKSavePhase","Preparing")
   ws:SetAttribute("HKSaveCaptureMs",(os.clock()-began)*1000)
   slice(true)
   return slice
  end
  local captured,raw,tick=pcall(function()
   local data=getSaveDataFunc();assert(type(data)=='table' and int(data.simTick) and not data.continuity,'Invalid isolated world projection')
   if loadedTick~=nil and data.simTick<loadedTick then return nil,data.simTick end
   local env=WorldSave.Continuity.localEnvelope(data,generation+1,detached)
   slice(true)
   local bytes=exactJSON(env,slice);assert(#bytes>0 and #bytes<=limit,'Checkpoint exceeds bounded local transfer size')
   return bytes,data.simTick
  end)
  if not captured then busy=false;ws:SetAttribute("HKSavePhase","Capture failed");saveInfo.lastError=tostring(raw);saveInfo.projectionFailures=(saveInfo.projectionFailures or 0)+1;return false,saveInfo.lastError end
  if not raw then busy=false;ws:SetAttribute("HKSavePhase","Waiting for tick");return false,'No newer complete tick' end
  ws:SetAttribute("HKSavePeakSliceMs",1000*math.max(peak,os.clock()-pausedAt))
  ws:SetAttribute("HKSaveYields",frames)
  local uploadAt=os.clock()
  ws:SetAttribute("HKSavePhase","Uploading")
  ws:SetAttribute("HKSavePrepareMs",1000*(uploadAt-began))
  local function send(call)
   local function metric(name)
    local x=game:GetService("Workspace"):GetAttribute(name)
    if type(x)=="number" and x>=0 and x<1e10 then return math.floor(x) end
    return 0
   end
   local r=call('begin',{generation=generation,bytes=#raw,tick=tick,proposals=metric("HeelKawnModelProposals"),applied=metric("HeelKawnModelApplied"),peakMs=metric("HearthPeakMs"),heapKB=metric("HearthHeapKB"),frameMs=metric("HearthFrameMs")});assert(r.accepted==true,'Checkpoint upload refused')
   for at=0,#raw-1,chunk do
    local last=math.min(at+chunk,#raw);local ack=call('write',{offset=at,hex=hex(raw:sub(at+1,last))});assert(ack.bytes==last,'Checkpoint chunk acknowledgment mismatch')
   end
   local ack=call('commit');assert(ack.generation==generation+1 and ack.readback==true and ack.bytes==#raw and ack.tick==tick,'Checkpoint readback mismatch');return ack.generation
  end
  local ok,committed=pcall(exchange,send)
  if not ok and (tostring(committed):find("connection unavailable",1,true) or tostring(committed):find("response unavailable",1,true) or tostring(committed):find("transaction interrupted",1,true)) then
   -- Resend these same bytes and expected generation once. Idempotent on a lost acknowledgement.
   task.wait(.3)
   ok,committed=pcall(exchange,send)
  end
  busy=false
  if not ok then fenced=true;ws:SetAttribute("HKSavePhase","Upload halted");saveInfo.lastError=tostring(committed);return false,saveInfo.lastError end
  generation=committed;loadedTick=tick
  deltaBytes=committedBytes>0 and #raw-committedBytes or 0;committedBytes=#raw;peakBytes=math.max(peakBytes,#raw)
  ws:SetAttribute("HKSavePhase","Verified")
  ws:SetAttribute("HKSaveUploadMs",1000*(os.clock()-uploadAt))
  ws:SetAttribute('HKSizeDelta',deltaBytes);ws:SetAttribute('HKPeakBytes',peakBytes)
  ws:SetAttribute('HKVerifiedTick',tick);ws:SetAttribute('HKVerifiedBytes',#raw);ws:SetAttribute('HKVerifiedGen',generation)
  saveInfo.lastSaveTime=os.time();saveInfo.lastSaveTick=tick;saveInfo.saveCount+=1;saveInfo.lastError=nil
  return true,tick
 end
 function WorldSave.startLocalAutoSave(interval,getSaveDataFunc)
  assert(token and generation~=nil and not fenced,'Local checkpoint not initialized')
  task.spawn(function()
   while not fenced do
    task.wait(interval);local ok,result=WorldSave.saveLocalCheckpoint(getSaveDataFunc)
    if ok then print('[HK280 local checkpoint] committed tick '..tostring(result)) elseif fenced then warn('[HK280 local checkpoint] writer fenced; last verified checkpoint retained') end
   end
  end)
  game:BindToClose(function() WorldSave.saveLocalCheckpoint(getSaveDataFunc) end)
 end
end

return WorldSave