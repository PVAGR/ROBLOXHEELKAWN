"""Executable Lua excerpts with fake terrain and clock. Not native rendering."""
import unittest,re
from pathlib import Path
from lua_test_harness import run,extract,translate
P=Path(__file__).resolve().parent
W=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
G=(P/'Complete_Embedded_Source/ServerStorage/HeelKawn/WorldGeo.luau').read_text()
WR=extract(W,'function LandWorks.writeObserved','-- Rainfall only modifies')
TR=extract(W,'local Trench = {}','-- Seeded streams initialized')
TR=re.sub(r'\b(\w+)\s*-=\s*',r'\1 = \1 - ',translate(TR))
PRE='''local now=100;os.clock=function()return now end;simTick=10;local calls={};local fail=false
Workspace={Terrain={FillBlock=function(_,cf,size,mat) calls[#calls+1]=mat;if fail then error('terrain error') end end,WriteVoxels=function(_,r,s,m,o)calls[#calls+1]=m[1][1][1];if fail then error('terrain error')end end},Raycast=function()return nil end}
LandWorks={region=function()return {}end};HKDiag={routeEvidenceEnabled=false};Footpaths={};Construction={hasComponentsNearXZ=function()return false end};Config={TRENCH_CELL_SIZE=4,TRENCH_DEPTH=4,TRENCH_WATER_DEPTH=2,TRENCH_FLOW_PER_TICK=3,TRENCH_RAIN_FILL=1};Enum={Material={Air='Air',Water='Water',Ground='Ground',Mud='Mud'},RaycastFilterType={Include='Include'}};CFrame={new=function(...)return {...}end};Vector3={new=function(...)return {...}end};RaycastParams={new=function()return {}end}
'''
class Terrain(unittest.TestCase):
 def test_failed_write_also_cools_down(self):
  run(PRE+WR+TR+'''fail=true;assert(not pcall(LandWorks.write,0,0,0,'Ground',1));assert(not Trench.terrainReady(false));assert(LandWorks.writeTelemetry.failed==1);now=100.75;assert(Trench.terrainReady(false));assert(not Trench.terrainReady(true))''')
 def test_wet_flow_single_cell_and_other_work_exclusion(self):
  run(PRE+WR+TR+'''local function cell(x,wet)return {cx=x,cz=0,x=x*4,z=0,groundY=10,wet=wet}end
Trench.importState({cell(0,true),cell(1,false),cell(2,false),cell(3,false)});assert(LandWorks.writeTelemetry.byKind.trench_restore.calls==9);local n=#calls;Trench.processFlow('rain');assert(#calls==n);now=101;Trench.processFlow('rain');assert(#calls==n+6);assert(LandWorks.writeTelemetry.byKind.trench_runtime.calls==6);assert(not Trench.terrainReady(false));Trench.processFlow('rain');assert(#calls==n+6);now=102;Trench.processFlow('clear');assert(#calls==n+12);local wet=0;for _,c in ipairs(Trench.exportState())do if c.wet then wet=wet+1 end end;assert(wet==3)''')
 def test_dig_and_fill_guard_retains_state(self):
  run(PRE+WR+TR+'''Trench.probeDig=function(x,z)return {cx=1,cz=0,x=4,z=0,groundY=10,wet=false}end;LandWorks.write(0,0,0,'Ground',1);assert(not Trench.digAt(4,0));assert(#Trench.exportState()==0);now=101;assert(Trench.digAt(4,0));assert(#Trench.exportState()==1);assert(not Trench.fillAt(4,0));assert(#Trench.exportState()==1);now=102;assert(Trench.fillAt(4,0));assert(#Trench.exportState()==0);assert(LandWorks.writeTelemetry.byKind.trench_runtime.calls==2)''')
 def test_failed_dig_does_not_record_success(self):
  run(PRE+WR+TR+'''Trench.probeDig=function(x,z)return {cx=1,cz=0,x=4,z=0,groundY=10,wet=false}end;fail=true;assert(not pcall(Trench.digAt,4,0));assert(#Trench.exportState()==0);assert(LandWorks.writeTelemetry.byKind.trench_runtime.failed==1)''')
 def test_rollback_not_throttled_inside_low_level_write(self):
  run(PRE+WR+'''LandWorks.write(0,0,0,'Air',0);LandWorks.write(0,0,0,'Rock',1);assert(#calls==2 and LandWorks.terrainRevision==2)''')
 def test_rain_draw_busy_does_not_debit(self):
  draw=extract(W,'function LandWorks.foregroundDemand','-- Rainfall only modifies')+extract(W,'function Survival.drawRain','function Survival.interact')
  run('''local now=100;os.clock=function()return now end;local pos=setmetatable({X=4,Y=4,Z=4},{__sub=function(a,b)return a end});local norm=setmetatable({},{__mul=function(a,b)return a end});Workspace={Terrain={}};Enum={Material={Water='Water',Air='Air'}};LandWorks={lastRuntimeWriteWall=99.9,rainCells={k=.5},edits={k={x=1,y=1,z=1}},key=function()return 'k'end};Survival={};local p={inventory={water=0},freeFor=function()error('busy must precede inventory')end};'''+draw+'''local ok,why=Survival.drawRain(p,{Instance=Workspace.Terrain,Material='Water',Position=pos,Normal=norm});assert(not ok and why:find('busy') and p.inventory.water==0 and LandWorks.rainCells.k==.5)''')
 def test_cross_lane_wiring(self):
  for start,end in [('function LandWorks.rainStep','function LandWorks.exportRain'),('function LandWorks.moistureStep','function LandWorks.till'),('function LandWorks.till','function LandWorks.resizeBerry'),('function Survival.drawRain','function Survival.interact'),('function Footpaths.credit','function Footpaths.')]:
   # Use explicit source range for footpath below; other ranges cover actual call sites.
   if start.startswith('function Footpaths'):continue
   self.assertIn('lastRuntimeWriteWall',extract(W,start,end))
  self.assertIn('Footpaths.paintBudget<=0 or os.clock()-(LandWorks.lastRuntimeWriteWall',W)
  self.assertIn('if erased<1 and Footpaths.paintBudget>0 and os.clock()-(LandWorks.lastRuntimeWriteWall',W)
  self.assertEqual(W.count('terrain:FillBlock('),1)
  self.assertIn('Config.SKIP_FLOOR_COSMETIC_PAINT then return end',W)
 def test_generation_telemetry_retains_actual_write(self):
  self.assertEqual(G.count('terrain:WriteVoxels(region, VOXEL_RES, materials, occupancy)'),1)
  self.assertIn('evidence.calls+=1;evidence.voxels+=nx*ny*nz',G)
  self.assertIn('evidence.completed+=1',G)
  self.assertIn('task.wait() -- yield every chunk',G)
if __name__=='__main__':unittest.main(verbosity=2)
