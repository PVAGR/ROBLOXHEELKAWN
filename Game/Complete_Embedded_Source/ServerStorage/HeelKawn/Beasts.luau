-- Village horses, camp hounds and hill goats. Every animal is one lasting body: it walks, waits and returns.
-- Nothing here deletes or relocates an animal to hide or reveal it. Only numbers and IDs are saved.
local B={}
B.TRUST=3
local v,cf,ang,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local pi,sin,cos,abs,min,max,sqrt=math.pi,math.sin,math.cos,math.abs,math.min,math.max,math.sqrt
local atan2=math.atan2
local COATS={
 goat={rgb(201,183,158),rgb(111,118,126),rgb(174,134,96)},
 horse={rgb(156,86,49),rgb(101,79,66),rgb(211,196,157),rgb(58,46,40),rgb(176,168,158)},
 hound={rgb(150,112,74),rgb(72,64,60),rgb(202,170,116)},
}
local NAMES={
 goat={"Sage","Heather","Lark","Yarrow","Aster","Nim"},
 horse={"Bramble","Tamsin","Ash","Clover","Juniper","Flint","Marigold","Rook","Sorrel","Willow","Pepper","Hazel"},
 hound={"Biscuit","Moss","Nettle","Pip","Tansy","Bran","Soot","Wren"},
}
local FOOD={goat="berries",horse="berries",hound="food"}
local WORD={goat="red berries",horse="berries",hound="food"}
local GAIT={goat={walk=4,trot=10,run=17,follow=7},horse={walk=6,trot=15,run=29,follow=10},hound={walk=6,trot=15,run=27,follow=6}}
local dark,ivory,leather=rgb(54,37,29),rgb(238,226,200),rgb(120,66,44)

-- {name, group, x,y,z, w,h,d, colour ("c" is the coat), tilt}
local SHAPES={
 goat={
  {"Body","body",0,1.43,0,1.18,1.15,2.21,"c"},
  {"Fleece","body",0,1.5,.12,1.31,1.23,2.24,ivory},
  {"Neck","head",0,1.97,-1.01,.72,1.37,.78,"c",-.45},
  {"Brow","head",0,2.56,-1.42,.82,.75,.93,"c"},
  {"Muzzle","head",0,2.27,-1.92,.58,.4,.52,dark,-.35},
  {"Beard","head",0,1.86,-1.84,.41,.79,.34,ivory,.13},
  {"Horn","head",.25,3.18,-1.14,.18,1.06,.23,leather,.53},
  {"Horn","head",-.25,3.18,-1.14,.18,1.06,.23,leather,.53},
  {"Ear","head",.47,2.62,-1.4,.31,.17,.29,"c"},{"Ear","head",-.47,2.62,-1.4,.31,.17,.29,"c"},
  {"Eye","head",.42,2.56,-1.65,.06,.11,.14,dark},{"Eye","head",-.42,2.56,-1.65,.06,.11,.14,dark},
  {"Collar","head",0,1.97,-1.02,.81,.25,.84,leather,-.45},
  {"Bell","head",0,1.68,-1.37,.25,.37,.31,rgb(210,156,75)},
  {"Tail","tail",0,1.78,1.22,.28,.66,.3,"c",.47},
  {"Leg","fl",-.4,.62,-.74,.29,1.21,.33,"c"},{"Leg","fr",.4,.62,-.74,.29,1.21,.33,"c"},
  {"Leg","bl",-.4,.62,.74,.29,1.21,.33,"c"},{"Leg","br",.4,.62,.74,.29,1.21,.33,"c"},
  {"Hoof","fl",-.4,.14,-.74,.31,.28,.36,dark},{"Hoof","fr",.4,.14,-.74,.31,.28,.36,dark},
  {"Hoof","bl",-.4,.14,.74,.31,.28,.36,dark},{"Hoof","br",.4,.14,.74,.31,.28,.36,dark},
 },
 horse={
  {"Chest","body",0,2.37,-1.63,2,1.79,1.28,"c",.13},
  {"Rump","body",0,2.5,1.69,2.04,1.84,1.21,"c",-.12},
  {"Blaze","head",0,4.78,-3.75,.31,.84,.08,ivory},
  {"Strap","body",-1.1,2.65,.28,.16,1.52,.22,dark},{"Strap","body",1.1,2.65,.28,.16,1.52,.22,dark},
  {"Stirrup","body",-1.17,1.97,.28,.42,.2,.62,rgb(193,137,66)},{"Stirrup","body",1.17,1.97,.28,.42,.2,.62,rgb(193,137,66)},
  {"Blanket","body",0,3.28,.12,2.21,.14,2.56,rgb(49,102,93)},
  {"Bridle","head",0,4.44,-3.58,1.41,.17,.32,leather,-.32},
  {"Nostril","head",-.29,4.23,-4.44,.16,.13,.08,rgb(34,28,25)},{"Nostril","head",.29,4.23,-4.44,.16,.13,.08,rgb(34,28,25)},
  {"Body","body",0,2.45,0,2.12,1.82,4.12,"c"},
  {"Saddle","body",0,3.45,.1,2.28,.4,1.9,leather},
  {"Neck","head",0,3.55,-2.15,1.2,2.5,1.3,"c",-.39},
  {"Mane","head",0,3.75,-1.75,.5,2.5,.7,dark,-.39},
  {"Brow","head",0,4.68,-2.89,1.3,1.25,1.7,"c"},
  {"Muzzle","head",0,4.3,-3.85,1.06,.9,1.1,dark,-.44},
  {"Ear","head",-.42,5.45,-2.55,.28,.55,.34,"c"},{"Ear","head",.42,5.45,-2.55,.28,.55,.34,"c"},
  {"Eye","head",-.66,4.85,-3.2,.08,.24,.22,dark},{"Eye","head",.66,4.85,-3.2,.08,.24,.22,dark},
  {"Tail","tail",0,1.95,2.3,.5,2.4,.55,dark,-.37},
  {"Leg","fl",-.69,1.05,-1.38,.52,1.9,.55,"c"},{"Leg","fr",.69,1.05,-1.38,.52,1.9,.55,"c"},
  {"Leg","bl",-.69,1.05,1.38,.52,1.9,.55,"c"},{"Leg","br",.69,1.05,1.38,.52,1.9,.55,"c"},
  {"Hoof","fl",-.69,.19,-1.38,.6,.38,.66,dark},{"Hoof","fr",.69,.19,-1.38,.6,.38,.66,dark},
  {"Hoof","bl",-.69,.19,1.38,.6,.38,.66,dark},{"Hoof","br",.69,.19,1.38,.6,.38,.66,dark},
 },
 hound={
  {"Body","body",0,1.15,0,.95,.85,2.1,"c"},
  {"Collar","head",0,1.55,-.95,.85,.18,.5,leather,-.4},
  {"Skull","head",0,1.85,-1.3,.85,.8,.85,"c"},
  {"Snout","head",0,1.7,-1.9,.46,.4,.6,ivory},
  {"Nose","head",0,1.82,-2.22,.22,.18,.12,dark},
  {"Ear","head",-.45,2.1,-1.15,.2,.6,.35,dark},{"Ear","head",.45,2.1,-1.15,.2,.6,.35,dark},
  {"Eye","head",-.22,1.98,-1.74,.13,.13,.05,dark},{"Eye","head",.22,1.98,-1.74,.13,.13,.05,dark},
  {"Tail","tail",0,1.6,1.3,.24,.24,1.1,"c",.6},
  {"Leg","fl",-.32,.42,-.75,.28,.85,.3,"c"},{"Leg","fr",.32,.42,-.75,.28,.85,.3,"c"},
  {"Leg","bl",-.32,.42,.75,.28,.85,.3,"c"},{"Leg","br",.32,.42,.75,.28,.85,.3,"c"},
 },
}
local tack={Collar=true,Saddle=true,Stirrup=true,Blanket=true,Strap=true,Bridle=true,Bell=true}
local PIVOT={
 goat={head=v(0,1.46,-.74),tail=v(0,1.64,1.11),fl=v(-.4,1.19,-.74),fr=v(.4,1.19,-.74),bl=v(-.4,1.19,.74),br=v(.4,1.19,.74)},
 horse={head=v(0,3,-1.5),tail=v(0,2.9,2),fl=v(-.69,1.9,-1.38),fr=v(.69,1.9,-1.38),bl=v(-.69,1.9,1.38),br=v(.69,1.9,1.38)},
 hound={head=v(0,1.4,-.9),tail=v(0,1.45,1),fl=v(-.32,.85,-.75),fr=v(.32,.85,-.75),bl=v(-.32,.85,.75),br=v(.32,.85,.75)},
}

local S={};S.__index=S
local function far(ax,az,bx,bz) return sqrt((ax-bx)^2+(az-bz)^2) end
local function turn(from,to,limit)
 local d=(to-from+pi)%(2*pi)-pi
 return from+max(-limit,min(limit,d))
end
local function rootOf(p) return p and p.model and p.model.PrimaryPart end
local function nameOf(p) return p.fullName and p:fullName() or p.name or "a traveller" end

function B.new(o)
 o.state.beasts=o.state.beasts or {next=1,list={},seeded=false}
 local s=setmetatable({data=o.state.beasts,state=o.state,root=o.root,ground=o.ground,blocked=o.blocked,
  notify=o.notify,personOf=o.personOf,threat=o.threat,find=o.find,homes=o.homes or {},
  actors={},riding={},clock=o.state.beasts.elapsed or 0,thought=0},S)
 for _,row in ipairs(s.data.list) do s:body(row) end
 if not s.data.seeded then
  for i,h in ipairs(s.homes) do
   for k=1,3 do s:add("horse",h.x+k*7-14,h.z+(k%2)*6,(i+k)%#COATS.horse+1,h) end
   for k=1,2 do s:add("hound",h.x+k*9,h.z+14,(i+k)%#COATS.hound+1,h) end
  end
  s.data.seeded=true
 end
 if o.goats and not s.data.goats then
  for i,h in ipairs(s.homes) do
   for k=1,2 do s:add("goat",h.x+19+7*k,h.z,(i+k)%3+1,h) end
  end
  s.data.goats=true
 end
 return s
end

function S:add(kind,x,z,coat,home,y)
 local d=self.data
 local g=self.ground(x,z)
 local names=NAMES[kind]
 local used={}
 for _,a in ipairs(d.list) do used[a.name]=true end
 local chosen=names[1].." "..d.next
 for _,n in ipairs(names) do if not used[n] then chosen=n;break end end
 local row={id=d.next,kind=kind,coat=coat,name=chosen,x=x,y=y or (g and g.Y) or 43,z=z,
  yaw=(d.next*2.4)%(2*pi),trust=0,homeX=home and home.x or x,homeZ=home and home.z or z}
 d.next=d.next+1;d.list[#d.list+1]=row
 return self:body(row),row
end

function S:body(row)
 local m=Instance.new("Model");m.Name=({horse="Horse ",hound="Hound ",goat="Hill goat "})[row.kind]..row.name
 if m.SetAttribute then m:SetAttribute("AnimalId",row.id);m.ModelStreamingMode=Enum.ModelStreamingMode.Atomic end
 local a={row=row,model=m,parts={},speed=0,phase=0,head=0,drawn=-1,idle=0,seed=row.id*1.7}
 local coat=COATS[row.kind][row.coat] or COATS[row.kind][1]
 a.fedAt=row.fedAt
 for _,q in ipairs(SHAPES[row.kind]) do
  local p=Instance.new("Part");p.Name=q[1];p.Size=v(q[6],q[7],q[8]);p.Color=q[9]=="c" and coat or q[9]
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Material=Enum.Material.SmoothPlastic
  if q[1]=="Blanket" then p.Material=Enum.Material.Fabric;p.Color=({rgb(43,96,84),rgb(153,69,49),rgb(59,97,133)})[1+row.id%3] end
  if q[1]=="Stirrup" or q[1]=="Bell" then p.Material=Enum.Material.Metal end
  if q[1]=="Fleece" then a.fleece=p end
  p.Parent=m
  a.parts[#a.parts+1]={part=p,group=q[2],size=p.Size,pos=v(q[3],q[4],q[5]),tilt=q[10] or 0,name=q[1]}
  if q[1]=="Body" then m.PrimaryPart=p;a.core=p end
 end
 local g=Instance.new("BillboardGui");g.Size=UDim2.fromOffset(210,40);g.StudsOffset=v(0,row.kind=="horse" and 4 or 2.4,0)
 g.MaxDistance=42;g.Parent=a.core
 local t=Instance.new("TextLabel");t.BackgroundTransparency=1;t.Size=UDim2.fromScale(1,1);t.Font=Enum.Font.Garamond
 t.TextSize=16;t.TextColor3=ivory;t.TextStrokeTransparency=.15;t.Parent=g;a.label=t
 a.prompts={}
 for i,key in ipairs({{Enum.KeyCode.L,Enum.KeyCode.ButtonX},{Enum.KeyCode.P,Enum.KeyCode.ButtonY}}) do
  local q=Instance.new("ProximityPrompt");q.KeyboardKeyCode=key[1];q.GamepadKeyCode=key[2];q.MaxActivationDistance=10
  q.HoldDuration=i==1 and .23 or .35;q.RequiresLineOfSight=false;q.UIOffset=Vector2.new(0,(i-1)*-72);q.Parent=a.core;a.prompts[i]=q
  if q.Triggered then q.Triggered:Connect(function(pl) self:prompted(pl,a,i) end) end
 end
 self.actors[row.id]=a
 self:describe(a);self:draw(a,true);m.Parent=self.root
 return a
end

function S:owned(id,kind)
 for _,a in pairs(self.actors) do
  if a.row.owner==id and a.row.kind==kind then return a end
 end
end

function S:describe(a)
 local r=a.row;local kind=r.kind
 local text,one,two
 if r.owner then
  text=r.name.."  ·  "..(r.keeper or "a friend").."'s "..kind..(r.stay and "  ·  waiting" or "")
  if a.alert then text=r.name.." growls  ·  a wolf is near" end
  one=a.rider and "Dismount" or (kind=="horse" and "Ride" or kind=="goat" and "Brush fleece" or "Find berries")
  if not a.rider then two=r.stay and "Follow me" or "Wait here" end
 else
  text=r.trust>0 and (r.name.."  ·  "..(r.friendName or "Trust").."  "..r.trust.."/"..B.TRUST) or (r.name.."  ·  wild "..kind.."  ·  "..WORD[r.kind])
  one="Offer "..WORD[r.kind]
 end
 if r.youngUntil then text=r.name.."   ·   "..r.childName.." of "..self.actors[r.dam].row.name;one=nil;two=nil end
 a.label.Text=text
 a.label.Visible=a.rider==nil
 for _,q in ipairs(a.parts) do if tack[q.name] then q.part.Transparency=r.owner and 0 or 1 end end
 if a.fleece then a.fleece.Transparency=(r.nextBrush or 0)>self.clock and 1 or 0 end
 if a.model.SetAttribute then a.model:SetAttribute("Keeper",r.owner);a.model:SetAttribute("Trust",r.trust) end
 for i,q in ipairs(a.prompts) do
  local action=i==1 and one or two
  q.ObjectText=r.name;q.ActionText=action or "";q.Enabled=action~=nil
 end
end

function S:say(p,text)
 if self.notify then self.notify(p,text) end
 return text
end

-- One offering at a time; trust is remembered with the animal.
function S:near(p,a,reach)
 local root=rootOf(p);local r=a.row
 if not root or not p.alive or p.deathPending or p.observerMode or p.councilDuty or p.bedSession or not p.identityKey then return false end
 local x=root.Position
 if far(x.X,x.Z,r.x,r.z)>reach or abs(x.Y-3-r.y)>3.6 then return false end
 return not self.blocked or not self.blocked(v(r.x,r.y+1.6,r.z),v(x.X,x.Y-1.4,x.Z))
end
function S:brush(p,a)
 local r=a.row
 if self.riding[p] then return self:say(p,"Dismount before you brush the goat.") end
 if r.kind~="goat" or r.owner~=p.identityKey or not self:near(p,a,9) then return self:say(p,"Stand beside your goat first.") end
 local left=math.ceil((r.nextBrush or 0)-self.clock)
 if left>0 then return self:say(p,r.name.." needs "..left.." more seconds to grow a coat.") end
 if p:freeFor("fiber")<2 then return self:say(p,"Make room for two fiber first.") end
 local n=p:addItem("fiber",2)
 if n>0 then r.nextBrush=self.clock+120;self:describe(a) end
 return self:say(p,"Brushed "..r.name.." and gathered "..n.." fiber.")
end
function S:offer(p,a)
 local r=a.row;local kind=r.kind
 if r.youngUntil then return self:say(p,r.name.." is still growing. Let it stay with its family.") end
 if self.riding[p] then return self:say(p,"Dismount before feeding another animal.") end
 if not self:near(p,a,10) or not p.inventory then return self:say(p,"Come closer on open ground.") end
 if not r.owner and r.friend and r.friend~=p.identityKey and (r.untilTime or 0)>self.clock then return self:say(p,r.name.." is eating with "..r.friendName..".") end
 if r.owner then return self:say(p,r.owner==p.identityKey and (r.name.." already trusts you.") or (r.name.." belongs to someone else.")) end
 if self:owned(p.identityKey,kind) then return self:say(p,"You already care for a "..kind..". One is enough to feed.") end
 if a.fedAt and self.clock-a.fedAt<4 then return self:say(p,r.name.." is still eating. Give it a moment.") end
 local item=FOOD[kind]
 if (p.inventory[item] or 0)<1 then return self:say(p,"Bring some "..WORD[kind].." to offer "..r.name..".") end
 p.inventory[item]=p.inventory[item]-1
 if r.friend~=p.identityKey or (r.untilTime or 0)<=self.clock then r.trust=0 end
 r.friend=p.identityKey;r.friendName=nameOf(p);r.untilTime=self.clock+40
 a.fedAt=self.clock;r.fedAt=self.clock;a.goal=nil;a.speed=0;r.trust=r.trust+1
 if r.trust>=B.TRUST then
  r.owner=p.identityKey;r.keeper=nameOf(p);r.playerKeeper=p.isPlayer==true;r.trust=B.TRUST;r.stay=false;r.friend=nil;r.friendName=nil;r.untilTime=nil
  self:describe(a)
  return self:say(p,r.name.." trusts you now.")
 end
 self:describe(a)
 return self:say(p,r.name.." takes it from your hand. "..(B.TRUST-r.trust).." more should do it.")
end

function S:mount(p,a)
 local root=rootOf(p)
 if a.row.kind~="horse" or a.row.owner~=p.identityKey or a.rider or self.riding[p] or not self:near(p,a,1.35) then return false end
 if abs(root.Position.Y-3-a.row.y)>1.8 then return false end
 if not a.row.riding then a.row.rides=(a.row.rides or 0)+1 end
 a.row.riding=true;a.mountedBody=p.model;a.root=root;a.idle=0;a.called=nil;a.seek=nil
 if p.model.SetAttribute then
  p.model:SetAttribute("Saddled",a.row.name)
  a.joints={}
  for _,j in ipairs(p.model:GetDescendants()) do
   if j:IsA("Motor6D") and j.C0 then
    local n=j.Name
    -- Place the hips just above the saddle. Keep the physics root on its
    -- ordinary walking path so mounting never changes collision or ownership.
    if n=="RootJoint" or n=="Root" or j.Part0==root and j.Part1 and (j.Part1.Name=="Torso" or j.Part1.Name=="LowerTorso") then
     local hipY
     if j.Part1 then
      local joint=j.Part1:FindFirstChild("Left Hip") or j.Part1:FindFirstChild("LeftHipRigAttachment")
      if joint and joint:IsA("Attachment") then hipY=joint.Position.Y
      elseif joint and joint:IsA("Motor6D") then hipY=joint.C0.Position.Y end
     end
     local neutral=(j.C0*j.C1:Inverse()):PointToWorldSpace(v(0,hipY or -1,0))
     local lift=math.clamp(3.65-3-neutral.Y+.1,.5,2.4)
     a.joints[j]=j.C0;j.C0=cf(0,lift,.1)*j.C0
    elseif n:find("Hip") or n:find("Shoulder") then
     local f=j.C0;local d=n:find("Left") and -1 or 1
     local hip=n:find("Hip")
     local offset=hip and v(d*.18,0,0) or v(0,0,0)
     local bend=hip and (n:find(" ") and .87 or 1.18) or .64
     a.joints[j]=f;j.C0=cf(f.Position+offset)*ang(bend,0,hip and d*.46 or -d*.12)*(f-f.Position)
    elseif n:find("Knee") or n:find("Elbow") then
     local f=j.C0
     a.joints[j]=f;j.C0=cf(f.Position)*ang(n:find("Knee") and -1.1 or .42,0,0)*(f-f.Position)
    end
   end
  end
 end
 a.rider=p;a.goal=nil;a.lastRider=root.Position;a.heading=nil;a.boardOffset=v(a.row.x-root.Position.X,a.row.y+3-root.Position.Y,a.row.z-root.Position.Z);a.settle=.16;a.row.stay=false;self.riding[p]=a;p.hkMounted=true
 self:describe(a)
 return true
end

-- The horse is left where the ride ended and steps aside.
function S:release(p)
 local a=self.riding[p]
 p.hkMounted=false
 if not a then return end
 for j,f in pairs(a.joints or {}) do if j.Parent then j.C0=f end end
 if a.mountedBody and a.mountedBody.Parent then a.mountedBody:SetAttribute("Saddled",nil) end
 a.joints=nil;a.boardOffset=nil;a.settle=nil;a.root=nil;a.mountedBody=nil;a.row.riding=false;a.row.stay=p.isPlayer==true
 a.rider=nil;self.riding[p]=nil;a.speed=0;a.idle=0;a.called=nil;a.heading=nil;a.nextRide=self.clock+3
 local h=a.row.yaw
 a.goal={x=a.row.x+cos(h)*3,z=a.row.z-sin(h)*3,speed=5,stop=.5}
 self:describe(a)
end

function S:call(p,a)
 local root=rootOf(p)
 if not root then return end
 a.row.stay=false;a.called=self.clock+40;a.seek=nil
 a.goal={x=root.Position.X,z=root.Position.Z,stop=4}
 self:describe(a)
end

-- The one command behind the Ride button.
function S:toggle(p)
 if self.riding[p] then local n=self.riding[p].row.name;self:release(p);return n.." waits where you dismounted." end
 local root=rootOf(p)
 if not root then return "Return to your body first." end
 local mine=self:owned(p.identityKey,"horse")
 if mine then
  if mine.climb then mine.climb=nil;mine.goal=nil;mine.row.stay=true;self:describe(mine);return mine.row.name.." will wait." end
  if self:mount(p,mine) then return "Up on "..mine.row.name..". Press Ride or L to dismount." end
  if self:near(p,mine,9) then
   mine.climb=p;mine.boardUntil=self.clock+5;mine.row.stay=false;mine.called=nil;mine.goal=nil
   return mine.row.name.." is stepping closer. Hold still to mount."
  end
  self:call(p,mine)
  local d=math.floor(far(root.Position.X,root.Position.Z,mine.row.x,mine.row.z))
  return d>250 and (mine.row.name.." is "..d.." studs off and has started walking to you.") or (mine.row.name.." is coming. Ride when it reaches you.")
 end
 local near,best=nil,10.01
 for _,a in pairs(self.actors) do
  local d=far(root.Position.X,root.Position.Z,a.row.x,a.row.z)
  if a.row.kind=="horse" and not a.row.owner and d<best and self:near(p,a,10) then near,best=a,d end
 end
 if near then return self:offer(p,near) end
 return "Walk up to a wild horse with berries. Herds graze beside each village."
end

function S:prompted(player,a,which)
 local p=self.personOf and self.personOf(player)
 if not p then return end
 if which==1 and a.rider==p then self:say(p,self:toggle(p));return end
 if not self:near(p,a,10) then return end
 local r=a.row
 if not r.owner then if which==1 then self:offer(p,a) end return end
 if r.owner~=p.identityKey then self:say(p,r.name.." belongs to "..(r.keeper or "someone else")..".") return end
 if which==2 then
  if a.rider then return end
  r.stay=not r.stay;a.goal=nil;a.called=nil;a.seek=nil;a.climb=nil;a.speed=0;self:describe(a)
  self:say(p,r.name..(r.stay and " will wait here." or " will follow you."))
 elseif r.kind=="horse" then self:say(p,self:toggle(p))
 elseif r.kind=="goat" then self:brush(p,a)
 else
  local spot=self.find and self.find(v(r.x,r.y,r.z))
  if not spot then self:say(p,r.name.." sniffs about but finds no ripe berries nearby.") return end
  r.stay=false;a.called=nil;self:describe(a);a.seek={x=spot.X,z=spot.Z,untilTime=self.clock+25};self:say(p,r.name.." has caught a scent. Follow!")
 end
end

local function tripLength(p,pos)
 local goal=p.navigation and p.navigation.target or p.directTravel and p.directTravel.target or p.moveTarget
 return goal and far(goal.X,goal.Z,pos.X,pos.Z) or 0
end

function S:companion(p,a,dt)
 local r=a.row;local root=rootOf(p)
 if not root or p.observerMode or p.bedSession or p.councilDuty or a.climb then a.goal=nil;return end
 local pos=root.Position
 local d=far(pos.X,pos.Z,r.x,r.z)
 local npc=not p.isPlayer
 if a.seek then
  if far(r.x,r.z,a.seek.x,a.seek.z)<3.1 then self:say(p,r.name.." has reached the berry patch.");a.seek=nil;a.goal=nil;r.stay=true;self:describe(a)
  elseif self.clock>a.seek.untilTime then a.seek=nil;a.goal=nil
  else a.goal={x=a.seek.x,z=a.seek.z,stop=3};return end
 end
 if r.kind=="horse" and npc then
  local trip=tripLength(p,pos)
  if p.moveTarget and trip>45 and not p.councilDuty and (a.nextRide or 0)<=self.clock and not r.stay then
   if d<=1.35 and self:mount(p,a) then return end
   if d<80 then a.goal={x=pos.X,z=pos.Z,stop=.6,speed=24};return end
  end
 end
 if r.stay then return end
 if a.called and self.clock>=a.called then a.called=nil;a.goal=nil end
 if a.called and self.clock<a.called then
  if d>4.5 then a.goal={x=pos.X,z=pos.Z,stop=4} else a.called=nil;a.goal=nil end
  return
 end
 local lead=GAIT[r.kind].follow
 if d<lead and a.goal then a.goal=nil end
 if d>lead+4 and (r.kind=="hound" and d<220 or d<70) then
  local side=(r.id%2==0) and 1 or -1
  a.goal={x=pos.X+side*3,z=pos.Z+3,stop=lead*.5}
 end
end

local function wander(s,a)
 local r=a.row
 if a.climb or a.goal or (a.rest or 0)>s.clock or r.stay then return end
 a.wanders=(a.wanders or 0)+1
 local n=r.id*37+a.wanders*101
 local cx,cz=r.owner and r.x or r.homeX,r.owner and r.z or r.homeZ
 local reach=r.owner and 8 or 26
 a.goal={x=cx+sin(n)*reach,z=cz+cos(n*1.3)*reach,speed=GAIT[r.kind].walk*.55,stop=1}
 a.rest=s.clock+7+(n%11)
end

-- Slow decisions. Movement itself happens in move().
-- A resident can walk out to the local paddock. Keep a free horse for the player.
function S:visit(p,i,chosen)
 local home=self.homes[i];local root=rootOf(p)
 if not home or not root or not p.identityKey or self.riding[p] or self:owned(p.identityKey,"horse") then return end
 local pos=root.Position;local count,best,score=0,nil,math.huge
 for _,r in ipairs(self.data.list) do
  if r.kind=="horse" and r.homeX==home.x and not r.owner then
   count=count+1
   if (not chosen or chosen==r.id) and (not r.friend or r.friend==p.identityKey or (r.untilTime or 0)<=self.clock) then
    local d=far(pos.X,pos.Z,r.x,r.z)
    local cost=d-(r.friend==p.identityKey and 300 or 0)
    if d<=220 and cost<score then best=self.actors[r.id];score=cost end
   end
  end
 end
 if count>1 then return best end
end

-- Keep the family herd small. Pair only adult animals in reach of one
-- another and secure a ration before adding a body or changing the register.
function S:nursery(i,tick,season,year,pool)
 local h=self.homes[i]
 if not h or season~="Spring" or pool.food<8 or #self.data.list>=36 then return end
 local herd={}
 for _,r in ipairs(self.data.list) do
  if r.homeX==h.x then herd[#herd+1]=r end
 end
 if #herd>=12 then return end
 for _,a in ipairs(herd) do
  if a.owner and not a.riding and not a.youngUntil and not a.dam and a.litter~=year and far(a.x,a.z,h.x,h.z)<38 then
   for _,b in ipairs(herd) do
    if a~=b and a.kind==b.kind and not b.youngUntil and not b.riding and not b.dam and b.litter~=year and far(a.x,a.z,b.x,b.z)<14 then
     local x,z=a.x+2.6,a.z+1.4
     local ok,g=self:walkable(self.actors[a.id],x,z)
     if ok and g and not (self.threat and self.threat(g,36)) then
      local coat=(a.id+b.id+year)%2==0 and a.coat or b.coat
      local actor,r=self:add(a.kind,x,z,coat,h,g.Y)
      a.litter=year;b.litter=year;pool.food=pool.food-1
      r.dam=a.id;r.sire=b.id;r.youngUntil=tick+2200;r.born=tick;r.growth=.57
      r.childName=({horse="foal",goat="kid",hound="pup"})[r.kind]
      self:describe(actor);self:draw(actor,true)
      return a.name.." and "..b.name.." had a "..r.childName.." in the pasture. The keepers named it "..r.name.."."
     end
    end
   end
  end
 end
end
function S:think(people,tick)
 local by={}
 for _,p in ipairs(people) do if p.alive and p.identityKey then by[p.identityKey]=p end end
 self.people=by
 -- Old entitlements attach to an existing horse at its real grazing spot.
 local old=self.state.horses
 if old then
  for id in pairs(old) do
   local root=by[id] and rootOf(by[id])
   if root and not self:owned(id,"horse") then
    local best,at=nil,math.huge
    for _,r in ipairs(self.data.list) do
     if r.kind=="horse" and not r.owner and r.trust==0 then
      local d=far(r.x,r.z,root.Position.X,root.Position.Z)
      if d<at then best=r;at=d end
     end
    end
    if best then
     best.owner=id;best.keeper=nameOf(by[id]);best.playerKeeper=by[id].isPlayer==true;best.trust=B.TRUST
     self:describe(self.actors[best.id]);old[id]=nil
    end
   elseif self:owned(id,"horse") then old[id]=nil end
  end
 end
 for p,a in pairs(self.riding) do
  if not p.alive or p.observerMode or p.councilDuty then self:release(p)
  elseif not p.isPlayer then
   local root=rootOf(p)
   if not root or not p.moveTarget or tripLength(p,root.Position)<10 then
    a.idle=a.idle+1
    if a.idle>=8 then self:release(p) end
   else a.idle=0 end
  end
 end
 local wild={}
 for _,a in pairs(self.actors) do
  local r=a.row
  local owner=r.owner and by[r.owner]
  if r.owner and not owner then
   -- A lost keeper frees the animal. Grace covers a body that is still loading.
   a.missing=(a.missing or 0)+1
   if a.missing>600 and not r.playerKeeper then
    r.owner=nil;r.keeper=nil;r.trust=0;r.riding=false;r.stay=false
    a.goal=nil;a.seek=nil;a.called=nil;a.climb=nil
    self:describe(a)
   end
  else a.missing=0;if owner and owner.isPlayer then r.playerKeeper=true end end
  if not r.owner then
   if r.friend and (r.untilTime or 0)<=self.clock then
    r.friend=nil;r.friendName=nil;r.trust=0;r.untilTime=nil;self:describe(a)
   end
   local key=r.kind..r.homeX;wild[key]=(wild[key] or 0)+1
  end
  if r.riding and not a.rider and owner then
   if not self:mount(owner,a) then r.riding=false;r.stay=true;self:describe(a) end
  end
  if not a.rider then
   if owner then self:companion(owner,a,.4) end
   if not r.owner then
    if not (a.fedAt and self.clock-a.fedAt<8) then wander(self,a) end
   end
  end
  if r.youngUntil then
   if tick>=r.youngUntil then r.growth=1;r.youngUntil=nil;self:describe(a)
   else
    r.growth=.57+.43*math.clamp((tick-r.born)/2200,0,1)
    local dam=self.actors[r.dam].row
    if far(r.x,r.z,dam.x,dam.z)>5 then a.goal={x=dam.x,z=dam.z,stop=3.6,speed=10} end
   end
  end
  if not r.youngUntil and r.kind=="hound" then
   local near=self.threat and self.threat(v(r.x,r.y,r.z),40) or nil
   if near and not r.stay and (near-v(r.x,r.y,r.z)).Magnitude<30 then
    a.goal={x=near.X,z=near.Z,speed=14,stop=6,guard=true}
   elseif a.goal and a.goal.guard then a.goal=nil end
   if (near~=nil)~=(a.alert==true) then a.alert=near~=nil;self:describe(a) end
  end
 end
 -- Residents who carry enough may befriend a wild animal they are already beside.
 if tick%10==0 then
  for _,p in ipairs(people) do
   local root=rootOf(p)
   if root and p.alive and not p.isPlayer and not p.isChild and not p.councilDuty and not p.soul and not (p.task and p.task.type=="tameHorse") then
    for _,a in pairs(self.actors) do
     local r=a.row;local item=FOOD[r.kind]
     if r.kind=="goat" and r.owner==p.identityKey and not self.riding[p] and (p.inventory.fiber or 0)<4 and (r.nextBrush or 0)<=self.clock and p.freeFor and self:near(p,a,7) and p:freeFor("fiber")>=2 then
      self:brush(p,a);break
     end
     if not self.riding[p] and not r.owner and not r.youngUntil and (not p.needs or p.needs.hunger>.55) and (wild[r.kind..r.homeX] or 0)>1 and (p.inventory[item] or 0)>=(r.kind=="horse" and 4 or 3) and not self:owned(p.identityKey,r.kind)
      and self:near(p,a,9) and (not r.friend or r.friend==p.identityKey or (r.untilTime or 0)<=self.clock) then self:offer(p,a);if r.owner then wild[r.kind..r.homeX]=wild[r.kind..r.homeX]-1 end;break end
    end
   end
  end
 end
 -- Keep a finite herd. Free animals are never spawned at an unseen camera.
end

function S:counts()
 local state={horses=0,goats=0,hounds=0,tame=0,riders=0,rides=0,safetyStops=0,waterStops=0}
 for _,a in pairs(self.actors) do
  local r=a.row
  state[r.kind.."s"]=state[r.kind.."s"]+1
  if r.owner then state.tame=state.tame+1 end
  if a.rider then state.riders=state.riders+1 end
  for _,key in ipairs({"rides","safetyStops","waterStops"}) do state[key]=state[key]+(r[key] or 0) end
 end
 return state
end
function S:list(p,i)
 local out={};local root=rootOf(p)
 for _,r in ipairs(self.data.list) do
  if r.homeX==self.homes[i].x then
   local a=self.actors[r.id];local status
   if r.youngUntil then status="Growing · "..r.childName
   elseif a.rider then status="Riding"
   elseif a.climb then status="Approaching rider"
   elseif a.seek then status="Tracking berries"
   elseif not r.owner then
    local wait=math.ceil(4-self.clock+(r.fedAt or -5))
    status=wait>0 and ("Eating   "..wait.."s") or ("Trust   "..r.trust.." / 3")
   elseif r.kind=="goat" then
    local wait=math.ceil((r.nextBrush or 0)-self.clock)
    status=wait>0 and ("Fleece in "..wait.."s") or "Ready to brush"
   elseif a.alert then status="Wolf nearby"
   else status=r.stay and "Waiting" or a.called and "Coming to you" or a.goal and "Following" or "Resting" end
   local who=r.keeper or r.friendName or "Wild"
   who=who:gsub("^HeelKawnian%d+%s+",""):gsub("^Wanderer%d+%s+","")
   out[#out+1]={id=r.id,name=r.name,kind=({horse="Horse",hound="Hound",goat="Hill goat"})[r.kind],keeper=who,mine=r.owner==p.identityKey,status=status,rides=r.rides or 0,distance=root and math.floor(far(root.Position.X,root.Position.Z,r.x,r.z)+.5)}
  end
 end
 return out
end
function S:goat(p)
 local a=self:owned(p.identityKey,"goat")
 if a then return self:brush(p,a) end
 local root=rootOf(p);local best=10.01
 for _,g in pairs(self.actors) do
  if g.row.kind=="goat" and not g.row.owner and self:near(p,g,best) then
   a=g;best=far(root.Position.X,root.Position.Z,g.row.x,g.row.z)
  end
 end
 if a then return self:offer(p,a) end
 return "Stand beside a wild hill goat with red berries."
end

function S:walkable(a,x,z)
 local g=self.ground(x,z,a.row.y)
 if not g or abs(g.Y-a.row.y)>3.5 then return false end
 if self.blocked and self.blocked(v(a.row.x,a.row.y+1.6,a.row.z),v(x,g.Y+1.6,z)) then return false end
 return true,g
end

function S:ridden(a,dt)
 local p=a.rider;local root=rootOf(p);local r=a.row
 if not root or root~=a.root or p.model~=a.mountedBody or p.deathPending or not p.alive or p.observerMode or p.councilDuty or p.bedSession or a.row.owner~=p.identityKey then self:release(p) return end
 local pos=root.Position
 local moved=far(pos.X,pos.Z,a.lastRider.X,a.lastRider.Z)
 local g=self.ground(pos.X,pos.Z,pos.Y-3)
 -- A sudden relocation or a descent underground leaves the horse behind.
 if moved>max(3.5,dt*52) or abs(pos.Y-a.lastRider.Y)>max(4,dt*58) then
  self:release(p);r.stay=true;a.goal=nil;r.safetyStops=(r.safetyStops or 0)+1;self:describe(a)
  self:say(p,r.name.." lost your trail and is waiting where you parted.");return
 end
 if not g then self:release(p);r.stay=true;r.waterStops=(r.waterStops or 0)+1;a.goal=nil;self:describe(a);self:say(p,r.name.." waits on the bank. Look for a bridge.");return end
 if g and pos.Y<g.Y-10 then
  -- A horse cannot climb back out of a tunnel, so it stays where the sky is.
  self:release(p);a.goal=nil;r.stay=true;self:describe(a)
  self:say(p,r.name.." will not go below ground. It waits at the entrance.") return
 end
 a.lastRider=pos;a.speed=moved/max(dt,.001)
 if moved>.05 then a.heading=atan2(pos.X-r.x,pos.Z-r.z) end
 local look=root.CFrame and root.CFrame.LookVector
 if look then a.heading=atan2(look.X,look.Z) end
 local at=pos
 if a.boardOffset then
  a.settle=max(0,a.settle-dt);at=pos+a.boardOffset*(a.settle/.16)
  if a.settle==0 then a.boardOffset=nil end
 end
 r.x,r.y,r.z=at.X,at.Y-3,at.Z;r.yaw=turn(r.yaw,a.heading or r.yaw,dt*10)
end

function S:step(a,dt)
 local r=a.row;local q=a.goal;local gait=GAIT[r.kind]
 if not q then a.speed=max(0,a.speed-30*dt) return end
 local d=far(q.x,q.z,r.x,r.z)
 if d<=(q.stop or 1) then a.goal=nil;a.speed=0 return end
 local want=q.speed or (d>40 and gait.run or d>12 and gait.trot or gait.walk)
 a.speed=a.speed+max(-30*dt,min(16*dt,want-a.speed))
 local step=min(d,a.speed*dt)
 local h=atan2(q.x-r.x,q.z-r.z)
 for _,off in ipairs({0,.6,-.6,1.3,-1.3}) do
  local x,z=r.x+sin(h+off)*step,r.z+cos(h+off)*step
  local safe,g=self:walkable(a,x,z)
  if safe then
   r.x,r.z=x,z;r.yaw=turn(r.yaw,h+off,6*dt);a.stuck=0
   r.y=r.y+(g.Y-r.y)*min(1,dt*9)
   return
  end
 end
 a.stuck=(a.stuck or 0)+dt;a.speed=0
 if a.stuck>2 then
  a.goal=nil;a.stuck=0;a.rest=self.clock+4
  if a.called then
   a.called=nil
   for _,p in pairs(self.people or {}) do
    if p.identityKey==r.owner then self:say(p,r.name.." cannot find a way across from there. Try a bridge or walk back.") end
   end
  end
 end
end

function S:draw(a,force)
 local r=a.row;local moving=a.speed>.6
 if not force and not moving and not a.rider and self.clock-a.drawn<.25 then return end
 a.drawn=self.clock
 local m=a.model
 if m and m.SetAttribute then
  local rider=a.rider and a.rider.isPlayer and a.rider.player
  m:SetAttribute("RiderId",rider and rider.UserId or nil)
  m:SetAttribute("Base",rider and cf(r.x,r.y,r.z)*ang(0,r.yaw+pi,0) or nil)
 end
 local base=cf(r.x,r.y,r.z)*ang(0,r.yaw+pi,0)
 local swing=moving and sin(a.phase)*min(.62,.22+a.speed*.015) or 0
 local resting=not moving and not a.rider
 local down=0
 if resting and r.kind~="hound" and not r.stay and (self.clock+a.seed)%13<5 then down=r.kind=="horse" and -1.28 or -1.17 end
 a.head=a.head+(down-a.head)*(force and 1 or .35)
 local wag=sin(self.clock*(r.kind=="hound" and r.owner and 9 or 2)+a.seed)*(r.kind=="hound" and r.owner and .5 or .14)
 for _,q in ipairs(a.parts) do
  local turnBy
  if q.group=="head" then turnBy=ang(a.head,0,0)
  elseif q.group=="tail" then turnBy=ang(0,wag,0)
  elseif q.group=="fl" or q.group=="br" then turnBy=ang(swing,0,0)
  elseif q.group=="fr" or q.group=="bl" then turnBy=ang(-swing,0,0) end
  local pivot=turnBy and PIVOT[r.kind][q.group]
  local scale=r.growth or 1
  if r.growth and a.scale~=scale then q.part.Size=q.size*scale end
  local f=pivot and (base*cf(pivot*scale)*turnBy*cf((q.pos-pivot)*scale)) or (base*cf(q.pos*scale))
  q.part.CFrame=f*ang(q.tilt,0,0)

 end
 a.scale=r.growth
end

function S:move(dt)
 local real=dt;dt=min(dt,.125);self.clock=self.clock+dt;self.data.elapsed=self.clock
 for _,a in pairs(self.actors) do
  a.realDt=real
  if a.fleece and a.fleece.Transparency==1 and self.clock>=(a.row.nextBrush or 0) then self:describe(a) end
  if a.climb then
   local p=a.climb;local root=rootOf(p)
   if not root or self.clock>a.boardUntil or not self:near(p,a,10) then
    a.climb=nil;a.goal=nil;a.row.stay=true;self:describe(a)
    if root then self:say(p,a.row.name.." is waiting. Stand beside it on level ground to ride.") end
   elseif self:mount(p,a) then a.climb=nil;self:say(p,"Up on "..a.row.name..". Use L to dismount.")
   else a.goal={x=root.Position.X,z=root.Position.Z,stop=.6,speed=7} end
  end
  if a.rider then self:ridden(a,dt) else self:step(a,dt) end
  a.phase=(a.phase+a.speed*dt*(a.row.kind=="horse" and .72 or 1.2))%(2*pi)
  self:draw(a)
 end
end

return B
