"""Actual palette and paint functions in Lua 5.4 with mocked Terrain. No Studio."""
import sys,unittest,hashlib,json,base64,struct,collections
from pathlib import Path
root=Path(__file__).resolve().parent
sys.path[:0]=[str(root/'Merge_FirstLight/Tests'),str(root/'Merge_FirstLight/Build')]
from portable import adapt,run
from bake import decompress
H=root/'Complete_Embedded_Source/ServerStorage/HeelKawn'
geo=adapt((H/'WorldGeo.luau').read_text())
strips=adapt((H/'TerrainStrips.luau').read_text())
great=(H/'GreatRange.luau').read_text(encoding='utf8')
boundary=great[great.index('local edge,depth'):great.index('function G.outerHeight(')]
PREFIX='''Enum={Material={Grass=1,Sand=2,LeafyGrass=3,Rock=4,Snow=5,Ground=6,Mud=7,Limestone=8,Air=9,Water=10}}
Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z}end}
Color3={fromRGB=function(...)return {...}end}
Region3={new=function(a,b)return {a=a,b=b}end}
script={Parent={GreatRange={}}}
require=function()
 local G={height=function(x,z,y)return y end}
 '''+boundary+'''
 return G
end
math.clamp=function(x,a,b)return math.max(a,math.min(b,x))end
'''
CODE=PREFIX+'\nlocal G=(function()\n'+geo+'\nend)()\nlocal M=(function()\n'+strips+'\nend)()\nG.init(4401,{worldSize=2400})\n'
class Amarith(unittest.TestCase):
 def test_palette(self):
  run(CODE+'''assert(G.amarithChartSurface(0,-8620,84,.1,6)==1 or G.amarithChartSurface(0,-8620,84,.1,6)==3)
assert(G.amarithChartSurface(0,-8620,210,.1,5)==8)
assert(G.amarithChartSurface(0,-8620,41,.1,6)==2)
assert(G.amarithChartSurface(0,-8620,39,.1,6)==6)
assert(G.amarithChartSurface(6700,0,200,.1,5)==5)
assert(G.amarithChartSurface(0,0,84,.1,6)==6)''')
 def test_focus(self):
  run(CODE+'''for _,q in ipairs(G.getDreamLandmarks())do assert(G.observerFocusAllowed(q.x,500,q.z))end
for _,q in ipairs(G.getCelestialMountains())do assert(G.observerFocusAllowed(q.x,500,q.z))end
assert(G.observerFocusAllowed(0,1200,-11564));assert(G.observerFocusAllowed(0,0,-13000))
assert(G.observerFocusAllowed(0,0,-25528) and not G.observerFocusAllowed(0,0,-25529))
assert(G.observerFocusAllowed(0,0,16364) and not G.observerFocusAllowed(0,0,16365))
assert(not G.observerFocusAllowed(8901,0,-13000))
assert(not G.observerFocusAllowed(0,2501,0));assert(not G.observerFocusAllowed(0/0,0,0));assert(not G.observerFocusAllowed(math.huge,0,0))''')
 def test_paint_transaction(self):
  run(CODE+'''local t={writes=0}
-- Four adjacent columns: unchanged original, excavated cap, filled above,
-- and a different material in the lower cap. Only matching exposed cells paint.
local heights={{20.5,20.5,20.5,20.5}};local old={{6,6,6,6}}
local target=M.surfaceMaterial(G,0,-8620,1,1,1,4,heights,old)
local mat={{{6,6,6,4},{6,9,6,6},{9,9,4,9}}};local occ={{{1,1,1,1},{.5,0,.5,.5},{0,0,1,0}}}
function t:ReadVoxels(r,res) assert(res==4 and r.a.Y==76 and r.b.Y==88);return mat,occ end
function t:WriteVoxels(r,res,m,o)assert(o==occ);self.writes=self.writes+1 end
local stats={changed=0,alreadyCorrect=0,skipped=0,writes=0}
M.paintTile(G,t,0,-8620,1,4,heights,old,stats,function()end)
assert(mat[1][1][1]==target and mat[1][2][1]==target)
assert(mat[1][1][2]==6 and mat[1][2][2]==9)
assert(mat[1][1][3]==6 and mat[1][3][3]==4)
assert(mat[1][1][4]==4 and mat[1][2][4]~=6)
assert(stats.changed==3 and stats.skipped==5 and stats.writes==1)
assert(occ[1][2][1]==.5 and occ[1][3][3]==1)
local retry={changed=0,alreadyCorrect=0,skipped=0,writes=0}
M.paintTile(G,t,0,-8620,1,4,heights,old,retry,function()end)
assert(retry.changed==0 and retry.writes==0 and t.writes==1)
M.paintTile(G,t,0,0,1,4,heights,old,retry,function()error('outside scope')end)''')
 def test_guard(self):
  run(CODE+'''assert(M.paintCell(6,1,6,.5,.5));assert(not M.paintCell(6,1,4,.5,.5));assert(not M.paintCell(6,1,6,.3,.5));assert(not M.paintCell(1,1,1,1,1))''')
 def test_wiring(self):
  w=(root/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text(); c=(H/'Celestial.luau').read_text()
  self.assertIn('not WorldGeo.observerFocusAllowed(target.X,target.Y,target.Z)',w)
  self.assertLess(w.index('.paintAmarith(WorldGeo'),w.index('Celestial.init()'))
  self.assertLess(w.index('.paintAmarith(WorldGeo'),w.index('LandWorks.importState(data.landWorks)'))
  self.assertIn('local TERRAIN_REV=14',w)
  self.assertIn('local ancientCount=0',c);self.assertIn('r=205+(i%4)*19',c)
  self.assertIn('start=-700',c)
if __name__=='__main__':unittest.main(verbosity=2)
