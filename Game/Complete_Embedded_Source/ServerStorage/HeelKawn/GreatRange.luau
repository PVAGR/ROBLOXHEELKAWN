-- Physical continental shelf and the southern watershed. Terrain edits follow creation.
local G={}
local v,cf,ang=Vector3.new,CFrame.new,CFrame.Angles
local m=Enum.Material
local peaks={{-929,746,178,95},{-765,695,222,142},{-576,733,253,192},{-471,614,171,161},{-355,737,216,243},{-189,664,158,213},{-103,785,202,249},{-39,589,110,193},{67,632,125,174},{-182,865,152,122},{95,855,154,140},{499,863,128,99},{665,820,153,130},{837,908,194,127},{1017,922,168,146},{1140,847,140,106}}
local expanded=false
local central=false
local activeLayout=315
local LARGE_MAINLAND_PROFILE=371
local LARGE_MAINLAND_HALF=4200
-- Two central massifs leave the central settlement, mine entrance and a north-south valley open.
local spine={{-680,180,210,245},{-480,100,210,310},{-390,315,170,225},{410,115,190,290},{610,250,215,330},{800,100,170,240}}
local wings={{-1530,880,250,300},{-1310,1010,230,285},{-1120,1040,195,270},{1290,1010,220,275},{1530,980,245,305},{1770,1040,225,280}}
local basins={}
for _,side in ipairs({-1,1}) do
 for i=1,3 do for j=1,2 do
  basins[#basins+1]={side*(4100+i*1048),-3500-j*2800-(i%2)*400,96,72}
 end end
end
function G.setExpanded(value,layout)
 activeLayout=layout or 315
 expanded=value==true or activeLayout==LARGE_MAINLAND_PROFILE
 central=expanded and activeLayout==325
end
function G.layout(saved,found)
 if found==false then return LARGE_MAINLAND_PROFILE end
 if found==true and type(saved)=="table" and (saved.rangeProfile==321 or saved.rangeProfile==325 or saved.rangeProfile==LARGE_MAINLAND_PROFILE) then return saved.rangeProfile end
 return 315
end
function G.profile(saved,found)
 -- Only a known empty local slot may acquire the new geography. Old saves
 -- and direct Studio previews remain on their original physical chart.
 if found==false then return true end
 return G.layout(saved,found)~=315
end
function G.isLargeMainland(layout) return (layout or activeLayout)==LARGE_MAINLAND_PROFILE end
function G.mainlandHalf(layout) return G.isLargeMainland(layout) and LARGE_MAINLAND_HALF or 2400 end
function G.scaleSite(x,z,layout)
 if G.isLargeMainland(layout) then local s=math.sqrt(3);return x*s,z*s end
 return x,z
end
local allPeaks={};for _,p in ipairs(peaks) do allPeaks[#allPeaks+1]=p end
for _,p in ipairs(wings) do allPeaks[#allPeaks+1]=p end
local centralPeaks={};for _,p in ipairs(allPeaks) do centralPeaks[#centralPeaks+1]=p end
for _,p in ipairs(spine) do centralPeaks[#centralPeaks+1]=p end
local function activePeaks() return central and centralPeaks or expanded and allPeaks or peaks end
function G.reefSites(half,centers,dream)
 local sites={}
 local function add(x,z) sites[#sites+1]={x=x,z=z} end
 for _,c in ipairs(centers) do
  local sign=c.x>0 and 1 or -1
  for x=half+320,math.abs(c.x)-c.radius-180,320 do
   for z=-1120,1120,320 do
    if math.abs(z)>120 then add(sign*(x+55*math.sin(z*.03)),z+40*math.sin(x*.02)) end
   end
  end
  for ring=1,2 do for i=1,24 do
   local a=i*math.pi/12+ring*.19;local r=c.radius+ring*300+70*math.sin(i*7)
   add(c.x+r*math.cos(a),c.z+r*math.sin(a))
  end end
 end
 for z=-half-320,dream.z+dream.radius+200,-320 do
  for x=-1280,1280,320 do add(x+48*math.sin(z*.01),z+48*math.sin(x*.02)) end
 end
 for ring=1,2 do for i=1,32 do
  local a=i*math.pi/16+ring*.14;local r=dream.radius+ring*320+80*math.sin(i*9)
  add(dream.x+r*math.cos(a),dream.z+r*math.sin(a))
 end end
 return sites
end
function G.seaHeight(x,z,y)
 if not expanded then return y end
 for _,b in ipairs(basins) do
  local dx,dz=math.abs(x-b[1]),math.abs(z-b[2])
  if dx<b[3] and dz<b[4] then
   if dx<16 and dz<24 then return 20 end
   if dx<56 and dz<40 then return -40 end
   return -12
  end
 end
 return y
end
local function outline(p,i,f)
 local r=p[3]*(1-f*.94)
 local turn=.32*math.sin(i*17)+.21*f
 return p[1]+math.sin(i*7)*f*21,p[2]+f*14,r,r*(.55+.06*(i%4)),turn
end
function G.height(x,z,y)
 y=G.seaHeight(x,z,y)
 if activeLayout==LARGE_MAINLAND_PROFILE then return y end
 if z<(central and -260 or 410) or z>(expanded and 1350 or 1120) or x<(expanded and -1900 or -1150) or x>(expanded and 2070 or 1340) then return y end
 for i,p in ipairs(activePeaks()) do
  if math.abs(x-p[1])<p[3]*1.4 and math.abs(z-p[2])<p[3]*1.25 then
   for n=18,0,-1 do
    local f=n/18;local h=42+f*p[4]
    if h<=y then break end
    local u,w,a,b,r=outline(p,i,f)
    local dx,dz=x-u,z-w
    if math.abs(math.cos(r)*dx-math.sin(r)*dz)<a and math.abs(math.sin(r)*dx+math.cos(r)*dz)<b then y=h;break end
   end
  end
 end
 return y
end
function G.shelf(t,yieldBudget)
 -- Fill only the gaps between the original four rectangular charts. Never
 -- overwrite the 229 height pages or the islands' coastlines.
 for _,rect in ipairs({{-8900,-2944,-11564,-2400},{2944,8900,-11564,-2400},{-8900,-2400,-2400,-2200},{2400,8900,-2400,-2200},{-8900,-2400,2200,2400},{2400,8900,2200,2400}}) do
  for x=rect[1],rect[2]-1,768 do for z=rect[3],rect[4]-1,768 do
   local w,d=math.min(768,rect[2]-x),math.min(768,rect[4]-z)
   t:FillBlock(cf(x+w*.5,-44,z+d*.5),v(w,136,d),m.Rock)
   t:FillBlock(cf(x+w*.5,32,z+d*.5),v(w,16,d),m.Water)
   yieldBudget()
  end end
 end
end
function G.raise()
 if activeLayout==LARGE_MAINLAND_PROFILE then return end
 local t=workspace.Terrain
 for i,p in ipairs(activePeaks()) do
  for n=0,18 do
   local f=n/18;local x,z,a,b,r=outline(p,i,f)
   local y=42+f*p[4]
   local mat=f>.78 and p[4]>150 and m.Snow or f>.42 and m.Rock or n%4==1 and m.Basalt or m.Slate
   t:FillBlock(cf(x,y-10,z)*ang(0,r,0),v(2*a,20,2*b),mat)
  end
  if i%3==0 then task.wait() end
 end
 -- More than a hundred studs of solid rock below the old excavation limit.
 -- Same foundation volume, submitted in small aligned sub-blocks.
 for i=0,2 do
  for dx=0,3 do for dz=0,3 do for dy=0,1 do
   t:FillBlock(cf(-1210+i*512+dx*128+64,-272+dy*80+40,394+dz*160+80),v(128,80,160),m.Basalt)
  end end;task.wait() end
 end
 -- New ocean basins occupy only previously flat, uninhabited chart gaps.
 -- Preserve old worlds and all 229 original chart pages.
 if expanded then
  for _,b in ipairs(basins) do
   local x,z=b[1],b[2]
   t:FillBlock(cf(x,14,z),v(192,52,144),m.Water)
   t:FillBlock(cf(x,0,z),v(112,80,80),m.Water)
   t:FillBlock(cf(x,-10,z),v(32,60,48),m.Limestone)
   task.wait()
  end
 end
 -- Stepped reefs and stacks ripple around the exposed borders of the entire sea.
 for i=1,208 do
  local x,z
  local a=(i*.61803398875)%1;local b=110+124*(1+math.sin(i*43))
  if i%4==0 then x=-8900+b;z=-11564+a*13964
  elseif i%4==1 then x=8900-b;z=-11564+a*13964
  elseif i%4==2 then x=-8900+a*17800;z=-11564+b
  else x=-8900+a*17800;z=2400-b end
  for j=-1,1 do
   local h=9+((i*11+j*19)%41)
   local r=8+(i+j*7)%17
   t:FillBlock(cf(x+j*27,19+h*.5,z+j*14)*ang(.08*j,i*.6,.16*j),v(r,h,r*1.4),j==1 and m.Slate or m.Rock)
  end
  if i%32==0 then task.wait() end
 end
 -- A reef basin with room to swim below the waterline and an opening to the sea.
 local x,z=-4300,-920
 t:FillBlock(cf(x,1,z),v(240,78,212),m.Water)
 t:FillBlock(cf(x,-41,z),v(240,6,212),m.Sand)
 t:FillBlock(cf(x+64,31,z),v(12,26,14),m.Slate)
 for i=1,21 do
  local u=i*.272; local n=15+((i*17)%26)
  local b=cf(x+math.sin(u)*89,-39+n/2,z+math.cos(u)*85)*ang(0,u,0)
  t:FillBlock(b,v(32,n,23),m.Limestone)
  if i%3==0 then t:FillBlock(b*cf(0,n/2,-6),v(43,9,36),m.Rock) end
 end
end
-- Real harvest nodes outside the old spawn disk. Reproducible locations keep saved identifiers stable.
function G.outcrops(ground,make)
 local n=0
 local geo=require(script.Parent.WorldGeo)
 local entries={{0,0,2290,228}}
 for _,m in ipairs(geo.getCelestialMountains()) do
  entries[#entries+1]={m.x,m.z,(m.radius or 1300)*(1160/1300),65}
 end
 local dream=geo.getDreamRegion()
 entries[#entries+1]={dream.x,dream.z,(dream.radius or 1840)*(1660/1840),72}
 entries[#entries+1]={-270,711,401,44}
 for _,a in ipairs(entries) do
  for j=1,a[4] do
   local r=a[3]*math.sqrt(j/a[4]);local x,z=a[1]+r*math.sin(j*2.4),a[2]+r*math.cos(j*2.4)
   local q=ground(x,z)
   if q and q.Y>42 and not (math.abs(x)<112 and math.abs(z-483)<100) then
    local bad=false
    for _,town in ipairs({{400,1300},{-1150,-720},{1630,-720},{0,-290},{680,1700},{6768,25},{190,-8550}}) do
     if math.abs(x-town[1])<150 and math.abs(z-town[2])<150 then bad=true end
    end
    if not bad then n+=1;make(q,n) end
   end
  end
 end
end
-- HK347. Preserve the original shelf. Two new belts share its full width
-- and depth. Only previously empty columns are populated, once per session.
local edge,depth,width,step=8900,13964,17800,128
local homeN,homeS=-11564,2400
local largeSouthStart=4200
function G.outerStart(layout) return G.isLargeMainland(layout) and largeSouthStart or homeS end
function G.outerContains(x,z)
 local south=G.outerStart(activeLayout)
 return math.abs(x)<=edge and ((z<homeN and z>=homeN-depth) or (z>south and z<=south+depth))
end
-- Each island has a calm beach, windward scarp and an offset ridge.
-- A margin of open sea at each sector boundary prevents cut-off shores.
function G.outerHeight(x,z,seed)
 if not G.outerContains(x,z) then return nil end
 local south=G.outerStart(activeLayout)
 local side=z<homeN and -1 or 1
 local d=side<0 and homeN-z or z-south
 local u=(x+edge)*8/width
 local v=d*7/depth
 local i,j=math.min(7,math.floor(u)),math.min(6,math.floor(v))
 local key=(seed%997)+i*53+j*97+side*271
 local phase=key*1.913
 local a=(u-i-.5)*width/8-76*math.sin(phase)
 local b=(v-j-.5)*depth/7-56*math.cos(phase)
 local rx,rz=648+134*math.cos(phase),538+154*math.sin(phase)
 local r=(a/rx)^2+(b/rz)^2
 if r>1.55 then return 16 end
 local n=math.noise(x/239,z/239,key*.017)
 local fine=math.noise(x/69,z/69,key*.013)
 local coast=1-math.sqrt(r)+n*.29+fine*.085
 local rise=math.clamp(coast*2.2,0,1)
 local ridge=math.max(0,1-math.abs(b/rz-.21*math.sin(a/149+phase)-.16)*2.45)
 local lagoon=key%4==1 and math.max(0,1-((a+114)^2+(b+68)^2)/67000) or 0
 return math.max(16,40+coast*55+rise*(ridge^2*(53+key%68)+n*25+fine*9-lagoon*83))
end
function G.outerRect(side,i,j)
 if (side~=1 and side~=-1) or i<0 or j<0 or i*step>=width or j*step>=depth then return end
 local south=G.outerStart(activeLayout)
 local x=-edge+i*step
 local z=side==1 and south+j*step or homeN-math.min(depth,(j+1)*step)
 return x,z,math.min(step,width-i*step),math.min(step,depth-j*step)
end
function G.outerWrite(t,seed,side,i,j)
 local x,z,w,d=G.outerRect(side,i,j)
 assert(x,"Off chart")
 local high,flat=40,true
 local heights={}
 for a=1,w/4 do
  local col=table.create(d/4)
  heights[a]=col
  for b=1,d/4 do
   local y=G.outerHeight(x+a*4-2,z+b*4-2,seed)
   col[b]=y
   if y~=16 then flat=false end
   high=math.max(high,y)
  end
 end
 -- An aligned solid base lets streaming retain a continuous seabed.
 if flat and t.FillBlock then
  t:FillBlock(cf(x+w/2,8,z+d/2),v(w,16,d),m.Sand)
  t:FillBlock(cf(x+w/2,28,z+d/2),v(w,24,d),m.Water)
  return w*d*10/16
 end
 local top=math.ceil(high/4)
 local materials,fill={},{}
 for a,col in ipairs(heights) do
  local plane,weights=table.create(top),table.create(top)
  materials[a],fill[a]=plane,weights
  for k=1,top do
   local row,levels=table.create(d/4,m.Air),table.create(d/4,0)
   plane[k],weights[k]=row,levels
   local base=4*(k-1)
   for b,y in ipairs(col) do
    if base<y then
     local mat=m.Rock
     if base>=y-6 then
      if y<44 then mat=m.Sand
      elseif y>132 and side<0 then mat=m.Snow
      elseif y>86 then mat=side<0 and m.Slate or m.Basalt
      else mat=side<0 and m.LeafyGrass or m.Grass end
     end
     row[b]=mat;levels[b]=math.min(1,(y-base)*.25)
    elseif base<40 then row[b]=m.Water;levels[b]=1 end
   end
  end
 end
 t:WriteVoxels(Region3.new(v(x,0,z),v(x+w,top*4,z+d)),4,materials,fill)
 return top*w*d/16
end
function G.watchOuter(seed,players,people,focuses)
 local done,untilRetry={},{}
 local nature=require(script.Parent.NaturePlacement)
 local assets=script.Parent:FindFirstChild("NatureAssets")
 local template=assets and assets:FindFirstChild("GreatwoodTreeTemplate")
 local container=Instance.new("Folder")
 container.Name="OuterGroves";container.Parent=workspace
 local groves,visible={},{}
 local function dress(key,cell)
  local side,i,j=cell[1],cell[2],cell[3]
  local x,z,w,d=G.outerRect(side,i,j)
  local models={}
  groves[key]=models
  if not template or w<32 or d<32 then return end
  local rng=Random.new(seed+key*173)
  for n=1,(side==1 and 6 or 3) do
   local a=x+(n-1)%3*w/3+rng:NextNumber(.22,.78)*w/3
   local b=z+math.floor((n-1)/3)*d/2+rng:NextNumber(.21,.79)*d/2
   local height=G.outerHeight(a,b,seed)
   if height<46 or height>86 then continue end
   local surf=nature.surface(a,b)
   if not surf or surf.material==m.Water or surf.normal.Y<.91 then continue end
   local model=template:Clone()
   model.Name=side>0 and "SouthernGreatwood" or "NorthernGreatwood"
   model:SetAttribute("SceneryOnly",true)
   model.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
   model:ScaleTo(rng:NextNumber(.82,side>0 and 1.52 or 1.07))
   local stem=model:FindFirstChild("trunk")
   local trunk=stem and stem:FindFirstChildWhichIsA("MeshPart",true)
   if not trunk then model:Destroy();continue end
   local f=trunk.CFrame
   local half=(math.abs(f.RightVector.Y)*trunk.Size.X+math.abs(f.UpVector.Y)*trunk.Size.Y+math.abs(f.LookVector.Y)*trunk.Size.Z)*.5
   local offset=cf(a,surf.y+half-.42,b)*ang(0,rng:NextNumber(0,6.28318),0)*cf(-trunk.Position)
   for _,p in ipairs(model:GetDescendants()) do
    if p:IsA("BasePart") then
     p.CFrame=offset*p.CFrame
     p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
     if p.Parent.Name=="leaves" then p.Color=side>0 and Color3.fromRGB(131,176,107) or Color3.fromRGB(147,178,167) end
    end
   end
   model.Parent=container;models[#models+1]=model
  end
 end
 local requests={}
 local n,peak=0,0
 local function target(pos)
   if not pos or math.abs(pos.X)>edge+512 then return end
  local south=G.outerStart(activeLayout)
  local side=pos.Z<homeN+512 and -1 or pos.Z>south-512 and 1

  if not side then return end
  local i=math.floor((pos.X+edge)/step)
   local j=math.floor((side==1 and pos.Z-G.outerStart(activeLayout) or homeN-pos.Z)/step)

  for a=i-4,i+4 do for b=j-4,j+4 do
   local x,z,w,d=G.outerRect(side,a,b)
   if x then
    local dist=(pos.X-x-w*.5)^2+(pos.Z-z-d*.5)^2
    local key=side*(1+a+140*b)
    if done[key] and dist<430^2 then visible[key]={side,a,b} end
    if dist<512^2 and not done[key] and not requests[key] and (untilRetry[key] or 0)<os.clock() then
     requests[key]={key,side,a,b,dist}
    elseif requests[key] then requests[key][5]=math.min(requests[key][5],dist) end
   end
  end end
 end
 workspace:SetAttribute("HKChartArea",width*depth*3)
     workspace:SetAttribute("HKChartNorth",homeN-depth)
     workspace:SetAttribute("HKChartSouth",G.outerStart(activeLayout)+depth)

 workspace:SetAttribute("HKOuterTiles",0)
 task.spawn(function()
  while true do
   table.clear(requests);table.clear(visible)
   for _,player in ipairs(players:GetPlayers()) do
    local actor=people[player]
    local body=actor and actor.model or player.Character
    local root=body and body.PrimaryPart
    if root then target(root.Position) end
    local f=focuses[player]
    if f and f.part and f.part.Parent then target(f.part.Position) end
   end
   local ordered={}
   for _,q in pairs(requests) do ordered[#ordered+1]=q end
   table.sort(ordered,function(a,b)return a[5]<b[5] end)
   -- Resident scenery stays bounded as the camera crosses the chart.
   -- Remove only our temporary models. Leave terrain and simulation objects alone.
   for key,models in pairs(groves) do
    if not visible[key] then
     for _,model in ipairs(models) do model:Destroy() end
     groves[key]=nil
    end
   end
   local count=0
   for key,cell in pairs(visible) do
    if not groves[key] then
     local ok,why=pcall(dress,key,cell)
     if not ok then workspace:SetAttribute("HKOuterDecorFailure",tostring(why):sub(1,160)) end
     count+=1
     if count>=2 then break end
    end
   end
   if #ordered==0 then task.wait(count>0 and .035 or .18) else
    -- Rebuild the queue from current positions frequently. Never walk an
    -- abandoned observer route or repaint a visited tile over player work.
    -- HK355: 10 tiles per pass so an observer's "fly to" streams a region in ~2s instead of ~5s.
    for k=1,math.min(10,#ordered) do
     local q=ordered[k]
     local start=os.clock()
     local ok,why=pcall(G.outerWrite,workspace.Terrain,seed,q[2],q[3],q[4])
     if ok then
      done[q[1]]=true;n+=1
      local elapsed=(os.clock()-start)*1000
      if elapsed>peak then peak=elapsed;workspace:SetAttribute("HKOuterPeakMs",peak) end
      if n==1 or n%5==0 or k==#ordered then workspace:SetAttribute("HKOuterTiles",n) end
     else
      untilRetry[q[1]]=os.clock()+10
      workspace:SetAttribute("HKOuterFailure",tostring(why):sub(1,200))
      warn("[Outer sea]",why)
     end
     task.wait()
    end
   end
  end
 end)
end

return G
