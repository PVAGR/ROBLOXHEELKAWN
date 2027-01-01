-- The server owns traversal. The camera only draws the nearby carved woodwork.
local H={}
local V,F,Y=Vector3.new,CFrame.new,Vector3.yAxis
local wood,plank=Enum.Material.Wood,Enum.Material.WoodPlanks
local rgb=Color3.fromRGB
local bark,ash,oak,brass=rgb(76,42,32),rgb(184,119,65),rgb(110,61,38),rgb(218,157,78)
local accents={rgb(110,158,107),rgb(88,154,151),rgb(105,130,176),rgb(165,98,96),rgb(166,117,164),rgb(248,181,73)}
local N,L,R=48,96,156
local arc=2*math.pi/N
local function radial(a) return V(math.cos(a),0,math.sin(a)) end
local function frame(p,a) return CFrame.lookAt(p,p+radial(a-math.pi/2)) end
local function piece(parent,name,f,size,col,mat)
 local p=Instance.new("Part")
 p.Name=name;p.Anchored=true;p.CanTouch=false;p.CanCollide=col==nil;p.CanQuery=col==nil
 p.Size=size;p.CFrame=f
 if col then p.Color=col;p.Material=mat or wood else p.Transparency=1 end
 p.Parent=parent
 return p
end
local function disc(m,y,r,col)
 local p=piece(m,"Landing",F(y-Y)*CFrame.Angles(0,0,math.pi/2),V(2,r*2,r*2),col,plank)
 p.Shape=Enum.PartType.Cylinder
end
local function glow(m,p,color)
 local stone=piece(m,"Sap",F(p),V(1.25,2.4,1.25),color,Enum.Material.Neon)
 local l=Instance.new("PointLight");l.Brightness=1.05;l.Range=44;l.Color=color;l.Parent=stone
end
function H.point(base,height,a,i)
 local leg=math.floor(i/L)
 local progress=math.min((i%L)/(L-3),1)
 return base+radial(a+i*arc)*R+Y*(height*(leg+progress)/6)
end
local function span(m,base,h,a,i,draw)
 local p,q=H.point(base,h,a,i),H.point(base,h,a,i+1)
 local mid=(p+q)*.5
 local f=CFrame.lookAt(mid,p)
 local len=(q-p).Magnitude
 local flat=i%L>=L-3
 if draw then
  local count=flat and 3 or 5
  for j=1,count do
   local u=(j-.5)/count
   local t=frame(p:Lerp(q,u),a+(i+u)*arc)
   piece(m,"Heartwood tread",t*F(0,-.62,0),V(20,1.24,20.41/count*1.09),j%2==0 and ash or rgb(166,103,57),plank)
  end
  piece(m,"Carved stringer",f*F(-8,-1.65,0),V(1.3,2,len+1),oak)
  if i%3==0 then
   local out=radial(a+i*arc)
   local u=p-out*8-Y*2
   local v=p+out*14-Y*15
   piece(m,"Knee brace",CFrame.lookAt((u+v)/2,v),V(2,2,(u-v).Magnitude+1),oak)
   if i<18 then
    local foot=base+out*161-Y*24
    piece(m,"Root pier",F((foot+p+out*5)*.5),V(5,p.Y-foot.Y,5),bark)
   end
  end
  if i%2==0 then
   local post=frame(p,a+i*arc)*F(9,0,0)
   piece(m,"Lamp standard",post*F(0,3,0),V(.85,7,.85),oak)
   glow(m,(post*F(0,7,0)).Position,rgb(255,192,113))
   for _,y in ipairs({5.7,8.3}) do piece(m,"Collar",post*F(0,y,0),V(1.8,.35,1.8),brass,Enum.Material.Metal) end
  end
 else
  piece(m,"Walk",f*F(0,-.75,0),V(20,1.5,len+1.5))
 end
 for side=-1,1,2 do
  if side==1 or not flat then
   local rail=f+f.RightVector*side*9.55
   if draw then
    piece(m,"Handrail",rail+Y*3.8,V(.72,.58,len+side*1.25+.2),ash)
    piece(m,"Runner",rail+Y*1.1,V(.48,.42,len+side*1.25+.2),oak)
    for k=0,3 do
     local post=H.point(base,h,a,i+k/4)+radial(a+(i+k/4)*arc)*side*9.55
     piece(m,"Baluster",F(post+Y*1.55),V(.55,4.5,.55),oak)
    end
   else piece(m,"Guard",rail+Y*2,V(.85,5,len+side*1.25+.35)) end
  end
 end
end
local function strut(m,p,q,w)
 piece(m,"Root brace",CFrame.lookAt((p+q)*.5,q),V(w,w,(p-q).Magnitude+w*.35),oak)
end
local function floor(m,c,a,level,draw)
 if level==6 then
  piece(m,"End rail",frame(c+radial(a)*R,a)*F(0,2,0),V(20,4,.7),draw and oak or nil)
 end
 disc(m,c,140,draw and oak or nil)
 for j=0,N-1 do
  local angle=a+arc*(j+.5)
  local f=frame(c+radial(angle)*139.2,angle)
  if j>=N-3 then
   piece(m,"Threshold",f*F(4,-1,0),V(10,2,19.7),draw and ash or nil,plank)
  elseif draw then
   piece(m,"Balcony rail",f*F(0,3.9,0),V(.85,.7,18.4),ash)
   for k=-1,1 do piece(m,"Spindle",f*F(0,2,k*6),V(.65,4,.65),oak) end
  else piece(m,"Balcony guard",f*F(0,2,0),V(1,4.6,18.5)) end
 end
 if not draw then return end
 local hue=accents[level]
 local grove=workspace:FindFirstChild("OrganicRootGarden",true)
 local trunk=grove and grove:FindFirstChild("OrchardTrunk")
 local leaves=grove and grove:FindFirstChild("OrchardCrown")
 if trunk and leaves then
  for j=1,7 do
   local t=a+j*2.4+level
   local pos=c+radial(t)*(43+j*4)
   local height=17+9*math.sin(t)^2
   local sapling=trunk:Clone()
   sapling.Size=V(.62,1,.7)*height;sapling.CFrame=F(pos+Y*height*.47)*CFrame.Angles(0,t,0);sapling.Parent=m
   local foliage=leaves:Clone()
   foliage.Size=V(.97,.58,.94)*height;foliage.CFrame=F(pos+Y*height*.82)*CFrame.Angles(0,t,0)
   foliage.Color=foliage.Color:Lerp(hue,.32);foliage.Parent=m
   glow(m,pos+radial(t)*4+Y*1.4,rgb(243,190,104))
  end
 end
 for j=1,5 do
  local theta=a+(j-.5)*math.pi*.4
  local b=frame(c+radial(theta)*108,theta)
  piece(m,"Rest bench",b*F(0,1.8,0),V(4,.6,19),ash)
  piece(m,"Back",b*F(1.9,3.2,0),V(.55,3,19),oak)
  for side=-1,1,2 do
   piece(m,"Foot",b*F(0,.85,side*7),V(3.3,1.7,1.4),bark)
   piece(m,"Arch",b*F(2,10,side*11),V(2,20,2),oak)
   piece(m,"Knee",b*F(2,17,side*8)*CFrame.Angles(-side*.78,0,0),V(1,1,9),ash)
   glow(m,(b*F(.4,9,side*11)).Position,rgb(255,194,127))
  end
  piece(m,"Lintel",b*F(2,20,0),V(3,2,26),ash)
  piece(m,"Leaf cloth",b*F(2,13,0),V(.35,12,7),hue,Enum.Material.Fabric)
  for mark=1,level do
   piece(m,"Floor mark",b*F(1.75,9+mark*1.25,0),V(.25,.44,4),brass,Enum.Material.Metal)
  end
 end
 for j=1,3 do disc(m,c+Y*j*.08,37-j*8,({ash,hue,oak})[j]) end
 glow(m,c+Y*2,hue)
end
function H.build(tree,base,a,top)
 local h=top-base.Y
 -- Keep tall grass from growing through the lowest wooden treads.
 local terrain=workspace.Terrain
 for i=0,10 do
  local p=H.point(base,h,a,i/5)
  local region=Region3.new(p-V(10,6,10),p+V(10,3,10)):ExpandToGrid(4)
  for _,mat in ipairs({Enum.Material.Grass,Enum.Material.LeafyGrass}) do
   terrain:ReplaceMaterial(region,4,mat,Enum.Material.Ground)
  end
 end
 local model=Instance.new("Model");model.Name="Heartwood";model.Parent=tree
 for i=0,L*6-1 do
  span(model,base,h,a,i,false)
  if i%L==L-1 then floor(model,base+Y*h*((i+1)/(L*6)),a,(i+1)/L,false);task.wait() end
 end
 for j=0,N-1 do
  local angle=a+arc*(j+.5)
  for k=0,1 do
   piece(model,"Hollow",frame(base+radial(angle)*173+Y*(66+(h-30)*(.25+.5*k)),angle),V(9,(h-30)*.5+.3,23.6))
  end
 end
 disc(model,base+Y*(h+35),179)
 tree:SetAttribute("Base",base);tree:SetAttribute("Summit",base+Y*h)
 workspace:SetAttribute("HKRootAvenue",radial(a));workspace:SetAttribute("HKRootPlaza",base)
 workspace:SetAttribute("HKWorldTreeSummit",base+Y*h)
 workspace:SetAttribute("HKWorldTreeAscentColliders",L*6)
 workspace:SetAttribute("HKWorldTreeStations",5)
 workspace:SetAttribute("HKWorldTreePresentationRevision",380)
 workspace:SetAttribute("HKWorldTreeStatus","Hollow heartwood / five rest floors and summit")
end
function H.start()
 local active,outer,base,h,a
 local parts,sections={},{}
 local function update()
  local camera=workspace.CurrentCamera
  if not camera then return end
  if not base then
   if workspace:GetAttribute("HKWorldTreePresentationRevision")~=380 then return end
   local p=workspace:GetAttribute("HKRootPlaza")
   local world=workspace:FindFirstChild("HeelKawnWorld")
   local tree=world and world:FindFirstChild("WorldTree")
   if not tree or not tree:FindFirstChild("AncientWorldTree") then return end
   outer=tree.AncientWorldTree
   base=p;h=workspace:GetAttribute("HKWorldTreeSummit").Y-base.Y
   local axis=workspace:GetAttribute("HKRootAvenue");a=math.atan2(axis.Z,axis.X)
   for _,v in ipairs(outer:GetDescendants()) do if v:IsA("BasePart") then table.insert(parts,v) end end
  end
  local d=camera.CFrame.Position-base
  local focus=camera.Focus.Position-base
  local inChamber=d.X*d.X+d.Z*d.Z<174^2
  local following=camera.CameraType~=Enum.CameraType.Scriptable and focus.X^2+focus.Z^2<169^2
  local inside=(inChamber or following) and d.Y>30 and d.Y<h+34
  if active~=inside then
   active=inside
   for _,p in ipairs(parts) do p.LocalTransparencyModifier=inside and 1 or 0 end
  end
  local near=(d.Magnitude<315 and d.Y<88) or inside
  local function section(key,show,make)
   if show and not sections[key] then
    local m=Instance.new("Model");m.Name="Carved "..key
    make(m);m.Parent=workspace;sections[key]=m
   elseif not show and sections[key] then sections[key]:Destroy();sections[key]=nil end
  end
  section("root arches",near,function(m)
   for j=0,11 do
    local theta=a+j*math.pi/6
    local out=radial(theta)
    local foot=base+out*180-Y*32
    local joint=base+out*174+Y*(32+6*math.sin(j))
    strut(m,foot,joint,11)
    for side=-1,1,2 do
     local fork=base+radial(theta+side*.12)*174+Y*59
     strut(m,joint,fork,9)
     strut(m,fork,base+radial(theta+side*.267)*174+Y*69,10)
    end
   end
  end)
  section("bark",inside,function(m)
   for j=0,N-1 do
    local angle=a+arc*(j+.5)
    for k=0,1 do
     local f=frame(base+radial(angle)*173+Y*(65+(h-28)*(.25+.5*k)),angle)
     local length=(h-28)*.5+1
     piece(m,"Inner bark",f,V(9,length,23.4),bark:Lerp(oak,.45+.42*math.sin(j*7)))
     piece(m,"Bark rib",f*F(-4,0,10),V(3,length,3.6),oak)
    end
   end
   disc(m,base+Y*(h+35),178,oak)
  end)
  for block=0,47 do
   local y=H.point(base,h,a,block*12+6).Y-base.Y
   section("flight"..block,near and ((inside and math.abs(d.Y-y)<200) or (not inside and y<95)),function(m)
    for i=block*12,block*12+11 do span(m,base,h,a,i,true) end
   end)
  end
  for level=1,6 do
   section("floor"..level,inside and math.abs(d.Y-h*level/6)<245,function(m)
    floor(m,base+Y*h*(level/6),a,level,true)
   end)
  end
 end
 while true do update();task.wait(.15) end
end
return H
