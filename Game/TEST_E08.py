"""Run python TEST_E08.py <luau executable>. Headless economy integration check.

Uses production inventory, harvest, trade, satiety and meal logic. Bush values
and station arrivals are fixtures. Studio still owns navigation and scheduling.
"""
import subprocess
import sys
import tempfile
from pathlib import Path

source = Path(__file__).parent / "Complete_Embedded_Source"
modules = source / "ServerStorage/HeelKawn"
world = (source / "ServerScriptService/HeelKawnWorld.luau").read_text(encoding="utf8")
person = (modules / "Person.luau").read_text(encoding="utf8")


def section(text, start, end):
    offset = text.index(start)
    return text[offset:text.index(end, offset)]


def module(name):
    body = (modules / (name + ".luau")).read_text(encoding="utf8")
    return "local " + name + "=(function()\n" + body + "\nend)()\n"


chunks = [
    """
local Vector3,CFrame,Color3,Enum={new=vector.create},{},{fromRGB=vector.create},{KeyCode={},Material={}}
local Person={}
local Survival={count=function() end,captureEating=function() return nil end}
""",
    module("Config"),
    module("SanctuaryTrade"),
    section(person, "local stackLimits=", "-- Individual tools"),
    section(world, "function Survival.harvestBush(", "function doForage("),
    section(world, "local function playerEat(", "local function playerRestore("),
    """
local Trade=SanctuaryTrade
local s=Trade.new()
local tick=0
local api={tick=function() return tick end}
local function resident(id,hunger,wood)
 return setmetatable({key="resident:"..id,inventory={berries=0,food=0,wood=wood},
  needs={energy=.7,hunger=hunger,warmth=.8}}, {__index=Person})
end
local buyer=resident("buyer",.3,12)
local grower=resident("grower",.9,0)
local bush={Berries={Value=6}}
local function wants(p,name,pledged)
 return Trade.interest(s,api,p,{name=name},s.accounts[p.key],{berries=pledged or 0,wood=8})
end
local function visit(p,name)
 assert(wants(p,name),"no demand for "..name)
 assert(Trade.act(s,p,p.key,name,false,api))
end
local function advance(n,staffed)
 for _=1,n do
  tick+=1
  if tick%2==0 then Trade.plan(s,tick,{Cookhouse=staffed}) end
  buyer.needs.hunger=math.max(0,buyer.needs.hunger-Config.HUNGER_DRAIN)
 end
end
local function supply(count)
 assert(Trade.seekBerries(s,grower,s.accounts[grower.key],{}))
 assert(Survival.harvestBush(grower,bush,"berries",count)==count)
 assert(grower.inventory.berries==4 and not Trade.seekBerries(s,grower,s.accounts[grower.key],{}))
 assert(not wants(grower,"Berries",2),"pledged stock was offered")
 visit(grower,"Berries")
 advance(24,true)
 visit(grower,"Berries")
 assert(grower.inventory.berries==2 and not wants(grower,"Berries"))
 assert(s.stock.berries==2 and s.stock.food==0)
 advance(5,false)
 assert(s.stock.berries==2 and s.stock.food==0,"unattended cooking")
 advance(10,true)
 assert(s.stock.food==1 and s.stock.berries==0)
end
local function eat()
 assert(buyer.needs.hunger<Config.EAT_HUNGER and buyer.inventory.food==1)
 local before=buyer.needs.hunger
 assert(Survival.carriedEdible(buyer)=="food")
 assert(Survival.playerEat(buyer,"food"))
 assert(buyer.inventory.food==0 and buyer.inventory.berries==0)
 assert(buyer.needs.hunger==math.min(1,before+Config.MEAL_HUNGER_GAIN))
 assert(not Survival.playerEat(buyer,"food"))
end
assert(not wants(buyer,"Merchant Stall"))
for _=1,4 do visit(buyer,"Timber");advance(24,true) end
assert(buyer.inventory.wood==8 and s.accounts[buyer.key].credit==4)
supply(4)
assert(bush.Berries.Value==2)
visit(buyer,"Merchant Stall")
assert(s.stock.food==0 and s.accounts[buyer.key].credit==2)
eat()
advance(24,true)
supply(2)
assert(bush.Berries.Value==0 and Survival.harvestBush(grower,bush,"berries",2)==0)
assert(not wants(buyer,"Merchant Stall"),"full resident tried to buy")
for _=1,math.ceil(1/Config.HUNGER_DRAIN) do
 if wants(buyer,"Merchant Stall") then break end
 advance(1,true)
end
visit(buyer,"Merchant Stall")
assert(buyer.needs.hunger>=Config.EAT_HUNGER and not wants(buyer,"Merchant Stall"))
advance(math.ceil((buyer.needs.hunger-Config.EAT_HUNGER)/Config.HUNGER_DRAIN)+1,true)
eat()
local audit=Trade.audit(s,tick)
assert(audit.discrepancies==0 and audit.spent==4 and audit.issued==8)
assert(s.cooked==2 and s.stock.food==0 and s.stock.berries==0)
assert(s.accounts[buyer.key].credit==0 and s.accounts[grower.key].credit==4)
print("E08 passed: two harvests, deliveries, cooked meals, paid purchases and meals eaten")
""",
]

if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("Usage: python TEST_E08.py <luau executable>")
    with tempfile.TemporaryDirectory() as folder:
        test = Path(folder) / "e08.luau"
        test.write_text("\n".join(chunks), encoding="utf8")
        subprocess.run([sys.argv[1], str(test)], check=True)
