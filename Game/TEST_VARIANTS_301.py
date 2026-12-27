"""Exercise every style and size in fresh surveyed districts using the portable studio harness."""
import tempfile
from pathlib import Path
import TEST_RETURN_301 as rt
test=r'''
local spawn=root.CFrame
for i=1,3 do
 local town=R.towns[i]
 root.CFrame=CFrame.new(town.center+Vector3.new(0,3,0))
 for size=4,1,-1 do
  local cost=({16,24,32,48})[size]
  player.inventory.wood=cost
  local ok,note,rows=T.build(player,"House",i,size,0)
  assert(ok,note)
  assert(player.inventory.wood==0)
  local q=T.state.buildings[#T.state.buildings]
  assert(q.style==i and q.town==i and q.w==({8,16,16,24})[size] and q.h==({8,8,16,16})[size])
  local types={}
  for _,r in ipairs(rows)do types[r.type]=true end
  assert(types.bed and types.workbench and types.chest and types.grand_door and types.grand_roof and types.grand_floor)
  local roof=assert(w.construction.visualForPlan(q.roof))
  assert(roof:FindFirstChild("Glazed shingles"))
  assert(roof:FindFirstChild(({"Ivy","Chimney","Canopy"})[i]))
  print("PASS house",town.name,i,size,q.w*2,q.h*2,cost)
 end
 player.inventory.wood=18;player.inventory.stone=6
 local ok,msg=T.build(player,"Workshop",i,1,0);assert(ok,msg)
 ok,msg=T.build(player,"garden_bed",1,1,0);assert(ok,msg)
 ok,msg=T.build(player,"hearth",1,1,0);assert(ok,msg)
 assert(player.inventory.wood==0 and player.inventory.stone==0)
 print("PASS workshop, garden, hearth",town.name)
end
for i,a in ipairs(T.state.buildings)do
 for j,b in ipairs(T.state.buildings) do
  if i~=j then assert(math.abs(a.x-b.x)>=a.w+b.w+4 or math.abs(a.z-b.z)>=a.h+b.h+5) end
 end
end
print("PASS pairwise lot clearance",#T.state.buildings)
root.CFrame=spawn
press("Observe new world");pump(5)
'''
base=rt.Driver.run
def run(self,s):
 i=s.index('-- Reproduce a blocked first lot')
 j=s.index('press("Save & title");pump(28)',i)
 return base(self,s[:i]+test+s[j:])
if __name__=='__main__':
 rt.Driver.run=run
 with tempfile.TemporaryDirectory() as d:rt.vm(Path(d),'play')
