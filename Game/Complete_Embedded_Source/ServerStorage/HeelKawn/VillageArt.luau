local A={}
local cf,ang,v,rgb=CFrame.new,CFrame.Angles,Vector3.new,Color3.fromRGB
local oak,linen,iron,brass=rgb(89,58,42),rgb(235,215,169),rgb(67,72,76),rgb(190,140,68)
local mat=Enum.Material
local town,sails,models,feasts
local function seed(s)
 local roll=7
 for i=1,#s do roll=(roll*31+s:byte(i))%49157 end
 return roll
end
function A.init(t)town=t;sails={};models={};feasts={} end
function A.hair(p,fit,d,i)
 local head=p.model:FindFirstChild("Head")
 if not head then return end
 local n=seed(tostring(p.identityKey or p.name))
 local hair=({rgb(57,40,32),rgb(99,57,37),rgb(141,84,46),rgb(53,48,48),rgb(163,121,71)})[n%5+1]
 if p.isElder then hair=rgb(153,143,125) end
 local helm=p.profession=="Miner" or p.profession=="Guard"
 local hat=p.profession=="Farmer"
 local profile=helm and iron or hat and rgb(160,115,57) or hair
 fit(head,"Crown",0,.46,.04,1.19,.36,1.15,profile,helm and mat.Metal or mat.Fabric)
 fit(head,"Nape",0,.09,.5,1.05,.67,.22,hair,mat.Fabric)
 for _,side in ipairs({-1,1}) do
  fit(head,"Temple",side*.52,.17,.04,.16,.46,.82,hair,mat.Fabric)
  local boot=p.model:FindFirstChild(side==1 and "Right Leg" or "Left Leg")
  if boot then
   fit(boot,"Boot",0,-.74,-.05,1.04,.52,1.14,d[4],mat.Fabric)
   fit(boot,"Gaiter",0,-.46,0,1.055,.12,1.06,d[2],mat.Fabric)
  end
 end
 if helm or hat then
  fit(head,"Brim",0,.31,0,hat and 1.97 or 1.34,.11,hat and 1.76 or 1.28,hat and profile or brass,hat and mat.Fabric or mat.Metal)
  fit(head,"Band",0,.45,-.55,1.2,.12,.08,d[1],mat.Fabric)
 else
  fit(head,"Fringe",n%2==1 and .26 or -.24,.33,-.51,.62,.22,.18,hair,mat.Fabric,n%2==1 and -.18 or .18)
  if n%3==1 then fit(head,"Plait",.27,-.36,.6,.28,.91,.19,hair,mat.Fabric,.13) end
 end
 local torso=p.model:FindFirstChild("Torso")
 if torso then
  -- Sash tab & tunic hem transitioning organically from torso (no z-fighting with base Belt/Mantle/Clasp)
  fit(torso,"BeltTab",.28,-1.08,-.57,.18,.44,.07,oak,mat.Leather or mat.Fabric)
  fit(torso,"BeltTrim",0,-.78,0,2.10,.10,1.11,brass:Lerp(oak,.4),mat.Metal)
  -- Subtle tunic hem / tabard skirt so legs transition organically from torso
  fit(torso,"TunicHem",0,-1.02,0,2.06,.34,1.06,d[2]:Lerp(oak,.12),mat.Fabric)
  -- Profession-specific silhouettes
  if p.profession=="Trader" then
   fit(torso,"Leather satchel",.68,-.48,-.66,.68,.62,.34,oak,mat.Leather or mat.Fabric)
   fit(torso,"Latch",.68,-.39,-.84,.14,.18,.06,brass,mat.Metal)
   fit(torso,"CrossStrap",0,.02,-.54,2.02,.18,.08,oak,mat.Leather or mat.Fabric,.72)
  elseif p.profession=="Miner" or p.profession=="Guard" then
   fit(torso,"ChestApron",0,-.12,-.54,1.42,1.35,.10,iron:Lerp(oak,.25),mat.Leather or mat.Fabric)
   for _,side in ipairs({-1,1}) do
    fit(torso,"Pauldron",side*1.12,.76,0,.78,.36,1.14,p.profession=="Guard" and iron or oak,p.profession=="Guard" and mat.Metal or (mat.Leather or mat.Fabric),side*-.22)
   end
  elseif p.profession=="Builder" or p.profession=="Woodcutter" then
   fit(torso,"WorkApron",0,-.36,-.54,1.52,1.18,.09,oak:Lerp(linen,.18),mat.Fabric)
   fit(torso,"ToolLoop",-.72,-.72,-.56,.20,.30,.12,iron,mat.Metal)
  elseif p.profession=="Farmer" then
   fit(torso,"SeedPouch",-.66,-.64,-.58,.48,.46,.28,linen:Lerp(oak,.32),mat.Fabric)
  end
 end
 -- Wrapped bracers / sleeve cuffs on arms
 for _,armName in ipairs({"Left Arm","Right Arm"}) do
  local arm=p.model:FindFirstChild(armName)
  if arm then
   fit(arm,"WristTrim",0,-.36,0,1.07,.09,1.07,brass,mat.Metal)
     end
 end
 -- Elder beard detail for visual age distinction
 if p.isElder and head then
  fit(head,"Beard",0,-.42,-.46,.82,.56,.24,rgb(168,160,145),mat.Fabric)
 end
end
function A.tree(trunk,f,j,position)
 local style=math.floor(math.abs(position.X*13.41+position.Z*19.63))%5
 local shade=math.floor((position.X-position.Z)%15)-7
 local base=({rgb(44,87,72),rgb(104,133,69),rgb(75,112,78),rgb(145,136,69),rgb(63,102,69)})[style+1]
 local lift=math.clamp((f.Position.Y-trunk.Position.Y)/7,0,1)
 f.Color=base:Lerp(rgb(173,183,102),lift*.35):Lerp(rgb(24,55,50),(.08+shade*.009)*j/4)
 local size=f.Size
 if style==0 then
  local w=8.1-j*.94
  f.Size=v(w,3.6,w);f.CFrame=cf(trunk.Position+v(0,1.1+j*1.25,0))*ang(0,j*.56,0)
  f.Shape=Enum.PartType.Block
  f.Color=base:Lerp(rgb(109,147,105),j*.078)
 elseif style==2 then
  f.Size=v(size.X*.86,size.Y*1.65,size.Z*.82)
  f.Position=f.Position+v(0,.4*j,0)
 else
  f.Size=v(size.X*1.32,size.Y*.9,size.Z*1.27)
  f.CFrame=cf(f.Position)*ang(j*.07,style*1.41,j*.11)
 end
 if j==1 then
  trunk.Color=style==2 and rgb(170,154,125) or rgb(85+shade,61+shade,43)
  trunk:SetAttribute("TreeSpecies",({"Mountain fir","Alder","Birch","Copper beech","Oak"})[style+1])
 end
end
function A.house(q,trim,palette,roof)
 local w,h=q.w,q.h
 local tone=palette[q.town]
 for _,d in ipairs({-1,1}) do
  trim("Diagonal brace",d*(w-1.56),10.84,h+.43,.31,3.62,.36,oak,nil,-.73*d)
  trim("Corbel",d*(w-.46),11.8,h+.52,.64,.9,.87,oak)
  trim("Cornerstone",d*(w-.35),.86,h,.99,1.7,1.02,iron,mat.Slate)
  if q.kind=="House" then
   for x=-w+8,w-8,16 do
    local at=x+d*5
    trim("Sill",at,2.72,h+.58,4.36,.29,.74,oak)
    trim("Upper glazing bar",at,6.56,h+.34,3.25,.16,.24,oak)
    trim("Shutter",at-d*2.04,5,h+.38,.77,4.4,.24,tone)
    for k=-1,1,2 do trim("Hinge",at-d*2.04,5+k*1.3,h+.54,.83,.18,.09,iron,mat.Metal) end
   end
  end
  if q.town==2 then
   trim("Ashlar pier",d*(w-.62),3.28,-h,.87,6.42,.85,iron,mat.Brick)
  elseif q.town==3 then
   trim("Bargeboard finial",d*(w+.12),13.49,h+.67,.4,2.2,.53,brass,mat.Metal,-d*.2)
  else
   trim("Hanging planter",d*(w-.84),7.64,h+.9,1.46,.68,1.15,oak)
   trim("Trailing leaves",d*(w-.84),8.08,h+1,1.72,.69,1.4,rgb(96,132,77),mat.Grass)
  end
 end
 local pitch=({.48,.62,.37})[q.style]
 for x=-w+8,w-8,16 do
  for _,side in ipairs({-1,1}) do
   for k=1,3 do
    local u=2*k
    trim("Tile course",x+side*u,13.35+(8.5-u)*math.tan(pitch),0,.38,.18,h*2+1.91,roof:Lerp(iron,.24),mat.RoofShingles or mat.Slate,-side*pitch)
   end
  end
  trim("Gable oculus",x,13.92,h+.29,1.18,1.18,.38,tone,mat.WoodPlanks,.785)
  trim("Pin",x,13.92,h+.5,.44,.44,.14,brass,mat.Metal,.785)
 end
 if q.kind=="Workshop" then
  trim("Trade sign",w-3,8.16,h+1,4.3,2.76,.38,tone)
  trim("Hammer haft",w-3,7.99,h+1.25,.28,2,.15,linen,nil,.48)
  trim("Hammer face",w-3.4,8.71,h+1.29,1.55,.59,.21,brass,mat.Metal,.48)
 end
end
function A.draw(i,k,r)
 local key=i..k
 if models[key] then models[key]:Destroy() end
 sails[key]=nil
 if r.stage<=0 then return end
 local m=town.makeModel(town.root,town.title(i).." "..k);models[key]=m
 local b=cf(r.x,r.y,r.z);local paint=town.colors[i]
 local function p(name,x,y,z,w,h,d,c,mt,a)
  local part=town.part(m,name,b*cf(x,y,z)*ang(0,0,a or 0),v(w,h,d),c,mt)
  part.CanQuery=true;part:SetAttribute("VillageWork",key)
  return part
 end
 if k=="well" then
  for j=0,11 do
   local f=b*ang(0,j*math.pi/6,0)
   local a=p("Well stone",0,1,0,1.63,2,.88,j%2==0 and iron or rgb(102,104,102),mat.Slate)
   a.CFrame=f*cf(0,1,3)
  end
  if r.stage>=2 then
   for _,side in ipairs({-1,1}) do p("Posts",side*3,4,0,.57,8,.56,oak) end
   p("Winch",0,5,0,7,.46,.46,oak);p("Rope",0,3.36,0,.1,3.24,.1,linen)
  end
  if r.stage==3 then
   local water=p("Water",0,1.55,0,.14,5.2,5.2,rgb(76,129,131),mat.Glass,math.pi/2);water.Shape=Enum.PartType.Cylinder
   p("Pail",0,2.34,0,1.46,1.19,1.44,oak);p("Hoop",0,2.7,0,1.5,.18,1.5,iron,mat.Metal)
   for _,d in ipairs({-1,1}) do p("Tiles",d*2.15,8.12,0,4.9,.38,6,paint,mat.RoofShingles or mat.Slate,-.37*d) end
  end
 else
  p("Foundation",0,.47,0,10,.93,10,iron,mat.Slate)
  if r.stage>=2 then
   for x=-4,4,8 do for z=-4,4,8 do p("Tower",x,6,z,.77,12,.77,oak) end end
   p("Cross tie",0,10,0,9,.61,9,oak)
  end
  if r.stage==3 then
   p("Whitewash",0,6,0,7.95,11,7.95,linen,mat.Plaster or mat.Sandstone)
   p("Press",0,2,-4,4,3.9,.35,oak)
   for _,d in ipairs({-1,1}) do
    p("Tiles",d*2.65,13,0,6.2,.52,11,paint,mat.RoofShingles or mat.Slate,-d*.48)
    p("Lamp",d*3,6,-4.06,1.3,2,.21,brass,mat.Glass)
   end
   p("Hub",0,8,-5,1.2,1.2,1.9,oak)
   local a={hub=b*cf(0,8,-5.7),blades={},angle=0};sails[key]=a
   for j=1,4 do
    local arm=p("Wind sail",0,8,-5.7,1.09,5.5,.27,paint,mat.Fabric)
    a.blades[j]=arm
   end
  end
 end
end
function A.move(dt)
 for _,a in pairs(sails) do
  a.angle=(a.angle+dt*.62)%(math.pi*2)
  for j,part in ipairs(a.blades) do part.CFrame=a.hub*ang(0,0,a.angle+j*math.pi*.5)*cf(0,3.12,0) end
 end
end
function A.clearFestival(i)if feasts[i] then feasts[i]:Destroy();feasts[i]=nil end end
function A.festival(i,pos,title)
 A.clearFestival(i)
 local m=town.makeModel(town.root,title);feasts[i]=m
 for j=-4,4 do
  local f=cf(pos+v(j*1.12,5.5+j*j*.066,.5))
  town.part(m,"Bunting",f*ang(0,0,.785),v(.83,.83,.08),j%2==0 and town.colors[i] or linen,mat.Fabric)
 end
end
return A
