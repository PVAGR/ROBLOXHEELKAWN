-- Read-only Studio server check for a running world with the full tree.
local model=workspace.HeelKawnWorld.WorldTree.Heartwood
local H=require(game.ReplicatedStorage.Shared.HeelKawnHeartwood)
local base=workspace:GetAttribute('HKRootPlaza')
local axis=workspace:GetAttribute('HKRootAvenue')
local h=workspace:GetAttribute("HKWorldTreeSummit").Y-base.Y
local a=math.atan2(axis.Z,axis.X)
local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={model,workspace.Terrain}
local misses=0;local worst=0;local terrain=0;local exits=0
for i=0,575 do
 for _,offset in {-7,0,7} do
 local p=H.point(base,h,a,i)+Vector3.new(math.cos(a+i*math.pi/24),0,math.sin(a+i*math.pi/24))*offset
 local hit=workspace:Raycast(p+Vector3.yAxis*6,-Vector3.yAxis*12,params)
 if not hit then misses+=1 else worst=math.max(worst,math.abs(p.Y-hit.Position.Y));if hit.Instance==workspace.Terrain then terrain+=1 end end
 end
 if i%96==0 then task.wait() end
end
for l=1,6 do
 local dir=Vector3.new(math.cos(a-math.pi/16),0,math.sin(a-math.pi/16))
 local p=base+Vector3.yAxis*(l*h/6)
 if not workspace:Raycast(p+dir*156+Vector3.yAxis*2,-dir*30,params) then exits+=1 end
 for r=125,156 do if not workspace:Raycast(p+dir*r+Vector3.yAxis*2,-Vector3.yAxis*4,params) then misses+=1 end end
end
assert(exits==6,"A floor entrance is obstructed")
assert(misses==0,"A flight or landing has missing support")
assert(worst<1.25,"Check the first treads against local terrain")
return {colliders=#model:GetDescendants(),maxDeviation=worst,groundSamples=terrain,openLandings=exits}
