-- Live village ledger. A ballot creates an undertaking, never its result.
local L={}
local guild=require(script.Parent.Guilds)
L.guild=guild
local packs=require(script.Parent.Caravans)
local art=require(script.Parent.VillageArt)
local heritage=require(script.Parent.VillageKin)
local v,cf,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local t,api,s,now,date,weather
local verbs={press="press the fruit",inspectBench="check the workshop",experiment="test the counterweight",well="dig the common well",mill="raise the cider mill",packTrade="send the packhorses",feast="share supper",remember="visit a grave",study="learn a trade"}
local specialties={"orchards and preserves","carpentry and timber","stonecutting and masonry","salt mining and curing"}
local function root(p)return p and p.alive and p.model and p.model.PrimaryPart end
local function label(p)
 local name=p.soul and p.name or p:fullName()
 return name:match("^HeelKawnian%d+%s+(.+)$") or name:match("^Wanderer%d+%s+(.+)$") or name
end
local function store(i)return i==4 and t.D.state or t.R.towns[i].pool end
local function district(i)return t.state.works[i] end
local function note(i,line)
 if not s or not line then return end
 local page=s.days[1]
 if not page or page.date~=date then
  page={date=date,lines={}};table.insert(s.days,1,page)
  if #s.days>14 then table.remove(s.days) end
 end
 local key=t.title(i).."   ·   "..line
 if page.lines[1]~=key then
  table.insert(page.lines,1,key)
  if #page.lines>64 then table.remove(page.lines);page.older=(page.older or 0)+1 end
 end
end
L.note=note;L.name=label;L.kin=heritage;L.packs=packs
function L.guard(pos)
 for _,a in pairs(t.beasts and t.beasts.actors or {}) do
  local r=a.row
  if r.kind=="hound" and not r.youngUntil and (v(r.x,r.y,r.z)-pos).Magnitude<=20 then return r.name end
 end
end
function L.site(i,kind)
 local r=district(i)[kind]
 if not r then return end
 return v(r.x,r.y,r.z)
end
local function site(i,kind)
 local h=district(i)
 if h[kind] then return h[kind] end
 local center=t.centers[i]
 for _,x in ipairs(kind=="well" and {-14,14,-17,17} or {15,-15,18,-18}) do
  for _,z in ipairs(kind=="well" and {25,44,61} or {46,66,26}) do
   local g=t.R.ground(center.X+x,center.Z+z)
   local other=L.site(i,kind=="well" and "mill" or "well")
   if g and math.abs(g.Y-center.Y)<2 and (not other or (g-other).Magnitude>15) and not t.C.hasComponentsNearXZ(g.X,g.Z,8) then
    local clear=true
    for _,p in ipairs(workspace:GetPartBoundsInBox(cf(g+v(0,4.6,0)),v(12,9,12))) do
     if p.CanCollide and not p.Parent:FindFirstChildOfClass("Humanoid") then clear=false;break end
    end
    if clear then h[kind]={x=g.X,y=g.Y,z=g.Z,stage=0};return h[kind] end
   end
  end
 end
end
function L.intersects(i,x,z,w,d)
 if not t then return false end
 for _,kind in ipairs({"well","mill","depot"}) do
  local p=L.site(i,kind)
  if p and math.abs(p.X-x)<w+8 and math.abs(p.Z-z)<d+8 then return true end
 end
 return false
end
local function workCost(k)
 if k=="well" then return 1,2 end
 return 3,1
end
local function built(i,k)
 local a=district(i)[k]
 return a and a.stage>=3
end
function L.irrigate(c,soil)
 if not t or not t.state then return end
 for i=1,3 do
  local well=district(i).well
  if well and well.stage==3 and (well.water or 0)>0 and (soil.moisture or 1)<.5 and (c.position-L.site(i,"well")).Magnitude<134 then
   well.water=well.water-1;soil.moisture=math.min(1,soil.moisture+.35)
   well.used=(well.used or 0)+1;return
  end
 end
end
-- Only carried surplus can be committed. The carrier must reach the gate.
local function crate(p,i)
 local k=({"berries","wood","stone"})[i]
 if not k or not p.inventory or p.isChild or p.isPlayer or not p.alive then return end
 local units=i==1 and 3 or 2
 local keep=i==1 and 4 or i==2 and 6 or 2
 local pool=store(i);local output=packs.item(i)
 if pool[output]>=math.max(12,#t.R.census(i)*3) or (p.inventory[k] or 0)<keep+units then return end
 return k,units,output
end
function L.public(i,b,tick)
 local h=district(i)
 if t.veil then
  local a=t.veil.advice(i,tick)
  if a then
   b.watcherPriority=a.priority;b.watcherAdvice=a.advice;b.watcherCheck=a.check
   b.watcherReview=a.traceId
  end
 end
 b.speciality=specialties[i];b.season=api.calendar();b.leader=h.speaker;b.lastLoss=h.loss
 b.policy=h.policy;b.currentWork=h.progress
 local j,n=packs.quote(i,tick)
 if j then b.tradeWith=t.title(j);b.tradeHome=j;b.export=packs.good(i);b.import=packs.good(j);b.crates=n end
 if i<4 then
  for _,person in ipairs(t.R.census(i)) do
   if crate(person,i) then b.exportTask=packs.good(i);break end
  end
  b.well=built(i,"well") or false;b.mill=built(i,"mill") or false
  b.wellStage=h.well and h.well.stage or 0;b.millStage=h.mill and h.mill.stage or 0
  b.availableSow,b.availablePick=api.growers(i)
  b.practice=h.research or 0
  if b.mill and b.sharedFood<58 and tick>=(h.mill.next or 0) then
   for _,p in ipairs(t.R.census(i)) do
    if p.alive and not p.isChild and not p.isPlayer and (p.inventory.berries or 0)>=5 then b.pressReady=true;break end
   end
  end
 else
  b.terraceStock=t.D.state.garden
  b.tradingPartner=false
  for j,town in ipairs(t.R.towns) do
   if packs.saltBuyer(j) and (not b.buyerFood or town.pool.food>b.buyerFood) then
    b.tradingPartner=true;b.buyer=j;b.buyerName=town.name;b.buyerFood=town.pool.food
   end
  end
 end
 if h.petition and not h.petition.closed then b.request=h.petition.text end
 if h.taught then b.lastLesson=h.taught end
 if h.discovery then b.discovery=h.discovery end
 b.foundryPattern=h.pattern;b.newTalent=h.awakening
 b.station=h.depot~=nil;b.returned=t.state.packs[i].returns;b.trialsMade=h.trialsMade
 if h.account then b.lastCouncil=h.account end
 if i<4 then
  if b.workingBench then
   local key,who=guild.plan(i,tick)
   b.nextCraft=key;b.volunteer=who and label(who) or nil
   local g=h.guild
   b.lastCraft=g.receipt and g.receipt.output;b.ambition=g.aim
  end
  b.worn=false
  for _,p in ipairs(t.R.census(i)) do
   for _,tool in ipairs(p.inventory.tools or {}) do
    if tool.id and tool.durability and tool.maxDurability and tool.durability<=tool.maxDurability*((tool.uses or 0)>=3 and .5 or .25) then b.worn=true end
   end
  end
  b.hasFire=api.hearth(i)~=nil
 end
end
local function live(a,tick)
 return a and a.action and (a.completed or 0)==0 and tick<=a.expires
end
local function mandate(i,tick)
 local h=district(i)
 if live(h.compact,tick) then return h.compact end
 if live(h.directive,tick) then return h.directive end
end
-- Count only a concrete next stage. The common store is shared, private
-- inventory remains private until delivered or used by the assigned worker.
function L.supplyPlan(i,tick)
 if i<1 or i>3 then return end
 local h=district(i);local a=mandate(i,tick);local pool=store(i)
 local wood,stone,job=0,0,""
 local carrier
 local availableWood,availableStone=pool.wood or 0,pool.stone or 0
 if a and (a.action=="mill" or a.action=="well") and not built(i,a.action) then
  job=a.action;wood,stone=workCost(job)
 elseif a and a.action=="depot" and not h.depot then
  job="depot";wood,stone=6,2
  availableWood,availableStone=0,0
  if (a.lease or -1)>=tick then carrier=a.worker end
 elseif not a and h.labor<24 then
  job="hall"
  if h.labor==4 or h.labor==16 then stone=1 else wood=1 end
 end
 local food,cutting,mining,foraging=0,0,0,0
 for _,r in ipairs(t.R.census(i)) do
  if r.alive then
   food+=1
   if carrier and r.identityKey==carrier and r.inventory then
    availableWood,availableStone=r.inventory.wood or 0,r.inventory.stone or 0
   end
   local action=type(r.task)=="table" and r.task.type
   if action=="chop" then cutting+=1 elseif action=="mine" then mining+=1 elseif action=="forage" then foraging+=1 end
  end
 end
 return {job=job,woodCost=wood,stoneCost=stone,foodGoal=food,
  carried=job=="depot",carrier=carrier,woodGap=math.max(0,wood-availableWood),stoneGap=math.max(0,stone-availableStone),
  foodGap=math.max(0,food-(pool.food or 0)),chop=cutting,mine=mining,forage=foraging}
end
function L.signed(i,x,row,tick)
 if not x then return end
 local h=district(x.home)
 h.progress=nil
 local a=mandate(x.home,tick)
 if a and a.trace==row.traceId then
  a.partner=x.partner;a.sponsor=x.sponsor
 end
 h.policy=x.kind
 -- A plan can go stale while the chair is walking to the board.
 local k=x.action;local place=x.home
 local already=place<4 and ((k=="well" or k=="mill") and built(place,k)
  or k=="hearth" and api.hearth(place) or k=="experiment" and h.discovery
  or k=="restoreBench" and t.bench(place) or k=="depot" and h.depot
  or k=="bundle" and (h.spares or 0)>=2
  or guild.jobs[k] and h.guild and (h.guild.bins[guild.jobs[k].item] or 0)>=guild.jobs[k].count)
 local changed=place<4 and (k=="sown" or k=="reaped") and not api.cropExists(place,k)
 if already or changed then
  local text="By the time we signed, "..(changed and "the beds had changed. We called off the trip to the garden." or "the village had already taken care of this. We stood the crew down.")
  local origin=district(i)
  if origin.directive and origin.directive.trace==row.traceId then origin.directive.expires=tick-1 end
  if h.compact and h.compact.trace==row.traceId then h.compact.expires=tick-1 end
  for _,trial in ipairs(origin.trials or {}) do
   if trial.trace==row.traceId then trial.ends=tick-1;trial.withdrawn=text end
  end
  row.review=text;row.test.ends=tick
  return
 end
 note(i,(x.sponsor or "The chair").." asked "..t.title(x.home).." to "..x.work..". "..x.reason)
 if x.action=="well" or x.action=="mill" then
  local r=site(x.home,x.action)
  if not r then h.progress="The builders need a clear patch near the square." end
 end
end
function L.review(i,a)
 local h=district(a.home or i)
 h.account=a.note
 if not a.withdrawn then h.confidence=math.clamp((h.confidence or 0)+(a.met and 1 or -1),-3,4) end
 if h.progressTrace==a.trace then h.progress=nil;h.progressTrace=nil end
 if a.home then note(a.home,a.note) end
end
local function suitable(p)
 return root(p) and not p.isPlayer and not p.councilDuty and not p.isChild and not p.bedSession and not p.hkMounted and not p.deathPending
  and p.needs.energy>.37 and p.needs.hunger>.51 and p.needs.warmth>.38
end
local function status(h,a,line)
 h.progress=line;h.progressTrace=a.trace
end
local function dutyTask(p,i,kind,pos,trace)
 return {type="villageDuty",duty=kind,home=i,target=pos,mandate=trace,deadline=now+170}
end
-- Physical access to public works. A timed-out path search alone is not
-- evidence of blockage. Keep an approach only after a real construction step.
local entrances={{0,-6},{6,0},{0,6},{-6,0}}
local function workFace(i,k,n)
 local pos=L.site(i,k)
 if not pos then return end
 local offset=entrances[n]
 local base=t.R.ground(pos.X+offset[1],pos.Z+offset[2])
 if base and math.abs(base.Y-pos.Y)<=2 then return base+v(0,3,0) end
end
local function nextFace(i,k,start,limit)
 for n=0,limit-1 do
  local index=1+(start+n-1)%4
  local target=workFace(i,k,index)
  if target then return target,index,n+1 end
 end
end
local function redirect(p,q,tick,a)
 if (q.duty~="well" and q.duty~="mill") or not a or a.action~=q.duty or p.task~=q then return end
 if p.navigationFailureTick~=tick or q.lastBlock==tick or not q.face then return end
 local h=district(q.home)
 local r=h[q.duty]
 if not r or r.stage~=q.course then return end
 q.lastBlock=tick
 local target,face,used=nextFace(q.home,q.duty,q.face+1,4-q.tried)
 a.blocked=(a.blocked or 0)+1
 if not target then
  p.task=nil
  status(h,a,label(p).." found no further approach to the "..q.duty..".")
  return
 end
 q.target,q.face,q.tried=target,face,q.tried+used
 status(h,a,label(p).." could not get through and is trying another side of the "..q.duty..".")
end
local function choose(p,i,a,tick)
 local h=district(i);local k=a.action
 if a.forResident and a.forResident~=p.identityKey then return end
 if guild.jobs[k] then
  local job=guild.option(i,p,k,tick)
  if job then job.mandate=a.trace;return job end
  status(h,a,"The workshop needs a clear bench and all the parts for "..guild.jobs[k].name..".")
  return
 elseif k=="well" or k=="mill" then
  if built(i,k) then return end
  local r=site(i,k)
  if not r then return end
  local w,d=workCost(k)
  local pool=store(i)
  if (p.inventory.wood or 0)+pool.wood<w or (p.inventory.stone or 0)+pool.stone<d then
   status(h,a,"We still need timber or stone for "..(r.stage==0 and "the foundations." or "the next lift."))
   return api.material(p,{wood=math.max(0,w-pool.wood),stone=math.max(0,d-pool.stone)})
  end
  local goal,face,tried=nextFace(i,k,r.accessFace or 1,4)
  if not goal then status(h,a,"There is no level approach to the "..k..".");return end
  local job=dutyTask(p,i,k,goal,a.trace)
  job.face,job.tried,job.course=face,tried,r.stage
  return job
 elseif k=="packTrade" then
  if packs.busy(i) then status(h,a,packs.status(i));return end
  local j=packs.quote(i,tick,a.partner)
  if not j or a.partner and a.partner~=j then status(h,a,"The two stores need to agree on a fresh exchange.");return end
  local job=dutyTask(p,i,k,packs.gate(i)+v(0,3,0),a.trace);job.other=j;return job
 elseif k=="depot" then
  if h.depot then return end
  if (p.inventory.wood or 0)<6 or (p.inventory.stone or 0)<2 then return api.material(p,{wood=6,stone=2}) end
  local pos=packs.survey(i)
  if pos then return dutyTask(p,i,k,pos+v(0,3,0),a.trace) end
 elseif k=="press" then
  local q=heritage.enterprise(p,i,tick,false,true)
  if q then q.mandate=a.trace;return q end
 elseif k=="inspectBench" then
  local c=t.bench(i)
  if c then
   local q=dutyTask(p,i,k,c.position,a.trace)
   q.componentId=c.id;q.componentIncarnation=c.incarnation
   return q
  end
 elseif k=="experiment" then
  if h.discovery then return end
  local q=heritage.enterprise(p,i,tick,true)
  if q then q.mandate=a.trace;return q end
  return api.material(p,{wood=2,stone=1})
 elseif k=="supplies" then
  if crate(p,i) then return dutyTask(p,i,k,packs.gate(i)+v(0,3,0),a.trace) end
 elseif k=="repair" then
  local key,q=t.steward.damageSite(i)
  if q then local job=dutyTask(p,i,k,q,a.trace);job.repairKey=key;return job end
  local job=api.mend(p,i,true)
  if job then job.mandate=a.trace;return job end
 end
 return api.purpose(p,i,k,a)
end
-- An unstarted hall competes with immediate household work. Wait for a
-- settled builder and a local surplus, or a real request for public records.
local function civicNeed(i,h,p)
 if h.labor>0 then return true end
 if p.constructWorkId or p.needs.hunger<.7 or p.needs.energy<.6 then return false end
 local stock=store(i)
 local timber=(stock.wood or 0)+(p.inventory.wood or 0)
 if timber<2 then return false end
 if (h.letters or 0)>0 or h.review then return true end
 if not p.homeSite or timber<4 then return false end
 local neighbors=t.R.census(i)
 return #neighbors>=2 and ((stock.food or 0)>0 or (stock.stone or 0)+(p.inventory.stone or 0)>0)
end
function L.assign(p,tick)
 if not suitable(p) or (p.lifeRetry or 0)>tick then return end
 local i=t.index(p);local h=district(i);local a=mandate(i,tick)
 if i<=3 and h.labor<24 and not a and tick>=(h.civicNext or 0) and (not h.workerAt or tick>h.workerAt) and civicNeed(i,h,p) then
  local kind=(h.labor==4 or h.labor==16) and "stone" or "wood"
  local stock=store(i)
  local has=(p.inventory[kind] or 0)+stock[kind]>0
  if has or (h.labor>0 and tick>=(h.seek or 0)) then
   local job
   if has then
    job=dutyTask(p,i,"raiseHall",t.halls[i].pos+v(0,3,11))
    h.workerAt=tick+105;h.foreman=p.identityKey;job.course=h.labor
   else
    job=api.material(p,{[kind]=1});h.seek=tick+24
   end
   if job then return job end
  end
 end
 if a and (not a.worker or a.worker==p.identityKey or (a.lease or 0)<tick) then
  local q=choose(p,i,a,tick)
  if q then
   a.worker=p.identityKey;a.workerName=label(p);a.lease=tick+115
   a.offers=(a.offers or 0)+1
   q.publicTrace=a.trace
   status(h,a,a.workerName.." has taken this on. "..(verbs[q.duty] and ("The next step is to "..verbs[q.duty]..".") or "We’re still waiting for the result."))
   return q
  end
 end
 if not a and i<4 and (h.spares or 0)>0 and tick>=(p.checkHouseAt or 0) then
  p.checkHouseAt=tick+140
  local job=api.mend(p,i)
  if job then return job end
 end
 if h.feast and tick<h.feast.untilTick and not h.feast.met and not h.feast.present[p.identityKey] then
  local c=t.C.getComponent(h.feast.id)
  if c and c.incarnation==h.feast.life then
   local job=dutyTask(p,i,"feast",c.position);job.event=h.feast.at;job.componentId=c.id;job.componentIncarnation=c.incarnation
   return job
  end
 end
 local grave=heritage.visit(p,i,tick)
 if grave then return grave end
 if not a and tick>(h.freightAt or 0) and tick>440 and not t.state.journey then
  local j=packs.quote(i,tick)
  if j and (store(i).food<#t.R.census(i) or packs.count(i,packs.item(j))==0 or h.tradeAccord) then
   local job=dutyTask(p,i,"packTrade",packs.gate(i)+v(0,3,0));job.other=j
   h.freightAt=tick+180;return job
  end
 end
 if not a and i<=3 and tick>360 then
  local craft=guild.personal(i,p,tick)
  if craft then return craft end
 end
 local work=heritage.enterprise(p,i,tick)
 if work then return work end
 if not a and tick>(h.collect or 360) and crate(p,i) then
  h.collect=tick+200
  return dutyTask(p,i,"supplies",packs.gate(i)+v(0,3,0))
 end
end
function L.finish(p,q,tick)
 if q and q.duty=="raiseHall" then
  local h=district(q.home)
  if h.foreman==p.identityKey then h.foreman=nil;h.workerAt=nil;h.civicNext=tick+16 end
 end
 if not q or not q.publicTrace then return end
 local h=district(t.index(p))
 for _,key in ipairs({"directive","compact"}) do
  local a=h[key]
  if a and a.trace==q.publicTrace and a.worker==p.identityKey then
   a.worker=nil;a.lease=nil
   if live(a,tick) then
    p.lifeRetry=tick+24
    if not q.lastBlock and p.navigationFailureTick and p.navigationFailureTick>=tick-8 then
     a.blocked=(a.blocked or 0)+1
     status(h,a,label(p).." couldn't get through. Someone else can try another approach.")
    elseif q.type=="villageDuty" and q.duty=="packTrade" then status(h,a,packs.status(t.index(p))) end
   end
  end
 end
end
local function eat(p,i,q,tick)
 local h=district(i);local f=h.feast
 if not f or f.met or f.at~=q.event or tick>f.untilTick then return true end
 local c=t.C.getComponent(f.id)
 if not c or c.incarnation~=f.life or c.progress<1 then return true end
 f.present[p.identityKey]=true
 local guests={}
 for _,other in ipairs(t.R.census(i)) do
  local job=other.task
  if f.present[other.identityKey] and job and job.type=="villageDuty" and job.event==q.event and root(other) and (root(other).Position-c.position).Magnitude<=9 then guests[#guests+1]=other end
 end
 if #guests>=2 and store(i).food>=#guests then
  local names={}
  store(i).food=store(i).food-#guests
  f.met=true
  if f.snow then h.winter=f.year;h.snowPending=nil elseif f.special then h.festival=f.year;h.lastHarvest=h.reaped end
  local salt=t.state.packs[i];local cured=(salt.salt or 0)>0
  if cured then salt.salt=salt.salt-1 end
  for _,guest in ipairs(guests) do
   names[#names+1]=label(guest)
   guest.needs.hunger=math.min(1,guest.needs.hunger+(cured and .42 or .32))
   guest.needs.warmth=math.min(1,guest.needs.warmth+.22)
   guest:addMemory(tick,"Shared "..f.name.." with my neighbours at the hearth.")
  end
  local news=table.concat(names," and ").." shared "..(cured and "a salt-cured meal" or "the pot").." at "..f.name.."."
  h.lastMeal=news;note(i,news)
  if f.special then art.festival(i,c.position,f.name) end
  return true
 end
 return false
end
local function build(p,i,k,tick,face)
 local h=district(i);local r=h[k];if not r or r.stage>=3 then return end
 local wood,stone=workCost(k)
 local storeHere=store(i);local inv=p.inventory
 if storeHere.wood+(inv.wood or 0)<wood or storeHere.stone+(inv.stone or 0)<stone then return end
 for key,n in pairs({wood=wood,stone=stone}) do
  local amount=math.min(storeHere[key],n)
  storeHere[key]=storeHere[key]-amount
  inv[key]=(inv[key] or 0)-(n-amount)
 end
 if face then r.accessFace=face end
 r.stage=r.stage+1;r.author=label(p)
 p.needs.energy=math.max(.1,p.needs.energy-.025)
 if r.stage==3 then
  r.water=k=="well" and 8 or nil
  t.steward.advance(i,k,tick,p.identityKey)
  h.progress=nil
 else h.progress=label(p)..(r.stage==1 and " finished the foundation." or " set the frame. The last lift remains.") end
 note(i,label(p).." "..({"laid the foundations of","built the frame of","finished"})[r.stage].." the village "..k..".")
 art.draw(i,k,r)
end
function L.execute(p,q,tick,move)
 local i=q.home;local k=q.duty;local a=mandate(i,tick)
 if not root(p) or p.isPlayer or p.councilDuty or p.needs.hunger<.32 or p.needs.energy<.22 or p.needs.warmth<.26 or tick>q.deadline
  or (q.mandate and (not a or a.trace~=q.mandate or a.worker~=p.identityKey)) then p.task=nil;return end
 if k=="well" or k=="mill" then
  local siteNow=district(i)[k]
  if not q.mandate or a.action~=k or not siteNow or siteNow.stage~=q.course or siteNow.stage>=3 then p.task=nil;return end
 end
 if q.mandate then a.lease=tick+35 end
 if k=="feast" then
  local f=district(i).feast;local c=f and t.C.getComponent(f.id)
  if not f or f.met or tick>=f.untilTick or f.at~=q.event or not c or c.incarnation~=f.life then p.task=nil;return end
  if not q.seated and not api.approach(p,q,c) then return end
  q.seated=true
  if eat(p,i,q,tick) then p.task=nil end
  return
 end
 if k=="patchHouse" then
  local c=t.C.getComponent(q.componentId)
  if not c or c.incarnation~=q.componentIncarnation or not t.C.repairQuote(p,c.id) then p.task=nil;return end
  if not api.repairApproach(p,q,c) then q.arrival=nil;return end
 elseif k=="experiment" or k=="inspectBench" or guild.jobs[k] then
  local c=t.bench(i)
  if not c or c.incarnation~=q.componentIncarnation then p.task=nil;return end
  if not api.approach(p,q,c) then q.arrival=nil;return end
 else
  if not move(p,q.target,3.2) then q.arrival=nil;redirect(p,q,tick,a);return end
  if (root(p).Position-q.target).Magnitude>5 then q.arrival=nil;return end
 end
 q.arrival=q.arrival or tick
 if tick-q.arrival<guild.duration(i,k) then p.model:SetAttribute("NPCAction",k=="remember" and "warm" or "build");return end
 p.model:SetAttribute("NPCAction",nil)
 if k=="raiseHall" then
  local h=district(i)
  if h.labor==q.course and h.foreman==p.identityKey then t.raiseHall(i,p,tick) end
 elseif guild.jobs[k] then
  guild.complete(i,p,q,tick)
 elseif k=="inspectBench" then
  local h=district(i);local c=t.bench(i)
  if c and c.incarnation==q.componentIncarnation and (root(p).Position-c.position).Magnitude<10 then
   note(i,label(p).." reached the workshop bench. Repair kits on the shelf — "..(h.spares or 0)..".")
   t.steward.advance(i,k,tick,p.identityKey)
  end
 elseif k=="packTrade" then packs.start(i,q.other,label(p),tick,p.identityKey,q.mandate)
 elseif k=="supplies" then
  local item,n,out=crate(p,i)
  if item then
   local pool=store(i);p.inventory[item]=p.inventory[item]-n;pool[out]=pool[out]+2
   note(i,label(p).." delivered "..packs.good(i).." to the gate to replenish the trade stock.")
   t.steward.advance(i,k,tick,p.identityKey)
  end
 elseif k=="well" or k=="mill" then
  local pos=L.site(i,k)
  if pos and (root(p).Position-pos).Magnitude<=11 then build(p,i,k,tick,q.face) end
 elseif k=="depot" then
  local h=district(i);local pos=packs.survey(i)
  if pos and not h.depot and (root(p).Position-pos).Magnitude<6 and p.inventory.wood>=6 and p.inventory.stone>=2 then
   p.inventory.wood=p.inventory.wood-6;p.inventory.stone=p.inventory.stone-2
   h.depot={x=pos.X,y=pos.Y,z=pos.Z};packs.outpost(i)
   h.outpostNote=label(p).." built a shelter for the pack teams after repeated journeys."
   note(i,h.outpostNote);t.steward.advance(i,"depot",tick,p.identityKey)
  end
 elseif k=="patchHouse" then
  local c=t.C.getComponent(q.componentId)
  if c and c.incarnation==q.componentIncarnation then api.atDamage(p,q,c) end
 elseif k=="repair" then t.steward.restoreAt(p,q.repairKey,tick)
 else heritage.arrive(p,q,tick) end
 p.task=nil
end
function L.damage(p,key,repair,tick)
 for i=1,3 do
  for _,k in ipairs({"well","mill"}) do
   if i..k==key then
    local h=district(i);local q=h[k]
    if not q or q.stage==0 then return "Only foundations remain." end
    if repair then
     if q.stage==3 then return "Already sound." end
     if i~=t.index(p) then return "Help the local builders with supplies." end
     local stage=q.stage;build(p,i,k,tick)
     return q.stage>stage and "Rebuilt a section." or "Need timber and stone."
    end
    q.hits=(q.hits or 0)+1
    if q.hits>=4 then
     q.hits=0;q.stage=q.stage-1;art.draw(i,k,q)
     note(i,"The "..k.." lost a section. The builders need to return.")
    end
    return "Damage to the "..k.."   ·   "..q.hits.." of 4"
   end
  end
 end
 return "No such works."
end
local function offerMeals(i,h,tick,season,year)
 local first=season=="Winter" and (weather=="rain" or weather=="storm" or weather=="snow") and h.winter~=year
 local harvest=(h.reaped or 0)>(h.lastHarvest or 0) and h.festival~=year and (season=="Autumn" or (h.reaped or 0)>=3)
 if first then h.snowPending=year end
 if h.feast and tick<h.feast.untilTick then return end
 if h.feast then art.clearFestival(i);h.feast=nil end
 first=h.snowPending==year and h.winter~=year and season=="Winter"
 if not first and not harvest and tick<(h.supper or 380) then return end
 local pool=store(i)
 if pool.food<math.max(3,#t.R.census(i)) then return end
 local hearth=api.hearth(i)
 if not hearth then return end
 local title=first and "the first snowfall" or harvest and "the harvest feast" or "supper"
 h.feast={id=hearth.id,life=hearth.incarnation,at=tick,untilTick=tick+155,present={},name=title,special=first or harvest,year=year,snow=first}
 h.supper=tick+620
 if first or harvest then art.festival(i,hearth.position,title);note(i,"The cooks called the village to the hearth for "..title..".") end
end
local function shortage(i,h,tick)
 local pool=store(i)
 local hungry=0;local by
 for _,p in ipairs(t.R.census(i)) do
  if p.needs.hunger<.52 and (not p.inventory or (p.inventory.food or 0)+(p.inventory.berries or 0)<1) then hungry=hungry+1;by=label(p) end
 end
 local kind
 if pool.food==0 and hungry>0 then kind="food"
 elseif i<4 then
  local a=mandate(i,tick)
  if a and tick-a.at>140 and (a.action=="well" or a.action=="mill" or a.action=="bundle" or a.action=="Workshop" or a.action=="House") then
   local wood,stone=1,1
   if a.action=="well" or a.action=="mill" then
    if built(i,a.action) then wood,stone=0,0 else wood,stone=workCost(a.action) end
   elseif a.action=="House" or a.action=="Workshop" then stone=0 end
   for _,key in ipairs({"wood","stone"}) do
    local total=pool[key]
    for _,p in ipairs(t.R.census(i)) do if p.alive and p.inventory then total=total+(p.inventory[key] or 0) end end
    if total<(key=="wood" and wood or stone) then kind=key;by=a.sponsor;break end
   end
  end
 end
 if not kind then h.low=nil;if h.petition then h.petition.closed=true end;return end
 if not h.low or h.low.kind~=kind then h.low={kind=kind,at=tick};return end
 if tick-h.low.at<60 or (h.petition and not h.petition.closed and h.petition.kind==kind) then return end
 local words=kind=="food" and "Our pantry is empty and someone has already gone hungry." or "We need more "..kind.." for the work we agreed on."
 h.petition={kind=kind,at=tick,text=t.title(i).."   ·   "..(by or h.speaker or "The keeper").." writes to Richard. "..words.." Could you bring some "..kind.." to our hall?"}
 note(i,h.petition.text)
 if t.alert then t.alert(h.petition.text) end
end
function L.give(p,i,locked)
 local a=district(i).petition
 if locked or not root(p) or (root(p).Position-t.halls[i].pos).Magnitude>24 then return "Visit the hall in Play to hand over supplies." end
 if not a or a.closed then return "No appeal is outstanding here." end
 local k=a.kind;local n=math.min(3,p.inventory[k] or 0)
 if n<1 then return "Bring "..k.." in your pack." end
 p.inventory[k]=p.inventory[k]-n;store(i)[k]=store(i)[k]+n;a.closed=true;district(i).low=nil
 note(i,label(p).." answered the appeal with "..n.." "..k..".")
 return "Handed over "..n.." "..k.."."
end
function L.charter(p,i,locked,tick)
 if locked or i==4 or not root(p) or (root(p).Position-t.halls[i].pos).Magnitude>24 then return "Visit a surface village hall in Play." end
 local h=district(i)
 if h.business then
  if h.business.owner~=p.identityKey then return "An existing charter protects this press." end
  local n=math.min(p:freeFor("food"),h.business.dividend)
  if n<=0 then return "No share is ready, or your pack is full." end
  local got=p:addItem("food",n);h.business.dividend=h.business.dividend-got
  return "Collected "..got.." portions."
 end
 if (p.inventory.wood or 0)<4 or (p.inventory.stone or 0)<2 then return "A press charter needs four wood and two stone." end
 p.inventory.wood=p.inventory.wood-4;p.inventory.stone=p.inventory.stone-2
 local pool=store(i);pool.wood=pool.wood+4;pool.stone=pool.stone+2
 h.business={owner=p.identityKey,dividend=0,at=tick}
 note(i,label(p).." funded a cider press and put the building supplies in the village store.")
 return "Charter recorded. Collect one portion from every fourth pressing at this hall."
end
function L.init(town,bridge,tick)
 t,api,now=town,bridge,tick
 s=t.state.villageLife or {days={}};t.state.villageLife=s
 date=api.date()
 art.init(t);packs.init(t,L);heritage.init(t,L,api,s,tick);guild.init(t,L,api)
 for i=1,4 do
  local h=district(i)
  for _,key in ipairs({"directive","compact"}) do if h[key] then h[key].worker=nil;h[key].lease=nil end end
  for _,k in ipairs({"well","mill"}) do if h[k] then art.draw(i,k,h[k]) end end
  h.foreman=nil;h.workerAt=nil
  if h.depot then packs.outpost(i) end
  if h.feast then
   h.feast.present={}
   local c=t.C.getComponent(h.feast.id)
   if c and h.feast.special then art.festival(i,c.position,h.feast.name) end
  end
 end
end
function L.wild(a,tick,visible)
 if not t or not t.state or not s then return end
 local pos=a.pos
 if (a.retreatUntil or 0)>tick then return pos-a.retreatFrom end
 local distance=135;local target,home,person
 for i=1,3 do
  local d=(pos-t.centers[i]).Magnitude
  if d<distance and store(i).food>0 and a.energy<69 and visible(pos,t.centers[i]) then
   target=t.centers[i];distance=d;home=i
  end
 end
 for _,p in ipairs(t.R.people) do
  local body=root(p)
  if body and not p.observerMode and not p.isChild and not p.councilDuty and not p.bedSession and not p.soul and p.inventory and (p.inventory.food or 0)>0 then
   local d=(body.Position-pos).Magnitude
   if d<math.min(distance,58) and a.energy<75 and visible(pos,body.Position) then
    person=p;target=body.Position;home=t.index(p);distance=d
   end
  end
 end
 if not target or not home then return end
 local guard=L.guard(pos) or L.guard(target)
 local h=district(home)
 if guard and distance<24 then
  if tick>=(h.warn or 0) then
   h.lastGuard=guard.." turned a wolf away from "..(person and label(person) or "the village store").."."
   note(home,h.lastGuard);h.warn=tick+150
  end
 elseif person and distance<4.8 then
  if tick>=(person.wolfAfter or 0) then
   person.wolfAfter=tick+320;person.inventory.food=person.inventory.food-1
   person.needs.energy=math.max(.12,person.needs.energy-.04)
   a.energy=math.min(100,a.energy+12)
   note(home,label(person).." lost a ration on the road to a hungry wolf.")
  end
 elseif not person and distance<8 then
  if tick>=(h.wolfAfter or 0) and store(home).food>0 then
   h.wolfAfter=tick+300;store(home).food=store(home).food-1
   a.energy=math.min(100,a.energy+12)
   note(home,"A wolf carried off a ration. No hound was close enough to give chase.")
  end
 else return target-pos end
 a.retreatUntil=tick+44;a.retreatFrom=target
 return pos-target
end
function L.step(tick)
 now=tick;date=api.date()
 local season,year,w=api.calendar();weather=w
 if not s.days[1] or s.days[1].date~=date then
  note(5,"At dawn the keepers recorded "..w.." skies. The village stores held "..(store(1).food+store(2).food+store(3).food).." portions between them.")
 end
 packs.step(tick,w)
 if tick%12~=0 then return end
 for i=1,4 do
  local h=district(i)
  if i<4 then
   if tick%120==0 and t.beasts then
    local news=t.beasts:nursery(i,tick,season,year,store(i))
    if news then h.birth=news;note(i,news) end
   end
   if built(i,"well") and tick%60==0 then h.well.water=math.min(16,(h.well.water or 0)+(w=="rain" and 4 or w=="drought" and 0 or 1)) end
   if tick%120==0 then guild.cycle(i,tick) end
   offerMeals(i,h,tick,season,year)
  end
  if tick%60==0 then shortage(i,h,tick) end
  heritage.cycle(i,tick,season,year)
 end
end
function L.move(dt)packs.move(dt);art.move(dt) end
local lastPositions={}
local connection,nextTry,opening,heard=nil,0,false,0
function L.listen(pos,volume,key)
 if not s or not t or not key or opening or os.clock()<nextTry then return end
 nextTry=os.clock()+.28
 local http=game:GetService("HttpService")
 local mix={0,0,0,0}
 local function source(channel,at,radius)
  if at then mix[channel]=math.max(mix[channel],1-(at-pos).Magnitude/radius) end
 end
 local function motion(id,at,isHorse)
  if not id then return end
  local prev=lastPositions[id];lastPositions[id]=at
  if prev and at then
   local distance=(prev-at).Magnitude
   if distance>.37 and distance<38 then source(isHorse and 2 or 1,at,isHorse and 55 or 31) end
  end
 end
 for i=1,4 do
  source(4,t.centers[i],128)
  motion(i,packs.position(i),true)
  motion(i+4,t.courierAt[i],true)
 end
 for _,p in ipairs(t.R.people) do
  if root(p) and not p.observerMode then motion(p.identityKey,root(p).Position,p.hkMounted) end
 end
 for _,p in ipairs(t.D.people) do if root(p) then motion(p.identityKey,root(p).Position,false) end end
 for id,a in pairs(t.beasts and t.beasts.actors or {}) do
  local r=a.row
  if r.kind=="horse" then motion("horse"..id,v(r.x,r.y,r.z),true) end
 end
 for _,c in ipairs(t.C.getNearXZ(pos.X,pos.Z,40)) do
  if c.type=="hearth" and c.progress==1 then source(3,c.position,36) end
 end
 for j,value in ipairs(mix) do mix[j]=math.clamp(value*volume,0,1) end
 opening=true
 task.spawn(function()
  local ok=pcall(function()
   if not connection then
    local ws=http:CreateWebStreamClient(Enum.WebStreamClientType.WebSocket,{Url="ws://localhost:8768/sounds"})
    connection=ws
    ws.MessageReceived:Connect(function(raw)
     if connection==ws and (raw=="quiet" or raw=="active" or raw=="unavailable") then
      heard=os.clock()
      if workspace:GetAttribute("HKSound")~=raw then workspace:SetAttribute("HKSound",raw) end
     end
    end)
    local deadline=os.clock()+3
    while os.clock()<deadline and ws.ConnectionState~=Enum.WebStreamClientState.Open do task.wait(.08) end
    heard=os.clock()
   end
   assert(os.clock()-heard<4 and connection.ConnectionState==Enum.WebStreamClientState.Open)
   connection:Send(http:JSONEncode({key=key,mix=mix}))
  end)
  if not ok then
   if connection then pcall(function()connection:Close()end) end
   connection=nil;nextTry=os.clock()+15;workspace:SetAttribute("HKSound","unavailable")
  end
  opening=false
 end)
end
function L.page(i)
 local h=district(i);local a=mandate(i,now)
 local lines={t.title(i).."   ·   "..specialties[i],"Stores   "..store(i).food.." food   "..(i<4 and (store(i).wood.." wood   "..store(i).stone.." stone   ") or "")..packs.count(i,"salt").." salt",packs.status(i)}
 if h.labor<24 then table.insert(lines,"Assembly   ·   "..math.floor(h.labor/4).." of 6 sections. Next delivery  ·  "..(i==4 and "salt" or (h.labor==4 or h.labor==16) and "stone" or "wood")) end
 local plan=L.supplyPlan(i,now)
 if plan then
  table.insert(lines,"Food reserve goal  "..plan.foodGoal.."   ·   Short by  "..plan.foodGap.."   ·   Foraging  "..plan.forage)
  if plan.job~="" then
   table.insert(lines,"Next "..plan.job.." stage   ·   "..(plan.carried and "Builder must carry " or "Store needs ")..plan.woodGap.." wood and "..plan.stoneGap.." stone")
  end
  table.insert(lines,"Cutting wood  "..plan.chop.."   ·   Mining  "..plan.mine)
 end
 if h.speaker then table.insert(lines,h.speaker.." holds the seal.") end
 if a then
  local word=h.progressTrace==a.trace and h.progress or a.workerName and (a.workerName.." took the job.") or "Awaiting a volunteer."
  table.insert(lines,"Council   ·   "..a.motion..". "..word)
 end
 if h.account then table.insert(lines,h.account) end
 if h.petition and not h.petition.closed then table.insert(lines,h.petition.text) end
 for _,kind in ipairs({"well","mill"}) do
  local q=h[kind];if q then table.insert(lines,(kind=="mill" and "Cider mill" or "Well").."   ·   "..({"surveyed","foundations","frame","open"})[q.stage+1]..(q.used and ("   ·   "..q.used.." uses") or "")) end
 end
 if h.business then table.insert(lines,"Chartered press   ·   "..h.business.dividend.." portions held for the backer.") end
 if i<4 then
  table.insert(lines,"Workshop kits   ·   "..(h.kitsMade or 0).." made   ·   "..(h.usedKits or 0).." used   ·   "..(h.spares or 0).." on reserve")
  local r=h.lastKit
  if r then
   table.insert(lines,(r.worker or r.by).." used "..(r.used or 1).." on "..r.kind:gsub("_"," ")..(r.id and (" #"..r.id) or "").."   ·   "..math.floor(r.before).." → "..math.floor(r.after).." strength   ·   tick "..r.tick)
  end
 end
 if i<=3 then guild.page(i,lines) end
 local receipt=h.lastExchange
 if receipt then
  table.insert(lines,"Returned trade   ·   "..receipt.worker.."   ·   "..t.title(receipt.partner).."   ·   "..receipt.units.." "..receipt.goods.." for "..receipt.units.." "..receipt.paid.."   ·   home at tick "..receipt.tick.."   ·   total received "..h.returnedGoods)
 end
 heritage.page(i,lines)
 return {type="villageLife",text=table.concat(lines,"\n"),days=s.days,site=i,chartered=h.business~=nil,help=h.petition and not h.petition.closed and h.petition.kind or nil}
end
return L
