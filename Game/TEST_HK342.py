import unittest
from TEST_HK326 import source,extract,luau

class FieldWork(unittest.TestCase):
    def test_dusk(self):
        luau("""
local phase=.72
local EnvironmentAlignment={getDayPhase=function()return phase end}
local Survival={lights={},night=function()return false end}
local simTick=500
local q={count=4,tick=490}
local Person={Reason={state=function()return {lightNeed=q} end}}
local p={model={PrimaryPart={Position={}}},needs={energy=1,hunger=1},inventory={wood=3},lastLightWork=498,freeFor=function()return 1 end}
"""+extract("HeelKawnWorld","function Survival.lightDesires"," local anchor=remembered")+"end"+"""
local function plan()
 local d={}
 Survival.lightDesires(p,d,{curiosity=.5,industriousness=.4})
 return d[1] and d[1].type
end
assert(plan()=="craftLight" and p.inventory.wood==3)
p.inventory.torch=1
assert(plan()=="equipLight")
p.inventory.torchEquipped=true
assert(not plan())
p.inventory.torchEquipped=false
phase=.48
assert(not plan())
phase=.71
q.count=0
assert(not plan())
""")
    def test_tree_growth(self):
        luau("""
local LandWorks={}
"""+extract("HeelKawnWorld","function LandWorks.resizeTree","function LandWorks.spawnTree")+"""
local node={SetAttribute=function(self,k,v) self[k]=v end}
local leaf={Parent=true}
local r={part=node,age=0,visuals={{part=leaf,size=2,offset=3}},base=5}
LandWorks.resizeTree(r)
assert(leaf.Size<1 and node.TreeAgeTicks==0)
r.age=400
LandWorks.resizeTree(r)
assert(math.abs(leaf.Size-3.2)<.001 and math.abs(leaf.Position-9.8)<.001)
""")
