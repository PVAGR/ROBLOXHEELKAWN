-- Narrow test double for server wiring and event dispatch. Ground is a horizontal
-- plane, rotations and animation are omitted. No network, rendering or physics.
math.randomseed(42)
local clock=10
os.clock=function()return clock end
math.clamp=function(x,a,b)assert(a<=b);return math.min(math.max(a,x),b)end
math.sign=function(x)return x>0 and 1 or x<0 and -1 or 0 end
math.atan2=math.atan;math.round=function(x)return math.floor(x+.5)end
table.create=function(n,x)local a={} if x~=nil then for i=1,n do a[i]=x end end return a end
table.clone=function(t)local a={}for k,v in pairs(t) do a[k]=v end return setmetatable(a,getmetatable(t))end
table.clear=function(t)for k in pairs(t) do t[k]=nil end end
table.find=function(t,x)for i,v in ipairs(t) do if v==x then return i end end end
table.freeze=function(t)return t end
string.split=function(k,del)local t={} for v in k:gmatch('[^'..del..']+')do t[#t+1]=v end return t end
unpack=table.unpack
local function blank()return {}end
local function noop()end
local function identity(a)return a end
Random={new=function()return {NextNumber=function(_,a,b)return (a or 0)+math.random()*((b or 1)-(a or 0)) end,NextInteger=function(_,a,b)return math.random(a,b)end}end}
local vec={}
function V(x,y,z)
 if type(x)=='table' then return x end
 return setmetatable({X=x or 0,Y=y or 0,Z=z or 0,__type='Vector3'},vec)
end
function vec:__index(k)
 if k=='Magnitude' then return math.sqrt(self:Dot(self)) elseif k=='Unit' then return self/self.Magnitude end
 return vec[k]
end
function vec:Dot(b)return self.X*b.X+self.Y*b.Y+self.Z*b.Z end
function vec:Cross(b)return V(self.Y*b.Z-self.Z*b.Y,self.Z*b.X-self.X*b.Z,self.X*b.Y-self.Y*b.X)end
function vec.__add(a,b)return V(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
function vec.__sub(a,b)return V(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
function vec.__mul(a,b)if type(a)=='number' then return b*a end if type(b)=='table' then return V(a.X*b.X,a.Y*b.Y,a.Z*b.Z)end return V(a.X*b,a.Y*b,a.Z*b)end
function vec.__div(a,b)return a*(1/b)end
function vec.__unm(a)return a*(-1)end
function vec.__eq(a,b)return a.X==b.X and a.Y==b.Y and a.Z==b.Z end
function vec:Lerp(b,f)return self+(b-self)*f end
Vector3={new=V,zero=V(),one=V(1,1,1),xAxis=V(1),yAxis=V(0,1),zAxis=V(0,0,1)}
Vector2={new=function(x,y) local a=V(x,y,0);a.__type="Vector2";return a end}
local cf={}
cf.__index=cf
local function frame(x,y,z)
 local v=V(x,y,z)
 return setmetatable({Position=v,p=v,X=v.X,Y=v.Y,Z=v.Z,LookVector=V(0,0,-1),UpVector=V(0,1),RightVector=V(1),__type='CFrame'},cf)
end
function cf:rotationOnly()return frame()end
cf.__index=function(self,k)if k=="Rotation" then return self:rotationOnly() end;return cf[k] end
function cf.__mul(a,b)if b.Position then return frame(a.Position+b.Position)end return a.Position+b end
function cf.__add(a,b)return frame(a.Position+b)end
function cf.__sub(a,b)return frame(a.Position-b)end
function cf:GetComponents()return self.X,self.Y,self.Z,1,0,0,0,1,0,0,0,1 end
function cf:PointToObjectSpace(p)return p-self.Position end
function cf:PointToWorldSpace(p)return p+self.Position end
function cf:VectorToObjectSpace(v)return v end
function cf:VectorToWorldSpace(v)return v end
function cf:ToObjectSpace(v)return v-self.Position end
function cf:ToOrientation()return 0,0,0 end
function cf:Inverse()return frame(-self.Position) end
function cf:Lerp(b,n)return frame(self.Position:Lerp(b.Position,n))end
CFrame={new=frame,fromOrientation=function()return frame()end,lookAt=function(a)return frame(a)end,Angles=function()return frame()end,fromMatrix=function(a)return frame(a)end,identity=frame()}
function typeof(x)return type(x)=='table' and x.__type or type(x) end
local function paint(a,b,c)return {R=a,G=b,B=c,Lerp=identity,__type='Color3'}end
Color3={new=paint,fromRGB=function(a,b,c)return paint(a/255,b/255,c/255)end,fromHSV=paint}
UDim={new=function(s,n)return {Scale=s or 0,Offset=n or 0}end}
UDim2={new=function(a,b,c,d)return {X=UDim.new(a,b),Y=UDim.new(c,d)}end,fromOffset=function(x,y)return UDim2.new(0,x,0,y)end,fromScale=function(x,y)return UDim2.new(x,0,y,0)end}
for _,k in ipairs({'ColorSequence','ColorSequenceKeypoint','NumberRange','NumberSequence','NumberSequenceKeypoint','TweenInfo','RaycastParams','OverlapParams','BrickColor','PhysicalProperties','Font'})do _G[k]={new=blank}end
Region3={new=function(a,b)return {Size=b-a,CFrame=frame((a+b)/2),ExpandToGrid=identity}end}
Enum=setmetatable({},{__index=function(t,k)
 local a=setmetatable({},{__index=function(b,n)local v={Name=n,__type='EnumItem',Value=1};b[n]=v;return v end})
 t[k]=a;return a
end})
local waiting={}
local function resume(c,...)
 local ok,why=coroutine.resume(c,...)
 if not ok then error(debug.traceback(c,why))end
 if coroutine.status(c)~='dead' then waiting[c]=why end
end
local function launch(f,...)
 local c=coroutine.create(f);resume(c,...);return c
end
local function sleep(n)if not select(2,coroutine.running()) then local before=clock; coroutine.yield(clock+(n or .02));return clock-before end return .02 end
task={wait=sleep,spawn=launch,defer=launch,delay=function(n,f,...)local args=table.pack(...);launch(function()sleep(n);f(table.unpack(args,1,args.n))end)end,cancel=function(t)waiting[t]=nil end}
tick=os.clock;wait=sleep
local function signal(name)
 local e={key=name}
 function e:Connect(f)
  local c={Connected=true,fn=f};function c:Disconnect()self.Connected=false end
  self[#self+1]=c;return c
 end
 function e:Fire(...)for i=1,#self do local c=self[i];if c.Connected then launch(c.fn,...)end end end
 function e:Wait()return coroutine.yield(self)end
 return e
end
local events={}
for n in ('Event Changed Heartbeat RenderStepped PreSimulation Stepped Died MessageOut CharacterAdded CharacterRemoving PlayerAdded PlayerRemoving OnServerEvent OnClientEvent InputBegan InputChanged InputEnded Activated MouseClick MouseButton1Click MouseButton1Down MouseButton1Up MouseEnter MouseLeave MouseMoved SelectionGained SelectionLost FocusLost Focused ChildAdded ChildRemoved DescendantAdded DescendantRemoving AncestryChanged Button1Down Button1Up Button2Down Button2Up Move Idled Chatted Running StateChanged Touched Triggered'):gmatch('%w+')do events[n]=true end
local inst,mt={},{}
function mt:__index(k)
 local v=inst[k] or self._p[k]
 if v~=nil then return v end
 if events[k] then self._p[k]=signal(k);return self._p[k]end
 for _,child in ipairs(self._kids)do if child.Parent==self and child.Name==k then return child end end
end
function mt:__newindex(k,v)
 local p=self._p
 if k=="MaxDistance" and p.ClassName=="TextLabel" then error("MaxDistance is not a valid member of TextLabel") end
 if p.ClassName=="ProximityPrompt" and k=="UIOffset" then assert(typeof(v)=="Vector2","ProximityPrompt.UIOffset requires Vector2") end
 if p.ClassName=="BillboardGui" and k=="StudsOffset" then assert(typeof(v)=="Vector3","BillboardGui.StudsOffset requires Vector3") end
 if p[k]==v then return end
 p[k]=v
 if k=='Parent' and v then
  v._kids[#v._kids+1]=self
  if v._p.ChildAdded then v.ChildAdded:Fire(self)end
  local a=v;while a do if a._p.DescendantAdded then a.DescendantAdded:Fire(self)end a=a.Parent end
 elseif k=='Position' and typeof(v)=='Vector3' then p.CFrame=frame(v)
 elseif k=='CFrame' then p.Position=v.Position end
 if self._watch[k] then self._watch[k]:Fire()end
 if p.Changed then p.Changed:Fire(k)end
end
local function new(kind,parent,name)
 local p={__type='Instance',ClassName=kind,Name=name or kind,Position=V(),CFrame=frame(),Size=V(1,1,1),AbsoluteSize=V(1280,720),AbsoluteWindowSize=V(1280,720),CanvasPosition=V(),AbsolutePosition=V(),Visible=true,Enabled=true,Value=0,Health=100,MaxHealth=100,WalkSpeed=16,MoveDirection=V(),AssemblyLinearVelocity=V(),AssemblyAngularVelocity=V(),HipHeight=2,FloorMaterial=Enum.Material.Grass,Transparency=0,Text='',TextBounds=V(),TextSize=14,ViewportSize=V(1280,720)}
 local n=setmetatable({_p=p,_kids={},_attr={},_watch={}},mt);n.Parent=parent;return n
end
Instance={new=new}
function inst:IsA(c)
 return self.ClassName==c or c=='Instance' or c=='BasePart' and ({Part=true,MeshPart=true,WedgePart=true,UnionOperation=true,Terrain=true})[self.ClassName] or c=='GuiObject' and (self.ClassName:match('^Text') or self.ClassName:find('Frame')) or false
end
function inst:GetChildren()local a={} for _,q in ipairs(self._kids)do if q.Parent==self then a[#a+1]=q end end return a end
function inst:GetDescendants()local a={} local function collect(t)for _,v in ipairs(t:GetChildren())do a[#a+1]=v;collect(v)end end collect(self);return a end
function inst:FindFirstChild(k,deep)
 for _,q in ipairs(deep and self:GetDescendants() or self:GetChildren())do if q.Name==k then return q end end
end
function inst:FindFirstChildOfClass(k)for _,q in ipairs(self:GetChildren())do if q:IsA(k)then return q end end end
inst.FindFirstChildWhichIsA=inst.FindFirstChildOfClass
function inst:IsDescendantOf(v)return self.Parent and (self.Parent==v or self.Parent:IsDescendantOf(v)) or false end
function inst:WaitForChild(k,n)local o=self:FindFirstChild(k);if n then return o end return assert(o,'missing fixture: '..k)end
function inst:GetAttribute(k)return self._attr[k]end
function inst:SetAttribute(k,v)if self._attr[k]~=v then self._attr[k]=v;if self._watch['#'..k]then self._watch['#'..k]:Fire()end end end
function inst:GetPropertyChangedSignal(k)self._watch[k]=self._watch[k] or signal(k);return self._watch[k]end
function inst:GetAttributeChangedSignal(k)return self:GetPropertyChangedSignal('#'..k)end
function inst:Destroy()self.Parent=nil end
function inst:Clone()local c=new(self.ClassName,nil,self.Name);c._p=table.clone(self._p);c._p.Parent=nil;c._attr=table.clone(self._attr);for _,kid in ipairs(self:GetChildren())do kid:Clone().Parent=c end;return c end
function inst:PivotTo(t)local d=t.Position-self:GetPivot().Position;for _,v in ipairs(self:GetDescendants())do if v:IsA('BasePart')then v.Position=v.Position+d end end self.CFrame=t end
function inst:GetPivot()return self.PrimaryPart and self.PrimaryPart.CFrame or self.CFrame end
function inst:MoveTo(t)self.WalkToPoint=t end
function inst:Move(t)self.MoveDirection=t end
function inst:ScaleTo(n)self.scale=n end
function inst:GetScale()return self.scale or 1 end
function inst:CanSetNetworkOwnership()return true end
function inst:SetNetworkOwner(o)self.owner=o;self.auto=false end
function inst:GetNetworkOwner()return self.owner end
function inst:GetNetworkOwnershipAuto()return self.auto==true end
function inst:SetNetworkOwnershipAuto()self.auto=true end
function inst:GetState()return Enum.HumanoidStateType.Running end
function inst:GetService(k)return self:FindFirstChild(k) or new(k,self)end
function inst:IsStudio()return true end
function inst:IsServer()return true end
function inst:GetPlayers()return self.LocalPlayer and {self.LocalPlayer} or {}end
function inst:CollisionGroupsAreCollidable(a,b)return a~=b end
function inst:Raycast(origin,dir,filter)
 if fakeHit and filter and filter.FilterType==Enum.RaycastFilterType.Exclude and math.abs(origin.Y-64.5)<.1 and not (filter and (filter.FilterType==Enum.RaycastFilterType.Whitelist or filter.FilterType==Enum.RaycastFilterType.Include)) then return fakeHit end
 if dir.Y>=0 or origin.Y<60 or origin.Y+dir.Y>60 then return nil end
 local p=origin+dir*((60-origin.Y)/dir.Y)
 return {Instance=workspace.Terrain,Position=p,Distance=(p-origin).Magnitude,Normal=V(0,1),Material=Enum.Material.Grass}
end
function inst:ReadVoxels(r,res)
 local filled=r.CFrame.Y<=60
 return {{{filled and Enum.Material.Grass or Enum.Material.Air}}},{{{filled and 1 or 0}}}
end
function inst:GetMouse()return self.Mouse end
function inst:GetFocusedTextBox()return nil end
function inst:IsKeyDown(k)return pressed==k end
function inst:GetMouseLocation()return V(600,300)end
function inst:WorldToScreenPoint(v)return V(720,330,10),true end
function inst:Create()return new('Tween')end
function inst:GetGuiInset()return V(0,36),V()end
function inst:JSONEncode(x)return '{}'end
local guid=0
function inst:GenerateGUID()guid=guid+1;return string.format('00000000-0000-4000-8000-%012d',guid)end
function inst:Fire(...)self.Event:Fire(...)end
function inst:FireServer(...)self.OnServerEvent:Fire(game.Players.LocalPlayer,...)end
packets={}
function inst:FireClient(_,d,...)if type(d)=='table' and d.type then packets[d.type]=d end;self.OnClientEvent:Fire(d,...)end
function inst:FireAllClients(...)self.OnClientEvent:Fire(...)end
for _,k in ipairs({'WriteVoxels','FillBlock','RegisterCollisionGroup','CollisionGroupSetCollidable','Play','BindToClose','BindActionAtPriority','UnbindAction','BindAction','SetCoreGuiEnabled','SendNotification','AddReplicationFocus','RemoveReplicationFocus'})do inst[k]=noop end
inst.GetPartBoundsInBox=blank;inst.GetGuiObjectsAtPosition=blank;inst.GetPartsInPart=blank
game=new('DataModel');game.PlaceId=0;game.JobId='';game.CreatorId=1
workspace=game:GetService('Workspace');workspace.CurrentCamera=new('Camera',workspace)
new('Terrain',workspace);workspace.Terrain:SetAttribute('HeelKawnSeed',4401);workspace.Terrain:SetAttribute('HeelKawnTerrainRev',13)
workspace:SetAttribute('HeelKawnDecorSeed',4401)
for _,k in ipairs({'Players','ServerStorage','ReplicatedStorage','ServerScriptService','RunService','UserInputService'})do game:GetService(k)end
for _,k in ipairs({'Log','Mode','CivData','PlayerAction','Chat','Ambience','DuplicateAction'})do new('RemoteEvent',game.ReplicatedStorage,'HeelKawn'..k)end
function pump(n)
 for _=1,n do
  clock=clock+.05
  local r=game.RunService
  r.PreSimulation:Fire(.05)
  r.Heartbeat:Fire(.05)
  local batch={}
  for c,q in pairs(waiting)do if q==r.Heartbeat or q==r.RenderStepped or type(q)=='number' and q<=clock then batch[#batch+1]=c end end
  for _,c in ipairs(batch)do if waiting[c] then waiting[c]=nil;resume(c,.05) end end
  r.RenderStepped:Fire(.05)
  assert((workspace:GetAttribute('HeelKawnStartupError') or '')=='',workspace:GetAttribute('HeelKawnStartupError'))
 end
end
local files={}
function source(path,txt)
 local n=game
 for k in path:gmatch('[^/]+')do n=n:FindFirstChild(k) or new('Folder',n,k) end
 n.ClassName='ModuleScript';files[n]={s=txt,path=path}
end
function require(n)
 local q=assert(files[n],tostring(n)..' module unavailable')
 if not q.ready then
  q.ready=true
  q.v=assert(load(q.s,'@'..q.path,'t',setmetatable({script=n},{__index=_G,__newindex=_G})))()
 end
 return q.v
end
warn=function(...)print('WARN',...)end
game:GetService('Lighting').ClockTime=8
function inst:IsRunning()return true end
function inst:IsClient()return false end
function inst:CreateEditableMesh()return nil end
inst.GetTagged=blank
local fmt=string.format
string.format=function(s,...)
 local a=table.pack(...);local i=0
 for code in s:gmatch('%%[+ #%.%-0-9]*([%a%%])')do
  if code~='%' then i=i+1 end
  if code:match('[diuoxX]') and type(a[i])=='number' then a[i]=math.modf(a[i])end
 end
 return fmt(s,table.unpack(a,1,a.n))
end
RaycastParams.new=function()return {AddToFilter=noop}end;OverlapParams=RaycastParams
events.Destroying=true;events.Completed=true;events.InputEnded=true;events.LastInputTypeChanged=true;events.TextBoxFocused=true;events.WindowFocusReleased=true;events.TextBoxFocusReleased=true;events.AbsoluteContentSize=nil;inst.GetTextSize=function()return V(100,18)end
function inst:FindFirstAncestorOfClass(k)local a=self.Parent;while a do if a:IsA(k)then return a end;a=a.Parent end end
function inst:FindFirstAncestor(k)local a=self.Parent;while a do if a.Name==k then return a end;a=a.Parent end end
inst.SetMaterialColor=noop
events.MouseButton2Click=true;events.MouseButton2Down=true;events.MouseButton2Up=true
inst.Stop=noop;inst.Pause=noop;inst.Resume=noop;inst.AdjustSpeed=noop
function inst:PlayLocalSound(s) s.Playing=true end
function inst:GetFullName()return self.Name end
function inst:GetServerTimeNow()return clock end
function inst:GetPlayerFromCharacter(x)return self.LocalPlayer and self.LocalPlayer.Character==x and self.LocalPlayer end
inst.BindToRenderStep=noop;inst.UnbindFromRenderStep=noop
events.PlayerChatted=true;events.CharacterAppearanceLoaded=true;events.MouseWheelForward=true;events.MouseWheelBackward=true
events.Destroying=true;events.TweenCompleted=true
function inst:FindFirstAncestorWhichIsA(k) return self:FindFirstAncestorOfClass(k)end
function inst:GetPlayersInGroup()return {}end
function inst:GetNetworkPing()return .05 end
inst.GetInstanceAddedSignal=signal;inst.GetInstanceRemovedSignal=signal
inst.GetSoundId=blank;inst.GetTouchingParts=blank
function inst:ClearAllChildren() for _,v in ipairs(self:GetChildren())do v:Destroy()end end
inst.CaptureFocus=noop;inst.Clear=noop
function inst:InvokeServer(...)return self.OnServerInvoke(game.Players.LocalPlayer,...)end
