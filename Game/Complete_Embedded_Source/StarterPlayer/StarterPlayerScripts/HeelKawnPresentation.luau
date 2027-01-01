-- Keep texture loading independent of interaction and animation setup.
task.defer(function()
 local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
 require(shared:WaitForChild("HeelKawnMaterials")).start()
end)

-- Client presentation only. The original interaction targets stay authoritative.
local ContentProvider = game:GetService("ContentProvider")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

-- Beasts sets Motor6D offsets on legacy rigs. R15 AnimationConstraint rigs
-- require a client pose applied after animation, without changing attachments.
local riders = {}
local function pose(j)
 if j:IsA("Motor6D") then return CFrame.identity end
 local n=j.Name
 if not j.Attachment0 or not j.Attachment1 then return CFrame.identity end
 local left=n:find("Left") and -1 or 1
 local rest=j.C0
 if n=="Root" or n=="RootJoint" then
  local hip=j.Part1 and j.Part1:FindFirstChild("LeftHipRigAttachment")
  local hipY=(rest*j.C1:Inverse()):PointToWorldSpace(hip and hip.Position or Vector3.new(0,-1,0)).Y
  return rest:Inverse()*CFrame.new(0,math.clamp(.75-hipY,.5,2.4),.1)*rest
 end
 local rotation=rest.Rotation
 local bend=CFrame.identity
 if n:find("Hip") then
  bend=CFrame.new(left*.18,0,0)*CFrame.Angles(1.18,0,left*.46)
 elseif n:find("Knee") then bend=CFrame.Angles(-1.1,0,0)
 elseif n:find("Shoulder") then bend=CFrame.Angles(.64,0,-left*.12)
 elseif n:find("Elbow") then bend=CFrame.Angles(.42,0,0) end
 return rotation:Inverse()*bend*rotation
end
local function watch(character)
 local function refresh()
  if not character:GetAttribute("Saddled") then
   for joint in pairs(riders[character] or {}) do
    if joint.Parent then joint.Transform = CFrame.identity end
   end
   riders[character] = nil
   return
  end
  local list = {}
  for _,j in ipairs(character:GetDescendants()) do
   if (j:IsA("Motor6D") or j:IsA("AnimationConstraint")) and (j.Name=="Root" or j.Name=="RootJoint" or j.Name=="Waist"
    or j.Name:find("Hip") or j.Name:find("Shoulder") or j.Name:find("Knee") or j.Name:find("Elbow")) then
    list[j]=pose(j)
   end
  end
  riders[character] = list
 end
 character:GetAttributeChangedSignal("Saddled"):Connect(refresh)
 character.DescendantAdded:Connect(function(j)
  if riders[character] and (j:IsA("AnimationConstraint") or j:IsA("Motor6D")) then task.defer(refresh) end
 end)
 character.Destroying:Connect(function() riders[character] = nil end)
 refresh()
end
local function bind(player)
 player.CharacterAdded:Connect(watch)
 player.CharacterRemoving:Connect(function(c) riders[c] = nil end)
 if player.Character then watch(player.Character) end
end
Players.PlayerAdded:Connect(bind)
for _,p in ipairs(Players:GetPlayers()) do bind(p) end
RunService.PreSimulation:Connect(function()
 for _,joints in pairs(riders) do
  for j,target in pairs(joints) do
   if j.Parent then j.Transform = target end
  end
 end
end)

-- Keep one fetch result per distinct asset pair. A failed texture can use the
-- mesh silhouette. Failed geometry needs the original primitive instead.
local checks = {}
local missingMesh,missingSkin=0,0
local palette = {
 HKCanopyMesh={Enum.Material.Grass,Color3.fromRGB(86,127,69)},
 HKStrawHatMesh={Enum.Material.Fabric,Color3.fromRGB(208,176,105)},
 HKPropMesh_hearth={Enum.Material.Slate,Color3.fromRGB(99,90,85)},
 HKPropMesh_workbench={Enum.Material.WoodPlanks,Color3.fromRGB(144,105,67)},
 HKPropMesh_chest={Enum.Material.WoodPlanks,Color3.fromRGB(100,65,44)},
 HKPropMesh_garden_bed={Enum.Material.Ground,Color3.fromRGB(99,70,48)},
 HKTrunkMesh={Enum.Material.Wood,Color3.fromRGB(119,77,49)},
 HKBackpackMesh={Enum.Material.Leather,Color3.fromRGB(129,78,48)},
 HKKettleHelmMesh={Enum.Material.Metal,Color3.fromRGB(119,132,139)},
 HKPropMesh_bed={Enum.Material.Fabric,Color3.fromRGB(169,116,76)},
 HKPropMesh_stockpile_shed={Enum.Material.WoodPlanks,Color3.fromRGB(128,90,55)}
}
local function restore(part)
 if part:GetAttribute("HKLegacyFoliageHidden") then
  part.Transparency=1
  part.CastShadow=false
  return
 end
 local alpha=part:GetAttribute("HKBeforeVisual")
 if alpha~=nil then
  part.Transparency=alpha
  part.CastShadow=part:GetAttribute("HKBeforeShadow")==true
 end
end
local failedPlants=setmetatable({},{__mode="k"})
local function restorePlantPart(part)
 if part:GetAttribute("HKLegacyFoliageHidden") then
  part.Transparency=1
  part.CastShadow=false
 elseif part:GetAttribute("HKMeshVisual") then
  part.Transparency=1
 elseif part:GetAttribute("HKSanctuaryPresentationSuppressed") then
  part.Transparency=1
 elseif part:GetAttribute("HKBeforeVisual")~=nil then
  local parent=part.Parent
  local liveReplacement=false
  if parent then
   for _,child in ipairs(parent:GetChildren()) do
    if child:IsA("MeshPart") and (child.Name=="HKCanopyMesh" or child.Name=="HKTrunkMesh") and child.Transparency<1 then liveReplacement=true;break end
   end
  end
  if not liveReplacement then restore(part) else part.Transparency=1 end
  if CollectionService then CollectionService:AddTag(part,"HKFoliage") end
 end
end
local function fallback(m)
 local parent=m.Parent
 if not parent then return end
 if m.Name=="HKKettleHelmMesh" or m.Name=="HKStrawHatMesh" then
  local hat=parent.Parent and parent.Parent:FindFirstChild("House colours")
  if hat then for _,p in ipairs(hat:GetChildren()) do
   if p:GetAttribute("HKVisualOwner")=="Head" then restore(p) end
  end end
 elseif m.Name=="HKCanopyMesh" or m.Name=="HKTrunkMesh" then
  failedPlants[parent]=true
  restorePlantPart(parent)
  for _,p in ipairs(parent:GetChildren()) do
   if p:IsA("BasePart") then
    restorePlantPart(p)
   end
  end
 else
  restore(parent)
 end
 m.Transparency=1
end
local function paint(part,result)
 if not part.Parent then return end
 if result.geometry then fallback(part)
 elseif result.texture then
  local style=palette[part.Name] or {Enum.Material.Wood,Color3.fromRGB(137,102,71)}
  part.TextureID=""
  part.Material=style[1]
  part.Color=style[2]
 end
end
local legacyWatch=setmetatable({},{__mode="k"})
local function check(part)
 if part:IsA("MeshPart") and part:GetAttribute("HKMeshVisual") and part.Parent then
  for _,sibling in ipairs(part.Parent:GetChildren()) do
   if sibling:IsA("BasePart") and sibling.Name:match("^Foliage") then sibling.Transparency=1;sibling.CastShadow=false end
  end
 end
 if part:IsA("BasePart") and part.Name:match("^Foliage") then
  if not legacyWatch[part] then
   legacyWatch[part]=true
   part:GetAttributeChangedSignal("HKLegacyFoliageHidden"):Connect(function()
    if part.Parent and part:GetAttribute("HKLegacyFoliageHidden") then restorePlantPart(part) end
   end)
  end
  local parent=part.Parent
  local replacement=parent and parent:FindFirstChildWhichIsA("MeshPart")
  if replacement and replacement:GetAttribute("HKMeshVisual") then part.Transparency=1;part.CastShadow=false;return end
 end
 if part:IsA("BasePart") and part:GetAttribute("HKLegacyFoliageHidden") then restorePlantPart(part);return end
 if failedPlants[part.Parent] and part:IsA("BasePart") then restorePlantPart(part);return end
 if not part:IsA("MeshPart") or not part:GetAttribute("HKMeshVisual") then return end
 local mesh,texture=part.MeshId,part.TextureID
 if mesh=="" then fallback(part);return end
 local key=mesh.."|"..texture
 local found=checks[key]
 if found then
  if found.waiting then table.insert(found.waiting,part) else paint(part,found) end
  return
 end
 local result={waiting={part}}
 checks[key]=result
 task.spawn(function()
  for attempt=1,2 do
   local geometry,skin=nil,texture=="" and true or nil
   local ok=pcall(function()
    ContentProvider:PreloadAsync({part},function(id,status)
     local n=id:match("%d+")
     if id==mesh or (n and n==mesh:match("%d+")) then geometry=status==Enum.AssetFetchStatus.Success
     elseif id==texture or (n and n==texture:match("%d+")) then skin=status==Enum.AssetFetchStatus.Success end
    end)
   end)
   result.geometry=not ok or geometry~=true
   result.texture=skin~=true
   if not result.geometry and not result.texture then break end
   if attempt==1 then task.wait(.5) end
  end
  if result.geometry then missingMesh+=1 elseif result.texture then missingSkin+=1 end
  Players.LocalPlayer:SetAttribute("HKFallbackMeshes",missingMesh)
  Players.LocalPlayer:SetAttribute("HKFallbackTextures",missingSkin)
  local waiting=result.waiting
  result.waiting=nil
  for _,m in ipairs(waiting) do paint(m,result) end
 end)
end
workspace.DescendantAdded:Connect(check)
for _,m in ipairs(workspace:GetDescendants()) do check(m) end

-- Decorative meshes are non-queryable. Intersect the view segment with
-- their oriented boxes so foliage never takes over harvesting raycasts.
local axes={"X","Y","Z"}
local function intersects(part,origin,delta)
 local cf=part.CFrame
 local o=cf:PointToObjectSpace(origin)
 local d=cf:VectorToObjectSpace(delta)
 local size=part.Size*.5
 local lo,hi=0,1
 for _,axis in ipairs(axes) do
  local a,b,h=o[axis],d[axis],size[axis]+.3
  if math.abs(b)<.0001 then
   if math.abs(a)>h then return false end
  else
   local u,v=(-h-a)/b,(h-a)/b
   lo=math.max(lo,math.min(u,v))
   hi=math.min(hi,math.max(u,v))
   if lo>hi then return false end
  end
 end
 return true
end
local faded={}
local nearby={}
local function fadeStep(part,blocked,dt)
 local row=faded[part]
 if not part.Parent then faded[part]=nil;return end
 local current=part.LocalTransparencyModifier
 if not row then
  if not blocked or current>=.92 then return end
  row={base=current,last=current}
  faded[part]=row
 elseif math.abs(current-row.last)>.0001 then
  -- Another local effect changed the baseline while the part was obstructing the view.
  row.base=current
 end
 local target=blocked and math.max(row.base,.92) or row.base
 local nextAlpha=current+(target-current)*(1-math.exp(-(blocked and 32 or 16)*dt))
 if math.abs(nextAlpha-target)<.002 then
  nextAlpha=target
  if not blocked then faded[part]=nil end
 end
 part.LocalTransparencyModifier=nextAlpha
 row.last=nextAlpha
end
local elapsed=1
RunService:BindToRenderStep("HeelKawnSight",Enum.RenderPriority.Camera.Value+1,function(dt)
 local camera=workspace.CurrentCamera
 local character=Players.LocalPlayer.Character
 local head=character and character:FindFirstChild("Head")
 local active=camera and head and (camera.CFrame.Position-head.Position).Magnitude<48
 elapsed+=dt
 if active and elapsed>=.12 then
  elapsed=0
  table.clear(nearby)
  for _,part in ipairs(CollectionService:GetTagged("HKFoliage")) do
   if part.Transparency<1 and (part.Position-head.Position).Magnitude<65+part.Size.Magnitude*.5 then nearby[part]=true end
  end
 end
 for part in pairs(faded) do
  if not active or not nearby[part] then fadeStep(part,false,dt) end
 end
 if not active then elapsed=1;return end
 local eye=camera.CFrame.Position
 local delta=head.Position-eye
 local root=character:FindFirstChild("HumanoidRootPart")
 local torso=root and root.Position-eye
 for part in pairs(nearby) do
  if not part.Parent then nearby[part]=nil;faded[part]=nil
  else fadeStep(part,intersects(part,eye,delta) or (torso and intersects(part,eye,torso)),dt) end
 end
end)

-- Your mount is simulated on the server. Draw it under your body each frame so it
-- never trails behind, keeping the server's leg and head animation.
do
 local mine,offsets,written
 local search=0
 RunService:BindToRenderStep("HeelKawnMount",Enum.RenderPriority.Camera.Value-1,function(dt)
  local character=Players.LocalPlayer.Character
  local root=character and character:FindFirstChild("HumanoidRootPart")
  local humanoid=character and character:FindFirstChildOfClass("Humanoid")
  if not root then return end
  if mine and (not mine.Parent or mine:GetAttribute("RiderId")~=Players.LocalPlayer.UserId) then
   mine=nil;if humanoid then humanoid.CameraOffset=Vector3.zero end
  end
  if not mine then
   search+=dt
   if search<.2 then return end
   search=0
   local folder=workspace:FindFirstChild("Animals")
   for _,model in ipairs(folder and folder:GetChildren() or {}) do
    if model:GetAttribute("RiderId")==Players.LocalPlayer.UserId then mine,offsets,written=model,{},{};break end
   end
   if not mine then return end
  end
  local base=mine:GetAttribute("Base")
  if typeof(base)~="CFrame" then return end
  local look=Vector3.new(root.CFrame.LookVector.X,0,root.CFrame.LookVector.Z)
  if look.Magnitude<.01 then return end
  local ground=root.Position-Vector3.new(0,3,0)
  local drawn=CFrame.lookAt(ground,ground+look.Unit)
  for _,part in ipairs(mine:GetChildren()) do
   if part:IsA("BasePart") then
    if part.CFrame~=written[part] then offsets[part]=base:ToObjectSpace(part.CFrame) end
    part.CFrame=drawn*offsets[part];written[part]=part.CFrame
   end
  end
  -- Look over the neck and ears, not through them.
  if humanoid then humanoid.CameraOffset=Vector3.new(0,1.6,0) end
 end)
end

-- One readable label wins where several would overlap: the nearest.
do
 local labels,hidden={},{}
 local function note(item) if item:IsA("BillboardGui") then labels[item]=true end end
 for _,item in ipairs(workspace:GetDescendants()) do note(item) end
 workspace.DescendantAdded:Connect(note)
 workspace.DescendantRemoving:Connect(function(item) labels[item]=nil;hidden[item]=nil end)
 local wait=0
 RunService.Heartbeat:Connect(function(dt)
  wait+=dt
  if wait<.15 then return end
  wait=0
  local camera=workspace.CurrentCamera
  if not camera then return end
  local shown={}
  for gui in pairs(labels) do
   local at=gui.Adornee or gui.Parent
   local place=at and (at:IsA("BasePart") and at.Position or at:IsA("Attachment") and at.WorldPosition or at:IsA("Model") and at:GetPivot().Position)
   if place and (gui.Enabled or hidden[gui]) then
    local world=place+gui.StudsOffset+gui.StudsOffsetWorldSpace
    local point,visible=camera:WorldToViewportPoint(world)
    local distance=(camera.CFrame.Position-world).Magnitude
    if visible and distance<=gui.MaxDistance then
     local size=gui.AbsoluteSize
     local w=size.X>0 and size.X or gui.Size.X.Offset
     local h=size.Y>0 and size.Y or gui.Size.Y.Offset
     -- Always-on-top labels take precedence over ordinary ones.
     if w>0 and h>0 then shown[#shown+1]={gui=gui,x=point.X-w/2,y=point.Y-h/2,w=w,h=h,d=distance-(gui.AlwaysOnTop and 1e6 or 0)} end
    elseif hidden[gui] then gui.Enabled=true;hidden[gui]=nil end
   end
  end
  table.sort(shown,function(a,b) return a.d<b.d end)
  local kept={}
  for _,row in ipairs(shown) do
   local covered=false
   for _,k in ipairs(kept) do
    if row.x<k.x+k.w and k.x<row.x+row.w and row.y<k.y+k.h and k.y<row.y+row.h then covered=true;break end
   end
   if covered then
    if row.gui.Enabled then row.gui.Enabled=false;hidden[row.gui]=true end
   else
    kept[#kept+1]=row
    if hidden[row.gui] then row.gui.Enabled=true;hidden[row.gui]=nil end
   end
  end
 end)
end
