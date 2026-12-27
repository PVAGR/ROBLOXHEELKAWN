import unittest
from TEST_HK326 import source,extract,luau

class Guidance(unittest.TestCase):
    def mind(self,s):
        luau("local M={}\n"+extract("ResidentMind","local pending=","-- The record of a speech")+"""
local mem={}
local p={identityKey="a",alive=true,model={},inventory={},needs={warmth=1,energy=1,hunger=1},freeFor=function()return 3 end,sparkState=function()return mem end}
local mine={type="mine",weight=.85}
local a={mine,{type="roam",weight=1}}
local plan={stoneGap=2}
M.interest(p,"mine",50)
"""+s)
    def test_ledger(self):
        self.mind("""
assert(M.reconsider(p,a,52,plan)==mine and mine.weight>1)
assert(not M.hasInterest(p) and M.adviceCounts.changed==1)
local t={type="mine"}
M.markInterest(p,t,mine)
M.begin(p,t,"mine",nil,54,false)
M.finish(p,t,"mine",true,57)
M.finish(p,t,"mine",true,58)
assert(M.adviceCounts.results==1 and M.adviceCounts.success==1 and mem.genesis.torres.mentored==0)
""")
    def test_guard(self):
        self.mind("""
p.inventory.stone=2
assert(not M.reconsider(p,a,51,plan))
p.inventory.stone=0
assert(not M.reconsider(p,{mine,mine},55,plan))
p.needs.hunger=.3
assert(not M.reconsider(p,a,59,plan))
p.needs.hunger=1
p.controlEpoch=1
assert(not M.reconsider(p,a,60,plan) and not M.hasInterest(p))
M.interest(p,"mine",66)
assert(not M.reconsider(p,a,157,plan) and mine.weight==.85)
""")
    def test_investigation(self):
        luau(extract("Amarith","local function compareSamples","local function investigate")+"""
local a={place="Hall",run="1",tick=12,food=4,wood=1,workingWell=1}
local b={place="Hall",run="1",tick=72,food=2,wood=4}
local r=compareSamples(a,b)
assert(r:find("food -2",1,true) and r:find("wood +3",1,true) and not r:find("Well"))
b.run="2"
assert(compareSamples(a,b):find("different sessions"))
""")
