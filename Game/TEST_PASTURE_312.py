"""Planner exercise with a supplies fixture and a flat kinematic movement adapter."""
import TEST_RETURN_301 as rt
import tempfile
base=rt.Driver.run
def exercise(self,s):
 s=s[:s.index('-- Reproduce a blocked first lot')]+r'''
press("Play new world")
-- The stock double stores WalkToPoint without physics. Approximate movement
-- at each command's speed. The world, targets and decisions come from the game.
game.RunService.PreSimulation:Connect(function(dt)
 for _,p in ipairs(w.people) do
  local h=p.humanoid;local body=p.model;local root=body and body.PrimaryPart
  if root and not root.Anchored and not p.councilDuty and h and h.WalkToPoint and p.moveTarget and p.alive then
   local d=h.WalkToPoint-root.Position
   local flat=Vector3.new(d.X,0,d.Z);local speed=(h.WalkSpeed or 12)*dt
   if flat.Magnitude>.05 and speed>0 then body:PivotTo(body:GetPivot()+flat.Unit*math.min(speed,flat.Magnitude)) end
  end
 end
end)

-- Only speed up stock availability here. Nobody is assigned a horse, a task, a route or a house.
local offers,started=0,0
local visit,step=Survival.horseVisit,Survival.horseStep
Survival.horseVisit=function(p)
 local opt=visit(p)
 if opt then offers=offers+1 end
 return opt
end
Survival.horseStep=function(p,t)
 if not t.seenInTest then started=started+1;t.seenInTest=true end
 return step(p,t)
end
for _,p in ipairs(w.people) do
 if not p.isPlayer then p.inventory.berries=9;p.inventory.wood=20 end
end
for j=1,15 do
 pump(240)
 local n=0
 for _,p in ipairs(w.people) do if visit(p) then n=n+1 end end
 local c=T.beasts:counts()
 print("Herd",serializeWorld().simTick,"eligible",n,"offered",offers,"selected",started,"bonded",c.tame,"rides",c.rides)
 assert(not Survival.clockFault and not T.moveFault)
 if started>0 and c.tame>0 and c.rides>0 then break end
end
for _,p in ipairs(w.people) do print("Resident",p.name,p.task and p.task.type,p.homeSite~=nil,p.inventory.berries,p.shelterSite~=nil,p.needs.hunger,p.needs.energy) end
assert(offers>0 and started>0 and T.beasts:counts().tame>0,"no autonomous bond")
print("PASS voluntary pasture visit with surplus supplies")
'''
 base(self,s)
 raise Done()
class Done(Exception):pass
rt.Driver.run=exercise
with tempfile.TemporaryDirectory() as d:
 try:rt.vm(d,'play')
 except Done:pass
 else:raise AssertionError('test did not reach end')
