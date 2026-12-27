-- Read-only. Use Studio SERVER command bar during Play. Summary is always printed.
-- Change includeEvents to true to print the retained event ledger (potentially large).
local includeEvents=false
local w=game:GetService('Workspace')
local http=game:GetService('HttpService')
local export=game:GetService('ServerStorage'):FindFirstChild('HeelKawnShadowExport248')
assert(export and export:IsA('BindableFunction'),'Shadow export unavailable; check build, server context and flag.')
local r=export:Invoke(includeEvents)
local rows=r.events;r.events=nil
r.completedTick=w:GetAttribute('HeelKawnCompletedTick');r.requestedSpeed=w:GetAttribute('HeelKawnRequestedSpeed');r.effectiveSpeed=w:GetAttribute('HeelKawnEffectiveSpeed');r.runtimeStatus=w:GetAttribute('HeelKawnRuntimeStatus');r.modelConnection=w:GetAttribute('HeelKawnGenesisConnection')
print('HK248_SHADOW_SUMMARY '..http:JSONEncode(r))
if includeEvents then
 for _,e in ipairs(rows) do
  local raw=http:JSONEncode(e);local chunks=math.ceil(#raw/1800)
  for i=1,chunks do print('HK248_EVENT '..e.eventId..' '..i..'/'..chunks..' '..raw:sub((i-1)*1800+1,i*1800)) end
 end
end
