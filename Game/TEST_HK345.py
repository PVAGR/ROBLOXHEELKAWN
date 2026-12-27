import unittest
from TEST_HK326 import extract,luau

def scenario():
    def block(a,b):return extract("VillageLife",a,b)
    return """
local v
if Vector3 then v=Vector3.new else
 local mt={}
 v=function(x,y,z)return setmetatable({X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z)},mt)end
 mt.__add=function(a,b)return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
 mt.__sub=function(a,b)return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
end
local L,now={},10
local guild={jobs={},duration=function()return 2 end}
local notes,draws,credits={},0,0
local art={draw=function()draws+=1 end}
local function note(i,text)table.insert(notes,text)end
local a={action='well',worker='R',at=1,expires=160,trace='c1'}
local siteData={x=0,y=0,z=0,stage=0}
local h={directive=a,well=siteData}
local pool={wood=3,stone=6}
local t={state={works={h}},R={towns={{pool=pool}},ground=function(x,z)return v(x,0,z)end},steward={advance=function()credits+=1 end}}
local p={identityKey='R',alive=true,soul=true,name='Lee',model={PrimaryPart={Position=v(0,3,0)},SetAttribute=function()end},needs={energy=1,warmth=1,hunger=1},inventory={}}
""" + block('local function root','local function note') + block('function L.site','function L.intersects') + block('local function workCost','function L.irrigate') + block('local function live','-- Count only') + block('local function status','function L.assign') + block('local function build','function L.damage') + """
local function approach()return true end
local function waitPath()return false end
local function begin(tick)
 local q=choose(p,1,a,tick)
 p.task=q
 return q
end
local q=begin(10)
local function arrive(tick)
 p.model.PrimaryPart.Position=q.target
 L.execute(p,q,tick,approach)
 L.execute(p,q,tick+2,approach)
end
"""

cases=[
"""
assert(q.face==1)
L.execute(p,q,11,waitPath)
assert(q.face==1 and not a.blocked)
p.navigationFailureTick=12
L.execute(p,q,12,waitPath)
assert(q.face==2 and a.blocked==1 and not siteData.accessFace)
assert(pool.wood==3 and pool.stone==6 and credits==0 and draws==0)
arrive(13)
assert(siteData.stage==1 and siteData.accessFace==2 and credits==0 and pool.wood==2 and pool.stone==4)
q=begin(16)
assert(q.face==2)
arrive(17)
q=begin(20)
arrive(21)
assert(credits==1 and draws==3 and siteData.water==8 and siteData.stage==3)
assert(pool.wood==0 and pool.stone==0 and not begin(26))
""",
"""
for tick=11,14 do
 p.navigationFailureTick=tick
 L.execute(p,q,tick,waitPath)
end
assert(not p.task and a.blocked==4 and pool.wood==3 and not siteData.accessFace and draws==0)
q=begin(15)
a.trace='replaced'
arrive(16)
assert(not p.task and credits==0 and pool.stone==6)
""",
"""
a.action='mill'
h.mill=h.well
h.well=nil
t.R.ground=function(x,z)if z<0 then return nil end return v(x,0,z)end
q=begin(11)
assert(q.face==2)
p.model.PrimaryPart.Position=v(55,3,45)
L.execute(p,q,12,approach)
L.execute(p,q,16,approach)
assert(draws==0 and not q.arrival)
pool.stone=0
arrive(17)
assert(pool.wood==3 and draws==0 and siteData.stage==0)
pool.stone=1
q=begin(20)
arrive(21)
assert(draws==1 and pool.wood==0 and pool.stone==0 and not siteData.water)
"""]

class CivicAccess(unittest.TestCase):
    def test_complete_well(self):luau(scenario()+cases[0])
    def test_exhausted_and_stale_orders(self):luau(scenario()+cases[1])
    def test_mill_requires_materials_and_proximity(self):luau(scenario()+cases[2])
