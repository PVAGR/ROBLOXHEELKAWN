import unittest
from TEST_HK326 import extract,luau,decisions

class DistrictsAndOffers(unittest.TestCase):
    def test_consequential_offers(self):
        luau(decisions()+"""
local opts={{type='roam',weight=6},{type='chop',weight=4},{type='gardenTend',weight=1},{type='benchCraft',weight=.8,recipe='axe'}}
local reg,offers=exactOffer(opts,p,20)
assert(#offers==2 and offers[1].action=='gardenTend' and offers[2].action=='benchCraft')
table.remove(opts,3)
assert(not Exact.resolve(reg,offers[1].token,exactScope(p),40,exactEligible(opts)))
local _,fallback=exactOffer(opts,p,40)
assert(#fallback==3)
""")
    def test_districts(self):
        luau("local Nature={} local function rgb(a,b,c)return a*65536+b*256+c end\n"+extract("Celestial","Nature.districts={","function Nature.groundPlant")+"""
local sites={{x=0,z=0},{x=-600,z=120},{x=600,z=-250},{x=30,z=960},{x=-190,z=-840}}
local seen={}
for i,q in ipairs(sites) do
 local d,id=Nature.districtAt(sites,q.x+1,q.z-1)
 assert(id==i and not seen[d.petals[1]] and d.flowers+d.fern<1)
 seen[d.petals[1]]=true
end
local check=Nature.patchSpacing()
assert(check(-1,-1) and not check(1,1) and check(6,-1) and check(0,6))
assert(not check(0,6) and Nature.patchSpacing()(0,6))
""")
