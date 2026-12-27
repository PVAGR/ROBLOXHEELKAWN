"""A controlled visit through the game planner, executor and animal ownership rules. Instrumented arrival on flat ground."""
import TEST_RETURN_301 as rt
import tempfile
base=rt.Driver.run
def exercise(self,s):
 s=s[:s.index('-- Reproduce a blocked first lot')]+r'''
press("Play new world")
local herd=T.beasts
local p=R.census(1)[1]
assert(not p.isPlayer and p.identityKey)
local root=p.model.PrimaryPart
p.homeSite={x=354,z=1258,groundY=54};p.shelterSite=nil;p.constructWorkId=nil
p.needs.energy=.92;p.needs.hunger=.85;p.inventory.berries=5
local pad=T.paddocks[1]
root.CFrame=CFrame.new(pad+Vector3.new(0,3,40))
assert(not Survival.horseVisit(p))
p.inventory.berries=8
local trip=assert(Survival.horseVisit(p),'no paddock visit')
p.task=trip
local a=assert(herd.actors[trip.horseId]);local row=a.row
Survival.horseStep(p,trip)
assert(p.task and p.inventory.berries==8 and row.trust==0,"charged from afar")
assert(p.moveTarget or p.navigation or p.navigationState,'no approach command')
local function beside(r) root.CFrame=CFrame.new(r.x,r.y+3,r.z) end
beside(row)
Survival.horseStep(p,trip)
assert(row.trust==1 and p.inventory.berries==7)
Survival.horseStep(p,trip)
assert(row.trust==1 and p.inventory.berries==7)
for k=2,3 do
 for j=1,82 do herd:move(.05) end
 Survival.horseStep(p,trip)
 assert(row.trust==k)
end
assert(row.owner==p.identityKey and p.inventory.berries==5 and not p.task and not herd:visit(p,1))
print("PASS planned horse visit, approach, reserves, three hand feedings, cooldown and one horse per keeper")
p.moveTarget=root.Position+Vector3.new(1,0,0)
p.directTravel={target=root.Position+Vector3.new(85,0,0)}
herd:think({p},3);assert(herd.riding[p]==a)
herd:release(p)
local saved=p.identityKey;p.identityKey="other"
local another=herd:visit(p,1)
assert(another and another~=a);another.row.owner="third"
assert(not herd:visit(p,1))
p.identityKey=saved
print("PASS long route past short waypoints, separate ownership and one free local horse reserved")
'''
 base(self,s)
 raise Done()
class Done(Exception):pass
rt.Driver.run=exercise
with tempfile.TemporaryDirectory() as d:
 try:rt.vm(d,'play')
 except Done:pass
 else:raise AssertionError('test did not reach end')
