-- The keeper is an adviser. None of these operations complete, sign or credit a job.
local V={}
local f=require(script.Parent.Frontier)
local art=require(script.Parent.VeilCraft)
local mine=require(script.Parent.Kharadum)
local names={"Sadael","Miravel","Tirren","Oreth","Saheva","Neriel","Ivareth","Lumae"}
local v,cf=Vector3.new,CFrame.new
local t,s,now,models,manual,active,ready,errors
local activeQuestion,failedQuestions,chatPages
local clock,elapsed=0,0
local nextAuto,rotate=0,1
local LARGE_MAINLAND_PROFILE=371
local frontierReady,frontierPending,frontierRotate,frontierTurn=nil,false,5,false
local function place(i)
 if i<5 then return t.title(i) end
 return f.name(i)
end
local function abode(i)
 local a=math.pi*i/4
 local centerZ=workspace:GetAttribute("HKRangeProfile")==LARGE_MAINLAND_PROFILE and -4310 or -8620
 local x,z=math.cos(a)*113,centerZ+math.sin(a)*113
 local land=t.R.ground(x,z)
 return v(x,math.max(118,land and land.Y+22 or 118),z)
end
local function ward(i)
 if i==4 then return v(8,19,598) end
 if i==6 then return f.center(i)+v(0,18,0) end
 if i<4 then return t.centers[i]+v(0,20,0) end
 return f.center(i)+v(0,24,0)
end
local function pack(p)return {x=p.X,y=p.Y,z=p.Z} end
local function pos(p)return v(p.x,p.y,p.z) end
local function point(k,x)k.x=x.X;k.y=x.Y;k.z=x.Z end
local function set(k,b,mode)
 point(k,b);k.anchor=pack(b);k.mode=mode;k.trip=nil
end
local function fly(i,k)
 local b=ward(i);local h=math.max(i==5 and 900 or 500,b.Y+85,k.y+20)
 k.trip={pack(v(k.x,h,k.z)),pack(v(b.X,h,b.Z)),pack(b)}
 k.mode="Rising through the shroud";k.flightVelocity=0;k.flightTarget=pack(b)
end
local function draw(i,k)
 local at=pos(k);local a=models[i]
 if V.tracking==i and (not a.lastAt or (at-a.lastAt).Magnitude>.25) then
  workspace:SetAttribute("HKKeeperAt"..i,at);a.lastAt=at
 end
 art.pose(a,at,k.heading or 0,math.sin(i+clock*3.4),true)
 if a.state~=k.mode then
  a.tag.Text=names[i].."   ·   "..k.mode;a.state=k.mode
  a.m:SetAttribute("Activity",k.mode)
 end
end
function V.init(town,tick)
 t=town;now=tick;t.D.charter=t
 t.state.veil=t.state.veil or {keepers={},frontier={}}
 s=t.state.veil
 models,manual,errors={},{},{}
 active=nil;ready=nil;frontierReady=nil;frontierPending=false;frontierRotate=5;frontierTurn=false;activeQuestion=nil;failedQuestions={};chatPages={};nextAuto=tick+160
 local root=Instance.new("Folder");root.Name="Beyond the Veil";root.Parent=t.root
 f.init(t,root,s.frontier,tick)
 for i,name in ipairs(names) do
  local k=s.keepers[i]
  if not k then
   k={mark=pack(ward(i)),auto=tick+35+i*17,reviews=0}
   set(k,abode(i),"In Amarith");s.keepers[i]=k
  end
  if k.investigation and k.investigation.reportStatus=="requested" then k.investigation.reportStatus="interrupted" end
  local a=art.person(root,i,name,i,true)
  a.m:SetAttribute("Ward",place(i));a.m:SetAttribute("VeilIndex",i)
  if k.last then a.m:SetAttribute("ReviewID",k.last.traceId) end
  models[i]=a;draw(i,k)
 end
 workspace:SetAttribute("HKKeepers",#s.keepers)
end
function V.loss(at)f.loss(at) end
function V.advice(i,tick)
 if not s or not s.keepers[i] then return nil end
 local k=s.keepers[i]
 local r=k.last
 if k.lastFacts and k.lastFacts.question then r=k.publicAdvice end
 if r and tick>=r.observed and tick-r.observed<=2400 then return r end
end
local function jobText(h)
 local a=h.trials and h.trials[#h.trials] or h.review
 if not a then return "No recorded decision yet." end
 local state=a.withdrawn or a.note or (a.work or a.kind or "Work").."   ·   "..(a.count or 0).." / "..(a.target or 1).." confirmed"
 if a.recent then
  local name=a.recent
  if a.home then
   for _,p in ipairs(t.R.census(a.home)) do if p.identityKey==a.recent then name=t.life.name(p);break end end
  end
  state=state.."   ·   "..name
 end
 return state.."\nChair record  "..tostring(a.trace or "unavailable")
end
local function fact(i)
 if i>4 then return f.facts(i) end
 local h=t.state.works[i]
 local a=i==4 and t.D.state or t.R.towns[i].pool
 local namesHere={}
 for _,p in ipairs(t.R.census(i)) do
  if p.alive then
   local activity=p.soul and p.soul.mode or type(p.task)=="table" and (p.task.kind or p.task.type) or "in the village"
   namesHere[#namesHere+1]=t.life.name(p).." · "..tostring(activity)
  end
 end
 local out={place=place(i),people=namesHere,food=a.food,salt=i==4 and a.salt or nil,wood=a.wood,stone=a.stone,
  hallStages=math.floor(h.labor/4),hallGoal=6,latestJob=jobText(h),latestHighCouncil=jobText(t.state.works[5]),progress=h.progress,
  workingWell=h.well and h.well.stage,workingMill=h.mill and h.mill.stage,request=h.petition and not h.petition.closed and h.petition.kind}
 if i==4 then out.westernSeam=mine.describe() end
 return out
end
-- An investigation is a read-only, creator-confirmed undertaking. Its evidence is
-- collected from live records only after actual keeper arrival, not from model prose.
local topics={housing=true,food=true,industry=true,trade=true,knowledge=true,general=true}
local function validPlan(p)
 return type(p)=="table" and type(p.topic)=="string" and type(p.site)=="number" and p.site%1==0 and p.site>=1 and p.site<=8 and topics[p.topic]==true
end
local function ongoing(k)
 local j=k.investigation
 return j and (j.state=="travel" or j.state=="observing")
end
local function propose(k,p,id,tick)
 if not validPlan(p) or ongoing(k) then return false end
 k.proposal={site=p.site,topic=p.topic,id=id,at=tick};return true
end
local function confirm(k,id,tick)
 local p=k.proposal
 if ongoing(k) or (k.investigation and k.investigation.reportStatus=="requested") or not validPlan(p) or p.id~=id or tick<p.at or tick-p.at>600 then return false end
 if k.investigation then
  k.investigationHistory=k.investigationHistory or {}
  table.insert(k.investigationHistory,1,k.investigation)
  while #k.investigationHistory>4 do table.remove(k.investigationHistory) end
 end
 k.investigation={id=p.id,site=p.site,topic=p.topic,started=tick,deadline=tick+3000,state="travel",samples={}}
 k.proposal=nil;k.auto=nil;fly(p.site,k);return true
end
local function cancel(k,id,tick)
 if not ongoing(k) or k.investigation.id~=id then return false end
 k.investigation.state="cancelled";k.investigation.finished=tick;k.trip=nil;k.anchor=pack(pos(k));k.mode="Investigation cancelled";return true
end
local function snapshot(j,k,tick)
 local a=fact(j.site)
 local out={tick=tick,run=t.brain.session(),position=pack(pos(k)),population=#(a.people or {}),place=place(j.site)}
 for _,key in ipairs({"food","wood","stone","salt","supplies","hallStages","hallGoal","workingWell","workingMill","forestHealth"}) do
  if type(a[key])=="number" then out[key]=a[key] end
 end
 if j.site<=4 then
  local h=t.state.works[j.site]
  out.kitsMade=h.kitsMade;out.kitsUsed=h.usedKits;out.lesson=type(h.taught)=="number" and h.taught or nil
  if h.lastExchange then out.lastTradeTick=h.lastExchange.tick end
  if h.guild and h.guild.receipt then out.lastCraftTick=h.guild.receipt.tick end
 end
 -- Only short ASCII-safe identifiers/counts and the current record's first line.
 -- Council text is not evidence of the cause of a problem.
 local line=a.latestJob or a.latest
 if type(line)=="string" then out.record=string.sub(line:match("^[^\n]*") or "",1,180):gsub("[^ -~]","?") end
 return out
end
local function compareSamples(first,last)
 if not first or not last or first.place~=last.place or last.tick<=first.tick then return "No comparable observations yet." end
 if not first.run or first.run~=last.run then return "Observations span different sessions. Check the individual records." end
 local changes={}
 for _,key in ipairs({"population","food","wood","stone","salt","hallStages","workingWell","workingMill","kitsMade","kitsUsed","lesson","forestHealth"}) do
  local x,y=first[key],last[key]
  if type(x)=="number" and type(y)=="number" and x~=y then
   table.insert(changes,key.." "..(y>x and "+" or "")..string.format("%.3g",y-x))
  end
 end
 if #changes==0 then return "No measured net change in shared observations over "..(last.tick-first.tick).." ticks." end
 return "Over "..(last.tick-first.tick).." ticks   "..table.concat(changes,"   /   ")
end
local function investigate(k,tick)
 local j=k.investigation
 if not ongoing(k) then return end
 if tick>j.deadline then
  j.state="timed out";j.finished=tick;k.trip=nil;k.anchor=pack(pos(k));k.mode="Investigation timed out";return
 end
 if k.trip or (pos(k)-ward(j.site)).Magnitude>30 then
  if not k.trip then fly(j.site,k) end
  j.state="travel";return
 end
 j.state="observing"
 if #j.samples==0 or tick-j.samples[#j.samples].tick>=60 then
  j.samples[#j.samples+1]=snapshot(j,k,tick)
  if #j.samples>=2 then j.state="completed";j.finished=tick;j.reportStatus="pending";k.mode="Investigation complete" end
 end
end
local function investigationText(k,tick)
 local lines={};local p=k.proposal;local j=k.investigation
 if p then lines[#lines+1]="Proposed: "..p.topic.." at "..place(p.site)..(tick-p.at>600 and " (expired)" or " - confirm to dispatch") end
 if j then
  lines[#lines+1]="Investigation "..j.topic.." at "..place(j.site).." - "..j.state
  for _,a in ipairs(j.samples or {}) do
   local parts={"Tick "..a.tick,"Run "..tostring(a.run):sub(1,8),"Residents "..a.population}
   for _,key in ipairs({"food","wood","stone","salt","supplies","hallStages","kitsMade","kitsUsed","lesson","lastTradeTick","lastCraftTick","forestHealth"}) do if a[key]~=nil then parts[#parts+1]=key.." "..tostring(a[key]) end end
   lines[#lines+1]=table.concat(parts," | ")..(a.record and "\nRecorded: "..a.record or "")
  end
  if j.state=="completed" then
   lines[#lines+1]=compareSamples(j.samples[1],j.samples[2])
   lines[#lines+1]="Both observations were made after arrival. Changes alone do not establish their cause."
   lines[#lines+1]="Qwen report: "..tostring(j.reportStatus or "not requested")
   if j.report then lines[#lines+1]=j.report.."\nReport receipt "..j.reportId end
  end
 end
 if k.investigationHistory and #k.investigationHistory>0 then
  lines[#lines+1]="Previous investigations:"
  for _,old in ipairs(k.investigationHistory) do lines[#lines+1]=old.topic.." at "..place(old.site).." - "..old.state.." (tick "..tostring(old.finished or old.started)..")" end
 end
 return table.concat(lines,"\n")
end
local function options(i)
 if i==4 then return {"Fields","Homes","Works","Repairs","Delve"} end
 if i<4 then return {"Fields","Homes","Works","Repairs"} end
 local opts={"Food","Shelter","Study","Journey"}
 if i==7 then table.insert(opts,"Restore") end
 return opts
end
local function correspondence(i,k,question)
 local data=fact(i)
 data.reviewsAlreadyMade=k.reviews
 if k.privateProfile then data.selfReflection=k.privateProfile end
 if i<=4 then
  local h=t.state.works[i]
  data.reserve=h.spares;data.kitsUsed=h.usedKits;data.kitsMade=h.kitsMade
  if h.lastKit then
   local r=h.lastKit
   data.lastRepair={who=r.worker,what=r.kind,before=r.before,after=r.after,tick=r.tick}
  end
  if h.lastExchange then
   local r=h.lastExchange
   data.trade={who=r.worker,partner=t.title(r.partner),quantity=r.units,sold=r.goods,received=r.paid,returned=r.tick}
  end
  if h.guild then
   local r=h.guild.receipt
   data.aim=h.guild.aim
   if r then data.craft={who=r.worker,action=r.output,amount=r.count,at=r.tick} end
  end
  data.lesson=h.taught
 end
 if type(question)=="string" then
  data.question=question
  data.profile=k.privateProfile or ""
  if k.investigation then
   local j=k.investigation
   data.investigationRecord={id=j.id,site=j.site,topic=j.topic,state=j.state,started=j.started,finished=j.finished,samples=j.samples}
  end
  data.selfReflection=nil
  if k.letters and #k.letters>0 then
   data.earlier={}
   local bytes=0
   for j=1,math.min(#k.letters,16) do
    local old=k.letters[j]
    local size=#old.question+#old.answer+160
    if bytes+size<=14500 then
     table.insert(data.earlier,{question=old.question,answer=old.answer,at=old.at,id=old.id});bytes=bytes+size
    end
   end
   if #data.earlier==0 then data.earlier=nil end
  end
 end
 return data
end
local function send(i,tick,report)
 local b=t.brain;local k=s.keepers[i]
 local previous=k.last
 if k.lastFacts and k.lastFacts.question then previous=k.publicAdvice end
 local packet={name=names[i],site=i,identity="watch:"..i,worldSession=b.session(),tick=tick,options=options(i),
  facts=correspondence(i,k,report and "Interpret the completed investigation records. Report what changed, what remains unknown and the next useful check." or manual[i]),previous=previous and (previous.advice.." Check again. "..previous.check) or ""}
 if i<=3 and t.life and t.life.supplyPlan then packet.facts.supplyPlan=t.life.supplyPlan(i,tick) end
 local kind=(report or type(manual[i])=="string") and "communion" or "watch"
 if report then packet.facts.reportFor=k.investigation.id end
 if not b.reserve(kind) then return false end
 if report then k.investigation.reportStatus="requested" end
 activeQuestion=not report and packet.facts.question or nil
 manual[i]=nil;errors[i]=nil;failedQuestions[i]=nil;active=i
 task.spawn(function()
  local ok,r=pcall(b.request,kind,packet)
  b.release()
  ready={ok=ok,result=r,input=packet}
 end)
 return true
end
local function receive()
 local r=ready.result;local packet=ready.input;local i=packet.site
 local k=s.keepers[i];local ok=ready.ok
 ready=nil;active=nil;activeQuestion=nil
 if packet.facts.question then
  if ok and type(r)=="table" and not r.unavailable and r.model=="qwen3.5:9b" and r.run==packet.worldSession and r.run==t.brain.session()
   and r.observed==packet.tick and r.watcher==packet.identity and type(r.traceId)=="string" and #r.traceId==32 and r.traceId:match("^[0-9a-f]+$")
   and type(r.fingerprint)=="string" and #r.fingerprint>=16 and type(r.answer)=="string" and #r.answer>0 and #r.answer<=6000
   and type(r.reflection)=="string" and #r.reflection<=1000 then
   if packet.facts.reportFor then
    local j=k.investigation
    if j and j.id==packet.facts.reportFor and j.reportStatus=="requested" and not r.investigation then
     j.report=r.answer;j.reportId=r.traceId;j.reportStatus="received";k.privateProfile=r.reflection
    elseif j and j.id==packet.facts.reportFor then j.reportStatus="unavailable" end
    return
   end
   k.letters=k.letters or {}
   table.insert(k.letters,1,{question=packet.facts.question,answer=r.answer,at=packet.tick,id=r.traceId})
   while #k.letters>40 do table.remove(k.letters) end
   k.privateProfile=r.reflection;k.privateReceipt=r.traceId;chatPages[i]=0
   if r.investigation then propose(k,r.investigation,r.traceId,now or packet.tick) end
  else
   if packet.facts.reportFor then
    local j=k.investigation;if j and j.id==packet.facts.reportFor then j.reportStatus="unavailable" end;return
   end
   failedQuestions[i]=packet.facts.question
   errors[i]="Private reply unavailable. "..(type(r)=="table" and tostring(r.error or "Unverified response.") or "Check the local launcher.")
  end
  return
 end
 if ok and type(r)=="table" and not r.unavailable and r.model=="qwen3.5:9b" and r.run==packet.worldSession and r.run==t.brain.session()
  and r.observed==packet.tick and r.watcher==packet.identity and type(r.traceId)=="string" and #r.traceId==32 and r.traceId:match("^[0-9a-f]+$")
  and type(r.fingerprint)=="string" and #r.fingerprint>=16 and table.find(packet.options,r.priority) and type(r.advice)=="string" and #r.advice<=920
  and type(r.check)=="string" and #r.check<=480 then
  if k.last and not (k.lastFacts and k.lastFacts.question) and packet.facts.question then k.publicAdvice=table.clone(k.last) end
  k.last=r;k.reviews=k.reviews+1;k.received=now
  k.lastFacts=packet.facts
  if packet.facts.question then
   k.letters=k.letters or {}
   table.insert(k.letters,1,{question=packet.facts.question,answer=r.advice,at=packet.tick,id=r.traceId})
   while #k.letters>6 do table.remove(k.letters) end
   k.privateUntil=now+900
  end
  models[i].m:SetAttribute("ReviewID",r.traceId)
  workspace:SetAttribute("HKLastKeeperReceipt",r.traceId)
  if not packet.facts.question then
   k.publicAdvice=nil
   t.life.note(i<=4 and i or 5,names[i].." advised "..place(i).." to consider "..r.priority..". "..r.advice)
  end
 else
  errors[i]="Review unavailable. "..(type(r)=="table" and tostring(r.error or "Unverified response.") or "Check the local launcher.")
 end
end
local function sendFrontier(tick)
 local b=t.brain
 for offset=0,3 do
  local i=5+(frontierRotate-5+offset)%4;local packet=f.modelPacket(i,tick,b.session())
  if packet then
   if not b.reserve("frontier") then return false end
   frontierPending=true;frontierRotate=5+(i-4)%4
   task.spawn(function()
    local ok,r=pcall(b.request,"frontier",packet);b.release()
    frontierReady={ok=ok,result=r,input=packet};frontierPending=false
   end)
   return true
  end
 end
 return false
end
function V.step(tick)
 now=tick
 if frontierReady then
  local row=frontierReady;frontierReady=nil
  if row.ok then f.acceptModel(row.input,row.result,tick,t.brain.session()) end
 end
 if ready then receive() end
 f.step(tick,V.advice)
 for i,k in ipairs(s.keepers) do
  if ongoing(k) then investigate(k,tick)
  elseif k.auto and tick>=k.auto and not k.trip then
   if k.mode=="In Amarith" then fly(i,k);k.auto=tick+580
   else set(k,abode(i),"In Amarith");k.auto=tick+140 end
  end
 end
 if active or frontierPending or tick%5~=0 or not t.brain or not t.brain.enabled() or t.state.journey or workspace:GetAttribute("HeelKawnGenesisDisabled") then return end
 for i=1,8 do if type(manual[i])=="string" then send(i,tick);return end end
 for i=1,8 do if manual[i] then send(i,tick);return end end
 for offset=0,7 do
  local i=(rotate+offset-1)%8+1;local j=s.keepers[i].investigation
  if j and j.state=="completed" and j.reportStatus=="pending" then
   if send(i,tick,true) then rotate=i%8+1 end;return
  end
 end
 if tick>=nextAuto then
  if frontierTurn and sendFrontier(tick) then frontierTurn=false;nextAuto=tick+195;return end
  if (s.keepers[rotate].privateUntil or 0)>tick then rotate=rotate%8+1
  elseif send(rotate,tick) then rotate=rotate%8+1;nextAuto=tick+195;frontierTurn=true end
 end
end
function V.move(dt)
 if not s then return end
 elapsed=elapsed+dt
 if elapsed<.075 then return end
 dt=math.min(.24,elapsed);elapsed=0;clock=clock+dt
 f.move(dt,now,clock)
 for i,k in ipairs(s.keepers) do
  local a=clock*.37+i*1.41
  if k.trip then
   local goal=pos(k.trip[1]);local delta=goal-pos(k);local dist=delta.Magnitude
   if dist<=.05 then
    table.remove(k.trip,1)
    if #k.trip==0 then set(k,goal,"On watch")
    else k.mode=#k.trip==1 and "Descending" or "Crossing the Veil" end
   else
local cruise=i==5 and 260 or 120
			k.flightVelocity=math.min(cruise,(k.flightVelocity or 0)+dt*180)
			local speed=math.max(32,k.flightVelocity)
			point(k,pos(k)+delta.Unit*math.min(dist,dt*speed))
    if delta.X^2+delta.Z^2>1 then k.heading=math.atan2(-delta.X,-delta.Z) end
   end
  else
   local r=k.mode=="On watch" and (i==4 and 4 or 13) or 3
   local center=pos(k.anchor);local goal=center+v(math.sin(a)*r,math.sin(a*3)*1.35,math.cos(a)*r)
   point(k,pos(k):Lerp(goal,math.min(1,dt*2.7)));k.heading=math.atan2(-math.cos(a),math.sin(a))
  end
  draw(i,k)
 end
end
local commands={read=true,watch=true,people=true,deep=true,fly=true,mark=true,home=true,back=true,ask=true,patrol=true,older=true,newer=true,confirm=true,cancel=true}
function V.handle(cmd,i,tick,locked,question)
 if not s or not commands[cmd] then return end
 local k=s.keepers[i];local a=models[i]
 local res={type="veilView",site=i,place=place(i),name=names[i]}
 if cmd=="watch" then V.tracking=i;workspace:SetAttribute("HKKeeperAt"..i,pos(k));res.dest=pos(k);res.index=i
 elseif cmd=="people" then res.dest=i<=4 and t.centers[i]+v(0,3,0) or f.focus(i,tick);res.cave=i==4
 elseif cmd=="deep" then res.dest=mine.focus();res.cave=true;res.place="Kharadûm   ·   Western face"
 elseif cmd=="older" then chatPages[i]=math.min(math.max(0,math.ceil(#(k.letters or {})/4)-1),(chatPages[i] or 0)+1)
 elseif cmd=="newer" then chatPages[i]=math.max(0,(chatPages[i] or 0)-1)
 elseif cmd~="read" then
  if locked then res.message="World busy. Try again when the save or current step finishes."
  elseif cmd=="confirm" then
   res.message=confirm(k,question,tick) and "Investigation authorized. Keeper travelling to the site." or "No matching current investigation proposal."
  elseif cmd=="cancel" then
   res.message=cancel(k,question,tick) and "Investigation cancelled." or "No matching active investigation."
  elseif cmd=="ask" then
   if not t.brain.enabled() or workspace:GetAttribute("HeelKawnGenesisDisabled") then res.message="Qwen is unavailable. Check the primary launcher connection or safety hold."
   elseif active==i or manual[i] then res.message="A review is already pending."
   elseif question and ( #question>4000 or (utf8.len(question) or 2001)>2000 or not question:find("%S")) then res.message="Write up to 2,000 characters (4,000 UTF-8 bytes)."
   else
    if question then k.proposal=nil end
    manual[i]=question or true;failedQuestions[i]=nil;chatPages[i]=0;res.accepted=question
    res.message=question and "Your question is queued. The current inference or council turn finishes first." or "Review requested. Councils speak first."
   end
  elseif ongoing(k) and cmd~="mark" then res.message="Cancel the active investigation before changing flight or patrol."
  elseif cmd=="mark" then k.mark=pack(pos(k));res.message="Return point set at the keeper's current position."
  elseif cmd=="patrol" then k.auto=tick+1;res.message="Automatic patrol resumed."
  else
   k.auto=nil
   if cmd=="fly" then fly(i,k)
   elseif cmd=="home" then set(k,abode(i),"In Amarith")
   elseif cmd=="back" then set(k,pos(k.mark),"At the mark") end
   draw(i,k);res.message="Manual flight. Choose Patrol to restore the regular watch."
  end
 end
 local review=k.last
 local offline=workspace:GetAttribute("HK304Tutor")==false or (t.brain and t.brain.offline)
 -- Keep queued questions visible during a connection interruption; never replay an interrupted generation.
 local connection=workspace:GetAttribute("HKQwenConnectionState")
 local status=active==i and "Waiting for Qwen" or manual[i] and "Queued for Qwen" or (offline and "Qwen offline / safety hold") or (connection=="hold" and "Qwen safety hold - automatic review") or (connection=="connecting" and "Qwen connecting - automatic retry") or errors[i] or (t.brain.enabled() and "Local Qwen enabled" or "Qwen offline")
 res.status=k.mode.."   ·   "..(k.auto and "Patrol" or "Manual").."   ·   "..status
 res.mark=string.format("Return point    %d, %d, %d",math.floor(k.mark.x),math.floor(k.mark.y),math.floor(k.mark.z))
 if review then
  res.receipt=review.model.."   ·   "..review.traceId.."   ·   "..(k.lastFacts and k.lastFacts.question and "Private reply" or V.advice(i,tick) and "Current" or "Expired")
  local facts=k.lastFacts
  local extra
  if facts.question then extra="Private correspondence. Use Ask Qwen for a public review."
  elseif i>=5 then extra=f.observed(i,review.traceId)
  else
   local h=t.state.works[i]
   local order=h.directive
   if order and (order.at or 0)>(k.received or review.observed) then
    extra="Later local vote   ·   "..order.kind.."   ·   "..(order.kind==review.priority and "Same priority" or "Different priority")
   end
  end
  res.advice=review.advice.."\nCheck next   ·   "..review.check.."\nAt review   ·   "..review.observed.."   ·   "..review.priority.."   ·   "..(facts.food or 0).." food   ·   "..#(facts.people or {}).." residents   ·   "..k.reviews.." reviews\nModel digest   "..review.fingerprint..(extra and ("\n"..extra) or "")
 else
  res.receipt="No accepted Qwen review for this community yet."
  res.advice="A keeper can fly without Qwen. Only an accepted model reply creates a review. Residents choose whether to act."
 end
 if i<=4 then
  local h=t.state.works[i]
  res.text=t.life.page(i).text.."\n\nLocal decision\n"..jobText(h).."\n\nHigh Council\n"..jobText(t.state.works[5])
  if i==4 then res.text=mine.describe().."\n\n"..res.text end
 else res.text=f.describe(i) end
 if review and k.lastFacts and k.lastFacts.question then
  res.advice="Richard   ·   "..k.lastFacts.question.."\n"..names[i].."   ·   "..res.advice
 end
 local lines={}
 local history=k.letters or {}
 local page=math.min(chatPages[i] or 0,math.max(0,math.ceil(#history/4)-1))
 res.chatPage=page+1;res.chatPages=math.max(1,math.ceil(#history/4))
 for j=math.min(#history,(page+1)*4),page*4+1,-1 do
  local line=history[j]
  lines[#lines+1]="Richard   ·   tick "..line.at.."\n"..line.question.."\n\n"..names[i].."   ·   "..line.id.."\n"..line.answer
 end
 local pending=active==i and activeQuestion or type(manual[i])=="string" and manual[i]
 if page==0 and pending then lines[#lines+1]="Richard\n"..pending.."\n\n"..(active==i and "Generating a reply…" or "Queued for Qwen…") end
 if page==0 and failedQuestions[i] then lines[#lines+1]="Richard\n"..failedQuestions[i].."\n\n"..(errors[i] or "No reply received.").."\nSend again manually to retry." end
 local report=investigationText(k,tick)
 if page==0 and report~="" then lines[#lines+1]=report end
 res.proposalId=k.proposal and tick-k.proposal.at<=600 and k.proposal.id or nil
 res.investigationId=ongoing(k) and k.investigation.id or nil
 res.chat= #lines>0 and table.concat(lines,"\n\n--------------------\n\n") or "Speak directly with "..names[i]..". Ask for an investigation; confirm its proposed undertaking to dispatch."
 res.chatReceipt=k.privateReceipt or (history[1] and history[1].id) or ""
 res.failedQuestion=failedQuestions[i]
 res.profile=k.privateProfile
 if offline then
  res.advice="Qwen offline. For a safety hold, close Studio and launcher, exit Ollama, then restart the normal launcher. No uncertain request is replayed.\n"..res.advice
 elseif connection=="hold" then
  res.advice="Qwen is reviewing an uncertain earlier turn. "..tostring(workspace:GetAttribute("HKQwenConnectionError") or "Waiting for safe recovery").."\n"..res.advice
 elseif connection=="connecting" then
  res.advice="Qwen is reconnecting automatically. "..tostring(workspace:GetAttribute("HKQwenConnectionError") or "Checking installed model").."\n"..res.advice
 end
 local bytes=workspace:GetAttribute("HKVerifiedBytes") or 0
 if bytes>0 then
  local loaded=workspace:GetAttribute("HKLoadedGen")
  if loaded then res.text=res.text.."\n\nOpened from save "..loaded.."   ·   tick "..(workspace:GetAttribute("HKLoadedTick") or 0) end
  res.text=res.text..string.format("\n\nLast verified checkpoint    %.2f MiB of 32 MiB     Change    %+.1f KiB",bytes/1048576,(workspace:GetAttribute("HKSizeDelta") or 0)/1024)
  if bytes>=25165824 then res.text=res.text.."\nCheckpoint above three quarters of the local transfer limit." end
 end
 return res
end
return V
