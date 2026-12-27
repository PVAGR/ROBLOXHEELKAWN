-- Rebuild earned underground facilities from paid installations, never from the clock.
local U={}
local art=require(script.Parent.VeilCraft)
local v,cf,turn,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local M=Enum.Material
local pale,iron,oak,gold,aqua=rgb(191,169,147),rgb(74,74,83),rgb(99,65,47),rgb(191,124,54),rgb(92,189,197)
local names={"Rootkeepers’ watercourse","Chain lift","Saltwarden gates","Archive of Echoes","Tide forge"}
local costs={2,3,2,3,4}
local hall,u,face,root,moving,gate,platform
local function draw(n)
 local c=face(n*4)
 local m=art.model(root,names[n])
 local function piece(name,x,y,z,w,h,d,col,mat,solid)
  local p=art.part(m,name,cf(c+v(x,y,z)),v(w,h,d),col,mat)
  p.CanCollide=solid or false;p.CanQuery=p.CanCollide;return p
 end
 local sign=piece("Carved dedication",-8,4,23,5,2,.7,pale,M.Slate)
 art.sign(sign,names[n].."   ·   "..u.built[n].artisan,2)
 if n==1 then
  for _,d in ipairs({1,-1}) do
   piece("Rill",6*d,.2,32,2,.34,21,aqua,M.Glass)
   piece("Sluice",6*d,2,41,2,3.6,.6,oak,M.Wood)
   for j=1,5 do
    piece("Planter",8.5*d,.5,22+j*3.25,3,1,2.6,oak,M.Ground)
    piece("Stem",8.5*d,1.55,22+j*3.25,.55,1.4,.57,pale,M.Wood)
    piece("Pipe cap",8.5*d,2.4,22+j*3.25,2.66,1.3,2.66,j%2==0 and gold or aqua,M.Fabric).Shape=Enum.PartType.Ball
   end
  end
  piece("Cistern",0,.29,42,16,.53,3,aqua,M.Glass)
 elseif n==2 then
  -- The lift hauls from a newly cut vertical test bore to the head of the underground river.
  local x=11
  workspace.Terrain:FillBlock(cf(c+v(x,-25,32)),v(10,59,10),M.Air)
  for _,side in ipairs({-1,1}) do
   piece("Upright",x+3.7*side,-20,32,.72,61,.78,oak,M.Wood,true)
   piece("Chain",x+2.9*side,-20,32,.22,61,.27,iron,M.Metal)
   piece("Winch",x+side,9.1,32,.6,3,3,gold,M.Metal).Shape=Enum.PartType.Cylinder
  end
  piece("Axle",x,9.1,32,9,.59,.6,iron,M.Metal)
  platform=art.model(m,"Hoist")
  platform.PrimaryPart=art.part(platform,"Cargo deck",cf(c+v(x,1,32)),v(6,.68,5),oak,M.WoodPlanks)
  for j=-1,1 do art.part(platform,"Ore crate",cf(c+v(x+j*1.6,2.16,32)),v(1.55,1.65,3.65),iron,M.Basalt) end
  local clear=piece("Open iron grid",x,.22,32,8,.3,7,iron,M.Metal,true);clear.Transparency=1
  for j=-3,3 do piece("Grating",x+j,.19,32,.19,.25,7,iron,M.Metal) end
  piece("Quartz",x,-48,32,4,6,5,aqua,M.Glass)
 elseif n==3 then
  gate={}
  for _,side in ipairs({-1,1}) do
   piece("Arch",side*6,5,17,2,10,2,pale,M.Basalt,true)
   local p=piece("Portcullis",side*2.5,4,17,4.91,8,1,iron,M.Metal,true)
   table.insert(gate,{p=p,side=side})
  end
  piece("Lintel",0,10,17,15,1,2,pale,M.Basalt)
  piece("Sentinel",0,9,16,1,1,1,gold,M.Neon)
 elseif n==4 then
  for j=1,4 do
   local r=hall.state.folk[j]
   local p=piece("Ancestral tablet",(j-2.5)*4.1,3,37,3.6,6,1,iron,M.Slate)
   art.sign(p,r.name.."   ·   "..r.role,4)
   for k=1,6 do piece("Glyph",(j-2.5)*4.1,1+k*.56,36.4,1+((k*j)%3)*.57,.14,.12,gold,M.Metal) end
  end
  for _,a in ipairs({-1,1}) do
   piece("Niche",a*9,5,30,3,10,4,pale,M.Basalt)
   piece("Resonator",a*9,11,30,2,5,2,aqua,M.Glass)
  end
 elseif n==5 then
  for j=-1,1 do
   piece("Kiln",6*j,3,37,5.5,6,5,iron,M.Basalt,true)
   piece("Hearth",6*j,2.45,34.45,3.61,1.7,.35,gold,M.Neon)
   piece("Chimney",6*j,9,37,2.6,7,2.6,pale,M.Basalt)
  end
  piece("Trough",0,1,26,13,1.5,3,pale,M.Slate)
  piece("Quench",0,1.8,26,12,.16,2.45,aqua,M.Glass)
 end
end
function U.init(deep,under,origin,folder)
 hall,u,face,root=deep,under,origin,folder
 gate=nil;platform=nil;moving=0;u.built=u.built or {}
 for n=1,#u.built do draw(n) end
end
function U.next()
 if not u.rail then return end
 local n=#u.built+1
 if n<=5 and u.cuts>=n*4 and u.ore>=costs[n] and (n<4 or u.records[6]) and (n<5 or u.records[7]) then return n end
end
function U.install(n,p,tick)
 if n~=U.next() or (p.model.PrimaryPart.Position-(face(4*n)+v(0,0,31))).Magnitude>6 then return end
 u.ore=u.ore-costs[n];u.built[n]={artisan=p.name,at=tick}
 draw(n)
 return p.name.." finished the "..names[n].." with "..costs[n].." loads of ore."
end
function U.step(tick)
 if u.built[1] and tick>=(u.flow or 0) then
  u.flow=tick+190
  if hall.state.garden<6 then hall.state.garden=hall.state.garden+1 end
 end
 if platform then
  if not u.lift and u.ore<6 and tick>=(u.due or 0) then u.lift={at=tick} end
  if u.lift then
   local age=tick-u.lift.at
   local amount=math.clamp(math.min(age/36,(80-age)/36),0,1)
   platform:PivotTo(cf(face(8)+v(11,1-46*amount,32)))
   if age>=80 then
    u.ore=u.ore+1;u.lift=nil;u.due=tick+155
   end
  end
 end
 if gate and tick%2==0 then
  local near=false;local center=face(12)+v(0,3,17)
  for _,worker in ipairs(hall.people) do
   if worker.soul.dig and (worker.model.PrimaryPart.Position-center).Magnitude<17 then near=true end
  end
  for _,p in ipairs(game:GetService("Players"):GetPlayers()) do
   local q=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
   if q and (q.Position-center).Magnitude<14 then near=true end
  end
  local aim=math.clamp(moving+(near and .5 or -.25),0,1)
  if aim~=moving then
   moving=aim
   for _,a in ipairs(gate) do a.p.CFrame=cf(center+v(a.side*(2.5+5.1*aim),1,0)) end
  end
 end
end
function U.status()
 local text={}
 for i,b in ipairs(u.built) do text[i]=names[i].."   ·   "..b.artisan end
 local pending=U.next()
 if pending then table.insert(text,"Ready to build   ·   "..names[pending]) end
 return table.concat(text,"\n")
end
return U
