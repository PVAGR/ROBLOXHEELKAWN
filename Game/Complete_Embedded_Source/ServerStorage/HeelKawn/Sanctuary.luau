-- Restored Level I furnishings with a smaller inner court. Halls and
-- counters retain avatar-scale doors, working heights and interaction zones.
local V,CF=Vector3.new,CFrame.new
local darkWood=Color3.fromRGB(72,46,28)
local function build(landmark,center,entryAngle,newCanopyParts)
 local usingNewTree=true
 local stations={}
local ivory=Color3.fromRGB(229,220,192)
local gold=Color3.fromRGB(188,146,67)
local wood=Color3.fromRGB(99,62,37)
local roof=Color3.fromRGB(48,92,75)
local stone=Color3.fromRGB(148,145,130)
local green=Color3.fromRGB(66,105,52)
local function part(parent,name,size,cf,color,material,solid,shape)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color;p.Material=material
 if shape then p.Shape=shape end
 p.Anchored=true;p.CanCollide=solid~=false;p.CanTouch=false;p.CanQuery=p.CanCollide;p.Parent=parent
 return p
end
local function group(name)
 local m=Instance.new("Model");m.Name=name;m.Parent=landmark;return m
end
local function sign(parent,text,pos)
 local post=part(parent,"Wayfinding",V(1,5,1),CF(pos+V(0,2.5,0)),wood,Enum.Material.Wood,false)
 local gui=Instance.new("BillboardGui");gui.Name="LandmarkSign";gui.Size=UDim2.fromOffset(260,48);gui.StudsOffset=V(0,3,0);gui.MaxDistance=100;gui.AlwaysOnTop=false;gui.Parent=post
 local label=Instance.new("TextLabel");label.Size=UDim2.fromScale(1,1);label.BackgroundColor3=Color3.fromRGB(26,39,33);label.BackgroundTransparency=.15;label.TextColor3=ivory;label.TextScaled=true;label.Font=Enum.Font.Garamond;label.Text=text;label.Parent=gui
end
local function cylinder(parent,name,at,height,diameter,color,material,solid)
 return part(parent,name,V(height,diameter,diameter),CF(at)*CFrame.Angles(0,0,math.pi/2),color,material,solid,Enum.PartType.Cylinder)
end
local function beam(parent,name,a,b,width,depth,color,material,solid)
 local delta=b-a
 return part(parent,name,V(width,depth,delta.Magnitude+1.6),CFrame.lookAt((a+b)/2,b),color,material,solid)
end
-- Level I Root Sanctuary: a public settlement grown between the great roots.
   local function column(parent,at,h,d)
    cylinder(parent,"Column",at+V(0,h/2,0),h,d,ivory,Enum.Material.Marble,true)
    cylinder(parent,"Capital",at+V(0,h-.5,0),1.2,d*1.55,gold,Enum.Material.Metal,false)
    cylinder(parent,"Plinth",at+V(0,.5,0),1,d*1.6,stone,Enum.Material.Slate,true)
   end
local soil=Color3.fromRGB(139,121,91)
local sanct=group("Root Sanctuary - Level I")
local teal=Color3.fromRGB(55,107,101)
local pathc=Color3.fromRGB(131,126,112)
local function atf(cfL,x,y,z) return (cfL*CFrame.new(x,y,z)).Position end
local plazaDir=V(math.cos(entryAngle),0,math.sin(entryAngle))

 local plazaY=center.Y+.35
 local promR=150
 local court=Instance.new("Model");court.Name="Heartstone Court";court.Parent=sanct
 local plaza=V(center.X,plazaY,center.Z)
 do
 local sanct=court
  local moss=Color3.fromRGB(78,118,62)
  local waterCol=Color3.fromRGB(58,158,166)
  local warmAmber=Color3.fromRGB(255,200,118)
  local bannerPurple=Color3.fromRGB(86,56,128)
  local rightDir=V(-plazaDir.Z,0,plazaDir.X)
  local function makeBanner(parent,basePos,facingDir,bannerCol)
   local bf=CFrame.lookAt(basePos,basePos+facingDir)
   part(parent,"BannerPole",V(0.8,22,0.8),bf*CF(0,11,0),darkWood,Enum.Material.Wood,true)
   part(parent,"BannerCrossbar",V(7.6,0.6,0.6),bf*CF(0,20.5,0),gold,Enum.Material.Metal,false)
   part(parent,"BannerCloth",V(6.2,11.5,0.22),bf*CF(0,14.5,0.2),bannerCol,Enum.Material.Fabric,false)
   part(parent,"BannerTrim",V(6.6,0.7,0.28),bf*CF(0,8.7,0.2),gold,Enum.Material.Metal,false)
   part(parent,"BannerEmblem",V(2.4,2.4,0.3),bf*CF(0,15.5,0.26),gold,Enum.Material.Metal,false,Enum.PartType.Ball)
  end
  local function makePlanter(parent,at,w,d,angle)
   local pf=CF(at.X,plazaY,at.Z)*CFrame.Angles(0,angle,0)
   part(parent,"PlanterWall",V(w,2.6,d),pf*CF(0,1.3,0),stone,Enum.Material.Cobblestone,true)
   part(parent,"PlanterSoil",V(w-1.4,0.8,d-1.4),pf*CF(0,2.3,0),soil,Enum.Material.Ground,false)
   local blossoms={Color3.fromRGB(218,128,176),Color3.fromRGB(168,132,216),Color3.fromRGB(238,196,112),Color3.fromRGB(240,236,220)}
   for b=-1,1 do
    part(parent,"PlanterShrub",V(3.8,3.0,3.8),pf*CF(b*(w*0.26),3.6,0),green,Enum.Material.LeafyGrass,false,Enum.PartType.Ball)
    part(parent,"PlanterBloom",V(1.6,1.2,1.6),pf*CF(b*(w*0.26),4.9,(b%2==0) and 0.6 or -0.6),blossoms[1+math.abs(b+1)%#blossoms],Enum.Material.SmoothPlastic,false,Enum.PartType.Ball)
   end
  end
  -- 1. Grand Central Raised Stone Plaza (190-stud diameter, skirted down into earth: zero grass!).
  cylinder(sanct,"HeartstonePlaza",V(center.X,plazaY-3.0,center.Z),6.0,192,pathc,Enum.Material.Limestone,true)
  cylinder(sanct,"HeartstoneCurb",V(center.X,plazaY-3.4,center.Z),5.8,196,stone,Enum.Material.Slate,true)
  cylinder(sanct,"HeartstoneOuterGold",V(center.X,plazaY+0.04,center.Z),0.14,132,gold,Enum.Material.Metal,false)
  cylinder(sanct,"HeartstoneOuterStone",V(center.X,plazaY+0.06,center.Z),0.14,126,pathc,Enum.Material.Limestone,false)
  cylinder(sanct,"HeartstoneInnerGold",V(center.X,plazaY+0.08,center.Z),0.16,66,gold,Enum.Material.Metal,false)
  cylinder(sanct,"HeartstoneInnerMarble",V(center.X,plazaY+0.10,center.Z),0.16,60,ivory,Enum.Material.Marble,false)
  -- Radial golden compass inlays across the plaza floor.
  for k=0,7 do
   local ka=entryAngle+k*math.pi/4
   local rayCF=CF(center.X+math.cos(ka)*48,plazaY+0.09,center.Z+math.sin(ka)*48)*CFrame.Angles(0,-ka,0)
   part(sanct,"CompassRay_"..k,V(32,0.12,2.2),rayCF,gold,Enum.Material.Metal,false)
  end
  -- 2. Iconic Tiered Golden World-Tree Crystal Fountain at the very center!
  cylinder(sanct,"FountainRim",V(center.X,plazaY+1.4,center.Z),2.8,44,ivory,Enum.Material.Marble,true)
  cylinder(sanct,"FountainWater",V(center.X,plazaY+2.35,center.Z),0.8,39,waterCol,Enum.Material.Glass,false)
  cylinder(sanct,"FountainBase",V(center.X,plazaY+3.8,center.Z),5.2,15,stone,Enum.Material.Slate,true)
  cylinder(sanct,"FountainBowl",V(center.X,plazaY+6.4,center.Z),1.8,22,ivory,Enum.Material.Marble,true)
  cylinder(sanct,"FountainUpperWater",V(center.X,plazaY+7.15,center.Z),0.5,19,waterCol,Enum.Material.Glass,false)
  cylinder(sanct,"FountainSpirePedestal",V(center.X,plazaY+9.6,center.Z),5.6,7.5,gold,Enum.Material.Metal,true)
  local spire=part(sanct,"HeartstoneCrystalSpire",V(5.5,15,5.5),CF(center.X,plazaY+17.5,center.Z),Color3.fromRGB(252,196,86),Enum.Material.Neon,false,Enum.PartType.Ball)
  local sLight=Instance.new("PointLight");sLight.Color=warmAmber;sLight.Brightness=1.4;sLight.Range=52;sLight.Parent=spire
  for k=0,5 do
   local ca=k*math.pi/3
   local shardCF=CF(center.X+math.cos(ca)*3.8,plazaY+13.8,center.Z+math.sin(ca)*3.8)*CFrame.Angles(0.28*math.sin(ca),ca,-0.28*math.cos(ca))
   part(sanct,"CrystalShard_"..k,V(1.8,8.5,1.8),shardCF,Color3.fromRGB(255,212,110),Enum.Material.Neon,false)
  end
  local mist=Instance.new("ParticleEmitter");mist.Color=ColorSequence.new(Color3.fromRGB(255,232,168))
  mist.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0.8),NumberSequenceKeypoint.new(1,0.1)})
  mist.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.35),NumberSequenceKeypoint.new(1,1)})
  mist.Lifetime=NumberRange.new(2,3.5);mist.Rate=10;mist.Speed=NumberRange.new(1.5,3.5);mist.SpreadAngle=Vector2.new(35,35);mist.Parent=spire
  -- 3. Spacious Cathedral Village Ring Floor (r=0..226, thick stone ring so ZERO grass pokes through!)
  cylinder(sanct,"SanctuarySubfloor",V(center.X,plazaY-5.45,center.Z),10,460,Color3.fromRGB(75,101,65),Enum.Material.Grass,true)
  local villageSegs=48
  for i=0,villageSegs-1 do
   local a1=i*math.pi*2/villageSegs
   local a2=(i+1)*math.pi*2/villageSegs
   local am=(a1+a2)*0.5
   local arcLen=2*promR*math.sin(math.pi/villageSegs)+6
   local segCF=CFrame.lookAt(V(center.X+math.cos(am)*promR,plazaY-2.8,center.Z+math.sin(am)*promR),V(center.X,plazaY-2.8,center.Z))
   part(sanct,"VillagePromenade_"..i,V(arcLen,5.8,54),segCF,pathc,Enum.Material.Limestone,true)
  end
  -- 4. Flanking Crystalline Reflection Pools / Streams + Mossy Stone Waterfalls!
  for _,sideSgn in ipairs({-1,1}) do
   local poolA=entryAngle+sideSgn*math.pi*0.5
   local pCenter=center+V(math.cos(poolA)*112,0,math.sin(poolA)*112)
   local pFrame=CFrame.lookAt(V(pCenter.X,plazaY-0.8,pCenter.Z),V(center.X,plazaY-0.8,center.Z))
   part(sanct,"PoolBasin_"..sideSgn,V(76,2.4,24),pFrame,stone,Enum.Material.Slate,true)
   local poolWater=part(sanct,"PoolWater_"..sideSgn,V(72,0.7,20),pFrame*CF(0,1.25,0),waterCol,Enum.Material.Glass,false)
   local wl=Instance.new("PointLight");wl.Color=Color3.fromRGB(120,218,224);wl.Brightness=1.5;wl.Range=55;wl.Parent=poolWater
   -- Mossy rock grotto & cascading waterfall pouring into each flanking pool
   local grotto=pFrame*CF(22*sideSgn,7,-14)
   for j=-1,1 do
    local h=18-math.abs(j)*5
    local rock=grotto*CF(j*7,(h-18)*.5,0)*CFrame.Angles(0,j*.22,j*-.14)
    part(sanct,"WaterfallRock_"..sideSgn,V(10,h,10),rock,stone,Enum.Material.Rock,true)
    if type(newCanopyParts)=="table" and newCanopyParts[1] then
    local bush=newCanopyParts[1]:Clone()
    bush.Name="GrottoFern";bush.Size=V(12,5,11);bush.CFrame=rock*CF(0,h*.47,0)
    bush.Color=Color3.fromRGB(82,141,98);bush.Parent=sanct
    end
   end

   local fall=part(sanct,"Waterfall_"..sideSgn,V(10,16,0.9),grotto*CF(0,-1,5.2),Color3.fromRGB(180,236,242),Enum.Material.Glass,false)
   fall.Transparency=0.25
   local foam=Instance.new("ParticleEmitter");foam.Color=ColorSequence.new(Color3.fromRGB(230,248,255))
   foam.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1.4),NumberSequenceKeypoint.new(1,3.2)})
   foam.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0.4),NumberSequenceKeypoint.new(1,1)})
   foam.Lifetime=NumberRange.new(0.8,1.5);foam.Rate=14;foam.Speed=NumberRange.new(2,5);foam.Parent=fall
   -- Arched wooden footbridge crossing cleanly over each stream!
   local brFrame=pFrame*CF(0,2.4,0)
   for _,side in ipairs({-1,1}) do
    beam(sanct,"BridgeRamp",atf(brFrame,0,-.25,side*14),atf(brFrame,0,-2.10,side*24),12,1.1,wood,Enum.Material.WoodPlanks,true)
   end
   part(sanct,"StreamBridgeDeck_"..sideSgn,V(14,1.2,30),brFrame,wood,Enum.Material.WoodPlanks,true)
   for _,rs in ipairs({-6.5,6.5}) do
    part(sanct,"StreamBridgeRail_"..sideSgn.."_"..rs,V(0.9,3.2,30),brFrame*CF(rs,2.0,0),darkWood,Enum.Material.Wood,true)
    for _,rz in ipairs({-13,0,13}) do
     part(sanct,"BridgePost_"..sideSgn.."_"..rs.."_"..rz,V(1.2,4.4,1.2),brFrame*CF(rs,2.4,rz),stone,Enum.Material.Slate,true)
     if rz~=0 then
      local l=part(sanct,"BridgeLantern_"..sideSgn.."_"..rs.."_"..rz,V(1.2,1.5,1.2),brFrame*CF(rs,5.1,rz),warmAmber,Enum.Material.Neon,false)
      local bl=Instance.new("PointLight");bl.Color=warmAmber;bl.Brightness=1.2;bl.Range=32;bl.Parent=l
     end
    end
   end
  end
  -- 5. Grand Central Plaza Flower Planters, Benches & Warm Lantern Posts
  for k=0,7 do
   local pa=entryAngle+k*math.pi/4+math.pi/8
   local pat=center+V(math.cos(pa)*82,0,math.sin(pa)*82)
   makePlanter(sanct,pat,16,5.5,-pa+math.pi/2)
  end
  -- 6. Grand Root Shrine Archway opposite the entrance (matching the iconic glowing tree emblem!)
  local shrineDir=-plazaDir
  local shrinePos=center+shrineDir*154
  local sf=CFrame.lookAt(V(shrinePos.X,plazaY,shrinePos.Z),V(center.X,plazaY,center.Z))
  part(sanct,"ShrineStep1",V(44,1.6,18),sf*CF(0,0.8,0),ivory,Enum.Material.Marble,true)
  part(sanct,"ShrineStep2",V(36,1.6,14),sf*CF(0,2.4,-2),ivory,Enum.Material.Marble,true)
  for _,sx in ipairs({-14,14}) do
   part(sanct,"ShrinePillar_"..sx,V(5,32,5),sf*CF(sx,18,-4),stone,Enum.Material.Marble,true)
   makeBanner(sanct,(sf*CF(sx*1.55,0,2)).Position,plazaDir,bannerPurple)
  end
  part(sanct,"ShrineArchBeam",V(34,5,6),sf*CF(0,34,-4),ivory,Enum.Material.Marble,true)
  part(sanct,"ShrineCrest",V(12,12,1.4),sf*CF(0,23,-5),gold,Enum.Material.Neon,false,Enum.PartType.Ball)
  local shL=Instance.new("PointLight");shL.Color=warmAmber;shL.Brightness=1.2;shL.Range=48;shL.Parent=part(sanct,"ShrineGlow",V(2,2,2),sf*CF(0,20,-2),warmAmber,Enum.Material.Neon,false)
  -- The hanging lights are supported by an octagonal timber arcade.
  local spans={}
  for k=0,7 do
   local angle=entryAngle+(k+.5)*math.pi/4
   local dir=V(math.cos(angle),0,math.sin(angle))
   local foot=V(center.X,plazaY,center.Z)+dir*74
   local head=foot+V(0,29,0)
   spans[k+1]=head
   cylinder(sanct,"ArcadeFoot",foot+V(0,1.6,0),3.2,4.4,stone,Enum.Material.Slate,true)
   cylinder(sanct,"ArcadePost",foot+V(0,15,0),28,2.2,darkWood,Enum.Material.Wood,true)
   for _,y in ipairs({3.3,23,27.6}) do
    cylinder(sanct,"ArcadeCollar",foot+V(0,y,0),.64,2.9,gold,Enum.Material.Metal,false)
   end
   cylinder(sanct,"ArcadeCapital",head,2,4.6,darkWood,Enum.Material.Wood,false)
  end
  for k,a in ipairs(spans) do
   local b=spans[k%8+1]
   local mid=(a+b)*.5
   local dir=(b-a).Unit
   beam(sanct,"GalleryBeam",a,b,1.95,1.6,darkWood,Enum.Material.Wood,false)
   beam(sanct,"GalleryCornice",a+V(0,1,0),b+V(0,1,0),2.6,.52,gold,Enum.Material.Metal,false)
   for _,side in ipairs({-1,1}) do
    local endPos=side==1 and a or b
    beam(sanct,"GalleryBrace",endPos-V(0,7.6,0),endPos+dir*side*9,1.25,1.2,wood,Enum.Material.Wood,false)
    if type(newCanopyParts)=="table" and newCanopyParts[1] then
       local sprig=newCanopyParts[1]:Clone()
    sprig.Name="TrailingLaurel"
    sprig.Size=V(10,5.8,10)
    sprig.CFrame=CF(endPos+dir*side*3+V(0,1.2,0))*CFrame.Angles(.2,k,.08)
    sprig.Color=Color3.fromRGB(84,142,112)
    sprig.Parent=sanct
       end
   end
   local ly=mid-V(0,5.8,0)
   cylinder(sanct,"VaultChain_"..k,mid-V(0,2,0),4,.18,darkWood,Enum.Material.Metal,false)
   local lantern=cylinder(sanct,"VaultLantern_"..k,ly,3.6,2.15,warmAmber,Enum.Material.Neon,false)
   for _,dy in ipairs({-1.85,1.85}) do
    cylinder(sanct,"CopperLanternCap",ly+V(0,dy,0),.42,2.9,gold,Enum.Material.Metal,false)
   end
   for j=0,3 do
    local theta=j*math.pi/2
    cylinder(sanct,"LanternRib",ly+V(math.cos(theta),0,math.sin(theta)),3.65,.19,darkWood,Enum.Material.Metal,false)
   end
   local light=Instance.new("PointLight");light.Color=warmAmber;light.Brightness=.85;light.Range=39;light.Parent=lantern
  end
 -- Four spokes link the ring to the plaza without cutting across the pools.
 for _,angle in ipairs({.84,2.40,3.88,5.44}) do
  local dir=V(math.cos(entryAngle+angle),0,math.sin(entryAngle+angle))
  local origin=V(center.X,plazaY-.48,center.Z)
  beam(sanct,"RadialWalk",origin+dir*93,origin+dir*127,12,1.05,pathc,Enum.Material.Limestone,true)
  for _,side in ipairs({-1,1}) do
   local offset=V(-dir.Z,0,dir.X)*side*5.8
   beam(sanct,"WalkBorder",origin+dir*96+offset,origin+dir*123+offset,.55,1.2,stone,Enum.Material.Slate,false)
  end
 end

 court.WorldPivot=CF(plaza)
 court:ScaleTo(.55)
 end
 promR=82.5
 local terrain=workspace.Terrain
 terrain:FillCylinder(CF(plaza+V(0,43,0)),88,126,Enum.Material.Air)
 terrain:FillCylinder(CF(plaza-V(0,13,0)),21,126,Enum.Material.Ground)
 -- Clear the final voxel lip without flattening the surrounding grove.
 terrain:FillCylinder(CF(plaza+V(0,43,0)),88,125,Enum.Material.Air)
 local function station(name,f,kind)
  table.insert(stations,{name=name,frame=f,kind=kind})
 end
 do
 local bannerPurple=Color3.fromRGB(86,56,128)
  local stallCols={teal,Color3.fromRGB(168,68,52),Color3.fromRGB(82,118,74),bannerPurple}
  for idx,spec in ipairs({{a=0.21,r=69},{a=-0.21,r=69},{a=0.51,r=72},{a=-0.51,r=72}}) do
   local sa=entryAngle+spec.a
   local sp=center+V(math.cos(sa)*spec.r,0,math.sin(sa)*spec.r)
   local sf0=CFrame.lookAt(V(sp.X,plazaY,sp.Z),V(center.X,plazaY,center.Z))
   part(sanct,"MarketCounter_"..idx,V(12,3.2,3.4),sf0*CF(0,1.6,0),wood,Enum.Material.WoodPlanks,true)
   for _,sx in ipairs({-5.6,5.6}) do part(sanct,"MarketPost_"..idx.."_"..sx,V(0.7,9.5,0.7),sf0*CF(sx,4.75,0),darkWood,Enum.Material.Wood,true) end
   part(sanct,"MarketAwning_"..idx,V(13.6,0.5,7.2),sf0*CF(0,9.5,-0.8)*CFrame.Angles(0.28,0,0),stallCols[idx],Enum.Material.Fabric,false)
   for bay=-2,2 do
    local awning=sf0*CF(0,9.5,-.8)*CFrame.Angles(.28,0,0)
    part(sanct,"AwningValance",V(2.64,1.15,.22),awning*CF(bay*2.67,-.52,3.5),bay%2==0 and stallCols[idx] or ivory,Enum.Material.Fabric,false)
    if bay%2~=0 then
     part(sanct,"AwningStripe",V(2.65,.12,7.2),awning*CF(bay*2.67,.26,0),ivory,Enum.Material.Fabric,false)
    end
    part(sanct,"DisplayBowl",V(1.87,.68,1.6),sf0*CF(bay*2.12,3.38,0),stone,Enum.Material.Slate,false)
   end
   part(sanct,"MarketCrateA_"..idx,V(2.4,2.0,2.4),sf0*CF(-3.5,1.0,2.8),wood,Enum.Material.WoodPlanks,true)
   part(sanct,"MarketCrateB_"..idx,V(2.2,1.8,2.2),sf0*CF(3.2,0.9,2.6),Color3.fromRGB(128,88,54),Enum.Material.WoodPlanks,true)

  station(({"Timber","Stone","Berries","Fiber"})[idx],sf0*CF(0,0,3),"market")
 end
 end
 local hallDistA,hallDistB=105,110
   -- Keep the central eight studs open. Braces, glazing and shop colours frame the doorway.
local function dressHall(m,spec,cf,cx,cz,span,pitch,length,roofY)
 local colors={
  Smithy=Color3.fromRGB(161,66,42), Woodworking=Color3.fromRGB(190,129,55),
  Cookhouse=Color3.fromRGB(176,84,44), ["Sleeping Lodge"]=Color3.fromRGB(69,88,145),
  ["Merchant Stall"]=Color3.fromRGB(47,132,122), ["Auction House"]=Color3.fromRGB(127,68,116),
  ["Storage Shelter"]=Color3.fromRGB(140,107,66), ["Healing Sanctuary"]=Color3.fromRGB(84,137,82),
 }
 local dye=colors[spec.name]
 local function detail(name,size,x,y,z,color,mat,roll)
  return part(m,name,size,cf*CF(x,y,z)*CFrame.Angles(0,0,roll or 0),color,mat,false)
 end
 local timber=Enum.Material.Wood
 local z=-cz-.1
 for _,side in ipairs({-1,1}) do
  local x=side*7.7
  detail("ShopApron",V(6.6,2.6,.6),x,2.8,z,darkWood,Enum.Material.WoodPlanks)
  detail("WindowLintel",V(6.6,2,.6),x,9.6,z,dye,Enum.Material.Fabric)
  detail("ShopGlass",V(6.2,4.6,.24),x,6.35,z,Color3.fromRGB(208,143,74),Enum.Material.Neon)
  for j=-1,1 do detail("Mullion",V(.2,4.8,.42),x+j*1.48,6.35,z-.09,darkWood,timber) end
  detail("Transom",V(6.4,.22,.46),x,7.2,z-.1,darkWood,timber)
  detail("WindowSill",V(6.9,.36,1.2),x,4.04,z-.25,wood,timber)
  detail("Jamb",V(.55,9.6,.8),side*4.35,6.25,z,darkWood,timber)
  detail("KneeBrace",V(.48,3.4,.62),side*3.18,9.48,z-.05,darkWood,timber,side*.78)
  detail("Bargeboard",V(length,.78,.7),side*span*.5,roofY,-10.3,darkWood,timber,-side*pitch)
  detail("CopperEaves",V(.5,.6,21),side*span,10.85,0,gold,Enum.Material.Metal)
  for j=-1,1 do detail("SideMullion",V(.42,3.5,.19),side*(cx+.45),5.8,j*1.3,darkWood,timber) end
  detail("SideSill",V(.85,.35,5.2),side*(cx+.45),4.15,0,darkWood,timber)
  detail("SideLintel",V(.85,.35,5.2),side*(cx+.45),7.46,0,darkWood,timber)
 end
 for j=0,4 do
  detail("GableCladding",V(22-4.5*j,.92,.45),0,11.5+.91*j,z,dye,Enum.Material.WoodPlanks)
 end
 detail("KingPost",V(.62,5.6,.72),0,13.4,z-.26,darkWood,timber)
 detail("RoseFrame",V(2.9,2.9,.4),0,13.47,z-.8,gold,Enum.Material.Metal,math.pi/4)
 detail("RoseGlass",V(2.35,2.35,.42),0,13.47,z-.85,Color3.fromRGB(255,211,131),Enum.Material.Neon,math.pi/4)
 detail("LanternBracket",V(.3,.3,2),0,10.6,z-.7,darkWood,timber)
 for _,x in ipairs({-3.5,3.5}) do detail("SignHanger",V(.24,1.7,.24),x,12.65,-10.35,gold,Enum.Material.Metal) end
 local board=detail("ShopSign",V(8,1.55,.25),0,11.45,-10.42,darkWood,timber)
 local face=Instance.new("SurfaceGui")
 face.Face=Enum.NormalId.Front;face.CanvasSize=Vector2.new(640,124);face.LightInfluence=.2;face.Parent=board
 local label=Instance.new("TextLabel")
 label.Size=UDim2.fromScale(.94,.9);label.Position=UDim2.fromScale(.03,.05)
 label.Font=Enum.Font.Garamond;label.TextColor3=ivory;label.TextScaled=true
 label.BackgroundTransparency=1;label.Text=spec.name;label.Parent=face
 if spec.name=="Smithy" or spec.kind=="cook" then
  detail("KilnStack",V(3,17,3),7,10,5,ivory,Enum.Material.Brick)
  detail("ChimneyCap",V(3.7,.9,3.7),7,18.8,5,stone,Enum.Material.Slate)
 end
end

local facilities={
 {name="Smithy",kind="craft",ang=0.72,dist=hallDistA},
 {name="Woodworking",kind="craft",ang=1.32,dist=hallDistB},
 {name="Cookhouse",kind="cook",ang=1.96,dist=hallDistA},
 {name="Sleeping Lodge",kind="sleep",ang=2.56,dist=hallDistB},
 {name="Merchant Stall",kind="merchant",ang=3.72,dist=hallDistA},
 {name="Auction House",kind="auction",ang=4.32,dist=hallDistB},
 {name="Storage Shelter",kind="storage",ang=4.96,dist=hallDistA},
 {name="Healing Sanctuary",kind="heal",ang=5.56,dist=hallDistB},
}
for _,spec in ipairs(facilities) do
 local a=entryAngle+spec.ang
 local px,pz=center.X+math.cos(a)*spec.dist,center.Z+math.sin(a)*spec.dist
 local gy=plazaY
 local m=group(spec.name); m.ModelStreamingMode=Enum.ModelStreamingMode.Atomic; m.Parent=sanct; m:SetAttribute("SanctuaryRole",spec.kind)
 local cf=usingNewTree and CFrame.lookAt(V(px,gy,pz),V(center.X,gy,center.Z)) or (CFrame.new(px,gy,pz)*CFrame.Angles(0,a+math.pi/2,0))
 -- Grounded deep stone foundation skirt so buildings never float on slopes.
 local hW,hD=usingNewTree and 24 or 15,usingNewTree and 18 or 11
 part(m,"Foundation",V(hW,usingNewTree and 7.2 or 1.2,hD),cf*CFrame.new(0,usingNewTree and -2.6 or 0.5,0),stone,Enum.Material.Slate,true)
 part(m,"Floor",V(hW-1.4,0.6,hD-1.4),cf*CFrame.new(0,1.25,0),wood,Enum.Material.WoodPlanks,true)
 local wallH=usingNewTree and 9.5 or 4.6
 local cX,cZ=(hW*0.5-1.1),(hD*0.5-1.1)
 for _,sx in ipairs({-cX,cX}) do for _,sz in ipairs({-cZ,cZ}) do column(m,atf(cf,sx,1.45,sz),wallH+1.8,usingNewTree and 1.5 or 1.1) end end
 part(m,"BackWall",V(hW-1.4,wallH,0.7),cf*CFrame.new(0,1.5+wallH*0.5,cZ),usingNewTree and Color3.fromRGB(214,202,176) or wood,usingNewTree and Enum.Material.Plaster or Enum.Material.Wood,true)
 part(m,"SideWallL",V(0.7,wallH,hD-1.4),cf*CFrame.new(-cX,1.5+wallH*0.5,0),usingNewTree and Color3.fromRGB(214,202,176) or wood,usingNewTree and Enum.Material.Plaster or Enum.Material.Wood,true)
 part(m,"SideWallR",V(0.7,wallH,hD-1.4),cf*CFrame.new(cX,1.5+wallH*0.5,0),usingNewTree and Color3.fromRGB(214,202,176) or wood,usingNewTree and Enum.Material.Plaster or Enum.Material.Wood,true)
 if usingNewTree then
  -- Warm glowing recessed side windows & porch lanterns so the entire under-root hub glows invitingly!
  for _,sx in ipairs({-cX-0.38,cX+0.38}) do
   part(m,"GlowWindow_"..sx,V(0.25,3.2,4.4),cf*CFrame.new(sx,5.8,0),Color3.fromRGB(215,149,77),Enum.Material.Neon,false)
  end
  for _,y in ipairs({8.8,10.5}) do cylinder(m,"PorchCap",atf(cf,0,y,-cZ-1.4),.26,1.84,darkWood,Enum.Material.Metal,false) end
  local pLan=part(m,"PorchLantern",V(1.2,1.7,1.2),cf*CFrame.new(0,9.65,-cZ-1.4),Color3.fromRGB(255,204,116),Enum.Material.Neon,false)
  local pl0=Instance.new("PointLight");pl0.Color=Color3.fromRGB(255,200,112);pl0.Brightness=.58;pl0.Range=23;pl0.Parent=pLan
 end
 local roofSpan=hW*0.5+1.4
 local rp=math.atan2(usingNewTree and 5.2 or 2.6,roofSpan); local half=math.sqrt(roofSpan*roofSpan+(usingNewTree and 5.2 or 2.6)^2)+0.8
 local roofY=1.5+wallH+(usingNewTree and 2.5 or 0.5)
 part(m,"RoofWest",V(half,0.55,hD+2.4),cf*CFrame.new(-roofSpan*0.5,roofY,0)*CFrame.Angles(0,0,rp),teal,Enum.Material.Slate,false)
 part(m,"RoofEast",V(half,0.55,hD+2.4),cf*CFrame.new(roofSpan*0.5,roofY,0)*CFrame.Angles(0,0,-rp),teal,Enum.Material.Slate,false)
 part(m,"Ridge",V(0.9,0.9,hD+2.8),cf*CFrame.new(0,roofY+(usingNewTree and 2.8 or 1.3),0),gold,Enum.Material.Metal,false)
 part(m,"FrontBeam",V(hW-0.8,0.8,0.8),cf*CFrame.new(0,1.5+wallH-0.2,-cZ),darkWood,Enum.Material.Wood,false)
 if usingNewTree then
  dressHall(m,spec,cf,cX,cZ,roofSpan,rp,half,roofY)
 else
  sign(m,spec.name,atf(cf,0,0,-cZ-2.8)+V(0,1,0))
 end
 if usingNewTree and spec.name=="Woodworking" then
  for _,x in ipairs({-6,6}) do
   part(m,"JoinersBench",V(6,1.8,3),cf*CF(x,2.4,2),wood,Enum.Material.WoodPlanks,true)
   for j=1,3 do part(m,"SeasonedBoard",V(5.3,.24,.6),cf*CF(x,3.43,2+(j-2)*.8),ivory,Enum.Material.Wood,false) end
  end
 elseif spec.kind=="craft" then
  part(m,"Workbench",V(4,1.6,2),cf*CFrame.new(-2,2.2,1),wood,Enum.Material.WoodPlanks,true)
  part(m,"Anvil",V(1.2,0.9,1),cf*CFrame.new(2.4,2.0,-1),stone,Enum.Material.Metal,true)
  part(m,"Forge",V(2.4,1.4,2.4),cf*CFrame.new(4.6,2.1,2.6),stone,Enum.Material.Slate,true)
  part(m,"ForgeEmber",V(1.1,0.5,1.1),cf*CFrame.new(4.6,3.0,2.6),Color3.fromRGB(237,144,60),Enum.Material.Neon,false)
 elseif spec.kind=="cook" then
  part(m,"Hearth",V(3,1.6,3),cf*CFrame.new(0,2.2,2.6),stone,Enum.Material.Slate,true)
  cylinder(m,"CookPot",atf(cf,0,3.2,2.6),0.9,1.4,Color3.fromRGB(50,44,40),Enum.Material.Metal,false)
  part(m,"PrepTable",V(4,1.4,2),cf*CFrame.new(-3,2.1,-1),wood,Enum.Material.WoodPlanks,true)
 elseif spec.kind=="sleep" then
  for i,bx in ipairs({-4,0,4}) do
   part(m,"Cot"..i,V(2.6,0.8,4.4),cf*CFrame.new(bx,1.9,1.5),wood,Enum.Material.WoodPlanks,true)
   part(m,"Blanket"..i,V(2.4,0.3,3.2),cf*CFrame.new(bx,2.45,1.7),Color3.fromRGB(207,189,149),Enum.Material.Fabric,false)
  end
 elseif spec.kind=="merchant" then
  part(m,"Counter",V(6,1.8,1.6),cf*CFrame.new(0,2.3,-2.5),wood,Enum.Material.WoodPlanks,true)
  for i,cx in ipairs({-4,-2.6,-1.2}) do part(m,"Crate"..i,V(1.4,1.4,1.4),cf*CFrame.new(cx,2.1,2.6),Color3.fromRGB(80,57,44),Enum.Material.WoodPlanks,true) end
 elseif spec.kind=="auction" then
  part(m,"Dais",V(6,0.8,4),cf*CFrame.new(0,1.8,1.5),stone,Enum.Material.Slate,true)
  part(m,"AuctionTable",V(3,1.4,1.6),cf*CFrame.new(0,2.9,1.5),wood,Enum.Material.WoodPlanks,true)
  for _,sx in ipairs({-6.2,6.2}) do part(m,"BannerPole",V(0.25,6,0.25),cf*CFrame.new(sx,4.4,-4.2),wood,Enum.Material.Wood,false); part(m,"Banner"..sx,V(1.6,3,0.12),cf*CFrame.new(sx,4.6,-4.05),teal,Enum.Material.Fabric,false) end
 elseif spec.kind=="storage" then
  for i,cx in ipairs({-4.4,-2.8,-1.2,0.4,2,3.6}) do part(m,"StorageCrate"..i,V(1.5,1.5,1.5),cf*CFrame.new(cx,2.1,(i%2==0) and 2.8 or 1.2),Color3.fromRGB(80,57,44),Enum.Material.WoodPlanks,true) end
  part(m,"Shelf",V(12,0.35,1.6),cf*CFrame.new(0,3.6,3.6),wood,Enum.Material.WoodPlanks,false)
 elseif spec.kind=="heal" then
  part(m,"HealingBench",V(3.4,1.2,1.6),cf*CFrame.new(1,2.0,0.6),wood,Enum.Material.WoodPlanks,true)
  cylinder(m,"Basin",atf(cf,-2.6,2.4,1.4),0.9,1.5,stone,Enum.Material.Slate,true)
  cylinder(m,"BasinWater",atf(cf,-2.6,2.9,1.4),0.1,1.2,Color3.fromRGB(112,154,159),Enum.Material.Glass,false)
  for i,hx in ipairs({-4.6,4.6}) do part(m,"HerbPatch"..i,V(2.2,0.5,2.2),cf*CFrame.new(hx,1.7,-3.4),Color3.fromRGB(83,109,61),Enum.Material.Grass,false) end
 end
 local front=atf(cf,0,0,usingNewTree and -9 or -6)

 if usingNewTree then
  local pathStart=promR
  local rx,rz=center.X+math.cos(a)*pathStart,center.Z+math.sin(a)*pathStart
  beam(sanct,"Path_"..spec.name,V(rx,plazaY-0.3,rz),V(front.X,plazaY+.45,front.Z),8.0,1.2,pathc,Enum.Material.Limestone,true)

    end
    station(spec.name,cf*CF(0,1.55,-5.3),spec.kind)
 end
 local side=V(-plazaDir.Z,0,plazaDir.X)
 -- The last stretch approaches the stair tangent instead of crossing a rail.
 local gate=plaza+plazaDir*119-side*17
 local endPoint=center+plazaDir*156-side*2
 local bend=center+plazaDir*155-side*19
 beam(sanct,"Grove walk",gate-V(0,.55,0),bend-V(0,.55,0),12,1.1,wood,Enum.Material.WoodPlanks,true)
 beam(sanct,"Stair approach",bend-V(0,.55,0),endPoint-V(0,.55,0),12,1.1,wood,Enum.Material.WoodPlanks,true)
 workspace:SetAttribute("HKSanctuaryCenter",plaza)
 return sanct,stations
end
return build
