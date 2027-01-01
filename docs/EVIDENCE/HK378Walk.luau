-- Run on the Studio Play server after a new profile-371 world reaches Running.
-- Only reads scene state and computes paths. Does not move residents or objects.
assert(workspace:GetAttribute("HKWorldTreePresentationRevision")==378)
assert(workspace:GetAttribute("HKWorldTreeUnsuppressedCivicOverlaps")==0)
local root=workspace.HeelKawnWorld.WorldTree
local hub=root["Root Sanctuary - Level I"]
local plaza=workspace:GetAttribute("HKRootPlaza")
local rp=RaycastParams.new()
rp.FilterType=Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances={root,workspace.Terrain}
rp.RespectCanCollide=true
local a={halls=0,blocked={},roadGaps=0,maxStep=0}
for _,m in ipairs(hub:GetChildren()) do
 if m:GetAttribute("SanctuaryRole") then
  a.halls+=1
  for side=-2,2,2 do
   local hit=workspace:Raycast(m.Floor.CFrame:PointToWorldSpace(Vector3.new(side,3,-15)),m.Floor.CFrame.ZVector*10,rp)
   if hit then table.insert(a.blocked,m.Name.." / "..hit.Instance.Name) end
  end
 end
end
local dir=workspace:GetAttribute("HKRootAvenue")
local last
for d=30,670 do
 local at=plaza+dir*d+Vector3.yAxis*math.clamp((d-240)/435,0,1)*(root["First Hearth - Arrival Sanctuary"].TerraceFloor.Position.Y+.6-plaza.Y)
 local hit=workspace:Raycast(at+Vector3.yAxis*5,-Vector3.yAxis*12,rp)
 if not hit or hit.Instance==workspace.Terrain then a.roadGaps+=1 end
 if hit then
  if last then a.maxStep=math.max(a.maxStep,math.abs(hit.Position.Y-last)) end
  last=hit.Position.Y
 end
end

assert(a.halls==8 and #a.blocked==0,"Inspect the eight public entrances")
assert(a.roadGaps==0 and a.maxStep<1,"Inspect the approach surface")
local function routes()
local root=workspace.HeelKawnWorld.WorldTree
local hub=root["Root Sanctuary - Level I"]
local plaza=workspace:GetAttribute("HKRootPlaza")
local paths=game:GetService("PathfindingService")
local report={}
for _,m in ipairs(hub:GetChildren()) do
 if m:GetAttribute("SanctuaryRole") then
  local gate=m.Floor.CFrame
  local aim=gate:PointToWorldSpace(Vector3.new(0,3,-5))
  local start=plaza+Vector3.yAxis*3+workspace:GetAttribute("HKRootAvenue")*51
  local path=paths:CreatePath({AgentRadius=2,AgentHeight=5,AgentCanJump=false})
  path:ComputeAsync(start,aim)
  report[m.Name]=path.Status.Name
 end
end
return report
end
local results=routes()
for name,status in pairs(results) do assert(status=="Success",name.." "..status) end
return {approach=a,paths=results}
