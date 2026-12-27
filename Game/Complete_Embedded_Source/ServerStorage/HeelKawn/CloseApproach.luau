-- Roblox may finish MoveTo about a stud short. The world needs tighter
-- waypoints. Only walk the last short segment, never rewrite the root.
local Approach={}
function Approach.start(C,S,run)
 local active={}
 local function stop(p,a,why)
  active[p]=nil
  local h=a.h
  if h and h.Parent and p.humanoid==h and p.controlEpoch==a.control and p.bodyEpoch==a.body then
   if not p.moveTarget or p.moveTarget==a.target then
    h:Move(Vector3.zero,false)
    p.moveTarget=nil
   end
   if h.WalkSpeed==a.speed then h.WalkSpeed=a.requested end
  end
  S.count(why)
 end
 function S.endCloseStep(p)
  local a=active[p]
  if a then stop(p,a,"closeStepCancelled") end
 end
 local function valid(p,a)
  local n=a.route
  return p.alive and not p.isPlayer and not S.clockFault and (S.committedSpeed or 1)>0
   and p.model and p.model.PrimaryPart==a.root and a.root.Parent and p.task==a.task and a.task
   and p.controlEpoch==a.control and p.bodyEpoch==a.body and p.navigation==n
   and n.path==a.path and n.index==a.index and not n.departure and p.moveTarget==a.target
   and a.h.Parent and p.humanoid==a.h and a.h.Health>0 and not a.h.Sit and not a.h.PlatformStand
   and p.authorityRoot==a.root and p.physicsAuthorityReady and p.authorityMode=="server"
 end
 local function advance(p,a,dt)
  if not valid(p,a) or os.clock()>a.expires or a.h.WalkSpeed~=a.speed or dt>.12 then
   stop(p,a,"closeStepCancelled");return
  end
  local pos=a.root.Position
  local delta=Vector3.new(a.target.X-pos.X,0,a.target.Z-pos.Z)
  local distance=delta.Magnitude
  if distance<=.45 or delta:Dot(a.heading)<=0 then stop(p,a,"closeStepEnded");return end
  if distance>1.65 or a.h.FloorMaterial==Enum.Material.Air then stop(p,a,"closeStepCancelled");return end
  local radius=S.bodyRadius(p)
  -- Check current support AND the whole short segment again every frame.
  if not C.navigationStandingAdvance(pos,a.target,radius) or C.navigationAdvance(pos,a.target,radius)~=a.target then
   stop(p,a,"closeStepBlocked");return
  end
  a.h:Move(delta.Unit,false)
 end
 function S.closeStep(p,waypoint,requested)
  local n=p.navigation;local root=p.model and p.model.PrimaryPart
  if not root or p.isPlayer or not n or not n.path or n.departure or not n.path[n.index] or requested<=0 then return false end
  local d=waypoint-root.Position
  local planar=Vector3.new(d.X,0,d.Z)
  if planar.Magnitude<.5 or planar.Magnitude>1.5 or math.abs(d.Y)>.35 then return false end
  if not C.navigationStandingAdvance(root.Position,waypoint,S.bodyRadius(p)) then return false end
  local a={h=p.humanoid,task=p.task,root=root,route=n,path=n.path,index=n.index,control=p.controlEpoch,
   body=p.bodyEpoch,target=waypoint,heading=planar.Unit,expires=os.clock()+.38,speed=math.min(requested,3.5),requested=requested}
  local old=p.moveTarget;p.moveTarget=waypoint
  if not valid(p,a) then p.moveTarget=old;return false end
  active[p]=a
  a.h.WalkSpeed=a.speed
  a.h:Move(Vector3.zero,false)
  S.count("closeStepStarted")
  return true
 end
 run.PreSimulation:Connect(function(dt)
  for p,a in pairs(active) do
   local ok=pcall(advance,p,a,dt)
   if not ok then stop(p,a,"closeStepError") end
  end
 end)
end
return Approach
