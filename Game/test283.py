"""Actual terrain generator and resource-approach excerpts, using a Lua 5.4 fixture.
The fixture compares all written voxels at their absolute coordinates, not rendering.
"""
import os,re,unittest
from pathlib import Path
from lua_test_harness import run,extract
from test253 import trans
P=Path(__file__).parent
BASE=Path(os.environ.get('HK283_BASE',P/'Review/HK282_BASE'))
CAND=Path(os.environ.get('HK283_CANDIDATE',P))
G='Complete_Embedded_Source/ServerStorage/HeelKawn/WorldGeo.luau'
W='host_candidate/HeelKawnWorld.luau'

def terrain(root):
    s=(root/G).read_text()
    code=extract(s,'local VOXEL_RES = 4','--- Rectangles of the world')+extract(s,'function WorldGeo.generateTerrain','-- ============================================================\n-- DECORATION SCATTER')
    # In these fixtures a single rectangle is evaluated per invocation; every
    # logical chunk intersects it. Assert that precondition instead of Luau continue.
    code=code.replace('if regions and not chunkTouchesRegion(ca, cb, nx, nz) then continue end','assert(not regions or chunkTouchesRegion(ca, cb, nx, nz))')
    return 'local function module()\n local WorldGeo={}\n'+trans(code)+'\nreturn WorldGeo end\n'
PRE='''
math.clamp=function(x,a,b)return math.max(a,math.min(b,x))end
math.round=function(n)return math.floor(n+.5)end
table.create=function()return {}end
local function noop()end
local state={seed=4401,worldSize=40,seaLevel=4}
local CELESTIAL_MOUNTAINS={{x=40}};local CELESTIAL_RADIUS=0;local CELESTIAL_WRITE_MARGIN=0;local DREAM_CENTER={z=-40};local DREAM_RADIUS=0
local function fbm(x,z,seed)return ((x*7+z*11+seed)%101)/100 end
local function setup(g)
 g.heightAt=function(x,z) if x>40 and x<48 then return 400.5 end;return (x*3+z*5)%90-15.25 end
 g.climateAt=function(x,z)return ({'winter','desert','jungle','dreaming','celestial','plain'})[math.floor(x/4)%6+1]end
 g.riverProximity=function(x,z)return ((x+z)%20)/20 end
 g.amarithSurface=function()return 'Dream' end
 return g
end
local task={wait=noop};local print=noop
local Enum={Material=setmetatable({},{__index=function(_,k)return k end})}
local Color3={fromRGB=function(...)return {...}end}
local Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z}end}
local Region3={new=function(a,b)return {a=a,b=b}end}
local function mock()
 local t={cells={},calls=0,max=0,reads=0,clears=0,voxels=0}
 local function key(x,y,z)return x..':'..y..':'..z end
 function t:Clear()self.cells={};self.clears=self.clears+1 end
 function t:ReadVoxels(r,res)
  self.reads=self.reads+1;local m,o={},{}
  for x=r.a.X,r.b.X-res,res do local i=(x-r.a.X)/res+1;m[i]={};o[i]={};for y=r.a.Y,r.b.Y-res,res do local j=(y-r.a.Y)/res+1;m[i][j]={};o[i][j]={};for z=r.a.Z,r.b.Z-res,res do local k=(z-r.a.Z)/res+1;local c=self.cells[key(x,y,z)];m[i][j][k]=c and c[1] or 'Existing';o[i][j][k]=c and c[2] or .25 end end end
  return m,o
 end
 function t:WriteVoxels(r,res,m,o)
  self.calls=self.calls+1;local count=0
  assert(#m==(r.b.X-r.a.X)/res)
  for x=r.a.X,r.b.X-res,res do local i=(x-r.a.X)/res+1;assert(#m[i]==(r.b.Y-r.a.Y)/res);for y=r.a.Y,r.b.Y-res,res do local j=(y-r.a.Y)/res+1;assert(#m[i][j]==(r.b.Z-r.a.Z)/res);for z=r.a.Z,r.b.Z-res,res do local k=(z-r.a.Z)/res+1;assert(m[i][j][k] and o[i][j][k]~=nil);self.cells[key(x,y,z)]={m[i][j][k],o[i][j][k]};count=count+1 end end end
  self.voxels=self.voxels+count;self.max=math.max(self.max,count)
 end
 return t
end
local function compare(a,b)
 assert(a.clears==b.clears and a.voxels==b.voxels)
 for k,v in pairs(a.cells)do assert(b.cells[k] and b.cells[k][1]==v[1] and b.cells[k][2]==v[2],k) end
 for k in pairs(b.cells)do assert(a.cells[k],k)end
end
'''
class Terrain(unittest.TestCase):
 def compare(self,regions,underground=False,clear=False,cap=True):
  script=PRE+terrain(BASE)+'local old=setup(module())\n'+terrain(CAND)+'local new=setup(module())\n'
  script+=f'''local a,b=mock(),mock();local r={regions};local x=old.generateTerrain(a,{str(underground).lower()},r,{str(clear).lower()});local y=new.generateTerrain(b,{str(underground).lower()},r,{str(clear).lower()});compare(a,b);for k,v in pairs(x)do assert(y[k]==v,k)end;assert(new.generationWriteEvidence.voxels==b.voxels and new.generationWriteEvidence.completed==b.calls);'''
  if cap: script+='assert(b.max<=16*64*132 and a.max>b.max,"physical submission not reduced");assert(new.generationWriteEvidence.maxVoxelsPerWrite==b.max)'
  run(script)
 def test_fresh_mixed_climate_and_peak(self):self.compare('{{x0=0,x1=260,z0=0,z1=28}}',clear=True)
 def test_unaligned_preservation_and_clear_top(self):self.compare('{{x0=1,x1=263,z0=1,z1=29,clearTop=true}}')
 def test_underground(self):self.compare('{{x0=0,x1=260,z0=0,z1=28}}',underground=True)
 def test_overlapping_migration_regions(self):self.compare('{{x0=1,x1=263,z0=1,z1=29,clearTop=true},{x0=13,x1=277,z0=13,z1=35}}')
 def test_maximum_chunk(self):self.compare('{{x0=0,x1=256,z0=0,z1=256}}',clear=True)
 def test_small_region(self):self.compare('{{x0=0,x1=12,z0=0,z1=8}}',clear=True,cap=False)

NAV_PRE='''
math.clamp=function(x,a,b)return math.max(a,math.min(b,x))end;math.round=function(x)return math.floor(x+.5)end
local mt={};local function vec(x,y,z)return setmetatable({X=x,Y=y,Z=z},mt)end
mt.__sub=function(a,b)return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end;mt.__add=function(a,b)return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
mt.__index=function(a,k)if k=='Magnitude'then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z)end end
Vector3={new=vec};simTick=100;Config={NPC_WALK_SPEED=8,TICK=.4};local stops,counts,defers=0,{},0
local node={Position=vec(30,3,0),Size=vec(2,6,2),Parent=true};local oldNode={Position=vec(20,3,0),Size=vec(2,6,2),Parent=true};local t={type='chop',genesisExact={id='exact'}}
local p={task=t,humanoid={Health=100},model={PrimaryPart={Position=vec(0,3,0)}},moveTarget=oldNode.Position,navigationState='direct_travel',navigationFailureTick=10,inventory={wood=3}}
local m={task=t,pos=vec(0,3,0),tick=99,stationary=31,journeyStationary=47,stallSince=50,stallAttempted=true,travelTicks=90,stalledTravelTicks=50};p.motionSample=m
local function approach(n)return {node=n,center=n.Position,size=n.Size,radius=1,reach=7,choice=1,started=60,began=55,points={vec(20,3,0)},failureSeen=10,revision=1,geometry='same',progressPos=vec(0,3,0),progressTick=99,deadline=250}end
local revision=1;local geometry='same';local support=true
Construction={geometryRevision=function()return revision end,facilityStanding=function()return support end}
LandWorks={ray=function()return nil end};local function groundPos(x,z)return vec(x,0,z)end
Survival={bodyRadius=function()return 1 end,resourceGeometryKey=function()return geometry end,routeStop=function(p)stops=stops+1;p.moveTarget=nil;p.navigation=nil;p.navigationState=nil end,count=function(k)counts[k]=(counts[k]or 0)+1 end,moveToStanding=function(p,stand)p.moveTarget=stand;return false end,standingDeferred=function()return false end,recordWorkOutcome=function()end,deferResource=function()defers=defers+1 end}
'''
class Navigation(unittest.TestCase):
 def check(self,change,expected,reset=True):
  s=(CAND/W).read_text();f=trans(extract(s,'function Survival.resourceContact','-- F4.2.2-R1: F4.2.1 movement'))
  f=f.replace('function Survival.resourceGeometryKey(node,radius)\n local c,size=node.Position,node.Size\n return Construction.localGeometryKey(c.X,c.Z,size.X/2+radius+3,size.Z/2+radius+3)\nend','function Survival.resourceGeometryKey(node,radius) return geometry end')
  run(NAV_PRE+f+change+f'''local exact=t.genesisExact;local a=t.resourceApproach;assert(not Survival.resourceApproach(p,node,7));assert(p.task==t and t.genesisExact==exact and p.inventory.wood==3 and defers==0);assert(t.resourceApproach.began=={expected});assert(m.travelTicks==90 and m.stalledTravelTicks==50);'''+('assert(m.stationary==0 and m.journeyStationary==0 and not m.stallSince and not m.stallAttempted and stops==1 and p.moveTarget~=nil,"stale route or stall state")' if reset else 'assert(m.stationary==31 and m.journeyStationary==47 and stops==0 and t.resourceApproach==a)'))
 def test_changed_node(self):self.check('t.resourceApproach=approach(oldNode);',100)
 def test_changed_geometry(self):self.check('t.resourceApproach=approach(node);revision=2;geometry="changed";',55)
 def test_moved_node(self):self.check('t.resourceApproach=approach(node);node.Position=vec(35,3,0);',55)
 def test_first_approach(self):self.check('',100)
 def test_unchanged_approach(self):self.check('t.resourceApproach=approach(node);',55,False)
if __name__=='__main__':unittest.main(verbosity=2)
