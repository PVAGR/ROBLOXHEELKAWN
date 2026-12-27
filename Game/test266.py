import unittest
from pathlib import Path
from lua_test_harness import run,extract
from test253 import trans
from test265 import PRE,Q
P=Path(__file__).parent
W=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
H=trans(extract(W,'Survival.hearthBurns={} ','function Survival.heatSource')) if 'Survival.hearthBurns={} ' in W else trans(extract(W,'Survival.hearthBurns={}','function Survival.heatSource'))
HEAT=PRE+'''Config={HEARTH_WARMTH_RANGE=20};local c={id=7,type='hearth',progress=1,incarnation='one',position=v(0,13,0)};local contact=true;Construction.getComponent=function(id)if id==7 then return c end end;Construction.creatorBoardHost=function()return {} end;Survival.stationContact=function()return contact end;Survival.visibleLight=function()return visible end;p.needs.warmth=.8;'''+H
class Hearth(unittest.TestCase):
 def test_paid_fuel_once_and_expiry(self):run(HEAT+'''assert(Survival.hearthFuel(p,c));assert(p.inventory.wood==4 and Survival.hearthLit(c));assert(not Survival.hearthFuel(p,c) and p.inventory.wood==4);simTick=340;assert(not Survival.hearthLit(c));assert(Survival.hearthFuel(p,c) and p.inventory.wood==3)''')
 def test_no_remote_or_unfinished_fuel(self):run(HEAT+'''contact=false;assert(not Survival.hearthFuel(p,c));contact=true;c.progress=.75;assert(not Survival.hearthFuel(p,c));c.progress=1;p.inventory.wood=0;assert(not Survival.hearthFuel(p,c) and not Survival.hearthLit(c) and #events==0)''')
 def test_heat_range_occlusion_height_identity(self):run(HEAT+'''assert(Survival.hearthFuel(p,c));assert(Survival.hearthHeat(p,root)==c);root.Position=v(21,13,0);assert(not Survival.hearthHeat(p,root));root.Position=v(0,19,0);assert(not Survival.hearthHeat(p,root));root.Position=v(0,13,0);visible=false;assert(not Survival.hearthHeat(p,root));visible=true;c.incarnation='two';assert(not Survival.hearthHeat(p,root))''')
 def test_observed_warmth_and_cap(self):run(HEAT+'''assert(Survival.hearthFuel(p,c));Survival.applyHeat(p,nil);assert(p.needs.warmth==.8);Survival.applyHeat(p,c);assert(math.abs(p.needs.warmth-.87)<.0001 and counts.hearthWarmthSamples==1);Survival.applyHeat(p,c);Survival.applyHeat(p,c);assert(p.needs.warmth==1 and counts.hearthWarmthSamples==1 and events[2].warmthBefore==.8)''')
 def test_existing_meeting_wiring(self):
  self.assertIn('hearth and Survival.helpAutonomous(p)',W);self.assertIn('Survival.markRest(p,"Hearth rest")',W);self.assertIn('hearthWarmthObserved',(P/'experience_context.py').read_text());self.assertIn('hearthRestObserved',(P/'Complete_Embedded_Source/ServerStorage/HeelKawn/CreatorBoard.luau').read_text())
class Quarry(unittest.TestCase):
 def test_batch_stops_at_actual_target(self):run(PRE+Q+'''resource='stone';local t=Survival.quarryOption(p);t.quarryBatch=true;p.task=t;for i=1,5 do simTick=simTick+1;Survival.quarryStep(p,t);assert(p.task==t and p.inventory.stone==i)end;simTick=simTick+1;Survival.quarryStep(p,t);assert(p.inventory.stone==6 and calls==6 and not p.task)''')
 def test_batch_busy_preserves_progress(self):run(PRE+Q+'''local t=Survival.quarryOption(p);t.quarryBatch=true;p.task=t;Survival.quarryStep(p,t);assert(t.quarryCuts==1);result=false;simTick=101;Survival.quarryStep(p,t);assert(p.task==t and t.quarryCuts==1 and p.inventory.earth==1)''')
 def test_reject_site_backoff(self):run(PRE+Q+'''local t=Survival.quarryOption(p);p.task=t;result=false;refusal='Protected ground';Survival.quarryStep(p,t);assert(not p.quarrySite and p.quarryRejected[t.quarrySite.x..':'..t.quarrySite.z]>simTick)''')
 def test_cut_bound(self):run(PRE+Q+'''local t=Survival.quarryOption(p);t.quarryBatch=true;p.task=t;for i=1,18 do simTick=simTick+1;Survival.quarryStep(p,t)end;assert(calls==18 and not p.task and p.inventory.earth==18)''')
class Zones(unittest.TestCase):
 def test_surplus_keeps_personal_and_project_reserves(self):
  f=trans(extract(W,'function Survival.deliveryAvailable','function Survival.collectProjectMaterials'))
  run('Survival={deliveryReserve=function(p)return {wood=12,stone=2}end,stockQuantity=function(n)return type(n)=="number" and n>=0 and n%1==0 end};'+f+'''local p={inventory={wood=12,stone=6,berries=10}};local pool={wood=0,stone=0,food=0};assert(not Survival.deliveryAvailable(p,pool,100,true));p.inventory.wood=15;assert(Survival.deliveryAvailable(p,pool,100));local w,s,b=Survival.commitDelivery(p,pool,100,10,{wood=12,stone=6});assert(w==3 and s==0 and b==0 and p.inventory.wood==12 and pool.wood==3)''')
 def test_new_plot_public_center_and_spacing(self):
  f=trans(extract(W,'function Survival.plotOverlap','-- Remember incomplete projects'))
  run(PRE+'''people={p};stockpilePart={Position=v(0,0,0)};HKDiag={};Survival.commonwealth={groups={}};Survival.settlementSupply=function()return {},v(0,0,0)end;Survival.spatialSiteRejected=function()return false end;Survival.cwMember=function()end;LandWorks.cultivationFootprintConflict=function()return false end;'''+f+'''assert(not Survival.siteAvailable(p,20,0,8,8,true));assert(Survival.siteAvailable(p,60,0,8,8,true));people[2]={alive=true,homeSite={x=60,z=0,hx=8,hz=8,yardMargin=8}};assert(not Survival.siteAvailable(p,90,0,8,8,true));assert(Survival.siteAvailable(p,100,0,8,8,true));assert(not Survival.plotBuildAllowed(p,{x=72,z=0,hx=2,hz=2}));assert(Survival.plotBuildAllowed(p,{x=85,z=0,hx=2,hz=2}))''')
 def test_public_hearth_outside_private_yard(self):
  f=trans(extract(W,'function Survival.publicHearthAt','function Survival.publicHearthSite'))
  run(PRE+'''people={{alive=true,homeSite={x=40,z=0,hx=8,hz=8,yardMargin=8}}};Survival.commonwealth={groups={}};Survival.settlementSupply=function()return {},v(0,0,0)end;'''+extract(W,'function Survival.plotOverlap','-- 113: rotate')+f+'''assert(not Survival.publicHearthAt(p,v(40,0,0)));assert(not Survival.publicHearthAt(p,v(22,0,0)));assert(Survival.publicHearthAt(p,v(0,0,25)));assert(not Survival.publicHearthAt(p,v(0,0,60)))''')
 def test_hud_preview_and_restore(self):
  c=(P/'Complete_Embedded_Source/StarterPlayer/StarterPlayerScripts/Chronicle.luau').read_text();self.assertIn('utf8.offset(message,150)',c);self.assertIn('notice.TextWrapped=true',c);self.assertIn('elseif noticeEvent and authorized() and not frame.Visible then notice.Visible=true',c)
if __name__=='__main__':unittest.main()
