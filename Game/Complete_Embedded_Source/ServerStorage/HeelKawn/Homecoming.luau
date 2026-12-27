-- Light at the Fork. Decorative village fittings have no inventory, cost or collision authority.
local M={}
local rgb=Color3.fromRGB
local oak,cut,brass,teal,linen,glow=rgb(87,53,36),rgb(143,90,55),rgb(202,146,72),rgb(32,90,83),rgb(237,209,155),rgb(255,203,110)
local vec=Vector3.new
local function part(parent,name,cf,size,color,material)
 local p=Instance.new("Part")
 p.Name=name;p.Size=size;p.CFrame=cf;p.Material=material or Enum.Material.Wood
 p.Color=color;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
 p.Parent=parent
 return p
end
local function lamp(parent,base)
 local center=part(parent,"Lantern",base,vec(.53,.86,.53),glow,Enum.Material.Neon)
 for _,side in ipairs({-1,1}) do
  part(parent,"Cap",base*CFrame.new(0,.47*side,0),vec(.76,.12,.76),brass,Enum.Material.Metal)
  for _,z in ipairs({-1,1}) do
   part(parent,"Rib",base*CFrame.new(.285*side,0,.285*z),vec(.055,.92,.055),oak)
  end
 end
 local light=Instance.new("PointLight");light.Color=glow;light.Range=12;light.Brightness=1.25;light.Shadows=false;light.Parent=center
 return light
end
function M.raise(store)
 local m=Instance.new("Model");m.Name="The Fork"
 local b=CFrame.new(store.Position+vec(0,0,-3.68))
 local function board(n,x,y,z,w,h,d,c,angle,mat)
  return part(m,n,b*CFrame.new(x,y,z)*CFrame.Angles(0,0,math.rad(angle or 0)),vec(w,h,d),c,mat)
 end
 for _,sign in ipairs({-1,1}) do
  board("Pillar",sign*3.55,3.48,0,.38,7.55,.38,oak)
  for _,h in ipairs({.52,4.95,6.87}) do board("Binding",sign*3.55,h,0,.47,.17,.47,brass,0,Enum.Material.Metal) end
  board("Stone foot",sign*3.55,.25,0,.74,.98,.74,rgb(92,96,84),0,Enum.Material.Slate)
  board("Brace",sign*2.88,5.6,0,.24,2.08,.27,cut,-sign*43)
  board("Rafter",sign*2.08,7.48,0,4.65,.25,.53,cut,-sign*18)
  board("Eave",sign*2.11,7.69,0,4.58,.14,2.3,teal,-sign*18,Enum.Material.Slate)
  board("Roof trim",sign*2.11,7.71,1.14,4.62,.17,.12,brass,-sign*18)
  board("Cord",sign*2.58,5.73,.5,.06,1,.06,brass)
  lamp(m,b*CFrame.new(sign*2.58,4.78,.5))
  -- A stitched, split-tail banner on each side of the crest.
  local x=sign*1.73
  board("Banner",x,5.05,.22,1.02,2.1,.09,teal,0,Enum.Material.Fabric)
  board("Hem",x,4.16,.28,1.04,.09,.035,linen)
  board("Star",x,5.02,.28,.46,.46,.065,brass,45)
  board("Inlay",x,5.02,.32,.24,.24,.045,teal,45)
 end
 board("Lintel",0,6.25,0,8.9,.41,.64,oak)
 board("Lintel trim",0,6.5,0,9,.07,.71,brass)
 board("Crest",0,6.45,.47,1.56,1.56,.22,teal,45)
 board("Dawn",0,6.83,.61,.41,.41,.075,glow,45,Enum.Material.Neon)
 board("Stem",0,6.19,.61,.09,.78,.06,linen)
 for _,k in ipairs({-1,1}) do
  board("Branch",.25*k,6.34,.61,.68,.09,.06,linen,35*k)
  board("Root",.16*k,5.89,.61,.4,.07,.06,brass,-27*k)
 end
 m.Parent=store
 return m
end
function M.founder(store)
 if not store or store:FindFirstChild("FoundersLight") then return end
 local mark=Instance.new("Model");mark.Name="FoundersLight"
 local b=CFrame.new(store.Position+vec(0,8.87,-3.68))
 part(mark,"Finial",b*CFrame.new(0,-.53,0),vec(.35,.92,.35),oak)
 local flame=lamp(mark,b)
 flame.Range=17;flame.Brightness=1.7
 part(mark,"Crown",b*CFrame.new(0,.87,0)*CFrame.Angles(0,0,math.pi/4),vec(.53,.53,.53),brass,Enum.Material.Metal)
 mark.Parent=store
end
function M.advance(p,store,tick)
 local j=p.firstJourney
 if not j or not p.isPlayer or p.observerMode then return end
 if j.shared and j.tool and j.placed and not j.lantern then
  j.lantern=tick
  M.founder(store)
  return "The third lantern shines above the village store. Your first build is marked in the Field book."
 end
 if j.lantern and j.bench and not j.maker then
  j.maker=tick
  local g=p.heritage
  if g and g.credits<5 then g.credits=g.credits+1;return "The workbench is ready. You earned a chance in Origins." end
  return "The workbench is ready. Try a hafted tool nearby."
 end
end
return M
