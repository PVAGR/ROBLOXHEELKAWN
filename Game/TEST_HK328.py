import unittest
from TEST_HK326 import source, extract, luau, decisions

class View(unittest.TestCase):
    def test_fade(self):
        luau(extract("HeelKawnPresentation","local faded=","local elapsed=")+"""
local p={Parent=true,LocalTransparencyModifier=.3}
fadeStep(p,true,.016)
assert(p.LocalTransparencyModifier>.3 and p.LocalTransparencyModifier<.92)
for i=1,50 do fadeStep(p,true,.016) end
assert(p.LocalTransparencyModifier==.92)
p.LocalTransparencyModifier=.4
fadeStep(p,true,.016)
for i=1,60 do fadeStep(p,false,.016) end
assert(p.LocalTransparencyModifier==.4 and not faded[p])
p.LocalTransparencyModifier=.98
fadeStep(p,true,.016)
assert(p.LocalTransparencyModifier==.98)
""")
    def test_asset_results(self):
        luau("""
local calls=0
local missingMesh,missingSkin=0,0
local device={}
local Players={LocalPlayer={SetAttribute=function(_,k,v)device[k]=v end}}
local checks,failedPlants={},{}
local Enum={AssetFetchStatus={Success=1}}
local task={spawn=function(f)f()end,wait=function()end}
local ContentProvider={PreloadAsync=function(self,list,cb)
 calls+=1
 if calls==2 then cb("rbxassetid://123",1);cb("rbxassetid://456",0)end
end}
local function paint(p,r) p.result=r end
local function fallback(p)p.failed=true end
"""+extract("HeelKawnPresentation","local function check(part)","workspace.DescendantAdded")+"""
local p={Parent={},MeshId="rbxassetid://123",TextureID="rbxassetid://456",IsA=function()return true end,GetAttribute=function()return true end}
check(p);check(p)
assert(calls==2 and p.result.texture and not p.result.geometry)
p.MeshId="rbxassetid://789"
check(p)
assert(calls==4 and p.result.geometry)
assert(device.HKFallbackMeshes==1 and device.HKFallbackTextures==1)
p.MeshId=""
check(p)
assert(p.failed)
""")
