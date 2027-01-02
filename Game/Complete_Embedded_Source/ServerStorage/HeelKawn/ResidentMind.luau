-- HK304. Private resident experiments, run entirely on the simulation server.
-- Only the dispatcher starts a trial. Its first observed result closes it.
local M={name="HeelKawn resident"}
local industry=require(script.Parent.Guilds).jobs
local pending=setmetatable({},{__mode="k"})
local topics={"Fields","Homes","Works","Repairs"}
local craft={Farmer="Fields",Miner="Works",Woodcutter="Homes",Builder="Homes",Smith="Works"}
local family={restoreBench="Works",guildOrder="Works",garden_bed="Fields",gardenTend="Fields",plantTerrace="Fields",tendGarden="Fields",forage="Fields",forageGrove="Fields",shelter="Homes",raiseHome="Homes",settleHome="Homes",bed="Homes",chest="Homes",hearth="Homes",construct="Homes",workbench="Works",openSchool="Works",benchCraft="Works",repairTool="Works",mine="Works",chop="Works",quarrySalt="Works",tradeSalt="Works",repair="Repairs"}
local function memory(p)
 local s=p:sparkState()
 s.genesis=s.genesis or {}
 local g=s.genesis
 if not g.torres or g.torres.owner~=p.identityKey then
  g.torres={owner=p.identityKey,actions={},order={},results=0,won=0,entered=0,mentored=0,teacherSuccess=0,votes=0}
 end
 return g.torres
end
local function key(action,dest,option)
 local suffix=type(dest)=="number" and dest>0 and ("@"..dest) or ""
 if option and type(option.componentId)=="number" and type(option.componentIncarnation)=="string" then
  suffix="@"..option.componentId..":"..option.componentIncarnation..":"..tostring(option.gardenMode or option.kind or "use")
 end
 return tostring(action)..suffix
end
-- A tutor may point out a resource interest. Only a new, independently
-- eligible local action may address it. It never inherits the old token.
local interests=setmetatable({},{__mode="k"})
local influenced=setmetatable({},{__mode="k"})
local resources={chop="wood",mine="stone",forage="berries"}
M.adviceCounts={reviewed=0,changed=0,entered=0,results=0,success=0}
function M.hasInterest(p)return interests[p]~=nil end
function M.interest(p,kind,tick)
 local resource=resources[kind]
 if not resource or p.isChild or p.soul or p.isPlayer or not p.alive or not p.model or not p.identityKey then return end
 interests[p]={kind=kind,item=resource,seen=tick,owner=p.identityKey,body=p.model,
  control=p.controlEpoch or 0,epoch=p.bodyEpoch or 0}
end
function M.reconsider(p,choices,tick,plan)
 local r=interests[p];if not r then return end
 local age=tick-r.seen
 if age<0 or age>90 or not p.alive or p.isPlayer or p.isChild or p.soul or r.body~=p.model or r.owner~=p.identityKey or
    r.control~=(p.controlEpoch or 0) or r.epoch~=(p.bodyEpoch or 0) then interests[p]=nil;return end
 local n=p.needs or {}
 if (n.hunger or 0)<.55 or (n.energy or 0)<.35 or (n.warmth or 0)<.35 or not p.inventory or p:freeFor(r.item)<1 then interests[p]=nil;return end
 local food=r.item=="berries"
 local gap=plan and plan[food and "foodGap" or r.item.."Gap"] or 0
 if plan and plan.carried and not food and plan.carrier~=p.identityKey then gap=0 end
 local have=(p.inventory[r.item] or 0)+(food and (p.inventory.food or 0) or 0)
 if have>=math.max(1,gap) then return end
 local best,chosen,count=0,nil,0
 for _,o in ipairs(choices) do
  if type(o.weight)=="number" and o.weight>0 and o.weight<math.huge then
   best=math.max(best,o.weight)
   if o.type==r.kind then
    count+=1;chosen=o
   end
  end
 end
 if count~=1 or chosen.weight<best*.70 or chosen.commissionFiber or chosen.toolStudy or chosen.fieldSeedTrace or chosen.workTrace then return end
 local m=memory(p);local prior=m.actions[key(chosen.type,chosen.destination,chosen)]
 if prior and prior.streak>=2 and tick-prior.tick<120 then interests[p]=nil;return end
 interests[p]=nil
 M.adviceCounts.reviewed+=1
 local before=chosen.weight
 local factor=(gap>0 and .45 or .22)*(1-age/120)
 chosen.weight=before*(1+factor)
 if before<best and chosen.weight>best then M.adviceCounts.changed+=1 end
 return chosen
end
function M.markInterest(p,t,choice)
 if t and choice and t.type==choice.type and not t.genesisExact then
  influenced[t]={owner=p.identityKey,body=p.model}
 end
end

-- Session observations never persist as proof or grant authority to perform work.
local live=setmetatable({},{__mode="k"})
local titles={supplyShed="Build stockpile",deliver="Deliver goods",sowBerry="Plant berries",plantTree="Plant tree",forage="Pick berries",chop="Cut timber",mine="Mine stone",roam="Explore",sanctuaryTrade="Visit market",recoverVegetationDrop="Collect drops",excavateVoxel="Dig quarry",socialVisit="Visit neighbor",socialRespond="Respond",shelter="Build shelter"}
local function label(k)
 local s=tostring(k or "idle")
 return titles[s] or (s:gsub("_"," "):gsub("(%l)(%u)","%1 %2"):gsub("^%l",string.upper))
end
local function state(p)
 local r=live[p]
 if not r or r.owner~=p.identityKey or r.body~=p.model or r.control~=p.controlEpoch then
  r={owner=p.identityKey,body=p.model,control=p.controlEpoch,events={}}
  live[p]=r
 end
 return r
end
local function log(p,tick,line)
 local r=state(p)
 if r.events[1] and r.events[1].text==line and tick-r.events[1].tick<8 then return end
 table.insert(r.events,1,{text=line,tick=tick})
 if #r.events>6 then table.remove(r.events) end
end
local function place(pos)
 if typeof(pos)~="Vector3" then return "" end
 return string.format(" at %d, %d",math.round(pos.X),math.round(pos.Z))
end
function M.site(p,c,tick,phase)
 if not p or p.isPlayer or not p.identityKey then return end
 local r=state(p)
 local line=phase.." "..label(c.type)..place(c.position)
 if r.site~=line or tick-(r.siteTick or 0)>80 then
  r.site=line;r.siteTick=tick
  log(p,tick,line)
 end
end
local supply={wood="chop",stone="mine",berries="forage"}
local function goal(p,tick,pool,founding)
 local inv=p.inventory
 local plan=p.spark and p.spark.productionAim
 local cost,why
 if plan and not plan.finished and plan.expires>tick then
  cost=plan.cost;why=label(plan.kind or plan.item or "workshop")
 end
 if founding and (pool.wood or 0)<8 then
  cost={wood=8};why="Stockpile"
 end
 local best,score
 if cost then
  for _,k in ipairs({"wood","stone","berries"}) do
   local required=cost[k] or 0
   local have=(inv[k] or 0)+(why=="Stockpile" and (pool.wood or 0) or 0)
   if required>have and p:freeFor(k)>0 then
    local gap=required-have
    local value=gap/required
    if not score or value>score then
     score=value;best={action=supply[k],title=why.." needs "..gap.." "..k}
    end
   end
  end
 end
 if best then return best end
 if founding then return {action="supplyShed",title="Build shared storage"} end
 local f=p.spark and p.spark.forestry
 if f and (f.replant or 0)>0 and (inv.treeSeeds or 0)>0 then
  return {action="plantTree",title="Replace cut trees"}
 end
 if (pool.food or 0)<12 then
  return {action=(inv.berrySeeds or 0)>0 and "sowBerry" or "forage",title="Food reserve low"}
 end
end
function M.planDay(p,options,tick,pool,founding)
 if p.isChild or p.isPlayer or not p.identityKey then return end
 local r=state(p)
 r.goal=nil
 if p.needs.energy<.4 or p.needs.hunger<.5 or p.needs.warmth<.32 then return end
 local g=goal(p,tick,pool,founding)
 local hint=r.tip
 if hint and tick-hint.tick>180 then r.tip=nil;hint=nil end
 local history=memory(p).actions
 for _,o in ipairs(options) do
  if (o.weight or 0)<=0 then continue end
  local same=g and o.type==g.action
  local prior=history[key(o.type,o.destination,o)]
  if prior and prior.streak>=2 and tick-prior.tick<80 then continue end
  if same then
   r.goal=g
   o.weight*=1.9
  end
  if hint and o.type==hint.action and not same then o.weight*=1.25 end
 end
 if r.goal then r.goal.tick=tick end
end
function M.decision(p,choice,options,tick)
 if not p or p.isPlayer or not p.identityKey or not choice then return end
 local r=state(p)
 local other,top=nil,0
 for _,o in ipairs(options or {}) do
  if o.type~=choice and (o.weight or 0)>top then other=o.type;top=o.weight end
 end
 r.other=other;r.choice=choice;r.choiceTick=tick
 local g=r.goal
 local why=g and g.tick==tick and choice==g.action and g.title
 log(p,tick,"Chose "..label(choice)..(why and " / "..why or "")..(other and " / also considered "..label(other) or ""))
end
function M.request(p,tick)
 local g=state(p).goal
 if not g or tick-g.tick>140 then return end
 return {kind="supplyRequest",priority=1,message=g.title.." / "..label(g.action),evidence=g}
end
function M.exchange(a,b,tick,fromA,fromB)
 local function tell(p,q,offered)
  local r=state(p);local g=r.goal
  if not g or offered~=g or tick-g.tick>140 or not g.action then return end
  local msg=(p.name or "Neighbor").." / "..g.title
  state(q).tip={action=g.action,tick=tick,message=msg}
  log(q,tick,"Heard "..msg)
  log(p,tick,"Shared with "..q.name.." / "..g.title)
 end
 tell(a,b,fromA);tell(b,a,fromB)
end
function M.brief(p,tick)
 local r=state(p);local notes={}
 for _,e in ipairs(r.events) do
  if tick-e.tick<=500 and #notes<3 then table.insert(notes,{age=tick-e.tick,event=e.text}) end
 end
 return notes
end
function M.view(p,choice,tick)
 local r=state(p);local n=p.needs or {};local inv=p.inventory or {}
 local t=p.task or {};local a=type(t.action)=="table" and t.action or {}
 local pos=a.position or t.target
 local dest=a.type or t.counter or t.item
 local g=r.goal
 local goalText=g and tick-g.tick<150 and g.title or ""
 local taskName=p.soul and p.soul.trip and p.soul.trip.kind or t.type or (p.soul and p.soul.mode) or "idle"
 local latest=r.events[1]
 local lines={}
 for _,e in ipairs(r.events) do
  if #lines<4 then table.insert(lines,"t"..e.tick.."   "..e.text) end
 end
 local food=math.round(100*(n.hunger or 0))
 local energy=math.round(100*(n.energy or 0))
 local focus=dest and label(dest) or (goalText~="" and goalText or (food<40 and "Hungry" or energy<35 and "Tired" or ""))
 return {id=tostring(p.identityKey),name=p.fullName and p:fullName() or p.name,task=label(taskName),focus=focus,
  detail=(dest and label(dest) or label(taskName))..place(pos).."   /   "..(goalText~="" and goalText or "No active supply goal"),
  needs=p.soul and string.format("Fullness %d%%    Energy %d%%    Food cargo %d    Salt %d",food,energy,p.soul.cargo or 0,p.soul.salt or 0) or string.format("Fullness %d%%    Energy %d%%    Wood %d    Stone %d    Berries %d    Meals %d",food,energy,inv.wood or 0,inv.stone or 0,inv.berries or 0,inv.food or 0),
  latest=latest and latest.text or "Waiting for activity",stamp=latest and latest.tick or -1,lines=lines}
end
function M.begin(p,t,action,dest,tick,exact)
 if not p or p.isPlayer or not t or not p.identityKey or not action then return end
 local old=pending[p]
 if old and old.task==t then return end
 local m=memory(p);local k=key(action,dest,t);local a=m.actions[k]
 log(p,tick,(exact and "Qwen choice started / " or "Started / ")..label(action)..place(t.target))
 m.entered=m.entered+1
 local estimate=math.floor(100*((a and a.rate) or .5)+.5)
 pending[p]={task=t,action=action,owner=p.identityKey,k=k,teacher=exact==true,epoch=p.controlEpoch or 0,bodyEpoch=p.bodyEpoch or 0,body=p.model}
 local localChoice=influenced[t]
 if not exact and localChoice and localChoice.owner==p.identityKey and localChoice.body==p.model then
  pending[p].consulted=true;M.adviceCounts.entered+=1
 end
 m.prediction=k.." / "..(a and (estimate.."%") or "new")..(exact and " / Q" or "")
 m.at=tick
end
function M.finish(p,t,action,ok,tick)
 local q=pending[p]
 if not q or q.closed or q.task~=t or action~=q.action or type(ok)~="boolean" then return end
 q.closed=true
 if p.identityKey~=q.owner or p.isPlayer or (p.controlEpoch or 0)~=q.epoch or (p.bodyEpoch or 0)~=q.bodyEpoch or p.model~=q.body then return end
 local m=memory(p);local a=m.actions[q.k]
 if not a then
  if #m.order>=40 then m.actions[table.remove(m.order,1)]=nil end
  a={rate=.5,count=0,streak=0,teacher=0};m.actions[q.k]=a;table.insert(m.order,q.k)
 end
 a.count=a.count+1;a.streak=ok and 0 or math.min(5,a.streak+1)
 a.rate=.76*a.rate+(ok and .24 or 0);a.tick=tick
 if q.consulted then
  M.adviceCounts.results+=1
  if ok then M.adviceCounts.success+=1 end
 end
 m.results=m.results+1;m.won=m.won+(ok and 1 or 0)
 if q.teacher then
  m.mentored=m.mentored+1;m.teacherSuccess=m.teacherSuccess+(ok and 1 or 0)
  a.teacher=.65*a.teacher+(ok and .35 or -.35)
  m.teacherLast=q.k..(ok and " succeeded" or " failed")
 end
 log(p,tick,(ok and "Succeeded / " or "Missed / ")..label(action).." / "..a.count.." measured attempts")
 m.lastAction=q.k;m.lastOK=ok;m.lastTick=tick
 m.last=(ok and "OK " or "Miss ")..q.k.." t"..tick
 m.area=family[action]
end
function M.factor(p,o,tick)
 local m=memory(p);local a=m.actions[key(o.type,o.destination,o)]
 local v=1
 if a then
  local age=math.max(0,tick-a.tick)
  local fresh=600/(600+age)
  v=v+fresh*((a.rate-.5)*.8+.24*a.teacher)
  if a.streak>=2 and age<65 then v=v*.58 end
 end
 if m.shared and m.shared.untilTick>=tick and family[o.type]==m.shared.kind then v=v*1.12 end
 return math.max(.45,math.min(1.55,v))
end
function M.bias(p,options,tick)
 if p.isPlayer or not p.identityKey then return end
 local n=p.needs or {}
 if (n.hunger or 1)<.3 or (n.energy or 1)<.25 or (n.warmth or 1)<.28 then return end
 for _,o in ipairs(options) do
  if type(o.weight)=="number" and o.weight>0 and o.type then o.weight=o.weight*M.factor(p,o,tick) end
 end
end
function M.audit(p,choice)
 local m=memory(p)
 return {tostring(p.identityKey),tostring(choice),m.prediction or "Awaiting entry",m.won.." / "..m.results.."   •   "..m.votes.." votes",m.last or "No result yet",m.teacherSuccess.."/"..m.mentored}
end
-- The record of a speech and the village that can carry it out are independent.
local function quote(turn)
 if not turn then return "" end
 local s=turn.text:gsub("%s+"," ")
 local c=s:match("([^%.!?]+[%.!?])%s*$") or s
 c=c:match("^%s*(.-)%s*$")
 if #c<4 then c=s end
 return string.sub(c,1,(utf8.offset(c,113) or (#c+1))-1)
end
local function first(name)
 local s=name or ""
 return s:match("^HeelKawnian%d+%s+(.+)$") or s:match("^Wanderer%d+%s+(.+)$") or s:match("^(%S+)") or "friend"
end
local function cap(s) return string.upper(s:sub(1,1))..s:sub(2) end
local numbers={[0]="no","one","two","three","four","five","six","seven","eight","nine","ten","eleven","twelve"}
local function num(n) return numbers[n] or tostring(n) end
local function best(score,start)
 local picked=start or "Fields"
 for _,k in ipairs(topics) do if score[k]>score[picked] then picked=k end end
 return picked
end
local other={Fields="look for seed and a clear path to the beds",Homes="walk the plots and check the doors",Works="check the bench and its supply of timber",Repairs="find the damaged site"}
local matter={Fields="food",Homes="housing",Works="craft and supplies",Repairs="repairs"}
local function needs(b)
 if b.housing then return b.housing.unhoused or 0 end
 return b.unhoused or math.max(0,(b.residents or 0)-(b.homes or 0))
end
local function project(k,b,home)
 local name=b.community or "our village"
 local deep=b.saltStone~=nil
 local n=needs(b)
 local function plan(action,object,work,reason,done,miss,rank)
  return {kind=k,home=home,where=name,action=action,forResident=action=="House" and n==1 and b.needsIdentity or nil,object=object,work=work,reason=reason,done=done,miss=miss,rank=rank}
 end
 if k=="Repairs" then
  return plan("repair","the repairs","mend one damaged structure","There is damage to see to in "..name..".","One structure is sound again.","Check who can reach the damage and what they need.",10)
 elseif k=="Homes" then
  local why=n==1 and "One of us still needs a home." or num(n).." of us still need homes."
  if n==1 and b.needsName then why=b.needsName.." still needs a place to sleep." end
  if n==0 then why="We should check that every household has a place to sleep." end
  if deep and b.housing and ((b.housing.vacant or 0)>0 or (b.housing.moving or 0)>0) then
   return plan("settleHome","a vacant chamber","help a resident move into an existing chamber",cap(why).." We have space in the rock already.","A resident has moved into a finished chamber.","Check the claim and the passage to the chamber.",8)
  end
  return plan(deep and "raiseHome" or "House",deep and "a new chamber" or "a new house",deep and "finish a family chamber" or "finish a furnished house for a resident",cap(why),deep and "The family chamber is finished." or "The house is finished, with a bed and a chest inside.","Walk the plots with a builder before marking out more ground.",7)
 elseif k=="Fields" then
  local low=(b.sharedFood or 0)<(b.residents or 0)
  local why=low and "Our shared stores hold less than one portion apiece." or "We can put food aside for leaner days."
  if (b.farms or 0)==0 then
   return plan(deep and "plantTerrace" or "garden_bed",deep and "the first terrace" or "the first garden",deep and "cut a planting terrace" or "finish a garden bed","There’s nowhere to plant our seed yet.","The first growing bed is ready.","Inspect the site before committing more materials.",low and 11 or 6)
  end
  if deep then return plan("tendGarden","the terrace harvest","bring a harvest home from the terraces",why,"Food from the terraces reached the Hall.","Check which terraces are ready to pick.",low and 11 or 3) end
  if (b.planted or 0)<1 or (b.availablePick or 0)==0 and (b.availableSow or 0)>0 then
   return plan("sown","the next sowing","sow a berry bed","The beds are empty. A little seed would put them to use.","A gardener has sown a new crop.","Check seed stocks and the soil of the empty beds.",low and 11 or 4)
  end
  return plan("reaped","the berry harvest","pick a crop of berries",(b.ripe or 0)>0 and "We have berries ripe for picking." or "There are berries growing. We should plan the picking now.","A gardener picked three berries from a bed.","Check the ripening crop before sending another picker.",low and 11 or 4)
 end
 if b.tradeHome and (deep or b.summit or b.request or (b.workshops or 0)>0) then
  local other=b.tradeWith=="Hall of Salt" and "the Hall of Salt" or b.tradeWith
  local x=plan("packTrade","the road to "..other,"send "..b.export.." to "..other.." for "..b.import,
   "They can spare "..b.import.." and we can spare "..b.export..".","The horses returned from "..other.." with "..b.import..".",
   "Check both stores again before promising the same load.",b.summit and 12 or b.request and 10 or 6)
  x.partner=b.tradeHome;return x
 end
 if deep then
  if (b.saltStone or 0)<3 then return plan("quarrySalt","a load of salt","bring a fresh cut of salt home","Our masons have fewer than three salt blocks in reserve.","Fresh salt reached the Hall.","Check the quarry path and who can carry a load.",5) end
  if (b.schools or 0)==0 then return plan("openSchool","a place to teach","open a school in the Hall","We have salt to build with and no school for our young.","A school opened its doors.","Ask the masons where work on the school stopped.",5) end
  local place=b.buyerName or "a willing neighbour"
  local x=plan("tradeSalt","the salt trade","take a block of salt to "..place.." and bring a ration home",b.buyer and (place.." has food to spare and room for our salt.") or "The villages are keeping their last provisions.","A trader brought food home in exchange for salt.","Ask the cooks which pantry can spare a ration.",b.buyer and 5 or 0)
  x.partner=b.buyer;return x
 end
 if (b.workshops or 0)==0 then return plan("Workshop","a village workshop","finish a village workshop","We still have no shared workshop.","The workshop is built.","Check the timber and walk the proposed site.",6) end
 if b.workingBench==false then
  return plan("restoreBench","a new bench","install a workbench under the workshop roof","The workshop is standing, but its bench is gone.","The replacement bench is ready.","Check for a clear place under the workshop roof.",6)
 end
 if b.well==false and (b.farms or 0)>0 then
  return plan("well","a common well","sink a well beside the gardens",(b.wellStage or 0)>0 and "We should finish the lining before the next dry spell." or "We could keep the beds watered through a dry spell if we set stone aside now.","The well is open and the gardeners can draw water.","Bring stone for the lining and wood for the windlass.",(b.wellStage or 0)>0 and 9 or 6)
 end
 if b.well and not b.mill and ((b.harvestsSinceUpgrade or 0)>0 or (b.farms or 0)>1 or (b.millStage or 0)>0) then
  return plan("mill","a cider mill","build a mill to press the berry crop",(b.millStage or 0)>0 and "We've made a start on the mill. Let's finish it." or "We could put more of the fruit into the village stores if we had a press.","The mill is open for the first pressing.","Inspect the frame and bring timber to the mill yard.",6)
 end
 if not b.station and (b.returned or 0)>=2 then
  return plan("depot","a shelter at the roadhead","build a way station beside the pack train","Our keepers have brought two loads home. They need shelter when they unload.","The new road station is open.","Take six timber and two stone out to a clear patch beside the road.",5)
 end
 if b.foundryPattern and not b.discovery then
  return plan("experiment","a borrowed design","try the counterweight sent from "..b.foundryPattern,"We have a pattern from another keeper. We should see whether it works with our stone.","A maker tested the imported design.","Find an open bench for the trial.",5)
 end
 local recipe=b.nextCraft and industry[b.nextCraft]
 if recipe and ((b.spares or 0)>0 or b.review and b.review.action=="bundle") and (b.damage or 0)==0 then
  local source=b.volunteer and (" "..b.volunteer.." can work with what we have.") or ""
  return plan(b.nextCraft,recipe.name,recipe.work,recipe.why..source,"The workshop finished "..recipe.name..".","Check the supplies and see who can reach the covered bench.",5)
 end
 if b.exportTask and (b.spares or 0)>=1 then
  return plan("supplies","the trade stores","bring "..b.exportTask.." to the pack train","We could spare a load for the next trading party.","The keeper received a load of "..b.exportTask..".","Check the carriers' packs and the road to the gate.",3)
 end
 if b.hasFire==false and (b.residents or 0)>=2 then
  return plan("hearth","a shared fire","set a hearth under cover for shared meals","There’s no fire where we can share supper.","A new hearth is ready for supper.","Check for a clear room and six stones.",5)
 end
 if b.pressReady then
  return plan("press","a batch of cider","press the berries at the mill","There's enough ripe fruit in our baskets to fill a crock for the pantry.","The miller pressed a batch of fruit.","Check the baskets and make room in the pantry.",4)
 end
 if (b.spares or 0)>=1 and b.worn==false and (b.damage or 0)==0 then
  if b.discovery or (b.practice or 0)<2 then
   return plan("inspectBench","a workshop inspection","check the workshop bench and count the repair kits","We've got spare kits. Before we make more, let's make sure the bench is still usable.","A keeper reached the bench and counted the spare kits.","Check the path to the workshop and the shelter over the bench.",0)
  end
  return plan("experiment","a better fruit press","test a new counterweight at the workshop","We've learned enough from fitting tools to try improving the press.","A maker tested the counterweight at the bench.","Take two wood and one stone to the bench.",3)
 end
 if (b.spares or 0)>=1 and b.worn and (b.damage or 0)==0 then return plan("repairTool","a worn tool","mend a worn tool","There's a kit in reserve. Let's care for the tools we carry.","A worn tool was repaired.","Check whether any tool actually needs attention.",1) end
 local why=(b.spares or 0)==1 and "One more kit would fill our repair shelf." or "Our workshop has no repair kit in reserve."
 return plan("bundle","a repair kit","make one repair kit at the village workshop",why,"A craftsperson put a finished kit on the workshop shelf.","Check that someone can reach the covered bench with wood and stone.",(b.spares or 0)==0 and 5 or 3)
end
local function evidence(m,j)
 local a=m.people[j];local turn=m.turns[j]
 local b=(turn and turn.register) or (m.books and m.books[j]) or {}
 return project(turn.priority,b,a and (a.home or (a.q and a.q.home)) or 1)
end
-- A delegate can support a neighbour's proposal. The working notes keep the
-- place and the action with that proposal even if support crosses a border.
local help={
 depot={"Keep the horses clear of the through road.","Bring timber out to the gate.","I'd give the keeper a roof before the rains."},
 hearth={"Keep a path between the fire and the door.","How much stone is left after building?","Save a place for the pickers when they return."},
 press={"Keep two berries back for the journey home.","Who has enough fruit to run the mill?","Check the pantry before we start."},
 inspectBench={"I'll count what is left before we cut more timber.","Can the keeper get to the bench?","We should check the roof while we're there."},
 experiment={"Count the fruit before trying the press.","I would try a timber frame before risking good stone.","Will a heavier weight split the beam?"},
 well={"Who can spare two stones for the first course?","A timber frame should keep the mouth from caving in.","Save a full bucket for the driest bed."},
 mill={"Do we have three sound timbers for the next lift?","Leave a clear approach for the fruit pickers.","I'd keep the first pressing for our own tables."},
 packTrade={"Leave enough at home to see us through the journey.","Will the other keeper still have the goods when the horses arrive?","Let’s wait for the packs to come back before we promise another load."},
 supplies={"What could we spare from our own packs?","I'd keep a little back for repairs.","See the goods to the gate before calling for the horses."},
 restoreBench={"Check the floor before carrying a bench in.","Leave the path to the door open.","Save four pieces of wood for the new bench."},
 bundle={"One length of wood, one stone. The smith can put those together at the bench.","If a roof gives way in the rain, we'll be glad to have the kit ready.","Leave the kit where the next person through the workshop door can find it."},
 House={"Has anyone walked the ground in front of the door? That's where I'd start.","Give the builder room to work. The doorway needs a clear approach.","A bed under a dry roof is worth more than another plot marked in the mud."},
 garden_bed={"A bed takes two lengths of wood. We can worry about the seed once it's in place.","Leave a path wide enough to carry the harvest back.","Put the first bed within walking distance of the houses."},
 sown={"I'd check the soil before spending seed.","Save a little seed. We may need to sow again.","Let's see one row take root before we clear another."},
 reaped={"Leave room for three berries in the basket.","Pick the ripe fruit first and leave the green berries on the bush.","Keep the seed from that crop for the next planting."},
 tradeSalt={"Find out who wants salt before anyone sets out.","Bring the food all the way back to the Hall.","A long journey is worth it if the food makes it home."},
 settleHome={"Let's walk the passage with the new tenant.","Find the owner before sending a family into an empty chamber.","I'd settle the move before cutting into the rock again."},
 raiseHome={"Leave the chambers promised to other families alone.","The mason needs salt blocks to start.","I'd ask who still needs a room before we cut the next doorway."},
 repair={"Look at the damage first so we know how much to carry.","Use what we have put aside before cutting fresh timber.","Make sure the builders can reach the break."},
 Workshop={"Leave the front open so people can carry timber in.","A roof over the bench would give us somewhere to work through the rain.","I'd build close to the houses so a broken tool needn't cost a long walk."},
 openSchool={"Let the young learn close to home.","Make space for the children before we carve more chambers.","I'd like the apprentices to have a room of their own."},
 quarrySalt={"Send someone who can bring the blocks all the way back.","The mason can use a fresh cut of salt.","Keep the next load for the Hall."},
 repairTool={"Inspect the edge before we change the haft.","Mend the tools we have before making another.","A good handle is worth saving."},
 tendGarden={"Bring that food home before taking on another journey.","Choose a terrace that's ready for picking.","I'd check the pantry again when the pickers get home."},
 plantTerrace={"Choose a place the pickers can reach.","Carve the bed close to the Hall.","Let's see what grows there before cutting the next terrace."}
}
for key,r in pairs(industry) do
 help[key]={r.tip,"Can we leave enough in store for the next house?","Let's see the finished work before we order any more."}
 family[key]="Works"
end
-- A proposal describes a job, not just its broad category. The chair and the
-- model receive the same roll, with no ability to rewrite another speaker.
local function subject(n) return n=="Hall of Salt" and "the Hall of Salt" or n end
local function context(x,b)
 if x.action=="bundle" then
  if (b.spares or 0)==1 then return "We're one kit short of a full shelf." end
  if (b.timber or 0)>0 and (b.stone or 0)>0 then return "We have wood and stone in store, but no repair kit." end
 end
 return x.reason
end
local function possible(k,b)
 if k=="Works" and b.workingBench and (b.damage or 0)>0 and (b.spares or 0)>0 then return false end
 if k=="Works" and b.saltStone and not b.tradeHome and b.saltStone>=3 and (b.schools or 0)>0 and not b.tradingPartner then return false end
 if k=="Homes" then return needs(b)>0 end
 if k=="Repairs" then return (b.damage or 0)>0 end
 if k=="Fields" and (b.farms or 0)>0 then
  if b.saltStone~=nil then return b.terraceStock==nil or b.terraceStock>0 end
  return b.availableSow==nil or b.availableSow>0 or (b.availablePick or 0)>0
 end
 return true
end
function M.ready(b,i)
 if needs(b)>0 or (b.damage or 0)>0 then return true end
 if b.request or b.tradeWith then return true end
 if possible("Fields",b) and ((b.sharedFood or 0)<(b.residents or 0)*2 or (b.availablePick or 0)>0) then return true end
 local x=project("Works",b,i)
 if x.action=="tradeSalt" then return b.tradingPartner==true and x.partner~=nil end
 return x.rank>0
end
local function lineFor(p,m,b)
 local d=memory(p);local a=m.people[m.index];local last=m.turns[#m.turns]
 local prior=last and m.ideas and m.ideas[#m.turns]
 local area=craft[p.profession] or (p.soul and ({"Works","Fields","Works","Homes"})[p.soul.craft]) or d.area
 local choices,score={},{}
 for _,k in ipairs(topics) do
  local x=project(k,b,a.home or (a.q and a.q.home) or 1);choices[k]=x
  local w=x.rank
  if b.watcherPriority==k and x.rank>0 then w=w+1.65 end
  if b.active and b.job==x.work then w=w-3 end
  if area==k then w=w+1.4 end
  if d.area==k and d.lastOK==false then w=w+.45 end
  if b.review and b.review.kind==k and (not b.review.action or b.review.action==x.action) then w=w-(b.review.met and 1 or 1.6) end
  if m.challenge and m.challenge.kind==k then w=w-4 end
  if k=="Fields" and (b.sharedFood or 0)>2*(b.residents or 1) then w=w-3 end
  if k=="Works" and x.action=="tradeSalt" and b.tradingPartner==false then w=-8 end
  if b.summit and k=="Fields" and not b.request then w=w-1.5 end
  if x.action=="inspectBench" and x.rank==0 then w=-7 end
  if not possible(k,b) then w=-100 end
  score[k]=w
 end
 local k=best(score,area and score[area] and area or "Fields")
 local own=choices[k];local x=own;local here=x.where
 local address=last and first(last.name) or ""
 local phrase="";local style=((d.votes or 0)+m.index)%3
 local past=b.review
 local why=context(x,b)
 local placeName=subject(here)
 local spoken=0
 local earlier,earlierName
 for j,u in ipairs(m.turns) do
  local idea=m.ideas and m.ideas[j]
  if idea and idea.action==x.action and idea.home==x.home then earlier=idea;earlierName=first(u.name);break end
 end
 for _,idea in ipairs(m.ideas or {}) do if prior and prior.action==idea.action and prior.home==idea.home then spoken=spoken+1 end end
 local ask=({"Let's "..x.work..".","I'd like us to "..x.work..".","Could we "..x.work.."?"})[style+1]
 if not last then
  local place=m.village=="concord" and ({("A word from "..placeName..". "),("I came from "..placeName.." to ask for help. "),("Back in "..placeName..", here’s what concerns me. ")})[style+1] or ""
  if past and past.object then
   if past.action==x.action and not past.met then
    place="We didn't finish "..past.object.." in "..placeName..". "
    why=({bundle="Could someone check the way to the bench?",House="I'd walk the approach this time.",sown="Do we have seed and good soil?",reaped="Has the fruit ripened yet?"})[x.action] or why
   elseif past.met then place="We saw "..past.object.." through in "..placeName..". " end
  end
  if b.lastLoss and b.lastLoss~=d.lossHeard and type(b.lastLoss)=="string" then
   place=b.lastLoss.." ";d.lossHeard=b.lastLoss
  elseif b.discovery and x.action=="mill" then place="We have a new way of pressing fruit. " end
  if m.challenge then place="Richard asked us to think again. " end
  phrase=place..why.." "..ask
 elseif not prior then
  -- A model spoke last. Respond to its actual words without guessing its work order.
  phrase=address..", you said “"..quote(last).."” "..why.." "..ask
 elseif prior.action==x.action and prior.home==x.home then
  x=prior
  local tip=help[x.action][(spoken-1)%3+1]
  local goods=p.inventory or {}
  if x.action=="bundle" and spoken==1 and (goods.wood or 0)>0 and (goods.stone or 0)>0 then
   tip="I've got wood and stone with me. Is there room at the bench?"
  elseif x.action=="House" and spoken==1 and (goods.wood or 0)>=16 then
   tip="I have enough timber for a small house. We should walk the plot before we cut another tree."
  elseif x.action=="sown" and spoken==1 and (goods.berrySeeds or 0)>0 then
   tip="I've got berry seed in my pack. Which bed should we sow first?"
  elseif x.action=="reaped" and spoken==1 and (b.ripe or 0)>0 then
   tip="We've got ripe fruit already. Can we pick it before anyone clears another bed?"
  end
  phrase=({address..", I'm with you. ","A thought about "..x.object..". ",address..", can I add something? "})[style+1]..tip
 elseif prior.rank>=9 and score[k]<8 and own.action~=prior.action and spoken<2 and not m.challenge then
  x=prior
  phrase=address..", I can wait for "..own.object..". Let's see to "..prior.object.." in "..prior.where.." first."
 elseif prior.action==x.action then
  local tip=help[x.action][(spoken+style)%3+1]
  if prior.rank>=x.rank and spoken<2 then
   x=prior
   phrase=address..", "..here.." could use "..own.object.." too. "..(style==0 and "Let "..prior.where.." go first." or tip)
  else
   phrase="What about "..here..", "..address.."? "..why.." "..tip
  end
 elseif earlier and earlierName~=address then
  x=earlier
  local tip=help[x.action][1+(style+#m.turns)%3]
  phrase=address..", I hear you about "..prior.object..". I'd still start with "..earlierName.."'s idea for "..subject(x.where)..". "..tip
 elseif prior.kind==x.kind then
  phrase=address..", I agree about "..matter[k]..". In "..placeName.." I'd start with "..x.object..". "..why
 else
  local lead=({address..", I'd put "..x.object.." in "..placeName.." ahead of "..prior.object..". ",address..", could "..prior.object.." wait? ","Before we tackle "..prior.object..", hear me out about "..placeName..". "})[style+1]
  phrase=lead..why..(style==0 and "" or (" "..ask))
 end
 m.ideas=m.ideas or {};m.ideas[m.index]=x
 return x.kind,phrase
end
function M.plan(m,k)
 local selected;local counts={};local choices={}
 for j,r in ipairs(m.turns) do
  if r.priority==k then
   local x=m.ideas and m.ideas[j] or evidence(m,j)
   local key=table.concat({tostring(x.home),x.action,tostring(x.partner or ""),tostring(x.forResident or "")},"/");counts[key]=(counts[key] or 0)+1
   choices[#choices+1]={plan=x,key=key,by=first(r.name)}
  end
 end
 for _,u in ipairs(choices) do
  if not selected or counts[u.key]>counts[selected.key] or counts[u.key]==counts[selected.key] and u.plan.rank>selected.plan.rank then selected=u end
 end
 if selected then local y=table.clone(selected.plan);y.sponsor=selected.by;y.support=counts[selected.key];return y end
 if m.people[1] then return project(k,m.books and m.books[1] or {},m.people[1].home or 1) end
end
function M.choice(m)
 local tally={Fields=0,Homes=0,Works=0,Repairs=0}
 for _,r in ipairs(m.turns) do tally[r.priority]=tally[r.priority]+1 end
 local k=best(tally,m.turns[1].priority)
 return k,tally
end
function M.options(m,b)
 if m.phase=="report" then
  local k,tally=M.choice(m)
  local x=M.plan(m,k)
  return {vote=k,ballots=tally,beneficiary=x.where,job=x.work,proof=x.done,proposedBy=x.sponsor,backing=x.support}
 end
 local a=m.people[m.index];local jobs={}
 for _,kind in ipairs(topics) do
  if possible(kind,b) then
   jobs[kind]=project(kind,b,a.home or (a.q and a.q.home) or 1).work
  end
 end
 local d=memory(a.person)
 return {localJobs=jobs,rememberedProposal=d.lastMotion,rememberedReply=d.heard,ownTrade=a.person.profession}
end
local function report(m)
 local k,tally=M.choice(m)
 local x=M.plan(m,k);local count=tally[k];local total=#m.turns
 local verdict=count==total and "We all put "..matter[k].." first." or cap(num(count)).." of "..num(total).." put "..matter[k].." first."
 for _,c in ipairs(topics) do if c~=k and tally[c]==count then verdict=verdict..(m.turns[1].priority==k and " The deciding vote was mine." or " Our usual order settled the tie.");break end end
 local dissent=""
 for j,u in ipairs(m.turns) do
  local y=m.ideas and m.ideas[j] or evidence(m,j)
  if y.home~=x.home or y.action~=x.action then
   if not (m.ideas and m.ideas[j]) then
    dissent=u.priority~=k and ("\n\n"..first(u.name).." would have put "..matter[u.priority].." first.") or dissent
   else
    dissent="\n\n"..first(u.name).." spoke for "..y.object.." in "..y.where..". That will have to wait."
   end
   if u.priority~=k then break end
  end
 end
 local outcome=x.action=="bundle" and "I'll look for the finished kit on the shelf. It takes a piece of timber and a stone." or ({
  well="I'll send word once the lining, frame and windlass are in place.",
  mill="When the sails turn, we can start pressing fruit for the store.",
  packTrade="We’ll check the packs here when the horses come back.",
  reaped="I’ll ask the picker to show us the fruit.",sown="We’ll look for a newly planted bed before asking for another.",
  tendGarden="I’ll wait for the food to reach the Hall before I write again."
 })[x.action] or "I’ll send word once the work is done."
 if x.support<count and x.support>0 then
  local names={}
  for j,r in ipairs(m.turns) do
   local idea=m.ideas and m.ideas[j]
   if idea and idea.home==x.home and idea.action==x.action then names[#names+1]=first(r.name) end
  end
  if #names==2 then verdict=verdict.." "..names[1].." and "..names[2].." backed this particular job."
  elseif #names==1 then verdict=verdict.." "..names[1].." suggested this job." end
 end
 local reason=x.reason
 if m.village=="concord" and x.home~=m.people[1].home then
  reason=x.sponsor.." put it this way. “"..reason.."”"
  for _,turn in ipairs(m.turns) do
   if first(turn.name)==x.sponsor and not string.find(turn.text,x.reason,1,true) then reason="The proposal came from "..x.sponsor.."." end
  end
 end
 local where=x.where=="Hall of Salt" and "the Hall of Salt" or x.where
 local lead="Richard, we've asked "..where.." to "..x.work..". "
 if m.village~="concord" then
  lead="Richard, in "..where.." we've agreed to "..x.work..". "
 elseif x.support==total then
  lead="Richard, we were of one mind today. We've asked "..where.." to "..x.work..". "
  verdict=""
  outcome=outcome..dissent;dissent=""
 end
 return k,lead..reason.."\n\n"..(verdict~="" and (verdict.." ") or "")..outcome..dissent
end
-- Carry a still-active investigation across repeated failed votes. Keep its
-- trace stable for in-flight observers, while bounding the renewal window.
function M.recoveryAfter(old,trace,tick)
 if old and tick<=old.ends and tick-(old.started or tick)<1800 then
  old.ends=math.min((old.started or tick)+1800,math.max(old.ends,tick+900));old.latestTrial=trace;return old
 end
 return {trace=trace,started=tick,ends=tick+900,observations={},causes={},productive=0}
end
function M.reply(m,snapshot)
 local a=m.people[m.index];local k,line
 if m.phase=="report" then k,line=report(m) else k,line=lineFor(a.person,m,snapshot.publicWorks or {}) end
 local id="R-"..string.sub(game:GetService("HttpService"):GenerateGUID(false):gsub("-",""),-24)
 return {traceId=id,contextDigest="resident",write=true,model=M.name,quote=quote(m.turns[#m.turns]),priority=k,text=line,adviceTopic="learning"}
end
function M.heard(m,r)
 local d=memory(m.people[m.index].person);d.votes=d.votes+1;d.vote=r.priority
 local a=m.people[m.index];local b=m.books[m.index] or {}
 m.ideas=m.ideas or {}
 local x=m.ideas[m.index] or project(r.priority,b,a.home or (a.q and a.q.home) or 1)
 m.ideas[m.index]=x
 d.lastMotion=x.work;d.heard=m.turns[m.index-1] and m.turns[m.index-1].text or nil
end
function M.duration(x)
 if not x then return 900 end
 if x.action=="packTrade" or x.action=="tradeSalt" then return 3200 end
 if x.action=="well" or x.action=="mill" or x.home==4 then return 1500 end
 return 900
end
function M.open(t,site,row,m,tick)
 local h=t.state.works[site]
 h.trials=h.trials or {}
 local a={kind=row.priority,trace=row.traceId,started=tick,ends=tick+300,count=0,target=site==5 and 4 or 2,order=row.author}
 if row.project and row.project.action and row.project.home then
  local x=row.project
  a.action=x.action;a.home=x.home;a.object=x.object;a.where=x.where;a.work=x.work;a.done=x.done;a.miss=x.miss;a.target=1;a.ends=tick+M.duration(x);a.partner=x.partner;a.sponsor=x.sponsor;a.forResident=x.forResident
 end
 if m.challenge then
  a.baseline=m.challenge.count;a.previous=m.challenge.kind
  row.question="Richard asked us to reconsider "..(m.challenge.object or matter[a.previous] or "the earlier plan").."."
  h.challenge=nil
 end
 table.insert(h.trials,a)
 row.test={ends=a.ends,target=a.target}
end
function M.advance(t,i,kind,tick,who,activity,partner,trace)
 if not kind then return end
 local recovery=M.fieldRecovery(t,i,tick)
 if recovery and kind=="Fields" then recovery.productive=(recovery.productive or 0)+1 end
 local follow=M.workRecovery(t,i,kind,tick)
 if follow then follow.productive=(follow.productive or 0)+1 end
 for _,site in ipairs({i,5}) do
  local h=t.state.works[site]
  for _,a in ipairs(h.trials or {}) do
   if (not trace or trace==a.trace) and kind==a.kind and tick>a.started and tick<=a.ends and (not a.action or a.home==i and activity==a.action and (not a.partner or a.partner==partner) and (not a.forResident or a.forResident==who) and a.count<a.target) then
    if a.action and who then
     local name=tostring(who)
     for _,p in ipairs(t.R.census(i)) do if p.identityKey==who then name=t.life.name(p);break end end
     a.event={trace=a.trace,action=activity,home=i,where=t.title(i),name=name,actor=who,partner=partner,tick=tick,orderTrace=trace}
     local district=t.state.works[i]
     if activity=="packTrade" or activity=="tradeSalt" then
      local r=district.lastExchange
      if r and r.tick==tick and r.actor==who then a.event.delivery=table.clone(r) end
     elseif industry[activity] then
      local r=district.guild and district.guild.receipt
      if r and r.tick==tick and r.actor==who then a.event.batch={output=r.output,quantity=r.count,bench=r.bench,life=r.life} end
     elseif activity=="repair" and district.lastKit and district.lastKit.tick==tick and district.lastKit.by==who then
      a.event.kit=table.clone(district.lastKit)
     end
    end
    a.finished=tick
    a.count=a.count+1;a.recent=who
    a.bySite=a.bySite or {};local source=t.title(i);a.bySite[source]=(a.bySite[source] or 0)+1
    if activity then a.byActivity=a.byActivity or {};a.byActivity[activity]=(a.byActivity[activity] or 0)+1 end
   end
  end
  if i==5 then break end
 end
end
-- A missed field trial opens a bounded voluntary investigation, not a new mandate.
function M.fieldRecovery(t,i,tick,trace)
 local h=t.state.works[i];local a=h and h.fieldRecovery
 if a and tick<=a.ends and (not trace or a.trace==trace) then return a end
end
function M.fieldObserved(t,i,trace,actor,id,incarnation,cause,tick)
 local a=M.fieldRecovery(t,i,tick,trace);if not a then return false end
 local key=tostring(actor)..":"..tostring(id)..":"..tostring(incarnation)
 a.observations=a.observations or {};a.causes=a.causes or {}
 local old=a.observations[key]
 if old then
  if tick-old.tick<300 then return false end
  a.causes[old.cause]=math.max(0,(a.causes[old.cause] or 0)-1)
 else
  local n=0;for _ in pairs(a.observations) do n+=1 end;if n>=32 then return false end
 end
 a.observations[key]={actor=actor,id=id,incarnation=incarnation,cause=cause,tick=tick}
 a.causes[cause]=(a.causes[cause] or 0)+1
 return true
end
-- Separate physical investigations from productive work and from one another.
function M.workRecovery(t,i,kind,tick,trace)
 local h=t.state.works[i];local a=h and h.workRecovery and h.workRecovery[kind]
 if a and tick<=a.ends and (not trace or a.trace==trace) then return a end
end
function M.workAttempt(t,i,kind,actor,reason,tick)
 local a=M.workRecovery(t,i,kind,tick);if not a then return end
 a.attempts=a.attempts or {};a.attempts[#a.attempts+1]={actor=actor,reason=tostring(reason):sub(1,160),tick=tick}
 while #a.attempts>12 do table.remove(a.attempts,1) end
end
function M.workObserved(t,i,kind,trace,actor,id,incarnation,cause,tick)
 local a=M.workRecovery(t,i,kind,tick,trace);if not a then return false end
 local key=tostring(actor)..":"..tostring(id)..":"..tostring(incarnation)
 local old=a.observations[key]
 if old then
  if tick-old.tick<300 then return false end
  -- Latest physical reinspection replaces the stale cause, not the productive tally.
  a.causes[old.cause]=math.max(0,(a.causes[old.cause] or 0)-1)
 else
  local n=0;for _ in pairs(a.observations) do n+=1 end;if n>=32 then return false end
 end
 a.observations[key]={actor=actor,id=id,incarnation=incarnation,cause=cause,tick=tick}
 a.causes[cause]=(a.causes[cause] or 0)+1
 return true
end
function M.review(t,tick)
 for i,h in ipairs(t.state.works) do
  local trials=h.trials
  while trials and trials[1] and (trials[1].ends<tick or (trials[1].action and trials[1].count>=trials[1].target)) do
   local a=table.remove(trials,1);a.met=a.count>=a.target
   a.note=a.kind.."   /   "..a.count.." of "..a.target.." work steps by tick "..a.ends..(a.met and ". Target met." or ". Below target. Next, "..other[a.kind]..".")
   if a.bySite then
    local totals={}
    for j=1,4 do local n=t.title(j);if a.bySite[n] then table.insert(totals,n.." "..a.bySite[n]) end end
    a.note=a.note.." "..table.concat(totals," · ")
   end
   if a.byActivity then
    local kinds={};for k in pairs(a.byActivity) do table.insert(kinds,k) end;table.sort(kinds)
    local parts={};for _,k in ipairs(kinds) do table.insert(parts,k.." "..a.byActivity[k]) end
    a.note=a.note.." | Activity: "..table.concat(parts,", ")..". Work steps are not finished buildings or deliveries."
   end
   if a.previous then
    a.note=a.note.." Earlier trial — "..a.previous.." "..tostring(a.baseline or 0)..". Counts measure activity only."
   end
   if a.action then
    local where=subject(a.where or (a.home and t.title(a.home)) or "the village")
    local finished=a.done or (a.work and ("We finished the job we agreed on. We set out to "..a.work..".")) or "The agreed job is complete."
    local check=a.miss or "Ask the village what still stands in the way."
    a.note=a.met and ("Word from "..where..". "..finished) or ("We still have no word that "..where.." finished the job. "..check)
    if a.met and a.recent and a.home then
     for _,person in ipairs(t.R.census(a.home)) do
      if person.identityKey==a.recent then
       a.worker=t.life.name(person)
       a.note=a.note.." "..a.worker.." did the work."
       break
      end
     end
    end
   end
   if a.withdrawn then a.note=a.withdrawn end
   if not a.met and a.home and not a.withdrawn then
    local loc=t.state.works[a.home]
    if loc.progressTrace==a.trace and loc.progress then a.note=a.note.." Last word — "..loc.progress end
   end
   h.review=a
   if t.life then t.life.review(i,a) end
   for _,row in ipairs(t.R.letters and t.R.letters.rows or {}) do if row.traceId==a.trace then row.review=a.note;break end end
   for j=1,4 do
    if (not a.home and (j==i or i==5)) or j==a.home then
     local loc=t.state.works[j];loc.feedback=table.clone(a)
     if not a.withdrawn and a.kind=="Fields" and j<4 then
      local localCount=(a.bySite and a.bySite[t.title(j)]) or 0
      if not a.met or (i==5 and localCount==0) then
       loc.fieldRecovery=M.recoveryAfter(loc.fieldRecovery,a.trace,tick)
      else loc.fieldRecovery=nil end
     end
     if not a.withdrawn and j<4 and (a.kind=="Homes" or a.kind=="Works") then
      loc.workRecovery=loc.workRecovery or {}
      -- A successful global tally does not establish that every settlement participated.
      local localCount=(a.bySite and a.bySite[t.title(j)]) or 0
      if not a.met or (i==5 and localCount==0) then
       loc.workRecovery[a.kind]=M.recoveryAfter(loc.workRecovery[a.kind],a.trace,tick)
      else loc.workRecovery[a.kind]=nil end
     end
     if a.met then
      for _,p in ipairs(t.R.census(j)) do
       if not p.isPlayer and p.identityKey and p.sparkState then memory(p).shared={kind=a.kind,untilTick=tick+480} end
      end
     end
    end
   end
  end
 end
end
return M
