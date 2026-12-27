-- Server-independent wildlife interaction policy and transaction primitives.
-- All values are gameplay tuning. The world adapter supplies live observations.
local A={}
A.TOOL="stoneSpear"
A.MAX_ID=9007199254740990
A.STRIKE_RANGE=5
A.HARVEST_RANGE=4
A.OBSERVE_RANGE=18
A.COOLDOWN=1.25
A.REQUEST_COOLDOWN=0.25
A.ENERGY_COST=0.035
A.HARVEST_COST=0.01
local function number(n,lo,hi)
 return type(n)=="number" and n==n and n>=lo and n<=hi
end
local function quantity(n)
 return number(n,0,A.MAX_ID) and n%1==0
end
function A.toolId(token)
 if type(token)~="string" or #token>171 then return nil end
 local id=token:match("^stoneSpear|(.+)$")
 if id and #id<=160 and not id:find("|",1,true) then return id end
 return nil
end
function A.validRequest(intent,id,token)
 if not quantity(id) or id==0 then return false,"Invalid wildlife identity" end
 if intent=="strike" then
  if not A.toolId(token) then return false,"Select a specific hunting spear" end
 elseif intent=="harvest" or intent=="observe" then
  if token~=nil then return false,"Unexpected tool payload" end
 else return false,"Unknown wildlife action" end
 return true
end
function A.findTool(tools,token)
 if type(tools)~="table" then return nil end
 local id=token~=nil and A.toolId(token) or nil
 if token~=nil and not id then return nil end
 local best
 for _,t in ipairs(tools) do
  if type(t)=="table" and t.type==A.TOOL and type(t.id)=="string" and #t.id>0 and #t.id<=160 and not t.id:find("|",1,true)
   and quantity(t.durability) and t.durability>0 and t.durability<=10000 and (not id or t.id==id) then
   if not best or t.durability>best.durability then best=t end
  end
 end
 return best
end
function A.damage(skill)
 if not number(skill,0,math.huge) or skill==math.huge then skill=0 end
 return 26+math.min(12,math.floor(skill/3))
end
function A.strikePlan(o)
 if not o.living or not o.adult then return nil,"Only living adults can hunt" end
 if not o.prey or o.kind~="Deer" or not number(o.age,90,1800) or o.age>=1800 or not number(o.preyEnergy,0,100) or o.preyEnergy<=0 then return nil,"Only mature deer can be hunted" end
 if not quantity(o.adultDeer) or not quantity(o.reserve) or o.adultDeer<=o.reserve then return nil,"Hunting paused — adult deer reserve protected" end
 if o.predator then return nil,"Wolf nearby — hunting unsafe" end
 if not o.visible or not number(o.distance,0,A.STRIKE_RANGE) then return nil,"Move within 5 studs of the deer" end
 if not o.tool then return nil,"A working hunting spear is required" end
 if not quantity(o.food) or not quantity(o.capacity) or o.capacity<1 then return nil,"No room for food" end
 if not number(o.energy,A.ENERGY_COST,1) or not number(o.warmth,0.30,1) then return nil,"Too tired or cold to hunt" end
 if not number(o.since,A.COOLDOWN,math.huge) then return nil,"Let the spear recover" end
 local damage=A.damage(o.skill)
 local lethal=damage>=o.preyEnergy
 if lethal and (not quantity(o.carcassCount) or not quantity(o.carcassLimit) or o.carcassCount>=o.carcassLimit) then return nil,"Too many active carcasses" end
 return {damage=damage,lethal=lethal}
end
function A.harvestPlan(o)
 if not o.living or not o.adult then return false,"Only living adults can recover food" end
 if not o.present or o.expired then return false,"Carcass no longer available" end
 if o.predator then return false,"Wolf nearby — recovery unsafe" end
 if not o.visible or not number(o.distance,0,A.HARVEST_RANGE) then return false,"Move within 4 studs of the carcass" end
 if not number(o.energy,A.HARVEST_COST,1) then return false,"Too tired to recover food" end
 if not quantity(o.food) or not quantity(o.capacity) or o.capacity<1 then return false,"No room for food" end
 return true
end
-- The caller must synchronously remove the exact validated carcass after this
-- credit succeeds, with no yield or event publication in between.
function A.creditFood(inventory,add)
 local before=inventory.food
 local old=before==nil and 0 or before
 if not quantity(old) or old>=A.MAX_ID then return false end
 local ok,accepted=pcall(add)
 if not ok or accepted~=1 or inventory.food~=old+1 then
  inventory.food=before; return false
 end
 return true
end
return A
