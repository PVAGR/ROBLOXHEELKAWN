"""Run with python TEST_SANCTUARY.py <path to luau>."""
import subprocess
import sys
import tempfile
from pathlib import Path

source = Path(__file__).parent / "Complete_Embedded_Source/ServerStorage/HeelKawn/SanctuaryTrade.luau"
prelude = "local Vector3,CFrame,Color3={},{},{}\nlocal Trade=(function()\n"
tests = """
end)()
local s=Trade.new()
local tick=0
local api={tick=function()return tick end,repairSpec=function()return 50,{stone=1} end}
local p={inventory={berries=6,wood=6,fiber=1,stone=1,tools={{type="woodPickaxe",durability=2}}},needs={energy=.4,hunger=.4,warmth=.4}}
function p:freeFor(item) return self.full and 0 or 10 end
function p:addItem(item,n) self.inventory[item]+=n;return n end
function p:ensureArtifact(tool,n) tool.maxDurability=n end
local hum={Health=60,MaxHealth=100}
p.model={FindFirstChildOfClass=function()return hum end}
local function act(name,alt,key) return Trade.act(s,p,key or "owner",name,alt,api) end
assert(Trade.coins(1)=="1 Taur" and Trade.coins(12)=="12 Taur")
local legacy=Trade.new()
legacy.accounts.old={credit=17,stored=3}
legacy.stock.stone=1
local oldPack={inventory={},freeFor=p.freeFor}
local bought,receipt=Trade.act(legacy,oldPack,"old","Stone",true,api)
assert(bought and receipt=="Bought 1 stone for 1 Taur")
assert(legacy.accounts.old.credit==16 and legacy.accounts.old.stored==3)
local sold,sale=Trade.act(legacy,oldPack,"old","Stone",false,api)
assert(sold and sale=="Sold 1 stone for 1 Taur" and legacy.accounts.old.credit==17)
assert(not act("Timber",true))
assert(act("Berries") and act("Berries"))
Trade.plan(s,8)
assert(s.stock.food==1 and s.stock.berries==0)
p.full=true
assert(not act("Merchant Stall") and s.accounts.owner.credit==2 and s.stock.food==1)
p.full=false
assert(act("Merchant Stall") and s.accounts.owner.credit==0 and p.inventory.food==1)
assert(act("Storage Shelter") and not act("Storage Shelter",true,"other"))
assert(act("Storage Shelter",true) and p.inventory.wood==6)
assert(act("Timber") and act("Timber") and act("Timber"))
Trade.plan(s,12)
tick=36
assert(act("Auction House") and p.inventory.wood==5 and s.accounts.owner.credit==1)
assert(not act("Auction House"))
assert(act("Timber",true) and p.inventory.wood==6)
assert(act("Healing Sanctuary") and hum.Health==85 and p.inventory.fiber==0)
assert(not act("Healing Sanctuary"))
assert(act("Sleeping Lodge") and p.needs.energy>.8)
assert(act("Cookhouse") and p.needs.hunger>.9)
assert(act("Smithy") and p.inventory.tools[1].durability==50 and p.inventory.stone==0)
assert(not act("Smithy"))
local wallet=Trade.wallet(legacy,"old",true)
assert(wallet.balance==17 and wallet.stored==3 and #wallet.receipts==2)
assert(wallet.receipts[1].delta==1 and wallet.receipts[2].goods=="+1 stone")
assert(Trade.wallet(legacy,"other",true).receipts==nil)
assert(Trade.wallet(legacy,"old",false).receipts==nil)
assert(not Trade.act(legacy,oldPack,"old","Timber",true,api))
assert(#wallet.receipts==2)
for i=1,12 do
 tick+=1
 assert(Trade.act(legacy,oldPack,"old","Stone",true,api))
 assert(Trade.act(legacy,oldPack,"old","Stone",false,api))
end
assert(#wallet.receipts==20 and wallet.receipts[1].tick==tick and wallet.receipts[20].tick==tick-9)
print("Sanctuary transactions and private receipts passed")
"""
if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as folder:
        test = Path(folder) / "trade.luau"
        test.write_text(prelude + source.read_text(encoding="utf8") + tests,encoding="utf8")
        subprocess.run([sys.argv[1], str(test)],check=True)
