-- Celestial: the Sun Tree and the Moon Tree.
--
-- Phase 19 of the HeelKawn vision: the ordinary sun and moon are gone.
-- Two colossal mountains rise on opposite sides of the world — roughly
-- three times taller than anything else — and on their flat summits
-- stand two great trees. The Sun Tree is the brightest light of the
-- daytime sky: from the world below it is too brilliant to look at, a
-- burning star; only those who climb the difficult mountain see the
-- tree in its full form. At night the Moon Tree — the Night Tree —
-- beams silver light over the land.
--
-- The trees are pure presentation: procedural, deterministic parts
-- built from WorldGeo's celestial mountain data. Day/night gameplay
-- lighting is still driven by EnvironmentAlignment and the day phase;
-- the trees are what the world SEES in the sky.
--
-- API:
--   Celestial.init()              -- build the trees, hide the default sun/moon
--   Celestial.update(dayPhase)    -- 0=midnight .. 0.5=noon; glow follows the phase
--   Celestial.getTreePositions() -- crown positions { sun, moon } for other systems

local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local WorldGeo = require(script.Parent.WorldGeo)

local Celestial = {}

-- Tree scale (studs)
local TRUNK_HEIGHT = 310
local TRUNK_BASE_DIAMETER = 48
local TRUNK_TOP_DIAMETER = 9
local ROOT_COUNT = 12
local BRANCH_COUNT = 16
local LEAF_COUNT = 32

local PALETTES = {
	sun = {
		trunkColor = Color3.fromRGB(96, 66, 40),
		leafColor = Color3.fromRGB(255, 206, 92),
		crownColor = Color3.fromRGB(255, 240, 178),
		haloColor = Color3.fromRGB(255, 224, 130),
		lightColor = Color3.fromRGB(255, 216, 138),
		crownDiameter = 37,
	},
	moon = {
		trunkColor = Color3.fromRGB(56, 64, 82),
		leafColor = Color3.fromRGB(172, 198, 236),
		crownColor = Color3.fromRGB(228, 238, 255),
		haloColor = Color3.fromRGB(196, 214, 255),
		lightColor = Color3.fromRGB(188, 208, 255),
		crownDiameter = 32,
	},
}

local trees = nil  -- trees["sun"|"moon"] = { model, crown, light, particles, position }

local function mkPart(shape, size, cframe, material, color, parent, name)
	local p = Instance.new("Part")
	p.Name = name or "CelestialPart"
	p.Shape = shape
	p.Size = size
	p.CFrame = cframe
	p.Material = material
	p.Color = color
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- A cylinder beam from point a to point b (the cylinder axis is X).
local function beam(a, b, diameter, material, color, parent, name)
	local dir = b - a
	local len = dir.Magnitude
	if len < 0.05 then return nil end
	-- lookAt degenerates when forward is parallel to the default up
	-- vector, so pick a safe up for near-vertical beams.
	local up = math.abs(dir.Unit.Y) > 0.9 and Vector3.new(0, 0, 1) or Vector3.new(0, 1, 0)
	return mkPart(Enum.PartType.Cylinder, Vector3.new(len, diameter, diameter),
		CFrame.lookAt((a + b) / 2, b, up) * CFrame.Angles(0, math.rad(90), 0),
		material, color, parent, name)
end

-- 037: native resizable ellipsoids, asset-free art-kit integration.
local function oval(parent,name,pos,size,color,angles)
 local p=mkPart(Enum.PartType.Block,size,CFrame.new(pos)*(angles or CFrame.new()),Enum.Material.SmoothPlastic,color,parent,name)
 local mesh=Instance.new("SpecialMesh"); mesh.MeshType=Enum.MeshType.Sphere; mesh.Scale=Vector3.new(1,1,1); mesh.Parent=p
 p.CastShadow=false
 return p
end
-- 038: native, pointed botanical geometry. No uploaded mesh, textures, or lighting loop.
-- Local helpers are embedded in Celestial by the patch; the only dependencies are beam/mkPart.
local Nature = {}
local V = Vector3.new
local UP = V(0,1,0)
local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local function shade(colors,i) return colors[(i-1)%#colors+1] end
local function folder(name,parent)
 local f=Instance.new("Folder"); f.Name=name; f.Parent=parent; return f
end
local function woodSegment(parent,name,a,b,d,color,solid)
 local p=beam(a,b,d,Enum.Material.Wood,color,parent,name)
 if p then p.CanCollide=solid==true; p.CanQuery=solid==true; p.CanTouch=false; p.CastShadow=true end
 return p
end
-- A Roblox wedge has its tall edge at local +Z. Four mirrored wedges form
-- a lanceolate blade with a broad middle and two pointed ends.
-- Single wedges are the deliberately cheaper distant-tree/groundcover variant.
function Nature.blade(parent,name,base,tip,width,color,paired,roll)
 local d=tip-base; local length=d.Magnitude
 if length<.1 or width<.05 then return end
 local forward=d.Unit
 local hint=math.abs(forward.Y)>.94 and V(1,0,0) or UP
 local side=forward:Cross(hint).Unit
 local normal=side:Cross(forward).Unit
 local tilt=roll or 0
 side=side*math.cos(tilt)+normal*math.sin(tilt)
 local function one(b,t,up,half)
  local delta=t-b; local len=delta.Magnitude; local back=-delta.Unit
  local right=up:Cross(back).Unit
  local p=Instance.new("WedgePart")
  p.Name=name; p.Size=V(math.max(.05,len*.035),half,len)
  p.CFrame=CFrame.fromMatrix((b+t)*.5+up*half*.5,right,up,back)
  p.Anchored=true; p.CanCollide=false; p.CanQuery=false; p.CanTouch=false
  p.Material=Enum.Material.Grass; p.Color=color; p.CastShadow=false; p.Reflectance=0
  p.Parent=parent
 end
 if paired then
  -- Four wedges make a lanceolate blade: pointed stem, broad middle, pointed tip.
  -- Both sections share their broad edge, avoiding the paper-arrow silhouette.
  local middle=base+d*.43
  for _,sign in ipairs({-1,1}) do
   one(middle,base,side*sign,width*.5)
   one(middle,tip,side*sign,width*.5)
  end
 else
  one(base,tip,side,width)
 end
end
-- A leaf spray is a branching, attached arrangement, not a solid ellipsoid.
-- Each fan starts inside the terminal bough; leaves are placed ON the fan twig.
function Nature.spray(parent,center,span,colors,phase,name,fans,leaves,paired,bark,stretch)
 local elong=stretch or 1
 if Nature.template then
  local mesh=Nature.template:Clone();mesh:ClearAllChildren();mesh.Name=name.."Mesh"
  mesh.Size=V(span*1.12*elong,span*.67,span*1.12);mesh.CFrame=CFrame.new(center)*CFrame.Angles(0,phase,0)
  mesh.Color=shade(colors,math.floor(phase*13)%#colors+1);mesh.Material=Enum.Material.Grass
  mesh.Anchored=true;mesh.CanCollide=false;mesh.CanQuery=false;mesh.CanTouch=false;mesh.CastShadow=false;mesh.Transparency=0;mesh.Reflectance=0;mesh.Parent=parent
  -- Native fine stems keep the mesh attached to the supporting branch.
  for i=1,3 do local a=phase+i*2.399963;local q=center+V(math.cos(a)*span*.22,span*.05*math.sin(i),math.sin(a)*span*.22);woodSegment(parent,"FoliageTwig",center,q,span*.025,bark,false) end
  return
 end
 for i=1,fans do
  local a=phase+i*2.3999632297
  local radial=V(math.cos(a),0,math.sin(a)); local sideways=V(-math.sin(a),0,math.cos(a))
  local start=center
  local finish=center+radial*span*(.30+.045*(i%3))*elong+UP*span*(.02+.21*math.sin(i*2.3+phase))
  woodSegment(parent,"FoliageTwig",start,finish,span*.025,bark,false)
  for j=1,leaves do
   local t=.27+.69*j/leaves; local sign=j%2==0 and 1 or -1
   local base=start+(finish-start)*t
   local reach=span*(.28+.055*math.sin(i*5+j*2+phase))
   local tip=base+radial*reach*.72+sideways*reach*.73*sign+UP*reach*(.10+.55*math.sin(j*2.1+i))
   Nature.blade(parent,name,base,tip,reach*(.91+.13*math.sin(i+j)),shade(colors,i+j),paired,.22*math.sin(i*3+j))
  end
 end
end
local FOREST = {
 {rgb(55,91,49),rgb(70,117,58),rgb(90,139,70),rgb(117,157,83),rgb(149,174,96)},
 {rgb(51,89,68),rgb(67,119,87),rgb(87,146,103),rgb(118,164,122),rgb(148,179,134)},
 {rgb(77,88,72),rgb(94,121,91),rgb(132,155,125),rgb(170,186,160),rgb(195,202,180)},
 {rgb(82,85,111),rgb(106,105,146),rgb(134,127,171),rgb(166,153,190),rgb(190,178,208)},
}
Nature.Forest=FOREST
-- Stream together, so a normal tree never appears as an isolated trunk while its crown loads.
function Nature.woodlandTree(parent,base,height,diameter,phase,species,name)
 local model=Instance.new("Model"); model.Name=name or "Silverwood"; model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 model:SetAttribute("SceneryOnly",true); model.Parent=parent
 local bark=species==3 and rgb(143,133,117) or rgb(95,73,52)
 local colors=FOREST[species] or FOREST[1]
 local dir=V(math.cos(phase),0,math.sin(phase))
 local lean=dir*height*.045
 local mid=base+UP*height*.39+lean*.45
 local shoulder=base+UP*height*.67+lean
 local top=base+UP*height+lean*.8
 woodSegment(model,"SilverwoodTrunk",base-UP*.8,mid,diameter,bark,true)
 woodSegment(model,"TaperedTrunk",mid,shoulder,diameter*.72,bark,true)
 woodSegment(model,"UpperTrunk",shoulder,top,diameter*.42,bark,false)
 -- Group small ornamental leaves into overlapping canopies on distant, non-harvest trees.
 -- Keep trunk collisions, all tree sites, branch anchors, species and the two hero trees.
 if not Nature.template then
  local spread=species==3 and .28 or .37
  for i=1,3 do
   local a=phase+i*2.399963
   local axis=V(math.cos(a),0,math.sin(a))
   local tip=shoulder+axis*height*spread*.57+UP*height*(.08+.072*(i%3))
   woodSegment(model,"LateralBough",mid,tip,diameter*.33,bark,false)
   local radius=height*spread
   local cap=oval(model,"WoodlandLeaf",tip,V(radius*1.28,radius*.86,radius),shade(colors,i+1),CFrame.Angles(.14,a,-.12))
   cap.Material=Enum.Material.Grass
   local leaf=oval(model,"SunlitLeaf",tip+UP*radius*.24-axis*radius*.08,V(radius*.86,radius*.51,radius*.9),shade(colors,i+2),CFrame.Angles(.18,a,-.16))
   leaf.Material=Enum.Material.Grass
  end
  local crown=oval(model,"WoodlandLeaf",top,V(height*.4,height*.32,height*.38),shade(colors,4))
  crown.Material=Enum.Material.Grass
  return model
 end
 -- Three independent crown masses made only of branch-connected foliage.
 for i=1,3 do
  local a=phase+i*2.399963; local radial=V(math.cos(a),0,math.sin(a))
  local tip=shoulder+radial*height*(species==3 and .17 or .24)+UP*height*(.12+.11*(i%3))
  woodSegment(model,"LateralBough",mid,tip,diameter*.33,bark,false)
  Nature.spray(model,tip,height*(species==3 and .62 or .76),colors,a,"WoodlandLeaf",4,3,false,bark)
 end
 Nature.spray(model,top,height*.60,colors,phase+.8,"WoodlandLeaf",3,2,false,bark)
 return model
end
-- Landmarks and flora share the chart's order. Distances use world studs.
Nature.districts={
 {canopy=3,second=1,flowers=.45,fern=.16,petals={rgb(255,246,210),rgb(251,216,139),rgb(251,238,220)}}, -- Aelion
 {canopy=1,second=2,flowers=.12,fern=.62,petals={rgb(245,177,112),rgb(235,144,95),rgb(244,206,151)}}, -- Thalorien
 {canopy=4,second=3,flowers=.50,fern=.16,petals={rgb(196,168,242),rgb(168,156,230),rgb(221,200,251)}}, -- Lumathis
 {canopy=2,second=3,flowers=.29,fern=.33,petals={rgb(156,214,233),rgb(190,237,229),rgb(127,198,222)}}, -- Calanthera
 {canopy=3,second=4,flowers=.21,fern=.23,petals={rgb(244,178,197),rgb(219,142,172),rgb(233,198,216)}}, -- Vetharun
}
function Nature.districtAt(sites,x,z)
 local d,id=math.huge,1
 for i,s in ipairs(sites) do
  local r=(x-s.x)^2+(z-s.z)^2
  if r<d then d,id=r,i end
 end
 return Nature.districts[id] or Nature.districts[1],id
end
function Nature.patchSpacing()
 local cells={}
 return function(x,z)
  local gx,gz=math.floor(x/7),math.floor(z/7)
  for a=gx-1,gx+1 do
   local column=cells[a]
   if column then
    for b=gz-1,gz+1 do
     for _,q in ipairs(column[b] or {}) do
      if (q.x-x)^2+(q.z-z)^2<49 then return false end
     end
    end
   end
  end
  cells[gx]=cells[gx] or {}
  local cell=cells[gx][gz] or {}
  cells[gx][gz]=cell
  cell[#cell+1]={x=x,z=z}
  return true
 end
end
function Nature.groundPlant(parent,base,size,phase,kind,district)
 local colors=FOREST[district and district.canopy or (kind==3 and 2 or 1)]
 if kind==1 then
  -- Broad, arching fern fronds: continuous paired silhouette, low to ground.
  for i=1,5 do
   local a=phase+i*2.399963; local radial=V(math.cos(a),0,math.sin(a))
   local joint=base+radial*size*.33+UP*size*.39
   Nature.blade(parent,"FernFrond",base,joint,size*.22,shade(colors,i),false,.15)
   Nature.blade(parent,"FernTip",joint,joint+radial*size*.28-UP*size*.12,size*.18,shade(colors,i+1),false,.15)
  end
 elseif kind==2 then
  for i=1,7 do
   local a=phase+i*2.399963; local radial=V(math.cos(a),0,math.sin(a))
   local root=base+radial*size*.14
   Nature.blade(parent,"MeadowGrass",root,root+radial*size*.27+UP*size*(.4+.07*(i%4)),size*.09,shade(colors,i),false,0)
  end
 else
  local top=base+UP*size*.78
  woodSegment(parent,"FlowerStem",base,top,size*.055,colors[2],false)
  for i=1,3 do
   local a=phase+i*2.399963; local radial=V(math.cos(a),0,math.sin(a))
   Nature.blade(parent,"FlowerLeaf",base+UP*size*.25,base+radial*size*.38+UP*size*.48,size*.18,shade(colors,i),false,.1)
  end
  local petals=district and district.petals or {rgb(220,191,222),rgb(183,157,211),rgb(237,219,162)}
  for i=1,5 do
   local a=phase+i*math.pi*2/5; local radial=V(math.cos(a),0,math.sin(a))
   Nature.blade(parent,"BlossomPetal",top,top+radial*size*.24+UP*size*.07,size*.16,petals[(math.floor(phase*10)%3)+1],false,0)
  end
  mkPart(Enum.PartType.Ball,V(size*.16,size*.12,size*.16),CFrame.new(top+UP*size*.05),Enum.Material.SmoothPlastic,rgb(221,171,61),parent,"FlowerCenter")
 end
end

-- Terrain-only ray: scenery cannot plant onto roofs, roads or water.
function Nature.ground(x,z,expected,sea)
 local params=RaycastParams.new(); params.FilterType=Enum.RaycastFilterType.Include
 params.FilterDescendantsInstances={Workspace.Terrain}; params.IgnoreWater=false
 local hit=Workspace:Raycast(V(x,expected+24,z),V(0,-64,0),params)
 if not hit or hit.Material==Enum.Material.Water or hit.Position.Y<sea+2 then return nil end
 return hit.Position.Y
end

-- Original botanical mesh geometry, no external asset ID. Geometry is shared
-- by the server-baked mesh and exported OBJ. No runtime editing loop.
function Nature.meshGeometry()
 local vertices,faces={},{}
 local function vertex(p) vertices[#vertices+1]=p; return #vertices end
 local function triangle(a,b,c) faces[#faces+1]={a,b,c} end
 -- Eight-point outline with convex midrib; separate upper/lower ridge.
 -- Closed geometry, not flat alpha cards. 10 vertices / 16 triangles per leaf.
 local function leaf(base,dir,side,len,width,bend)
  local normal=dir:Cross(side).Unit
  local function p(t,w,y) return base+dir*(len*t)+side*(width*w)+normal*(len*y) end
  local outline={p(0,0,0),p(.20,.36,.018),p(.48,.52,.035),p(.76,.29,.015),p(1,0,-bend),p(.76,-.29,.015),p(.48,-.52,.035),p(.20,-.36,.018)}
  local ids={};for _,q in ipairs(outline) do ids[#ids+1]=vertex(q) end
  local top=vertex(p(.45,0,.115));local bottom=vertex(p(.45,0,-.025))
  for i=1,8 do local j=i%8+1;triangle(ids[j],ids[i],top);triangle(ids[i],ids[j],bottom) end
 end
 -- Each twig is a closed six-sided tapered stem. Leaf bases are on its axis.
 local function twig(a,b)
  local axis=(b-a).Unit; local u=axis:Cross(math.abs(axis.Y)>.94 and V(1,0,0) or UP).Unit; local v=axis:Cross(u).Unit
  local rings={{},{}}
  for i=1,6 do local angle=i*math.pi/3;local radial=u*math.cos(angle)+v*math.sin(angle)
   rings[1][i]=vertex(a+radial*.0045);rings[2][i]=vertex(b+radial*.0018)
  end
  for i=1,6 do local j=i%6+1;triangle(rings[1][i],rings[1][j],rings[2][j]);triangle(rings[1][i],rings[2][j],rings[2][i]) end
  for i=2,5 do triangle(rings[1][1],rings[1][i+1],rings[1][i]);triangle(rings[2][1],rings[2][i],rings[2][i+1]) end
 end
 -- A three-dimensional canopy of 96 leaves, in twelve radial sprays at
 -- different elevations. Leaf bases lie along the radial twig axes.
 for fan=1,12 do
  local a=fan*2.3999632297; local radial=V(math.cos(a),0,math.sin(a));local tangent=V(-math.sin(a),0,math.cos(a))
  local start=V(0,0,0)
  local tip=radial*(.31+.035*(fan%3))+UP*(.13*math.sin(fan*1.65));twig(start,tip)
  for j=1,8 do
   local t=.18+.78*j/8;local sign=j%2==0 and 1 or -1
   local base=start+(tip-start)*t
   local dir=(radial*(.45+.18*math.sin(j))+tangent*sign*.82+UP*(.22+.50*math.sin(j*2.2+fan))).Unit
   local side=dir:Cross(math.abs(dir.Y)>.94 and V(1,0,0) or UP).Unit
   local roll=.55*math.sin(fan*2+j);side=side*math.cos(roll)+dir:Cross(side)*math.sin(roll)
   local len=.18+.035*math.sin(fan*4+j*2.1)
   leaf(base,dir,side,len,len*(.62+.10*math.sin(j+fan)),.055)
  end
 end
 return vertices,faces
end
-- Roblox 2026 server-baked static content; unlike a live EditableMesh,
-- opaque DataModel content replicates. On any API/permission failure retain
-- the native geometry, and never change experience security settings.
function Nature.prepareMesh()
 local storage=game:GetService("ServerStorage")
 local imported=storage:FindFirstChild("AmarithHeroLeafSpray")
 if imported and imported:IsA("MeshPart") then Nature.template=imported;return "ImportedMesh" end
 -- Use the authored native leaf geometry by default. Avoid runtime GPU mesh baking on first load.
 if Workspace:GetAttribute("HearthBakeLeaves")~=true then return "NativeWedges" end
 local editable
 local ok,result=pcall(function()
  local service=game:GetService("AssetService")
  editable=assert(service:CreateEditableMesh(),"mesh memory unavailable")
  local verts,faces=Nature.meshGeometry();local ids={}
  for i,v in ipairs(verts) do ids[i]=editable:AddVertex(v) end
  for _,f in ipairs(faces) do editable:AddTriangle(ids[f[1]],ids[f[2]],ids[f[3]]) end
  local status,content=service:CreateDataModelContentAsync(Content.fromObject(editable))
  assert(status==Enum.CreateContentResult.Success,"static mesh bake failed: "..tostring(status))
  local mesh=service:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Automatic})
  mesh.Name="AmarithSessionLeafSpray";mesh.Anchored=true;mesh.CanCollide=false;mesh.CanQuery=false;mesh.CanTouch=false;mesh.CastShadow=false
  return mesh
 end)
 if editable then pcall(function() editable:Destroy() end) end
 if ok and result then Nature.template=result;return "BakedMesh" end
 Nature.template=nil;warn("Amarith foliage: native fallback (mesh API unavailable): "..tostring(result));return "NativeWedges"
end

local function canopyCluster(parent,center,span,colors,phase,name,count)
 Nature.spray(parent,center,span,colors,phase,name,4,3,true,Color3.fromRGB(105,88,78))
end
local ArtTrees=(function()
-- Roblox ModuleScript: CelestialTrees. No Lighting writes or background loops.
local T = {}
local V, CF = Vector3.new, CFrame.new
local function rgb(r,g,b) return Color3.fromRGB(r,g,b) end
local P = {
 Sun={name='Suryael', bark=rgb(91,61,39), root=rgb(72,52,39), core=rgb(255,224,138),
  leaves={rgb(96,102,43),rgb(139,119,42),rgb(183,143,36),rgb(218,174,54),rgb(246,202,89)}},
 Moon={name='Chandrael', bark=rgb(94,99,119), root=rgb(66,72,91), core=rgb(185,219,255),
  leaves={rgb(73,100,132),rgb(108,139,172),rgb(144,161,202),rgb(181,184,226),rgb(221,231,245)}}
}
local function folder(name,parent)
 local f=Instance.new('Folder'); f.Name=name; f.Parent=parent; return f
end
local function configure(p,name,parent,color,material,collide)
 p.Name=name; p.Anchored=true; p.CanCollide=collide==true; p.CanTouch=false
 p.CanQuery=collide==true; p.CastShadow=collide==true; p.Color=color; p.Material=material; p.Parent=parent
 return p
end
local function ball(parent,name,pos,size,color,angles)
 return oval(parent,name,pos,size,color,angles)
end
local function rod(parent,name,a,b,r,color,collide)
 local delta=b-a; local length=delta.Magnitude; assert(length>0,'zero length limb')
 local axis=delta.Unit; local hint=math.abs(axis.Y)>0.95 and V(0,0,1) or V(0,1,0)
 local z=axis:Cross(hint).Unit; local y=z:Cross(axis).Unit
 local p=Instance.new('Part'); p.Shape=Enum.PartType.Cylinder
 p.Size=V(length+r*0.45,r*2,r*2); p.CFrame=CFrame.fromMatrix((a+b)*0.5,axis,y,z)
 return configure(p,name,parent,color,Enum.Material.Wood,collide)
end
local function smooth(x) x=math.max(0,math.min(1,x)); return x*x*(3-2*x) end
local function finite(x) return type(x)=='number' and x==x and math.abs(x)<math.huge end
 local radianceCache=setmetatable({}, {__mode="k"})
 local function paintTree(tree,amount)
  local cache=radianceCache[tree]
  if not cache then
   local pal=P[tree:GetAttribute("CelestialKind")]
   if not pal then return end
   cache={leaves={},lights={},bounce={},pal=pal,step=-1}
   for _,p in ipairs(tree:GetDescendants()) do
    if p:IsA("BasePart") and (p.Name=="LeafMesh" or p.Name=="CelestialLeafBlade" or p.Name=="PendantLeaf") then
     cache.leaves[#cache.leaves+1]={part=p,base=p.Color}
    elseif p:IsA("PointLight") and p.Name=="CrownRadiance" then
     cache.lights[#cache.lights+1]=p
    elseif p:IsA("PointLight") and p.Name=="MoonSurfaceRadiance" then
     cache.bounce[#cache.bounce+1]=p
    end
   end
   radianceCache[tree]=cache
  end
  -- 32 smooth color steps over the existing dawn/dusk phase; no geometry rebuild.
  local step=math.floor(amount*32+.5)
  if cache.step==step then return end
  cache.step=step; local a=step/32
  local hue=cache.pal.core
  for _,leaf in ipairs(cache.leaves) do
   local p=leaf.part
   -- Dark off-phase hues retain form, while active leaves are self-lit from every angle.
   p.Color=leaf.base:Lerp(hue,.36*a):Lerp(Color3.new(0,0,0),.84*(1-a))
  end
  for _,light in ipairs(cache.lights) do light.Brightness=2.2*a end
  for _,light in ipairs(cache.bounce) do light.Brightness=1.45*a;light.Enabled=a>0 end
 end
-- Phase is an externally supplied, already continuous daylight fraction, not ClockTime.
function T.SetPhase(sun,moon,daylight)
 assert(finite(daylight),'daylight must be finite')
 local d=smooth(daylight)
 local function apply(tree,amount)
  local core=tree and tree:FindFirstChild('CelestialCore')
  if not core then return end
  core.Transparency=0.10+0.58*(1-amount)
  local light=core:FindFirstChild('LocalRadiance')
  if light then light.Brightness=2.4*amount end
  paintTree(tree,amount)
 end
 apply(sun,d); apply(moon,1-d)
end
-- config: Kind, Origin (ground contact), Scale, Seed, Parent, LeafTemplate (optional MeshPart),
-- CollidableTrunk (optional). Returns a NEW model. Never replaces an existing tree automatically.
function T.Build(config)
 assert(type(config)=='table','configuration required')
 local kind=config.Kind; local pal=assert(P[kind],'Kind must be Sun or Moon')
 local origin=assert(config.Origin,'Origin required'); local s=config.Scale or 1
 assert(typeof(origin)=='Vector3','Origin must be Vector3')
 assert(finite(s) and s>=0.25 and s<=8,'Scale must be in [0.25,8]')
 local seed=config.Seed or (kind=='Sun' and 3701 or 3702)
 assert(finite(seed) and seed%1==0,'Seed must be an integer')
 local rng=Random.new(seed); local model=Instance.new('Model'); model.Name=pal.name
 model:SetAttribute('CelestialKind',kind); model:SetAttribute('ArtSeed',seed)
 local wood=folder('Structure',model); local foliage=folder('Foliage',model); local drapes=folder('HangingFoliage',model)
 local template=config.LeafTemplate
 if template then assert(template:IsA('MeshPart'),'LeafTemplate must be a MeshPart') end
 local function pos(x,y,z) return origin+V(x,y,z)*s end
 local function limb(name,a,b,r,solid,color) return rod(wood,name,a,b,r*s,color or pal.bark,solid) end
 local function random(a,b) return rng:NextNumber(a,b) end
 local function shade(i) return pal.leaves[math.max(1,math.min(#pal.leaves,i))] end
 local function cluster(center,width,height,index)
  local turn=random(0,math.pi*2)
  if template then
   local p=template:Clone(); p:ClearAllChildren(); p.Size=V(width,height,width*0.85)*s
   p.CFrame=CF(center)*CFrame.Angles(0,turn,0); p.Transparency=0; p.Reflectance=0
   configure(p,'LeafMesh',foliage,shade(index),Enum.Material.Grass,false)
  else
   Nature.spray(foliage,center,width*s,pal.leaves,turn,'CelestialLeafBlade',4,3,true,pal.bark,kind=='Moon' and 1.12 or 1)
  end
 end
 -- Curved, tapering trunk. Joint knots hide cylinder seams.
 local spine={pos(0,0,0),pos(-1.1,8,0.6),pos(1.2,18,-0.9),pos(-0.9,29,0.8),pos(2.0,39,0.6),pos(0.4,48,0)}
 local radii={4.1,3.5,2.7,1.9,0.95}
 for i=1,#spine-1 do
  local p=limb('Trunk',spine[i],spine[i+1],radii[i],config.CollidableTrunk)
  if i==1 then model.PrimaryPart=p end
  if i>1 then ball(wood,'TrunkKnot',spine[i],V(2,2,2)*radii[i]*s,pal.bark) end
 end
 -- Root buttresses remain above the ground plane; terrain integration is external.
 for i=1,8 do
  local a=i*math.pi/4+random(-0.17,0.17); local r=random(7,10)
  local mid=pos(math.cos(a)*5,1.6,math.sin(a)*5)
  local endp=pos(math.cos(a)*r,0.35,math.sin(a)*r)
  limb('Root',spine[2],mid,1.15,false,pal.root); limb('RootTip',mid,endp,0.62,false,pal.root)
 end
 -- Three overlapping tiers: no leafless main branches or separate dots in the sky.
 local tiers={{n=7,y=20,r=22,h=37,w=20},{n=6,y=28,r=15,h=43,w=18},{n=4,y=36,r=8.5,h=49,w=15}}
 for tier,t in ipairs(tiers) do
  for i=1,t.n do
   local a=i*2*math.pi/t.n+tier*0.72+random(-0.15,0.15)
   local x,z=math.cos(a),math.sin(a); local skew=kind=='Moon' and 1.12 or 1
   local lean=kind=='Moon' and tier*1.15 or 0
   local start=pos(tier==1 and 0.8 or tier==2 and -0.7 or 1.3,t.y,tier==1 and -0.6 or 0.5); local mid=pos(x*t.r*0.48+lean*0.4,t.y+5,z*t.r*0.48*skew)
   local elbow=pos(x*t.r*0.78+lean*0.75,t.h-5,z*t.r*0.78*skew)
   local tip=pos(x*t.r+lean,t.h+random(-2.1,2.1),z*t.r*skew)
   local radius=(tier==1 and 1.38 or tier==2 and 0.98 or 0.64)
   limb('PrimaryLimb',start,mid,radius,false); limb('TaperedLimb',mid,elbow,radius*0.68,false)
   limb('Twig',elbow,tip,radius*0.36,false)
   cluster(tip,t.w,t.w*0.66,tier+1)
   -- Side lobes overlap the main crown and connect to actual secondary limbs.
   for sign=-1,1,2 do
    local b=a+sign*0.34; local rr=t.r*0.88
    local sub=pos(math.cos(b)*rr+lean,t.h-2+random(-1.2,1.2),math.sin(b)*rr*skew)
    limb('SecondaryLimb',elbow,sub,radius*0.32,false)
    cluster(sub,t.w*0.73,t.w*0.46,tier)
   end
   -- Four short tapered hanging clusters, all attached beneath the outer canopy.
   if tier==1 and i%2==1 then
    local drop=tip; limb("PendantAnchor",tip,tip-V(0,3.0,0)*s,.09,false,pal.bark)
    for j=1,4 do
     local w=1.7-j*0.23; local at=drop-V(0,(j-1)*0.65,0)*s
     local side=V(math.cos(a),0,math.sin(a))*s
     local top=at+V(0,.5,0)*s
     limb('PendantTwig',top,top-V(0,1.1,0)*s,.07,false,pal.bark)
     Nature.blade(drapes,'PendantLeaf',top,top+side*w*.55-V(0,1.15,0)*s,w*.7*s,shade(3+j%2),true,.25)
     Nature.blade(drapes,'PendantLeaf',top,top-side*w*.55-V(0,1.15,0)*s,w*.7*s,shade(3+(j+1)%2),true,-.25)
    end
   end
  end
 end
 local crownLean=kind=='Moon' and 3 or 0
 cluster(pos(crownLean,49,0),14,8,4); cluster(pos(crownLean*0.6,43,0),15,9,3)
 local core=ball(model,'CelestialCore',pos(0,29,-3.6),V(5.6,5.6,5.6)*s,pal.core)
 core.Material=Enum.Material.Neon; core.CastShadow=false
 local light=Instance.new('PointLight'); light.Name='LocalRadiance'; light.Color=pal.core
 light.Range=math.min(48,22*s); light.Brightness=0; light.Shadows=false; light.Parent=core
 core.Transparency=0.68
 -- Permanent leaf geometry, active radiance controlled only by the world day phase.
 for _,p in ipairs(model:GetDescendants()) do
  if p:IsA("BasePart") and (p.Name=="LeafMesh" or p.Name=="CelestialLeafBlade" or p.Name=="PendantLeaf") then
   p.Material=Enum.Material.Neon; p.CastShadow=false
  end
 end
 -- A small fixed light budget illuminates the inner forks, not the whole world.
 for i=1,5 do
  local a=i*math.pi*2/5
  local anchor=Instance.new("Attachment");anchor.Name="CrownGlowAnchor"
  anchor.Position=V(math.cos(a)*11*s,4*s,math.sin(a)*11*s);anchor.Parent=core
  local light=Instance.new("PointLight");light.Name="CrownRadiance";light.Color=pal.core;light.Range=60;light.Brightness=0;light.Shadows=false;light.Parent=anchor
 end
 model.Parent=config.Parent or workspace
 return model
end
return T

end)()
-- 043: Fixed, invisible bounce-light anchors give Chandrael's trunk and
-- summit a real local light contribution. Long-range lunar fill is rendered
-- by the existing client lighting authority, not a second world clock.
local function addMoonSurfaceLights(model,cx,cz,peakY)
 local holder=Instance.new("Folder");holder.Name="LunarSurfaceRadiance";holder.Parent=model
 local function bounce(x,y,z)
  local p=mkPart(Enum.PartType.Block,V(1,1,1),CFrame.new(x,y,z),Enum.Material.SmoothPlastic,rgb(255,255,255),holder,"MoonBounceAnchor")
  p.Transparency=1;p.CastShadow=false
  local light=Instance.new("PointLight");light.Name="MoonSurfaceRadiance";light.Color=rgb(153,197,255)
  light.Range=60;light.Brightness=0;light.Enabled=false;light.Shadows=false;light.Parent=p
 end
 for _,h in ipairs({18,65,112,159})do bounce(cx,peakY+h,cz-15)end
 for _,ring in ipairs({{r=38,n=6},{r=92,n=10}})do
  for i=1,ring.n do
   local a=i*math.pi*2/ring.n;local x,z=cx+math.cos(a)*ring.r,cz+math.sin(a)*ring.r
   local expected=WorldGeo.heightAt(x,z);local y=Nature.ground(x,z,expected,WorldGeo.getSeaLevel())
   if y then bounce(x,y+12,z)end
  end
 end
end
local function buildTree(kind,cx,cz,peakY,folder)
 local template=Nature.template
 local model=ArtTrees.Build({Kind=kind=="sun" and "Sun" or "Moon",Origin=Vector3.new(cx,peakY,cz),Scale=6.45,Parent=folder,CollidableTrunk=true,LeafTemplate=template})
 -- Preserve the old model identifiers; display the creator-approved names as attributes.
 model:SetAttribute("DisplayName",model.Name)
 model.Name=kind=="sun" and "SunTree" or "MoonTree"
 model.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
 if kind=="moon" then addMoonSurfaceLights(model,cx,cz,peakY)end
 local core=model:FindFirstChild("CelestialCore")
 return {kind=kind,model=model,crown=core,light=core:FindFirstChild("LocalRadiance"),position=core.Position}
end

local function solidPart(shape, size, cframe, material, color, parent, name)
	local p = mkPart(shape, size, cframe, material, color, parent, name)
	p.CanCollide = true
	p.CanQuery = true
	p.CanTouch = true
	return p
end

local function deckBetween(a, b, width, thickness, parent, material, color, name)
	local delta = b - a
	if delta.Magnitude < 0.05 then return nil end
	local mid = (a + b) / 2
	local part = solidPart(Enum.PartType.Block,
		Vector3.new(width, thickness, delta.Magnitude + 1), CFrame.lookAt(mid, b),
		material, color, parent, name)
	return part
end

local function makeVerticalCylinder(position, height, diameter, material, color, parent, name, collidable)
	local ctor = collidable and solidPart or mkPart
	return ctor(Enum.PartType.Cylinder, Vector3.new(height, diameter, diameter),
		CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90)),
		material, color, parent, name)
end

local function findIslandShore(m)
	local sea = WorldGeo.getSeaLevel()
	local sign = m.x >= 0 and 1 or -1
	local shoreRadius = m.radius or 520
	for r = shoreRadius, 28, -2 do
		if WorldGeo.heightAt(m.x - sign * r, m.z) >= sea + 2 then
			shoreRadius = r
			break
		end
	end
	return shoreRadius
end

local function buildIslandAccess(m, parent)
 local sign=m.x>=0 and 1 or -1
 local landingRadius=math.max(36,findIslandShore(m)-18)
 local startAngle=sign>0 and math.pi or 0
 local points={}
 local steps=300
 for i=0,steps do
  local t=i/steps; local radius=landingRadius*(1-t)+76*t
  local angle=startAngle+t*math.pi*6
  local x=m.x+math.cos(angle)*radius; local z=m.z+math.sin(angle)*radius
  points[#points+1]=Vector3.new(x,WorldGeo.heightAt(x,z)+4,z)
 end
 -- Raise valleys as needed, never bury the deck. Forward/backward passes
 -- compute the smallest majorant with a 0.32 slope bound along the route.
 local function adjust(i,j)
  local a,b=points[i],points[j]
  local run=Vector3.new(a.X-b.X,0,a.Z-b.Z).Magnitude
  local y=math.max(a.Y,b.Y-run*0.32)
  points[i]=Vector3.new(a.X,y,a.Z)
 end
 for i=2,#points do adjust(i,i-1) end
 for i=#points-1,1,-1 do adjust(i,i+1) end
 local path=Instance.new("Folder"); path.Name=m.tree=="sun" and "SunSummitPath" or "MoonSummitPath"; path.Parent=parent
 local function support(p,holder,width)
  local bed=WorldGeo.heightAt(p.X,p.Z)-2; local h=math.max(2,p.Y-2-bed)
  solidPart(Enum.PartType.Block,Vector3.new(width,h,width),CFrame.new(p.X,bed+h/2,p.Z),Enum.Material.Limestone,Color3.fromRGB(184,180,164),holder,"StoneSupport")
 end
 -- A small landing court and pillars mark the island route; never span open sea.
 local landing=points[1]
 local court=Instance.new("Folder");court.Name=m.tree=="sun" and "SunLandingCourt" or "MoonLandingCourt";court.Parent=parent
 solidPart(Enum.PartType.Block,Vector3.new(22,3,22),CFrame.new(landing-Vector3.new(0,1,0)),Enum.Material.Limestone,Color3.fromRGB(226,220,198),court,"LandingCourt")
 support(landing,court,12)
 for _,side in ipairs({-1,1}) do
  local q=landing+Vector3.new(0,7,side*9)
  makeVerticalCylinder(q,14,3,Enum.Material.Marble,Color3.fromRGB(231,226,211),court,"LandingColumn",true)
 end
 deckBetween(landing+Vector3.new(0,14,-10),landing+Vector3.new(0,14,10),4,2,court,Enum.Material.Limestone,Color3.fromRGB(226,220,198),"LandingLintel")
 for i=2,#points do
  local p=points[i]
  deckBetween(points[i-1],p,14,3,path,Enum.Material.Marble,Color3.fromRGB(221,220,211),"SummitWalkway")
  if i%4==0 then support(p,path,6) end
 end
end

local DREAM_GROVE_COLORS = {
	Color3.fromRGB(115, 182, 137),
	Color3.fromRGB(162, 196, 170),
	Color3.fromRGB(183, 157, 204),
	Color3.fromRGB(219, 194, 139),
}

local function buildDreamGrove(parent, cx, cz, baseY)
	for i = 1, 18 do
		local angle = i * 2.399963229728653 -- golden angle: avoid straight rows
		local radius = 195 + (i % 5) * 35
		local x = cx + math.cos(angle) * radius
		local z = cz + math.sin(angle) * radius
		local ground = WorldGeo.heightAt(x, z)
		if not WorldGeo.isWater(x, z) then
			local trunkHeight = 18 + (i % 4) * 3
			local trunk = makeVerticalCylinder(Vector3.new(x, ground + trunkHeight / 2, z), trunkHeight, 2.2,
				Enum.Material.Wood, Color3.fromRGB(111, 79, 58), parent, "DreamGroveTrunk", false)
			trunk.CanQuery = false
			local canopySize = 13 + (i % 3) * 3
			local leaf = mkPart(Enum.PartType.Ball, Vector3.new(canopySize, canopySize * 1.25, canopySize),
				CFrame.new(x, ground + trunkHeight, z), Enum.Material.LeafyGrass,
				DREAM_GROVE_COLORS[(i - 1) % #DREAM_GROVE_COLORS + 1], parent, "DreamGroveCanopy")
			leaf.Transparency = 0.14
		end
	end
end

-- Construct a geographically grounded mythical country with a bounded budget.
-- Buildings are creator-placed environmental landmarks, not fabricated NPC history.
-- 039: original native geometry. Embedded in Celestial; no external asset or lighting authority.
local Art039 = {}
local function artKit(root,geo)
 local K={root=root,geo=geo,reservations={},routes={},falls={},usedGaps={},hallFloors={}}
 local stone=rgb(229,220,199);local warm=rgb(194,181,154);local gold=rgb(190,148,70)
 local roof=rgb(43,105,112);local darkRoof=rgb(33,76,88);local wood=rgb(115,82,54)
 local water=rgb(74,157,174);local foam=rgb(218,239,236);local moss=rgb(89,126,69)
 local M=Enum.Material;local B=Enum.PartType.Block
 K.palette={stone=stone,warm=warm,gold=gold,roof=roof,wood=wood,water=water,foam=foam,moss=moss}
 local function group(name,parent) return folder(name,parent or root) end
 local function part(p,n,cf,s,c,m,solid)
  local q=mkPart(B,s,cf,m or M.Marble,c or stone,p,n)
  q.CanCollide=solid==true;q.CanQuery=solid==true;q.CanTouch=false
  return q
 end
 local function block(p,n,pos,s,c,m,solid) return part(p,n,CFrame.new(pos),s,c,m,solid) end
 local function cyl(p,n,pos,h,d,c,m,solid)
  local q=makeVerticalCylinder(pos,h,d,m or M.Marble,c or stone,p,n,solid==true)
  q.CanTouch=false;return q
 end
 local function rail(p,n,a,b,w,c,m,solid)
  local q=beam(a,b,w,m or M.Marble,c or stone,p,n)
  if q then q.CanCollide=solid==true;q.CanQuery=solid==true;q.CanTouch=false end
  return q
 end
 local function strip(p,n,a,b,width,thick,c,m,solid)
  local d=b-a;if d.Magnitude<.05 then return nil end
  local back=-d.Unit;local right=UP:Cross(back)
  if right.Magnitude<.001 then right=V(1,0,0) else right=right.Unit end
  local normal=back:Cross(right).Unit
  return part(p,n,CFrame.fromMatrix((a+b)/2,right,normal,back),V(width,thick,d.Magnitude+.28),c,m,solid)
 end
 local cache={}
 local function ground(x,z)
  local key=string.format('%.3f:%.3f',x,z);local h=cache[key]
  if h==nil then local expected=geo.heightAt(x,z);h=Nature.ground(x,z,expected,geo.getSeaLevel()) or expected;cache[key]=h end
  return h
 end
 local function high(x,z,w,l)
  local hi,lo=-math.huge,math.huge
  for i=0,math.ceil(w/2) do for j=0,math.ceil(l/2) do
   local h=ground(x-w/2+w*i/math.ceil(w/2),z-l/2+l*j/math.ceil(l/2));hi=math.max(hi,h);lo=math.min(lo,h)
  end end
  return hi,lo
 end
 local function frame(x,y,z,front)
  local f=front or V(0,0,1);f=V(f.X,0,f.Z).Unit
  return CFrame.fromMatrix(V(x,y,z),UP:Cross(f),UP,f)
 end
 local function at(cf,x,y,z) return (cf*CFrame.new(V(x,y,z))).Position end
 -- Actual voussoir arch: 11 individually oriented tapered-looking stone blocks.
 -- Inner opening is never filled by a giant wall or opaque roof block.
 local function arch(p,cf,rise,r,depth,thick)
  local count=13;local da=math.pi/count;local rr=r+thick/2
  for i=0,count-1 do
   local a=(i+.5)*da;local c=math.cos(a);local s=math.sin(a)
   local localCF=CFrame.fromMatrix(V(c*rr,rise+s*rr,0),V(s,-c,0),V(c,s,0),V(0,0,1))
   local width=2*(r+thick)*math.tan(da/2)+.12
   part(p,i==6 and 'ArchKeystone' or 'ArchVoussoir',cf*localCF,V(width,thick,depth),i==6 and gold or stone,M.Marble,false)
  end
 end
 local function column(p,cf,x,z,h,d)
  part(p,'ColumnFoot',cf*CFrame.new(x,.45,z),V(d*1.7,.9,d*1.7),warm,M.Limestone,true)
  part(p,'ColumnPlinth',cf*CFrame.new(x,1.15,z),V(d*1.35,.5,d*1.35),stone,M.Marble,true)
  cyl(p,'ColumnShaft',at(cf,x,(1.38+h-.75)/2,z),h-.75-1.38,d,stone,M.Marble,true)
  cyl(p,'CapitalRing',at(cf,x,h-1.25,z),.7,d*1.3,gold,M.Metal,false)
  part(p,'ColumnCapital',cf*CFrame.new(x,h-.45,z),V(d*1.65,.9,d*1.65),stone,M.Marble,true)
 end
 local function platform(p,x,z,w,l)
  -- Terrain-conforming civic foundations: keep the walkable floor, but replace
  -- the old monolithic raised slab with a stepped perimeter and visible geology.
  local hi,lo=high(x,z,w,l);local y=hi+3.8
  local floor=block(p,'PavedFloor',V(x,y-.275,z),V(w,.55,l),stone,M.Marble,true)
  floor:SetAttribute('TerrainConforming',true)
  local sides={{x=x-w/2,z=z,wx=1.05,wz=l+.6},{x=x+w/2,z=z,wx=1.05,wz=l+.6},{x=x,z=z-l/2,wx=w+.6,wz=1.05},{x=x,z=z+l/2,wx=w+.6,wz=1.05}}
  for _,s in ipairs(sides) do
   local gy=ground(s.x,s.z)-1;local h=math.max(1.2,y-gy)
   block(p,'SteppedFoundation',V(s.x,(y-1+gy)/2,s.z),V(s.wx,h,s.wz),warm,M.Limestone,true)
   if h>10 then
    local tiers=math.min(4,math.ceil(h/10))
    for tier=1,tiers-1 do
     local ty=gy+1+tier*10
     block(p,'GeologyCourse',V(s.x,ty,s.z),V(s.wx+1.5,.7,s.wz+1.5),stone,M.Slate,false)
    end
   end
  end
  return y
 end
 local function reserve(x,z,r) K.reservations[#K.reservations+1]={x=x,z=z,r=r} end
 local function roofGable(p,cf,w,l,h)
  local half=w/2+2;local rise=w*.29;local pitch=math.atan(rise/half)
  for _,side in ipairs({-1,1}) do
   local a=cf*CFrame.new(side*half/2,h+rise/2,0)*CFrame.Angles(0,0,-side*pitch)
   part(p,'SlopedTealRoof',a,V(math.sqrt(half^2+rise^2)+.4,1.05,l+5),roof,M.Slate,true)
   for j=0,math.ceil(l/5) do
    local z=-l/2-2+(l+4)*j/math.ceil(l/5)
    part(p,'RaisedRoofSeam',a*CFrame.new(0,.66,z),V(math.sqrt(half^2+rise^2)+.3,.18,.26),darkRoof,M.Slate,false)
   end
   part(p,'GildedEave',cf*CFrame.new(side*half,h,0),V(.9,.8,l+5.6),gold,M.Metal,false)
  end
  part(p,'RoofRidge',cf*CFrame.new(0,h+rise+.45,0),V(1.1,.85,l+5.8),gold,M.Metal,false)
  for _,side in ipairs({-1,1}) do
   for _,endz in ipairs({-l/2-2.6,l/2+2.6}) do
    rail(p,'GableRake',at(cf,side*half,h,endz),at(cf,0,h+rise,endz),.8,gold,M.Metal,false)
   end
  end
 end
 local function dome(p,cf,y,r,h)
  -- A stepped 12-ring silhouette, not a sphere canopy. Overlapping rings meet.
  for i=1,12 do
   local t0=(i-1)/12;local t1=i/12;local t=(t0+t1)/2
   local radius=r*math.sqrt(math.max(.015,1-t*t))
   cyl(p,'DomeCourse',at(cf,0,y+h*t,0),h/12+.16,radius*2,roof,M.Slate,true)
   if i==1 or i==5 or i==9 then cyl(p,'DomeBand',at(cf,0,y+h*t0+.12,0),.4,2*r*math.sqrt(1-t0*t0)+.25,gold,M.Metal,false) end
  end
  cyl(p,'Finial',at(cf,0,y+h+1.9,0),3.8,.8,gold,M.Metal,false)
 end
 local function bench(p,cf,x,z)
  for _,s in ipairs({-1,1})do part(p,'BenchPedestal',cf*CFrame.new(x+s*2,.85,z),V(.8,1.7,1.6),warm,M.Limestone,true)end
  part(p,'BenchSeat',cf*CFrame.new(x,1.8,z),V(6,.5,2.1),wood,M.WoodPlanks,true)
 end
 local function lantern(p,pos)
  local foot=pos.Y;local bed=ground(pos.X,pos.Z)-.5
  -- The foot is either on a deck or on an actual grounded stone pedestal.
  if foot-bed>1 then block(p,'LampFoundation',V(pos.X,(foot+bed)/2,pos.Z),V(1.45,foot-bed,1.45),warm,M.Limestone,true) end
  cyl(p,'LampFoot',pos+V(0,.18,0),.36,1.25,warm,M.Limestone,true)
  cyl(p,'LampPost',pos+V(0,2.15,0),4.3,.6,gold,M.Metal,false)
  block(p,'LampGlass',pos+V(0,4.8,0),V(1.1,1.4,1.1),rgb(249,214,151),M.Glass,false)
  block(p,'LampCap',pos+V(0,5.7,0),V(1.65,.4,1.65),gold,M.Metal,false)
  -- Intentionally no additional dynamic lights: existing illumination authority stays intact.
 end
 local function planter(p,pos,r)
  cyl(p,'PlanterFoot',pos+V(0,.45,0),.9,r*2,warm,M.Limestone,true)
  cyl(p,'PlanterRim',pos+V(0,1,0),.35,r*2+.25,stone,M.Marble,true)
  cyl(p,'PlanterSoil',pos+V(0,1.22,0),.17,r*1.7,rgb(85,68,47),M.Ground,false)
  for i=1,4 do local a=i*2.39996;Nature.groundPlant(p,pos+V(math.cos(a)*r*.45,1.34,math.sin(a)*r*.45),1.55,a,i%3+1) end
 end
 local function path(p,points,width,style)
  -- First retain a gentle ramp when feasible, then permit steep stair sections
  -- instead of raising a fixed architectural endpoint above its floor.
  local original={};for i,q in ipairs(points)do original[i]=q end
  local function solve(grade)
   for i,q in ipairs(original)do points[i]=q end
   local function lift(i,j)
    local a,b=points[i],points[j];local run=V(a.X-b.X,0,a.Z-b.Z).Magnitude
    points[i]=V(a.X,math.max(a.Y,b.Y-grade*run),a.Z)
   end
   for i=2,#points do lift(i,i-1) end;for i=#points-1,1,-1 do lift(i,i+1) end
  end
  solve(.30)
  if style~='dock' and (points[1].Y>original[1].Y+.02 or points[#points].Y>original[#points].Y+.02) then solve(.75) end
  local a0,b0=original[1],original[#original]
  local endpointError=math.max(math.abs(points[1].Y-a0.Y),math.abs(points[#points].Y-b0.Y))
  K.maxEndpointError=math.max(K.maxEndpointError or 0,endpointError)
  -- Avoid silent disconnected joins on unexpected terrain seeds. The shipped seed
  -- is checked offline. A steep local section becomes small supported stair treads.
  local function stairs(a,b)
   local delta=b-a;local horiz=V(delta.X,0,delta.Z);local run=horiz.Magnitude
   local n=math.max(1,math.ceil(math.abs(delta.Y)/.60));local f=horiz.Unit
   for j=0,n do
    local t=j/n;local q=a+delta*t;local ht=.60
    part(p,'TerraceStairTread',CFrame.lookAt(q-V(0,ht/2,0),q-V(0,ht/2,0)+f),V(width,ht,run/n+.26),stone,M.Marble,true)
    -- A vertical support at every tread ensures the stairs do not float.
    local gy=ground(q.X,q.Z)-.8;local bottom=q.Y-ht+.03
    if bottom>gy+.08 then
     part(p,'TerraceStairFoundation',CFrame.lookAt(V(q.X,(bottom+gy)/2,q.Z),V(q.X,(bottom+gy)/2,q.Z)+f),V(width*.86,bottom-gy,run/n+.12),warm,M.Limestone,true)
    end
   end
  end
  for i=2,#points do
   local a,b=points[i-1],points[i];local dock=style=='dock'
   local run=V(b.X-a.X,0,b.Z-a.Z).Magnitude
   if not dock and run>.05 and math.abs(a.Y-b.Y)>run*.30+.001 then stairs(a,b)
   else strip(p,dock and 'TimberJettyDeck' or 'ContinuousPaving',a-V(0,.65,0),b-V(0,.65,0),width,1.3,dock and wood or stone,dock and M.WoodPlanks or M.Limestone,true) end
   local bed=ground(b.X,b.Z)-1
   if b.Y-bed>2.1 then
    if dock then
     local side=V(b.Z-a.Z,0,a.X-b.X).Unit
     for _,sign in ipairs({-1,1})do local foot=b+side*width*.34*sign;local gy=ground(foot.X,foot.Z)-1;local ht=b.Y-.65-gy
      if ht>0 then cyl(p,'TimberJettyPile',V(foot.X,gy+ht/2,foot.Z),ht,1.9,wood,M.Wood,true)end
     end
    else
     -- A support must not protrude through a descending deck. Sample at the
     -- midpoint, and use a sloped cap beneath the actual pavement.
     local mid=(a+b)/2;local base=ground(mid.X,mid.Z)-1;local top=math.min(a.Y,b.Y)-1.20
     if top>base+.15 then
      local horiz=V(b.X-a.X,0,b.Z-a.Z);local pos=V(mid.X,(top+base)/2,mid.Z)
      part(p,'RoadPier',CFrame.lookAt(pos,pos+horiz),V(width*.72,top-base,math.max(.4,horiz.Magnitude*.82)),warm,M.Limestone,true)
      strip(p,'PierCap',a-V(0,1.53,0),b-V(0,1.53,0),width*.72,.85,warm,M.Limestone,true)
     end
    end
   end
   if i%5==0 and style~='gardenBridge' then
    local right=V(b.Z-a.Z,0,a.X-b.X).Unit
    for _,s in ipairs({-1,1}) do
     local q=b+right*(width/2-.85)*s;lantern(p,V(q.X,b.Y-.06,q.Z))
    end
   end
  end
  K.routes[#K.routes+1]=points
  return points
 end
 local function samplePath(a,b,width)
  local dist=V(a.X-b.X,0,a.Z-b.Z).Magnitude;if dist<1 then return {a,b} end
  local n=math.ceil(dist/4);local pts={}
  local right=V(b.Z-a.Z,0,a.X-b.X).Unit
  for i=0,n do
   local t=i/n;local x=a.X+(b.X-a.X)*t;local z=a.Z+(b.Z-a.Z)*t
   local y=a.Y+(b.Y-a.Y)*t
   if K.heartSite then
    local rad=V(x-K.heartSite.x,0,z-K.heartSite.z).Magnitude
    -- Account for the full width of a walkway at a circular terrace edge.
    if rad<62+width*.5 then y=math.max(y,K.heartTop+.18)
    elseif rad<84+width*.5 then y=math.max(y,K.heartTop-5+.18)
    elseif rad<105+width*.5 then y=math.max(y,K.heartTop-10+.18) end
   end
   for _,s in ipairs({-1,0,1}) do local q=V(x,0,z)+right*width*.5*s;y=math.max(y,ground(q.X,q.Z)+2.1) end
   pts[#pts+1]=V(x,y,z)
  end
  pts[1]=a;pts[#pts]=b
  return pts
 end
 local function connect(p,a,b,width,style) return path(p,samplePath(a,b,width),width,style) end
 K.connect=connect;K.group=group;K.reserve=reserve;K.ground=ground
 function K.hall(site,center,w,l,h,style)
  local p=group(site.name);local front=V(center.x-site.x,0,center.z-site.z).Unit
  -- Rotate within a square foundation so all corners remain supported.
  local span=math.sqrt(w*w+l*l)+8;local y=platform(p,site.x,site.z,span,span)
  -- Use warm mineral/ivory architectural palette; reserve purple/violet for rare botanical accents.
  K.hallFloors[site.name]={y=y,span=span}
  local cf=frame(site.x,y,site.z,front);local r=(w-12)/4;local spring=h*.52
  local xs={-w/2+3,0,w/2-3}
  for _,z in ipairs({-l/2+3,l/2-3}) do
   for _,x in ipairs(xs) do column(p,cf,x,z,spring,3.2) end
   for j=1,2 do arch(p,cf*CFrame.new((xs[j]+xs[j+1])/2,0,z),spring,r,3.1,1.8) end
  end
  local bays=math.max(2,math.floor(l/17));local step=(l-6)/bays
  for _,s in ipairs({-1,1}) do
   local x=s*(w/2-3)
   for j=1,bays-1 do column(p,cf,x,-l/2+3+j*step,spring,3.2) end
   for j=0,bays-1 do arch(p,cf*CFrame.new(x,0,-l/2+3+(j+.5)*step)*CFrame.Angles(0,math.pi/2,0),spring,step/2-1.2,3.1,1.6) end
   part(p,'SideEntablature',cf*CFrame.new(x,h,0),V(4.8,2,l),stone,M.Marble,true)
  end
  for _,z in ipairs({-l/2+3,l/2-3}) do part(p,'FrontCornice',cf*CFrame.new(0,h,z),V(w,2,4),stone,M.Marble,true) end
  -- Fill only the space ABOVE the arches with continuous clerestory panels.
  for _,s in ipairs({-1,1})do
   part(p,'Clerestory',cf*CFrame.new(s*(w/2-3),(h+spring+step/2+1)/2,0),V(3,math.max(1,h-spring-step/2-1),l-5),stone,M.Marble,false)
  end
  roofGable(p,cf,w,l,h+1.3)
  for _,s in ipairs({-1,1})do
   bench(p,cf,s*(w/2-8),0);lantern(p,at(cf,s*(w/2+4),0,l/2-4))
   planter(p,at(cf,s*(w/2+5),0,-l/2+6),3.1)
  end
  if style=='library' then
   for i=1,3 do for _,s in ipairs({-1,1})do
    local x=s*(w/2-9);local z=-l/2+10+i*8
    part(p,'ShelfBack',cf*CFrame.new(x+s*.92,3,z),V(.22,6,5.6),wood,M.WoodPlanks,true)
    for _,endZ in ipairs({-2.7,2.7})do part(p,'ShelfSide',cf*CFrame.new(x,3,z+endZ),V(2,6,.25),wood,M.WoodPlanks,true)end
    local colors={rgb(106,50,43),rgb(52,87,83),rgb(76,65,112),rgb(140,108,58),rgb(62,75,94)}
    for j=0,3 do
     local shelfY=.18+j*1.75
     part(p,'ArchiveShelf',cf*CFrame.new(x,shelfY,z),V(2.1,.24,5.6),wood,M.WoodPlanks,true)
     if j<3 then for k=1,7 do
      local ht=.8+.38*((i+j+k)%3)/2;local zz=z-2.2+(k-1)*.70;local col=colors[(i+j+k)%#colors+1]
      part(p,'BoundBook',cf*CFrame.new(x-s*.18,shelfY+.12+ht/2,zz),V(1.25,ht,.52),col,M.SmoothPlastic,false)
      part(p,'BookSpineBand',cf*CFrame.new(x-s*.82,shelfY+.35,zz),V(.08,.08,.50),gold,M.Metal,false)
     end end
    end
   end end
   part(p,'ReadingTable',cf*CFrame.new(0,2.1,-5),V(7,.6,12),wood,M.WoodPlanks,true)
   for _,s in ipairs({-1,1})do part(p,'TableLeg',cf*CFrame.new(0,1.06,-5+s*4),V(1,2.12,1),wood,M.Wood,true) end
   for _,z in ipairs({-8,-3})do
    local desk=cf*CFrame.new(-.8,2.4,z)*CFrame.Angles(0,.18,0)
    part(p,'OpenBookCover',desk*CFrame.new(0,.08,0),V(2.4,.16,1.7),rgb(95,57,45),M.Wood,false)
    for _,s in ipairs({-1,1})do
     local page=desk*CFrame.new(s*.55,.19,0)*CFrame.Angles(0,0,s*.09)
     part(p,'OpenBookPages',page,V(1.08,.10,1.53),rgb(235,222,185),M.SmoothPlastic,false)
     for k=1,5 do part(p,'InkLine',page*CFrame.new(0,.057,-.53+k*.17),V(.72,.009,.025),rgb(75,59,48),M.SmoothPlastic,false)end
    end
    part(p,'Parchment',cf*CFrame.new(1.65,2.44,z+.4)*CFrame.Angles(0,-.25,0),V(1.2,.05,1.7),rgb(237,221,180),M.SmoothPlastic,false)
    part(p,'InkPot',cf*CFrame.new(2.45,2.58,z-.4),V(.34,.35,.34),rgb(43,48,56),M.SmoothPlastic,false)
    rail(p,'WritingQuill',at(cf,2.4,2.75,z-.4),at(cf,1.95,3.2,z-.75),.10,warm,M.Wood,false)
   end
   bench(p,cf,0,3);bench(p,cf,0,-13)
  end
  reserve(site.x,site.z,span*.71+9)
  -- Endpoint lies on the exact center-facing edge of square foundation.
  local edge=span/2/math.max(math.abs(front.X),math.abs(front.Z))-5;return V(site.x+front.X*edge,y,site.z+front.Z*edge)
 end
 local function tower(p,pos,r)
  local x,z=pos.X,pos.Z;local outer=r+3;local wallR=r+.4
  -- A tall solid pedestal is not a usable tower. Prefer a nearby stable terrace,
  -- keeping the observatory in Lumathis and preserving every terrain voxel.
  local chosen=nil;local bestScore=math.huge;local sea=geo.getSeaLevel()
  local function consider(px,pz,dist)
   for _,q in ipairs(K.reservations)do if (px-q.x)^2+(pz-q.z)^2<(q.r+outer+5)^2 then return end end
   for _,route in ipairs(K.routes)do for _,q in ipairs(route)do if (px-q.X)^2+(pz-q.Z)^2<(outer+16)^2 then return end end end
   local low,high=math.huge,-math.huge
   for ix=-2,2 do for iz=-2,2 do local h=ground(px+ix*outer/2,pz+iz*outer/2);low=math.min(low,h);high=math.max(high,h)end end
   if low<sea+8 then return end
   local score=(high-low)*5+dist*.14
   if score<bestScore then bestScore=score;chosen=V(px,0,pz)end
  end
  consider(x,z,0)
  for radius=24,168,24 do for j=0,15 do local a=j*math.pi/8;consider(x+math.cos(a)*radius,z+math.sin(a)*radius,radius)end end
  if chosen then x,z=chosen.X,chosen.Z end
  local hi,lo=high(x,z,outer*2,outer*2);local base=hi+3.8
  -- The deck itself, not merely its decorative spire, clears the Veil (sea+840)
  -- and the celestial tree crowns (summit 400 + approximately 400).
  local top=sea+1350;local rise=top-base
  p:SetAttribute('TowerDeckElevation',top);p:SetAttribute('TowerRise',rise)
  root:SetAttribute('AmarithObservatoryDeckY',top);root:SetAttribute('AmarithObservatoryCenter',V(x,top,z))
  p:SetAttribute('TowerFoundationHeight',base-lo);p:SetAttribute('TowerSiteOffset',V(x-pos.X,0,z-pos.Z).Magnitude)
  -- A real open shaft built from individual wall segments, with a doorway facing high ground.
  local doorAngle=0;local best=math.huge;local count=32;local da=2*math.pi/count;local entryPlan
  for i=0,count-1 do
   local a=i*da;local dir=V(math.cos(a),0,math.sin(a))
   for _,len in ipairs({24,36,48,60})do
    local finish=V(x,base,z)+dir*(outer-2);local start=finish+dir*len
    start=V(start.X,ground(start.X,start.Z)+.20,start.Z)
    if start.Y>sea+3 then
     local pts=samplePath(start,finish,8);local err=0;local slope=0
     for _,q in ipairs(pts)do
      local d1=V(q.X-start.X,0,q.Z-start.Z).Magnitude;local d2=V(q.X-finish.X,0,q.Z-finish.Z).Magnitude
      err=math.max(err,q.Y-start.Y-.75*d1,q.Y-finish.Y-.75*d2)
     end
     for j=2,#pts do local u,v=pts[j-1],pts[j];slope=math.max(slope,math.abs(v.Y-u.Y)/math.max(.01,V(v.X-u.X,0,v.Z-u.Z).Magnitude))end
     local score=err*10000+slope*15+len*.10+math.abs(start.Y-base)*.10
     if score<best then best=score;doorAngle=a;entryPlan=pts end
    end
   end
  end
  if not entryPlan then
   -- Optional observatory presentation must not abort the whole Amarith build.
   -- Keep a stable elevated platform at the selected dry terrace and mark the
   -- tower as scenic-only when no traversable ground approach exists.
   p:SetAttribute('TowerEntranceStatus','ScenicOnlyNoDryApproach')
   local fallbackY=math.max(base,sea+16)
   p:SetAttribute('TowerDeckElevation',fallbackY+120)
   root:SetAttribute('AmarithObservatoryDeckY',fallbackY+120)
   block(p,'TowerScenicFoundation',V(x,fallbackY,z),V(outer*2,3,outer*2),warm,M.Limestone,true)
   reserve(x,z,outer+12)
   return fallbackY+120,V(x,0,z)
  end
  p:SetAttribute('TowerEntranceStatus','Walkable')
  block(p,'TowerGroundFoundation',V(x,(lo-2+base-.55)/2,z),V(outer*2,base-.55-(lo-2),outer*2),warm,M.Limestone,true)
  block(p,'TowerEntryFloor',V(x,base-.275,z),V(outer*2,.55,outer*2),stone,M.Marble,true)
  for i=0,count-1 do
   local a=doorAngle+i*da;local radial=V(math.cos(a),0,math.sin(a));local tangent=V(-math.sin(a),0,math.cos(a))
   local doorway=i<=1 or i==count-1;local bottom=base+(doorway and 8 or 0)
   local wallWidth=2*(wallR+1.15)*math.tan(da/2)+.18
   local courses=math.ceil((top-bottom)/100)
   for j=1,courses do
    local y0=bottom+(top-bottom)*(j-1)/courses;local y1=bottom+(top-bottom)*j/courses
    local center=V(x,(y0+y1)/2,z)+radial*wallR
    part(p,doorway and j==1 and 'TowerDoorLintel' or 'TowerWall',CFrame.fromMatrix(center,tangent,UP,-radial),V(wallWidth,y1-y0+.06,2.3),warm,M.Limestone,true)
   end
   -- Ivory/gold belt courses and tall fluted ribs, with bounded object count.
   for j=1,12 do
    local h=rise*j/13
    part(p,'TowerMasonryBand',CFrame.fromMatrix(V(x,base+h,z)+radial*(wallR+1.25),tangent,UP,-radial),V(wallWidth,.95,.55),j%3==0 and gold or stone,j%3==0 and M.Metal or M.Marble,false)
   end
   if i%4==2 then
    local center=V(x,base+rise/2,z)+radial*(wallR+1.45)
    part(p,'TowerFlutedRib',CFrame.fromMatrix(center,tangent,UP,-radial),V(1.7,rise,1.2),stone,M.Marble,false)
   end
  end
  local dir=V(math.cos(doorAngle),0,math.sin(doorAngle));local side=V(-dir.Z,0,dir.X)
  local doorway=V(x,base,z)+dir*wallR
  for _,s in ipairs({-1,1})do
   local jamb=doorway+side*s*4.35;block(p,'DoorJamb',jamb+V(0,4,0),V(1.25,8,1.25),stone,M.Marble,true)
   -- Open timber leaves, hinged outwards; the entrance is always traversable.
   local hinge=doorway+side*s*3.5;local endp=hinge+dir*3.5
   local mid=(hinge+endp)/2+V(0,3.1,0)
   part(p,'OpenTowerDoor',CFrame.fromMatrix(mid,dir,UP,side),V(3.5,6.2,.28),wood,M.WoodPlanks,true)
  end
  local outside=entryPlan[1];path(p,entryPlan,8,'entry')
  -- A continuous route from the exterior ground to the entry floor; no teleport.
  p:SetAttribute('EntryGroundY',outside.Y);p:SetAttribute('EntryFloorY',base)
  -- Spiral treads are attached to a central core through radial supports; no solid fill in shaft.
  local steps=math.ceil(rise/.65);local stairR=r*.68;local stepWidth=r*.59;local perTurn=32;local stepRise=rise/steps
  p:SetAttribute('SpiralSteps',steps);p:SetAttribute('SpiralStepRise',stepRise)
  cyl(p,'SpiralCore',V(x,base+rise/2,z),rise,4.8,stone,M.Marble,true)
  local endAngle=doorAngle+steps*2*math.pi/perTurn
  for j=1,steps do
   local a=doorAngle+(j-1)*2*math.pi/perTurn;local radial=V(math.cos(a),0,math.sin(a));local tangent=V(-math.sin(a),0,math.cos(a));local y=base+j*stepRise
   local center=V(x,y-.20,z)+radial*stairR
   part(p,'SpiralTread',CFrame.fromMatrix(center,radial,UP,tangent),V(stepWidth,.40,2*(stairR+stepWidth/2)*math.tan(math.pi/perTurn)+.30),stone,M.Marble,true)
   if j%4==1 then
    rail(p,'SpiralSupport',V(x,y-.48,z)+radial*2.3,V(x,y-.48,z)+radial*(stairR+stepWidth/2-.2),.55,warm,M.Limestone,false)
   end
   local edgeR=stairR-stepWidth/2+.15;local edge=V(x,y,z)+radial*edgeR
   if j%4==1 or j==steps then rail(p,'SpiralBaluster',edge,edge+V(0,3,0),.22,gold,M.Metal,true)end
   if j%2==1 and j<steps then
    local advance=math.min(2,steps-j);local aa=a+advance*2*math.pi/perTurn
    local nextEdge=V(x,y+advance*stepRise,z)+V(math.cos(aa),0,math.sin(aa))*edgeR
    rail(p,'SpiralHandrail',edge+V(0,3,0),nextEdge+V(0,3,0),.30,gold,M.Metal,true)
   end
   if j%64==1 then
    local q=block(p,'SpiralLantern',V(x,y+3.8,z)-radial*2.35,V(.7,1,.7),rgb(239,219,166),M.Glass,false)
    local light=Instance.new('PointLight');light.Color=rgb(245,225,182);light.Range=25;light.Brightness=.65;light.Shadows=false;light.Parent=q
   end
   if j%96==0 then task.wait() end
  end
  -- Top deck is a ring, leaving the whole stair shaft open. A landing connects the last tread.
  local lastAngle=endAngle-2*math.pi/perTurn
  for i=0,count-1 do
   local a=doorAngle+i*da;local radial=V(math.cos(a),0,math.sin(a));local tangent=V(-math.sin(a),0,math.cos(a))
   local deckInner=stairR+stepWidth/2-.25;local deckOuter=outer+5;local mid=(deckOuter+deckInner)/2
   part(p,'TowerTopGallery',CFrame.fromMatrix(V(x,top-.275,z)+radial*mid,radial,UP,tangent),V(deckOuter-deckInner+.25,.55,2*deckOuter*math.tan(da/2)+.25),stone,M.Marble,true)
   local diff=math.atan2(math.sin(a-lastAngle),math.cos(a-lastAngle));local aa=a+da
   local function guard(rr)
    local q=V(x,top,z)+radial*rr;rail(p,'GalleryGuardPost',q,q+V(0,3.2,0),.35,gold,M.Metal,true)
    local e=V(x,top+3.2,z)+V(math.cos(aa),0,math.sin(aa))*rr
    rail(p,'GalleryGuardRail',q+V(0,3.2,0),e,.40,gold,M.Metal,true)
   end
   guard(deckOuter-.5)
   if math.abs(diff)>.45 then guard(deckInner+.35) end
  end
  local radial=V(math.cos(lastAngle),0,math.sin(lastAngle));local tangent=V(-radial.Z,0,radial.X)
  part(p,'SpiralExitLanding',CFrame.fromMatrix(V(x,top-.275,z)+radial*(stairR+stepWidth/2),radial,UP,tangent),V(6,.55,6.5),stone,M.Marble,true)
  reserve(x,z,outer+33)
  return top,V(x,0,z)
 end
 function K.rotunda(p,pos,r,roofed,walkableTower)
  local y
  if walkableTower then y,pos=tower(p,pos,r) else y=platform(p,pos.X,pos.Z,2*r+6,2*r+6) end
  local cf=CFrame.new(pos.X,y,pos.Z)
  local h=13;local n=8
  for i=0,n-1 do
   local a=i*2*math.pi/n;local b=(i+1)*2*math.pi/n
   local aa=V(math.cos(a)*r,0,math.sin(a)*r);local bb=V(math.cos(b)*r,0,math.sin(b)*r)
   column(p,cf,aa.X,aa.Z,h,1.9)
   local mid=(aa+bb)/2;local x=(bb-aa).Unit;local z=x:Cross(UP)
   arch(p,cf*CFrame.fromMatrix(mid,x,UP,z),h-1,(bb-aa).Magnitude/2-.9,1.8,1.1)
   local roofY=h+r*.39;rail(p,'Cornice',at(cf,aa.X,roofY,aa.Z),at(cf,bb.X,roofY,bb.Z),1.2,gold,M.Metal,false)
  end
  if roofed then cyl(p,'RoofDrum',at(cf,0,h+r*.39+.1,0),1.1,2*r+3.2,stone,M.Marble,true);dome(p,cf,h+r*.39+.65,r+1.6,r*.58) end
  reserve(pos.X,pos.Z,(r+4)*1.5);return y
 end
 function K.pool(p,x,z,w,l)
  local y=platform(p,x,z,w+4,l+4)
  local q=block(p,'BasinWater',V(x,y+.24,z),V(w,.32,l),water,M.Glass,false);q.Transparency=.20;q.CastShadow=false
  for _,s in ipairs({-1,1})do
   block(p,'CarvedPoolRim',V(x+s*(w/2+.65),y+.6,z),V(1.3,1.2,l+2.6),stone,M.Marble,true)
   block(p,'CarvedPoolRim',V(x,y+.6,z+s*(l/2+.65)),V(w,1.2,1.3),stone,M.Marble,true)
  end
  reserve(x,z,math.sqrt(w*w+l*l)/2+6);return y+.4
 end
 function K.gardens(site)
  local p=group('TerracedWaterGardens')
  -- Existing botanical specimens remain in their original positions; gardens are south of them.
  local middlePool
  for i=-1,1 do local x=site.x+i*28;local z=site.z+98
   local y=K.pool(p,x,z,20,26);if i==0 then middlePool=y end;planter(p,V(x-9,y-.4,z-15.5),2.6);planter(p,V(x+9,y-.4,z+15.5),2.6)
   
  end
  local x,z=site.x,site.z+98;local y=ground(x,z)+1.4
  local pts={};for i=0,10 do local t=i/10;local zz=z-24+t*48;local yy=math.max(ground(x,zz)+2.1,y+5*math.sin(t*math.pi),middlePool+2.4-math.max(0,math.abs(zz-z)-15)*.30);pts[#pts+1]=V(x,yy,zz) end
  -- A bridge over a decorative basin: supporting piers and a walkable deck.
  local b=group('GardenBridge',p)
  local hall=K.hallFloors[site.name];local approach=samplePath(V(x,hall.y,z-98+hall.span/2-4),pts[1],6)
  for i=2,#pts do approach[#approach+1]=pts[i]end
  local endP=approach[#approach];local tail=V(x,ground(x,endP.Z+12)+.18,endP.Z+12)
  local exit=samplePath(endP,tail,6);exit[#exit]=tail
  for i=2,#exit do approach[#approach+1]=exit[i] end
  local route=path(b,approach,6,'gardenBridge')
  for i=2,#route do for _,s in ipairs({-1,1})do
   local a=route[i-1]+V(s*3,2.1,0);local q=route[i]+V(s*3,2.1,0)
   rail(b,'BridgeHandrail',a,q,.32,gold,M.Metal,false)
   if i%2==0 then rail(b,'BridgeBaluster',q-V(0,2.1,0),q,.3,stone,M.Marble,false)end
  end end
 end
 function K.harbor(site,center)
  local p=group('HarborAndGardenQuays');local x,z=site.x,site.z
  local y=platform(p,x,z,84,62)
  local cf=CFrame.new(x,y,z)
  -- Two open waterfront shelters, built on the same supported court.
  for _,s in ipairs({-1,1}) do
   local f=cf*CFrame.new(s*28,0,0);for _,xx in ipairs({-9,9})do for _,zz in ipairs({-9,9})do column(p,f,xx,zz,12,2.4)end end
   roofGable(p,f,21,22,12);bench(p,f,0,0)
  end
  local sea=geo.getSeaLevel();local waterX=nil
  for i=1,30 do local xx=x+42+i*6;if geo.heightAt(xx,z)<sea-3 then waterX=xx;break end end
  if waterX then
   local start=V(x+42,y,z);local finish=V(waterX+18,sea+3.2,z)
   local route=connect(p,start,finish,13,'dock');local endP=route[#route]
   -- Quay fingers extend along the actual inlet; no free-floating deck.
   for _,s in ipairs({-1,1})do
    local endZ=z+s*35;local a=endP;local b=V(endP.X,math.max(sea+3.2,ground(endP.X,endZ)+1.2),endZ)
    connect(p,a,b,10,'dock')
   end
  end
  reserve(x,z,150);return V(x,y,z-31)
 end
 function K.heart(model,site,top)
  local p=group('AelionCrownDetail',model);local cx,cz=site.x,site.z
  -- Arched crown between the existing eight pillars; keep heart crystal and its identity.
  for i=0,7 do
   local a=i*math.pi/4;local b=(i+1)*math.pi/4
   local aa=V(cx+math.cos(a)*88,top,cz+math.sin(a)*88);local bb=V(cx+math.cos(b)*88,top,cz+math.sin(b)*88)
   local x=(bb-aa).Unit;local cf=CFrame.fromMatrix((aa+bb)/2,x,UP,x:Cross(UP))
   arch(p,cf,14,(bb-aa).Magnitude/2-3.5,4,3)
  end
  for i=0,7 do local a=i*math.pi/4
   local pos=V(cx+math.cos(a)*49,top,cz+math.sin(a)*49);planter(p,pos,4)
  end
 end
 local function heartRoute(p,c,e,heartTop,width)
  local dir=V(e.X-c.x,0,e.Z-c.z).Unit
  local angle=math.atan2(dir.Z,dir.X);local gapIndex=math.floor(angle/(math.pi/4))%8;K.usedGaps[gapIndex]=true;local gap=(gapIndex+.5)*math.pi/4
  local safe=V(math.cos(gap),0,math.sin(gap))
  local center=V(c.x,heartTop+.18,c.z);local start=center+safe*52
  local mid=center+safe*120;mid=V(mid.X,ground(mid.X,mid.Z)+1.4,mid.Z)
  local pts=samplePath(start,mid,width);local second=samplePath(mid,e,width)
  for i=2,#second do pts[#pts+1]=second[i] end
  return path(p,pts,width)
 end
 function K.roadNetwork(sites,entrances,heartTop)
  local p=group('DreamlandPaths');local c=sites[1];K.heartSite=c;K.heartTop=heartTop
  for i=2,#sites do
   local e=entrances[i];local dir=V(e.X-c.x,0,e.Z-c.z).Unit
   -- Ramp starts on upper terrace, stays above all lower disks and extends to site.
   heartRoute(p,c,e,heartTop,9)
  end
 end
 function K.city(sites)
  local p=group('AelionGardenQuarter');local c=sites[1];local built=0
  for i=0,11 do
   local a=(i+.35)*math.pi/6;local x=c.x+math.cos(a)*420;local z=c.z+math.sin(a)*420
   local gapIndex=math.floor(math.atan2(math.sin(a),math.cos(a))/(math.pi/4))%8;local clear=not K.usedGaps[gapIndex]
   for _,route in ipairs(K.routes)do for _,q in ipairs(route)do if (x-q.X)^2+(z-q.Z)^2<42^2 then clear=false end end end
   for j=2,#sites do local q=sites[j];if (x-q.x)^2+(z-q.z)^2<(q.r+35)^2 then clear=false end end
   if clear and geo.slopeAt(x,z)<.24 and ground(x,z)>geo.getSeaLevel()+10 and built<2 then
    local q=group('GardenPavilion'..(built+1),p);local y=K.rotunda(q,V(x,0,z),18,true)
    local cf=CFrame.new(x,y,z);bench(q,cf,0,-4);planter(q,V(x+10,y,z+10),2.4)
    local d=V(x-c.x,0,z-c.z).Unit;heartRoute(q,c,V(x,y,z)-d*14,K.heartTop,6)
    built=built+1
   end
  end
  root:SetAttribute('AelionGardenPavilions',built)
 end
 function K.landscape(region,sites)
  local p=group('AmarithLandscapeDetails');local rng=Random.new(geo.getSeed()+39039);local count=0;local accepted={}
  local function clear(x,z,r)
   for _,q in ipairs(K.reservations)do if (x-q.x)^2+(z-q.z)^2<(q.r+r)^2 then return false end end
   for _,route in ipairs(K.routes)do for _,q in ipairs(route)do if (x-q.X)^2+(z-q.Z)^2<(r+11)^2 then return false end end end
   for _,q in ipairs(sites)do if (x-q.x)^2+(z-q.z)^2<(q.r+15)^2 then return false end end
   for _,q in ipairs(accepted)do if (x-q.X)^2+(z-q.Z)^2<18^2 then return false end end
   return true
  end
  for i=1,1000 do
   if count>=84 then break end
   local angle=rng:NextNumber(0,2*math.pi);local r=rng:NextNumber(region.radius*.38,region.radius*.95)
   local x,z=region.x+math.cos(angle)*r,region.z+math.sin(angle)*r;local h=ground(x,z)
   if h>geo.getSeaLevel()+3 and h<geo.getSeaLevel()+90 and geo.slopeAt(x,z)<.38 and clear(x,z,8) then
    local pos=V(x,h,z);accepted[#accepted+1]=pos;reserve(x,z,7);count=count+1
    -- Stone outcrops, not glowing rods; one low irregular slab surrounded by plants.
    if count%3==0 then
     local sx,sy,sz=rng:NextNumber(4,7),rng:NextNumber(1.8,3.8),rng:NextNumber(3,6)
     local q=Instance.new('WedgePart');q.Name='WeatheredOutcrop';q.Size=V(sx,sy,sz);q.CFrame=CFrame.new(pos+V(0,sy*.18,0))*CFrame.Angles(0,angle,0);q.Color=rgb(132,139,125);q.Material=M.Rock;q.Anchored=true;q.CanCollide=false;q.CanQuery=false;q.CanTouch=false;q.Parent=p
    end
    for j=1,3 do local a=angle+j*2.39996;local px,pz=x+math.cos(a)*3.4,z+math.sin(a)*3.4;local y=ground(px,pz)
     if y>geo.getSeaLevel()+2 then Nature.groundPlant(p,V(px,y-.08,pz),rng:NextNumber(1.6,2.8),a,(j%3)+1)end
    end
   end
  end
  root:SetAttribute('LandscapeDetailPatches',count)
 end
 function K.waterfall(region)
  local p=group('VetharunCascades');local sea=geo.getSeaLevel()
  -- Select a descending profile on the existing eastern mountain, within its reserved corridor.
  local best=nil;local score=-math.huge
  -- The current chart doubles horizontal geography. Search the actual
  -- eastern massif first, then the original lower scenic corridor if needed.
  for _,profile in ipairs({{start=-700,xs={690,760,830},ends={-420,-340,-260},step=5},{start=-325,xs={245,265,285,305,325,345},ends={-225,-185,-145,-105},step=3}}) do
   if best then break end
   for _,xoff in ipairs(profile.xs) do
   task.wait()
   for _,endZ in ipairs(profile.ends)do
    local pts={};local n=math.ceil((endZ-profile.start)/profile.step)
    for j=0,n do
     local t=j/n;local x=region.x+xoff+5*math.sin(t*math.pi);local z=region.z+profile.start+(endZ-profile.start)*t
     local h=-math.huge
     for _,dx in ipairs({-10,-5,0,5,10})do for _,dz in ipairs({-1.5,0,1.5})do h=math.max(h,ground(x+dx,z+dz))end end
     pts[#pts+1]=V(x,h+1.9,z)
    end
    local last=pts[#pts];local drop=pts[1].Y-last.Y
    local corridorClear=true
    if profile.start==-700 then
     for _,v in ipairs(pts) do
      for _,q in ipairs(K.reservations) do if (v.X-q.x)^2+(v.Z-q.z)^2<(q.r+18)^2 then corridorClear=false;break end end
      if not corridorClear then break end
      for _,route in ipairs(K.routes) do for _,q in ipairs(route) do if (v.X-q.X)^2+(v.Z-q.Z)^2<24^2 then corridorClear=false;break end end end
      if not corridorClear then break end
     end
     for _,q in ipairs(K.reservations) do if (last.X-q.x)^2+(last.Z+18-q.z)^2<(q.r+30)^2 then corridorClear=false;break end end
    end
    -- Reject routes ending in sea or cliff pools, and excessive artificial elevation.
    local poolHi,poolLo=high(last.X,last.Z+18,30,30)
    if corridorClear and poolLo>sea+3 and poolHi-poolLo<18 and drop>25 then
     local cost=0;local original={};for j,v in ipairs(pts)do original[j]=v.Y end
     local terminal=math.max(last.Y,poolHi+2.3);pts[#pts]=V(last.X,terminal,last.Z)
     for j=#pts-1,1,-1 do local a,b=pts[j],pts[j+1];pts[j]=V(a.X,math.max(a.Y,b.Y+.035),a.Z);cost=cost+pts[j].Y-original[j] end
     local rating=drop-cost/#pts*3
     if pts[1].Y-terminal<20 then rating=-math.huge end
     if rating>score then score=rating;best={points=pts,poolX=last.X,poolZ=last.Z+18} end
    end
   end
  end
  end
  if not best then root:SetAttribute('WaterfallStatus','No suitable terrain profile');return end
  local pts=best.points;local width=19
  local basinY=K.pool(p,best.poolX,best.poolZ,30,30)
  local last=pts[#pts];pts[#pts+1]=V(best.poolX,math.min(last.Y,basinY+.2),best.poolZ-13)
  -- Continuous 3-D strips with shared endpoints and a brighter narrow current ribbon.
  for i=2,#pts do
   local a,b=pts[i-1],pts[i];local q=strip(p,'WaterSheet',a,b,width,.55,water,M.Glass,false);q.Transparency=.22;q.CastShadow=false
   q:SetAttribute('FlowIndex',i-1);q:SetAttribute('FlowA',a);q:SetAttribute('FlowB',b)
   for _,offset in ipairs({-5.5,-.8,4.9})do
    local d=(b-a).Unit;local back=-d;local lateral=UP:Cross(back).Unit;local normal=back:Cross(lateral).Unit;local shift=lateral*offset+normal*.36
    local r=strip(p,'WhiteCurrent',a+shift,b+shift,1.7,.14,foam,M.SmoothPlastic,false);r.Transparency=.78;r.CastShadow=false
   end
   -- Rock abutments ground the edge visually, not scattered floating crystals.
   if i%5==0 and a.Y-b.Y>5 then
    local q=oval(p,'WhitewaterBreak',b+V(0,.3,0),V(width*.72,.24,2.3),foam,nil);q.Transparency=.46
   end
   if i%3==0 then for _,s in ipairs({-1,1})do
    local x,z=b.X+s*(11+1.4*math.sin(i*.8+s)),b.Z;local gy=ground(x,z);local height=math.min(12,math.max(2,b.Y-gy+1.5))
    local sx=6+2*math.sin(i*.71+s);local sz=5+1.6*math.cos(i*.62)
    part(p,'CascadeBankStone',CFrame.new(x,gy+height*.38,z)*CFrame.Angles(.15*math.sin(i),i*.57,.19*math.cos(i)),V(sx,height,sz),rgb(112+i%3*7,121+i%3*5,115+i%3*4),M.Rock,false)
   end end
  end
  local start=pts[1];cyl(p,'SpringLip',start-V(0,.9,0),1.3,23,warm,M.Limestone,false)
  local surface=cyl(p,'SpringWater',start-V(0,.1,0),.45,21,water,M.Glass,false);surface.Transparency=.15
  local landing=pts[#pts];for i=1,7 do
   local a=i*2.39996;local q=oval(p,'PlungeFoam',landing+V(math.cos(a)*3,.18,math.sin(a)*3),V(5,.22,3),foam,nil);q.Transparency=.35
  end
  local mistAnchor=block(p,'WaterMistAnchor',landing+V(0,.6,0),V(5,.3,2),foam,M.SmoothPlastic,false);mistAnchor.Transparency=1;mistAnchor.CastShadow=false
  local mist=Instance.new('ParticleEmitter');mist.Name='PlungeMist';mist.Texture='rbxasset://textures/particles/smoke_main.dds';mist.Rate=12;mist.Lifetime=NumberRange.new(.7,1.6);mist.Speed=NumberRange.new(1.2,3);mist.SpreadAngle=Vector2.new(35,35);mist.EmissionDirection=Enum.NormalId.Top;mist.LightEmission=.15
  mist.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,1.5),NumberSequenceKeypoint.new(1,5)});mist.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.55),NumberSequenceKeypoint.new(1,1)});mist.Parent=mistAnchor
  K.falls[#K.falls+1]=pts
  for _,v in ipairs(pts)do reserve(v.X,v.Z,18)end
  root:SetAttribute('WaterfallSectionCount',#pts-1);root:SetAttribute('WaterfallStatus','AnimatedScenicCascade');root:SetAttribute('WaterfallDrop',pts[1].Y-pts[#pts].Y)
 end
 return K
end
function Art039.Build(model,geo,heartTop)
 local sites=geo.getDreamLandmarks();local region=geo.getDreamRegion();local K=artKit(model,geo)
 local entrances={}
 entrances[2]=K.hall(sites[2],sites[1],46,50,27,'garden')
 entrances[3]=K.hall(sites[3],sites[1],62,76,36,'library')
 entrances[4]=K.harbor(sites[4],sites[1])
 entrances[5]=K.hall(sites[5],sites[1],48,60,30,'temple')
 K.roadNetwork(sites,entrances,heartTop)
 K.heart(model,sites[1],heartTop)
 K.city(sites)
 K.gardens(sites[2])
 local observ=K.group('LumathisObservatory');K.rotunda(observ,V(sites[3].x+82,0,sites[3].z+66),22,true,true)
 K.waterfall(region)
 K.landscape(region,sites)
 model:SetAttribute('AmarithArtVersion',43);model:SetAttribute('MaxArchitectureEndpointError',K.maxEndpointError or 0)
 return K
end

local function buildDreamCountry(model,natureRoot,heartTop)
 local sites=WorldGeo.getDreamLandmarks()
 local region=WorldGeo.getDreamRegion()
 local pearl=rgb(229,220,199);local wood=rgb(115,82,54)
 local art=Art039.Build(model,WorldGeo,heartTop)
 -- Living forests, not a neon field. Deterministic groves outside buildings and paths.
 local rng=Random.new(WorldGeo.getSeed()+6909)
 local groves=Instance.new("Folder"); groves.Name="SilverwoodGroves"; groves.Parent=natureRoot
 local accepted=0
 local treeSites={}
 local byGrove,byCover={},{}
 local function nearRoad(x,z)
  for i=2,#sites do
   local a,b=sites[1],sites[i]; local dx,dz=b.x-a.x,b.z-a.z
   local t=math.clamp(((x-a.x)*dx+(z-a.z)*dz)/(dx*dx+dz*dz),0,1)
   if (x-a.x-t*dx)^2+(z-a.z-t*dz)^2<21^2 then return true end
  end
  return false
 end
 local function reservedNature(x,z,buffer)
  if nearRoad(x,z) then return true end
  for _,q in ipairs(art.reservations) do if (x-q.x)^2+(z-q.z)^2<(q.r+buffer)^2 then return true end end
  for _,route in ipairs(art.routes) do for _,q in ipairs(route) do if (x-q.X)^2+(z-q.Z)^2<(12+buffer)^2 then return true end end end
  for index,site in ipairs(sites) do
   local radius=site.r+buffer
   if index==1 then radius=math.max(radius,175+buffer) end
   if index==4 then radius=math.max(radius,205+buffer) end
   if (x-site.x)^2+(z-site.z)^2<radius^2 then return true end
  end
  -- Keep the planned waterfall corridors and their pools unobstructed.
  if x>region.x+235-buffer and x<region.x+365+buffer and z>region.z-335-buffer and z<region.z-215+buffer then return true end
  return false
 end
 local function separated(x,z,min)
  for _,q in ipairs(treeSites) do if (q.x-x)^2+(q.z-z)^2<min^2 then return false end end
  return true
 end
 for i=1,4200 do
  if accepted>=(Nature.template and 330 or 210) then break end
  if i%120==0 then task.wait() end
  local a=rng:NextNumber(0,math.pi*2); local r=math.sqrt(rng:NextNumber())*region.radius*0.90
  local x,z=region.x+math.cos(a)*r,region.z+math.sin(a)*r
  -- A real forest around Thalorien, not uniformly scattered individual trees.
  if i%3==0 then local q=sites[2];local radius=rng:NextNumber(300,630);x=q.x+math.cos(a)*radius;z=q.z+math.sin(a)*radius end
  local h=Nature.ground(x,z,WorldGeo.heightAt(x,z),WorldGeo.getSeaLevel())
  local ht=rng:NextNumber(42,82); local dia=rng:NextNumber(2.8,5.4)
  if h and WorldGeo.amarithChartContains(x,z) and not reservedNature(x,z,24) and math.abs(math.sqrt((x-sites[2].x)^2+(z-sites[2].z)^2)-235)>55 and not WorldGeo.isWater(x,z) and h>WorldGeo.getSeaLevel()+7 and WorldGeo.slopeAt(x,z)<0.52 and separated(x,z,29) then
   local district,id=Nature.districtAt(sites,x,z)
   local roll=rng:NextNumber()
   local species=roll<.65 and district.canopy or roll<.93 and district.second or 1+accepted%4
   byGrove[id]=(byGrove[id] or 0)+1
   Nature.woodlandTree(groves,Vector3.new(x,h-.6,z),ht,dia,rng:NextNumber(0,math.pi*2),species,"Silverwood"..(accepted+1))
   accepted=accepted+1; treeSites[#treeSites+1]={x=x,z=z}
   if accepted%12==0 then task.wait() end
  end
 end
 model:SetAttribute("GroveTrees",accepted)
 -- Ground cover fills the open countryside with ferns and low flowering plants.
 local groundCover=Instance.new("Folder");groundCover.Name="AmarithLivingGroundcover";groundCover.Parent=natureRoot
 local coverRng=Random.new(WorldGeo.getSeed()+36036)
 local covered=0
 local spaced=Nature.patchSpacing()
 local flora=Random.new(WorldGeo.getSeed()+36037)
 -- Clustered patches (not a uniform carpet): three low botanical species.
 for i=1,4800 do
  if covered>=(Nature.template and 720 or 420) then break end
  if i%120==0 then task.wait() end
  local a=coverRng:NextNumber(0,math.pi*2);local r=math.sqrt(coverRng:NextNumber())*region.radius*.90
  local x,z=region.x+math.cos(a)*r,region.z+math.sin(a)*r
  if #treeSites>0 and i%3==0 then
   local q=treeSites[coverRng:NextInteger(1,#treeSites)]; local d=coverRng:NextNumber(7,15)
   x=q.x+math.cos(a)*d;z=q.z+math.sin(a)*d
  elseif i%4==0 then
   local aSite,bSite=sites[1],sites[coverRng:NextInteger(2,#sites)]
   local dx,dz=bSite.x-aSite.x,bSite.z-aSite.z;local len=math.sqrt(dx*dx+dz*dz)
   local t=coverRng:NextNumber(.12,.88);local offset=coverRng:NextNumber(23,37)*(i%8==0 and 1 or -1)
   x=aSite.x+dx*t-dz/len*offset;z=aSite.z+dz*t+dx/len*offset
  end
  local h=Nature.ground(x,z,WorldGeo.heightAt(x,z),WorldGeo.getSeaLevel())
  if h and WorldGeo.amarithChartContains(x,z) and not reservedNature(x,z,10) and separated(x,z,7) and not WorldGeo.isWater(x,z) and h>WorldGeo.getSeaLevel()+5 and WorldGeo.slopeAt(x,z)<.47 and spaced(x,z) then
   local district,id=Nature.districtAt(sites,x,z)
   local roll=flora:NextNumber()
   local kind=roll<district.flowers and 3 or roll<district.flowers+district.fern and 1 or 2
   Nature.groundPlant(groundCover,Vector3.new(x,h-.25,z),coverRng:NextNumber(2.3,5.5),a,kind,district)
   byCover[id]=(byCover[id] or 0)+1
   covered=covered+1
   if covered%24==0 then task.wait() end
  end
 end
 model:SetAttribute("GroundcoverPatches",covered)
 for i,site in ipairs(sites) do
  groves:SetAttribute("District"..i,byGrove[i] or 0)
  groundCover:SetAttribute("District"..i,byCover[i] or 0)
 end

 -- Thalorien: several castle-sized, branching, violet/turquoise trees.
 local ancient=Instance.new("Folder");ancient.Name="ThalorienAncientGrove";ancient.Parent=natureRoot
 local ancientCount=0;local ancientSites={}
 for i=1,36 do
  if ancientCount>=9 then break end
  local a=i*2.399963;local r=205+(i%4)*19;local x,z=sites[2].x+math.cos(a)*r,sites[2].z+math.sin(a)*r
  local clear=true
  for _,q in ipairs(ancientSites) do if (x-q.x)^2+(z-q.z)^2<80^2 then clear=false;break end end
  local y=Nature.ground(x,z,WorldGeo.heightAt(x,z),WorldGeo.getSeaLevel())
  if clear and y and not reservedNature(x,z,23) and separated(x,z,40) and not WorldGeo.isWater(x,z) and y>WorldGeo.getSeaLevel()+8 and WorldGeo.slopeAt(x,z)<.75 then
   ancientCount=ancientCount+1;ancientSites[#ancientSites+1]={x=x,z=z}
   local h=90+(i%4)*20;local b=Vector3.new(x,y,z);local top=b+Vector3.new(0,h,0)
   local trunk=beam(b,top,15,Enum.Material.Wood,Color3.fromRGB(120,107,145),ancient,"EternalTrunk");trunk.CanCollide=true;trunk.CanQuery=true
   for j=1,7 do
    local ang=j*2.399963;local tip=top+Vector3.new(math.cos(ang)*32,(j%3)*8,math.sin(ang)*32)
    beam(b+Vector3.new(0,h*.58,0),tip,5,Enum.Material.Wood,Color3.fromRGB(138,116,160),ancient,"EternalBough")
    canopyCluster(ancient,tip,55,Nature.Forest[4],ang,"EternalLeafBlade",5)
    local sub=tip+Vector3.new(math.cos(ang+.7)*11,6,math.sin(ang+.7)*11)
    beam(tip,sub,2.4,Enum.Material.Wood,Color3.fromRGB(138,116,160),ancient,"EternalTwig")
    canopyCluster(ancient,sub,40,Nature.Forest[3],ang+.7,"EternalLeafBlade",5)
    mkPart(Enum.PartType.Ball,Vector3.new(4,6,4),CFrame.new(tip+Vector3.new(0,-9,0)),Enum.Material.Neon,Color3.fromRGB(171,235,231),ancient,"SacredFruitScenery")
   end
  end
 end
 model:SetAttribute("AncientGroveTrees",ancientCount)
 -- First visual botanical specimens, deliberately NOT inventory resources or
 -- unlocked abilities. Gameplay ecology requires the existing resource authority.
 local botany=Instance.new("Folder");botany.Name="AmarithBotanicalSpecimens";botany.Parent=model
 local function specimen(name,x,z,kind,count)
  local group=Instance.new("Folder");group.Name=name;group.Parent=botany;group:SetAttribute("SceneryOnly",true)
  for i=1,count do
   local a=i*2.399963;local r=2+math.sqrt(i)*2.4;local px,pz=x+math.cos(a)*r,z+math.sin(a)*r;local y=Nature.ground(px,pz,WorldGeo.heightAt(px,pz),WorldGeo.getSeaLevel())
   if y and y>WorldGeo.getSeaLevel()+3 then
    local stem=Vector3.new(px,y,pz)
    if kind=="fruit" then
     beam(stem,stem+Vector3.new(0,8,0),1.2,Enum.Material.Wood,wood,group,"AmrathStem")
     Nature.spray(group,Vector3.new(px,y+7,pz),7,Nature.Forest[2],a,"AmrathLeaf",4,3,true,wood)
     for j=1,3 do local b=j*2.094;mkPart(Enum.PartType.Ball,Vector3.new(2.4,2.6,2.4),CFrame.new(px+math.cos(b)*2.7,y+5.5,pz+math.sin(b)*2.7),Enum.Material.SmoothPlastic,Color3.fromRGB(228,102,127),group,"AmrathFruit") end
    elseif kind=="honey" then
     beam(stem,stem+Vector3.new(0,7,0),1,Enum.Material.Wood,wood,group,"MelitharBranch")
     mkPart(Enum.PartType.Ball,Vector3.new(4,5.5,4),CFrame.new(px,y+5,pz),Enum.Material.SmoothPlastic,Color3.fromRGB(238,180,63),group,"MelitharHive")
    else
     local ht=kind=="grain" and 4 or 2.8
     beam(stem,stem+Vector3.new(0,ht,0),.35,Enum.Material.Grass,Color3.fromRGB(118,181,156),group,"LivingStem")
     local color=kind=="grain" and Color3.fromRGB(246,204,106) or kind=="eternity" and Color3.fromRGB(219,180,255) or Color3.fromRGB(122,229,224)
     for j=1,5 do local b=j*1.2566;mkPart(Enum.PartType.Ball,Vector3.new(.85,.5,1.4),CFrame.new(px+math.cos(b)*.8,y+ht,pz+math.sin(b)*.8),kind=="eternity" and Enum.Material.Neon or Enum.Material.SmoothPlastic,color,group,"PetalOrGrain") end
    end
   end
  end
 end
 local garden=sites[2]
 specimen("Amrath",garden.x-62,garden.z-42,"fruit",3)
 specimen("Neyathra",garden.x+62,garden.z-34,"herb",7)
 specimen("Suraveth",garden.x+57,garden.z+36,"grain",10)
 specimen("Melithar",garden.x-64,garden.z+34,"honey",3)
 specimen("Ananthia",sites[5].x+65,sites[5].z-35,"eternity",1)
 local spring=Instance.new("Folder");spring.Name="Aethera";spring.Parent=botany;spring:SetAttribute("SceneryOnly",true)
 local sx,sz=garden.x-58,garden.z+5;local sy=Nature.ground(sx,sz,WorldGeo.heightAt(sx,sz),WorldGeo.getSeaLevel())
 if not sy then spring:SetAttribute("PlacementStatus","No exposed ground");return end
 makeVerticalCylinder(Vector3.new(sx,sy+.2,sz),.6,17,Enum.Material.Marble,pearl,spring,"SpringBasin",true)
 local water=makeVerticalCylinder(Vector3.new(sx,sy+.6,sz),.25,14,Enum.Material.Glass,Color3.fromRGB(119,210,231),spring,"AetheraSpringSurface",false);water.Transparency=.2
 -- HK344/HK354 presentation evidence: retain the established turquoise,
 -- periwinkle and violet foliage/petal palette in fresh profile-371 worlds.
 local function colorKey(color)
  return string.format("%d:%d:%d",math.floor(color.R*255+.5),math.floor(color.G*255+.5),math.floor(color.B*255+.5))
 end
 local petalPalette={}
 for _,district in ipairs(Nature.districts) do for _,color in ipairs(district.petals) do petalPalette[colorKey(color)]=true end end
 local emittedPetals,petalParts={},0
 for _,part in ipairs(groundCover:GetDescendants()) do
  if part:IsA("BasePart") and part.Name=="BlossomPetal" then
   emittedPetals[colorKey(part.Color)]=true;petalParts=petalParts+1
  end
 end
 local tintedMeshes,tintedWedges,tintedColors=0,0,{}
 for _,part in ipairs(natureRoot:GetDescendants()) do
  if part:IsA("MeshPart") and (part.Name=="WoodlandLeafMesh" or part.Name=="EternalLeafBladeMesh" or part.Name=="AmrathLeafMesh") then
   tintedMeshes=tintedMeshes+1;tintedColors[colorKey(part.Color)]=true
  elseif part:IsA("WedgePart") and (part.Name=="WoodlandLeaf" or part.Name=="EternalLeafBlade" or part.Name=="AmrathLeaf") then
   tintedWedges=tintedWedges+1;tintedColors[colorKey(part.Color)]=true
  end
 end
 local function countColors(set) local total=0;for _ in pairs(set) do total=total+1 end;return total end
 model:SetAttribute("AmarithFoliageTintFamilies",#Nature.Forest)
 model:SetAttribute("AmarithBlossomPaletteCount",countColors(petalPalette))
 model:SetAttribute("AmarithEmittedPetalColors",countColors(emittedPetals))
 model:SetAttribute("AmarithEmittedPetalParts",petalParts)
 model:SetAttribute("AmarithTintedFoliageMeshes",tintedMeshes)
 model:SetAttribute("AmarithTintedFoliageWedges",tintedWedges)
 model:SetAttribute("AmarithTintedFoliageColors",countColors(tintedColors))


end

local function buildDreamSanctuary()
	local old = Workspace:FindFirstChild("HeelKawnDreamland")
	if old then old:Destroy() end
 local oldNature=Workspace:FindFirstChild("HeelKawnAmarithNature")
 if oldNature then oldNature:Destroy() end
 local natureRoot=Instance.new("Model"); natureRoot.Name="HeelKawnAmarithNature"
 natureRoot:SetAttribute("SceneryOnly",true); natureRoot.ModelStreamingMode=Enum.ModelStreamingMode.Default
 local region = WorldGeo.getDreamRegion()
	local cx, cz = region.x, region.z
	local ground = WorldGeo.heightAt(cx, cz)
	local baseY = ground + 3
 local lowest=ground
 for dx=-108,108,4 do for dz=-108,108,4 do
  local r=math.sqrt(dx*dx+dz*dz)
  if r<=108 then
   local expected=WorldGeo.heightAt(cx+dx,cz+dz)
   local h=Nature.ground(cx+dx,cz+dz,expected,WorldGeo.getSeaLevel()) or expected
   lowest=math.min(lowest,h)
   local floorOffset=r<=64 and 16 or r<=86 and 11 or 6
   baseY=math.max(baseY,h+1.8-floorOffset)
  end
 end end
	local model = Instance.new("Model")
	model.Name = "HeelKawnDreamland"
    model.ModelStreamingMode=Enum.ModelStreamingMode.Persistent
 model:SetAttribute("RealmName","Amarith — The Land Beyond the Veil")
 model:SetAttribute("RealmCanonicalName","Amarith")
 model:SetAttribute("RealmAliases","Dreamland,Dream Land,Amarith")
	local pearl = Color3.fromRGB(231, 226, 211)
	local gold = Color3.fromRGB(214, 174, 91)
	local azure = Color3.fromRGB(147, 220, 235)

	local function disk(diameter, thickness, centerY, material, color, name)
		return solidPart(Enum.PartType.Cylinder, Vector3.new(thickness, diameter, diameter),
			CFrame.new(cx, centerY, cz) * CFrame.Angles(0, 0, math.rad(90)),
			material, color, model, name)
	end

	-- Three raised pearl-stone terraces give the isle a ceremonial heart.
	local foundationBottom=math.min(lowest-3,baseY-2)
 disk(210, baseY+6-foundationBottom, (baseY+6+foundationBottom)/2, Enum.Material.Limestone, pearl, "DreamTerraceLower")
	disk(168, 5, baseY + 8.5, Enum.Material.Marble, pearl, "DreamTerraceMiddle")
	disk(124, 5, baseY + 13.5, Enum.Material.Marble, Color3.fromRGB(238, 234, 220), "DreamTerraceUpper")
	local terraceTop = baseY + 16

	-- Eight ivory columns and gold lintels form an open crown over the court.
	local pillarPositions = {}
	for i = 1, 8 do
		local angle = (i - 1) * math.pi / 4
		local x = cx + math.cos(angle) * 88
		local z = cz + math.sin(angle) * 88
		local footing = WorldGeo.heightAt(x, z)
		local height = math.max(26, terraceTop + 50 - footing)
		local center = Vector3.new(x, footing + height / 2, z)
		makeVerticalCylinder(center, height, 7, Enum.Material.Marble, pearl, model, "DreamCrownColumn", true)
		pillarPositions[i] = Vector3.new(x, terraceTop + 50, z)
	end
	for i = 1, #pillarPositions do
		local a = pillarPositions[i]
		local b = pillarPositions[i % #pillarPositions + 1]
		local lintel = beam(a, b, 3.5, Enum.Material.Metal, gold, model, "GoldCrownLintel")
		if lintel then lintel.Transparency = 0.08 end
	end

	-- A luminous central pillar, a suspended crystal, and its calm halo.
	disk(30, 4, terraceTop + 2, Enum.Material.Metal, gold, "DreamHeartPlinth")
	local obelisk = solidPart(Enum.PartType.Block, Vector3.new(10, 58, 10),
		CFrame.new(cx, terraceTop + 32, cz), Enum.Material.Marble, pearl, model, "DreamHeartObelisk")
	obelisk.CanTouch = false
	local crystalPosition = Vector3.new(cx, terraceTop + 72, cz)
	local halo = mkPart(Enum.PartType.Ball, Vector3.new(35, 35, 35), CFrame.new(crystalPosition),
		Enum.Material.Neon, Color3.fromRGB(193, 238, 237), model, "DreamHeartHalo")
	halo.Transparency = 0.68
	local crystal = mkPart(Enum.PartType.Ball, Vector3.new(18, 24, 18), CFrame.new(crystalPosition),
		Enum.Material.Neon, azure, model, "DreamHeartCrystal")
	local heartLight = Instance.new("PointLight")
	heartLight.Color = azure
	heartLight.Range = 60
	heartLight.Brightness = 2.5
	heartLight.Shadows = false
	heartLight.Parent = crystal
	local motes = Instance.new("ParticleEmitter")
	motes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	motes.LightEmission = 0.8
	motes.Lifetime = NumberRange.new(2, 4)
	motes.Speed = NumberRange.new(0.5, 2)
	motes.SpreadAngle = Vector2.new(180, 180)
	motes.Rate = 12
	motes.Size = NumberSequence.new(1.2)
	motes.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	motes.Parent = crystal

 buildDreamCountry(model,natureRoot,terraceTop)
	model.Parent = Workspace
 natureRoot.Parent=Workspace
end

-- ============================================================
-- PUBLIC API
-- ============================================================

local maritimeConnection=nil
local function buildMaritime(parent)
 local hazards=Instance.new("Folder");hazards.Name="MaritimeStormBelts";hazards.Parent=parent
 local rng=Random.new(WorldGeo.getSeed()+35035);local sea=WorldGeo.getSeaLevel()
 local centers=WorldGeo.getCelestialMountains(); local dream=WorldGeo.getDreamRegion(); centers[#centers+1]={x=dream.x,z=dream.z,radius=dream.radius*1.35}
 local sites={};local originalRocks={}
 for _,c in ipairs(centers) do
  local n=c.tree and 46 or 82
  for i=1,n do
   local a=i*math.pi*2/n+rng:NextNumber(-.045,.045); local r=c.tree and rng:NextNumber(1340,1900) or rng:NextNumber(dream.radius*1.02,dream.radius*1.40)
   sites[#sites+1]={x=c.x+math.cos(a)*r,z=c.z+math.sin(a)*r}
  end
 end
 local half=WorldGeo.getMainlandHalf and WorldGeo.getMainlandHalf() or WorldGeo.getWorldSize()
 for _,m in ipairs(WorldGeo.getCelestialMountains()) do
  local sign=m.x>0 and 1 or -1
  for x=half+160,math.abs(m.x)-1320,160 do
   for z=-540,540,180 do
    sites[#sites+1]={x=sign*(x+rng:NextNumber(-45,45)),z=z+rng:NextNumber(-45,45)}
   end
  end
 end
 for z=-half-160,dream.z+dream.radius*1.15,-160 do
  for x=-810,810,180 do
   sites[#sites+1]={x=x+rng:NextNumber(-45,45),z=z+rng:NextNumber(-45,45)}
  end
 end
 for i,site in ipairs(sites) do
   local x,z=site.x,site.z
   local severity=WorldGeo.maritimeHazard(x,z)
   if severity>.25 then
    for k=1,3 do
     local dx,dz=rng:NextNumber(-13,13),rng:NextNumber(-13,13)
     if WorldGeo.maritimeHazard(x+dx,z+dz)>.2 and WorldGeo.maritimeHazard(x+dx-24,z+dz)>.15 and WorldGeo.maritimeHazard(x+dx+24,z+dz)>.15 and WorldGeo.maritimeHazard(x+dx,z+dz-24)>.15 and WorldGeo.maritimeHazard(x+dx,z+dz+24)>.15 then
      local h=rng:NextNumber(14,42); local bottom=WorldGeo.heightAt(x+dx,z+dz)-2
      local p=Instance.new("WedgePart");p.Name="JaggedReef";p.Size=Vector3.new(rng:NextNumber(8,19),sea+h-bottom,rng:NextNumber(8,21));p.CFrame=CFrame.new(x+dx,(bottom+sea+h)/2,z+dz)*CFrame.Angles(0,rng:NextNumber(0,6.28),0)
      p.Anchored=true;p.Material=Enum.Material.Basalt;p.Color=Color3.fromRGB(53,65,77);p.CanCollide=true;p.CanQuery=true;p.Parent=hazards;p:SetAttribute("MaritimeRock",true);originalRocks[#originalRocks+1]={x=x+dx,z=z+dz}
     end
    end
    -- Local wind-driven spray. No flash, no global lighting changes.
    if i%2==0 then
     local p=mkPart(Enum.PartType.Block,Vector3.new(30,1,18),CFrame.new(x,sea+.6,z),Enum.Material.SmoothPlastic,Color3.fromRGB(200,224,233),hazards,"StormWhitecap");p.Transparency=.72
     local e=Instance.new("ParticleEmitter");e.Name="StormSpray";e.Texture="rbxasset://textures/particles/smoke_main.dds";e.Color=ColorSequence.new(Color3.fromRGB(196,220,232));e.Rate=3;e.Lifetime=NumberRange.new(1,3);e.Speed=NumberRange.new(8,20);e.SpreadAngle=Vector2.new(65,65);e.Size=NumberSequence.new(9);e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.5),NumberSequenceKeypoint.new(1,1)});e.Parent=p
     if i%6==0 then
      local cloud=mkPart(Enum.PartType.Block,Vector3.new(1,1,1),CFrame.new(x,sea+58,z),Enum.Material.SmoothPlastic,Color3.fromRGB(100,123,144),hazards,"StormCloudAnchor");cloud.Transparency=1
      local mist=Instance.new("ParticleEmitter");mist.Name="StormCloud";mist.Texture="rbxasset://textures/particles/smoke_main.dds";mist.Color=ColorSequence.new(Color3.fromRGB(111,133,155));mist.Rate=.7;mist.Lifetime=NumberRange.new(9,14);mist.Speed=NumberRange.new(2,5);mist.SpreadAngle=Vector2.new(80,80);mist.Size=NumberSequence.new(85);mist.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.3,.35),NumberSequenceKeypoint.new(1,1)});mist.Parent=cloud
     end
    end
   end
 end
 -- Add a separately seeded reef generation pass. Original rocks and mist keep their positions.
 local extra=Random.new(WorldGeo.getSeed()+41041);local added=0
 for i,site in ipairs(originalRocks)do
  if i%64==0 then task.wait() end
  for attempt=1,36 do
   local a=extra:NextNumber(0,math.pi*2);local dist=extra:NextNumber(22,65)
   local x,z=site.x+math.cos(a)*dist,site.z+math.sin(a)*dist
   local roll=extra:NextNumber();local w=roll<.50 and extra:NextNumber(5,11) or extra:NextNumber(14,30)
   local d=w*extra:NextNumber(.75,1.25);local r=math.sqrt(w*w+d*d)/2+5
   local clear=true
   for k=0,7 do local aa=k*math.pi/4;if WorldGeo.maritimeHazard(x+math.cos(aa)*r,z+math.sin(aa)*r)<=.15 then clear=false;break end end
   if clear and WorldGeo.maritimeHazard(x,z)>.25 then
    local h=roll<.50 and extra:NextNumber(3,15) or extra:NextNumber(24,65);local bottom=WorldGeo.heightAt(x,z)-3
    local p=Instance.new('WedgePart');p.Name='JaggedReef';p.Size=V(w,sea+h-bottom,d)
    p.CFrame=CFrame.new(x,(bottom+sea+h)/2,z)*CFrame.Angles(0,extra:NextNumber(0,math.pi*2),0)
    p.Anchored=true;p.Material=Enum.Material.Basalt;p.Color=rgb(43+extra:NextInteger(0,20),54+extra:NextInteger(0,18),65+extra:NextInteger(0,18));p.CanCollide=true;p.CanQuery=true;p.Parent=hazards;p:SetAttribute('MaritimeRock',true)
    added=added+1;break
   end
  end
 end
 hazards:SetAttribute('OriginalReefCount',#originalRocks);hazards:SetAttribute('AddedReefCount',added)
 -- HK325: wider sacred sea routes and coastal reef belts, not just map edges.
 -- New geography profile only: never insert obstacles into an established save.
 if workspace:GetAttribute("HKRangeProfile")==325 then
  local range=require(script.Parent.GreatRange)
  local spread=range.reefSites(half,WorldGeo.getCelestialMountains(),dream)
  local count=0
  for i,site in ipairs(spread) do
   local x,z=site.x,site.z
   local clear=not WorldGeo.amarithLane(x,z) and not (math.abs(x+4300)<260 and math.abs(z+920)<260)
   for k=0,7 do
    local a=k*math.pi/4;local xx,zz=x+math.cos(a)*42,z+math.sin(a)*42
    if not WorldGeo.isWater(xx,zz) or WorldGeo.amarithLane(xx,zz) then clear=false;break end
   end
   if clear and WorldGeo.isWater(x,z) and count<440 then
    local bottom=WorldGeo.heightAt(x,z)-3
    local h=14+(i*17)%36;local w=18+(i*11)%19
    local p=Instance.new("WedgePart");p.Name="SacredSeaReef";p.Size=V(w,sea+h-bottom,w*1.25)
    p.CFrame=CFrame.new(x,(bottom+sea+h)/2,z)*CFrame.Angles(0,i*2.4,0)
    p.Anchored=true;p.Material=Enum.Material.Basalt;p.Color=rgb(58+i%4*5,69+i%4*4,77+i%4*4)
    p.CanCollide=true;p.CanQuery=true;p.Parent=hazards;p:SetAttribute("MaritimeRock",true)
    count+=1
   end
   if i%32==0 then task.wait() end
  end
  hazards:SetAttribute("SacredSeaReefCount",count)
 end
 -- Fog is independent of danger severity: the secret route must look like every other sea lane.
 local mistRoot=Instance.new("Folder");mistRoot.Name="VoyageSeaMist";mistRoot.Parent=hazards
 for i,site in ipairs(sites) do
  local x,z=site.x,site.z
  if i%2==0 and WorldGeo.isWater(x,z) and WorldGeo.isWater(x+35,z) and WorldGeo.isWater(x-35,z) and WorldGeo.isWater(x,z+35) and WorldGeo.isWater(x,z-35) then
   local p=mkPart(Enum.PartType.Block,Vector3.new(1,1,1),CFrame.new(x,sea+22,z),Enum.Material.SmoothPlastic,Color3.fromRGB(188,207,217),mistRoot,"SeaMistAnchor");p.Transparency=1;p.CastShadow=false
   local e=Instance.new("ParticleEmitter");e.Name="VoyageMist";e.Texture="rbxasset://textures/particles/smoke_main.dds";e.Color=ColorSequence.new(Color3.fromRGB(201,218,229));e.LightInfluence=.25;e.LightEmission=.08;e.Rate=.45;e.Lifetime=NumberRange.new(12,20);e.Speed=NumberRange.new(.7,3);e.SpreadAngle=Vector2.new(85,85);e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,70),NumberSequenceKeypoint.new(.5,135),NumberSequenceKeypoint.new(1,170)});e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.25,.62),NumberSequenceKeypoint.new(.75,.65),NumberSequenceKeypoint.new(1,1)});e.Parent=p
  end
 end
 return hazards
end
-- Only explicitly registered server-side vessel models are affected. No generic
-- ownership, inventory, death or construction state is altered by this module.
function Celestial.maritimeDamage(health,speed,severity)
 return math.max(0,health-math.max(0,speed-5)*1.5*math.clamp(severity,0,1))
end
function Celestial.startMaritime(hazards)
 if maritimeConnection then maritimeConnection:Disconnect();maritimeConnection=nil end
 local run=game:GetService("RunService");if not run:IsRunning() then return end
 local collection=game:GetService("CollectionService")
 local params=OverlapParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={hazards};params.MaxParts=12
 local states=setmetatable({},{__mode="k"});local elapsed=0
 maritimeConnection=run.Heartbeat:Connect(function(dt)
  elapsed=elapsed+dt;if elapsed<.25 then return end;local step=math.min(elapsed,.5);elapsed=0
  for _,vessel in ipairs(collection:GetTagged("HeelKawnVessel")) do
   if vessel:IsA("Model") and vessel:IsDescendantOf(Workspace) and vessel.PrimaryPart then
    local root=vessel.PrimaryPart;local pos=root.Position
    if not root.Anchored then
     local state=states[vessel]
     if not state or state.root~=root then state={root=root,lastHit=-10,lastSpeed=0};states[vessel]=state;pcall(function() root:SetNetworkOwner(nil) end) end
     local hp=vessel:GetAttribute("HullIntegrity");if type(hp)~="number" or hp~=hp then hp=100;vessel:SetAttribute("HullIntegrity",hp) end
     if hp<=0 then
      vessel:SetAttribute("Sinking",true)
      local att=root:FindFirstChild("AmarithSinkAttachment")
      if not att then att=Instance.new("Attachment");att.Name="AmarithSinkAttachment";att.Parent=root end
      local force=root:FindFirstChild("AmarithSinkForce")
      if not force then force=Instance.new("VectorForce");force.Name="AmarithSinkForce";force.Attachment0=att;force.RelativeTo=Enum.ActuatorRelativeTo.World;force.ApplyAtCenterOfMass=true;force.Parent=root end
      force.Force=Vector3.new(0,-root.AssemblyMass*Workspace.Gravity*4,0)
     elseif math.abs(pos.Y-WorldGeo.getSeaLevel())<35 then
      local severity,ox,oz=WorldGeo.maritimeHazard(pos.X,pos.Z)
      if severity>0 then
       local time=Workspace:GetServerTimeNow();local pulse=math.sin(time*.8+pos.X*.009+pos.Z*.005)
       local flow=Vector3.new(-oz*18+ox*pulse*24,0,ox*18+oz*pulse*24)*severity
       local vel=root.AssemblyLinearVelocity; local horizontal=Vector3.new(vel.X,0,vel.Z)
       root:ApplyImpulse((flow-horizontal)*root.AssemblyMass*math.min(.38,step*.7))
       local now=os.clock();local hit=false
       for _,p in ipairs(Workspace:GetPartBoundsInBox(root.CFrame,root.Size+Vector3.new(4,4,4),params)) do if p:GetAttribute("MaritimeRock") then hit=true;break end end
       if hit and now-state.lastHit>.8 then
        local speed=math.max(horizontal.Magnitude,state.lastSpeed)
        local new=Celestial.maritimeDamage(hp,speed,severity)
        vessel:SetAttribute("HullIntegrity",new);state.lastHit=now
       end
       state.lastSpeed=horizontal.Magnitude
      else state.lastSpeed=0 end
     end
    end
   end
  end
 end)
end

--- Build the two great trees on the celestial summits and remove the
--- ordinary sun and moon from the sky. Idempotent: rebuilds cleanly.
function Celestial.init()
	local old = Workspace:FindFirstChild("HeelKawnCelestial")
	if old then old:Destroy() end

	local folder = Instance.new("Folder")
	folder.Name = "HeelKawnCelestial"

 if Nature.template and Nature.template.Name=="AmarithSessionLeafSpray" then Nature.template:Destroy() end
 Nature.template=nil
 local mode=Nature.prepareMesh()
 -- HK354: the AssetService bake is Studio/Edit-context only (server AddVertex returns id 0 and the
 -- produced content is session-local). When no baked/imported spray exists, use the project's
 -- existing uploaded Greatwood leaf canopy as the spray template so every Nature.spray emits ONE
 -- tinted mesh instead of 17 flat wedges. Zero uploads; species palette and twig attachment preserved.
 if not Nature.template then
  local natureAssets=game:GetService("ServerStorage").HeelKawn:FindFirstChild("NatureAssets")
  local greatwood=natureAssets and natureAssets:FindFirstChild("GreatwoodTreeTemplate")
  local leaves=greatwood and greatwood:FindFirstChild("leaves")
  local geom=leaves and leaves:FindFirstChild("leaves_geom")
  if geom and geom:IsA("MeshPart") then Nature.template=geom; mode="GreatwoodLeafMesh" end
 end
 folder:SetAttribute("FoliageMode",mode)
 trees = {}
 for _, m in ipairs(WorldGeo.getCelestialMountains()) do
		trees[m.tree] = buildTree(m.tree, m.x, m.z, m.peakY, folder)
		buildIslandAccess(m, folder)
  if task and coroutine.isyieldable and coroutine.isyieldable() then task.wait() end
	end
	folder.Parent = Workspace
 local phase=(Workspace:GetAttribute("HeelKawnVisualClock") or Lighting.ClockTime)/24
 Celestial.update(phase)
 local m=WorldGeo.getCelestialMountains()
 Workspace:SetAttribute("HeelKawnSeaMainlandHalf",WorldGeo.getWorldSize())
 Workspace:SetAttribute("HeelKawnSeaIslandRadius",m[1].radius)
 for _,island in ipairs(m) do
  local key=island.tree=="sun" and "HeelKawnSeaSun" or "HeelKawnSeaMoon"
  Workspace:SetAttribute(key,Vector3.new(island.x,WorldGeo.getSeaLevel(),island.z))
 end
 buildDreamSanctuary()
 -- Forested settlement shelves around both sacred peaks.
 local green=Instance.new("Folder");green.Name="CelestialTerraceGroves";green.Parent=folder
 local rng=Random.new(WorldGeo.getSeed()+350)
 for _,m in ipairs(WorldGeo.getCelestialMountains()) do
  for i=1,32 do
   local a=i*2.399963;local r=rng:NextNumber(690,940);local x,z=m.x+math.cos(a)*r,m.z+math.sin(a)*r;local h=WorldGeo.heightAt(x,z)
   local path=folder:FindFirstChild(m.tree=="sun" and "SunSummitPath" or "MoonSummitPath")
   local clear=true
   if path then for _,p in ipairs(path:GetChildren()) do
    if p:IsA("BasePart") and (p.Position.X-x)^2+(p.Position.Z-z)^2<25^2 then clear=false;break end
   end end
   h=Nature.ground(x,z,h,WorldGeo.getSeaLevel())
   if h and clear and math.abs(z-m.z)>85 and not WorldGeo.isWater(x,z) and h>WorldGeo.getSeaLevel()+10 and WorldGeo.slopeAt(x,z)<.28 then
    local ht=rng:NextNumber(19,34); Nature.woodlandTree(green,Vector3.new(x,h-.5,z),ht,3,a,(i%3)+1,"TerraceTree"..i)
   end
  end
 end
 local hazards=buildMaritime(folder)
 if game:GetService("RunService"):IsRunning() then Celestial.startMaritime(hazards) end

	-- The ordinary sun and moon are gone: hide both discs with a custom
	-- sky. The day/night light cycle itself is untouched — the world's
	-- brightness still turns with the phase; the trees are simply what
	-- the sky now shows.
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if not sky then
		sky = Instance.new("Sky")
		sky.Parent = Lighting
	end
	sky.SunAngularSize = 0
	sky.MoonAngularSize = 0
	sky.StarCount = 3500

	-- Gentle bloom so the neon crowns read as brilliant glare from afar.
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if not bloom then
		bloom = Instance.new("BloomEffect")
		bloom.Parent = Lighting
	end
	bloom.Intensity = 0.12
	bloom.Size = 16
	bloom.Threshold = 1.85

	return Celestial.getTreePositions()
end

--- Drive each tree's glow with the day phase: the Sun Tree blazes by
--- day, the Moon Tree shines through the night. Both remain faintly
--- present in their off-phase so the sky is never empty.
function Celestial.update(dayPhase)
	if not trees then return end
 local daylight=math.clamp((math.cos((dayPhase-.5)*math.pi*2)+.15)/.30,0,1)
 ArtTrees.SetPhase(trees.sun and trees.sun.model,trees.moon and trees.moon.model,daylight)
end

--- Crown positions of the two trees, for future systems.
function Celestial.getTreePositions()
	if not trees then return nil end
	return {
		sun = trees.sun and trees.sun.position,
		moon = trees.moon and trees.moon.position,
	}
end

return Celestial
