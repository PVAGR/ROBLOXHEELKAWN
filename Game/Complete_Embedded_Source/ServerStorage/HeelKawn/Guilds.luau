-- A workshop order must name its output. Intermediate stock cannot satisfy a later step.
local G={}
local t,life,api
local displays={}
local v,cf,rgb=Vector3.new,CFrame.new,Color3.fromRGB
-- component inputs come from the village workshop. Materials come from the worker,
-- or from village surplus above the building reserve.
local jobs={
 sawBoards={item="boards",count=3,raw={wood=3},role="Craftsman",name="sawn boards",work="saw three boards for the joiner",why="A length of raw timber won't give the joiner a level seat.",tip="Choose a straight piece of timber."},
 dressStone={item="ashlar",count=2,raw={stone=3},role="Craftsman",name="dressed stone",work="shape two blocks of stone for the toolmaker",why="The toolmaker needs flat faces on the stone.",tip="Leave the cracked stone for the path."},
 weaveCloth={item="cloth",count=2,raw={fiber=3},role="Craftsman",name="woven cloth",work="weave two strips of bark cloth",why="We can use the cloth for a sling or bind a dressing.",tip="Who can spare three lengths of fibre?"},
 cutTools={item="chisels",count=2,parts={boards=1,ashlar=1},role="Craftsman",name="hafted chisels",work="fit handles to two stone chisels",why="A fitted chisel would let us cut joints for the common room.",tip="Try the handle before we put it to work."},
 fitSeat={item="settle",count=1,parts={boards=2,chisels=1},role="Craftsman",name="a settle",work="make a long seat for the workshop",why="An apprentice should have a place to sit and study the cuts.",tip="Place it against the back wall so the door stays clear."},
 fitHoist={item="hoist",count=1,parts={ashlar=1,chisels=1,cloth=1},role="Inventor",name="a lifting tackle",work="rig a stone counterweight and sling over the bench",why="A sling could take the strain out of lifting stone at the bench.",tip="Check the sling before hanging the weight."},
 bindWrap={item="wrap",count=1,parts={cloth=1},role="Healer",name="a warming wrap",work="sew a wrap for anyone coming in from the cold",why="We have cloth for a warm layer. Let’s keep one dry at the workshop.",tip="Give it first to someone coming in from the rain."}
}
G.jobs=jobs
local function state(i)
 local h=t.state.works[i]
 h.guild=h.guild or {bins={},folk={},made=0}
 return h.guild
end
local function root(p)return p and p.alive and p.model and p.model.PrimaryPart end
local function spend(i,p,r,b)
 local pool=t.R.towns[i].pool
 local bag,store={},{}
 for key,n in pairs(r.parts or {}) do if (b[key] or 0)<n then return end end
 for key,n in pairs(r.raw or {}) do
  local surplus=(key=="fiber" and 0 or math.max(0,(pool[key] or 0)-6))
  local take=math.min(surplus,n)
  if (p.inventory[key] or 0)<n-take then return end
  if take>0 then store[key]=take end
  if n>take then bag[key]=n-take end
 end
 return {bag=bag,store=store}
end
local function draw(i)
 local b=state(i).bins;local old=displays[i]
 local bench,house=t.bench(i)
 local key=bench and tostring(bench.incarnation).."/"..tostring(b.settle).."/"..tostring(b.hoist)
 if old and old.key==key and old.m.Parent then return end
 if old then old.m:Destroy();displays[i]=nil end
 if not bench or not b.settle and not b.hoist then return end
 local m=Instance.new("Model");m.Name="Joinery · "..t.title(i);m.Parent=t.root
 displays[i]={m=m,key=key}
 local y=bench.position.Y-t.C.getComponentType("workbench").size.Y*.5
 local function part(n,pose,x,h,z,c,mat)
  local bit=t.part(m,n,pose,v(x,h,z),c,mat);bit.CanQuery=false;bit.CanCollide=false;bit.CanTouch=false
 end
 if b.settle then
  local side=bench.position.X>=house.x and -1 or 1
  local a=cf(house.x+side*(house.w-1.8),y,house.z)*CFrame.Angles(0,side*math.pi/2,0)
  part("Joined seat",a*cf(0,1.47,0),4.4,.3,1.6,t.wood)
  for _,n in ipairs({-1,1}) do
   part("Trestle",a*cf(n*1.67,.66,0),.38,1.32,1.27,t.wood)
   part("Peg",a*cf(n*1.67,1.64,0),.2,.06,.2,t.gold,Enum.Material.Metal)
  end
 end
 if b.hoist then
  local a=cf(bench.position)*CFrame.Angles(0,math.rad(bench.rotationY or 0),0)
  for _,n in ipairs({-1,1}) do
   part("Ash upright",a*cf(n*2,2.4,0),.22,4.8,.24,t.wood)
   part("Hemp rope",a*cf(n*1.42,3.67,0),.085,1.88,.09,t.gold,Enum.Material.Fabric)
  end
  part("Lintel",a*cf(0,4.8,0),4.9,.28,.36,t.wood)
  part("Weight",a*cf(1.42,2.45,0),.58,.7,.66,t.slate,Enum.Material.Slate)
  part("Sling",a*cf(-1.42,2.65,0),.8,.2,.67,rgb(128,88,54),Enum.Material.Fabric)
 end
end
local skills={Merchant="trading",Scholar="building",Craftsman="building",Inventor="tooling",Healer="foraging",Explorer="tooling"}
function G.record(i,p,role,tick)
 if not p or not p.identityKey or i>3 or p.isChild or p.isPlayer then return end
 local g=state(i);local key=p.identityKey
 local f=g.folk[key] or {scores={}};g.folk[key]=f
 f.name=life.name(p);f.last=tick
 local score=math.min(100,(f.scores[role] or 0)+1);f.scores[role]=score
 if score>=2 and (not f.role or score>(f.scores[f.role] or 0)) then
  f.role=role;life.note(i,f.name.." has taken up a second calling as a "..role:lower()..".")
 end
 if f.role and p.model then p.model:SetAttribute("SecondCalling",f.role) end
 p:gainSkill(skills[role],f.role==role and 2 or 1)
end
function G.returned(i,id,tick)
 if i<=3 then
  for _,p in ipairs(t.R.census(i)) do if p.identityKey==id then G.record(i,p,"Merchant",tick);break end end
 end
end
function G.teacher(i,tutor,tick)
 G.record(i,tutor,"Scholar",tick)
 local c=state(i).bins.settle and t.bench(i)
 return c and root(tutor) and (c.position-root(tutor).Position).Magnitude<=12 and 2 or 0
end
function G.plan(i,tick)
 local g=state(i);local b=g.bins
 local function needs(k,n)return (b[k] or 0)<n end
 local picks={}
 local function add(k) if k and not table.find(picks,k) then table.insert(picks,k) end end
 if not b.settle or not b.hoist then
  if not b.settle and not needs("boards",2) and not needs("chisels",1) then add("fitSeat") end
  if not b.hoist and not needs("cloth",1) and not needs("ashlar",1) and not needs("chisels",1) then add("fitHoist") end
  if needs("chisels",1) and not needs("boards",1) and not needs("ashlar",1) then add("cutTools") end
  if i==3 and needs("ashlar",1) then add("dressStone") end
  if needs("boards",1) and (not b.settle or needs("chisels",1)) or not b.settle and needs("boards",2) then add("sawBoards") end
  if needs("ashlar",1) and (not b.hoist or needs("chisels",1)) then add("dressStone") end
  if not b.hoist and needs("cloth",1) then add("weaveCloth") end
 end
 if needs("wrap",1) then add(needs("cloth",1) and "weaveCloth" or "bindWrap") end
 for _,k in ipairs(picks) do
  local best,bestScore
  for _,p in ipairs(t.R.census(i)) do
   if root(p) and not p.isChild and not p.isPlayer and p.inventory and spend(i,p,jobs[k],b) then
    local f=g.folk[p.identityKey]
    local score=(f and f.scores[jobs[k].role] or 0)+((p.skills or {}).building or 0)*.05
    if not best or score>bestScore then best=p;bestScore=score end
   end
  end
  if best then return k,best end
 end
end
function G.option(i,p,k,tick)
 local r=jobs[k];local g=state(i)
 local c=t.bench(i)
 if not r or not c or (g.bins[r.item] or 0)>=r.count or not spend(i,p,r,g.bins) then return end
 return {type="villageDuty",coveredCraft=true,duty=k,home=i,target=c.position,componentId=c.id,componentIncarnation=c.incarnation,deadline=tick+165}
end
function G.personal(i,p,tick)
 local g=state(i);local h=t.state.works[i]
 if tick<(g.next or 0) or h.labor<24 or not t.bench(i) then return end
 local k,who=G.plan(i,tick)
 if k and p==who then
  local q=G.option(i,p,k,tick)
  if q then
   g.next=tick+150;g.aim=life.name(p).." wants to "..jobs[k].work.."."
   return q
  end
 end
end
function G.duration(i,k)
 if jobs[k] and state(i).bins.hoist then return 5 end
 return 8
end
function G.complete(i,p,q,tick)
 local k=q.duty;local r=jobs[k];local g=state(i);local b=g.bins
 local c=t.bench(i);local part=root(p)
 if not c or not part or c.id~=q.componentId or c.incarnation~=q.componentIncarnation or (c.position-part.Position).Magnitude>9
  or not t.workPoint(c,part.Position) or (b[r.item] or 0)>=r.count then return end
 local charge=spend(i,p,r,b)
 if not charge then return end
 local floor=t.C.floorAt(part.Position,part.Position.Y-3)
 local roof=t.C.getOverheadCover(part.Position,part.Position.Y+2)
 if not t.workshopUse(p,c,"craft",floor,roof,tick) then return end
 local pool=t.R.towns[i].pool
 for key,n in pairs(charge.store) do pool[key]=pool[key]-n end
 for key,n in pairs(charge.bag) do p.inventory[key]=p.inventory[key]-n end
 for key,n in pairs(r.parts or {}) do b[key]=b[key]-n end
 b[r.item]=(b[r.item] or 0)+r.count
 g.made=g.made+1;g.aim=nil;g.next=tick+120
 g.receipt={tick=tick,actor=p.identityKey,worker=life.name(p),output=k,count=r.count,bench=c.id,life=c.incarnation,cost=charge,used=r.parts and table.clone(r.parts) or nil,trace=q.mandate}
 life.note(i,life.name(p).." finished "..r.name.." in the workshop.")
 G.record(i,p,r.role,tick)
 -- On-site demonstrations can pass skills to a child or another adult.
 -- Only the resident who actually worked gets production credit.
 for _,v in ipairs(t.R.census(i)) do
  if v~=p and root(v) and not v.councilDuty and not v.isPlayer and (v.ageYears or 0)>=3 and api.visible(v,p,12) then
   local f=g.folk[v.identityKey] or {scores={}}
   if tick>=(f.nextLesson or 0) and (f.lastSeen~=k or f.mentor~=p.identityKey) then
    f.name=life.name(v);f.nextLesson=tick+220;f.lastSeen=k;f.mentor=p.identityKey;g.folk[v.identityKey]=f
    f.lessons=(f.lessons or 0)+1
    v:gainSkill(skills[r.role],2)
    local h=t.state.works[i]
    h.taught=life.name(p).." showed "..life.name(v).." how to "..r.work.."."
    life.note(i,h.taught);v:addMemory(tick,h.taught);G.record(i,p,"Scholar",tick)
    break
   end
  end
 end
 if q.mandate then t.steward.advance(i,k,tick,p.identityKey,nil,q.mandate) end
 if k=="fitSeat" or k=="fitHoist" then draw(i) end
end
function G.cycle(i,tick)
 local g=state(i);local cohort=t.R.census(i)
 if g.aim and tick>(g.next or 0)+35 then g.aim=nil end
 if g.bins.hoist or g.bins.settle then draw(i) end
 local alive={}
 for _,p in ipairs(cohort) do
  if p.identityKey then alive[p.identityKey]=true end
  local f=g.folk[p.identityKey]
  if f and f.role and p.model and p.model:GetAttribute("SecondCalling")~=f.role then p.model:SetAttribute("SecondCalling",f.role) end
  if root(p) and (g.bins.wrap or 0)>0 and (p.needs.warmth or 1)<.6 then
   local bench=t.bench(i)
   if bench and (bench.position-root(p).Position).Magnitude<11 then
    g.bins.wrap=g.bins.wrap-1;p.needs.warmth=math.min(1,p.needs.warmth+.28)
    life.note(i,life.name(p).." took a dry wrap from the workshop to warm up.")
   end
  end
 end
 for id in pairs(g.folk) do if not alive[id] then g.folk[id]=nil end end
end
function G.init(town,ledger,bridge)
 t,life,api=town,ledger,bridge;displays={}
 for i=1,3 do state(i);draw(i) end
end
function G.page(i,lines)
 local g=state(i);local list={}
 for _,key in ipairs({"boards","ashlar","cloth","chisels","settle","hoist","wrap"}) do
  if (g.bins[key] or 0)>0 then table.insert(list,g.bins[key].." "..key) end
 end
 if #list>0 then table.insert(lines,"Workshop   ·   "..table.concat(list,"   ·   ")) end
 if g.aim and (g.next or 0)>0 then table.insert(lines,g.aim) end
 local r=g.receipt
 if r then table.insert(lines,r.worker.." made "..jobs[r.output].name.." at bench #"..r.bench.."   ·   tick "..r.tick) end
 local names={}
 for _,f in pairs(g.folk) do if f.role then table.insert(names,f.name.." · "..f.role) end end
 table.sort(names);if #names>0 then table.insert(lines,"Second callings    "..table.concat(names,", ")) end
end
return G
