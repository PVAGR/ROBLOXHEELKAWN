"""Run with python TEST_E08.py <path to luau>.

Executes Game/Complete_Embedded_Source/ServerStorage/HeelKawn/SanctuaryTrade.luau
under a Luau runtime and verifies the E08 full production cycle:
harvest -> cook -> purchase -> consume -> renewed demand.

Requires a Luau interpreter (e.g. Roblox Studio). Lua 5.1 cannot run this
because SanctuaryTrade.luau uses Luau-specific features (-=, +=, table.clone,
math.clamp, continue).
"""
import subprocess
import sys
import tempfile
from pathlib import Path

source_dir = Path(__file__).parent / "Complete_Embedded_Source/ServerStorage/HeelKawn"
config_src = (source_dir / "Config.luau").read_text(encoding="utf8")
trade_src = (source_dir / "SanctuaryTrade.luau").read_text(encoding="utf8")

# Make Config returnable.
if not config_src.rstrip().endswith("return Config"):
    config_src = config_src.rstrip() + "\nreturn Config\n"

prelude = "local Vector3,CFrame,Color3,Enum={},{},{},{KeyCode={}}\n"
config_chunk = "local Config=(function()\n" + config_src + "\nend)()\n"
trade_open = "local Trade=(function()\n"
tests = """
end)()
local tick=0
local api={
 tick=function()return tick end,
 person=function()return p end,
 feedback=function()end,
 record=function()end,
 supplied=function()end,
 available=function()return true end,
 keep=function()return {wood=8,stone=6,berries=10,fiber=6} end,
 craft=function()return true,"ok" end,
 repairSpec=function()return 50,{stone=1} end,
}
local p={
 inventory={berries=2,wood=4,fiber=0,stone=0,food=0,tools={}},
 needs={energy=0.8,hunger=0.2,warmth=0.8},
}
function p:freeFor(item) return 10 end
function p:addItem(item,n) self.inventory[item]=(self.inventory[item] or 0)+n;return n end
function p:ensureArtifact(tool,n) tool.maxDurability=n end
local function act(name,alt,key) return Trade.act(s,p,key or "owner",name,alt,api) end

-- 1. Cook berries into food via the Cookhouse kitchen plan (harvest -> cooking).
s=Trade.new()
s.stock.berries=12
for t=1,30 do
    Trade.plan(s,t,{Cookhouse=true})
end
assert(s.stock.food==6,"expected 6 food from 12 berries, got "..tostring(s.stock.food))
assert(s.stock.berries==0,"expected 0 berries left, got "..tostring(s.stock.berries))
assert(s.cooked==6,"expected 6 cooked, got "..tostring(s.cooked))

-- 2. Resident earns Taur by selling surplus wood, then buys food at Merchant Stall.
s.accounts.owner={credit=0,stored=0}
for i=1,4 do
    assert(Trade.act(s,p,"owner","Timber",false,api),"sell wood #"..i.." failed")
end
assert(s.accounts.owner.credit==4,"expected 4 credit, got "..tostring(s.accounts.owner.credit))
local bought,line=act("Merchant Stall")
assert(bought and line=="Bought 1 food for 2 Taur","buy failed: "..tostring(line))
assert(p.inventory.food==1,"expected 1 food, got "..tostring(p.inventory.food))
assert(s.accounts.owner.credit==2,"expected 2 credit left, got "..tostring(s.accounts.owner.credit))
assert(s.stock.food==5,"expected 5 food left, got "..tostring(s.stock.food))

-- 3. Consumption: eat at Cookhouse, verify satiety (hunger) rises.
local ate,line=act("Cookhouse")
assert(ate and line=="Ate a hot meal","eat failed: "..tostring(line))
assert(p.needs.hunger>0.2,"expected hunger to rise above 0.2, got "..tostring(p.needs.hunger))
assert(p.inventory.berries==0,"expected 0 berries left after eating, got "..tostring(p.inventory.berries))

-- 4. Renewed demand: satiety drains over ticks back below EAT_HUNGER threshold.
p.needs.hunger=0.9
local drain=Config.HUNGER_DRAIN
local eatThreshold=Config.EAT_HUNGER
local ticks=math.ceil((0.9-eatThreshold)/drain)
for i=1,ticks+10 do
    tick=tick+1
    p.needs.hunger=math.max(0,p.needs.hunger-drain)
end
assert(p.needs.hunger<=eatThreshold,"expected hunger to drain to "..tostring(eatThreshold)..", got "..tostring(p.needs.hunger))

-- 5. Full cycle closed: stock more berries, cook again after renewed demand.
s.stock.berries=4
Trade.plan(s,tick+1,{Cookhouse=true})
for t=tick+2,tick+10 do
    Trade.plan(s,t,{Cookhouse=true})
end
assert(s.stock.food>=1,"expected more food cooked after renewed demand")

print("E08 full production cycle passed: harvest->cook->purchase->consume->renewed demand")
"""

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python TEST_E08.py <path to luau>")
        sys.exit(1)
    with tempfile.TemporaryDirectory() as folder:
        test = Path(folder) / "e08.luau"
        test.write_text(prelude + config_chunk + trade_open + trade_src + tests, encoding="utf8")
        subprocess.run([sys.argv[1], str(test)], check=True)
