-- Paired packhorses. The local stores relinquish custody before travel.
-- A promise at the other end remains a quote until the team actually arrives.
local C={}
local v,cf,ang=Vector3.new,CFrame.new,CFrame.Angles
local exports={"food","wood","stone","salt"}
local labels={wood="timber",stone="quarried stone",food="provisions",salt="rock salt"}
local names={"Alder","Cinder","Heron","Flint"}
local t,l,routes,teams,ledger
local function stock(i,k)
 if i==4 then return t.D.state end
 if k=="salt" then return ledger[i] end
 return t.R.towns[i].pool
end
function C.count(i,k)return stock(i,k)[k] or 0 end
function C.good(i)return labels[exports[i]] end
function C.item(i)return exports[i] end
local function keep(i,k)
 if k=="food" then return math.max(3,#t.R.census(i)+1) end
 return k=="salt" and 2 or 4
end
local function need(i,k)
 if i==4 and k~="food" then return 0 end
 local h=t.state.works[i]
 local goal=k=="food" and keep(i,k)*2 or k=="salt" and 3 or ((h.well and h.well.stage<3 or h.mill and h.mill.stage<3) and 12 or 8)
 return math.max(0,goal-C.count(i,k))
end
local function accord(i,j)
 for _,e in ipairs(t.R.state.edges) do
  if (e.a==i and e.b==j) or (e.a==j and e.b==i) then return e end
 end
end
local function deal(i,j)
 if i==j then return end
 if not (t.state.works[i].road and t.state.works[j].road) and t.state.works[5].labor<24 then return end
 local edge=accord(i,j)
 if edge and (edge.status=="Hostile" or edge.status=="Guarded") then return end
 local a,b=exports[i],exports[j]
 if i==4 and b~="food" or j==4 and a~="food" then return end
 local left,right=need(i,b),need(j,a)
 if left==0 and right==0 then return end
 -- A well supplied partner can still accept payment into a modest reserve.
 local headroomI=math.max(left,(b=="salt" and 5 or b=="food" and 24 or 18)-C.count(i,b))
 local headroomJ=math.max(right,(a=="salt" and 5 or a=="food" and 24 or 18)-C.count(j,a))
 local n=math.min(3,headroomI,headroomJ,math.max(left,right),C.count(i,a)-keep(i,a),C.count(j,b)-keep(j,b))
 if n>=1 then return math.floor(n) end
end
function C.quote(i,tick,partner)
 local r=ledger[i]
 if r.to or tick<(r.after or 0) then return end
 local best,score
 for j=1,4 do
  local n=deal(i,j)
  if n and (not partner or j==partner) and ledger[j].to~=i then
   local points=n+need(i,exports[j])*.25+need(j,exports[i])*.25
   if not best or points>score then best,score=j,points end
  end
 end
 if best then return best,deal(i,best) end
end
local function hitch(i)
 local at=t.routes[i][1]
 local vector=t.routes[i][2]-at
 local shift=v(-vector.Z,0,vector.X)
 if shift.Magnitude<.01 then return at end
 local q=at-shift.Unit*6
 local g=t.R.ground(q.X,q.Z)
 return g and math.abs(g.Y-at.Y)<1.3 and g or at-vector.Unit*5
end
local function route(i,j)
 local key=i*10+j
 if routes[key] then return routes[key] end
 local line={}
 local function add(q)
  if #line==0 or (q-line[#line]).Magnitude>.05 then line[#line+1]=q end
 end
 add(teams[i].hitch)
 for _,p in ipairs(t.routes[i]) do add(p) end
 -- Follow the outside of the common hall instead of crossing its table.
 local center=t.centers[5]
 local left,right=line[#line]-center,t.routes[j][#t.routes[j]]-center
 local a,b=math.atan2(left.Z,left.X),math.atan2(right.Z,right.X)
 local turns=(b-a+math.pi)%(2*math.pi)-math.pi
 for k=0,12 do
  local angle=a+turns*k/12
  local x,z=center.X+31*math.cos(angle),center.Z+31*math.sin(angle)
  add(t.R.ground(x,z) or v(x,center.Y,z))
 end
 for n=#t.routes[j],1,-1 do add(t.routes[j][n]) end
 routes[key]=line;return line
end
local function point(line,k,f)
 return line[k]:Lerp(line[k+1],f)
end
local function show(i,r)
 local team=teams[i];local front=team.hitch;local direction=t.routes[i][2]-t.routes[i][1]
 if r.to then
  local line=route(i,r.to)
  front=point(line,r.segment,r.fraction)
  direction=(line[r.segment+1]-line[r.segment])*(r.back and -1 or 1)
 end
 direction=v(direction.X,0,direction.Z)
 if direction.Magnitude<.01 then direction=v(1,0,0) end
 local u=direction.Unit
 if team.forward then
  local blend=team.forward:Lerp(u,.27)
  if team.forward:Dot(u)<-.96 then blend=v(-team.forward.Z,0,team.forward.X) end
  if blend.Magnitude>.01 then u=blend.Unit end
 end
 team.forward=u;team.pos=front
 local base=CFrame.lookAt(front,front+u)
 local moving=r.to and not r.unload
 for n,m in ipairs(team.models) do
  local b=base*cf((n==1 and -1 or 1)*1.38,0,0)
  m:PivotTo(b*cf(0,2.45,0))
  local wave=moving and math.sin((team.gait or 0)+n*2.5) or 0
  for _,piece in ipairs(team.parts[n]) do
   if piece.Name=="Leg" or piece.Name=="Hoof" then
    local x,z=piece:GetAttribute("Flank"),piece:GetAttribute("Stride")
    piece.CFrame=b*cf(x,1.92,z)*ang(wave*(x*z<0 and -.48 or .48),0,0)*cf(0,piece.Name=="Leg" and -.93 or -1.73,0)
   elseif piece.Name=="Freight" then
    piece.Transparency=r.to and (r.load or 0)>0 and 0 or 1
    piece.Color=t.colors[r.back and r.to or i]
   end
  end
  if m:GetAttribute("OnRoad")~=(moving and true or false) then m:SetAttribute("OnRoad",moving and true or false) end
 end
end
function C.init(town,life)
 t,l,teams,routes=town,life,{},{}
 t.state.packs=t.state.packs or {};ledger=t.state.packs
 for i=1,4 do
  ledger[i]=ledger[i] or {salt=0,returns=0}
  local g=t.routes[i][1]
  local team={models={},parts={},hitch=hitch(i)};teams[i]=team
  for k=1,2 do
   local m=t.steed(g,1+(k+i)%3,i);team.models[k]=m;m.Name=names[i].." packhorse "..k
   m:SetAttribute("Packhorse",true)
   for _,side in ipairs({-1,1}) do
    t.part(m,"Saddlebag",cf(g+v(side*1.02,2.45,.84)),v(.63,1.32,1.54),t.wood)
    t.part(m,"Freight",cf(g+v(side*.85,3.36,.9)),v(.82,.69,1.54),t.colors[i],Enum.Material.Fabric)
   end
   team.parts[k]=m:GetChildren()
  end
  show(i,ledger[i])
 end
end
-- Common currency for both surface caravans and Varkesh traders.
function C.saltBuyer(i)
 if not ledger or not ledger[i] or i==4 then return false end
 local r=stock(i,"food")
 return r.food>keep(i,"food") and C.count(i,"salt")<5
end
function C.barter(i,who,tick)
 if not C.saltBuyer(i) then return false end
 local r=stock(i,"food");local shelf=ledger[i]
 r.food=r.food-1;shelf.salt=(shelf.salt or 0)+1
 l.note(i,who.." left a block of salt for the cooks and took a ration for the Hall.")
 return true
end
function C.start(i,j,who,tick,actor,trace)
 local r=ledger[i]
 if not j or r.to or (r.after or 0)>tick or ledger[j].to==i then return false end
 local n=deal(i,j);if not n then return false end
 local k=exports[i];local pool=stock(i,k)
 pool[k]=pool[k]-n
 r.load=n;r.to=j;r.fraction=0;r.segment=1;r.back=false;r.left=tick;r.sender=actor or who;r.senderName=who;r.trace=trace;r.unload=nil;r.exchanged=nil
 l.note(i,who.." sent "..names[i].." out with "..n.." "..labels[k].." for "..t.title(j).." in return for "..labels[exports[j]]..".")
 return true
end
local function stop(i,r,tick)
 local j=r.to
 if r.back then
  local k=r.exchanged and exports[j] or exports[i];local store=stock(i,k)
  store[k]=(store[k] or 0)+r.load
  local delivered=r.exchanged and r.load>0
  r.returns=r.returns+(delivered and 1 or 0)
  r.last=delivered and (names[i].." brought "..r.load.." "..labels[k].." back from "..t.title(j)..".") or (names[i].." returned without an exchange. The other store could no longer spare the goods.")
  l.note(i,r.last)
  if delivered then
   local h=t.state.works[i]
   h.lastExchange={tick=tick,actor=r.sender,worker=r.senderName or r.sender,partner=j,units=r.load,goods=labels[exports[i]],paid=labels[k],departed=r.left,trace=r.trace}
   h.returnedGoods=(h.returnedGoods or 0)+r.load
  end
  r.to=nil;r.unload=nil;r.load=0;r.after=tick+240;r.back=nil;r.exchanged=nil
  if delivered then
   local edge=accord(i,j)
   if edge then edge.trust=math.min(5,edge.trust+1) end
   l.guild.returned(i,r.sender,tick)
   l.kin.publish(i,j);l.kin.publish(j,i)
   t.state.works[i].tradeAccord=false
   if r.trace then t.steward.advance(i,"packTrade",tick,r.sender,j,r.trace) end
  end
 else
  local a,b=exports[i],exports[j];local n=r.load
  local store,payment=stock(j,a),stock(j,b)
  local edge=accord(i,j)
  if not (edge and edge.status=="Hostile") and n>0 and C.count(j,b)>=n+keep(j,b) and C.count(j,a)+n<=240 then
   payment[b]=payment[b]-n;store[a]=(store[a] or 0)+n;r.exchanged=true
   l.note(j,names[i].." delivered "..n.." "..labels[a]..". The keepers paid in "..labels[b]..".")
  end
  r.back=true;r.unload=nil
 end
end
function C.move(dt)
 for i,r in ipairs(ledger) do
  if r.to and not r.unload then
   local team=teams[i];local line=route(i,r.to)
   local sheltered=t.state.works[i].depot and (team.pos-team.hitch).Magnitude<70
   local budget=math.min(.14,dt)*(team.wary and not sheltered and 10 or team.storm and not sheltered and 17 or 23)
   team.gait=(team.gait or 0)+budget*.58
   while budget>0 and not r.unload do
    local k=r.segment;local length=(line[k+1]-line[k]).Magnitude
    local step=math.min(budget,(r.back and r.fraction or (1-r.fraction))*length)
    budget=budget-step
    r.fraction=math.clamp(r.fraction+(r.back and -step or step)/length,0,1)
    if r.back and r.fraction<=.00001 then
     if k==1 then r.fraction=0;r.unload=true else r.segment=k-1;r.fraction=1 end
    elseif not r.back and r.fraction>=.99999 then
     if k==#line-1 then r.fraction=1;r.unload=true else r.segment=k+1;r.fraction=0 end
    else break end
   end
   show(i,r)
  end
 end
end
function C.step(tick,weather)
 for i,r in ipairs(ledger) do
  local team=teams[i]
  if r.unload then stop(i,r,tick);show(i,r)
  elseif r.to then
   team.storm=weather=="storm"
   team.wary=t.threat and t.threat(team.pos,26)~=nil and not l.guard(team.pos)
   if team.wary and (r.warn or 0)<tick then r.warn=tick+180;l.note(i,"Wolves slowed "..names[i].." on the road to "..t.title(r.back and i or r.to)..".") end
  elseif i==4 and t.steward.job(4,tick,"packTrade") then
   local job=t.steward.job(4,tick,"packTrade")
   local j=C.quote(i,tick,job.partner)
   if j and tick>job.at then
    for _,p in ipairs(t.D.people) do
     local a=p.soul
     if p.alive and a and a.adult and not p.councilDuty and not a.dig and (not a.trip or a.trip.kind=="keepWatch") then
      if C.start(4,j,p.name,tick,p.identityKey,job.trace) then
       job.worker=p.identityKey;job.workerName=p.name;break
      end
     end
    end
   end
  end
 end
end
function C.status(i)
 local r=ledger[i]
 if not r.to and not t.state.works[i].road and t.state.works[5].labor<24 then return "The pack team is waiting for the bridleways to open." end
 if r.to then
  return names[i].." is carrying "..r.load.." "..labels[exports[r.back and r.exchanged and r.to or i]].." to "..t.title(r.back and i or r.to).."."
 end
 return r.last or "Packhorses at the roadhead."
end
function C.outpost(i)
 local h=t.state.works[i];local loc=h.depot
 if not loc then return end
 local a=cf(loc.x,loc.y,loc.z);local m=t.makeModel(t.root,t.title(i).." road station")
 local function timber(name,x,y,z,w,height,d,color)
  return t.part(m,name,a*cf(x,y,z),v(w,height,d),color or t.wood)
 end
 timber("Foundation",0,.12,0,9,.24,7,t.slate)
 for x=-4,4,8 do for z=-3,3,6 do timber("Post",x,3.5,z,.56,7,.56) end end
 for x=-1,1,2 do
  timber("Awning",x*2.42,7,0,5.35,.4,8,t.colors[i]).CFrame=a*cf(x*2.42,7,0)*ang(0,0,-x*.33)
 end
 for j=-1,1 do
  timber("Trade crate",j*2.4,1.32,1.1,2.31,2.3,2.62)
  timber("Iron strap",j*2.4,1.32,1.1,.41,2.37,2.7,t.slate)
 end
 timber("Hitch",0,2,-3,8,.44,.51)
 timber("Lantern",0,5,-3,.73,1.11,.72,t.gold)
end
function C.survey(i)
 local origin=teams[i].hitch
 for _,delta in ipairs({v(0,0,11),v(0,0,-11),v(-11,0,0),v(11,0,0)}) do
  local pos=t.R.ground(origin.X+delta.X,origin.Z+delta.Z)
  if pos and math.abs(pos.Y-origin.Y)<1.6 and not t.C.hasComponentsNearXZ(pos.X,pos.Z,7) and not l.intersects(i,pos.X,pos.Z,6,6) then
   local valid=true
   for n=1,math.min(4,#t.routes[i]) do if (t.routes[i][n]-pos).Magnitude<8 then valid=false end end
   if valid then return pos end
  end
 end
end
function C.gate(i)return teams[i].hitch end
function C.position(i)return teams[i].pos end
function C.busy(i)return ledger[i].to~=nil end
return C
