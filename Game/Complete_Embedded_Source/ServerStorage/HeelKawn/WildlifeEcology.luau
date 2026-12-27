-- Pure, bounded ecology policy; terrain observations and motion are supplied by
-- the server adapter. Values are game balance, not biological research.
local E={}
E.MAX_SURVEYS_PER_STEP=8
E.SURVEY_SAMPLES=8
E.FORAGE_CAPACITY=30
E.FORAGE_RECOVERY=0.12 -- same curve as the v1 checkpoint contract
E.FORAGE_RATE=1.15
E.PREY_CONTACT=4
E.ATTACK_DAMAGE=14
E.MEAL_ENERGY=65
E.MODES={Flee=true,Drink=true,SeekWater=true,Graze=true,SeekForage=true,Hunt=true,SeekPrey=true,Herd=true,Rest=true,Patrol=true}
local function clamp(v,lo,hi) return math.max(lo,math.min(hi,v)) end
function E.forageAmount(patch,now)
 if not patch then return E.FORAGE_CAPACITY end
 return clamp(patch.amount+math.max(0,now-patch.time)*E.FORAGE_RECOVERY,0,E.FORAGE_CAPACITY)
end
-- Recycle only completely recovered patches: no invisible food refill.
function E.recyclablePatch(patches,now)
 local best,bestTime
 for key,p in pairs(patches) do
  if E.forageAmount(p,now)>=E.FORAGE_CAPACITY and (not best or p.time<bestTime or (p.time==bestTime and key<best)) then
   best,bestTime=key,p.time
  end
 end
 return best
end
function E.habitat(material,water)
 if water then return "Waterside" end
 if material=="Grass" then return "Meadow" end
 if material=="LeafyGrass" then return "Woodland" end
 if material=="Snow" or material=="Ice" or material=="Glacier" then return "Snowfield" end
 if material=="Rock" or material=="Slate" or material=="Basalt" then return "Rocky ground" end
 if material=="Sand" or material=="Sandstone" then return "Dry ground" end
 return "Open ground"
end
function E.isForage(material)
 return material=="Grass" or material=="LeafyGrass"
end
-- Each observation is local. Distances are nil when nothing is known nearby.
function E.decide(kind,energy,hydration,previous,o)
 if kind=="Deer" and o.threatDistance and (o.threatDistance<=16 or (previous=="Flee" and o.threatDistance<=23)) then return "Flee" end
 local waterNeed=hydration<64 or ((previous=="SeekWater" or previous=="Drink") and hydration<90)
 if waterNeed then return o.water and "Drink" or "SeekWater" end
 if kind=="Wolf" then
  local hunger=energy<66 or ((previous=="Hunt" or previous=="SeekPrey") and energy<86)
  if hunger then return o.preyDistance and "Hunt" or "SeekPrey" end
  if energy>=86 then return "Rest" end
  return "Patrol"
 end
 local hunger=energy<88 or ((previous=="Graze" or previous=="SeekForage") and energy<96)
 if hunger then return o.forage>=0.5 and "Graze" or "SeekForage" end
 if o.herdDistance and o.herdDistance>10 then return "Herd" end
 if energy>=92 then return "Rest" end
 return "Patrol"
end
function E.metabolism(kind,mode,dt,season)
 local energy=kind=="Wolf" and 0.09 or 0.14
 local hydration=0.07
 if mode=="Hunt" or mode=="Flee" then energy=energy+0.20; hydration=0.15
 elseif mode=="SeekPrey" or mode=="SeekForage" or mode=="SeekWater" or mode=="Herd" or mode=="Patrol" then energy=energy+0.06; hydration=0.10 end
 if season=="Winter" then energy=energy*1.25 elseif season=="Summer" then hydration=hydration*1.30 end
 return energy*dt,hydration*dt
end
function E.stride(mode,speed,dt)
 local factor=mode=="Flee" and 1.40 or mode=="Hunt" and 1.48 or mode=="Herd" and 0.85 or 1
 if mode=="Rest" or mode=="Drink" or mode=="Graze" then return 0 end
 return math.min(10,speed*dt*factor)
end
-- Candidate scores are local approximations; only the adapter decides whether
-- a direct ground step is safe. An unsuitable search never fabricates a resource.
function E.siteScore(mode,o)
 if not o.land or o.rise>18 then return nil end
 local cost=o.distance*0.045+o.rise*0.18
 if mode=="SeekWater" then
  if not o.water then return nil end
  return 25-cost
 elseif mode=="SeekForage" then
  if o.forage<1 then return nil end
  return o.forage*0.35-cost-o.crowd*1.4
 elseif mode=="SeekPrey" then
  if o.preyDistance then return 25-o.preyDistance*0.3-cost end
  return (E.isForage(o.material) and 3 or 0)-cost
 end
 return nil
end
-- No artificial population floor. Conditions only control actual reproduction.
function E.parentReady(kind,energy,hydration)
 if kind=="Deer" then return energy>=74 and hydration>=64 end
 return kind=="Wolf" and energy>=83 and hydration>=65
end
function E.canBreed(kind,energy,hydration,localCount,deerCount,wolfCount)
 if not E.parentReady(kind,energy,hydration) or localCount>=6 then return false end
 if kind=="Wolf" then return deerCount>=6 and deerCount>=2*(wolfCount+1) end
 return true
end
-- Remember a visited drink site only while it remains local. A blocked path
-- invalidates memory and drinking always requires a fresh water observation.
function E.waterGoal(distance,seconds)
 return distance>=3 and distance<=96 and seconds>=0 and seconds<=300
end
function E.breedChance(kind,dt)
 local rate=kind=="Deer" and 0.035 or 0.018
 return 1-math.exp(-rate*dt)
end
-- One prey kill generates at most one finite meal budget. Allocation is based
-- on nearby pack hunger; the caller has already checked contact/visibility.
function E.mealShares(pack)
 local result={}
 local need=0
 for _,p in ipairs(pack) do need=need+math.max(0,100-p.energy) end
 if need<=0 then return result end
 local food=math.min(E.MEAL_ENERGY,need)
 for _,p in ipairs(pack) do result[p.id]=food*math.max(0,100-p.energy)/need end
 return result
end
return E
