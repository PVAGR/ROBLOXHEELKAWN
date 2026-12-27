-- A cut persists only after a miner reaches the face. Save coordinates, never parts.
local X={}
local works=require(script.Parent.Underworks)
local art=require(script.Parent.VeilCraft)
local v,cf,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local M=Enum.Material
local iron,ochre,spark,blue=rgb(64,66,74),rgb(160,98,47),rgb(241,171,80),rgb(102,202,214)
local d,u,root,tram,market,lampSlots
local crafts={"Earthsense","Stonebinding","Crystalline Resonance","Shadowwalking","Deepblood","Ancestral Echoes","Geomancy"}
local orders={"The Deep Council","The Deepseekers","The Rootkeepers","The Saltwardens","The Stonekeepers","The Hollow Forge","The Chamber of Echoes"}
local discoveries={"The lantern roots","The river of bells","The drowned arcade","The still gallery","The inland sea","The copper roots","The sunken colonnade","The fungal cathedral","The blackwater vault","The sapphire deep"}
local MAX_CUTS=40
function X.maxCuts() return MAX_CUTS end
local function face(k)return v(-92-24*k,12-6*k,654) end
local function make(n,pos,size,col,mat,solid)
 local p=art.part(root,n,pos,size,col,mat)
 if solid then p.CanCollide=true;p.CanQuery=true end
 return p
end
local function lamp(pos,col)
 local p=make("Facet",cf(pos)*CFrame.Angles(.27,.3,-.21),v(.9,2.3,.88),col,M.Glass)
 local l=Instance.new("PointLight");l.Color=col;l.Brightness=1.18;l.Range=19;l.Parent=p
end
local function room(k)
 local n=k/4
 local a=face(k)
 local x,y,z=a.X,a.Y,a.Z
 local terrain=workspace.Terrain
 if n>5 then
  -- Broad chambers have a continuous dry central promenade. Water occupies
  -- lateral basins, not the approach. Nothing is opened before the paid cut.
  local length= n%2==0 and 112 or 88
  terrain:FillBlock(cf(x,y+10,z+length/2+4),v(72,28,length+12),M.Air)
  make("Deep promenade",cf(x,y-1,z+length/2+4),v(18,2,length+12),iron,M.Slate,true)
  local slab=make(discoveries[n],cf(x,y-1,z+18),v(36,2,14),iron,M.Slate,true)
  art.sign(slab,"Kharadûm   ·   "..discoveries[n],6)
  for _,side in ipairs({-1,1}) do
   if n%2==0 then
    terrain:FillBlock(cf(x+side*23,y-6,z+length/2+12),v(22,10,length-24),M.Water)
    make("Lake bank",cf(x+side*10,y-1,z+length/2+4),v(3,2,length),iron,M.Slate,true)
   else
    make("Fungal terrace",cf(x+side*23,y-1,z+length/2+12),v(24,2,length-24),iron,M.Basalt,true)
    for j=1,8 do
     local a=v(x+side*(18+j%3*4),y,z+28+j*5);local h=5+j%5
     make("Deep stipe",cf(a+v(0,h/2,0)),v(1.3,h,1.3),ochre,M.Wood)
     make("Deep canopy",cf(a+v(0,h,0)),v(8,2.2,8),j%2==0 and blue or spark,M.Slate).Shape=Enum.PartType.Ball
    end
   end
   for j=1,3 do lamp(v(x+side*8,y+4,z+20+j*20),n%2==0 and blue or spark) end
  end
  return
 end
 local length=n==5 and 116 or 60
 terrain:FillBlock(cf(x,y+9,z+length/2+4),v(50,24,length+12),M.Air)
 make("Landing",cf(x,y-1,z+18),v(24,2,29),iron,M.Slate,true)
 local slab=make(discoveries[n],cf(x,y-1,z+35),v(46,2,19),iron,M.Slate,true)
 art.sign(slab,"Kharadûm   ·   "..discoveries[n],6)
 if n%2==0 or n==5 then
  terrain:FillBlock(cf(x,y-6,z+length/2+23),v(48,9,length-34),M.Water)
  for j=-1,1 do lamp(v(x+13*j,y+2,z+42),blue) end
 else
  make("Fungal shale",cf(x,y-1,z+54),v(46,2,22),iron,M.Basalt,true)
  for j=1,15 do
   local p=v(x+20*math.sin(7*j),y,z+46+j);local h=3+j%6
   make("Stipe",cf(p+v(0,h/2,0)),v(.8,h,.8),ochre,M.Wood)
   make("Lantern fungus",cf(p+v(0,h,0)),v(5,1.8,5),j%2==0 and blue or spark,M.Slate).Shape=Enum.PartType.Ball
   if j%4==0 then lamp(p+v(0,h-1,0),blue) end
  end
 end
 for j=-1,1,2 do
  lamp(v(x+j*9,y+4,z+20),n%2==0 and blue or spark)
  for f=1,4 do
   local height=2+(n+j+f*3)%10
   make("Broken arcade",cf(x+j*15,y+height*.5,z+f*9),v(3,height,3),iron,M.Slate,true)
  end
 end
end
local function cut(k)
 local a,b=face(k-1),face(k)
 local at=CFrame.lookAt((a+b)/2,b)
 workspace.Terrain:FillBlock(at*cf(0,5,0),v(18,16,27),M.Air)
 make("Downcast",at*cf(0,-1,0),v(15,2,25.1),iron,M.Slate,true)
 for _,side in ipairs({-1,1}) do
  make("Track",at*cf(3.8+1.21*side,.14,0),v(.23,.23,25),ochre,M.Metal)
  make("Shore",at*cf(6.9*side,4,0),v(.77,8,.86),ochre,M.Wood)
 end
 make("Beam",at*cf(0,8,0),v(14,.6,.9),ochre,M.Wood)
 lamp((a+b)/2+v(-1,5,-6),k%2==1 and spark or blue)
 if k%4==0 then room(k) end
end
local function mark(kind,n)
 if u.orders[kind] then return end
 u.orders[kind]=n
 if d.charter then d.charter.life.note(4,n.." helped found "..kind..".") end
end
local function announce(line)
 u.latest=line
 if d.charter then d.charter.life.note(4,line) end
end
local function station()
 if tram then return end
 tram=art.model(root,"Salt railway")
 local p=art.part(tram,"Ore skip",cf(0,0,0),v(3.5,1.8,4.1),ochre,M.WoodPlanks)
 tram.PrimaryPart=p
 for _,x in ipairs({-1,1}) do for _,z in ipairs({-1,1}) do
  art.part(tram,"Wheel",cf(x*1.3,-.75,z*1.47),v(.37,1.45,1.45),iron,M.Metal,Enum.PartType.Cylinder)
 end end
 art.part(tram,"Ore",cf(0,1,0),v(3,.6,3),spark,M.Slate,nil,1)
 local a=face(0)+v(0,1.75,-3.8)
 tram:PivotTo(CFrame.lookAt(a,a+v(4,1,0)))
end
local function buildYard()
 if market then return end
 market=true;d.openMarket()
end
local function illuminate(k)
 if not lampSlots[k] then
  lampSlots[k]=true;lamp(face(k)+v(0,5,6),blue)
 end
end
function X.init(deep)
 d=deep;market=false;tram=nil
 d.state.under=d.state.under or {cuts=0,ore=0,orders={},records={},imports={},artifacts=0,delivered=0,after=15}
 u=d.state.under
 root=Instance.new("Folder");root.Name="Kharadûm";root.Parent=d.root
 assert(type(u.cuts)=="number" and u.cuts>=0 and u.cuts<=MAX_CUTS and u.cuts%1==0,"Invalid saved excavation depth")
 for k=1,u.cuts do cut(k);if k%4==0 then task.wait() end end
 lampSlots={}
 for i=1,math.min(u.cuts,u.artifacts) do illuminate(i%u.cuts) end
 works.init(d,u,face,root)
 if u.rail then station() end
 if u.owner and not (d.state.folk[u.owner] and d.state.folk[u.owner].dig) then u.owner=nil end
end
function X.inherit(r)
 if r.gifts then return end
 r.gifts={};r.legacy={}
 for k=1,#crafts do
  local total=0
  for _,parent in ipairs(r.parents or {}) do
   local a=d.state.folk[parent];total=total+(a and a.gifts and a.gifts[k] or 0)
  end
  r.legacy[k]=math.min(3,math.floor(total/6));r.gifts[k]=0
 end
 local parent=r.parents and d.state.folk[r.parents[1]]
 r.tone=parent and parent.tone or (r.nature or #r.name)%3
end
local function learn(r,k)
 local val=r.gifts[k]
 local nextLevel=math.min(24,val+1+r.legacy[k])
 r.gifts[k]=nextLevel
 if val<3 and nextLevel>=3 then
  local first=not u.records[k]
  u.records[k]=u.records[k] or r.name
  if first then announce(r.name.." discovered "..crafts[k].." through practice.") end
 end
end
function X.practice(p,kind)
 local k=({quarrySalt=1,raiseHome=2,keepWatch=4,tendGarden=5,visitFamily=6,openSchool=6,plantTerrace=7,tradeSalt=3})[kind]
 if not k then return end
 learn(p.soul,k)
 if kind=="tendGarden" and not u.orders[orders[3]] and d.state.garden<3 then mark(orders[3],p.name) end
 if kind=="keepWatch" and p.soul.gifts[4]>=3 and d.state.food>0 then mark(orders[4],p.name) end
end
local function point(q)return v(q.x,q.y,q.z) end
local function add(path,x,y,z)table.insert(path,{x=x,y=y,z=z}) end
function X.offer(p,tick,home)
 local t=d.charter;local r=p.soul
 if not t or u.owner or not r.adult or tick<u.after or tick<(r.next or 0) or p.needs.hunger<.41 or p.needs.energy<.35 then return false end
 if d.brain and d.brain.waitingFor(p) then return false end
 local h=t.state.works[4]
 for _,order in ipairs({h.directive or {},h.compact or {}}) do
  if tick<=(order.expires or -1) and (order.completed or 0)==0 and (order.worker==p.identityKey or order.forResident==p.identityKey or not order.worker and not order.forResident and order.action) then return false end
 end
 local install=works.next()
 local action
 if h.labor<24 and d.state.salt>0 then action="Building the Deep Council";install=nil
 elseif install then action="Fitting the lower gallery"
 elseif u.cuts<MAX_CUTS and not u.haul then
  local rec=t.veil.advice(4,tick)
  if d.state.food<1 and u.cuts>0 and d.state.salt>0 then return false end
  if rec and rec.priority~="Delve" and h.labor>=24 and tick<u.after+80 then return false end
  action="Excavating"
 elseif u.cuts>=MAX_CUTS and u.ore>1 and u.artifacts<u.cuts and not u.haul and tick>=(u.smithAfter or 0) then action="Smelting"
 else return false end
 local path={}
 add(path,home.X,home.Y,home.Z)
 if r.home then
  local axis=8+math.floor((r.home-1)/12)*96
  add(path,axis,12,home.Z);add(path,axis,12,654)
 else
  add(path,home.X,28,516);add(path,-72,28,516);add(path,-72,28,527);add(path,-72,12,575);add(path,-72,12,654)
 end
 if action=="Building the Deep Council" then add(path,8,12,654);add(path,8,12,610)
 else
  add(path,-72,12,654)
  for k=0,(install and install*4 or action=="Smelting" and 0 or u.cuts) do
   local x=face(k);add(path,x.X,x.Y,x.Z)
  end
  if install then
   local p=face(install*4)
   add(path,p.X,p.Y,p.Z+31)
  end
 end
 u.owner=p.index
 r.dig={install=install,path=path,x=home.X,y=home.Y,z=home.Z,index=2,dir=1,work=action,level=u.cuts,wait=0}
 r.mode=action
 return true
end
local function work(p,q,tick)
 local r=p.soul;local skill=r.gifts
 if q.install then
  local line=works.install(q.install,p,tick)
  if line then learn(r,7);learn(r,3);announce(line) end
 elseif q.work=="Building the Deep Council" then
  if d.charter.raiseHall(4,p,tick) then
   if d.charter.state.works[4].labor==24 then mark(orders[1],p.name) end
   learn(r,2)
  end
 elseif q.work=="Excavating" and q.level==u.cuts and u.cuts<MAX_CUTS then
  cut(u.cuts+1);u.cuts=u.cuts+1
  learn(r,1);learn(r,2);learn(r,3);learn(r,5)
  if u.cuts%2==0 then learn(r,7) end
  if u.cuts>=4 then learn(r,6) end
  if skill[6]>=3 and not r.echo then
   local parent=r.parents[1] and d.state.folk[r.parents[1]]
   local elder=parent or d.state.folk[1]
   local entry=elder.memory and elder.memory[#elder.memory]
   if entry and entry.detail and elder~=r then
    r.echo=elder.name.."   ·   "..tostring(entry.detail)
    u.echo=r.name.." remembered "..r.echo
   end
  end
  local load=1+(skill[1]>=3 and 1 or 0)+(skill[3]>=3 and u.cuts%2==0 and 1 or 0)
  if skill[5]<3 then p.needs.energy=math.max(.16,p.needs.energy-.15) end
  if u.rail then u.haul={ore=load,owner=p.name,step=0,outgoing=true} else q.load=load end
  if u.cuts==2 then mark(orders[2],p.name) end
  if u.cuts%4==0 then
   mark(orders[5],p.name)
   u.discovered=discoveries[u.cuts/4]
   announce(p.name.." broke through to "..u.discovered.." below the Hall of Salt.")
  else announce(p.name.." cut a new reach beneath the western seam.") end
  if skill[6]>=3 and skill[7]>=3 then mark(orders[7],p.name) end
 elseif q.work=="Smelting" and u.ore>1 then
  u.ore=u.ore-2;u.artifacts=u.artifacts+1;u.smithAfter=tick+320
  announce(p.name.." fashioned a crystal lamp for the lower road.")
  illuminate(u.artifacts%u.cuts)
 end
end
local function unload(load,who)
 u.ore=u.ore+load;d.state.salt=d.state.salt+1;u.delivered=u.delivered+1
 if not u.rail and u.ore>=4 and u.cuts>=4 then
  u.ore=u.ore-4;u.rail=true;mark(orders[6],who);station()
  announce(who.." brought the last ore for the railway. The next loads will travel by cart.")
 end
end
function X.walk(p,tick)
 local r=p.soul;local q=r.dig
 local dest=q.path[q.index]
 if not dest then
  if q.load then unload(q.load,p.name) end
  r.dig=nil;u.owner=nil;u.after=tick+29;r.next=tick+18;r.mode="At home";return
 end
 local dir=point(dest)-point(q);local dist=dir.Magnitude
 if dist>.05 then
  local n=point(q)+dir.Unit*math.min(dist,r.gifts[4]>=3 and 5.8 or 5)
  q.x=n.X;q.y=n.Y;q.z=n.Z
 elseif q.index==#q.path and q.dir==1 then
  if (p.model.PrimaryPart.Position-point(dest)).Magnitude>5 then return end
  q.wait=q.wait+1
  if q.wait>=(r.gifts[2]>=3 and 6 or 11) then work(p,q,tick);q.dir=-1;q.index=q.index-1 end
 else q.index=q.index+q.dir end
end
function X.step(tick)
 if not (d and d.charter) then return end
 works.step(tick)
 if d.charter.state.works[4].labor>=8 then buildYard() end
 if d.yard and d.charter.state.works[4].labor==24 and (u.trader or (d.state.contracts or 0)>0) and not d.yard.Parent then
  d.yard.Parent=d.root
  if not u.openPort then
   u.openPort=true;announce((u.trader or "The porters").." opened Reedwater to builders after the first exchange.")
  end
 end
 if u.haul then
  local h=u.haul
  if h.outgoing then
   h.step=math.min(u.cuts,h.step+.24)
   if h.step>=u.cuts then h.outgoing=nil end
  else h.step=math.max(0,h.step-.21) end
  tram.Ore.Transparency=h.outgoing and 1 or 0
  local a=face(h.step)+v(0,1.75,-3.8)
  tram:PivotTo(CFrame.lookAt(a,a+v(4,1,0)))
  if h.step<=0 then tram.Ore.Transparency=1;u.haul=nil;unload(h.ore,h.owner) end
 end
 if tick%115==0 and u.rail then
  local imp=u.imports
  if (imp.resin or 0)>0 and d.state.food<#d.state.folk then
   imp.resin=imp.resin-1;d.state.food=d.state.food+1;announce("Rootkeepers used resin to preserve a portion of mushroom stew.")
  end
  if u.artifacts<u.cuts and u.ore>5 and (imp.alloy or 0)>0 and (imp.glass or 0)>0 and u.ore>0 then
   imp.glass=imp.glass-1;imp.alloy=imp.alloy-1;u.ore=u.ore-1
   u.artifacts=u.artifacts+1;illuminate(u.artifacts%u.cuts)
   announce("The Hollow Forge set Namarû glass in sun brass to light the lower road.")
  end
  if (imp.folios or 0)>0 and u.orders[orders[7]] then
   for _,r in ipairs(d.state.folk) do if r.gifts[6]>0 then learn(r,6);imp.folios=imp.folios-1;break end end
  end
 end
end
function X.floor(x,z,y)
 if not u or y>25 then return nil end
 if x<=-92 and x>=-92-u.cuts*24 and math.abs(z-654)<=7 then
  local floor=12+(x+92)/4
  if y>=floor-4 and y<=floor+20 then return floor end
 end
 -- Only actual constructed dry floors qualify. Do not treat lake water or
 -- unopened terrain as a safe position.
 for k=24,u.cuts,4 do
  local a=face(k);local n=k/4;local length=n%2==0 and 112 or 88
  local dx,dz=math.abs(x-a.X),z-a.Z
  if y>=a.Y-4 and y<=a.Y+22 and dz>=-2 and dz<=length+10 then
   if dx<=9 or (dz>=11 and dz<=25 and dx<=18) or (n%2==1 and dx>=11 and dx<=35 and dz>=24 and dz<=length) then return a.Y end
  end
 end
end
function X.safeDepth(x,z,y)
 local floor=X.floor(x,z,y)
 return floor~=nil and y>=floor-3 and y<=floor+20
end
function X.focus()return face(u.cuts)+v(4,3,0) end
function X.describe()
 local ordersNow,gifts={},{}
 for _,k in ipairs(orders) do if u.orders[k] then table.insert(ordersNow,k) end end
 for k,n in ipairs(crafts) do if u.records[k] then table.insert(gifts,n.." · "..u.records[k]) end end
 local r=d.state.folk[u.owner]
 return "Kharadûm  ·  "..u.cuts.." cuts    "..u.ore.." ore    "..u.delivered.." loads    "..(u.rail and "Rail open" or "Hand haul").."\n"..(r and r.name.."   ·   "..r.mode or "No active crew").."\n"..(u.latest or "The far side of the seam is unknown.").."\n"..table.concat(ordersNow,"   ·   ").."\n"..table.concat(gifts,"    ").."\n"..works.status().."\n"..(u.echo or "")
end
return X
