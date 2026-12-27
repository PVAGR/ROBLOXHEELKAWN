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
function B.outcome(p,action,success,tick,weather)
 local s=B.state(p); s.lastOutcome={action=action,success=success,tick=tick}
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
function B.session()
 if not sessionId then sessionId=game:GetService('HttpService'):GenerateGUID(false):gsub('-',''):lower() end
 return sessionId
end
function B.available(kind) return not busy and (kind~=lastKind or os.clock()-lastRelease>=10) end
function B.reserve(kind) if not B.available(kind) then return false end;busy=true;lastKind=kind;return true end
function B.release() busy=false;lastRelease=os.clock() end
function B.enabled()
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
  local sent,e=pcall(function()ws:Send(http:JSONEncode({id=waiting,path=path,data=data}))end)
  if not sent then return nil,tostring(e) end
  local untilTime=os.clock()+10
  while not reply and not err and not closed and os.clock()<untilTime do task.wait(.1) end
  if not reply then return nil,err or 'Studio WebSocket response unavailable' end
  local r=reply;waiting=nil;return r
 end
 local hello,e=post('hello',{})
 if not hello or hello.ready~=true or hello.protocol~=242 then close();return nil,e or 'Incompatible Studio WebSocket bridge' end
 return {post=post,close=close}
end
function B.request(kind,snapshot)
 local http=game:GetService('HttpService')
 local function note(msg)
  pcall(function() game:GetService('Workspace'):SetAttribute('HeelKawnGenesisConnection',msg) end)
 end
 local transport,wsError
 if relayUrl=='' then transport,wsError=studioSocket(http) end
 local function close() if transport then transport.close() end end
 local function fail(msg)
  close();msg=string.sub(tostring(msg or 'Unknown bridge failure'),1,220)
  note(msg);return {unavailable=true,error=msg}
 end
 local host='http://127.0.0.1:8766'
 if relayUrl~='' then host=relayUrl end
 local function post(path,data)
  if transport then return transport.post(path,data) end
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
 local start,err=post('submit',{kind=kind,record=snapshot})
 if not start then return fail(err) end
 if start.busy==true then return fail('Bridge busy; will retry on a later opportunity') end
 if type(start.job)~='string' then return fail(start.error or 'Bridge did not accept request') end
 note('Qwen inference pending')
 for i=1,150 do
  task.wait(2)
  local r,e=post('poll',{job=start.job})
  if not r then return fail(e) end
  if r.pending~=true then
   if r.unavailable then return fail(r.error or 'Bridge job unavailable') end
   close();note('Qwen response received');return r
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
function B.attachDecision(p,t,proposal,action,tick)
 if type(t)~='table' or t.type~=action or not validId(proposal) or p.isPlayer then return false end
 t.genesisProposal={id=proposal,action=action,epoch=p.controlEpoch or 0,bodyEpoch=p.bodyEpoch or 0,session=B.session()}
 receipt(p,{kind='applied',proposal=proposal,action=action,tick=tick});return true
end
function B.receiptOutcome(p,action,success,tick)
 local t=p.task;local r=t and t.genesisProposal
 if not r or r.done or r.session~=sessionId or r.action~=action or t.type~=action or p.isPlayer or r.epoch~=(p.controlEpoch or 0) or r.bodyEpoch~=(p.bodyEpoch or 0) then return end
 r.done=true;receipt(p,{kind='outcome',proposal=r.id,action=action,tick=tick,success=success})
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
function B.advice(p,options,tick,board,weather)
 if not B.enabled() or type(p.identityKey)~='string' or p.alive~=true or p.isPlayer or not p.model then return nil end
 local row=advisory[p];local now=os.clock();local sig=signature(p);local epoch=p.controlEpoch or 0;local bodyEpoch=p.bodyEpoch or 0
 if row and row.focus then
  local focus,proposal=row.focus,row.proposal;row.focus=nil
  if row.identity==p.identityKey and row.epoch==epoch and row.bodyEpoch==bodyEpoch and row.body==p.model and row.signature==sig and row.weather==weather and tick>=row.tick and tick-row.tick<=300 and now-row.completed<=60 and B.modelChoice(options,focus) then return focus,proposal end
 end
 if not B.available('action') or now<nextRequest or (row and now-row.started<60) then return nil end
 local candidates,seen={},{}
 for _,r in ipairs(B.rows(options)) do
  if r.action:match('^[A-Za-z][A-Za-z0-9_]*$') and #r.action<=64 and not seen[r.action] and #candidates<40 then seen[r.action]=true;candidates[#candidates+1]={action=r.action,priority=r.priority} end
 end
 if #candidates<2 then return nil end
 local payload=board.snapshot(p,tick,{});payload.worldSession=B.session();payload.actionReceipts=B.receipts(p);payload.candidates=candidates;payload.weather=weather
 row={identity=p.identityKey,epoch=epoch,bodyEpoch=bodyEpoch,body=p.model,signature=sig,weather=weather,tick=tick,started=now};advisory[p]=row
 if not B.reserve('action') then return nil end;nextRequest=now+30
 task.spawn(function()
  local ok,result=pcall(B.request,'action',payload)
  if ok and type(result)=='table' and type(result.focus)=='string' and seen[result.focus] and validId(result.proposal) and advisory[p]==row then row.focus=result.focus;row.proposal=result.proposal;row.completed=os.clock() end
  B.release()
 end)
 return nil
end
return B
