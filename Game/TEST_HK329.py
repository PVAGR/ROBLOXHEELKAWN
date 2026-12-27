import unittest
from TEST_HK326 import source, extract, luau, decisions

class Settlement(unittest.TestCase):
    def test_depot(self):
        luau("""
local L,S={},{}
local pool={food=8,wood=500,stone=500}
local h={labor=24,directive={action="depot",worker="a",expires=100,lease=35}}
local function store(i)return pool end
local function district(i)return h end
local a={identityKey="a",alive=true,inventory={wood=3,stone=2}}
local b={identityKey="b",alive=true,inventory={wood=30,stone=50}}
local t={life=L,index=function()return 1 end,R={census=function()return {a,b}end}}
""" + extract('VillageLife','local function live(a,tick)','function L.signed')+"""
local function order()return nil end
local priorities={}
"""+extract('Stewardship','local stockActions=', '-- R6 clothing')+"""
local plan=L.supplyPlan(1,15)
assert(plan.carried and plan.woodGap==3 and plan.stoneGap==0)
local choices={{type='chop',weight=1},{type='deliver',weight=1}}
S.bias(b,choices,15,'Spring')
assert(choices[1].weight==1 and choices[2].weight==1)
S.bias(a,choices,15,'Spring')
assert(choices[1].weight>1 and choices[2].weight==1)
assert(L.supplyPlan(1,40).woodGap==6)
h.depot=true
assert(L.supplyPlan(1,45).job=="")
""")
    def test_ecology(self):
        luau("local E=(function()\n"+source("WildlifeEcology")+"""
end)()
assert(E.canBreed("Deer",80,65,2,4,1))
assert(not E.canBreed("Deer",80,65,6,4,1))
assert(not E.canBreed("Wolf",80,65,1,8,1))
assert(not E.canBreed("Wolf",90,90,1,4,1))
assert(E.waterGoal(35,140) and not E.waterGoal(35,301) and not E.waterGoal(100,1))
assert(E.decide("Deer",80,30,nil,{water=false})=="SeekWater")
""")
    def test_petitions(self):
        luau("""
local h={};local a={action="well",at=0}
local pool={wood=2,stone=1,food=3}
local function store()return pool end
local function mandate()return a end
local function built()return false end
local function note()end
local t={title=function()return "Town" end,R={census=function()return {} end}}
""" + extract("VillageLife","local function workCost","local function built")+extract("VillageLife","local function shortage","function L.give")+"""
shortage(1,h,180)
assert(not h.petition)
shortage(1,h,240)
assert(h.petition.kind=="stone")
pool.stone=2
shortage(1,h,300)
assert(h.petition.closed)
""")
