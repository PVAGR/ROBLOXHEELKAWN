import unittest
from TEST_HK326 import extract,source,luau

class Ocean(unittest.TestCase):
    def run_lua(self,code):
        luau("""
local G,m={}, {Air=0,Rock=1,Sand=2,Water=3,Snow=4,Slate=5,Basalt=6,Grass=7,LeafyGrass=8}
local function v(x,y,z)return {x=x,y=y,z=z}end
local Region3={new=function(a,b)return {a,b}end}
"""+extract("GreatRange","local edge,depth","function G.watchOuter")+code)
    def test_chart(self):
        self.run_lua("""
local area=0
local unique={}
for _,side in {-1,1} do
 for i=0,139 do for j=0,109 do
  local x,z,w,d=G.outerRect(side,i,j)
  assert(x and x>=-8900 and x+w<=8900 and w%4==0 and d%4==0)
  assert((side==1 and z>=2400 and z+d<=16364) or (side==-1 and z+d<=-11564 and z>=-25528))
  local key=side*(1+i+140*j)
  assert(not unique[key]);unique[key]=true
  assert(G.outerContains(x+w/2,z+d/2))
  area+=w*d
 end end
end
assert(area==17800*13964*2 and not G.outerRect(1,140,5) and not G.outerRect(-1,12,110))
assert(not G.outerHeight(0,2400,1) and not G.outerHeight(0,-11564,1))
assert(G.outerHeight(0,2402,1)==16 and G.outerHeight(0,-11566,1)==16)
""")
    def test_surface(self):
        self.run_lua("""
local written=0
local function accept(t,r,res,mats,fill)
 assert(res==4 and #mats==(r[2].x-r[1].x)/4)
 for i,column in mats do
  for k,row in column do for j,id in row do
   local level=fill[i][k][j]
   local y=G.outerHeight(r[1].x+4*i-2,r[1].z+4*j-2,71)
   local bottom=(k-1)*4
   assert(level>=0 and level<=1)
   if bottom<y then assert(id~=0 and id~=3 and math.abs(level-math.min(1,(y-bottom)/4))<.00001)
   elseif bottom<40 then assert(id==3 and level==1) else assert(id==0 and level==0) end
  end end
 end
 written+=1
end
local sea={WriteVoxels=accept}
for _,side in {-1,1} do
 G.outerWrite(sea,71,side,0,0)
 G.outerWrite(sea,71,side,139,109)
 G.outerWrite(sea,71,side,78,7)
 assert(G.outerHeight(1112,side==1 and 3400 or -12564,71)>40)
end
assert(written==6)
""")
    def test_live_wiring(self):
        self.assertIn("watchOuter(WorldGeo.getSeed(),Players,playerPeople,focuses)",source("HeelKawnWorld"))
        self.assertIn("HK346: public World Tree",source("HeelKawnWorld"))
        self.assertIn("Range315.outerHeight", (next(p for p in __import__('pathlib').Path(__file__).parent.glob('Complete_Embedded_Source/ServerStorage/*/WorldGeo.luau'))).read_text(encoding='utf8'))
