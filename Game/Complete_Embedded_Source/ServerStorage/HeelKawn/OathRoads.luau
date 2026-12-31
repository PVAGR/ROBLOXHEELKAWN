-- Surveyed bridleways, village approaches and the tunnels beneath the ridge.
-- Waypoints describe the ground under the traveller's feet. The body follows them in order.
local Roads={}
local v,cf,ang=Vector3.new,CFrame.new,CFrame.Angles
local up=v(0,1,0)
local function point(list,pos,leg)
 local p=list[#list]
 if p and (pos-v(p.x,p.y,p.z)).Magnitude<.02 then return end
 list[#list+1]={x=pos.X,y=pos.Y,z=pos.Z,leg=leg or "walk"}
end
local function at(p)return v(p.x,p.y,p.z) end
Roads.at=at
local function ground(t,x,z)
 local p=t.R.ground(x,z)
 if p then return p end
 return v(x,43,z)
end
local function lay(t,i,route)
 local line,wet={},{}
 for k=2,#route do
  local a,b=route[k-1],route[k]
  local n=math.ceil((b-a).Magnitude/11)
  for j=k==2 and 0 or 1,n do
   local p=a:Lerp(b,j/n)
   local base=t.R.ground(p.X,p.Z)
   local y=base and base.Y or 43
   if k==2 and j==0 then y=a.Y elseif k==#route and j==n then y=b.Y end
   line[#line+1]=v(p.X,math.max(y,43)+.18,p.Z)
   wet[#line]=not base or y<42.75
  end
 end
 -- Grade approaches on both banks. Raise short spans over gullies.
 for _,step in ipairs({1,-1}) do
  for j=step>0 and 2 or #line-1,step>0 and #line or 1,step do
   local p,a=line[j],line[j-step]
   local dy=a.Y-math.sqrt((p.X-a.X)^2+(p.Z-a.Z)^2)*.32
   if dy>p.Y then line[j]=v(p.X,dy,p.Z);wet[j]=true end
  end
 end
 local root=t.makeModel(t.root,({"The Alder Way","Cinder Pass","Heron Causeway","Salt Stair"})[i])
 root.Parent=nil;t.roadModels=t.roadModels or {};t.roadModels[i]=root
 local tint=t.colors[i]
 for j=2,#line do
  local a,b=line[j-1],line[j];local bridge=wet[j] or wet[j-1]
  local f=CFrame.lookAt(a:Lerp(b,.5),b)
  local m=t.part(root,bridge and "Trestle deck" or "Pilgrim road",f*cf(0,-.21,0),v(7,.42,(b-a).Magnitude+.35),
    bridge and Color3.fromRGB(126,84,55) or Color3.fromRGB(153,130,98),bridge and Enum.Material.WoodPlanks or Enum.Material.Cobblestone)
  if bridge then
   m.CanCollide=true;m.CanQuery=true
   for _,s in ipairs({-1,1}) do
    t.part(root,"Rail",f*cf(s*3.35,1.8,0),v(.25,.28,(b-a).Magnitude+.55),t.wood)
    t.part(root,"Trestle",cf(a+f.RightVector*(s*3.2)-up*5),v(.54,14.4,.54),t.wood)
   end
  end
  if j%10==1 then
   local base=cf(a+f.RightVector*4.7)
   t.part(root,"Waystone",base*cf(0,1.6,0),v(1.45,3.4,1.45),t.slate,Enum.Material.Slate)
   t.part(root,"Enamel",base*cf(0,3.3,0),v(1.64,.4,1.64),tint)
   local glass=t.part(root,"Beacon",base*cf(0,4.05,0)*ang(0,.78,0),v(.83,1.2,.83),t.gold,Enum.Material.Neon)
   if j%30==1 then t.lantern(glass) end
   t.part(root,"Cap",base*cf(0,4.75,0),v(1.46,.26,1.46),t.wood)
  end
 end
 return line
end
function Roads.init(t)
 local a,b,c,h=t.centers[1],t.centers[2],t.centers[3],t.centers[5]
 local large=workspace:GetAttribute("HKRangeProfile")==371
 local scale=large and math.sqrt(3) or 1
 local by=function(x,z)return v(x*scale,50,z*scale)end
 t.routes={
  lay(t,1,{a+v(29,0,-103),by(449,970),by(321,786),by(240,599),by(203,290),by(123,80),by(116,-158),h+v(19,0,28)}),
  lay(t,2,{b+v(102,0,16),by(-852,-681),by(-603,-495),by(-341,-455),by(-135,-339),h+v(-29,0,0)}),
  lay(t,3,{c+v(-102,0,16),by(1280,-691),by(910,-488),by(605,-432),by(292,-397),h+v(30,0,-8)}),
  lay(t,4,{v(8,56,420),by(8,290),by(-30,175),by(-52,18),by(-61,-146),h+v(-16,0,28)})}
end
-- The local path is computed asynchronously. Only the main simulation may accept it.
-- If the route is obstructed we cancel this invitation and keep the physical actor in place.
function Roads.approach(t,a,done)
 local q=a.q
 if a.person.soul then done({});return end
 local from=a.body.PrimaryPart.Position
 local destination=q.summit and t.routes[q.home][1] or t.halls[q.home].pos+v((q.slot%3-1)*4,0,19)
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={a.body}
 params.RespectCanCollide=true
 local function clear(pos,goal)
  local d=goal-pos
  if d.Magnitude<.1 then return true end
  for _,height in ipairs({1.5,3.6}) do
   local hit=workspace:Raycast(pos+up*height,d,params)
   if hit and hit.Instance and hit.Instance.CanCollide then return false end
  end
  return true
 end
 local function walk()
  local src=from-up*3
  local points={}
  local n=math.ceil((src-destination).Magnitude/6)
  local direct=true;local prev=src
  for j=1,n do
   local m=src:Lerp(destination,j/n)
   local p=t.R.ground(m.X,m.Z)
   if not p or math.abs(prev.Y-p.Y)>2 or not clear(prev,p) then direct=false;break end
   point(points,p);prev=p
  end
  if direct then return points end
  local path=game:GetService("PathfindingService"):CreatePath({AgentRadius=1.55,AgentHeight=5,AgentCanJump=false,WaypointSpacing=5})
  path:ComputeAsync(from,destination+up*2.5)
  if path.Status~=Enum.PathStatus.Success then return nil end
  points={}
  for _,wp in ipairs(path:GetWaypoints()) do
   local p=wp.Position
   if (p-src).Magnitude>.35 then point(points,p) end
  end
  if #points==0 or (at(points[#points])-destination).Magnitude>6 then return nil end
  point(points,destination)
  return points
 end
 task.spawn(function()
  local ok,result=pcall(walk)
  if ok and result then done(result) else done(false) end
 end)
end
local function tunnel(t,p,list,shared)
 local r=p.soul
 local function via(x,y,z)point(list,v(x,y,z),"vault")end
 local home=t.D.councilHome(p)
 if r.home then
  local lane=8+math.floor((r.home-1)/12)*96
  via(lane,12,home.Z);via(lane,12,654);via(8,12,654)
  if shared then via(-72,12,654);via(-72,12,575);via(-72,28,527);via(-72,28,516) end
 else
  via(home.X,28,516)
  if not shared then
   local x=home.X<8 and -72 or 88
   via(x,28,516);via(x,28,527);via(x,12,575);via(x,12,654);via(8,12,654)
  end
 end
 if shared then
  via(8,28,516);via(8,28,484);via(8,56,420)
 else via(8,12,638);via(8,12,618) end
end
local function polar(center,r,theta)
 return center+v(math.sin(theta)*r,0,math.cos(theta)*r)
end
local function circleIn(list,h,slot)
 local last=at(list[#list])-h.pos
 local theta=math.atan2(last.X,last.Z)
 -- Pass between columns. Approach the side of the bench through the space between neighbours.
 local target=math.pi+(slot-1)*math.pi/4+.36
 local entry=math.floor(theta/(math.pi/6)+.5)*(math.pi/6)
 if math.abs(entry)>2.85 then entry=entry<0 and -2.618 or 2.618 end
 if last.Magnitude>21 then point(list,polar(h.pos,21,entry),"aisle") end
 theta=entry
 local diff=(target-theta+math.pi)%(2*math.pi)-math.pi
 local n=math.max(1,math.ceil(math.abs(diff)/.31))
 for j=0,n do
  local turn=theta+diff*j/n
  local ring=polar(h.pos,12,turn)
  point(list,ring,"aisle")
 end
 point(list,polar(h.pos,8.91,target),"aisle")
 point(list,h.seats[slot],"aisle")
end
function Roads.finish(t,a,points)
 local q=a.q;local h=t.halls[q.summit and 5 or q.home]
 local list={}
 point(list,a.body.PrimaryPart.Position-v(0,a.person.soul and 2.13 or 3,0))
 if a.person.soul then tunnel(t,a.person,list,q.summit)
 else for _,d in ipairs(points) do point(list,at(d)) end end
 if q.summit then
  local road=t.routes[q.home]
  point(list,road[1])
  q.mountAt=#list
  for j=2,#road do point(list,road[j],"ride") end
  q.hitchAt=#list
 end
 if q.raising then
  local f=at(list[#list])-h.pos;f=v(f.X,0,f.Z)
  point(list,h.pos+f.Unit*15,"aisle")
 else circleIn(list,h,q.slot) end
 q.route=list;q.index=2;q.distance=0;q.ridden=0;q.phase="out"
end
return Roads
