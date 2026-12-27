from pathlib import Path
P=Path(__file__).resolve().parent;R=P/'Complete_Embedded_Source';W=R/'ServerScriptService/HeelKawnWorld.luau';B=R/'ServerStorage/HeelKawn/CreatorBoard.luau';S=R/'ServerStorage/HeelKawn/Person.luau'
s=W.read_text()
def replace(a,b):
 global s
 assert s.count(a)==1,a;s=s.replace(a,b)
# Shared observation helpers. Non-authoritative; call in protected measurement boundaries.
replace('function Survival.repair(person,id,expected,componentId)', '''function Survival.experienceScope(p)
 if not p or not p.alive or not p.model or type(p.identityKey)~="string" or p.identityKey=="" then return nil end
 return {actor=p.identityKey,body=p.model,bodyEpoch=p.bodyEpoch or 0,controlEpoch=p.controlEpoch or 0}
end
function Survival.experienceScopeMatches(p,b)
 return b and p.alive and p.identityKey==b.actor and p.model==b.body and (p.bodyEpoch or 0)==b.bodyEpoch and (p.controlEpoch or 0)==b.controlEpoch
end
function Survival.experienceSequence()
 Survival.experienceSequenceValue=(Survival.experienceSequenceValue or 0)+1
 return Survival.experienceSequenceValue
end
function Survival.experienceEmit(p,kind,d)
 d.sequence=Survival.experienceSequence()
 p:sparkEvent(simTick,kind,d)
 Survival.count(kind)
end
function Survival.captureRepairMeasurement(p,t,bench,cost)
 local b=Survival.experienceScope(p); if not b or type(t.id)~="string" or t.id=="" then return nil end
 b.artifact=t.id;b.toolType=t.type;b.durability=t.durability;b.max=t.maxDurability;b.repairs=t.repairs;b.energy=p.needs.energy;b.component=bench.id;b.incarnation=bench.incarnation;b.before={};b.paid={}
 for k,n in pairs(cost) do b.before[k]=p.inventory[k];b.paid[k]=n end
 return b
end
function Survival.recordRepairMeasurement(p,t,bench,b)
 if not Survival.experienceScopeMatches(p,b) or t.id~=b.artifact or t.type~=b.toolType or bench.id~=b.component or bench.incarnation~=b.incarnation or t.maxDurability~=b.max or t.durability~=b.max or t.durability<=b.durability or t.repairs~=b.repairs+1 then return end
 local count=0;for _,v in ipairs(p.inventory.tools or {}) do if v.id==t.id then count+=1;if v~=t then return end end end;if count~=1 then return end
 local after={};for k,n in pairs(b.paid) do after[k]=p.inventory[k];if b.before[k]-after[k]~=n then return end end
 if math.abs(b.energy-p.needs.energy-.025)>1e-8 then return end
 Survival.experienceEmit(p,"physicalRepairObserved",{artifact=b.artifact,toolType=b.toolType,component=b.component,incarnation=b.incarnation,bodyEpoch=b.bodyEpoch,controlEpoch=b.controlEpoch,before=b.before,after=after,paid=b.paid,durabilityBefore=b.durability,durabilityAfter=t.durability,maxDurability=b.max,repairsBefore=b.repairs,repairsAfter=t.repairs,energyBefore=b.energy,energyAfter=p.needs.energy})
end
function Survival.repair(person,id,expected,componentId)''')
replace(' for k,n in pairs(cost) do inv[k]-=n end\n person.needs.energy=math.max(0,person.needs.energy-.025)\n tool.durability=max;', ''' local measured,before=pcall(Survival.captureRepairMeasurement,person,tool,bench,cost)
 if not measured then before=nil;Survival.count("physicalMeasurementErrors") end
 for k,n in pairs(cost) do inv[k]-=n end
 person.needs.energy=math.max(0,person.needs.energy-.025)
 tool.durability=max;''')
replace(' Survival.count("toolsRepaired")\n LandWorks.record' if ' Survival.count("toolsRepaired")\n LandWorks.record' in s else '; Survival.count("toolsRepaired")\n LandWorks.record', '''; Survival.count("toolsRepaired")
 if before and not pcall(Survival.recordRepairMeasurement,person,tool,bench,before) then Survival.count("physicalMeasurementErrors") end
 LandWorks.record''')
replace('function Survival.give(person,target,item,amount,row)', '''-- Exact paired membership, with agreed food only for an artisan transaction.
function Survival.transferToolCount(p,id,kind)
 local count=0;for _,t in ipairs(p.inventory.tools or {}) do if t.id==id then if t.type~=kind then return nil end;count+=1 end end
 return count
end
function Survival.capturePersonTool(a,b,payload,method,payment)
 if a==b or a.inventory==b.inventory or a.inventory.tools==b.inventory.tools then return nil end
 local x,y=Survival.experienceScope(a),Survival.experienceScope(b);local t=payload.artifact
 if not x or not y or x.actor==y.actor or type(t)~="table" or type(t.id)~="string" or t.id=="" or type(t.type)~="string" or payload.item~="tool:"..t.type or payload.amount~=1 then return nil end
 if Survival.transferToolCount(a,t.id,t.type)~=1 or Survival.transferToolCount(b,t.id,t.type)~=0 then return nil end
 if not Survival.stockQuantity(payment) then return nil end
 local af,bf=a.inventory.food or 0,b.inventory.food or 0
 if payment>0 and (not Survival.stockQuantity(af) or not Survival.stockQuantity(bf)) then return nil end
 return {a=x,b=y,artifact=t.id,toolType=t.type,method=method,payment=payment,af=af,bf=bf}
end
function Survival.recordPersonTool(a,b,s,amount)
 if not s or amount~=1 or not Survival.experienceScopeMatches(a,s.a) or not Survival.experienceScopeMatches(b,s.b) or Survival.transferToolCount(a,s.artifact,s.toolType)~=0 or Survival.transferToolCount(b,s.artifact,s.toolType)~=1 then return end
 if s.payment>0 and ((a.inventory.food or 0)-s.af~=s.payment or s.bf-(b.inventory.food or 0)~=s.payment) then return end
 local sequence=Survival.experienceSequence()
 for _,row in ipairs({{actor=a,scope=s.a,peer=s.b.actor,direction="give",before=1,after=0},{actor=b,scope=s.b,peer=s.a.actor,direction="receive",before=0,after=1}}) do
  -- Independent best-effort local histories; one failure cannot erase the other's observation.
  local ok=pcall(function() row.actor:sparkEvent(simTick,"physicalPersonToolObserved",{sequence=sequence,artifact=s.artifact,toolType=s.toolType,method=s.method,peer=row.peer,direction=row.direction,carriedBefore=row.before,carriedAfter=row.after,pairedDelta=row.before-row.after,paymentFood=s.payment,bodyEpoch=row.scope.bodyEpoch,controlEpoch=row.scope.controlEpoch}) end)
  if ok then Survival.count("physicalPersonToolObserved") else Survival.count("physicalMeasurementErrors") end
 end
end
function Survival.give(person,target,item,amount,row)''')
replace(' local n=Survival.acceptPayload(recipient,p); if n<1 then return false,"Recipient has no space; item retained" end', ''' local measured,before=pcall(Survival.capturePersonTool,person,recipient,p,"direct_gift",0)
 if not measured then before=nil;Survival.count("physicalMeasurementErrors") end
 local n=Survival.acceptPayload(recipient,p); if n<1 then return false,"Recipient has no space; item retained" end''')
replace(' p.amount=n; Survival.takePayload(person,p,index); Survival.count("gifts")', ''' p.amount=n; Survival.takePayload(person,p,index); Survival.count("gifts")
 if before and not pcall(Survival.recordPersonTool,person,recipient,before,n) then Survival.count("physicalMeasurementErrors") end''')
replace(' local payment=order.paymentFood or 0\n if payment>0 then', ''' local payment=order.paymentFood or 0
 local measured,before=pcall(Survival.capturePersonTool,provider,requester,p,"artisan_delivery",payment)
 if not measured then before=nil;Survival.count("physicalMeasurementErrors") end
 if payment>0 then''')
replace(' -- Commit both sides before publishing history; a callback failure cannot replay delivery.', ''' if before and not pcall(Survival.recordPersonTool,provider,requester,before,1) then Survival.count("physicalMeasurementErrors") end
 -- Commit both sides before publishing history; a callback failure cannot replay delivery.''')
replace('local function playerEat(person,item)', '''function Survival.captureEating(p,item,source,quantity)
 local b=Survival.experienceScope(p);if not b then return nil end
 b.item=item;b.source=source;b.quantity=quantity;b.hunger=p.needs.hunger;b.energy=p.needs.energy
 return b
end
function Survival.recordEating(p,b,quantity)
 if not Survival.experienceScopeMatches(p,b) or not Survival.stockQuantity(b.quantity) or not Survival.stockQuantity(quantity) or b.quantity-quantity~=1 then return end
 local h,e=p.needs.hunger,p.needs.energy
 local hg,eg=.35,.08
 if b.source=="carried" and b.item=="food" then hg,eg=Config.MEAL_HUNGER_GAIN,Config.MEAL_ENERGY_GAIN end
 for _,n in ipairs({b.hunger,b.energy,h,e}) do if type(n)~="number" or n~=n or n<0 or n>1 then return end end
 if math.abs(h-math.min(1,b.hunger+hg))>1e-8 or math.abs(e-math.min(1,b.energy+eg))>1e-8 then return end
 Survival.experienceEmit(p,"physicalEatingObserved",{item=b.item,source=b.source,amount=1,inputBefore=b.quantity,inputAfter=quantity,hungerBefore=b.hunger,hungerAfter=h,energyBefore=b.energy,energyAfter=e,bodyEpoch=b.bodyEpoch,controlEpoch=b.controlEpoch})
end
local function playerEat(person,item)''')
replace(' inv[item]-=1\n person.needs.hunger=math.min(1,person.needs.hunger+(item=="food"', ''' local measured,before=pcall(Survival.captureEating,person,item,"carried",quantity)
 if not measured then before=nil;Survival.count("physicalMeasurementErrors") end
 inv[item]-=1
 person.needs.hunger=math.min(1,person.needs.hunger+(item=="food"''')
replace(' Survival.count("foodEnergyRecoveries"); Survival.count(item=="food"', ''' if before and not pcall(Survival.recordEating,person,before,inv[item]) then Survival.count("physicalMeasurementErrors") end
 Survival.count("foodEnergyRecoveries"); Survival.count(item=="food"''')
replace(' pool.food=amount-1\n p.needs.hunger=math.min(1,p.needs.hunger+0.35)', ''' local measured,before=pcall(Survival.captureEating,p,"food","shared_stock",amount)
 if not measured then before=nil;Survival.count("physicalMeasurementErrors") end
 pool.food=amount-1
 p.needs.hunger=math.min(1,p.needs.hunger+0.35)''')
replace(' p.needs.energy=math.min(1,p.needs.energy+0.08)\n Survival.finishSharedFoodTask(p,false)', ''' p.needs.energy=math.min(1,p.needs.energy+0.08)
 if before and not pcall(Survival.recordEating,p,before,pool.food) then Survival.count("physicalMeasurementErrors") end
 Survival.finishSharedFoodTask(p,false)''')
replace('                b.Berries.Value-=1\n                person.needs.hunger=', '''                local measured,before=pcall(Survival.captureEating,person,berryItem,"berry_source",b.Berries.Value)
                if not measured then before=nil;Survival.count("physicalMeasurementErrors") end
                b.Berries.Value-=1
                person.needs.hunger=''')
replace('                person.needs.energy=math.min(1,person.needs.energy+0.08)\n                local q=b.Position;', '''                person.needs.energy=math.min(1,person.needs.energy+0.08)
                if before and not pcall(Survival.recordEating,person,before,b.Berries.Value) then Survival.count("physicalMeasurementErrors") end
                local q=b.Position;''')
W.write_text(s)
for path in (B,S):
 s=path.read_text().replace("or r.kind=='physicalPileToolObserved')", "or r.kind=='physicalPileToolObserved' or r.kind=='physicalPersonToolObserved' or r.kind=='physicalRepairObserved' or r.kind=='physicalEatingObserved')").replace("or kind=='physicalPileToolObserved')", "or kind=='physicalPileToolObserved' or kind=='physicalPersonToolObserved' or kind=='physicalRepairObserved' or kind=='physicalEatingObserved')").replace('or r.kind=="physicalPileToolObserved" then','or r.kind=="physicalPileToolObserved" or r.kind=="physicalPersonToolObserved" or r.kind=="physicalRepairObserved" or r.kind=="physicalEatingObserved" then');path.write_text(s)
for dst,src in [('host_candidate/HeelKawnWorld.luau',W),('host_candidate/CreatorBoard.luau',B),('CreatorBoard.luau',B)]: (P/dst).write_bytes(src.read_bytes())
