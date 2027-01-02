"""Run with python TEST_E10.py <path to luau>.

Tests E10: Audit coin issuance, spending, stock, loss and ownership across a
long run. Distinguishes sanctuary attendants from independent citizens.

Exercises SanctuaryTrade.Trade.audit() over many buy/sell cycles and verifies
no discrepancies, correct resident vs player Taur separation, and bounded
receipt history.
"""
import subprocess
import sys
import tempfile
from pathlib import Path

source_dir = Path(__file__).parent / "Complete_Embedded_Source/ServerStorage/HeelKawn"
config_src = (source_dir / "Config.luau").read_text(encoding="utf8")
trade_src = (source_dir / "SanctuaryTrade.luau").read_text(encoding="utf8")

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
local function act(state,p,key,name,alt)
 return Trade.act(state,p,key,name,alt,api)
end

-- Seed the sanctuary with stock and a resident account with credit.
local s=Trade.new()
s.stock.wood=50;s.stock.stone=50;s.stock.berries=50;s.stock.fiber=50;s.stock.food=20
s.accounts.owner={credit=10,stored=0}
s.accounts["resident:alice"]={credit=5,stored=0}
s.accounts["resident:bob"]={credit=0,stored=0}

local p={
 inventory={berries=10,wood=10,fiber=0,stone=0,food=0,tools={}},
 needs={energy=0.8,hunger=0.8,warmth=0.8},
}
function p:freeFor(item) return 10 end
function p:addItem(item,n) self.inventory[item]=(self.inventory[item] or 0)+n;return n end
function p:ensureArtifact(tool,n) tool.maxDurability=n end

-- Long run: alternate buying and selling for both player and resident.
for i=1,25 do
 tick=tick+1
 -- Player (owner) sells wood, buys food.
 act(s,p,"owner","Timber",false)
 act(s,p,"owner","Merchant Stall",true)
 -- Resident alice sells berries, buys food.
 local pa={inventory={berries=10,wood=0,fiber=0,stone=0,food=0,tools={}},
           needs={energy=0.8,hunger=0.8,warmth=0.8}}
 function pa:freeFor(item) return 10 end
 function pa:addItem(item,n) self.inventory[item]=(self.inventory[item] or 0)+n;return n end
 function pa:ensureArtifact(tool,n) tool.maxDurability=n end
 act(s,pa,"resident:alice","Berries",false)
 act(s,pa,"resident:alice","Merchant Stall",true)
 -- Resident bob sells stone, has no credit to buy.
 local pb={inventory={berries=0,wood=0,fiber=0,stone=10,food=0,tools={}},
           needs={energy=0.8,hunger=0.8,warmth=0.8}}
 function pb:freeFor(item) return 10 end
 function pb:addItem(item,n) self.inventory[item]=(self.inventory[item] or 0)+n;return n end
 function pb:ensureArtifact(tool,n) tool.maxDurability=n end
 act(s,pb,"resident:bob","Stone",false)
end

-- Audit: no discrepancies expected.
local b=Trade.audit(s,tick)
assert(b.mismatch=="","Expected no audit discrepancy, got: "..tostring(b.mismatch))
assert(b.discrepancies==0,"Expected 0 discrepancies, got "..tostring(b.discrepancies))
-- Resident vs player Taur separation.
assert(b.last.residents==5,"Expected resident Taur=5, got "..tostring(b.last.residents))
assert(b.last.players==10,"Expected player Taur=10, got "..tostring(b.last.players))
-- Stock should be conserved (sales add to stock, purchases remove).
assert(s.stock.wood==25,"Expected wood=25, got "..tostring(s.stock.wood))
assert(s.stock.stone==40,"Expected stone=40, got "..tostring(s.stock.stone))
assert(s.stock.berries==25,"Expected berries=25, got "..tostring(s.stock.berries))
assert(s.stock.food==0,"Expected food=0, got "..tostring(s.stock.food))

-- Verify receipt history is bounded at 20 per account.
assert(#s.accounts.owner.receipts==20,"Expected 20 receipts, got "..tostring(#s.accounts.owner.receipts))
assert(#s.accounts["resident:alice"].receipts==20,"Expected 20 receipts, got "..tostring(#s.accounts["resident:alice"].receipts))

-- Audit after a simulated loss: remove wood from stock without recording.
s.stock.wood=s.stock.wood-5
local b2=Trade.audit(s,tick+1)
assert(b2.mismatch~="","Expected audit discrepancy after stock loss")
assert(b2.discrepancies==1,"Expected 1 discrepancy, got "..tostring(b2.discrepancies))
assert(b2.lastFault.change:find("wood %-5"),"Expected wood -5 in fault, got "..tostring(b2.lastFault.change))

print("E10 coin audit passed: no discrepancy in steady state, discrepancy detected on stock loss, resident/player Taur separated, receipts bounded at 20")
"""

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python TEST_E10.py <path to luau>")
        sys.exit(1)
    with tempfile.TemporaryDirectory() as folder:
        test = Path(folder) / "e10.luau"
        test.write_text(prelude + config_chunk + trade_open + trade_src + tests, encoding="utf8")
        subprocess.run([sys.argv[1], str(test)], check=True)
