-- A settlement owns surveyed lots. Only IDs and ordinary numbers cross a checkpoint.
local T={}
T.veil=require(script.Parent.Amarith)
T.range=require(script.Parent.GreatRange)
local Art=require(script.Parent.VillageArt)
T.life=require(script.Parent.VillageLife)
local Beasts=require(game:GetService("ServerStorage").HeelKawn.Beasts)
local S=require(game:GetService("ServerStorage").HeelKawn.Stewardship)
T.steward=S
local v,cf,ang,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local M=Enum.Material
local timber,ivory,slate,amber=rgb(81,49,36),rgb(238,213,168),rgb(66,69,78),rgb(179,132,70)
local paint={rgb(47,115,99),rgb(172,73,49),rgb(58,95,142),rgb(111,72,126),rgb(53,79,86)}
local baseSites={{400,1300,52},{-1150,-720,52},{1630,-720,52},{8,516,28},{0,-290,56}}
local LARGE_MAINLAND_PROFILE=371
local sites=baseSites
local function scaledSite(x,z,profile)
 if profile==LARGE_MAINLAND_PROFILE then local s=math.sqrt(3);return x*s,z*s end
 return x,z
end
local function scaledSites(profile)
 local out={}
 for i,a in ipairs(baseSites) do
  local x,z=scaledSite(a[1],a[2],profile)
  out[i]={x,z,a[3]}
 end
 return out
end
local dims={{1,1,16},{2,1,24},{2,2,32},{3,2,48}}
local function part(m,n,f,size,c,mat)
 local a=Instance.new("Part");a.Name=n;a.Size=size;a.Anchored=true;a.CanCollide=false;a.CanTouch=false;a.CanQuery=false
 a.CFrame=f;a.Color=c;a.Material=mat or M.WoodPlanks;a.Parent=m;return a
end
local function model(root,n)
 local m=Instance.new("Model");m.Name=n;m.Parent=root;return m
end
local function lantern(p)
 local l=Instance.new("PointLight");local small=p.Name=="Oath light"
 p.Color=rgb(216,154,83);l.Color=rgb(249,187,113);l.Range=small and 6 or 11;l.Brightness=small and .09 or .31;l.Parent=p;S.lamp(l)
end
local function sign(p,text)
 local g=Instance.new("BillboardGui");g.Size=UDim2.fromOffset(200,40);g.StudsOffset=v(0,2,0);g.MaxDistance=85;g.Parent=p
 local a=Instance.new("TextLabel");a.BackgroundTransparency=1;a.Size=UDim2.fromScale(1,1);a.Font=Enum.Font.Garamond;a.TextSize=18;a.TextColor3=ivory;a.TextStrokeTransparency=.15;a.Text=text;a.Parent=g
end
 function T.terrain()
 T.range.raise()
 local profile=workspace:GetAttribute("HKRangeProfile")
 local activeSites=scaledSites(profile)
 -- Repaint only mainland uplands above beach level, before saved terrain edits.
 if profile==LARGE_MAINLAND_PROFILE then
  for x=-3456,3455,384 do
   for z=-3456,3455,384 do
    local dx,dz=x+192,z+192
    local radius=math.sqrt(dx*dx+dz*dz)
    local ceiling=4*math.floor((185+65*math.noise(dx/990,dz/990)-math.max(0,radius-2700)*.12)/4)
    if ceiling>48 then
     local box=Region3.new(v(x,48,z),v(x+384,ceiling,z+384))
     workspace.Terrain:ReplaceMaterial(box,4,M.Snow,M.Grass)
     workspace.Terrain:ReplaceMaterial(box,4,M.Sand,M.Grass)
     workspace.Terrain:ReplaceMaterial(box,4,M.Sandstone,M.LeafyGrass)
    end
   end
   task.wait()
  end
 end

 -- Soft organic meadow clearings (no stark 224x224 square dirt slabs).
 -- Preserves flat buildable elevation while keeping natural grass & valley blend.
 for i,r in ipairs(activeSites) do if i~=4 then
  local x,y,z=r[1],r[3],r[2]
  local rad=i==5 and 38 or 118
  local innerMat=i==3 and M.Grass or M.LeafyGrass
  if i<=3 and profile==LARGE_MAINLAND_PROFILE then
   -- Feather the survey edge with overlapping banks, keeping the buildable centre.
   for j=1,22 do
    local a=j*math.pi/11
    local cx,cz=x+math.cos(a)*103,z+math.sin(a)*103
    local width=35+13*math.sin(j*4.1+i)
    workspace.Terrain:FillCylinder(cf(cx,y+31,cz),50,width,M.Air)
    workspace.Terrain:FillCylinder(cf(cx,y-13,cz),20,width,innerMat)
   end
  end
  workspace.Terrain:FillCylinder(cf(x,y+26,z),52,rad+6,M.Air)
  workspace.Terrain:FillCylinder(cf(x,y-8,z),16,rad,M.Grass)
  workspace.Terrain:FillCylinder(cf(x,y-1,z),2,rad*0.56,innerMat)
 end end
end
local function dress(q)
 local C=T.C
 local anchor=C.visualForPlan(q.roof)
 if not anchor then return end
 local b=cf(q.x,q.y,q.z)*ang(0,q.face*math.pi/180,0)
 local h,w=q.h,q.w
 local c=paint[q.style]:Lerp(paint[q.town],.48)
 local function trim(n,x,y,z,a,d,e,col,mat,r)
  local bit=part(anchor,n,b*cf(x,y,z)*ang(0,0,r or 0),v(a,d,e),col,mat);bit.CanQuery=true;return bit
 end
 -- Each bay has a pitched roof, tied ridge, and its own lit entrance.
 for x=-w+8,w-8,16 do
  local pitch=({.48,.62,.37})[q.style]
  for _,side in ipairs({-1,1}) do
   trim("Glazed shingles",x+side*4.25,13+4.25*math.tan(pitch),0,8.65/math.cos(pitch),.55,h*2+2,c,M.Slate,-side*pitch)
   if q.kind=="House" then
    trim("Oak frame",x+side*5,5,h+.04,3.65,5,.32,timber)
    trim("Lamplit panes",x+side*5,5,h+.24,3,4.35,.12,rgb(184,139,83),M.Glass)
    trim("Transom",x+side*5,5,h+.35,3.3,.22,.16,timber)
    trim("Mullion",x+side*5,5,h+.35,.22,4.5,.16,timber)
   end
   for _,z in ipairs({-h,h}) do
    trim("Gable truss",x+side*4.25,13+4.25*math.tan(pitch),z+math.sign(z)*.94,8.75/math.cos(pitch),.55,.32,timber,nil,-side*pitch)
   end
  end
  trim("Ridge cap",x,13+8.5*math.tan(pitch),0,.7,.65,h*2+2.45,timber)
  for k=1,4 do
   for _,z in ipairs({-h,h}) do trim("Gable plaster",x,13+(k-.5)*2*math.tan(pitch),z,17-4*k,2*math.tan(pitch)+.1,.3,ivory) end
  end
 end
 for _,d in ipairs({-1,1}) do
  trim("Tie",0,12.35,h*d,w*2+.8,.68,.82,timber)
  trim("Plinth",w*d,.53,0,.75,1.06,2*h,slate,M.Slate)
  for z=-h,h,16 do trim("Corner post",w*d,6.5,z,.76,12.4,.76,timber) end
 end
 if q.style==2 then
  trim("Chimney",w-4,15,-h+4,2.1,9,2.1,slate,M.Brick)
  trim("Chimney cap",w-4,19.5,-h+4,2.6,.8,2.6,timber)
 elseif q.style==3 then
  trim("Canopy",0,7,h+1.5,2*w+.8,.5,3.3,c)
  for x=-w+1,w-1,4 do trim("Valance",x,6.52,h+3,1.9,.62,.22,ivory) end
 else
  for _,d in ipairs({-1,1}) do trim("Ivy",d*(w-.9),9,h+.35,1.45,5.6,.5,rgb(79,131,76),M.Grass) end
 end
 Art.house(q,trim,paint,c)
 lantern(trim("Porch lantern",-w+5,7.2,h+.5,.76,1.2,.76,amber,M.Neon))
 for _,id in ipairs(q.walls) do local a=C.visualForPlan(id);if a and a:IsA("BasePart") then a.Color=ivory end end
end
local function index(p)
 for i,t in ipairs(T.R.towns) do if t.id==tostring(p.settlementId or "founding") then return i end end
 return 1
end
local function nearest(pos)
 local k,dist=1,math.huge
 for i,t in ipairs(T.R.towns) do local d=(pos-t.center).Magnitude;if d<dist then k,dist=i,d end end
 return k,dist
end
local offsets={{-46,-42},{46,-42},{-46,42},{46,42},{-80,-42},{80,-42},{-80,42},{80,42},{0,42},{-46,91},{46,91},{-80,91},{80,91},{-46,-91},{46,-91},{-80,-91},{80,-91},{0,91},{0,-91},{-64,0},{64,0},{-96,0},{96,0}}
local function vacant(i,x,z,w,h)
 if T.life.intersects(i,x,z,w,h) then return false end
 if math.abs(x-T.R.towns[i].center.X)+w>108 or math.abs(z-T.R.towns[i].center.Z)+h>108 then return false end
 for _,q in ipairs(T.state.buildings) do
  if math.abs(x-q.x)<w+q.w+4 and math.abs(z-q.z)<h+q.h+5 then return false end
 end
 if T.C.hasComponentsNearXZ(x,z,math.max(w,h)+2) then return false end
 for _,a in ipairs(workspace:GetPartBoundsInBox(cf(x,T.R.towns[i].center.Y+6,z),v(w*2+1,13,h*2+2))) do
  if a.CanCollide or a.Name=="HumanoidRootPart" or a:GetAttribute("ResourceKind") then return false end
 end
 return true
end
local function make(q,kind)
 local rows={}
 local function add(k,x,y,z,r)
  local s=q.face==0 and 1 or -1
  rows[#rows+1]={type=k,position=v(q.x+x*s,q.y+y,q.z+z*s),rotationY=(q.face+(r or 0))%360}
 end
 local w,h=q.w,q.h
 for x=-w+8,w-8,16 do for z=-h+8,h-8,16 do add("grand_floor",x,.25,z) end end
 for x=-w+8,w-8,16 do
  add("grand_wall",x,6.5,-h+.25)
  if q.kind=="House" then add("grand_door",x,6.5,h-.25)
  else for _,d in ipairs({-1,1}) do add("grand_post",x+d*7,6.5,h-.7) end end
 end
 if q.kind=="House" then
  for z=-h+8,h-8,16 do for _,side in ipairs({-1,1}) do add("grand_wall",side*(w-.25),6.5,z,90) end end
 end
 for x=-w+8,w-8,16 do for z=-h+8,h-8,16 do add("grand_roof",x,12.75,z) end end
 if q.kind=="House" then
  add("bed",-w+3,1.05,-h+4);add("chest",w-3,1.4,-h+2);add("workbench",w-3,1.8,h-4)
 elseif q.kind=="Workshop" then add("workbench",0,1.8,-h+3)
 else add(kind,-4.5,.5+T.C.getComponentType(kind).size.Y/2,-3) end
 return rows
end
local function remember(p,rows,tick)
 local s=p:sparkState();s.facilities=s.facilities or {}
 for _,r in ipairs(rows) do
  if r.type=="bed" or r.type=="chest" or r.type=="workbench" or r.type=="hearth" or r.type=="garden_bed" then
   local k=r.type
   s.facilities[k]={id=r.id,incarnation=r.incarnation,tick=tick}
   if k=="chest" then s.storageId=r.id;s.storageIncarnation=r.incarnation end
   T.resolve(p,k,r)
  end
 end
end
local function finish(p,q,rows,tick)
 q.walls={}
 for _,r in ipairs(rows) do
  if r.type=="grand_roof" then q.roof=r.id;q.roofLife=r.incarnation end
  if r.type=="workbench" then q.bench=r.id;q.benchLife=r.incarnation end
  if r.type=="grand_wall" then table.insert(q.walls,r.id) end
 end
 T.state.buildings[#T.state.buildings+1]=q
 if q.kind=="Workshop" and (T.state.works[q.town].spares or 0)>0 then T.showKits(q.town) end
 if q.kind=="House" then
  p.homeSite={x=q.x,z=q.z,groundY=q.y,hx=q.w,hz=q.h,yardMargin=4}
  p.shelterSite=nil;p.shelterOkTick=tick
 end
 remember(p,rows,tick)
 local ok,why=pcall(dress,q);if not ok then warn("Facade "..tostring(why)) end
end
local function room(p,i,kind,cost,tick)
 local C=T.C
 for _,q in ipairs(T.state.buildings) do
  if q.town==i and q.kind=="Lodge" and C.getComponent(q.roof) then
   for _,d in ipairs({{-4.5,-3},{4.5,-3},{-4.5,3},{4.5,3}}) do
    local pos=v(q.x+d[1],q.y+.5+C.getComponentType(kind).size.Y/2,q.z+d[2])
    if C.getOverheadCover(pos,q.y+5) then
     local rows={{type=kind,position=pos,rotationY=0}}
     local ok=C.installPlan(p,rows,cost,kind,tick)
     if ok then remember(p,rows,tick);return rows end
    end
   end
  end
 end
end
function T.build(p,kind,style,size,tick,rejected)
 if not p or not p.model or not p.model.PrimaryPart or not p.alive then return false,"Builder unavailable" end
 -- All autonomous ordinary buildings use the paid modular executor.
 if not p.isPlayer then return false,"Autonomous construction requires local modular planning" end
 local main=kind=="House" or kind=="Workshop"
 local i=index(p)
 if p.isPlayer then
  local dist;i,dist=nearest(p.model.PrimaryPart.Position)
  if dist>165 then return false,"Visit a village to commission a building." end
 end
 if not dims[size] or not paint[style] or style>3 or (not main and not ({bed=true,chest=true,workbench=true,hearth=true,garden_bed=true})[kind]) then return false,"Unknown plan" end
 local d=dims[kind=="Workshop" and 1 or size]
 if not main and not p.isPlayer then
  local old=(p:sparkState().facilities or {})[kind]
  local f=old and T.C.getComponent(old.id)
  if f and old.incarnation==f.incarnation and f.progress==1 and f.type==kind and (f.position-T.R.towns[i].center).Magnitude<162 and (kind=="garden_bed" or T.C.getOverheadCover(f.position,f.position.Y+4)) then
   T.resolve(p,kind,f);return true,"Already installed.",{f}
  end
 end
 local cost=main and {wood=d[3]} or T.C.getComponentType(kind).cost
 if not main and (p.inventory["kit_"..kind] or 0)>0 then cost={["kit_"..kind]=1} end
 for k,n in pairs(cost) do if (p.inventory[k] or 0)<n then return false,"Need "..n.." "..k end end
 local center=T.R.towns[i].center
 if not main and kind~="garden_bed" then
  local rows=room(p,i,kind,cost,tick)
  if rows then S.advance(i,kind,tick,p.identityKey);return true,"Installed in the covered lodge.",rows end
 end
 local last="All plots occupied"
 local w,hx=d[1]*8,d[2]*8
 if not main then w=8;hx=8 end
 local options=offsets
 if size>1 and main then options={{-64,-42},{64,-42},{-64,42},{64,42},{-64,90},{64,90},{-64,-90},{64,-90}} end
 if kind=="garden_bed" then
  options={};w=2;hx=2
  for x=-88,88,8 do if math.abs(x)>36 then table.insert(options,{x,7});table.insert(options,{x,-7}) end end
 end
 for _,o in ipairs(options) do
  local x,z=center.X+o[1],center.Z+o[2]
  if vacant(i,x,z,w,hx) then
   local gp=T.R.ground(x,z)
   if gp and not (rejected and rejected[gp.X..":"..gp.Z]) then
    if main and not p.isPlayer and rejected~=nil then
     local approach=gp+v(0,3,(o[2]>0 and -1 or 1)*(hx+5))
     if (p.model.PrimaryPart.Position-approach).Magnitude>4 then return false,"Approach planned plot",approach,gp end
    end
    local q={town=i,x=x,y=gp.Y,z=z,kind=main and kind or "Lodge",face=o[2]>0 and 180 or 0,style=style,w=w,h=hx,owner=p.identityKey}
    local rows=kind=="garden_bed" and {{type=kind,position=gp+v(0,.2,0),rotationY=0}} or make(q,kind)
    local ok,why=T.C.installPlan(p,rows,cost,kind,tick)
    if ok then
     if kind=="garden_bed" then remember(p,rows,tick) else finish(p,q,rows,tick) end
     S.advance(i,kind,tick,p.identityKey)
     return true,T.R.towns[i].name.."   /   "..kind.." completed",rows
    end
    last=why
   end
  end
 end
 return false,last
end
local kitVisual={}
-- Establish a workplace from existing paid physical components, not a facade.
function T.modularSpace(site,owner,stand)
 if not site or not stand or math.abs(stand.X-site.x)>=site.hx or math.abs(stand.Z-site.z)>=site.hz then return end
 local fi,ri=T.C.floorAt(stand,stand.Y-3),T.C.getOverheadCover(stand,stand.Y+2)
 if not fi or not ri then return end
 local floor,roof=T.C.getComponent(fi),T.C.getComponent(ri)
 local function valid(c)
  return c and c.progress>=1 and T.C.validIncarnation(c.incarnation) and c.payment and c.payment.payer==owner and math.abs(c.position.X-site.x)<=site.hx and math.abs(c.position.Z-site.z)<=site.hz
 end
 if valid(floor) and valid(roof) and T.C.isFloor(floor.type) and T.C.isRoof(roof.type) then return floor,roof end
end
function T.registerModularWorkshop(p,site,c,stand,tick)
 if not p or not p.alive or p.isChild or not c or c.type~="workbench" or c.progress<1 or not T.C.validIncarnation(c.incarnation) or not c.payment or c.payment.payer~=p.identityKey then return false end
 if not site or not stand or T.C.getComponent(c.id)~=c or (stand-c.position).Magnitude>9 or math.abs(c.position.X-site.x)>=site.hx or math.abs(c.position.Z-site.z)>=site.hz then return false end
 local floor,roof=T.modularSpace(site,p.identityKey,stand)
 if not floor then return false end
 local i=index(p)
 local existing
 for _,q in ipairs(T.state.buildings) do
  if q.kind=="Workshop" and q.modular and q.owner==p.identityKey and q.town==i and q.x==site.x and q.z==site.z and q.y==site.groundY and q.w==site.hx and q.h==site.hz then existing=q;break end
  if q.kind=="Workshop" and q.bench==c.id and q.benchLife==c.incarnation then return false end
 end
 if existing and T.modularBench(existing)==c then return true end
 local q={town=i,kind="Workshop",modular=true,site=table.clone(site),x=site.x,y=site.groundY,z=site.z,w=site.hx,h=site.hz,owner=p.identityKey,bench=c.id,benchLife=c.incarnation,roof=roof.id,roofLife=roof.incarnation,floor=floor.id,floorLife=floor.incarnation,stand={x=stand.X,y=stand.Y,z=stand.Z},walls={}}
 if existing then
  q.uses=existing.uses;q.lastUse=existing.lastUse
  for k,value in pairs(q) do existing[k]=value end
 else T.state.buildings[#T.state.buildings+1]=q end
 S.advance(i,"Workshop",tick,p.identityKey)
 if (T.state.works[i].spares or 0)>0 then T.showKits(i) end
 return true
end
function T.modularBench(q)
 local c=q.bench and T.C.getComponent(q.bench)
 if not c or c.incarnation~=q.benchLife or c.progress<1 or c.type~="workbench" or not c.payment or c.payment.payer~=q.owner or not q.stand then return end
 local floor,roof=T.modularSpace(q.site,q.owner,v(q.stand.x,q.stand.y,q.stand.z))
 if floor and floor.id==q.floor and floor.incarnation==q.floorLife and roof.id==q.roof and roof.incarnation==q.roofLife then return c,q end
end
function T.bench(i)
 for _,q in ipairs(T.state.buildings) do
  if q.kind=="Workshop" and q.town==i and q.modular then
   local c=T.modularBench(q);if c then return c,q end
  elseif q.kind=="Workshop" and q.town==i then
   local roof=T.C.getComponent(q.roof)
   if roof and roof.type=="grand_roof" and roof.progress==1 and (not q.roofLife or roof.incarnation==q.roofLife) then
    local function fits(c)
     return c and c.type=="workbench" and c.progress==1 and math.abs(c.position.X-q.x)<q.w and math.abs(c.position.Z-q.z)<q.h
    end
    local c=q.bench and T.C.getComponent(q.bench)
    if fits(c) and c.incarnation==q.benchLife then return c,q end
    for _,candidate in ipairs(T.C.getAllComponents()) do
     if fits(candidate) then
      q.bench=candidate.id;q.benchLife=candidate.incarnation;return candidate,q
     end
    end
   end
  end
 end
end
function T.workPoint(c,pos)
 if not c or c.type~="workbench" then return false end
 for _,q in ipairs(T.state.buildings) do
  if q.kind=="Workshop" and c.id==q.bench and c.incarnation==q.benchLife then
   if q.modular then return T.modularBench(q)~=nil and T.modularSpace(q.site,q.owner,pos)~=nil end
   return math.abs(pos.X-q.x)<q.w-.5 and math.abs(pos.Z-q.z)<q.h-.5 and T.C.floorAt(pos,pos.Y-3)~=nil and T.C.getOverheadCover(pos,pos.Y+2)==q.roof
  end
 end
 return false
end
function T.showKits(i)
 local n=T.state.works[i].spares or 0
 local c=n>0 and T.bench(i)
 local old=kitVisual[i]
 if old and old.Parent then old:Destroy() end
 kitVisual[i]=nil
 if not c then return end
 local m=Instance.new("Model");m.Name="Repair shelf";m.Parent=T.root;kitVisual[i]=m;m:SetAttribute("Bench",c.incarnation)
 local base=cf(c.position)*ang(0,math.rad(c.rotationY or 0),0)
 for j=1,n do
  local b=base*cf((j-1.5)*1.78,T.C.getComponentType("workbench").size.Y/2+.34,0)
  part(m,"Oak case",b,v(1.45,.64,1.19),rgb(127,81,46))
  for _,side in ipairs({-1,1}) do part(m,"Binding",b*cf(side*.49,0,0),v(.13,.69,1.23),slate,M.Metal) end
  part(m,"Latch",b*cf(0,0,.62),v(.25,.29,.06),amber,M.Metal)
 end
end
-- Replace the original bench only at a live village workshop. A domestic
-- bench or a spare bench in the lodge cannot fulfil this commission.
function T.benchSite(i)
 if T.bench(i) then return end
 for _,q in ipairs(T.state.buildings) do
  if q.kind=="Workshop" and q.town==i and not q.modular then
   local roof=T.C.getComponent(q.roof)
   if roof and roof.progress==1 and roof.type=="grand_roof" and (not q.roofLife or q.roofLife==roof.incarnation) then
    local stand=v(q.x,q.y+3.5,q.z)
    local floor=T.C.floorAt(stand,stand.Y-3)
    if floor and T.C.getOverheadCover(stand,stand.Y+2)==q.roof then
     return q,stand,roof.incarnation,floor
    end
   end
  end
 end
end
function T.restoreBench(p,tick,trace,roofLife)
 local i=index(p);local job=S.job(i,tick,"restoreBench")
 if not job or job.trace~=trace or tick<=job.at or not p.alive or p.isChild or p.councilDuty then return false end
 local q,stand,life,floor=T.benchSite(i)
 local root=p.model and p.model.PrimaryPart
 if not q or life~=roofLife or not root or (stand-root.Position).Magnitude>3.5 then return false end
 if T.C.floorAt(root.Position,root.Position.Y-3)~=floor or T.C.getOverheadCover(root.Position,root.Position.Y+2)~=q.roof then return false end
 local plan=make(q,"Workshop")
 local bench=plan[#plan]
 if not bench or bench.type~="workbench" or (bench.position-root.Position).Magnitude>9 then return false end
 local cost=T.C.getComponentType(bench.type).cost
 local ok=T.C.installPlan(p,{bench},cost,bench.type,tick)
 if not ok then return false end
 q.bench=bench.id;q.benchLife=bench.incarnation
 S.advance(i,"restoreBench",tick,p.identityKey)
 T.showKits(i)
 return true
end
function T.workshopStatus()
 local out={uses=0,settlements={},made=0,used=0,working=0,ready=0}
 for i=1,3 do
  local h=T.state.works[i];local c=T.bench(i)
  local g={name=T.title(i),uses=0,made=h.kitsMade or 0,used=h.usedKits or 0,ready=h.spares or 0,bench=c and c.id}
  for _,q in ipairs(T.state.buildings) do
   if q.town==i and q.kind=="Workshop" then
    g.uses=g.uses+(q.uses or 0)
    if q.lastUse and (not g.last or q.lastUse.tick>g.last.tick) then g.last=table.clone(q.lastUse) end
   end
  end
  g.status=c and "Working bench" or T.benchSite(i) and "Needs a bench" or "No usable workshop"
  if c then out.working=out.working+1 end
  out.ready=out.ready+g.ready
  out.uses=out.uses+g.uses;out.made=out.made+g.made;out.used=out.used+g.used;out.settlements[i]=g
 end
 out.status=out.working.." of 3 villages have a working bench"
 return out
end
function T.workshopUse(p,c,kind,floor,roof,tick)
 if not p.identityKey or c.type~="workbench" or c.progress<1 or not floor or not roof or (kind~="craft" and kind~="repair" and kind~="medicine" and kind~="bundle") then return false end
 for _,q in ipairs(T.state.buildings) do
  if q.kind=="Workshop" and q.modular and c.id==q.bench and c.incarnation==q.benchLife then
   local root=p.model and p.model.PrimaryPart
   if root and (root.Position-c.position).Magnitude<=9 and T.modularBench(q) then
    local base,cover=T.modularSpace(q.site,q.owner,root.Position)
    if base and base.id==floor and cover.id==roof then q.uses=(q.uses or 0)+1;q.lastUse={actor=p.identityKey,tick=tick,kind=kind,bench=c.id,incarnation=c.incarnation};return true end
   end
  elseif q.kind=="Workshop" and not q.modular and math.abs(c.position.X-q.x)<q.w and math.abs(c.position.Z-q.z)<q.h then
   local cover=T.C.getComponent(roof);local base=T.C.getComponent(floor)
   if cover and base and cover.type=="grand_roof" and base.type=="grand_floor" and cover.progress==1 and base.progress==1 and math.abs(cover.position.X-q.x)<q.w and math.abs(cover.position.Z-q.z)<q.h and math.abs(base.position.X-q.x)<q.w and math.abs(base.position.Z-q.z)<q.h then
    q.uses=(q.uses or 0)+1;q.lastUse={actor=p.identityKey,tick=tick,kind=kind,bench=c.id,incarnation=c.incarnation};return true
   end
  end
 end
 return false
end
function T.fabricate(p,c,floor,roof,tick,trace)
 local i=index(p);local h=T.state.works[i];local a=S.job(i,tick,"bundle")
 if not a or tick<=a.at or a.trace~=trace or (h.spares or 0)>=2 or not p.alive or p.isChild or p.councilDuty then return false end
 local inv=p.inventory
 local live=T.bench(i)
 if not live or not c or c.id~=live.id or c.incarnation~=live.incarnation or (inv.wood or 0)<1 or (inv.stone or 0)<1 then return false end
 c=live
 local root=p.model and p.model.PrimaryPart
 if not root or (root.Position-c.position).Magnitude>9 or floor~=T.C.floorAt(root.Position,root.Position.Y-3) or roof~=T.C.getOverheadCover(root.Position,root.Position.Y+2) or not T.workshopUse(p,c,"bundle",floor,roof,tick) then return false end
 inv.wood=inv.wood-1;inv.stone=inv.stone-1;h.spares=(h.spares or 0)+1;h.kitsMade=(h.kitsMade or 0)+1
 S.advance(i,"bundle",tick,p.identityKey,nil,trace)
 T.showKits(i)
 return true
end
function T.hasWorkshop(p)
 local i=index(p)
 for _,q in ipairs(T.state.buildings) do if q.town==i and q.kind=="Workshop" and (q.modular and T.modularBench(q) or not q.modular and T.C.getComponent(q.roof)) then return true end end
 return false
end
function T.volunteer(p,tick)
 -- A wish to build is not a payment. The village duty executor handles the visit.
 p.civilIntent=tick
end
function T.init(r,d,c,tick,newWorld,resolve)
 T.R=r;T.D=d;T.C=c;T.resolve=resolve
 local profile=workspace:GetAttribute("HKRangeProfile")
 sites=scaledSites(profile)
 local saved=r.state.districts
 T.state=saved or {buildings={},works={},horses={},treasure={},reports={},round=1,next=tick+166}
 r.state.districts=T.state
 T.centers={};T.halls={};T.root=model(r.world,"The High Roads")
 for i=1,5 do
  local a=sites[i]
  T.centers[i]=i<4 and r.towns[i].center or i==4 and v(8,12,598) or r.ground(a[1],a[2]) or v(a[1],a[3],a[2])
  if not saved then T.state.works[i]={labor=0,last=-1} end
  local unit=i==5 and 6 or 4
  local h=T.state.works[i]
  h.labor=math.clamp(math.floor((h.labor or 0)/unit)*unit,0,24)
  if i<4 then
   local center=T.centers[i]
   if not saved and newWorld then
    for j,p in ipairs(r.census(i)) do
     local g=r.ground(center.X+(j%4-2)*4,center.Z+8+math.floor(j/4)*4) or center
     p.model:PivotTo(cf(g+v(0,3,0)))
     p.homeSite=nil;p.shelterSite=nil;p.constructWorkId=nil;p.furnishGoal=nil
     -- Placement is not authority to erase personally allocated supplies.
     local state=p:sparkState()
     for _,k in ipairs({"bed","chest","workbench","shelter","hearth","garden_bed"}) do
      if state.blockedCapabilities then state.blockedCapabilities[k]=nil end
      local q=state.projects and state.projects[k]
      if q then q.blocker=nil;q.detail=nil;q.imagination=nil;q.nextStep=nil;q.furnishWork=nil end
     end
    end
   end
  end
 end
 for _,q in ipairs(T.state.buildings) do if not q.modular then dress(q) end end
 if T.civicInit then T.civicInit(tick) end
end
function T.step(tick)
 if T.civicStep then T.civicStep(tick) end
end
local function key(i)
 return i==5 and "concord" or i==4 and "varkesh" or T.R.towns[i].id
end
local function title(i)
 return i==5 and "High Council" or i==4 and "Hall of Salt" or T.R.towns[i].name
end
local function circle(root,n,b,d,h,col,mat)
 local a=part(root,n,b*ang(0,0,math.pi/2),v(h,d,d),col,mat)
 a.Shape=Enum.PartType.Cylinder
 return a
end
local function raise(i)
 local h=T.halls[i];local a=T.state.works[i]
 local step=a.labor>=24 and 4 or a.labor>=15 and 3 or a.labor>=8 and 2 or a.labor>=1 and 1 or 0
 local b=cf(h.pos)
 if h.plaque and h.boardVisible~=(a.labor>=4) then h.boardVisible=a.labor>=4;h.plaque.Parent=h.boardVisible and T.root or nil end
 if step<=h.stage then return end
 local m=h.model
 if step>=1 and h.stage<1 then
  -- The first contributor leaves a persistent finish on the common floor.
  local finish=a.finish or i
  circle(m,"Assembly court",b*cf(0,.1,0),42,.28,slate,finish%2==0 and M.Slate or M.Cobblestone)
  circle(m,"Mosaic",b*cf(0,.26,0),35,.08,paint[finish],M.Slate)
  circle(m,"Inlay",b*cf(0,.32,0),27,.08,ivory,M.Marble)
  circle(m,"Rug",b*cf(0,.38,0),26,.08,paint[finish],M.Fabric)
 end
 if h.stage<2 and step>=2 then
  for n=1,12 do
   local f=b*ang(0,math.pi*(n+.5)/6,0)*cf(0,0,18.5)
   part(m,"Pillar",f*cf(0,7,0),v(1.08,14,1.08),timber)
   for _,y in ipairs({1,13}) do part(m,"Gilt band",f*cf(0,y,0),v(1.55,.62,1.55),amber,M.Metal) end
   -- Connect each pair of posts along the chord, including the closing bay.
   local nextPost=b*ang(0,math.pi*(n+1.5)/6,0)*cf(0,0,18.5)
   local a0,a1=f.Position+v(0,14,0),nextPost.Position+v(0,14,0)
   local frame=CFrame.lookAt((a0+a1)*.5,a1)
   part(m,"Beam",frame,v(1,.76,(a1-a0).Magnitude+.25),timber)
   if i<=3 then
    part(m,"Stone shoe",f*cf(0,.82,0),v(1.85,1.52,1.85),slate,M.Slate)
    for _,side in ipairs({-1,1}) do
     part(m,"Eave brace",frame*cf(0,-1.28,side*3.49)*ang(side*.79,0,0),v(.58,.58,3.75),timber)
    end
   end
   if n%2==0 then
    part(m,"Banner",f*cf(0,10,-.7),v(3.2,6,.2),paint[i],M.Fabric)
    part(m,"Guild star",f*cf(0,10,-.86)*ang(0,0,.79),v(1.45,1.45,.18),ivory,M.Metal)
   else lantern(part(m,"Lantern",f*cf(0,8,-.9),v(.9,1.7,.9),amber,M.Neon)) end
  end
 end
 if h.stage<3 and step>=3 then
  for j=0,11 do
   local f=b*ang(0,math.pi*j/6,0)
   part(m,"Clerestory",f*cf(0,16,15.4)*ang(.38,0,0),v(11.45,.76,12.9),paint[i],M.Slate)
   part(m,"Gold eaves",f*cf(0,13.6,21.35),v(11.55,.44,.44),amber,M.Metal)
  end
  if i<=3 then
   -- Open sides preserve access to the records board and seated council.
   for j=0,11 do
    local f=b*ang(0,math.pi*j/6,0)
    local seam=f*ang(0,math.pi/12,0)
    part(m,"Copper seam",seam*cf(0,16.41,15.92)*ang(.367,0,0),v(.33,.38,13.44),amber,M.Metal)
    part(m,"Fascia",f*cf(0,13.22,21.35),v(11.5,.64,.46),timber)
    part(m,"Village frieze",f*cf(0,12.62,21.35),v(11.4,.72,.21),paint[i],M.SmoothPlastic)
    part(m,"Lantern panel",f*cf(0,20,8.72),v(4.64,2.55,.24),rgb(184,118,64),M.Neon)
    part(m,"Lantern stile",seam*cf(0,20,9.02),v(.45,3.4,.46),timber)
    part(m,"Lantern hood",f*cf(0,22.5,5.4)*ang(.28,0,0),v(5.4,.48,9.8),paint[i],M.Slate)
   end
   circle(m,"Peak collar",b*cf(0,24,0),3.2,.85,amber,M.Metal)
   part(m,"Peak finial",b*cf(0,25.4,0)*ang(0,0,.785),v(2,2,.67),amber,M.Metal)
  end
  circle(m,"Open skylight rim",b*cf(0,18.5,0),19,.6,timber)
  circle(m,"Lantern glass",b*cf(0,19,0),17,.6,amber,M.Glass).Transparency=.5
 end
 if h.stage<4 and step==4 then
  circle(m,"Dais",b*cf(0,1.75,0),5,2.65,slate,M.Marble)
  circle(m,"Round table",b*cf(0,3.2,0),14,.55,timber)
  circle(m,"Table gilt",b*cf(0,3.5,0),12,.09,amber,M.Metal)
  circle(m,"Map",b*cf(0,3.57,0),11.4,.08,rgb(165,139,98),M.Fabric)
  lantern(part(m,"Oath light",b*cf(0,4.1,0),v(.74,1.2,.74),amber,M.Neon))
  h.seats={};h.chairs={}
  h.desk=h.pos+v(0,0,-13.6)
  h.turn=h.pos+v(-3.15,0,-11.65)
  -- A relief map of the three shores and the salt road. The colour of each seal belongs to its home.
  for k,pin in ipairs({{1.1,3.35},{-3.3,-1.7},{3.5,-1.55},{0,1.26},{0,-.65}}) do
   local x,z=pin[1],pin[2];local pos=b*cf(x,3.66,z)
   circle(m,"Councillor's seal",pos,.83,.11,amber,M.Metal)
   circle(m,"Enamel crest",pos*cf(0,.08,0),.61,.07,paint[k],M.Slate)
   if k~=5 then
    local u,vz=x,z+.65
    part(m,"Inlaid trade route",b*cf(x*.5,3.62,(z-.65)*.5)*ang(0,math.atan2(u,vz),0),v(.1,.035,math.sqrt(u*u+vz*vz)),slate,M.Metal)
   end
  end
  local base=b*cf(0,0,-15.35)
  part(m,"Secretary's desk",base*cf(0,2.91,0),v(5.6,.32,1.5),timber)
  for _,s in ipairs({-1,1}) do
   part(m,"Carved leg",base*cf(s*2,1.65,0),v(.41,2.7,.6),timber)
   part(m,"Brass foot",base*cf(s*2,.58,0),v(.68,.36,.81),amber,M.Metal)
  end
  part(m,"Vellum",base*cf(.9,3.1,0),v(1.7,.08,1.11),ivory)
  part(m,"Ink pot",base*cf(-1.35,3.31,0),v(.53,.54,.54),slate,M.Glass)
  h.rest=base*cf(-1.35,3.84,0)*ang(0,0,.32)
  h.pen=part(m,"Quill",h.rest,v(.13,1.21,.14),ivory)
  for k=1,8 do
   local theta=math.pi+(k-1)*math.pi/4
   h.seats[k]=h.pos+v(8.55*math.sin(theta),0,8.55*math.cos(theta))
   local f=cf(h.seats[k])*ang(0,theta,0)
   h.chairs[k]=part(m,"Bench",f*cf(0,1.85,0),v(3,.55,2.6),timber)
   part(m,"Seat back",f*cf(0,2.3,1.25),v(3,4,.47),paint[i])
   part(m,"Carved crest rail",f*cf(0,4.28,1.25),v(3.21,.27,.55),timber)
   part(m,"Sun nail",f*cf(0,3.56,1.53)*ang(0,0,.79),v(.77,.77,.1),amber,M.Metal)
   for _,side in ipairs({-1,1}) do
    part(m,"Bench foot",f*cf(1.12*side,.94,0),v(.36,1.34,2),timber)
   end
   part(m,"Petition",f*cf(0,3.56,-2.45),v(1.6,.08,1.2),ivory)
  end
  if i==5 then
   local x=part(m,"CreatorBoard",b*cf(0,4,-16.6),v(10,5,.6),timber);h.board=x
   for j=-1,1 do part(m,"Petition",x.CFrame*cf(j*2.85,0,.34),v(2.3,3.5,.11),ivory) end
   x.CanQuery=true;x:SetAttribute("CreatorBoardVillage","concord");sign(x,"High Council   /   Letters to Richard")
   local c=Instance.new("ClickDetector");c.MaxActivationDistance=42;c.Parent=x
   c.MouseClick:Connect(function(pl)T.R.open(pl,5)end)
  end
  if a.lastLetter then T.seal(i) end
 end
 h.stage=step
end
local function delegation(i)
 local rows={}
 for _,p in ipairs(T.R.census(i)) do
  if p.alive and p.model and p.model.PrimaryPart and not p.isChild and not p.bedSession and not p.isPlayer and not p.councilDuty and (not p.soul or p.soul.adult and not p.soul.trip and not p.soul.dig)
     and p.needs.hunger>.26 and p.needs.energy>.21 and p.needs.warmth>.17 then
   local n=(T.state.works[i].leader==p.identityKey and 3000000 or 0)+(p.clanRole=="leader" and 2000000 or p.clanRole=="elder" and 1000000 or 0)
   for _,val in pairs(p.skills or {}) do if type(val)=="number" then n=n+val end end
   for _,val in pairs(p.soul and p.soul.practice or {}) do if type(val)=="number" then n=n+val end end
   rows[#rows+1]={p=p,n=n}
  end
 end
 table.sort(rows,function(a,b)if a.n==b.n then return a.p.identityKey<b.p.identityKey end;return a.n>b.n end)
 return rows
end
local Assembly=require(game:GetService("ServerStorage").HeelKawn.Conclave)
T.assembly=Assembly
function T.meeting(...)return Assembly.meeting(...)end
function T.seal(i)
 local h=T.halls[i]
 if not h.wax then
  local f=cf(h.pos+v(0,4,-16.09))
  part(h.model,"Chair's dispatch",f,v(1.96,2.66,.12),ivory)
  part(h.model,"Ribbon",f*cf(.53,-.67,.1),v(.32,1.44,.11),paint[i],M.Fabric)
  for k=-1,1 do part(h.model,"Ink",f*cf(-.12,.61+k*.25,.1),v(1.17,.05,.05),timber) end
  h.wax=part(h.model,"Seal of office",f*cf(.53,-.62,.17)*ang(0,0,.78),v(.5,.5,.14),amber,M.Metal)
 end
 h.wax:SetAttribute("LetterTick",T.state.works[i].lastLetter)
end
local coats={rgb(156,86,49),rgb(101,79,66),rgb(211,196,157)}
local function steed(pos,i,home)
 local b=cf(pos);local m=model(T.root,"Road horse");m.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 local function p(n,x,y,z,w,d,e,c,r)
  return part(m,n,b*cf(x,y,z)*ang(r or 0,0,0),v(w,d,e),c,M.SmoothPlastic)
 end
 local c=coats[i]
 m.PrimaryPart=p("Body",0,2.45,0,2.12,1.82,4.12,c)
 p("Mane",0,3.71,-1.85,.73,2.6,1.4,timber,-.39)
 p("Neck",0,3.55,-2.15,1.25,2.62,1.4,c,-.39)
 p("Brow",0,4.68,-2.89,1.38,1.34,1.75,c)
 p("Muzzle",0,4.21,-3.89,1.12,.94,1.16,timber,-.44)
 p("Tail",0,1.88,2.34,.54,2.61,.6,timber,-.37)
 p("Saddle",0,3.41,0,2.28,.39,2.3,timber)
 p("Chest",0,2.37,-1.63,2,1.79,1.28,c,.13)
 p("Rump",0,2.50,1.69,2.04,1.84,1.21,c,-.12)
 p("Blaze",0,4.78,-3.78,.31,.84,.08,ivory)
 p("Bridle",0,4.44,-3.58,1.46,.17,.32,timber,-.32)
 p("Blanket",0,3.22,.15,2.35,.22,2.62,paint[home or i]).Material=M.Fabric
 for _,d in ipairs({-1,1}) do
  p("Stirrup",d*1.19,1.97,.28,.42,.2,.62,amber).Material=M.Metal
  p("Strap",d*1.1,2.65,.28,.16,1.56,.22,timber)
  p("Nostril",d*.29,4.15,-4.48,.14,.12,.08,slate)
  p("Ear",d*.45,5.54,-2.68,.28,.58,.4,c)
  p("Eye",d*.695,4.83,-3.27,.1,.26,.2,slate)
  for _,z in ipairs({-1.38,1.38}) do
   local leg=p("Leg",d*.69,.99,z,.56,1.83,.58,c);local hoof=p("Hoof",d*.69,.19,z,.59,.39,.68,timber)
   for _,piece in ipairs({leg,hoof}) do piece:SetAttribute("Flank",d*.69);piece:SetAttribute("Stride",z) end
  end
 end

 return m
end
function T.speed(p,base,tick)
 local t=T.state and T.state.treasure[p.identityKey]
 return (p.hkMounted and 31 or base)+(t and t.untilTick>tick and 6 or 0)
end
local function move(dt)
 T.D.animate()
 T.life.move(dt)
 T.veil.move(dt)
 if T.beasts then T.beasts:move(dt) end
end
local function improve(i)
 if i>3 then return end
 local r=T.state.works[i]
 local h=T.halls[i];local site=T.centers[i];local pad=T.paddocks[i]
 if r.labor>=4 and not h.store then
  h.store=true
  if i==1 then T.openStore() else
   local town=T.R.towns[i]
   for _,p in ipairs(town.cargo or {}) do p.Parent=town.root end
  end
 end
 if r.labor>=8 and not h.stable then
  h.stable=true
   local trough=cf(pad+v(36,0,0))
   part(T.root,"Trough",trough*cf(0,.53,0),v(2.18,1.06,6),timber)
   part(T.root,"Spring water",trough*cf(0,1.07,0),v(1.87,.06,5.7),rgb(77,139,146),M.Glass)
   for _,s in ipairs({-1,1}) do part(T.root,"Iron strap",trough*cf(0,.56,s*2.31),v(2.25,1.14,.27),slate,M.Metal) end
   part(T.root,"Hitching rail",cf(pad+v(-2,2,0)),v(.32,.46,7),timber)
   for _,z in ipairs({-3,3}) do part(T.root,"Hitching post",cf(pad+v(-2,1.2,z)),v(.52,2.4,.52),timber) end
 end
end
function T.raiseHall(i,p,tick)
 local h=T.halls[i];local a=T.state.works[i]
 if a.labor>=24 or not p or not p.alive or not p.model or not p.model.PrimaryPart then return false end
 if (p.model.PrimaryPart.Position-h.pos).Magnitude>20 or tick-(a.civilAt or -24)<12 then return false end
 local item=i==4 and "salt" or (a.labor==4 or a.labor==16) and "stone" or "wood"
 local pool=i==4 and T.D.state or T.R.towns[i].pool
 local inv=p.inventory or {}
 if (inv[item] or 0)>0 then inv[item]=inv[item]-1
 elseif (pool[item] or 0)>0 then pool[item]=pool[item]-1
 else return false end
 if i<=3 and a.labor==0 then
  local seed=tick
  local id=tostring(p.identityKey)
  for k=1,#id do seed=(31*seed+id:byte(k))%65521 end
  a.finish=1+seed%#paint
 end
 a.labor=math.min(24,a.labor+4);a.last=tick;a.civilAt=tick;a.builder=p.identityKey
 a.contributors=a.contributors or {};a.contributors[p.identityKey]=(a.contributors[p.identityKey] or 0)+1
 p.needs.energy=math.max(.1,p.needs.energy-.025)
 T.life.note(i,T.life.name(p).." used "..item.." to "..({[4]="raise the records board",[8]="set the first columns",[12]="brace the rafters",[16]="finish the court",[20]="close the roof",[24]="open the roundtable"})[a.labor]..".")
 raise(i);improve(i)
 return true
end
function T.civicInit(tick)
 T.paddocks={};T.caches={}
 for _,z in ipairs({598,638}) do
  local p=part(T.root,"Vault floor",cf(8,11,z),z==598 and v(58,2,56) or v(15,2,32),slate,M.Slate)
  p.CanCollide=true;p.CanQuery=true
 end
 for i=1,5 do
  local site=T.centers[i]
  local pos=i<4 and site+v(0,0,-42) or site
  local h={pos=pos,model=model(T.root,title(i).."   /   Assembly"),stage=0}
  T.halls[i]=h
  if i<4 then
   h.plaque=T.R.towns[i].plaque
   local pad=site+v(-16,0,7);T.paddocks[i]=pad
  elseif i==4 then h.plaque=T.D.plaque end
  if h.plaque then
   h.board=h.plaque:FindFirstChild("CreatorBoard")
   local shift=cf(h.pos+v(0,4,-16.6))*ang(0,i==4 and 0 or math.pi,0)*h.board.CFrame:Inverse()
   for _,piece in ipairs(h.plaque:GetChildren()) do
    if piece:IsA("BasePart") then piece.CFrame=shift*piece.CFrame end
   end
  end
  raise(i);improve(i)
 end
 for i,point in ipairs({v(30,12,597),v(-14,12,606),v(13,12,638)}) do
  T.caches[i]=point
  local c=({rgb(86,236,227),rgb(187,128,244),rgb(251,195,102)})[i]
  for j=-2,2 do
   local a=part(T.root,"Rune shard",cf(point+v(j,2,-1))*ang(.1,0,-j*.27),v(.92,6-math.abs(j)*1.3,.92),c,M.Neon)
   if j==0 then lantern(a) end
  end
  local chest=part(T.root,"Reliquary",cf(point+v(0,1,1)),v(3,2,2),timber)
  part(chest,"Gold",chest.CFrame*cf(0,1,0),v(3.13,.32,2.13),amber,M.Metal)
  sign(chest,"Rune cache    /    Windstep")
 end
 T.R.boardReady=function(id)
  for i,a in ipairs(T.state.works) do if key(i)==id then return not T.halls[i].ruined and a.labor>=(i==5 and 24 or 4) end end
  return false
 end
 T.makeModel=model;T.part=part;T.colors=paint;T.wood=timber;T.slate=slate;T.gold=amber;T.lantern=lantern
 T.delegation=delegation;T.key=key;T.title=title;T.steed=steed
 T.index=index;S.init(T,tick)
 Assembly.init(T)
 T.life.init(T,T.lifeBridge,tick)
 T.veil.init(T,tick)
 for i=1,3 do T.showKits(i) end
 local homes={}
 for i=1,3 do homes[i]={x=T.paddocks[i].X,z=T.paddocks[i].Z} end
 local paddockRoot=model(workspace,"Animals");paddockRoot.ModelStreamingMode=Enum.ModelStreamingMode.Nonatomic -- container of independent Atomic animals: stream each, evict at range
 -- Dry terrain first. Over water, a solid deck or bridge underfoot will carry an animal.
 local decks=RaycastParams.new()
 local function footing(x,z,y)
  local p=T.R.ground(x,z)
  if p and (not y or math.abs(p.Y-y)<1.8) then return p end
  decks.FilterType=Enum.RaycastFilterType.Exclude;decks.FilterDescendantsInstances={paddockRoot};decks.RespectCanCollide=true
  local hit=workspace:Raycast(v(x,(y or 60)+5,z),v(0,-11,0),decks)
  if hit and hit.Instance and hit.Instance~=workspace.Terrain and hit.Instance.CanCollide then return hit.Position end
  return p
 end
 -- Fences and walls turn an animal aside; bodies and other animals do not.
 local params=RaycastParams.new()
 local function blocked(a,b)
  if (a-b).Magnitude<.05 then return false end
  params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={paddockRoot};params.RespectCanCollide=true
  local hit=workspace:Raycast(a,b-a,params)
  return hit~=nil and hit.Instance~=nil and hit.Instance~=workspace.Terrain and hit.Instance.CanCollide==true
   and not (hit.Instance.Parent and hit.Instance.Parent:FindFirstChildOfClass("Humanoid"))
 end
 T.beasts=Beasts.new({goats=true,state=T.state,root=paddockRoot,ground=footing,blocked=blocked,homes=homes,
  personOf=function(pl) return T.personOf and T.personOf(pl) end,
  notify=function(p,text) if T.notify then T.notify(p,text) end end,
  threat=function(pos,r) return T.threat and T.threat(pos,r) end,
  find=function(pos) return T.find and T.find(pos) end})
 local elapsed=0
 game:GetService("RunService").Heartbeat:Connect(function(dt)
  elapsed=elapsed+dt
  if elapsed>=.05 then
   local seconds=elapsed;elapsed=0
   if not workspace:GetAttribute("HKTitle") and (not T.canMove or T.canMove()) then
    local worked,fault=pcall(Assembly.move,seconds)
    if not worked and Assembly.run then Assembly.run.failure="Travel interrupted   /   "..tostring(fault) end
    local ok,err=pcall(move,seconds)
    if not ok and not T.moveFault then T.moveFault=true;warn("Animation: "..tostring(err)) end
   end
  end
 end)
end
function T.civicStep(tick)
 if tick%30==0 then
  for i=1,3 do
   if (T.state.works[i].spares or 0)>0 then
    local c=T.bench(i)
    if (not c and kitVisual[i]) or (c and (not kitVisual[i] or kitVisual[i]:GetAttribute("Bench")~=c.incarnation)) then T.showKits(i) end
   end
  end
 end
 if T.beasts then T.beasts:think(T.R.people,tick) end
 T.veil.step(tick)
 if tick%6==0 then T.life.step(tick) end
 if tick%6~=0 then return end
 local ready=0;local boards=0
 for i=1,5 do
  local a=T.state.works[i]
  raise(i)
  if a.labor>=24 and not T.halls[i].ruined then ready=ready+1 end
  if T.R.boardReady(key(i)) then boards=boards+1 end
 end
 if ready>=4 and T.state.works[5].labor<24 then T.state.works[5].commission=true end
 S.step(tick)
 workspace:SetAttribute("HeelKawnCreatorBoardCount",boards)
 workspace:SetAttribute("HeelKawnGatheringHallCount",ready)
 workspace:SetAttribute("HeelKawnCreatorBoardFoundingReady",T.R.boardReady("founding"))
end
function T.handle(p,cmd,i,tick,locked)
 if cmd=="ledger" or cmd=="give" or cmd=="freight" or cmd=="charter" then
  if i>4 then i=1 end
  local message
  if cmd=="give" then message=T.life.give(p,i,locked) end
  if cmd=="charter" then message=T.life.charter(p,i,locked,tick) end
  local page=T.life.page(i);page.message=message
  if cmd=="freight" then
   if p.observerMode then page.dest=T.life.packs.position(i)+v(0,3,0)
   else page.message="Enter Observe for a view of the horses." end
  end
  return page
 end
 local animal=i;if cmd=="watchAnimal" then i=1 end
 local a=T.state.works[i];local pos=p.model and p.model.PrimaryPart and p.model.PrimaryPart.Position
 local d={type="councilView",query=cmd,rows={},label=title(i),message=T.latest or "Call a gathering in an open hall. Follow council travels with the delegates. Hall moves your camera to the table."}
 if cmd=="voices" and T.mind then
  T.mind.qwenFirst=not T.mind.qwenFirst and T.mind.tutor and not T.mind.paused
  T.latest=T.mind.qwenFirst and "Next council will try Qwen first. Residents take over if needed." or "Council voices run inside the game."
  d.message=T.latest
 end
 d.voice=T.mind and T.mind.qwenFirst and not T.mind.paused and "Qwen first" or "Resident"
 if cmd=="compare" then
  local j=T.state.journey
  if a.review and (not a.trials or #a.trials==0) and not a.challenge and not T.halls[i].ruined and (not j or j.site~=i or j.phase=="home") then
   local message,accepted=Assembly.request(i,tick)
   if accepted then a.challenge={kind=a.review.kind,count=a.review.count,object=a.review.object,at=tick} else T.latest=message end
  end
  cmd="minutes"
 end
 if cmd=="minutes" then
  d.type="councilMinutes";d.site=i;d.now=tick;d.minutes=a.minutes;d.directive=a.directive;d.compact=a.compact;d.review=a.review;d.challenge=a.challenge;d.trial=a.trials and a.trials[#a.trials]
  if d.trial and d.trial.home then
   local loc=T.state.works[d.trial.home]
   local pending=i==5 and loc.compact or loc.directive
   if pending and pending.trace==d.trial.trace then
    d.progress=loc.progressTrace==pending.trace and loc.progress or pending.workerName and (pending.workerName.." took the job.") or "Waiting for a free worker."
   end
  end
  d.last=a.result;d.latest=a.lastLetter;d.modelError=workspace:GetAttribute("HKModelError")
  local j=T.state.journey
  if j and j.site==i then
   d.phase=j.phase;d.travel={}
   for k,q in ipairs(j.members) do d.travel[k]=q.mounted and "Riding" or q.phase end
  end
  return d
 elseif cmd=="summon" then
  d.message=Assembly.request(i,tick)
 elseif cmd=="follow" then
  local a=Assembly.focus()
  if p.observerMode and a then d.dest=a.root.Position;d.label=a.name;d.inside=true;d.traveller=true
  else d.message="Use Observe while a council is in progress." end
 elseif cmd=="board" then
  if T.R.boardReady(key(i)) then return {type="creatorBoardOpen",village=key(i),label=title(i)} end
  d.message="The board awaits construction."
 elseif cmd=="pasture" then
  d.herd=T.beasts:list(p,i);d.farm=i;d.observing=p.observerMode==true
  return d
 elseif cmd=="watchAnimal" then
  local z=T.beasts.actors[animal]
  if p.observerMode and z then
   local r=z.row;d.label=r.name;d.dest=v(r.x,r.y+2,r.z);d.inside=true
  else d.message="Enter Observe to see animals from a distance." end
  return d
 elseif cmd=="goat" then
  if locked or not pos then d.message="Enter Play and stand beside a goat." else d.message=T.beasts:goat(p) end
  return d
 elseif cmd=="track" then
  if p.observerMode then d.dest=T.halls[i].pos+v(0,3.5,0);d.inside=true else d.message="Enter Observe to move your camera between halls." end
 elseif cmd=="rune" or cmd=="ride" then
  if locked or not pos then d.message="Switch to Play and stand beside the horse or cache."
  elseif cmd=="ride" then
   d.message=T.beasts:toggle(p)
  else
   d.message="Approach a glowing crystal in the lower galleries."
   for j,point in ipairs(T.caches) do if (pos-point).Magnitude<=10 then
    local row=T.state.treasure[p.identityKey] or {untilTick=0}
    if row["cache"..j] then d.message="You have opened this reliquary." else
     row["cache"..j]=true;row.untilTick=math.max(row.untilTick,tick)+600;T.state.treasure[p.identityKey]=row
     local purse=p.deepTrade or {silver=0,sales=0,barters=0,stock=0}
     purse.silver=purse.silver+10;p.deepTrade=purse
     local h=T.state.works[index(p)]
     if not h.pattern and not h.discovery then
      h.pattern="the old vaults"
      T.life.note(index(p),p:fullName().." recovered a stone press pattern from the old vaults. The workshop can now try it.")
     end
     d.message="Ten silver and Windstep   /   +6 speed until tick "..row.untilTick
    end
    break
   end end
  end
 end
 for j,q in ipairs(T.state.works) do
  local label=T.halls[j].ruined and "Ruins   /   awaiting builders" or q.labor<24 and ("Building   "..q.labor.." / 24") or "Hall open"
  d.rows[j]=label..(T.R.boardReady(key(j)) and "   •   Board ready" or "   •   No board").."\n"..(T.halls[j].live or (q.chair and (q.chair.."   •   "..q.letters.." letters")) or q.result or (j==5 and "Four communities" or "Local assembly"))
 end
 return d
end
return T
