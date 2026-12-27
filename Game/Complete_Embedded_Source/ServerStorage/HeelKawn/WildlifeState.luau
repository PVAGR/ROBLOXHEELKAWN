-- Pure, bounded wildlife checkpoint contract. No Roblox services or live references.
local State = {}
State.VERSION = 1
State.MAX_ANIMALS = 36
State.MAX_CARCASSES = 128
State.MAX_FORAGE = 512
local MAX_ID = 9007199254740990
local PI = math.pi
local function number(v, lo, hi)
 return type(v)=="number" and v==v and v>=lo and v<=hi
end
local function integer(v, lo, hi)
 return number(v,lo,hi) and v%1==0
end
local function fields(v, allowed)
 assert(type(v)=="table" and getmetatable(v)==nil,"invalid wildlife record")
 for k in pairs(v) do assert(allowed[k],"unknown wildlife field: "..tostring(k)) end
end
local function array(v, cap)
 assert(type(v)=="table" and getmetatable(v)==nil,"invalid wildlife array")
 local n=0
 for k in pairs(v) do
  assert(integer(k,1,cap),"invalid wildlife array index")
  n=n+1
 end
 for i=1,n do assert(v[i]~=nil,"sparse wildlife array") end
 return n
end
local header={version=true,seed=true,nextId=true,births=true,deaths=true,hunts=true,harvested=true,foodYield=true,animals=true,carcasses=true,forage=true}
local animal={id=true,kind=true,x=true,y=true,z=true,yaw=true,age=true,energy=true,hydration=true,sex=true,speed=true,cooldown=true,breedCooldown=true}
local corpse={id=true,x=true,y=true,z=true,yaw=true,remaining=true}
local patch={cx=true,cz=true,amount=true}
local function position(r,extent)
 assert(number(r.x,-extent,extent) and number(r.z,-extent,extent) and number(r.y,-680,520),"wildlife position outside world")
 assert(number(r.yaw,-PI,PI),"invalid wildlife heading")
end
local function copy(r)
 local out={}
 for k,v in pairs(r) do out[k]=v end
 return out
end
function State.validate(raw, seed, extent)
 local ok,result=pcall(function()
  assert(number(extent,1,1000000),"invalid world extent")
  fields(raw,header)
  assert(raw.version==State.VERSION,"unsupported wildlife schema")
  assert(raw.seed==seed and integer(seed,-MAX_ID,MAX_ID),"wildlife seed mismatch")
  for _,key in ipairs({"nextId","births","deaths","hunts","harvested","foodYield"}) do
   assert(integer(raw[key],0,MAX_ID),"invalid wildlife counter: "..key)
  end
  local na=array(raw.animals,State.MAX_ANIMALS)
  local nc=array(raw.carcasses,State.MAX_CARCASSES)
  local nf=array(raw.forage,State.MAX_FORAGE)
  assert(raw.nextId>=na and raw.deaths==raw.nextId-na and raw.births<=raw.nextId,"wildlife population accounting mismatch")
  assert(raw.hunts<=raw.deaths and raw.harvested<=raw.hunts and raw.foodYield==raw.harvested and nc<=raw.hunts-raw.harvested,"wildlife harvest accounting mismatch")
  local out=copy(raw); out.animals={}; out.carcasses={}; out.forage={}
  local ids,cells={},{}
  for i=1,na do
   local a=raw.animals[i]; fields(a,animal); position(a,extent)
   assert(integer(a.id,1,raw.nextId) and not ids[a.id],"duplicate or invalid animal ID"); ids[a.id]=true
   assert(a.kind=="Deer" or a.kind=="Wolf","unknown wildlife species")
   assert(number(a.age,0,1800) and a.age<1800 and number(a.energy,0,100) and a.energy>0 and number(a.hydration,0,100) and a.hydration>0,"invalid living animal biology")
   assert(integer(a.sex,0,1) and number(a.speed,2.4,3.6),"invalid inherited wildlife traits")
   assert(number(a.cooldown,0,4) and number(a.breedCooldown,0,120),"invalid wildlife cooldown")
   out.animals[i]=copy(a)
  end
  for i=1,nc do
   local c=raw.carcasses[i]; fields(c,corpse); position(c,extent)
   assert(integer(c.id,1,raw.nextId) and not ids[c.id],"duplicate or living carcass ID"); ids[c.id]=true
   assert(number(c.remaining,0,45) and c.remaining>0,"invalid carcass lifetime")
   out.carcasses[i]=copy(c)
  end
  local cellLimit=math.ceil(extent/12)
  for i=1,nf do
   local p=raw.forage[i]; fields(p,patch)
   assert(integer(p.cx,-cellLimit,cellLimit) and integer(p.cz,-cellLimit,cellLimit) and number(p.amount,0,30),"invalid forage patch")
   local key=p.cx..":"..p.cz
   assert(not cells[key],"duplicate forage patch"); cells[key]=true
   out.forage[i]=copy(p)
  end
  table.sort(out.animals,function(a,b) return a.id<b.id end)
  table.sort(out.carcasses,function(a,b) return a.id<b.id end)
  table.sort(out.forage,function(a,b) return a.cx==b.cx and a.cz<b.cz or a.cx<b.cx end)
  return out
 end)
 if not ok then return nil,tostring(result) end
 return result
end
return State
