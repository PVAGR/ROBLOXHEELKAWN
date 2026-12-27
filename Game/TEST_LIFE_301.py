"""Paid orders, local wear and reconstruction across a genuine disk checkpoint with Roblox API doubles."""
import tempfile
from pathlib import Path
import TEST_RETURN_301 as rt
test=r'''
local spawn=root.CFrame
for n=6,360,6 do T.civicStep(n) end
local S=T.steward
local center=R.towns[1].center
local lamp=assert(T.halls[5].model:FindFirstChild("Oath light"):FindFirstChildOfClass("PointLight"))
workspace:SetAttribute("HeelKawnVisualClock",13);S.step(366);assert(not lamp.Enabled)
workspace:SetAttribute("HeelKawnVisualClock",20);S.step(372);assert(lamp.Enabled and lamp.Brightness<.1)
print("PASS day and night desk lighting")
root.CFrame=CFrame.new(center+Vector3.new(0,3,0))
for i=1,3 do
 local resident=R.census(i)[1]
 local garment=assert(resident.model:FindFirstChild("House colours"))
 assert(garment:FindFirstChild(({"Crossbelt","Lamellar","Sash"})[i]))
end
print('PASS different R6 outfits on residents of three towns')
local p=R.census(1)[1]
T.state.works[1].directive={kind="Fields",at=0,expires=900,source=1,completed=0}
local choices={{type="gardenTend",weight=1},{type="mine",weight=1},{type="gardenTend",weight=0}}
S.bias(p,choices,470)
assert(choices[1].weight>4 and choices[2].weight==1 and choices[3].weight==0)
local nextChoices={{type="gardenTend",weight=1}}
S.bias(p,nextChoices,901)
assert(nextChoices[1].weight<3)
player.inventory.wood=24
local ok,msg,rows=T.build(player,"garden_bed",1,1,400)
assert(ok,msg)
assert(T.state.works[1].directive.completed==1 and player.inventory.wood==22)
print('PASS enacted farming, paid bed, unavailable option and expiry')
local bed=rows[1]
local obj=w.construction.visualForPlan(bed.id)
local function hit(o,m,n)return S.strike(player,o,m,n or 401)end
local function approach(o) root.CFrame=CFrame.new(o.Position+Vector3.new(0,3,0)) end
print('Range',hit(obj,false))
assert(hit(obj,false)=="Move within 15 studs.")
approach(obj)
local full=bed.durability
print('Hit',hit(obj,false))
assert(bed.durability<full)
local old=player.inventory.wood
print('Repair',hit(obj,true))
assert(bed.durability==full and player.inventory.wood<old)
for k=1,4 do hit(obj,false) end
assert(not w.construction.getComponent(bed.id))
print('PASS range, component wear, consumed repair and component destruction')
local h=T.halls[1];local post=h.model:FindFirstChild("Pillar")
approach(post)
for k=1,12 do hit(post,false) end
assert(h.ruined and not R.boardReady('founding') and not h.model.Parent)
assert(T.assembly.request(1,501):find("restore"))
p.inventory.wood=12
for _,a in ipairs(R.census(1)) do a.needs.hunger=.95;a.needs.energy=.92;a.inventory.wood=12 end
S.step(570);assert(h.ruined)
S.step(600);assert(not h.ruined and h.model.Parent and R.boardReady('founding'))
local total=0;for _,a in ipairs(R.census(1))do total+=a.inventory.wood end
assert(total==12*#R.census(1)-4)
print('PASS closed hall rebuilt for four wood after delay')
for k=1,12 do hit(post,false) end
assert(h.ruined)
root.CFrame=spawn
press("Observe new world");pump(5)
'''
base=rt.Driver.run
def run(self,s):
 i=s.find('-- Reproduce a blocked first lot')
 if i>=0:
  j=s.index('press("Save & title");pump(28)',i)
  return base(self,s[:i]+test.replace("total+=a.","total=total+a.")+s[j:]+"""
assert(workspace:GetAttribute("HKDeparture")=="clear",tostring(workspace:GetAttribute("HKDeparture")))
print("PASS title checked the launcher for an outstanding model job")
""")
 return base(self,s.replace('press("Load & observe");pump(24)','assert(T.halls[1].ruined and not T.R.boardReady("founding"));print("PASS ruined hall stayed closed after restart");press("Load & observe");pump(24)'))
if __name__=='__main__':
 rt.Driver.run=run
 with tempfile.TemporaryDirectory() as d:
  for mode in ['play','reopen']:rt.vm(Path(d),mode)
