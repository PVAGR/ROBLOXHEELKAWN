-- Wide chart. Each page contains fixed-point height and surface material, in 4 stud cells.
local M={}
local pages={
{"Wide0001",110752,17496},
{"Wide0002",110752,2404},
{"Wide0003",110752,42328},
{"Wide0004",110752,38564},
{"Wide0005",110752,28788},
{"Wide0006",110752,70872},
{"Wide0007",110752,39036},
{"Wide0008",110752,46396},
{"Wide0009",110752,68792},
{"Wide0010",110752,54676},
{"Wide0011",110752,57800},
{"Wide0012",110752,71948},
{"Wide0013",110752,66480},
{"Wide0014",110752,68388},
{"Wide0015",110752,64900},
{"Wide0016",110752,64192},
{"Wide0017",110752,58868},
{"Wide0018",110752,67008},
{"Wide0019",110752,71464},
{"Wide0020",110752,75620},
{"Wide0021",110752,67356},
{"Wide0022",110752,76964},
{"Wide0023",110752,78736},
{"Wide0024",110752,66608},
{"Wide0025",110752,74404},
{"Wide0026",110752,71188},
{"Wide0027",110752,60816},
{"Wide0028",110752,75524},
{"Wide0029",110752,61512},
{"Wide0030",110752,46052},
{"Wide0031",110752,65576},
{"Wide0032",110752,46124},
{"Wide0033",110752,41084},
{"Wide0034",110752,62456},
{"Wide0035",110752,28916},
{"Wide0036",110752,38332},
{"Wide0037",110752,39884},
{"Wide0038",110752,4168},
{"Wide0039",110752,15540},
{"Wide0040",110752,132},
{"Wide0041",110176,148},
{"Wide0042",110176,144},
{"Wide0043",110752,132},
{"Wide0044",110176,148},
{"Wide0045",110176,148},
{"Wide0046",110752,2616},
{"Wide0047",110176,17516},
{"Wide0048",110176,12772},
{"Wide0049",110752,40988},
{"Wide0050",110176,27928},
{"Wide0051",110176,22504},
{"Wide0052",110176,44304},
{"Wide0053",110752,59372},
{"Wide0054",110176,29984},
{"Wide0055",110176,53768},
{"Wide0056",110752,65120},
{"Wide0057",110176,35260},
{"Wide0058",110176,39104},
{"Wide0059",110752,69528},
{"Wide0060",110176,33924},
{"Wide0061",110176,20064},
{"Wide0062",110752,42880},
{"Wide0063",110176,36380},
{"Wide0064",110176,4988},
{"Wide0065",110176,26460},
{"Wide0066",110752,1660},
{"Wide0067",110176,148},
{"Wide0068",110176,148},
{"Wide0069",110752,132},
{"Wide0070",110176,148},
{"Wide0071",110176,148},
{"Wide0072",110752,132},
{"Wide0073",110176,148},
{"Wide0074",110176,148},
{"Wide0075",110176,136},
{"Wide0076",110752,132},
{"Wide0077",110176,148},
{"Wide0078",110176,148},
{"Wide0079",110752,132},
{"Wide0080",110176,148},
{"Wide0081",110176,148},
{"Wide0082",110752,132},
{"Wide0083",110176,148},
{"Wide0084",110176,148},
{"Wide0085",110752,132},
{"Wide0086",110176,156},
{"Wide0087",108026,156},
{"Wide0088",109992,172},
{"Wide0089",110752,132},
{"Wide0090",110176,148},
{"Wide0091",110176,148},
{"Wide0092",110752,132},
{"Wide0093",110176,156},
{"Wide0094",110176,148},
{"Wide0095",110176,144},
{"Wide0096",110752,132},
{"Wide0097",110176,148},
{"Wide0098",110176,148},
{"Wide0099",110752,132},
{"Wide0100",110176,148},
{"Wide0101",110176,148},
{"Wide0102",110752,132},
{"Wide0103",110176,148},
{"Wide0104",110176,148},
{"Wide0105",110176,136},
{"Wide0106",110752,132},
{"Wide0107",110176,148},
{"Wide0108",110176,148},
{"Wide0109",110752,132},
{"Wide0110",110176,1540},
{"Wide0111",110176,2544},
{"Wide0112",110752,30004},
{"Wide0113",110176,26000},
{"Wide0114",110176,16228},
{"Wide0115",110752,41364},
{"Wide0116",110176,41388},
{"Wide0117",110176,25832},
{"Wide0118",110176,56792},
{"Wide0119",110752,66056},
{"Wide0120",110176,34180},
{"Wide0121",110176,38364},
{"Wide0122",110752,75456},
{"Wide0123",110176,39384},
{"Wide0124",110176,30512},
{"Wide0125",110752,49376},
{"Wide0126",110176,27876},
{"Wide0127",110176,13984},
{"Wide0128",110176,40596},
{"Wide0129",110752,25280},
{"Wide0130",110176,148},
{"Wide0131",110176,948},
{"Wide0132",110752,132},
{"Wide0133",110176,148},
{"Wide0134",110176,148},
{"Wide0135",110752,132},
{"Wide0136",108900,160},
{"Wide0137",109118,168},
{"Wide0138",110752,132},
{"Wide0139",110752,132},
{"Wide0140",108880,148},
{"Wide0141",110752,132},
{"Wide0142",110752,132},
{"Wide0143",108880,148},
{"Wide0144",110752,132},
{"Wide0145",110752,132},
{"Wide0146",108880,148},
{"Wide0147",110752,132},
{"Wide0148",110752,132},
{"Wide0149",108880,148},
{"Wide0150",110752,760},
{"Wide0151",110752,132},
{"Wide0152",108880,148},
{"Wide0153",110752,11608},
{"Wide0154",110752,132},
{"Wide0155",108880,448},
{"Wide0156",110752,31388},
{"Wide0157",110752,132},
{"Wide0158",108880,4632},
{"Wide0159",110752,57276},
{"Wide0160",110752,132},
{"Wide0161",108880,8144},
{"Wide0162",110752,69580},
{"Wide0163",110752,132},
{"Wide0164",108880,11844},
{"Wide0165",110752,77480},
{"Wide0166",110752,132},
{"Wide0167",108880,16228},
{"Wide0168",110752,82460},
{"Wide0169",110752,132},
{"Wide0170",108880,18536},
{"Wide0171",110752,79916},
{"Wide0172",110752,132},
{"Wide0173",108880,18780},
{"Wide0174",110752,75936},
{"Wide0175",110752,132},
{"Wide0176",108880,20780},
{"Wide0177",110752,78220},
{"Wide0178",110752,132},
{"Wide0179",108880,20620},
{"Wide0180",110752,58732},
{"Wide0181",110752,132},
{"Wide0182",108880,19528},
{"Wide0183",110752,57000},
{"Wide0184",110752,132},
{"Wide0185",108880,20836},
{"Wide0186",110752,63384},
{"Wide0187",110752,132},
{"Wide0188",108880,20516},
{"Wide0189",110752,61516},
{"Wide0190",110752,132},
{"Wide0191",108880,19376},
{"Wide0192",110752,74572},
{"Wide0193",110752,132},
{"Wide0194",108880,12988},
{"Wide0195",110752,81732},
{"Wide0196",110752,132},
{"Wide0197",108880,7084},
{"Wide0198",110752,77888},
{"Wide0199",110752,132},
{"Wide0200",108880,716},
{"Wide0201",110752,69472},
{"Wide0202",110752,132},
{"Wide0203",108880,148},
{"Wide0204",110752,57668},
{"Wide0205",110752,132},
{"Wide0206",108880,148},
{"Wide0207",110752,47440},
{"Wide0208",110752,132},
{"Wide0209",108880,148},
{"Wide0210",110752,39236},
{"Wide0211",110752,132},
{"Wide0212",108880,148},
{"Wide0213",110752,28692},
{"Wide0214",110752,132},
{"Wide0215",108880,148},
{"Wide0216",110752,8456},
{"Wide0217",110752,132},
{"Wide0218",108880,148},
{"Wide0219",110752,132},
{"Wide0220",110752,132},
{"Wide0221",108880,148},
{"Wide0222",110752,132},
{"Wide0223",110752,132},
{"Wide0224",108880,148},
{"Wide0225",110752,132},
{"Wide0226",110752,132},
{"Wide0227",111234,172},
{"Wide0228",110832,168},
{"Wide0229",44932,112}
}
local mats={Enum.Material.Grass,Enum.Material.Sand,Enum.Material.LeafyGrass,Enum.Material.Rock,Enum.Material.Snow,Enum.Material.Ground,Enum.Material.Mud}
local rock,air,water=Enum.Material.Rock,Enum.Material.Air,Enum.Material.Water
local v=Vector3.new
-- Read the same fixed-point tile for fresh generation and the material-only
-- migration. Never derive new heights or alter density from the palette.
local function tileRows(buf,off,w,d)
 local heights,original={},{}
 for a=1,w do
  heights[a]={};original[a]={}
  for j=1,d do
   heights[a][j]=buffer.readi16(buf,off)/256
   original[a][j]=mats[buffer.readu8(buf,off+2)];off=off+3
  end
 end
 return heights,original,off
end
function M.surfaceMaterial(geo,x,z,a,j,w,d,heights,original)
 local h=heights[a][j];local old=original[a][j]
 local px,pz=x+(a-.5)*4,z+(j-.5)*4
 if h<=10 or not geo.amarithChartContains(px,pz) then return old end
 local dx=math.abs(heights[math.min(a+1,w)][j]-heights[math.max(a-1,1)][j])/(a>1 and a<w and 2 or 1)
 local dz=math.abs(heights[a][math.min(j+1,d)]-heights[a][math.max(j-1,1)])/(j>1 and j<d and 2 or 1)
 return geo.amarithChartSurface(px,pz,h*4,math.max(dx,dz),old)
end
-- Exposed original cap cells only. A mismatch is evidence of a different
-- physical surface, not permission to repaint it. Preserve all occupancy.
function M.paintCell(old,target,actual,occupancy,expected)
 return old~=target and actual==old and math.abs(occupancy-expected)<=.035
end
local function fill(t,x,y,z,w,h,d,m)
 if h>0 then t:FillBlock(CFrame.new(x+w/2,y+h/2,z+d/2),v(w,h,d),m) end
end
local function openPage(folder,p)
 local service=game:GetService("EncodingService")
 local obj=folder:FindFirstChild(p[1]);assert(obj and #obj.Value==p[3],"Missing chart page "..p[1])
 local b=service:DecompressBuffer(service:Base64Decode(buffer.fromstring(obj.Value)),Enum.CompressionAlgorithm.Zstd)
 assert(buffer.len(b)==p[2],"Incomplete chart page")
 return b
end
function M.apply(geo,t,folder,report,preloaded)
 assert(folder and geo.getSeed()==4401 and geo.getSeaLevel()==40,"Terrain chart mismatch")
 local largeMainland=geo.getMainlandHalf and geo.getMainlandHalf()>2400
 -- Profile 371 uses mechanism (b): deterministic sacred generation pinned to
 -- WorldGeo's fixed sacred sub-seed. Legacy profiles and existing saves keep
 -- the baked chart path unchanged.
 local generateProfile371Procedural=largeMainland and geo.isFreshWorld and geo.isFreshWorld()
 if not largeMainland then assert(geo.getWorldSize()==2400,"Wide chart mismatch") end
 -- Only a verified menu launch with a new, empty slot can use this grid.
 -- The revision remains old until the server accepts it. All other profiles
 -- and restores clear the grid and follow their existing generation path.
 if preloaded and generateProfile371Procedural and geo.getMainlandHalf()==4200
  and geo.getWorldSize()==4200 and geo.getSacredSeed()==4401 then
  local started=os.clock()
  -- Check both distant coverage and the clear air above a former high ridge.
  -- The original template has terrain at the origin too.
  local function solid(x,y,z)
   local mat,occ=t:ReadVoxels(Region3.new(v(x,y,z),v(x+4,y+4,z+4)),4)
   return mat[1][1][1]~=air and mat[1][1][1]~=water and occ[1][1][1]>0
  end
  if solid(0,40,0) and solid(0,96,-9000) and not solid(400,200,0) then
   geo.applyTerrainStyle(t)
   t:SetAttribute("HKStartupTerrainCacheMs",math.floor((os.clock()-started)*1000+.5))
   t:SetAttribute("HKLargeMainlandBackgroundFailures",0)
   t:SetAttribute("HKLargeMainlandBackgroundReady",true)
   t:SetAttribute("HKSacredTerrainMode","Profile371ProceduralFixedSubseed")
   t:SetAttribute("HKSacredGenerationSeed",geo.getSacredSeed())
   report(1,1)
   return {seed=4401,cached=true}
  end
  warn("Fresh terrain grid missing, regenerating full chart")
 end
 local function open(p) return openPage(folder,p) end
 local start=os.clock()
 local function yieldBudget()
  if os.clock()-start>.016 then task.wait();start=os.clock() end
 end
 for n,p in ipairs(pages) do open(p);yieldBudget();if n%10==0 then report(n,#pages*10) end end
 t:Clear()
 require(script.Parent.GreatRange).shelf(t,yieldBudget)
 local regions=geo.getGenerationRegions()
 local mainlandHalf=geo.getMainlandHalf and geo.getMainlandHalf() or geo.getWorldSize()/2
 local function isMainlandRegion(r)
  return largeMainland and r.x0==-mainlandHalf and r.x1==mainlandHalf and r.z0==-mainlandHalf and r.z1==mainlandHalf
 end
 local function isProfile371SacredRegion(r)
  return generateProfile371Procedural and (r.z1<=-mainlandHalf or r.x0>=mainlandHalf or r.x1<=-mainlandHalf)
 end
 for _,r in ipairs(regions) do
  local isMainland=isMainlandRegion(r)
  local isExpandedSacred=isProfile371SacredRegion(r)
  if not isMainland and not isExpandedSacred then
   for x=r.x0,r.x1-1,768 do for z=r.z0,r.z1-1,768 do
    local w,d=math.min(r.x1-x,768),math.min(r.z1-z,768)
    fill(t,x,-112,z,w,136,d,rock);fill(t,x,24,z,w,16,d,water)
    yieldBudget()
   end end
  end
 end
 local calls,cols,vox,land=0,0,0,0
  -- The fixed chart remains the source of truth for legacy profiles and
  -- non-fresh saves. Fresh profile 371 generates mainland and sacred regions
  -- separately from the fixed sacred sub-seed.
  if not generateProfile371Procedural then for n,p in ipairs(pages) do

  local buf=open(p);local off=0
  while off<buffer.len(buf) do
   local x,z=buffer.readi16(buf,off),buffer.readi16(buf,off+2)
   local w,d=buffer.readu8(buf,off+4),buffer.readu8(buf,off+5)
   local low=math.floor(buffer.readi16(buf,off+6)/256)-1
   local high=math.max(10,math.ceil(buffer.readi16(buf,off+8)/256))
   off=off+10
   assert(low>=-28 and high<=104 and w>=1 and d>=1 and w<=48 and d<=48 and high>low)
   fill(t,x,24,z,w*4,low*4-24,d*4,rock)
   local heights,original;heights,original,off=tileRows(buf,off,w,d)
   local depth=high-low
   local textures,density=table.create(w),table.create(w)
   for a=1,w do
    local tex,den=table.create(depth),table.create(depth);textures[a]=tex;density[a]=den
    for k=1,depth do tex[k]=table.create(d);den[k]=table.create(d) end
    for j=1,d do
     local h=heights[a][j]
     local m=M.surfaceMaterial(geo,x,z,a,j,w,d,heights,original)
     if h>=10 then land=land+1 end
     for k=1,depth do
      local y=low+k-1
      if y<h then tex[k][j]=y<h-2 and rock or m;den[k][j]=math.min(1,h-y)
      elseif y<10 then tex[k][j]=water;den[k][j]=1
      else tex[k][j]=air;den[k][j]=0 end
     end
    end
   end
   t:WriteVoxels(Region3.new(v(x,low*4,z),v(x+w*4,high*4,z+d*4)),4,textures,density)
   calls=calls+1;cols=cols+w*d;vox=vox+depth*w*d
   yieldBudget()
  end
  assert(off==buffer.len(buf))
  report(#pages+9*n,#pages*10)
 end end
 if largeMainland then
  local before=geo.generationWriteEvidence or {calls=0,completed=0,voxels=0}
  local mainlandRegion={x0=-mainlandHalf,x1=mainlandHalf,z0=-mainlandHalf,z1=mainlandHalf}
  -- HK374 measurement only: split the terrain stage into its sacred and mainland
  -- halves. Generation order, regions, heights, materials, resolution, seeds
  -- and writes are unchanged; only wall-clock boundaries are recorded.
  local sacredStarted=os.clock()
  if generateProfile371Procedural then
   for _,r in ipairs(regions) do
    if not isMainlandRegion(r) then
     assert(r.z1<=-mainlandHalf or r.x0>=mainlandHalf or r.x1<=-mainlandHalf,
      "Profile 371 remote region overlaps the expanded mainland")
     geo.generateTerrain(t,false,{r},false)
    end
   end
  end
  t:SetAttribute("HKStartupTerrainSacredMs",math.floor((os.clock()-sacredStarted)*1000+0.5))
  local mainlandStarted=os.clock()
  -- Sacred-owned cells are excluded above and asserted disjoint from this pass.
  geo.generateTerrain(t,false,{mainlandRegion},false)
  t:SetAttribute("HKStartupTerrainMainlandMs",math.floor((os.clock()-mainlandStarted)*1000+0.5))
  local after=geo.generationWriteEvidence or before
  calls=after.calls or before.calls;cols=(mainlandHalf*2/4)^2;vox=after.voxels or 0;land=after.landColumns or 0
  t:SetAttribute("HKLargeMainlandBackgroundFailures",0)
  t:SetAttribute("HKLargeMainlandBackgroundReady",true)
  if generateProfile371Procedural then
   t:SetAttribute("HKSacredTerrainMode","Profile371ProceduralFixedSubseed")
   t:SetAttribute("HKSacredGenerationSeed",geo.getSacredSeed and geo.getSacredSeed() or geo.getSeed())
  end
 end
 local evidence=geo.generationWriteEvidence
 if evidence then
  evidence.calls=evidence.calls or calls
  evidence.completed=evidence.completed or calls
  evidence.voxels=evidence.voxels or vox
  evidence.totalMs=evidence.totalMs or 0
  evidence.maxMs=evidence.maxMs or 0
 else
  evidence={calls=calls,completed=calls,voxels=vox,totalMs=0,maxMs=0}
 end
 geo.generationWriteEvidence=evidence
 return {seed=4401,peakHeight=400,landPercent=math.floor(100*land/8387352+.5),columns=cols}
end
-- Existing rev-14 places have a baked terrain grid. Repaint only matching
-- original exposed cap cells in Amarith, in small batches. No Clear, FillBlock,
-- occupancy changes or world checkpoint mutations. Retrying is idempotent.
function M.paintTile(geo,t,x,z,w,d,heights,original,stats,yieldBudget)
   for a0=1,w,16 do for j0=1,d,16 do
    local a1,j1=math.min(w,a0+15),math.min(d,j0+15)
    local candidates={};local lo,hi=math.huge,-math.huge
    for a=a0,a1 do for j=j0,j1 do
     local old=original[a][j];local target=M.surfaceMaterial(geo,x,z,a,j,w,d,heights,original)
     if target~=old then
      local h=heights[a][j];local top=math.ceil(h)-1
      local bottom=math.ceil(h-2)
      candidates[#candidates+1]={a=a-a0+1,j=j-j0+1,h=h,top=top,bottom=bottom,old=old,target=target}
      lo=math.min(lo,bottom);hi=math.max(hi,top+2)
     end
    end end
    if #candidates>0 then
     local region=Region3.new(v(x+(a0-1)*4,lo*4,z+(j0-1)*4),v(x+a1*4,hi*4,z+j1*4))
     local mat,occ=t:ReadVoxels(region,4);local dirty=false
     for _,c in ipairs(candidates) do
      local topIndex=c.top-lo+1
      local topMat,topOcc=mat[c.a][topIndex][c.j],occ[c.a][topIndex][c.j]
      -- Mainland snow caps survive on steep Amarith peaks because their occupancy rarely matches the
      -- chart within .035. Snow is never a player edit inside the realm, so repaint it with a wider
      -- tolerance; every other material keeps the strict guard so edits are never painted over.
      local tolerance=(topMat==Enum.Material.Snow or c.old==Enum.Material.Snow) and .12 or .035
      local exposed=(topMat==c.old or topMat==c.target) and math.abs(topOcc-math.min(1,c.h-c.top))<=tolerance and occ[c.a][topIndex+1][c.j]<=tolerance
      if not exposed then stats.skipped=stats.skipped+c.top-c.bottom+1 else
      for y=c.bottom,c.top do
       local k=y-lo+1;local actual=mat[c.a][k][c.j];local amount=occ[c.a][k][c.j]
       local expected=math.min(1,c.h-y)
       if M.paintCell(c.old,c.target,actual,amount,expected) then
        mat[c.a][k][c.j]=c.target;stats.changed=stats.changed+1;dirty=true
       elseif actual==c.target and math.abs(amount-expected)<=.035 then stats.alreadyCorrect=stats.alreadyCorrect+1
       else stats.skipped=stats.skipped+1 end
      end
      end
     end
     if dirty then t:WriteVoxels(region,4,mat,occ);stats.writes=stats.writes+1 end
     yieldBudget()
    end
   end end
end
function M.paintAmarith(geo,t,folder,report)
 assert(folder and geo.getSeed()==4401 and geo.getSeaLevel()==40 and geo.getWorldSize()==2400,"Wide chart mismatch")
 local stats={changed=0,alreadyCorrect=0,skipped=0,writes=0}
 local start=os.clock()
 local function yieldBudget() if os.clock()-start>.016 then task.wait();start=os.clock() end end
 local selected={156,159,162,164,165,167,168,170,171,173,174,176,177,179,180,182,183,185,186,188,189,191,192,194,195,197,198,201,204,207,210,213}
 for n,pageIndex in ipairs(selected) do
  local buf=openPage(folder,pages[pageIndex]);local off=0
  while off<buffer.len(buf) do
   local x,z=buffer.readi16(buf,off),buffer.readi16(buf,off+2)
   local w,d=buffer.readu8(buf,off+4),buffer.readu8(buf,off+5)
   off=off+10
   local heights,original;heights,original,off=tileRows(buf,off,w,d)
   M.paintTile(geo,t,x,z,w,d,heights,original,stats,yieldBudget)
  end
  assert(off==buffer.len(buf));report(n,#selected)
 end
 return stats
end
return M
