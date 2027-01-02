-- One continuing actor per person. Only numeric route data and IDs cross a checkpoint.
local Roads=require(game:GetService("ServerStorage").HeelKawn.OathRoads)
local WorldMemory=require(game:GetService("ServerStorage").HeelKawn.WorldMemory)
local A={}
local t,run
local v,cf,ang=Vector3.new,CFrame.new,CFrame.Angles
local up=v(0,1,0)
local function name(p)return p.soul and p.name or p:fullName() end
local function foot(q)return v(q.x,q.y,q.z) end
local function setFoot(q,x) q.x=x.X;q.y=x.Y;q.z=x.Z end
local function height(a)
 local q=a.q
 if q.phase=="seated" and not q.raising then return 3.15 end
 if q.saddleY then return q.saddleY end
 if q.mounted then return 4.5 end
 return a.person.soul and 2.13 or 3
end
local function live(a)
 local p=a.person
 return p.alive and p.identityKey==a.identity and p.model==a.body and a.body.Parent and a.body.PrimaryPart==a.root and a.root.Parent
  and p.task==a.task and p.councilDuty and a.bodyEpoch==p.bodyEpoch and a.controlEpoch==p.controlEpoch and (not a.hum or a.hum.Health>0) and (not p.soul or not p.soul.trip)
end
local function moveHorse(m,b,w)
 m:PivotTo(b*cf(0,2.45,0))
 for _,leg in ipairs(m:GetChildren()) do
  if leg.Name=="Leg" or leg.Name=="Hoof" then
   local x=leg:GetAttribute("Flank");local z=leg:GetAttribute("Stride")
   local a=w*(x*z<0 and -.46 or .46)
   leg.CFrame=b*cf(x,1.92,z)*ang(a,0,0)*cf(0,leg.Name=="Leg" and -.93 or -1.73,0)
  end
 end
end
local function placeHorse(home,x,dir,w)
 t.courierAt[home]=x
 local track=t.state.stableRoads[home] or {};t.state.stableRoads[home]=track
 track.x=x.X;track.y=x.Y;track.z=x.Z;track.dx=dir.X;track.dz=dir.Z
 if math.abs(dir.X)+math.abs(dir.Z)<.001 then dir=v(0,0,-1) end
 moveHorse(t.couriers[home],CFrame.lookAt(x,x+v(dir.X,0,dir.Z)),w)
end
-- Send a council horse to one end of its road. It trots there; it is never snapped across the map.
local function park(q,atFar)
 local list=t.routes[q.home]
 t.courierGoal[q.home]={target=atFar and #list or 1}
 t.state.stableRoads[q.home].goal=t.courierGoal[q.home].target
end
local function towards(home,goal,dt)
 local x=t.courierAt[home];local d=goal-x;local len=d.Magnitude
 if len<.3 then return true end
 local step=math.min(len,dt*24)
 local nextPos=x+d*(step/len)
 t.courierStride[home]=(t.courierStride[home] or 0)+step
 placeHorse(home,nextPos,d,math.sin(t.courierStride[home]*.7))
 return step>=len
end
local function couriers(dt)
 for home,goal in pairs(t.courierGoal) do
  local list=t.routes[home]
  if not goal.index then
   local best,dist=1,math.huge
   for i,p in ipairs(list) do local m=(p-t.courierAt[home]).Magnitude;if m<dist then best,dist=i,m end end
   goal.index=best
  end
  if towards(home,list[goal.index],dt) then
   if goal.index==goal.target then t.courierGoal[home]=nil;t.state.stableRoads[home].goal=nil
   else goal.index=goal.index+(goal.target>goal.index and 1 or -1) end
  end
 end
end
local function pose(a,w)
 local q,p=a.q,a.person
 local sitting=q.phase=="seated" and not q.raising;local writing=q.phase=="writing"
 local centre=t.halls[run.j.site].pos
 local dir=v(q.dx or 0,0,q.dz or -1)
 if sitting then dir=centre-foot(q) elseif writing then dir=v(0,0,-1) end
 if dir.Magnitude<.01 then dir=v(0,0,-1) end
 local x=foot(q)
 local flat=v(dir.X,0,dir.Z)
 if flat.Magnitude<.001 then flat=v(0,0,-1) end
 local base=CFrame.lookAt(x,x+flat)
 if q.mounted then t.courierGoal[q.home]=nil;t.state.stableRoads[q.home].goal=nil;placeHorse(q.home,x,dir,w) end
 local f=base*cf(0,height(a)+math.abs(w)*(q.mounted and .12 or .06),0)
 a.body:PivotTo(f)
 p.councilSeated=sitting or writing
 if a.hum then a.hum.Sit=sitting or q.mounted==true end
 local beat=math.sin((run.clock or 0)*5)
 for _,d in ipairs({-1,1}) do
  local side=d<0 and "Left" or "Right"
  local arm=writing and d>0 and (1.04+.1*beat) or a.speaking and d>0 and (.85+.31*beat) or q.mounted and .89 or sitting and .55 or w*d*.55
  local leg=sitting and 1.52 or q.mounted and .71 or -w*d*.79
  if p.soul then
   a.body:FindFirstChild(side.." sleeve").CFrame=f*cf(1.4*d,.81,0)*ang(arm,0,0)*cf(0,-.9,0)
   a.body:FindFirstChild(side.." boot").CFrame=f*cf(.58*d,-.83,0)*ang(leg,0,0)*cf(0,-.67,-.05)
  else
   for _,k in ipairs({" Hip"," Shoulder"}) do
    local j=a.joints[side..k]
    if j then
     local u=j.origin
     j.motor.C0=cf(u.Position)*ang(k==" Hip" and leg or arm,0,0)*(u-u.Position)
    end
   end
  end
 end
 if writing then
  local h=t.halls[run.j.site]
  h.pen.CFrame=f*cf(1.16+.36*beat,.61,-1.82)*ang(-.47,0,-.42)
 end
end
local function unsay(a)
 if a.caption then a.caption:Destroy();a.caption=nil end
 a.speaking=nil
end
local function release(a)
 unsay(a)
 local p=a.person
 for _,j in pairs(a.joints) do if j.motor.Parent then j.motor.C0=j.origin end end
 if a.hum and a.hum.Parent then a.hum.Sit=false;a.hum.AutoRotate=a.auto;a.hum.WalkSpeed=a.speed end
 if a.body.Parent then a.body:SetAttribute("CouncilDuty",nil) end
 if a.root.Parent then
  a.root.Anchored=a.wasAnchored
  if not p.soul then a.root.AssemblyLinearVelocity=v(0,0,0);a.root.AssemblyAngularVelocity=v(0,0,0) end
 end
 if p.task==a.task then p.task=nil end
 p.councilDuty=nil;p.councilSeated=nil;p.navPrevious=nil;p.authorityRoot=nil
 if p.soul then p.previous=a.root.Position end
 if a.q.summit then park(a.q,false) end
end
local function bind(q,p)
 local body=p.model
 local root=body.PrimaryPart
 local a={q=q,home=q.home,person=p,identity=q.identity,name=name(p),body=body,root=root,
  wasAnchored=root.Anchored,joints={},task={type="council"},village=t.key(run.j.site),componentId=90000+run.j.site,incarnation="assembly"..run.j.site}
 run.people[#run.people+1]=a
 if t.beasts then t.beasts:release(p) end
 p.motion=nil
 if not p.soul and t.take then t.take(p) end
 p.councilDuty=true;p.task=a.task;a.bodyEpoch=p.bodyEpoch;a.controlEpoch=p.controlEpoch
 body:SetAttribute("CouncilDuty",true);body:SetAttribute("NPCAction",nil)
 a.hum=body:FindFirstChildOfClass("Humanoid")
 if a.hum then
  local hum=a.hum
  a.auto=hum.AutoRotate;a.speed=hum.WalkSpeed
  hum.AutoRotate=false;hum.WalkSpeed=0;hum.Sit=false
 end
 local torso=body:FindFirstChild("Torso")
 if torso then
  for _,child in ipairs(torso:GetChildren()) do
   if child:IsA("Motor6D") and child.C0 and (child.Name:find("Hip") or child.Name:find("Shoulder")) then a.joints[child.Name]={motor=child,origin=child.C0} end
  end
 end
 root.Anchored=true
 if not q.x then setFoot(q,root.Position-up*height(a)) end
 if q.summit and q.route and q.index>=q.hitchAt-1 and not q.mounted then park(q,true) end
 pose(a,0)
 if q.phase=="planning" then
  local r=run
  Roads.approach(t,a,function(points)if run==r then a.path=points end end)
 end
 return a
end
local function reset(reason,tick)
 if not run then return end
 local i=run.j.site
 local h=t.halls[i]
 for _,a in ipairs(run.people) do
  local ok,err=pcall(release,a)
  if not ok then warn("Council release failed",err) end
 end
 h.live=nil
 workspace:SetAttribute("HKCouncilFocus",nil);workspace:SetAttribute("HKCouncilStage",nil)
 workspace:SetAttribute("HKCouncilName",nil);workspace:SetAttribute("HKCouncilSpeech",nil)
 if h.pen then h.pen.CFrame=h.rest end
 if reason then t.state.works[i].result=reason;t.latest=reason end
 t.state.round=i%5+1;t.state.next=tick+140
 t.state.journey=nil;t.D.councilCall=nil;run=nil;A.run=nil
end
local function recall(reason,s,brain)
 if not run or run.j.phase=="home" then return end
 if s then s.meeting=nil;s.meetingRetry=os.clock()+10 end
 if brain then brain.meetingActive=false;brain.meetingWantedUntil=nil end
 local j=run.j
 run.quote=nil;j.phase="home";j.result=reason;t.state.works[j.site].result=reason
 local minutes=t.state.works[j.site].minutes
 if minutes and not j.raising then minutes.status=reason;minutes.ended=true end
 local h=t.halls[j.site];h.live="Returning home"
 if h.pen then h.pen.CFrame=h.rest end
 t.latest=reason
 for _,a in ipairs(run.people) do
  unsay(a)
  local q=a.q
  if q.phase=="clear" or not q.route or not live(a) or (a.root.Position-foot(q)-up*height(a)).Magnitude>2 then q.phase="clear"
  else
   if q.phase=="out" then q.index=math.max(1,q.index-1)
   elseif q.phase=="seated" then q.index=#q.route-1
   else
    q.index=#q.route-1
    q.detour=q.phase=="writing" or q.pass==3
    q.pass=nil
   end
   q.phase="back"
  end
 end
end
local function start(j,restoring)
 run={j=j,people={},clock=0};A.run=run;t.state.journey=j
 if restoring and (j.phase=="writing" or j.phase=="talk") then
  local last=t.state.works[j.site].minutes
  if last then
   local old={}
   for _,r in ipairs(last.speakers) do if r.reply then old[#old+1]=r.reply end end
   if #old>0 then last.interrupted=old end
   last.status="Restored • reopening the floor with a fresh session"
   for _,r in ipairs(last.speakers) do r.reply=nil;r.prior=nil end
  end
  j.phase="road";j.fresh=true
  local q=j.members[1]
  if q.phase=="writing" or q.phase=="desk" then
   q.detour=q.phase=="writing" or q.pass==3;q.pass=nil;q.phase="out";q.index=#q.route-1
  end
 end
 for _,q in ipairs(j.members) do
  local found
  for _,p in ipairs(t.R.census(q.home)) do
   if p.identityKey==q.identity and p.alive and p.model and p.model.PrimaryPart and not (p.soul and p.soul.trip) then found=p;break end
  end
  if found then bind(q,found) else run.failure="The roll changed. No report." end
 end
 if #run.people==0 then reset("No eligible delegates",j.started);return end
 t.halls[j.site].live=restoring and "Resuming journey" or "The summons goes out"
end
function A.init(town)
 t=town;run=nil;A.run=nil;t.couriers={};t.courierAt={};t.courierGoal={};t.courierStride={}
 Roads.init(t)
 t.state.stableRoads=t.state.stableRoads or {}
 for i=1,4 do
  local p=t.routes[i][1]
  t.couriers[i]=t.steed(p,1+(i-1)%3,i);t.couriers[i].Name=t.title(i).." courier"
  local track=t.state.stableRoads[i]
  if track and track.x and track.y and track.z then
   placeHorse(i,v(track.x,track.y,track.z),v(track.dx or 0,0,track.dz or -1),0)
   if track.goal then t.courierGoal[i]={target=track.goal>1 and #t.routes[i] or 1} end
  else placeHorse(i,p,t.routes[i][2]-p,0) end
  if t.state.works[i].road or t.state.works[5].labor>=24 then t.roadModels[i].Parent=t.root end
  local b=cf(p+v(3,0,0))
  for _,z in ipairs({-3,3}) do t.part(t.roadModels[i],"Rail post",b*cf(0,1.35,z),v(.5,2.7,.5),t.wood) end
  t.part(t.roadModels[i],"Saddle rail",b*cf(0,2.46,0),v(.65,.55,6.5),t.wood)
 end
 if t.state.journey then start(t.state.journey,true) end
end
local function stride(a,dt,h)
 local q=a.q
 if q.phase=="clear" or q.phase=="planning" then return end
 if not live(a) or (a.root.Position-foot(q)-up*height(a)).Magnitude>1.25 then
  run.failure="A delegate left the route. Proceedings suspended.";q.phase="clear";return
 end
 if q.phase=="seated" or q.phase=="writing" or q.phase=="arrived" then
  -- Anchored R6 rigs have no Seat weld. Roblox may clear Sit between frames.
  if a.speaking or q.phase=="writing" or (q.phase=="seated" and a.hum and not a.hum.Sit) then pose(a,0) end
  return
 end
 local desk=q.phase=="desk";local back=q.phase=="back"
 local nextPoint=q.route[q.index]
 local goal=Roads.at(nextPoint)
 if desk then
  goal=q.pass==1 and Roads.at(q.route[#q.route-1]) or q.pass==2 and h.turn or h.desk
 elseif q.detour then goal=h.turn end
 local delta=goal-foot(q);local dist=delta.Magnitude
 local d=back and -1 or 1
 local mounted=q.summit and (back and q.index>=q.mountAt and q.index<q.hitchAt or not back and q.index>q.mountAt and q.index<=q.hitchAt)
 if (q.mounted==true)~=(mounted==true) then
  -- The horse comes to the stirrup before anyone climbs up.
  if mounted and (t.courierAt[q.home]-foot(q)).Magnitude>.31 then
   t.courierGoal[q.home]=nil;t.state.stableRoads[q.home].goal=nil;towards(q.home,foot(q),dt);pose(a,0);return
  end
  -- Step up into the stirrup at rest. Do not move forward until settled.
  local current=height(a)
  local target=mounted and 4.5 or a.person.soul and 2.13 or 3
  q.saddleY=current+math.clamp(target-current,-dt*4.4,dt*4.4)
  if math.abs(q.saddleY-target)<.01 then
   if not mounted then park(q,not back) end
   q.mounted=mounted;q.saddleY=nil
  end
  pose(a,0)
  return
 end
 q.saddleY=nil
 local step=math.min(dist,dt*(mounted and 23 or (desk or nextPoint.leg=="aisle") and 6.5 or 10.6))
 if dist>.001 then
  local dir=delta.Unit;setFoot(q,foot(q)+dir*step)
  if math.abs(dir.X)+math.abs(dir.Z)>.01 then q.dx=dir.X;q.dz=dir.Z end
  q.distance=q.distance+step
  if mounted then q.ridden=q.ridden+step end
 end
 if step>=dist-.001 then
  setFoot(q,goal)
  if q.detour then q.detour=nil
  elseif desk then
   if (q.pass or 3)<3 then q.pass=q.pass+1 else q.phase="writing";q.pass=nil end
  elseif back and q.index==1 then q.phase="arrived"
  elseif not back and q.index==#q.route then q.phase="seated"
  else q.index=q.index+d end
 end
 pose(a,(q.phase=="out" or q.phase=="back" or q.phase=="desk") and math.sin(q.distance*(mounted and .7 or 1.2)) or 0)
end
function A.move(dt)
 couriers(math.min(.1,dt))
 if not run then return end
 local j=run.j;local h=t.halls[j.site]
 dt=math.min(.1,dt);run.clock=run.clock+dt
 local seated,returned=0,0
 for _,a in ipairs(run.people) do
  if a.q.phase=="planning" then
   if a.path==false or run.clock>20 then run.failure="No safe approach for "..a.name..". A new route will be sought."
   elseif a.path then Roads.finish(t,a,a.path);a.path=nil end
  end
  local moved,why=pcall(stride,a,dt,h)
  if not moved then
   run.failure="Travel stopped for "..a.name.."   /   "..tostring(why);a.q.phase="clear";warn(run.failure)
  end
  if a.q.phase=="seated" then seated=seated+1 end
  if a.q.phase=="arrived" or a.q.phase=="clear" then returned=returned+1 end
  if a.untilTime and run.clock>a.untilTime then unsay(a) end
 end
 if j.phase=="road" then
  h.live=seated.." / "..#run.people..(j.raising and " crews on site" or " seated")
  if seated==#run.people then j.phase="table";h.live=j.raising and "The crews are ready" or "Quorum • opening the floor" end
 elseif j.phase=="home" and returned==#run.people then run.finished=true end
 -- Camera interest is independent of streaming the actor's model. It never moves the traveller.
 if run.clock>=(run.nextFocus or 0) then
  run.nextFocus=run.clock+.1
  local current=A.focus()
  if current then
   local atTable=j.phase=="talk" or j.phase=="table"
   local chair=run.people[1]
   local focus=atTable and h.pos+up*3.7 or current.root.Position
   workspace:SetAttribute("HKCouncilFocus",focus)
   workspace:SetAttribute("HKCouncilStage",atTable and "table" or j.phase)
   workspace:SetAttribute("HKCouncilName",j.phase=="writing" and chair.name or current.name)
   workspace:SetAttribute("HKCouncilSpeech",run.quote or h.live)
  end
 end
end
local function invite(i,tick)
 local members={}
 local work=t.state.works[i]
 local building=i==5 and work.commission and work.labor<24
 if t.halls[i].ruined or not building and t.halls[i].stage<4 then return false end
 for n=1,4 do
  if n==i or i==5 then
   if building and t.halls[n].ruined then return false end
   local rows=t.delegation(n)
   if #rows<(i==5 and 1 or 2) then return false end
   for k=1,math.min(#rows,i==5 and 1 or 8) do
    local p=rows[k].p
    members[#members+1]={identity=p.identityKey,home=n,slot=#members+1,raising=building or nil,summit=i==5,phase="planning"}
   end
  end
 end
 -- The four local chairs take turns holding the common seal.
 if i==5 then
  local first=1+((t.state.works[i].letters or 0)%4)
  members[1],members[first]=members[first],members[1]
  for n,q in ipairs(members) do q.slot=1+2*(n-1) end
 end
 t.D.councilCall=nil;t.state.call=nil
 if building then
  work.crates=work.crates or {}
  for n=1,4 do
   if not work.crates[n] then
    local k=({"wood","wood","stone","salt"})[n];local pool=n==4 and t.D.state or t.R.towns[n].pool
    local provider
    for _,r in ipairs(t.delegation(n)) do
     if r.p.identityKey==(function()for _,q in ipairs(members) do if q.home==n then return q.identity end end end)() then provider=r.p end
    end
    local inv=provider and provider.inventory or {}
    if (pool[k] or 0)>=1 then pool[k]-=1
    elseif (inv[k] or 0)>=1 then inv[k]-=1
    else t.latest=t.title(n).." still needs "..k.." for the High Council.";return false end
    work.crates[n]=k
   end
  end
  for n=1,4 do t.roadModels[n].Parent=t.root;t.state.works[n].road=true end
  t.latest="The four crews are taking building supplies to the High Council site."
  start({site=5,started=tick,phase="road",members=members,raising=true},false)
  return true
 end
 local minutes={started=tick,status="Delegates travelling",speakers={}}
 for _,q in ipairs(members) do
  for _,p in ipairs(t.R.census(q.home)) do
   if p.identityKey==q.identity then table.insert(minutes.speakers,{name=name(p),identity=q.identity,seat=q.slot,home=q.home}) end
  end
 end
 t.state.works[i].minutes=minutes
 t.latest=t.title(i).."   /   "..#members.." delegates are gathering. Choose Follow council to travel with them."
 start({site=i,started=tick,phase="road",members=members},false)
 return true
end
function A.request(i,tick)
 if t.halls[i].ruined then return "Builders must restore this hall first." end
 if t.halls[i].stage<4 then return "The carpenters are still at work." end
 if t.state.works[i].trials and #t.state.works[i].trials>0 then return "A decision is still being carried out. See Minutes for progress." end
 if run and run.j.site==i then return "This assembly is already under way." end
 local state=t.state
 if state.call then return "Already called   /   "..t.title(state.call.site) end
 state.call={site=i};state.next=tick
 return (run and "Next after the travellers return   /   " or "Summons sent   /   ")..t.title(i),true
end
local function say(a,text)
 local g=Instance.new("BillboardGui");g.Name="The floor";g.Size=UDim2.fromOffset(386,142)
 g.StudsOffsetWorldSpace=v(0,5.1,0);g.MaxDistance=64;g.AlwaysOnTop=true
 local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,1);l.BackgroundColor3=Color3.fromRGB(24,34,38)
 l.BackgroundTransparency=.08;l.TextColor3=Color3.fromRGB(248,225,181)
 l.Font=Enum.Font.Garamond;l.TextSize=18;l.TextWrapped=true;l.Text=text;l.Parent=g
 local u=Instance.new("UICorner");u.CornerRadius=UDim.new(0,9);u.Parent=l
 g.Parent=a.root;a.caption=g;a.speaking=true;a.untilTime=run.clock+13
end
local function place(a,h,writing)
 local q=a.q
 if not live(a) or not a.root.Anchored or h.stage~=4 or not h.board or not h.board.Parent or not h.board:IsDescendantOf(workspace) then return false end
 if writing then
  return q.phase=="writing" and (a.root.Position-h.desk-up*height(a)).Magnitude<.5 and (a.root.Position-h.board.Position).Magnitude<4.25
 end
 -- Check the actor, both measured distances and the live bench, independent of the transient animation flag.
 if q.phase=="seated" and a.hum and not a.hum.Sit then a.hum.Sit=true end
 return q.phase=="seated" and h.chairs[q.slot].Parent and
  (a.root.Position-h.seats[q.slot]-up*3.15).Magnitude<.5 and (a.root.Position-h.chairs[q.slot].Position).Magnitude<1.9
end
local function step(b,s,tick,brain,weather)
 local state=t.state
 if not run then
  local call=state.call
  if not call and tick<state.next then return false end
  local i=call and call.site or state.round
  local high=state.works[5]
  if not call and high.commission and high.labor<24 and tick>=(high.retry or 0) then
   high.retry=tick+105;i=5
  end
  local h=t.halls[i]
  if not b.enabled() or (not brain.resident and not brain.enabled()) then
   if call then h.live="Waiting for council access" end
   return false
  end
  if h.ruined then
   h.live="Hall closed for repairs";state.call=nil;t.D.councilCall=nil;state.next=tick+30;state.round=i%5+1
   return false
  end
  local existing=state.works[i]
  if not call and i<5 and t.mind and t.mind.ready and not h.ruined then
   local speaker=t.R.census(i)[1]
   if not speaker or not t.mind.ready(t.steward.brief(speaker,tick,true),i) then
    state.round=i%5+1;state.next=tick+55;t.D.councilCall=nil
    return false
   end
  end
  if existing.trials and #existing.trials>0 then
   h.live="Work is under way. See Village life for the latest word."
   if call then t.latest=h.live;state.call=nil end
   t.D.councilCall=nil;state.round=i%5+1;state.next=tick+40
   return false
  end
  if not invite(i,tick) then
   if h.stage==4 and (i==4 or i==5) then
    if not call then call={site=i};state.call=call end
    t.D.councilCall=true
   end
   if call then
    call.wait=call.wait or tick
    h.live="Waiting for available adults"
    if tick-call.wait<1600 then return false end
    h.live=nil;t.latest="Summons expired. A full delegation could not assemble."
   end
   state.call=nil;t.D.councilCall=nil;state.next=tick+30;state.round=i%5+1
  end
  return false
 end
 local j=run.j;local i=j.site;local h=t.halls[i];local work=state.works[i]
 if j.phase=="home" then
  if run.finished then reset(nil,tick) end
  return false
 end
 for _,a in ipairs(run.people) do
  local p=a.person
  if not live(a) or b.village(p)~=t.key(a.home) then run.failure="The roll changed. No report."
  elseif p.needs.hunger<.075 or p.needs.energy<.055 or p.needs.warmth<.075 then run.failure=a.name.." needs care. The council has adjourned." end
 end
 if run.clock>2000 or tick-j.started>12000 then run.failure="The summons expired before a report arrived." end
 if run.failure then recall(run.failure,s,brain);return false end
 if j.raising then
  if j.phase=="table" then
   if #run.people~=4 then recall("The builders have to regroup.",s,brain);return false end
   for _,a in ipairs(run.people) do
    if not live(a) or (a.root.Position-h.pos).Magnitude>18 or not work.crates[a.q.home] then recall("The crews have to regroup.",s,brain);return false end
   end
   if tick>=(work.lift or 0) then
    work.lift=tick+9;work.labor=math.min(24,work.labor+6)
    local a=run.people[work.labor/6]
    work.builder=a.identity;h.live="Building the shared hall   ·   "..(work.labor/6).." / 4"
    t.life.note(5,a.name.." led a lift at the shared hall with "..work.crates[a.q.home].." from "..t.title(a.q.home)..".")
    if work.labor==24 then
     work.crates=nil;work.commission=nil
     recall("The High Council hall is ready. The builders are returning home.",s,brain)
    end
   end
  end
  return false
 end
 if not b.enabled() or (not brain.resident and not brain.enabled()) then
  run.linkWait=run.linkWait or run.clock
  if run.clock-run.linkWait>60 then recall("The Qwen link closed.",s,brain) end
  return true
 end
 run.linkWait=nil
 if j.phase=="road" then return false end
 if j.phase=="writing" and run.people[1].q.phase=="desk" then return true end
 local function valid(a)
  return b.village(a.person)==t.key(a.home) and place(a,h,j.phase=="writing" and a==run.people[1])
 end
 for _,a in ipairs(run.people) do
  if not valid(a) then recall("Attendance changed. The letter was withheld.",s,brain);return false end
 end
 local minutes=work.minutes or {started=j.started,speakers={}}
 work.minutes=minutes
 if j.phase=="table" then
  minutes.status=s.pending and "Finishing an earlier letter" or "Everyone seated • opening the floor"
  if not run.atTable then run.atTable=run.clock end
  if run.clock-run.atTable<2 then return true end
 end
 local function emit(k,m,data)
  if k~="report" then WorldMemory.recordMeeting(k,m,data,tick) end
  if k=="local" then
   minutes.switch=data;minutes.status="Resident discussion"
  elseif k=="retry" then
   minutes.status=m.people[m.index].name.." • retry "..m.retries.."/3 • "..data
   h.live="Qwen retry "..m.retries.." / 3";t.latest=minutes.status;run.quote=minutes.status
  elseif k=="start" then
   minutes.summary=nil;minutes.letter=nil;minutes.posted=nil;minutes.priority=nil;minutes.project=nil;minutes.ballot=nil
   m.challenge=work.challenge;minutes.switch=m.why;minutes.id=m.id;minutes.ended=nil;minutes.speakers={};minutes.status="Session opened"
   for _,a in ipairs(m.people) do table.insert(minutes.speakers,{name=a.name,identity=a.identity,seat=a.q.slot,home=a.home}) end
   j.phase="talk";h.live=m.people[1].name.." chairs"
   t.latest=t.title(i).."   /   The floor belongs to "..m.people[1].name
  elseif k=="turn" then
   local speaker=minutes.speakers[m.index]
   speaker.reply=table.clone(data);speaker.prior=m.index-1
   for _,a in ipairs(run.people) do unsay(a) end
   local u=utf8.offset(data.text,221)
   local nick=data.name:match("^HeelKawnian%d+%s+(.+)$") or data.name:match("^Wanderer%d+%s+(.+)$") or data.name
   local excerpt=u and string.sub(data.text,1,u-1) or data.text
   if u then excerpt=excerpt:match("^(.*[%.!?])%s") or (excerpt:gsub("%s+%S*$","").."…") end
   t.latest=nick.."    "..excerpt
   run.quote=nick.."    "..data.text;say(m.people[m.index],t.latest)
   h.live="Spoke "..#m.turns.." / "..#m.people.."   •   "..data.name
  elseif k=="write" then
   minutes.status="Chair walking to the writing desk"
   for _,a in ipairs(run.people) do unsay(a) end
   run.quote=nil;j.phase="writing";run.people[1].q.phase="desk";run.people[1].q.pass=1;h.live="At the board   •   "..run.people[1].name
   return true
  elseif k=="report" then
   local row=s.rows[#s.rows]
   row.attendance={posted=tick,roll={}}
   for _,a in ipairs(run.people) do
    local q=a.q
    table.insert(row.attendance.roll,{id=a.identity,name=a.name,home=t.title(q.home),seat=q.slot,studs=math.floor(q.distance+.5),ride=math.floor(q.ridden+.5)})
   end
   work.letters=(work.letters or 0)+1;work.lastLetter=tick;work.chair=run.people[1].name
   minutes.posted=tick;minutes.letter=row.traceId;minutes.priority=row.priority
   local planner=brain.resident or t.mind
   local x=planner and planner.plan and planner.plan(m,row.priority)
   local expires=tick+(planner and planner.duration(x) or 900)
   for _,a in ipairs(run.people) do
    if a.person.sparkEvent then
     pcall(a.person.sparkEvent,a.person,tick,"councilDecision",{meeting=m.id,priority=row.priority,traceId=row.traceId,untilTick=expires})
    end
   end
   row.project=x;minutes.project=x
   minutes.summary={body=row.text,author=row.author,source=row.origin or "Qwen"}
   if planner and planner.councilNote and x then
    for _,a in ipairs(run.people) do planner.councilNote(a.person,tick,row.priority,x.work) end
   end
   if planner and planner.choice then
    local topic,roll=planner.choice(m)
    local decision={priority=topic,votes=roll[topic],total=#m.turns,source=row.origin or "Qwen",by=work.chair}
    row.ballot=decision;minutes.ballot=table.clone(decision)
   end
   local function decision()
    return {kind=row.priority,source=i,at=tick,expires=expires,partner=x and x.partner,sponsor=x and x.sponsor,completed=0,motion=x and x.work or row.text,action=x and x.action,home=x and x.home,forResident=x and x.forResident,trace=row.traceId}
   end
   work.directive=decision()
   if i==5 then
    for home=1,4 do
     if not x or x.home==home then t.state.works[home].compact=decision() end
    end
   end
   if planner then planner.open(t,i,row,m,tick) end
   if x and t.life then t.life.signed(i,x,row,tick) end
   t.seal(i)
   WorldMemory.recordMeeting(k,m,data,tick,row)
  elseif k=="end" then
   recall(data=="report received" and work.chair.." posted a letter for Richard   /   "..t.title(i) or data,s,brain)
  end
 end
 local result=b.meetingStep(s,run.people,tick,brain,weather,valid,emit)
 local m=s.meeting
 if m and m.waiting then
  local stage=m.phase=="report" and "Writing" or ("Turn "..m.index.."/"..#m.people)
  minutes.status=stage.." • "..m.people[m.index].name..(m.embedded and " • Resident " or " • Qwen ")..math.floor(os.clock()-(m.sent or os.clock())).."s"
  h.live=stage..(m.embedded and " • Resident " or " • Qwen ")..math.floor(os.clock()-(m.sent or os.clock())).."s"
 end
 return result
end
function A.meeting(b,s,tick,brain,weather)
 local ok,value=pcall(step,b,s,tick,brain,weather)
 if ok then return value end
 s.meeting=nil;brain.meetingActive=false;brain.meetingWantedUntil=nil
 warn("Council exception",value)
 if run then reset("Council halted   /   "..tostring(value),tick) end
 return false
end
function A.focus()
 if run then
  if run.j.phase=="writing" then return run.people[1] end
  for _,a in ipairs(run.people) do
   if live(a) and a.speaking then return a end
  end
  for _,a in ipairs(run.people) do if live(a) then return a end end
 end
end
return A
