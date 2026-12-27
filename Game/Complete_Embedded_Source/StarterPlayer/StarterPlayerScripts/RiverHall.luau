-- Council desk and a local, distance-limited river bestiary.
local players=game:GetService("Players")
local me=players.LocalPlayer
local pg=me:WaitForChild("PlayerGui")
local nav=pg:WaitForChild("HeelKawnUINavigation")
local store=game:GetService("ReplicatedStorage")
local send=store:WaitForChild("HeelKawnPlayerAction")
local receive=store:WaitForChild("HeelKawnCivData")
local input=game:GetService("UserInputService")
local run=game:GetService("RunService")
local v,cf,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local offset=UDim2.fromOffset
local sin,cos=math.sin,math.cos
local gui=Instance.new("ScreenGui");gui.Name="HKRiverHall";gui.ResetOnSpawn=false;gui.DisplayOrder=24;gui.Parent=pg
local dark,paper,pale,gold,card,green=rgb(17,35,39),rgb(249,239,211),rgb(180,206,198),rgb(252,201,125),rgb(33,57,59),rgb(43,99,87)
local tones={rgb(30,104,97),rgb(144,68,44),rgb(59,82,129)}
local function node(parent,kind,x,y,w,h,col)
 local o=Instance.new(kind);o.Position=offset(x,y);o.Size=offset(w,h);o.BorderSizePixel=0
 if col then o.BackgroundColor3=col;local r=Instance.new("UICorner");r.CornerRadius=UDim.new(0,7);r.Parent=o else o.BackgroundTransparency=1 end
 o.Parent=parent;return o
end
local function label(parent,x,y,w,h,text,size,col)
 local o=node(parent,"TextLabel",x,y,w,h);o.Text=text;o.TextWrapped=true;o.TextSize=size;o.TextColor3=col or paper
 o.TextXAlignment=Enum.TextXAlignment.Left;o.Font=Enum.Font.GothamMedium;return o
end
local function button(parent,x,y,w,h,text,f,color)
 local o=node(parent,"TextButton",x,y,w,h,color or green);o.Text=text;o.TextSize=14;o.TextColor3=paper
 o.Font=Enum.Font.GothamMedium;o.TextWrapped=true;o.Activated:Connect(f);return o
end
local frame=node(gui,"Frame",0,0,800,510,dark);frame.Name="RiverHall";frame.AnchorPoint=Vector2.new(.5,.5);frame.Position=UDim2.fromScale(.5,.5);frame.Visible=false;frame.Active=true
local marker=node(gui,"Frame",0,54,340,33,dark);marker.AnchorPoint=Vector2.new(.5,0);marker.Position=UDim2.new(.5,0,0,54);marker.Visible=false
local guide=label(marker,10,0,294,33,"",13,gold)
local model,track
local selected,page,entry,animal,edge=1,1,1,1,1
local pending=0
local function ask(cmd)
 send:FireServer("riverCouncil",cmd,selected)
end
button(marker,306,2,30,29,"×",function() track=nil;marker.Visible=false end)

local function playerRoot()
 local b=me.Character
 return b and b.PrimaryPart
end
local function tickNow()
 return workspace:GetAttribute("RiverTick") or 0
end
local function point(i,t)
 local a=model.routes[i];local f=.5+.4*cos(t*.025+i*3)
 return v(a[1]+(a[3]-a[1])*f,40,a[2]+(a[4]-a[2])*f)
end
local function trackPoint(kind,n)
 nav:Fire("Close");frame.Visible=false
 local focus=pg:FindFirstChild("HeelKawnChronicleFocus")
 if me:GetAttribute("HeelKawnObserverMode") and model and focus then
  track=nil
  if kind=="town" then focus:Fire(model.towns[n].center,model.towns[n].name,false)
  else focus:Fire(point(n,tickNow()),"River atlas",false) end
 else track={kind,n} end
end
local function bearing(goal)
 local r=playerRoot();if not r then return "" end
 local d=goal-r.Position
 local dirs={"N","NE","E","SE","S","SW","W","NW"}
 return dirs[math.floor(math.atan2(d.X,-d.Z)*4/math.pi+.5)%8+1].."  ·  "..math.floor(d.Magnitude).." studs"
end
label(frame,22,9,203,42,"Three Fires",32,gold).Font=Enum.Font.Garamond
local top=label(frame,214,10,476,36,"Gathering the councils…",14,pale)
button(frame,731,11,50,32,"X",function() nav:Fire("Close");frame.Visible=false end,card)
local msg=label(frame,20,466,760,38,"",14,gold)
local tabs,sections,links={},{},{}
local render
for i=1,3 do
 tabs[i]=button(frame,20+(i-1)*255,57,249,51,"…",function()
  selected=i;entry=1;page=1;msg.Text="";ask("view")
 end,tones[i])
end
for i,name in ipairs({"Village watch","Council votes","River atlas"}) do
 sections[i]=node(frame,"Frame",20,160,760,301);sections[i].Visible=false
 links[i]=button(frame,20+(i-1)*255,117,249,34,name,function() page=i;msg.Text="";if model then render() end end,card)
end
local a=sections[1]
local left=node(a,"Frame",0,0,343,300,card)
local right=node(a,"Frame",353,0,407,300,card)
local watch=label(left,15,8,315,37,"",22,gold)
local goods=label(left,15,48,315,38,"",14,pale)
local progress={}
for i=1,4 do progress[i]=node(left,"Frame",15+(i-1)*79,94,73,8,dark) end
local taskText=label(left,15,109,313,68,"",15)
button(left,15,183,152,41,"Give 1 wood",function() ask("wood") end)
button(left,175,183,152,41,"Give 1 stone",function() ask("stone") end)
local locate=button(left,15,237,312,47,"Track store",function() trackPoint("town",selected) end,dark)
local pulse=label(right,14,6,380,33,"",14,gold)
local evidence=label(right,14,37,380,51,"",14)
local line=label(right,14,92,380,70,"",15,pale)
button(right,14,166,61,30,"Prev",function()entry=math.min(#model.news,entry+1);render()end,dark)
button(right,80,166,61,30,"Next",function()entry=math.max(1,entry-1);render()end,dark)
local note=label(right,151,161,242,40,"",13,gold)
local letters=button(right,14,204,378,44,"Creator’s Board",function() ask("letters") end)
local ai=label(right,14,252,377,44,"",12,pale)
local b=sections[2]
local treaties={}
for i=1,3 do treaties[i]=button(b,0,(i-1)*101,229,94,"",function()edge=i;render()end,card) end
local detail=node(b,"Frame",239,0,521,297,card)
local outcome=label(detail,14,6,493,68,"",16,gold)
local votesA=label(detail,14,75,493,91,"",14,paper)
local votesB=label(detail,14,168,493,91,"",14,paper)
local nextVote=label(detail,14,258,493,35,"",13,pale)
local c=sections[3]
local chart=node(c,"Frame",0,0,315,300,card)
local function plot(x,z) return 153+.1015*x,146+.1015*z end
local icons,fish={},{}
for i=1,3 do icons[i]=node(chart,"Frame",0,0,10,10,tones[i]) end
for i=1,4 do fish[i]=node(chart,"Frame",0,0,10,10,gold) end
local selfDot=node(chart,"Frame",0,0,7,7,paper)
label(chart,12,5,260,24,"N   ↑      •  You       ◆  River life",13,pale)
local list={}
for i=1,4 do list[i]=button(c,326,47*(i-1),434,41,"",function()animal=i;render()end,card) end
label(c,328,187,430,55,"Reach the head within 48 studs. Each first sighting earns one Origins preview. Track the beast from either bank.",14,pale)
button(c,326,247,205,50,"Track creature",function()trackPoint("animal",animal)end)
button(c,540,247,220,50,"Record sighting",function()ask("survey")end)
render=function()
 local m=model
 local lit=0
 for i,t in ipairs(m.towns) do
  if t.watch.lit then lit=lit+1 end
  tabs[i].Text=(selected==i and "◆  " or "")..t.name.."  ·  "..t.count.." residents\n"..t.mail.." letters   /   "..(t.watch.lit and "Lit" or (t.watch.wood+t.watch.stone).."/4 watch")
  tabs[i].BackgroundColor3=selected==i and tones[i] or card
  sections[i].Visible=i==page;links[i].BackgroundColor3=i==page and green or card
  local x,y=plot(t.center.X,t.center.Z);icons[i].Position=offset(x,y)
 end
 local t=m.towns[selected];local q=t.watch
 top.Text=(m.warden and "◆  River Warden" or lit==3 and "All three fires burn" or lit.." / 3 beacons lit").."     ·     "..t.name.."     ·     "..bearing(t.center)
 watch.Text=q.lit and "Watch established" or "Light the beacon"
 goods.Text="Village stores     "..t.wood.." wood     "..t.stone.." stone     "..t.food.." food"
 for i,o in ipairs(progress) do o.BackgroundColor3=i<=q.wood+q.stone and gold or dark end
 taskText.Text=q.lit and "The watch now protects this store. Visit the next council or survey the river." or "Bring "..(2-q.wood).." wood and "..(2-q.stone).." stone to this store. A lit beacon protects food from raids."
 locate.Text="Track "..t.name.."   /   "..bearing(t.center)
 pulse.Text="LIVE     "..t.hungry.." hungry    "..t.cold.." cold    "..t.blocked.." blocked"
 evidence.Text=t.evidence~="" and t.evidence or "No active work refusal recorded. Read the letters for personal accounts."
 entry=math.clamp(entry,1,math.max(1,#m.news));local r=m.news[entry]
 line.Text=r and r.text or "";note.Text=r and ("Record "..entry.." / "..#m.news.."   ·   Tick "..r.tick) or ""
 letters.Text="Creator’s Board   /   "..t.name.."    ›"
 ai.Text="Qwen   ·   "..tostring(m.status):sub(1,92)
 for i,e in ipairs(m.edges) do
  treaties[i].Text=m.towns[e.a].name.."  /  "..m.towns[e.b].name.."\n"..e.status.."   ·   Trust "..e.trust
  treaties[i].BackgroundColor3=i==edge and green or card
 end
 local e=m.edges[edge];outcome.Text=e.story
 votesA.Text=m.towns[e.a].name.."\n"..e.left
 votesB.Text=m.towns[e.b].name.."\n"..e.right
 local upcoming=m.edges[m.turn]
 nextVote.Text="Next   "..m.towns[upcoming.a].name.." / "..m.towns[upcoming.b].name.."   ·   "..math.max(0,m.next-m.tick).." ticks"
 for i,path in ipairs(m.routes) do
  local goal=point(i,tickNow());local x,y=plot(goal.X,goal.Z);fish[i].Position=offset(x,y)
  fish[i].BackgroundColor3=i==animal and gold or pale
  list[i].Text=path[5].."   /   "..path[6].."    ·    "..bearing(goal)..(m.seen[i]>0 and "   ✓" or "")
  list[i].BackgroundColor3=i==animal and green or card
 end
 local r0=playerRoot()
 if r0 then local x,y=plot(r0.Position.X,r0.Position.Z);selfDot.Position=offset(math.clamp(x,1,305),math.clamp(y,1,290)) end
 if os.clock()>pending then msg.Text=page==1 and "Village records come from the simulation. Open a board to read individual Qwen letters." or page==2 and "[Q] marks a Qwen preference. Raids require a majority. A truce lasts two rounds." or "River Warden  /  Light all three beacons and record all four sightings." end
end
receive.OnClientEvent:Connect(function(m)
 if type(m)~="table" then return end
 if m.type=="creatorBoardOpen" then frame.Visible=false;return end
 if m.type~="riverCouncil" or m.selected~=selected then return end
 model=m
 if m.msg~="" then msg.Text=m.msg;pending=os.clock()+4 end
 render()
end)
nav.Event:Connect(function(cmd)
 if cmd=="RiverHall" then frame.Visible=not frame.Visible;if frame.Visible then ask("view") end
 elseif cmd=="Close" then frame.Visible=false end
end)
input.InputBegan:Connect(function(k,used) if not used and not input:GetFocusedTextBox() and k.KeyCode==Enum.KeyCode.F7 then nav:Fire("RiverHall") end end)
task.spawn(function()
 while gui.Parent do
  task.wait(1.6)
  if frame.Visible or not model then ask("view") end
 end
end)
-- Each body segment follows the head's earlier river position. Fins, horns and tails
-- use local joint offsets. Distant rigs are removed and never replicate to the server.
local rigs={}
local function rig(i)
 local levi=model.routes[i][6]=="Leviathan"
 local group=Instance.new("Model");group.Name=model.routes[i][5];group.Parent=workspace
 local skin=levi and rgb(29,52,83) or rgb(23,118,122)
 local crest=levi and rgb(133,120,190) or rgb(224,149,69)
 local glow=levi and rgb(113,214,255) or rgb(154,255,213)
 local s=levi and 1.32 or .87
 local parts={}
 local function add(j,name,size,col,x,y,z,roll,yaw,ball,lit,flap)
  local p=Instance.new("Part");p.Name=name;p.Size=size*s;p.Color=col
  p.Material=lit and Enum.Material.Neon or Enum.Material.SmoothPlastic
  if ball then p.Shape=Enum.PartType.Ball end
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.Parent=group
  parts[#parts+1]={p,j,cf(x*s,y*s,z*s)*CFrame.Angles(0,yaw,roll),flap}
 end
 local count=levi and 16 or 12
 for j=0,count do
  local w=(1-j/(count+2))^.64
  add(j,"Scale",v(4.1*w,3.5*w,4.8),skin,0,0,0,0,0,true)
  if j>0 then add(j,"Dorsal",v(.54,2.5*w,1.8*w),crest,0,1.7*w,0,0,0,true) end
  for _,d in ipairs({-1,1}) do
   if j%2==0 then add(j,"Pearl",v(.58,.54,.93),glow,d*1.86*w,.43*w,0,0,0,true,true) end
   if j==2 or j==count then add(j,"Fin",v(1,.45,j==2 and 6 or 4),crest,d*(j==2 and 3 or 1.35),0,1,d*.22,d*.67,true,false,d) end
  end
 end
 add(0,"Muzzle",v(3.4,2.1,4),skin,0,-.15,-1.9,0,0,true)
 add(0,"Jaw",v(3.1,.7,3.6),crest,0,-1.05,-1.86,0,0,true)
 for _,d in ipairs({-1,1}) do
  add(0,"Iris",v(.59,.68,.85),glow,1.39*d,.61,-1.94,0,0,true,true)
  add(0,"Horn",v(.6,levi and 2.1 or 3.8,.6),crest,d*1.5,1.65,.3,-d*.46,0,true)
  if not levi then add(0,"Whisker",v(.19,.22,5.9),gold,d*2.17,-.47,-1.68,0,d*.81,true) end
 end
 return {group=group,parts=parts,count=count,scale=s}
end
local elapsed,last,changed=0,-1,0
run.RenderStepped:Connect(function(dt)
 if not model then return end
 elapsed=elapsed+dt;if elapsed<.045 then return end;elapsed=0
 local root=playerRoot();if not root then return end
 local tick=tickNow()
 if tick~=last then last=tick;changed=os.clock() end
 local t=tick+(workspace:GetAttribute("HearthResting") and 0 or math.min(.99,(os.clock()-changed)*2.5))
 marker.Visible=track~=nil and not frame.Visible
 if track then
  local n=track[2];local town=track[1]=="town"
  local goal=town and model.towns[n].center or point(n,t)
  local camera=workspace.CurrentCamera
  local d=goal-root.Position
  local arrow=""
  if camera and camera.CFrame then
   local side=d:Dot(camera.CFrame.RightVector);local front=d:Dot(camera.CFrame.LookVector)
   arrow=math.abs(side)<math.abs(front)*.28 and (front>0 and "↑" or "↓") or (side>0 and "→" or "←")
  end
  guide.Text=arrow.."   "..(town and model.towns[n].name or model.routes[n][5]).."   ·   "..bearing(goal)
 end
 for i,path in ipairs(model.routes) do
  local distance=(root.Position-point(i,t)).Magnitude
  if distance<230 and not rigs[i] then rigs[i]=rig(i) end
  local g=rigs[i]
  if g and distance>265 then g.group:Destroy();rigs[i]=nil
  elseif g then
   local axis=(v(path[3],0,path[4])-v(path[1],0,path[2])).Unit
   local cross=v(-axis.Z,0,axis.X)
   local frames={}
   local function spine(j)
    local time=t-j*(190*g.scale/(v(path[3],0,path[4])-v(path[1],0,path[2])).Magnitude)
    local wave=t*.15-j*.66+i
    return point(i,time)+cross*(sin(wave)*1.25)+v(0,.42+.69*sin(wave+.4)+(j==0 and .96 or 0),0)
   end
   local prior=spine(-1)
   for j=0,g.count do
    local here=spine(j);frames[j]=CFrame.lookAt(here,prior)*CFrame.Angles(0,0,.15*sin(t*.14-j*.53));prior=here
   end
   for _,r in ipairs(g.parts) do
    local transform=frames[r[2]]*r[3]
    if r[4] then transform=transform*CFrame.Angles(0,0,r[4]*sin(t*.19)*.49) end
    r[1].CFrame=transform
   end
  end
 end
end)
