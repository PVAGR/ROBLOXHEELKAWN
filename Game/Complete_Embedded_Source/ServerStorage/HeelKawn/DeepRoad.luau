-- The Varkesh and the Reedwater exchange. Only the server spends inventory and advances the patrol.
local D={}
local X=require(script.Parent.Kharadum)
local v,cf,ang,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local stone,slate,oak,brass,cloth,glow=rgb(103,98,91),rgb(54,62,73),rgb(109,63,36),rgb(201,148,80),rgb(195,210,183),rgb(255,173,77)
local colors={rgb(207,107,54),rgb(44,154,175),rgb(100,155,76),rgb(171,137,201)}
local names={"Dhorai","Nimari","Sylven","Varkesh"}
local mm=Enum.Material
local function piece(root,name,pose,size,color,mat,solid)
 local p=Instance.new("Part");p.Name=name;p.Anchored=true;p.CanCollide=solid==true;p.CanQuery=p.CanCollide;p.CanTouch=false
 p.Material=mat or mm.WoodPlanks;p.CFrame=pose;p.Size=size;p.Color=color;p.Parent=root;return p
end
local function model(root,name)
 local m=Instance.new("Model");m.Name=name;m.Parent=root;return m
end
local function label(part,text,distance)
 local g=Instance.new("BillboardGui");g.MaxDistance=distance or 55;g.StudsOffset=v(0,2.25,0);g.Size=UDim2.fromOffset(188,40);g.Parent=part
 local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,1);l.BackgroundTransparency=1;l.Font=Enum.Font.Garamond;l.TextColor3=cloth;l.TextSize=17;l.TextStrokeTransparency=.22;l.Text=text;l.Parent=g;return l
end
local function light(root,pos,col)
 local p=piece(root,"Salt lantern",cf(pos),v(.8,1.4,.8),col,mm.Neon)
 local l=Instance.new("PointLight");l.Range=15;l.Brightness=.65;l.Color=col;l.Parent=p
 return p
end
local function carve(x,y,z,w,h,d)
 workspace.Terrain:FillBlock(cf(x,y,z),v(w,h,d),mm.Air)
end
function D.excavate()
 carve(8,24,598,60,32,56)
 carve(8,20,636,16,23,49)
 for _,x in ipairs({-72,88}) do
  carve((x<0 and -49 or 65),35,516,60,20,16)
  for k=0,12 do carve(x,35-k*4/3,527+4*k,17,20,10) end
  carve(x,19,610,17,20,80)
  carve(x,20,654,42,24,40)
 end
 carve(8,19,654,147,20,17)
 -- A downward inclined gallery passes under the southern ridge into a vault with two lateral neighborhoods.
 for k=0,15 do carve(8,62-k*1.9,422+k*4,20,19,9) end
 carve(8,35,509,30,20,68)
 carve(8,35,516,104,20,20)
 for _,x in ipairs({-26,42}) do carve(x,35,516,34,20,64) end
end
local function cave()
 local m=model(D.root,"Varkesh   /   Hall of Salt")
 local function block(n,x,y,z,w,h,d,col,solid)
  return piece(m,n,cf(x,y,z),v(w,h,d),col,mm.Slate,solid)
 end
 block("Great hall",8,26,509,29,4,68,slate,true)
 block("Crossing",8,26,516,100,4,18,slate,true)
 piece(m,"The long stair",cf(8,41.5,452)*ang(math.atan(29/64),0,0),v(17,2,72),stone,mm.Cobblestone,true)
 for k=0,5 do
  local z=422+k*11;local y=56-(z-420)*29/64
  for _,d in ipairs({-1,1}) do
   block("Cut arch",8+7.4*d,y+5,z,1.3,11.5,2,stone,true)
   if k%2==0 then light(m,v(8+d*6.4,y+5,z),glow) end
  end
  block("Lintel",8,y+10.6,z,16,2,2,stone,true)
 end
 label(block("Runestone",8,66.8,422,5,2,2,colors[4]),"VARKESH   /   Hall of Salt")
 for _,x in ipairs({-26,42}) do
  block("Cave floor",x,26,516,33,4,63,slate,true)
  light(m,v(x,37,516),colors[4])
 end
 for _,z in ipairs({484,504,528}) do
  for _,x in ipairs({-2,18}) do
   block("Rib",x,35,z,2,15,2,stone,true);light(m,v(x,33,z-1.5),glow)
  end
 end
 D.openMarket=function()
 label(block("Barter counter",8,29.4,528,10,2.8,3,oak,true),"Salt market   /   F8")
 for i=1,8 do
  local x=5+(i%4)*2
  piece(m,"Crystal",cf(x,31.3,528+math.floor(i/5))*ang(0,i,i*.23),v(.7,2,.6),colors[4],mm.Glass)
 end
 end
 -- A crossing over the shallow channel on the patrol's route.
 for j=0,13 do
  block("Causeway",8,42.3,95+4*j,11,.65,3.96,oak,true)
  if j%3==0 then for _,x in ipairs({3,13}) do block("Footing",x,39,95+j*4,.75,10,.75,oak,true) end end
 end
 for _,z in ipairs({94,148}) do light(m,v(3,44.6,z),glow) end
 D.grove={};D.lastFruit=nil;D.docked=false
 for i=1,4 do
  local bush=piece(m,"Cave plum",cf(2+i*3,52.5,301),v(4,3,4),rgb(67,100,64),mm.Grass);bush.Shape=Enum.PartType.Ball
  D.grove[i]=piece(m,"Fruit",cf(2+i*3,54.1,301),v(.83,.73,.8),rgb(210,107,121),mm.SmoothPlastic);D.grove[i].Shape=Enum.PartType.Ball
 end
end
local function goblin(name,tint,heredity)
 local m=model(D.root,name);local function p(n,x,y,z,w,h,d,c)
  return piece(m,n,cf(x,y,z),v(w,h,d),c,mm.SmoothPlastic)
 end
 local choice=heredity or (#name+string.byte(name,1))%3
 local green=({rgb(122,141,77),rgb(121,120,128),rgb(148,92,52)})[choice+1]
 local body=p("Coat",0,0,0,1.55,1.45,1,tint);m.PrimaryPart=body
 p("Belt",0,-.46,0,1.63,.23,1.08,oak)
 p("Seal",0,-.46,-.59,.28,.28,.12,glow)
 p("Cowl",0,.59,0,1.8,.29,1.27,tint)
 if choice==0 then p("Crest",0,2.13,0,.14,.46,1.35,cloth)
 elseif choice==1 then p("Band",0,1.8,-.12,1.86,.12,1.47,glow)
 else p("Mantle",0,.46,.96,1.63,1.24,.21,tint) end
 p("Face",0,1.21,-.1,1.65,1.2,1.26,green)
 p("Nose",0,1.14,-.79,.46,.35,.38,green)
 p("Hood",0,1.86,.06,1.83,.43,1.44,tint)
 p("Pack",0,.15,.71,1.32,1.5,.65,oak)
 for _,a in ipairs({-1,1}) do
  p("Eye",a*.4,1.36,-.75,.27,.16,.12,({glow,rgb(233,85,66),rgb(97,226,158)})[choice+1]).Material=mm.Neon
  p("Tusk",a*.35,.85,-.79,.11,.29,.12,cloth)
  local ear=p("Ear",a*1.16,1.49,0,1.12,.38,.31,green);ear.CFrame=ear.CFrame*ang(0,0,a*.5)
  local tip=p("Ear tip",a*1.69,1.84,0,.36,.17,.18,green);tip.CFrame=tip.CFrame*ang(0,0,a*.75)
  p("Copper cuff",a*1.44,1.51,-.18,.14,.22,.13,brass)
  p("Wrist binding",a*.97,-.59,0,.58,.27,.79,oak)
  p(a<0 and "Left sleeve" or "Right sleeve",a*.97,-.06,0,.45,1.35,.7,green)
  p(a<0 and "Left boot" or "Right boot",a*.4,-1.03,-.05,.65,.86,.96,oak)
 end
 label(body,name);return m
end
local function port()
 local h=model(D.root,"Reedwater yard")
 for i=1,13 do piece(h,"Plank",cf(640,42.6,465+i*2),v(11,.55,1.95),oak,mm.WoodPlanks,true) end
 for _,z in ipairs({469,481,489}) do for _,x in ipairs({635,645}) do piece(h,"Jetty pile",cf(x,40,z),v(1,11,1),oak,mm.Wood,true) end end
 label(piece(h,"Ship register",cf(645,46,484),v(3,2,1),colors[2]),"REEDWATER   /   F8")
 for i=1,3 do piece(h,"Timber",cf(650,45+i*.75,492),v(2,.73,7),oak) end
 local ship=model(h,"Sablefin")
 local hull=piece(ship,"Keel",cf(0,0,0),v(6,1.5,13),oak);ship.PrimaryPart=hull
 for _,d in ipairs({-1,1}) do
  piece(ship,"Gunwale",cf(d*3,1,0)*ang(0,0,-d*.16),v(.5,1.6,13),colors[2])
  piece(ship,"Prow",cf(d*1.5,1,-7.65)*ang(0,-d*.74,0),v(.5,1.55,4.2),oak)
 end
 piece(ship,"Mast",cf(0,5,0),v(.38,11,.38),oak)
 for i=1,6 do piece(ship,"Sail",cf(0,10.5-i,.65*math.sin(i*.5)),v(2.2+i*.86,1.04,.25),i==5 and colors[2] or cloth,mm.Fabric) end
 D.ship=ship;D.yard=h;h.Parent=nil
end
local function record(tick,text)
 local s=D.state;s.last=text;s.at=tick
 table.insert(s.log,1,{tick=tick,text=text});if #s.log>16 then table.remove(s.log) end
end
local function draw(tick)
 local s=D.state
 if D.lastFruit~=s.fruit then
  for i,p in ipairs(D.grove) do p.Transparency=i<=s.fruit and 0 or 1 end
  D.lastFruit=s.fruit
 end
 local n=tick-s.launch
 if n<=95 then
  D.docked=false
  local u=math.clamp(n/95,0,1)
  local pos=v(628-106*u,40.55+.16*math.sin(tick*.29),469+53*u)
  D.ship:PivotTo(CFrame.lookAt(pos,pos+v(-2,0,1)))
 elseif not D.docked then D.ship:PivotTo(cf(628,40.55,469)*ang(0,2,0));D.docked=true end
end
-- A second loop joins two descending shafts to the old residential galleries.
local function lowerVault()
 local m=model(D.root,"The salt veins")
 local function floor(x,z,w,d)
  piece(m,"Veined slate",cf(x,11,z),v(w,2,d),slate,mm.Slate,true)
 end
 for _,x in ipairs({-72,88}) do
  local near=x==-72 and -26 or 42
  local mid=(x+near)/2
  piece(m,"Passage",cf(mid,27,516),v(49,2,13),stone,mm.Slate,true)
  piece(m,"Landing",cf(x,27,519),v(14,2,19),stone,mm.Slate,true)
  piece(m,"Descent",cf(x,19,551)*ang(math.atan(16/48),0,0),v(13,2,51.5),stone,mm.Slate,true)
  floor(x,611,14,76);floor(x,654,40,38)
  for z=528,636,18 do
   local y=12+math.max(0,576-z)/3
   light(m,v(x-5,y+4,z),x<0 and glow or colors[2])
   for _,a in ipairs({-1,1}) do
    piece(m,"Rib",cf(x+a*6,y+5,z),v(.7,11,.8),oak,mm.Wood,true)
   end
   piece(m,"Strut",cf(x,y+10,z),v(13,.8,.8),oak,mm.Wood,true)
  end
  for j=0,11 do
   local a=j*math.pi/6
   local u,w=x+13*math.cos(a),654+13*math.sin(a)
   local h=2+j%5
   if math.abs(math.sin(a))>.35 and math.abs(math.cos(a))>.35 then
    piece(m,"Crystal seam",cf(u,12+h/2,w)*ang(.2,a,.26),v(1.6,h,2),x<0 and colors[4] or colors[2],mm.Glass)
    light(m,v(u,14,w),x<0 and colors[4] or colors[2])
   end
  end
  label(piece(m,"District",cf(x,20,659),v(8,2,1),oak),x<0 and "The violet seam" or "Cistern gardens")
  label(piece(m,"Guide",cf(near,36,516),v(6,1,1),brass),x<0 and "West descent • Salt" or "East descent • Gardens")
 end
 floor(8,654,142,14)
 for x=-48,64,16 do
  light(m,v(x,16,649),glow)
  for _,a in ipairs({-1,1}) do piece(m,"Iron band",cf(x,17,654+a*6),v(1,11,1),stone,mm.Slate,true) end
 end
 for k=0,4 do
  local x=80+k*4
  piece(m,"Spore bed",cf(x,12.25,664),v(3,.5,5),oak,mm.Ground)
  piece(m,"Stalk",cf(x,13,664),v(.6,1.6,.6),cloth)
  piece(m,"Lantern cap",cf(x,14,664),v(2.5,1.5,2.5),colors[2],mm.Neon).Shape=Enum.PartType.Ball
 end
 D.plaque=model(m,"Hall records")
 local board=piece(D.plaque,"CreatorBoard",cf(-4,32,508)*ang(0,math.pi*.5,0),v(8,4,.5),oak)
 board.CanQuery=true;board:SetAttribute("CreatorBoardVillage","varkesh")
 label(board,"VARKESH   /   Creator’s Board")
 for j=-1,1 do
  piece(D.plaque,"Petition",board.CFrame*cf(2.2*j,0,.3),v(1.7,2.7,.1),cloth)
  piece(D.plaque,"Seal",board.CFrame*cf(2.2*j,.95,.4),v(.34,.34,.15),colors[4])
 end
 for _,a in ipairs({-1,1}) do piece(D.plaque,"Stand",cf(-4,31,508+a*4),v(.5,7,.5),brass,mm.Metal,true) end
 local click=Instance.new("ClickDetector");click.MaxActivationDistance=42;click.Parent=board
 click.MouseClick:Connect(function(pl) D.river.open(pl,4) end)
 D.board=board
end

-- Save plain records only. Runtime bodies, active inference bindings and transport
-- handles are rebuilt. A returning traveler carries the same inventory once.
local roster={
 {"Kesh","orchard scout","Protect the grove and keep a reserve through lean seasons.",-26,503},
 {"Orri","outrider","Explore rival routes and remember which watches turned you back.",42,503},
 {"Tavik","salt broker","Seek trading partners and keep promises to those who aid the hall.",-26,529},
 {"Zurra","stonewright","Supply the seam, care for the gardens and keep the houses provisioned.",42,529}
}
local function remember(p,tick,kind,detail)
 local r=p.soul
 table.insert(r.memory,{tick=tick,kind=kind,detail=detail})
 if #r.memory>24 then table.remove(r.memory,1) end
 r.last=detail
end
-- The Lantern Ward. State is made of plain records. Bodies, lamps, and tools
-- are rebound at startup. No inference job or local instance enters a save.
local K={}
local bornNames={"Isha","Doru","Vaela","Nesh","Aru","Luma","Rovin","Sethi"}
local function childName(n)
 if bornNames[n] then return bornNames[n] end
 local roots={"Kori","Tesh","Runa","Neri","Oren","Kavi","Zali","Asha","Moro","Uli","Vela","Jori"}
 return roots[(n-9)%#roots+1].."-"..tostring(n+4)
end
local plans={raiseHome="Hearth house",plantTerrace="Spore terrace",openSchool="Memory school"}
local customs={
 {id="stone",name="Masons' Chorus",effect="Faster construction",tint=colors[4]},
 {id="green",name="Seed Supper",effect="Larger garden harvests",tint=colors[3]},
 {id="road",name="Two Lamps",effect="Better relations after successful trade",tint=colors[2]},
 {id="story",name="Names in Ochre",effect="Earlier adulthood",tint=colors[1]}
}
local function news(tick,text)
 local rows=D.state.ward.history
 table.insert(rows,1,{tick=tick,text=text})
 if #rows>32 then table.remove(rows) end
 record(tick,text);D.river.record(text)
end
local function rite(i,tick)
 local w=D.state.ward;local def=customs[i]
 local b=model(D.root,def.name)
 local x=({-35,-11,27,51})[i]
 local c=piece(b,"Festival cloth",cf(x,19,659),v(5,6,.3),def.tint,mm.Fabric)
 piece(b,"Gold leaf",cf(x,20,658.7)*ang(0,0,.785),v(1.65,1.65,.3),brass,mm.Metal)
 light(b,v(x,16,658.5),def.tint)
 label(c,def.name)
end
local function practice(p,i,tick)
 local def=customs[i];local w=D.state.ward;local h=w.customs[i]
 local r=p.soul
 h.count=h.count+1
 if not h.witnesses[r.name] then h.witnesses[r.name]=true;h.voices=h.voices+1 end
 r.practice[i]=r.practice[i]+1
 if not h.since and h.count>=3 and h.voices>=2 then
  h.since=tick;h.founder=r.name;rite(i,tick)
  news(tick,r.name.." established "..def.name.." • "..def.effect..".")
  for _,other in ipairs(D.people) do
   if not other.soul.trip or other==p then remember(other,tick,"tradition",def.name.." entered our calendar.") end
  end
 end
end
-- Twelve lots per branch. Eastward crosscuts create more branches on demand.
local function lane(index) return 8+math.floor((index-1)/12)*96 end
local function plot(index)
 local side=index%2==1 and -1 or 1
 return lane(index)+side*23,688+math.floor(((index-1)%12)/2)*35,side
end
local function erect(q,level)
 local x,z,side=plot(q.index)
 local root=D.lots[q.index]
 local tint=colors[(q.builder-1)%4+1]
 local function block(name,dx,y,dz,w,h,d,col,mat,solid)
  return piece(root,name,cf(x+dx*side,y,z+dz),v(w,h,d),col,mat,solid)
 end
 if level==1 then
  root=model(D.root,plans[q.kind].." "..q.index);D.lots[q.index]=root
  if side<0 then
   local axis=lane(q.index)
   if q.index>1 and (q.index-1)%12==0 then
    carve(axis-48,20,654,112,22,16)
    piece(root,"Crosscut",cf(axis-48,11,654),v(111,2,15),slate,mm.Slate,true)
    for off=12,92,20 do light(root,v(axis-off,16,649),glow) end
    label(piece(root,"Marker",cf(axis,19,648),v(7,2,.6),oak),"Gallery "..math.ceil(q.index/12))
   end
   carve(axis,20,z-16,16,22,40)
   piece(root,"Processional road",cf(axis,11,z-16),v(15,2,38),slate,mm.Slate,true)
   light(root,v(axis+5,16,z-9),glow)
  end
  carve(x-side*4,20,z,32,22,30)
  block("Plinth",-4,11,0,31,2,29,stone,mm.Cobblestone,true)
  block("Threshold",-9,12.12,0,5,.23,5,tint,mm.Fabric)
  for _,a in ipairs({-1,1}) do
   block("Survey marker",-10,13,a*5,.6,2,.6,brass,mm.Metal)
  end
  light(root,v(x-side*10,16,z+5),glow)
 elseif level==2 then
  for _,a in ipairs({-1,1}) do
   for _,b in ipairs({-1,1}) do
    block("Salt pier",a*8,16,b*9,1.35,8,1.35,stone,mm.Slate,true)
    block("Copper band",a*8,19,b*9,1.55,.7,1.55,brass,mm.Metal)
   end
   block("Crossbeam",a*8,20,0,1,1,20,oak)
  end
  block("Vault lintel",0,20,0,18,1,1,oak)
 else
  local sign=block("Inscription",-9,19.5,0,.6,1.3,7,tint,mm.Fabric)
  label(sign,plans[q.kind].."   /   "..D.state.folk[q.builder].name)
  light(root,v(x,18,z),glow)
  if q.kind=="plantTerrace" then
   for a=-1,1 do
    block("Raised bed",0,12.5,a*6,12,1,3,oak,mm.Ground,true)
    for b=-2,2 do
     block("Stem",b*2.3,13.8,a*6,.45,1.7,.45,cloth)
     block("Spore cap",b*2.3,14.8,a*6,1.9,1,1.9,colors[3],mm.SmoothPlastic).Shape=Enum.PartType.Ball
    end
   end
  else
   for _,a in ipairs({-1,1}) do
    block("Outer wall",0,16,a*9,16,8,.8,stone,mm.Slate,true)
    block("Entry",-8,16,a*6,.8,8,6,oak,mm.WoodPlanks,true)
    block("Woven panel",-8.5,16,a*6,.24,6,3,tint,mm.Fabric)
    block("Inner bench",2,12.8,a*6,7,1.6,3,oak,mm.Wood,true)
    block("Cloth",2,13.7,a*6,6.7,.3,2.9,tint,mm.Fabric)
    piece(root,"Sloping roof",cf(x,21.6,z+a*5)*ang(a*.30,0,0),v(19,.8,10.75),slate,mm.Slate,true)
   end
   block("Rear wall",8,16,0,.8,8,18,stone,mm.Slate,true)
   block("Table",4,13.1,0,3,2.2,5,oak,mm.Wood,true)
   if q.kind=="openSchool" then
    for j=-3,3 do
     block("Archive",7.2,16,j*1.8,1,5,1.6,colors[(j+4)%4+1],mm.Wood,true)
    end
   else
    block("Family rug",-2,12.08,0,8,.15,6,tint,mm.Fabric)
   end
  end
 end
end
-- A durable household emblem combines the two parents' colors with the
-- child's own craft. Restore from the family record on the same doorway.
local function paintCrest(i)
 local r=D.state.folk[i]
 if not r.home then return end
 local root=D.lots[r.home];local x,z,side=plot(r.home)
 if not root then return end
 local sign=root:FindFirstChild("Household")
 if sign then sign:Destroy() end
 local kit=model(root,"Household")
 for j,k in ipairs(r.parents) do
  local pos=cf(x-side*8.6,16,z+(j==1 and -5 or 5))
  piece(kit,"Parent seal",pos*ang(.785,0,0),v(.4,1.45,1.45),colors[(k-1)%4+1],mm.Metal)
 end
 local seal=piece(kit,"House seal",cf(x-side*8.75,17.8,z)*ang(.785,0,0),v(.3,1.2,1.2),r.craft and customs[r.craft].tint or brass,mm.Metal)
 label(seal,r.name.."   /   "..r.role,26)
 local board=root:FindFirstChild("Inscription")
 if board then
  local g=board:FindFirstChildOfClass("BillboardGui")
  if g then g.Enabled=false end
 end
end
local function crest(i)
 local ok,err=pcall(paintCrest,i)
 if not ok then
  game:GetService("Workspace"):SetAttribute("HKCrestWarning",tostring(err):sub(1,170))
  warn("[HK298] Household decoration skipped "..tostring(err))
 end
end
local function buildingCount(kind)
 if D.counts[kind] then return D.counts[kind] end
 local n=0
 for _,q in ipairs(D.state.ward.lots) do if q.kind==kind and q.stage==3 and not (D.ruin and D.ruin(q.index)) then n=n+1 end end
 D.counts[kind]=n;return n
end
-- A move-in journey reserves only its own vacant chamber, not the materials or another household.
local function homeAvailable(q,actor)
 if not q or q.stage~=3 or q.kind~="raiseHome" or q.owner or q.child or q.due or (D.ruin and D.ruin(q.index)) then return false end
 for i,r in ipairs(D.state.folk) do
  if i~=actor and (r.home==q.index or (r.trip and r.trip.kind=="settleHome" and r.trip.house==q.index)) then return false end
 end
 return true
end
local function vacant(actor)
 for _,q in ipairs(D.state.ward.lots) do if homeAvailable(q,actor) then return q end end
end
function D.housing()
 local s=D.state;local out={unhoused=0,damaged=0,vacant=0,reserved=0,moving=0}
 local claimed={}
 for _,r in ipairs(s.folk) do
  if not r.home then out.unhoused+=1;if r.trip and r.trip.kind=="settleHome" then out.moving+=1 end
  elseif D.ruin and D.ruin(r.home) then out.damaged+=1 end
  if r.home then claimed[r.home]=true end
  if r.trip and r.trip.kind=="settleHome" and r.trip.house then claimed[r.trip.house]=true end
 end
 -- One pass over the population and one over the lots, rather than a
 -- population scan for every vacant candidate on every council review.
 for _,q in ipairs(s.ward.lots) do
  if q.stage==3 and q.kind=="raiseHome" and not q.owner and not q.child and not q.due and not claimed[q.index] and not (D.ruin and D.ruin(q.index)) then out.vacant+=1
  elseif q.kind=="raiseHome" and q.due then out.reserved+=1 end
 end
 return out
end
local function related(a,b)
 if a==b or a.line[b.name] or b.line[a.name] then return true end
 for key in pairs(a.line) do if b.line[key] then return true end end
 return false
end
local function ready(r)
 return r.adult and not r.partner
end
local function candidate(p,tick)
 local r=p.soul;local best,score
 if not ready(r) then return end
 for j,o in ipairs(D.state.folk) do
  if ready(o) and not related(r,o) then
   local value=(o.offer==p.index and o.expires>=tick and 10 or 0)+((r.nature+o.nature)%7)*.24+(r.role~=o.role and 1 or 0)
   if not score or value>score then score=value;best=j end
  end
 end
 return best
end
local function household(p,j,tick)
 local r=p.soul;local o=D.state.folk[j]
 if not o or not ready(r) or not ready(o) or related(r,o) then return false end
 r.offer=j;r.expires=tick+340
 remember(p,tick,"invitation","I invited "..o.name.." to share a household.")
 remember(D.people[j],tick,"invitation",r.name.." sent a household invitation.")
 if o.offer==p.index and o.expires>=tick then
  r.partner=j;o.partner=p.index;r.offer=nil;o.offer=nil
  local text=r.name.." and "..o.name.." agreed to share a household."
  remember(p,tick,"household",text);remember(D.people[j],tick,"household",text)
  news(tick,text)
 end
 return true
end
-- A new dependent must leave enough food for a shared meal. Existing
-- reservations are prepaid. Larger settlements need working gardens.
local function foodReserve(s)
 return math.max(1,math.ceil((#s.folk+s.ward.expected)*.75))
end
local function terraceDemand(s)
 return math.max(1,math.ceil((#s.folk+s.ward.expected+1)/3))
end
-- Existing residents have first claim on the available housing stock. A
-- move-in already reserves its chamber, so it is not counted twice.
local function spareFamilyHome()
 local h=D.housing()
 return h.vacant>math.max(0,h.unhoused-h.moving)
end
local function canPlan(r,tick)
 local s=D.state;local o=r.partner and s.folk[r.partner]
 return o and o.adult and r.adult and o.partner and s.folk[o.partner]==r and not related(r,o)
  and not r.expecting and not o.expecting and tick>=r.retry and tick>=o.retry
  and tick>=(r.holdUntil or 0) and tick>=(o.holdUntil or 0)
  and s.food>=foodReserve(s)+3 and spareFamilyHome()
end
local function planChild(p,tick)
 local s=D.state;local r=p.soul
 if not canPlan(r,tick) then return false end
 local o=s.folk[r.partner]
 r.wish=tick+300
 remember(p,tick,"family","I proposed raising a child with "..o.name..".")
 if o.wish and o.wish>=tick then
  local home=vacant()
  s.food=s.food-3;s.ward.expected=s.ward.expected+1
  r.wish=nil;o.wish=nil;r.expecting=home.index;o.expecting=home.index
  home.owner=p.index;home.other=r.partner;home.due=tick+80
  news(tick,r.name.." and "..o.name.." reserved a home and three food for a child.")
 end
 return true
end
local function birth(q,tick)
 local s=D.state
 local a,b=s.folk[q.owner],s.folk[q.other]
 local name=childName(#s.folk-3)
 local r={name=name,identityKey="varkesh:"..name,role="young learner",adult=false,born=tick,home=q.index,parents={q.owner,q.other},
  memory={},spark={},mode="At home",cargo=0,salt=0,journeys=0,decisions=0,next=tick+10,contacts={},line={[a.name]=true,[b.name]=true},
  practice={0,0,0,0},children={},nature=(a.nature*3+b.nature*7+tick)%97,retry=0,lessons=0}
 for _,o in ipairs({a,b}) do
  for k in pairs(o.line) do r.line[k]=true end
  o.children[#o.children+1]=#s.folk+1;o.expecting=nil;o.retry=tick+400+math.min(1200,#o.children*80)
 end
 for k=1,3 do r.contacts[k]={opinion=0} end
 q.due=nil;q.child=#s.folk+1;s.ward.expected=s.ward.expected-1
 table.insert(s.folk,r)
 K.bind(q.child,tick);crest(q.child)
 local text=name.." was born to "..a.name.." and "..b.name.." in house "..q.index.."."
 for _,i in ipairs({q.child,q.owner,q.other}) do remember(D.people[i],tick,"birth",text) end
 news(tick,text)
end
local function learn(p,tick)
 local r=p.soul;local s=D.state
 if r.adult or tick-(r.lessonAt or -100)<(buildingCount("openSchool")>0 and 30 or 55) then return false end
 local mentor=D.people[r.parents[1+r.lessons%2]]
 if mentor.soul.trip then mentor=D.people[r.parents[2-r.lessons%2]] end
 if mentor.soul.trip then return false end
 local best=1
 for i=2,4 do if mentor.soul.practice[i]>mentor.soul.practice[best] then best=i end end
 r.lessonAt=tick;r.lessons=r.lessons+1;r.practice[best]=r.practice[best]+1
 remember(p,tick,"lesson",mentor.name.." taught me "..({"stonework","cultivation","exchange","storytelling"})[best]..".")
 remember(mentor,tick,"teaching","Shared a craft with "..r.name..".")
 practice(mentor,4,tick)
 return true
end
local function settle(p,tick)
 local r=p.soul;local s=D.state;local w=s.ward
 if not r.adult then
  if not r.trip and tick-r.born>=65 and tick-(r.lessonAt or -100)>=70 and not (D.brain and D.brain.waitingFor and D.brain.waitingFor(p)) then learn(p,tick) end
  local maturity=420-60*buildingCount("openSchool")-(w.customs[4].since and 40 or 0)
  if not r.trip and tick-r.born>=maturity and (r.lessons>=2 or tick-r.born>=600) then
   local best=1
   for i=2,4 do if r.practice[i]>r.practice[best] then best=i end end
   r.adult=true;r.craft=best;r.role=({"stonewright","gardener","salt broker","story keeper"})[best]
   crest(p.index);p.model:ScaleTo(1.45);p.previous=nil;p.bodyEpoch=2
   remember(p,tick,"adulthood","I took up the work of a "..r.role..".")
   news(tick,r.name.." joined the adults as a "..r.role..".")
  end
  return
 end
 -- Private social decisions may continue between model turns. Mutual choices
 -- are required. Intentions expire and no player command can assign a mate.
 if r.trip or (D.brain and D.brain.waitingFor and D.brain.waitingFor(p)) or tick<(r.socialAt or 0) or tick<(r.holdUntil or 0) then return end
 r.socialAt=tick+32+(r.nature%19)
 if p.needs.hunger<.28 or p.needs.energy<.25 then return end
 if not r.partner then
  local j=candidate(p,tick)
  if j and (r.offer~=j or r.expires<tick) and (r.nature+math.floor(tick/40))%5~=0 then household(p,j,tick) end
 elseif tick>=(r.holdUntil or 0) and canPlan(r,tick) and (not r.wish or r.wish<tick) and (r.nature+math.floor(tick/50))%4~=0 then
  planChild(p,tick)
 end
end
local function civicOffers(p,options,tick)
 local r,s=p.soul,D.state;local w=s.ward
 if not r.adult then
  if tick-r.born>=60 and tick-(r.lessonAt or -100)>=(buildingCount("openSchool")>0 and 30 or 55) and (not s.folk[r.parents[1]].trip or not s.folk[r.parents[2]].trip) then
   options[#options+1]={type="learnCraft",role="take a lesson at home",weight=3}
  end
  return
 end
 if #r.children>0 and tick>=(r.visitAfter or 0) then
  for n=1,#r.children do
   local idx=r.children[1+((r.visits or 0)+n-1)%#r.children]
   local child=s.folk[idx]
   if not child.trip and child.home and child.adult then
    options[#options+1]={type="visitFamily",kind=child.name,peerIndex=idx,role="exchange memories at their home",weight=1.6}
    break
   end
  end
 end
 local j=candidate(p,tick)
 if tick<(r.holdUntil or 0) then j=nil end
 if j and (not r.offer or r.expires<tick or r.offer~=j) then
  options[#options+1]={type="inviteKin",kind=s.folk[j].name,peerIndex=j,weight=2.1}
 elseif tick>=(r.holdUntil or 0) and canPlan(r,tick) and (not r.wish or r.wish<tick) then
  options[#options+1]={type="raiseChild",kind=s.folk[r.partner].name,weight=3}
 end
 if not r.expecting and (r.offer or r.wish or r.partner) then
  options[#options+1]={type="deferFamily",role="postpone invitations or parenthood",weight=.3}
 end
 -- Founders can voluntarily occupy an existing chamber instead of building forever for unborn children.
 if not r.home then
  local q=vacant(p.index)
  if q then options[#options+1]={type="settleHome",kind="Hearth house "..q.index,homeIndex=q.index,role="move into an unclaimed finished chamber",weight=7} end
 end
 if s.salt>=2 and not w.active then
  local function propose(kind,priority)
   options[#options+1]={type=kind,kind=plans[kind].." "..(#w.lots+1),item="two salt blocks",weight=priority}
  end
  local housing=D.housing()
  local need=math.max(0,housing.unhoused-housing.moving)
  if housing.vacant<need then propose("raiseHome",7)
  elseif need==0 and housing.vacant==0 then propose("raiseHome",5) end
  if buildingCount("plantTerrace")<terraceDemand(s) then
   propose("plantTerrace",s.food<foodReserve(s)+3 and #s.folk>4 and 6 or 4)
  end
  if buildingCount("openSchool")==0 then propose("openSchool",#s.folk>4 and 3 or .75) end
 end
end
local function workSite(p,m,tick)
 local w=D.state.ward;local q=w.lots[m.site]
 assert(q.builder==p.index and w.active==q.index,"Builder and work site diverged")
 if not q.arrival then q.arrival=tick end
 local age=tick-q.arrival
 local pace=w.customs[1].since and 16 or 22
 local nextLevel=age>=pace*2 and 3 or age>=pace and 2 or 1
 while q.stage<nextLevel do
  q.stage=q.stage+1;erect(q,q.stage)
  if q.stage==1 then news(tick,p.name.." cut a new chamber for "..plans[q.kind]..".") end
 end
 if q.stage==3 then
  if D.steward then D.steward.advance(4,q.kind,tick,p.identityKey) end
  w.active=nil;D.counts[q.kind]=nil;q.finished=tick;m.returning=true;m.success=true
  remember(p,tick,"build","Completed "..plans[q.kind].." "..q.index..".")
  news(tick,p.name.." completed "..plans[q.kind].." "..q.index..".")
  practice(p,1,tick)
  if q.kind=="plantTerrace" then D.state.garden=D.state.garden+4 end
 end
end
function K.upgrade(s,tick)
 if s.version==2 then
  s.version=3;s.ward={lots={},customs={},history={},expected=0,calendar=tick+300}
  for i=1,4 do s.ward.customs[i]={count=0,voices=0,witnesses={}} end
  for i,r in ipairs(s.folk) do
   r.adult=true;r.parents={};r.children={};r.line={};r.practice={0,0,0,0};r.nature=(i*31+13)%97
   r.retry=0;r.socialAt=tick+50+i*3;r.localAt=tick+35+i*7;r.lessons=0
  end
 end
 assert(s.version==3 and #s.folk>=4 and type(s.ward.lots)=="table","Invalid Lantern Ward")
 D.lots={};D.counts={}
 for _,q in ipairs(s.ward.lots) do for level=1,q.stage do erect(q,level) end end
 for i,r in ipairs(s.folk) do if r.home then crest(i) end end
 for i,h in ipairs(s.ward.customs) do if h.since then rite(i,tick) end end
end
function K.cycle(tick)
 local s=D.state;local w=s.ward
 for _,q in ipairs(w.lots) do if q.due and tick>=q.due then birth(q,tick) end end
 if tick>=w.calendar then
  w.calendar=tick+300
  if w.customs[2].since and s.food>#s.folk+2 then
   s.food=s.food-2
   for _,p in ipairs(D.people) do if not p.councilDuty and not p.soul.trip and not p.soul.dig then
    p.needs.hunger=math.min(1,p.needs.hunger+.25);p.soul.hunger=p.needs.hunger
    remember(p,tick,"feast","We gathered for Seed Supper.")
   end end
   news(tick,"The Hall shared two pantry portions at Seed Supper.")
  end
 end
 for _,p in ipairs(D.people) do if not p.councilDuty and not p.soul.dig then settle(p,tick) end end
end
function K.brief(r,tick)
 local s=D.state;local w=s.ward;local names,children,festivals={},{},{}
 for _,i in ipairs(r.parents) do names[#names+1]=s.folk[i].name end
 for i=math.max(1,#r.children-5),#r.children do children[#children+1]=s.folk[r.children[i]].name end
 for i,h in ipairs(w.customs) do if h.since then festivals[#festivals+1]=customs[i].name end end
 local q=w.active and w.lots[w.active]
 return {heard=r.heard and table.clone(r.heard),lastFamilyVisit=r.lastVisit and table.clone(r.lastVisit),practice=table.clone(r.practice),stage=r.adult and "adult" or "young",born=r.born,home=r.home,parents=names,children=children,childCount=#r.children,partner=r.partner and s.folk[r.partner].name,
  invitation=r.offer and r.expires>=tick and s.folk[r.offer].name,expecting=r.expecting,lessons=r.lessons,traditions=festivals,
  population=#s.folk,foodNeeded=foodReserve(s)+3,homes=buildingCount("raiseHome"),housing=D.housing(),terraces=buildingCount("plantTerrace"),schools=buildingCount("openSchool"),
  project=q and plans[q.kind],builder=q and s.folk[q.builder].name,phase=q and q.stage}
end
function K.public(tick)
 local w=D.state.ward;local rows={}
 for i,h in ipairs(w.customs) do
  rows[i]={title=customs[i].name,detail=customs[i].effect,count=h.count,voices=h.voices,since=h.since}
 end
 local history={}
 for i=1,math.min(5,#w.history) do history[i]=w.history[i] end
 local n=math.max(1,#w.lots);local x,z=plot(n)
 local q=w.lots[n]
 if q and q.stage==0 then n=math.max(1,n-1);x,z=plot(n) end
 local reserve=foodReserve(D.state)+3
 local cause=not vacant() and "Waiting for a home" or D.state.food<reserve and "Building food reserves" or "Family plans possible"
 return {rituals=rows,history=history,expected=w.expected,plots=#w.lots,guide=v(lane(n),14,D.lots[n] and z or 654),tick=tick,
  threshold=reserve,reason=cause}
end

function K.start(p,o,tick)
 local r,s=p.soul,D.state;local w=s.ward;local m=r.trip
 if plans[o.type] then
  local q={index=#w.lots+1,builder=p.index,stage=0,kind=o.type,at=tick}
  w.lots[q.index]=q;w.active=q.index;m.site=q.index;s.salt=s.salt-2
  news(tick,p.name.." chose "..plans[o.type].." "..q.index.." and set aside two blocks.")
 elseif o.type=="settleHome" then
  m.house=o.homeIndex
 elseif o.type=="visitFamily" then
  m.peer=o.peerIndex;m.house=s.folk[m.peer].home;r.visitAfter=tick+560;r.visits=(r.visits or 0)+1
 elseif o.type=="inviteKin" then m.atHome=true;m.success=household(p,o.peerIndex,tick)
 elseif o.type=="raiseChild" then m.atHome=true;m.success=planChild(p,tick)
 elseif o.type=="learnCraft" then m.atHome=true;m.success=learn(p,tick)
 elseif o.type=="deferFamily" then
  m.atHome=true;m.success=true;r.offer=nil;r.wish=nil;r.holdUntil=tick+200
  remember(p,tick,"family","I decided to wait before making a family commitment.")
 end
end
function K.localChoice(p,options)
 local s=D.state;local busy={}
 for _,r in ipairs(s.folk) do if r.trip then busy[r.trip.kind]=true end end
 local best,weight=nil,0
 for _,o in ipairs(options) do
  local score=0
  if plans[o.type] or o.type=="settleHome" then score=o.weight
  elseif o.type=="quarrySalt" and s.salt<2 then score=4
  elseif o.type=="visitFamily" then score=1
  elseif o.type=="tendGarden" and s.food<#s.folk+6 then score=s.food<3 and 6 or 3.5
  elseif o.type=="forageGrove" and s.food<3 and s.garden==0 then score=3
  end
  local advice=D.charter and D.charter.veil.advice(4,D.now)
  if advice and score>0 then
   local topic=({quarrySalt="Works",tradeSalt="Works",openSchool="Works",keepWatch="Repairs",raiseHome="Homes",settleHome="Homes",tendGarden="Fields",plantTerrace="Fields",forageGrove="Fields"})[o.type]
   if topic==advice.priority then score=score+1.5 end
  end
  if score>0 then
   if o.type=="tendGarden" or o.type=="quarrySalt" then score=math.max(score,o.weight or 0) end
   local r=p.soul
   if (r.craft==1 and (plans[o.type] or o.type=="quarrySalt")) or (r.craft==2 and o.type=="tendGarden") or (r.craft==4 and o.type=="visitFamily") then score=score*1.3 end
  end
  if D.brain and D.brain.resident then
   if o.type=="tradeSalt" and s.salt>2 and s.food<#s.folk+10 then score=o.weight end
   if o.type=="raidStore" and s.food==0 and s.salt==0 and p.soul.contacts[o.destination].opinion<0 then score=o.weight end
   if o.type=="learnCraft" or o.type=="inviteKin" or o.type=="raiseChild" then score=o.weight or 1 end
   if o.type=="keepWatch" then score=.25 end
   if score>0 then score=score*D.brain.resident.factor(p,o,D.now or 0) end
  end
  if not busy[o.type] and score>weight then best=o;weight=score end
 end
 return best
end
local function homePose(p)
 if p.soul.home then local x,z,side=plot(p.soul.home);return v(x-side*11,12,z) end
 local row=roster[p.index]
 return v(row[4],28,row[5])
end
D.councilHome=homePose
local function phasePoint(p,tick)
 local r=p.soul;local m=r.trip
 if r.dig then return v(r.dig.x,r.dig.y,r.dig.z) end
 if not m then return homePose(p) end
 local home=homePose(p)
 local x=8+((p.index-1)%4-1.5)*1.8
 local points={home}
 local function via(u,y,z) table.insert(points,v(u,y,z)) end
 local outside
 local lower=m.house or m.site or m.kind=="quarrySalt" or m.kind=="tendGarden"
 if r.home then
  local axis=lane(r.home);via(axis,12,home.Z);via(axis,12,654);via(8,12,654)
  if not lower then via(-72,12,654);via(-72,12,575);via(-72,28,527);via(-72,28,516) end
 else
  via(home.X,28,516)
  if lower then
   local u=m.kind=="tendGarden" and 88 or -72
   via(u,28,516);via(u,28,527);via(u,12,575);via(u,12,654)
   if m.site or m.house then via(8,12,654) end
  end
 end
 if m.house then
  local u,z,side=plot(m.house);via(lane(m.house),12,654);via(lane(m.house),12,z);via(u-side*(m.kind=="settleHome" and 11 or 13),12,z)
 elseif m.site then
  local _,z,side=plot(m.site)
  local axis=lane(m.site)
  if m.site>1 and (m.site-1)%12==0 then via(axis-96,12,654)
  else via(axis,12,654);via(axis,12,side<0 and z-30 or z) end
 elseif lower then
  if r.home then via(m.kind=="tendGarden" and 88 or -72,12,654) end
 else
  table.insert(points,v(x,28,516));table.insert(points,v(x,28,484))
  table.insert(points,v(x,56,420));outside=#points
  if m.target~=1 then table.insert(points,v(x,52,301)) end
  if m.target>0 then
   if m.target==1 then
    via(157,64,416);via(218,53,791)
   else
    table.insert(points,v(x,43,150));table.insert(points,v(x,43,94));table.insert(points,v(x,52,32))
   end
   local goal=D.river.towns[m.target].center
   local side=m.target==2 and 1 or -1
   table.insert(points,goal+v(125*side,0,16))
   table.insert(points,goal+v(0,0,16))
   table.insert(points,goal+v(0,0,6))
  end
 end
 local left=m.distance;local pos=home
 for i=2,#points do
  local a,b=points[i-1],points[i];local span=(b-a).Magnitude
  if left<span then
   pos=a+(b-a)*(left/span)
   if outside and i>outside then
    local y=math.max(40,D.geo.heightAt(pos.X,pos.Z))
    if math.abs(pos.X-8)<5 and pos.Z>=94 and pos.Z<=148 then y=math.max(y,42.65) end
    if m.target>0 then
     local land=D.river.towns[m.target].center
     if math.max(math.abs(pos.X-land.X),math.abs(pos.Z-land.Z))<111 then y=land.Y end
    end
    pos=v(pos.X,y,pos.Z)
   end
   return pos,false
  end
  left=left-span;pos=b
 end
 return pos,true,left
end
local function renderPerson(p,tick)
 local pos=phasePoint(p,tick)+v(0,p.soul.adult and 2.13 or 1.47,0)
 if p.previous and (pos-p.previous).Magnitude<.001 then return end
 local d=p.previous and pos-p.previous or v(0,0,-1)
 if d.X*d.X+d.Z*d.Z<.001 then d=v(0,0,-1) end
 local goal=CFrame.lookAt(pos,pos+v(d.X,0,d.Z))
 if not p.previous or (pos-p.previous).Magnitude>18 then
  p.motion=nil;p.model:PivotTo(goal)
 else
  -- Glide for as long as the last step really took, so walkers do not pause between steps.
  local now=os.clock();local span=math.clamp(now-(p.lastStep or now-.4),.2,1);p.lastStep=now
  p.motion={from=p.model.PrimaryPart.CFrame,to=goal,start=now,span=span,distance=(pos-p.previous).Magnitude}
 end
 p.previous=pos
end
function D.animate()
 local now=os.clock()
 for _,p in ipairs(D.people) do
  local a=p.motion
  if a and p.model.Parent then
   local t=math.min(1,(now-a.start)/(a.span or .4))
   local phase=(p.stride or 0)+a.distance*t*1.4
   local scale=p.soul.adult and 1.45 or 1
   local walk=t==1 and 0 or math.sin(phase)
   local base=a.from:Lerp(a.to,t)*cf(0,.14*math.abs(walk),0)
   p.model:PivotTo(base)
   for _,d in ipairs({-1,1}) do
    local side=d<0 and "Left" or "Right"
    p.model:FindFirstChild(side.." sleeve").CFrame=base*cf(.97*d*scale,.56*scale,0)*ang(walk*d*.55,0,0)*cf(0,-.62*scale,0)
    p.model:FindFirstChild(side.." boot").CFrame=base*cf(.4*d*scale,-.57*scale,0)*ang(-walk*d*.81,0,0)*cf(0,-.46*scale,-.05)
   end
   if t==1 then p.stride=phase%(math.pi*2);p.motion=nil end
  end
 end
end
function K.bind(i,tick)
 local r=D.state.folk[i];local name=roster[i] and roster[i][1] or childName(i-4)
 assert(r.name==name and r.identityKey=="varkesh:"..r.name and r.salt>=0 and r.cargo>=0,"Invalid Hall resident")
 X.inherit(r)
 local p={index=i,soul=r,spark=r.spark,name=r.name,identityKey=r.identityKey,model=goblin(r.name,colors[(i-1)%4+1],r.tone),settlementId="varkesh",alive=true,
   bodyEpoch=r.born and (r.adult and 2 or 1) or 0,needs={hunger=r.hunger or .86,energy=r.energy or .96,warmth=.94},sparkState=function(self)return self.spark end}
 p.model:ScaleTo(r.adult and 1.45 or 1)
 p.snapshot=D.observe;D.people[i]=p;renderPerson(p,tick)
end
local function defended(i)
 local s=D.river.state
 if s.projects[i].lit then return true end
 for _,e in ipairs(s.edges) do if (e.a==i or e.b==i) and e.status=="Allied" then return true end end
 return false
end
function D.observe(p,tick)
 local r,s=p.soul,D.state
 local memory,contacts={},{}
 for k=math.max(1,#r.memory-7),#r.memory do memory[#memory+1]=table.clone(r.memory[k]) end
 for i,t in ipairs(D.river.towns) do
  local o=r.contacts[i]
  contacts[i]={name=t.name,opinion=o.opinion,lastVisit=o.at,observedFood=o.food,observedDefense=o.defense,lastResult=o.result,tradeRetry=o.tradeRetry}
 end
 local g=r.spark.genesis or {}
 return {name=p.name,identity=p.identityKey,tick=tick,activity=r.mode,needs=table.clone(p.needs),
  ownInventory={food=r.cargo,salt=r.salt},storedInventory={},skills={journeys=r.journeys},traits={calling=r.role},
  lastDecision=g.lastDecision and table.clone(g.lastDecision),lastOutcome=g.lastOutcome and table.clone(g.lastOutcome),
  perspective={intention=g.intention and table.clone(g.intention)},hall={people="Varkesh",role=r.role,family=K.brief(r,tick),aspiration=roster[p.index] and roster[p.index][3] or (r.adult and "Develop my own craft as a "..r.role or "Learn from my parents and discover a calling."),pantry=s.food,salt=s.salt,grove=s.fruit,garden=s.garden,trust=s.trust,
   memory=memory,contacts=contacts,latestNotice=s.last,priorReason=r.reason or "No prior reflection"}}
end
local function buyer(i)
 return D.charter and D.charter.life and D.charter.life.packs.saltBuyer(i)
end
function D.offers(p)
 local r,s=p.soul,D.state
 local a={{type="keepWatch",role="rest and watch the Hall of Salt",weight=.5}}
 civicOffers(p,a,D.now or 0);if not r.adult then return a end
 if s.fruit>0 then a[#a+1]={type="forageGrove",item="fruit",weight=(p.index==1 or r.craft==2) and 3 or 1} end
 if s.salt<24 then a[#a+1]={type="quarrySalt",item="salt",weight=(p.index==4 or r.craft==1) and 2 or 1} end
 if s.garden>0 then a[#a+1]={type="tendGarden",item="food",weight=r.craft==2 and 2 or 1.2} end
 for i,t in ipairs(D.river.towns) do
  local o=r.contacts[i].opinion
  if s.salt>2 and buyer(i) and (D.now or 0)>=(r.contacts[i].tradeRetry or 0) then a[#a+1]={type="tradeSalt",kind=t.name,destination=i,item="salt for food",weight=(r.craft==3 and 2 or 1.5)+o*.12} end
  if not (i==1 and s.trust>=2) then a[#a+1]={type="raidStore",kind=t.name,destination=i,item="food",weight=1-o*.1} end
 end
 if D.steward then D.steward.bias(p,a,D.now or 0) end
 return a
end
local function visit(p,m,tick)
 local r,s=p.soul,D.state;local summary
 if m.kind=="settleHome" then
  local q=s.ward.lots[m.house]
  if not r.home and homeAvailable(q,p.index) then
   -- This runs only at the existing route's actual simulated endpoint, identical to homePose.
   q.owner=p.index;r.home=q.index;m.success=true;m.atHome=true;m.distance=0;m.started=tick
   crest(p.index);remember(p,tick,"home","I moved into Hearth house "..q.index..".")
   news(tick,p.name.." occupied Hearth house "..q.index..".")
   if D.steward then D.steward.advance(4,"settleHome",tick,p.identityKey) end
  else m.success=false;m.returning=true;r.mode="Returning";remember(p,tick,"home","The chamber was no longer available; I returned without claiming it.") end
  return
 elseif m.kind=="visitFamily" then
  local child=D.people[m.peer]
  if not child.soul.trip then
   local o=child.soul
   -- Carry one firsthand recollection. Hearsay is labelled and never added
   -- to the recipient's own contact or stock records.
   local best
   for i,c in ipairs(r.contacts) do
    if c.at and (not best or c.at>r.contacts[best].at) then best=i end
   end
   local lesson=best and r.contacts[best].result or (r.name.." remembers the day "..child.name.." joined the household in house "..m.house..".")
   remember(child,tick,"familyStory",r.name.." told me: "..lesson)
   r.lastVisit={relative=o.name,role=o.role,tick=tick}
   o.heard={from=r.name,tick=tick,story=lesson}
   summary="Visited "..child.name.." at home and learned about their work as a "..o.role.."."
   practice(p,4,tick);m.success=true
  else summary=child.name.." was away when I reached house "..m.house..".";m.success=false end
  r.mode="Returning";m.returning=true;remember(p,tick,"familyVisit",summary);return
 elseif m.kind=="forageGrove" then
  r.cargo=math.min(2,s.fruit);s.fruit=s.fruit-r.cargo;summary="Gathered "..r.cargo.." fruit."
 elseif m.kind=="tendGarden" then
  r.cargo=math.min(s.ward.customs[2].since and 5 or 4,s.garden);s.garden=s.garden-r.cargo;summary="Collected "..r.cargo.." food underground."
 elseif m.kind=="quarrySalt" then r.salt=2;summary="Cut two blocks of salt."
 else
  local i=m.target;local t=D.river.towns[i];local q=t.pool
  local o=r.contacts[i];o.at=tick;o.food=q.food;o.defense=defended(i)
  if m.kind=="tradeSalt" then
   if r.salt==1 and buyer(i) and D.charter.life.packs.barter(i,p.name,tick) then
    r.salt=0;r.cargo=1
    summary=t.name.." exchanged food for salt stone.";o.tradeRetry=nil;o.opinion=math.min(5,o.opinion+(s.ward.customs[3].since and 2 or 1))
   else summary=t.name.." declined the exchange. Salt retained.";o.tradeRetry=tick+900 end
  elseif i==1 and s.trust>=2 then summary="Honored the new truce at The Fork."
  elseif o.defense then summary=t.name.." repelled the raid.";o.opinion=math.max(-5,o.opinion-1)
  elseif q.food>0 then q.food=q.food-1;r.cargo=1;if D.river.hit then D.river.hit(i,tick) end;summary="Took one food from "..t.name..".";o.opinion=math.max(-5,o.opinion-1)
  else summary=t.name.." had no food to take." end
  o.result=summary
  local news=D.river.state.news[i]
  table.insert(news,1,{tick=tick,text=p.name.." • "..summary});if #news>24 then table.remove(news) end
  D.river.refresh();D.river.record(p.name.." • "..summary)
 end
 if m.kind=="quarrySalt" then practice(p,1,tick)
 elseif r.cargo>0 and m.kind=="tradeSalt" then practice(p,3,tick)
 elseif r.cargo>0 and (m.kind=="forageGrove" or m.kind=="tendGarden") then practice(p,2,tick) end
 m.success=r.cargo>0 or (m.kind=="quarrySalt" and r.salt>0)
 if m.success and m.kind~="tradeSalt" and m.kind~="quarrySalt" and m.kind~="tendGarden" and D.steward then D.steward.advance(4,m.kind,tick,p.identityKey) end
 m.returning=true;r.mode="Returning";remember(p,tick,m.kind,summary);record(tick,p.name.." • "..summary)
end
local function finish(p,tick,success)
 local r=p.soul;local s=D.state
 s.food=s.food+r.cargo;s.salt=s.salt+r.salt
 if success then
  X.practice(p,r.trip.kind)
  if r.trip.kind=="tradeSalt" and r.cargo>0 then s.under.trader=r.name end
 end
 if success and D.steward and ((r.trip.kind=="quarrySalt" and r.salt>0) or (r.trip.kind=="tendGarden" and r.cargo>0)) then D.steward.advance(4,r.trip.kind,tick,p.identityKey) end
 if success and r.trip.kind=="tradeSalt" and r.cargo>0 and D.steward and D.charter then
  local h=D.charter.state.works[4]
  h.lastExchange={actor=p.identityKey,worker=p.name,partner=r.trip.target,units=r.cargo,goods="salt",paid="food",tick=tick,departed=r.trip.started,trace=r.trip.orderTrace}
  h.returnedGoods=(h.returnedGoods or 0)+r.cargo
  if r.trip.orderTrace then D.steward.advance(4,"tradeSalt",tick,p.identityKey,r.trip.target,r.trip.orderTrace) end
 end
 if not r.trip.atHome then r.journeys=r.journeys+1
 if r.cargo+r.salt>0 or r.trip.target>0 then remember(p,tick,"home","Returned with "..r.cargo.." food and "..r.salt.." salt.") end end
 if D.brain and D.brain.resident then D.brain.resident.finish(p,r.trip,r.trip.kind,success,tick) end
 r.localAt=tick+48
 r.salt=0;r.cargo=0;r.trip=nil;r.mode="At home";r.next=tick+16
 if p.task then
  D.brain.outcome(p,p.task.type,success,tick)
  D.brain.shadowCall("transition",p,p.task,tick,"Hall duty finished",false)
  p.task=nil
 end
end
function D.commit(p,option,id,options,tick)
 local r=p.soul;local b=D.brain
 if r.trip or p.task or tick<r.next then return false end
 local valid=false
 for _,a in ipairs(D.offers(p)) do if a.type==option.type and a.destination==option.destination and a.kind==option.kind and a.peerIndex==option.peerIndex and a.homeIndex==option.homeIndex then valid=true end end
 if not valid then return false end
 local t={type=option.type}
 if id then
 p.task=t
 if not b.attachDecision(p,t,id,t.type,tick) then p.task=nil;return false end
 b.shadowCall("bind",p,t,id,option,options,tick)
 if not b.enterExact(p,t,tick) then b.shadowCall("transition",p,t,tick,"Offer expired",true);p.task=nil;return false end
 b.record(p,t.type,"Exact Varkesh decision",tick,options)
 end
 local dest=option.destination or 0
 r.mode=option.type..(option.kind and " / "..option.kind or "")
 r.lastChoice=tick
 if id then
 r.source="Qwen";r.decisions=r.decisions+1;r.trace=id
 r.reason=b.reflection and b.reflection(p,id) or nil
 else r.source="Local";r.localChoices=(r.localChoices or 0)+1 end
 remember(p,tick,"decision",r.source.." / "..r.mode);record(tick,p.name.." • "..r.mode)
 if t.type=="tradeSalt" then D.state.salt=D.state.salt-1;r.salt=1 end
 r.trip={kind=t.type,target=dest,distance=0,started=tick}
 if t.type=="tradeSalt" and D.steward then
  local job=D.steward.job(4,tick,"tradeSalt")
  if job and (not job.partner or job.partner==dest) then r.trip.orderTrace=job.trace end
 end
 if b and b.resident then b.resident.decision(p,t.type,options,tick);b.resident.begin(p,r.trip,t.type,dest,tick,t.genesisExact and t.genesisExact.entered) end
 K.start(p,option,tick)
 return true
end
local function advance(p,tick,weather)
 local r=p.soul;local m=r.trip
 if r.dig or (not m and X.offer(p,tick,homePose(p))) then
  X.walk(p,tick);renderPerson(p,tick);return
 end
 if m then
  if m.atHome then
   if tick-m.started>=12 then finish(p,tick,m.success) end
  elseif m.kind=="keepWatch" then
   if tick-m.started>=32 then remember(p,tick,"watch","Watched the gate. Pantry now holds "..D.state.food..".");finish(p,tick,true) end
  elseif m.returning then
   m.distance=math.max(0,m.distance-5)
   if m.distance<=0 then finish(p,tick,m.success==true) end
  elseif m.site and m.arrived then workSite(p,m,tick)
  else
   m.distance=m.distance+5
   local _,there,left=phasePoint(p,tick)
   if there then m.distance=m.distance-left;if m.site then m.arrived=true;workSite(p,m,tick) else visit(p,m,tick) end end
  end
  renderPerson(p,tick)
 elseif tick>=r.next and tick%4==(p.index-1)%4 then
  local options=D.offers(p);local choice,id
  if D.steward and r.adult then
   for _,o in ipairs(options) do
    local job=D.steward.job(4,tick,o.type)
    local pool=o.destination and D.river.towns[o.destination] and D.river.towns[o.destination].pool
    if job and (o.type~="tradeSalt" or pool and buyer(o.destination) and (not job.partner or job.partner==o.destination)) then
     local assigned=false
     for _,other in ipairs(D.people) do
      local trip=other.soul.trip
      if trip and trip.kind==o.type then assigned=true;break end
     end
     if not assigned then choice=o;job.worker=p.identityKey;job.workerName=p.name;break end
    end
   end
  end
  local b=D.brain
  if not choice and b and b.enabled() and not workspace:GetAttribute("HeelKawnGenesisDisabled") then
   choice,id=b.advice(p,options,tick,D.letters,weather)
  end
  if choice then D.commit(p,choice,id,options,tick)
  elseif not D.pauseLocal and tick>=(r.localAt or r.next+42) and not (b and b.waitingFor and b.waitingFor(p)) then
   local localChoice=K.localChoice(p,options)
   if localChoice then D.commit(p,localChoice,nil,options,tick) end
  end
 end
end
function D.init(parent,geo,council,saved,tick,brain,letters)
 D.root=model(parent,"The Deep Road");D.geo=geo;D.river=council;D.brain=brain;D.letters=letters
 D.state=saved or {version=1,food=0,fruit=4,trust=0,meal=tick+65,regrow=tick+320,launch=tick-500,contracts=0,log={},last="The Varkesh opened the old salt roads.",at=tick}
 local s=D.state
 assert((s.version==1 or s.version==2 or s.version==3) and s.food>=0,"Unknown Varkesh state")
 if s.version==1 then
  s.food=s.food+(s.carried or 0);s.carried=nil;s.next=nil;s.z=nil;s.version=2
  s.salt=0;s.garden=4;s.sprout=tick+185;s.folk={};s.mode="At home"
  for i,row in ipairs(roster) do
   local r={name=row[1],identityKey="varkesh:"..row[1],role=row[2],memory={},spark={},mode="At home",cargo=0,salt=0,journeys=0,decisions=0,next=tick+i,contacts={}}
   for k=1,3 do r.contacts[k]={opinion=0} end
   s.folk[i]=r
  end
 end
 cave();port();lowerVault()
 D.people={};council.hall=D;D.now=tick
 K.upgrade(s,tick)
 X.init(D)
 for i=1,#s.folk do K.bind(i,tick) end
 draw(tick)
end
function D.step(tick,weather)
 local s=D.state
 D.now=tick;X.step(tick);K.cycle(tick)
 if tick>=s.regrow then s.fruit=4;s.regrow=tick+145 end
 if tick>=s.sprout then
  local beds=buildingCount("plantTerrace")
  s.garden=6+4*beds;s.sprout=tick+95
  s.food=s.food+math.min(math.max(0,math.max(28,#s.folk*3)-s.food),beds*3)
 end
 local away=0
 for _,p in ipairs(D.people) do
  local r=p.soul
  if tick>=s.meal then
   local ate=s.food>0 and p.needs.hunger<.95
   if ate then s.food=s.food-1 end
   r.hunger=math.clamp(p.needs.hunger+(ate and .15 or -.13),.1,1)
   r.energy=math.clamp(p.needs.energy+(r.trip and -.04 or .12),.1,1)
   p.needs.hunger=r.hunger;p.needs.energy=r.energy
  end
  if not p.councilDuty and (r.trip or r.dig or not D.councilCall) then advance(p,tick,weather) end
  if r.trip or r.dig then away=away+1 end
 end
 if tick>=s.meal then s.meal=tick+120 end
 s.mode=away.." on duty";draw(tick)
end
function D.safeDepth(x,z,y) return X.safeDepth(x,z,y) end
function D.caveFloor(x,z,y)
 local floor=X.floor(x,z,y)
 if floor then return floor end
 if y<38 and ((math.abs(x-8)<28 and math.abs(z-598)<27) or (math.abs(x-8)<7 and z>=620 and z<=654)) then return 12 end
 if y>61 then return nil end
 if y<32 and D.state and D.state.ward then
  for _,q in ipairs(D.state.ward.lots) do
   if q.stage>0 then
    local u,w,side=plot(q.index)
    if (math.abs(x-u+side*4)<=15 and math.abs(z-w)<=14) or (math.abs(x-lane(q.index))<7 and z>=654 and z<=w+2) or (math.abs(z-654)<7 and x>=8 and x<=lane(q.index)+7) then return 12 end
   end
  end
 end
 if y<46 then
  if math.abs(z-516)<=8 and math.abs(x-8)<=87 then return 28 end
  for _,u in ipairs({-72,88}) do
   if math.abs(x-u)<=7 and z>=510 and z<649 then return math.clamp(28-(z-527)/3,12,28) end
   if math.abs(x-u)<=20 and math.abs(z-654)<=19 then return 12 end
  end
  if math.abs(z-654)<=7 and math.abs(x-8)<=71 then return 12 end
 end
 if math.abs(x-8)<=9 and z>=420 and z<484 then return 56-(z-420)*29/64 end
 if y<=46 and ((math.abs(x-8)<=15 and z>=480 and z<=543) or (math.abs(x-8)<=51 and math.abs(z-516)<=10) or ((math.abs(x+26)<=17 or math.abs(x-42)<=17) and math.abs(z-516)<=32)) then return 28 end
end
function D.attach(p)
 local head=p.model and p.model:FindFirstChild("Head")
 if not head then return end
 local old=head:FindFirstChild("LineageSign");if old then old:Destroy() end
 local i=p.ancestry;if not i then return end
 local kit=model(head,"LineageSign")
 for _,a in ipairs({-1,1}) do
  local shapes={{.25,.8,.52},{.22,1,.64},{.32,.7,.44},{.94,.26,.42}}
  local d=shapes[i]
  local t=i==4 and .96 or .69
  local sign=piece(kit,names[i],head.CFrame*cf(a*t,i==4 and .15 or .5,.05)*ang(0,.15*a,a*(i==4 and .43 or -.35)),v(d[1],d[2],d[3]),colors[i],mm.SmoothPlastic)
  sign.Massless=true;sign.Anchored=false
  local weld=Instance.new("WeldConstraint");weld.Part0=head;weld.Part1=sign;weld.Parent=sign
 end
end
function D.request(p,cmd,i,tick,locked)
 local s=D.state;local root=p.model and p.model.PrimaryPart;if not root then return end
 local a=p.deepTrade or {silver=0,sales=0,barters=0,stock=0}
 local msg=""
 local cave=(root.Position-v(8,30,526)).Magnitude<=16
 local portNear=(root.Position-v(640,44,481)).Magnitude<=23
 local inv=p.inventory
 if cmd~="view" then
  if locked or p.observerMode or not p.alive or root.Anchored then msg="Resume direct play first."
  elseif cmd=="choose" and names[i] then
   if p.ancestry==i then msg="Already your people."
   elseif p.ancestry and (root.Position-D.river.towns[1].center).Magnitude>22 then msg="Change peoples at The Fork’s store."
   else p.ancestry=i;D.attach(p);msg=names[i].." chosen. All learned skills stay." end
  elseif cmd=="share" or cmd=="sell" then
   if not D.charter or D.charter.state.works[4].labor<8 then msg="The salt market is still being built."
   elseif not cave then msg="Stand at the counter in the underground market."
   elseif cmd=="share" then
    if (inv.berries or 0)<2 then msg="Bring two red berries."
    else inv.berries=inv.berries-2;s.food=s.food+2;s.trust=math.min(6,s.trust+1);
     for _,friend in ipairs(D.people) do if not friend.soul.trip then remember(friend,tick,"gift","A traveler brought two berries to our hall.") end end;a.barters=a.barters+1;a.silver=a.silver+2
     msg="Two berries delivered. Earned two silver and one trust.";record(tick,"Two berries arrived at the salt market.") end
   elseif (inv.stone or 0)<2 then msg="Bring two stone to sell."
   else inv.stone=inv.stone-2;s.salt=s.salt+2;a.silver=a.silver+3;p:gainSkill("trading",1);msg="Sold two stone for three silver." end
  elseif not D.yard.Parent then msg="The Varkesh need a completed hall and their first salt exchange to open Reedwater."
  elseif not portNear then msg="Visit the Reedwater boatyard first."
  elseif cmd=="frame" then
   if a.stock>=1 then msg="Finish your current hull first."
   elseif (inv.wood or 0)<3 or (inv.stone or 0)<1 then msg="Bring three wood and one stone."
   else inv.wood=inv.wood-3;inv.stone=inv.stone-1;a.stock=1;p:gainSkill("building",2);msg="Hull framed. Fit a mast and rigging." end
  elseif cmd=="fit" then
   if a.stock~=1 then msg="Frame a hull first."
   elseif (inv.wood or 0)<1 or (inv.fiber or 0)<1 and a.silver<2 then msg="Need one wood plus one fiber or two silver."
   else inv.wood=inv.wood-1;if (inv.fiber or 0)>0 then inv.fiber=inv.fiber-1 else a.silver=a.silver-2 end
    a.stock=2;p:gainSkill("tooling",2);msg="Sail fitted. Ready for sale." end
  elseif cmd=="launch" then
   if a.stock~=2 then msg="Finish the skiff first."
   elseif tick-s.launch<=95 then msg="The shipping berth is occupied."
   else
    local buyer=D.river.towns[s.contracts%3+1].name
    a.stock=0;a.silver=a.silver+9;a.sales=a.sales+1;s.contracts=s.contracts+1;s.launch=tick
    p:gainSkill("trading",3);msg=buyer.." bought your skiff for nine silver.";record(tick,msg);D.river.record(msg)
   end
  elseif cmd=="supply" then
   if a.silver<3 then msg="Need three silver."
   elseif p:addItem("food",1)==1 then a.silver=a.silver-3;msg="Bought one food for three silver."
   else msg="Make room in your pack." end
  end
  if not locked then p.deepTrade=a end
 end
 local residents={}
 for i,r in ipairs(s.folk) do
  local recent={}
  for j=#r.memory,math.max(1,#r.memory-2),-1 do recent[#recent+1]=r.memory[j] end
  residents[i]={family=K.brief(r,tick),source=r.source,locals=r.localChoices or 0,name=r.name,role=r.role,state=r.mode,last=r.last or "Awaiting a first decision",choices=r.decisions,memories=#r.memory,recent=recent,contacts=r.contacts,at=r.lastChoice,location=D.people[i].previous}
 end
 return {type="deepRoad",ward=K.public(tick),folk=residents,salt=s.salt,garden=s.garden,race=p.ancestry or 0,trade=a,food=s.food,trust=s.trust,fruit=s.fruit,mode=s.mode,position=s.z,last=s.last,msg=msg,at=s.at,buyer=D.river.towns[s.contracts%3+1].name,remaining=math.max(0,96-tick+s.launch),wood=inv.wood or 0,stone=inv.stone or 0,berries=inv.berries or 0,fiber=inv.fiber or 0}
end
return D
