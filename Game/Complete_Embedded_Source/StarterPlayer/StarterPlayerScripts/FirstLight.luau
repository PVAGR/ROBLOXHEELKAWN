-- Stay independent of the main HUD. Even an early server error must be visible.
local pl=game:GetService("Players").LocalPlayer
local pg=pl:WaitForChild("PlayerGui")
local gui=Instance.new("ScreenGui")
gui.Name="FirstLight"
gui.IgnoreGuiInset=true;gui.DisplayOrder=500;gui.ResetOnSpawn=false
local ink=Color3.fromRGB(241,237,217)
local gold=Color3.fromRGB(239,193,116)
local sage=Color3.fromRGB(172,206,185)
local bg=Color3.fromRGB(15,30,33)
local function box(parent,size,pos,color)
 local v=Instance.new("Frame");v.Size=size;v.Position=pos;v.BorderSizePixel=0;v.BackgroundColor3=color;v.Parent=parent;return v
end
local backdrop=box(gui,UDim2.fromScale(1,1),UDim2.new(),Color3.new(1,1,1))
backdrop.Active=true
local gradient=Instance.new("UIGradient")
gradient.Color=ColorSequence.new(Color3.fromRGB(12,26,35),Color3.fromRGB(34,62,55));gradient.Rotation=74;gradient.Parent=backdrop
local center=box(backdrop,UDim2.fromOffset(660,430),UDim2.fromScale(.5,.5),bg)
center.AnchorPoint=Vector2.new(.5,.5);center.BackgroundTransparency=1
local size=Instance.new("UIScale");size.Parent=center
local function text(y,s,n,c,font)
 local t=Instance.new("TextLabel");t.Size=UDim2.fromOffset(640,48);t.Position=UDim2.fromOffset(10,y)
 t.BackgroundTransparency=1;t.TextColor3=c;t.TextSize=n;t.Font=font or Enum.Font.GothamMedium;t.TextWrapped=true;t.Text=s;t.Parent=center;return t
end
local function disc(x,y,r,color)
 local v=box(center,UDim2.fromOffset(r,r),UDim2.fromOffset(x,y),color);v.AnchorPoint=Vector2.new(.5,.5)
 local round=Instance.new("UICorner");round.CornerRadius=UDim.new(1,0);round.Parent=v;return v
end
-- Twin crowns above one branching trunk.
local function line(x1,y1,x2,y2,w,col)
 local dx,dy=x2-x1,y2-y1
 local p=box(center,UDim2.fromOffset(math.sqrt(dx*dx+dy*dy)+1,w),UDim2.fromOffset((x1+x2)/2,(y1+y2)/2),col)
 p.AnchorPoint=Vector2.new(.5,.5);p.Rotation=math.deg(math.atan2(dy,dx))
end
disc(292,52,38,gold)
disc(368,52,36,sage);disc(361,47,30,Color3.fromRGB(22,42,43))
for _,sign in ipairs({-1,1}) do
 local c=sign==-1 and gold or sage
 local function branch(x,y,u,v,w)line(330+x*sign,y,330+u*sign,v,w,c) end
 branch(0,116,0,82,3);branch(0,100,44,72,2);branch(19,88,19,70,2);branch(33,79,55,81,2)
 branch(0,116,23,124,2);branch(0,116,45,116,1)
 for i=1,4 do disc(330+sign*(57+i*6),86-i*9,i%2+2,c) end
end
line(330,86,330,38,2,gold);disc(330,34,6,gold)
text(155,"HeelKawn",51,ink,Enum.Font.Garamond)
text(207,"F I R S T    L I G H T",13,gold)
local phase=text(260,"Waiting for the valley",17,ink)
local rail=box(center,UDim2.fromOffset(444,3),UDim2.fromOffset(108,318),Color3.fromRGB(58,84,78))
local progress=box(rail,UDim2.fromScale(.02,1),UDim2.new(),gold)
local foot=text(335,"Each resident makes their own choices. Press F to watch.",15,sage)
local byline=text(390,"RICHARD TORRES     /     SOLO STUDIO     /     HEARTH",11,sage)
local start=os.clock()
local control=game:GetService("ContextActionService")
local action="HK286Loading"
pcall(function()
 control:BindActionAtPriority(action,function() return Enum.ContextActionResult.Sink end,false,4000,Enum.PlayerActions.CharacterForward,Enum.PlayerActions.CharacterBackward,Enum.PlayerActions.CharacterLeft,Enum.PlayerActions.CharacterRight,Enum.PlayerActions.CharacterJump)
end)
gui.Parent=pg
local stages={
 ["Loading modules"]={.03,"Opening the world"},
 ["Reading your last save"]={.04,"Opening the village records"},
 ["Preparing terrain"]={.05,"Finding the homeland"},
 ["Raising the celestial trees"]={.81,"Growing the Sun and Moon Trees"},
 ["Creating landscape resources"]={.86,"Placing fruit, timber and stone"},
 ["Creating founding inhabitants"]={.90,"Meeting the first inhabitants"},
 ["Restoring world state"]={.93,"Preparing the settlement"},
 ["Starting simulation"]={.95,"Starting the world clock"},
 ["Running"]={.98,"Joining the settlement"}
}
local show=Instance.new("TextButton")
show.Text="Show world   /   Check Output";show.Font=Enum.Font.GothamMedium
show.TextSize=15;show.TextColor3=ink;show.BackgroundColor3=Color3.fromRGB(46,83,70)
show.Position=UDim2.fromOffset(204,384);show.Size=UDim2.fromOffset(252,38)
show.Visible=false;show.Parent=center
local dismissed=false
show.Activated:Connect(function() dismissed=true end)
local sent=false
-- The local checkpoint has already been verified by the host. The title
-- holds the simulation clock until an explicit choice reaches the server.
local function lobby(remote)
 local direct=workspace:GetAttribute("HK304Direct")==true
 local rgb=Color3.fromRGB
 local at=UDim2.fromOffset
 local title=Instance.new("ScreenGui");title.Name="HKWorld";title.IgnoreGuiInset=true
 title.ResetOnSpawn=false;title.DisplayOrder=480;title.Parent=pg
 local surface=box(title,UDim2.fromScale(1,1),UDim2.new(),rgb(12,25,29));surface.Active=true
 local g=Instance.new("UIGradient");g.Color=ColorSequence.new(rgb(11,23,31),rgb(29,54,54));g.Rotation=26;g.Parent=surface
 local function rect(parent,x,y,w,h,c,r)
  local f=box(parent,at(w,h),at(x,y),c)
  if r then local d=Instance.new("UICorner");d.CornerRadius=UDim.new(0,r);d.Parent=f end
  return f
 end
 local function caption(parent,x,y,w,h,txt,n,c,font)
  local a=Instance.new("TextLabel");a.Size=at(w,h);a.Position=at(x,y)
  a.Font=font or Enum.Font.GothamMedium;a.BackgroundTransparency=1;a.Text=txt
  a.TextSize=n;a.TextColor3=c;a.TextXAlignment=Enum.TextXAlignment.Left;a.TextWrapped=true;a.Parent=parent;return a
 end
 local UIS=game:GetService("UserInputService")
 local tipCard=rect(surface,0,0,280,68,rgb(14,24,28),8)
 tipCard.Visible=false;tipCard.ZIndex=900;tipCard.Active=false;tipCard.AutomaticSize=Enum.AutomaticSize.Y
 local tipStroke=Instance.new("UIStroke");tipStroke.Thickness=1;tipStroke.Color=gold;tipStroke.Transparency=0.45;tipStroke.Parent=tipCard
 local tipPad=Instance.new("UIPadding");tipPad.PaddingLeft=UDim.new(0,10);tipPad.PaddingRight=UDim.new(0,10);tipPad.PaddingTop=UDim.new(0,7);tipPad.PaddingBottom=UDim.new(0,7);tipPad.Parent=tipCard
 local tipLayout=Instance.new("UIListLayout");tipLayout.Padding=UDim.new(0,3);tipLayout.SortOrder=Enum.SortOrder.LayoutOrder;tipLayout.Parent=tipCard
 local tipTitle=Instance.new("TextLabel");tipTitle.BackgroundTransparency=1;tipTitle.Size=UDim2.new(1,0,0,18);tipTitle.AutomaticSize=Enum.AutomaticSize.Y;tipTitle.Font=Enum.Font.GothamBold;tipTitle.TextSize=13;tipTitle.TextColor3=gold;tipTitle.TextXAlignment=Enum.TextXAlignment.Left;tipTitle.TextWrapped=true;tipTitle.ZIndex=901;tipTitle.LayoutOrder=1;tipTitle.Parent=tipCard
 local tipBody=Instance.new("TextLabel");tipBody.BackgroundTransparency=1;tipBody.Size=UDim2.new(1,0,0,16);tipBody.AutomaticSize=Enum.AutomaticSize.Y;tipBody.Font=Enum.Font.Gotham;tipBody.TextSize=12;tipBody.TextColor3=ink;tipBody.TextXAlignment=Enum.TextXAlignment.Left;tipBody.TextWrapped=true;tipBody.ZIndex=901;tipBody.LayoutOrder=2;tipBody.Parent=tipCard
 local tipActive=nil
 local function placeTip()
  if not tipActive or not tipCard.Visible then return end
  local m=UIS:GetMouseLocation()
  local view=surface.AbsoluteSize
  local w=math.max(220,tipCard.AbsoluteSize.X)
  local h=math.max(48,tipCard.AbsoluteSize.Y)
  local x=math.clamp(m.X+14,8,math.max(8,view.X-w-8))
  local y=math.clamp(m.Y+18,8,math.max(8,view.Y-h-8))
  tipCard.Position=at(x,y)
 end
 local function addTip(target,heading,bodyText)
  target.MouseEnter:Connect(function()
   tipActive=target;tipTitle.Text=heading;tipBody.Text=bodyText;tipCard.Visible=true;placeTip()
  end)
  target.MouseMoved:Connect(function() if tipActive==target then placeTip() end end)
  target.MouseLeave:Connect(function() if tipActive==target then tipActive=nil;tipCard.Visible=false end end)
  target:GetPropertyChangedSignal("Visible"):Connect(function() if not target.Visible and tipActive==target then tipActive=nil;tipCard.Visible=false end end)
 end
 local function button(parent,x,y,w,h,txt,n,c,fg,cb)
  local a=Instance.new("TextButton");a.Text=txt;a.TextSize=n;a.Font=Enum.Font.GothamBold;a.TextColor3=fg
  a.Position=at(x,y);a.Size=at(w,h);a.BackgroundColor3=c;a.BorderSizePixel=0
  local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,9);corner.Parent=a
  a.AutoButtonColor=true
  local stroke=Instance.new("UIStroke");stroke.Thickness=1;stroke.Transparency=0.72;stroke.Color=ink;stroke.Parent=a
  a.MouseEnter:Connect(function() stroke.Transparency=0.22 end)
  a.MouseLeave:Connect(function() stroke.Transparency=0.72 end)
  a.Parent=parent;a.Activated:Connect(cb);return a
 end
 local panel=rect(surface,0,0,990,520,bg,18);panel.AnchorPoint=Vector2.new(.5,.5);panel.Position=UDim2.fromScale(.5,.51)
 local fit=Instance.new("UIScale");fit.Parent=panel
 local right=rect(panel,495,16,479,488,rgb(35,71,75),14)
 right.ClipsDescendants=true
 local wash=Instance.new("UIGradient");wash.Color=ColorSequence.new(rgb(56,85,108),rgb(252,181,106));wash.Rotation=90;wash.Parent=right
 local function moon(x,y,d,c) return rect(right,x,y,d,d,c,d) end
 for i=1,37 do local d=1+i%3;moon(8+(i*73)%462,12+(i*i*11)%161,d,ink) end
 moon(251,65,109,rgb(252,202,132));moon(170,104,54,rgb(207,232,207))
 for j,c in ipairs({rgb(79,107,107),rgb(43,77,80),rgb(22,51,54)}) do
  for i=-1,5 do
   local peak=rect(right,i*103-j*28,185+j*46+38*math.sin(i*3+j*5),198,198,c)
   peak.Rotation=45
  end
 end
 rect(right,0,333,479,155,rgb(14,36,39))
 for i=1,14 do
  local h=22+((i*39)%53);local x=(i*157)%472
  rect(right,x,357-h,3,h,rgb(14,36,39))
  for n=1,4 do local w=6+n*4;rect(right,x-w/2,343-h+n*10,w,w,rgb(14,36,39)).Rotation=45 end
 end
 for i=1,3 do
  local x=44+i*83;local y=359-12*(i%2)
  rect(right,x,y,60,43,rgb(81,69,53))
  rect(right,x+6,y-18,48,48,rgb(137,83,56)).Rotation=45
  rect(right,x,y,60,43,rgb(81,69,53))
  rect(right,x+22,y+13,16,30,rgb(24,37,35),4)
  for _,dx in ipairs({6,43}) do rect(right,x+dx,y+13,10,12,gold,2) end
 end
 rect(right,0,402,479,86,rgb(12,29,33))
 caption(right,23,417,436,22,"T H E   F I V E   C O U N C I L S",12,gold)
 local census=caption(right,23,442,436,30,"",17,ink)
 caption(panel,37,35,414,25,"F I R S T   D A W N    /    "..tostring(workspace:GetAttribute("HeelKawnBuild") or "HK347"),12,gold)
 caption(panel,34,64,430,83,"HeelKawn",74,ink,Enum.Font.Garamond)
 local meta=caption(panel,38,148,410,42,"",17,sage)
 rect(panel,38,202,415,1,rgb(59,90,83))
 local tip=caption(panel,38,383,415,72,"",15,ink)
 local link=button(panel,38,458,415,36,"",13,rgb(22,40,44),sage,function()remote:FireServer("qwenReconnect")end)
 local opening=false
 local function enter(mode)
  if opening or not workspace:GetAttribute("HKTitle") then return end
  opening=true
  pl:SetAttribute("HKOpenCamera",mode=="observer")
  remote:FireServer("openWorld",mode)
  task.delay(3,function()
   if workspace:GetAttribute("HKTitle") then opening=false;tip.Text="Still waiting for the server. Choose your mode again." end
  end)
 end
 local watch=button(panel,38,216,415,66,"Observe world",22,gold,bg,function()enter("observer")end)
 local play=button(panel,38,292,135,52,"Play",16,rgb(49,105,86),ink,function()enter("active")end)
 local newGameBtn=button(panel,181,292,135,52,"Switch world",15,rgb(112,86,44),ink,function()
  if direct then
   tip.Text="New Game: Stop Play and press Play in Studio for a fresh world seed — or choose Play / Observe above to continue right here."
  elseif workspace:GetAttribute("HearthResting") then
   tip.Text="Saved & paused. Stop Play and press Play again to choose another slot — your existing world stays safe."
  else
   tip.Text="To switch worlds, save, stop Play and press Play again. Save first if you are in a world."
  end
 end)
 local guide=false
 button(panel,324,292,129,52,"Controls",15,rgb(40,67,70),ink,function()
  guide=not guide
  tip.Text=guide and "WASD moves camera • Q / E height • Right-mouse look • V follow character • F play/observe • Esc closes panels." or "F8 Lantern Ward • F7 Three villages • N Field book • Plans builds homes • Save & title returns here."
 end)
 tip.Position=at(38,354); tip.Size=at(415,96)
 local quickHint=caption(panel,38,488,415,24,"",12,rgb(138,165,155))
 quickHint.Text="Observe lets your resident act independently and use items in your pack."
 local bar=rect(title,-304,12,290,42,bg,10);bar.Position=UDim2.new(1,-304,0,12)
 local state=caption(bar,9,2,113,38,"",12,sage)
 local function request(cmd)
  if workspace:GetAttribute("HKSavePhase")=="Upload halted" then state.Text="Save blocked";return end
  if workspace:GetAttribute("HearthSaving") then return end
  if workspace:GetAttribute("HearthResting") then state.Text="F6 to resume";return end
  state.Text="Saving…";remote:FireServer("hearth",cmd)
 end
 local saveButton=button(bar,122,5,65,32,"Save",14,rgb(45,99,84),ink,function() request("save") end)
 local titleButton=button(bar,193,5,91,32,"Save & title",12,rgb(69,83,76),ink,function()request("menu")end)
 if direct then
  saveButton.Visible=false;titleButton.Visible=false;state.Size=at(186,38)
  local quickMenu=button(bar,194,5,90,32,"World Menu",12,rgb(48,80,80),ink,function()
   surface.Visible=true;bar.Visible=false
   local view=surface.AbsoluteSize
   fit.Scale=math.max(.1,math.min(1.24,(view.X-40)/990,(view.Y-100)/520))
   newGameBtn.Visible=true
   tip.Text="Paused view — choose Play, Observe, or stop & restart Play for a brand-new world seed."
  end)
  local resumeDirect=button(panel,38,356,415,32,"Resume current session",14,rgb(40,78,70),ink,function()
   if not workspace:GetAttribute("HKTitle") then surface.Visible=false;bar.Visible=true end
  end)
  resumeDirect.Visible=false
  surface:GetPropertyChangedSignal("Visible"):Connect(function()
   resumeDirect.Visible=direct and surface.Visible and not workspace:GetAttribute("HKTitle")
   tip.Position=resumeDirect.Visible and at(38,396) or at(38,354)
   tip.Size=resumeDirect.Visible and at(415,62) or at(415,96)
  end)
  quickMenu.Visible=true
 end
 local audit=rect(title,0,0,968,560,bg,14)
 audit.AnchorPoint=Vector2.new(.5,.5);audit.Position=UDim2.fromScale(.5,.52);audit.Visible=false;audit.Active=true
 local zoom=Instance.new("UIScale");zoom.Parent=audit
 local page=1
 local watchMind={id=nil}
 local viewMode="Minds"
 local function refresh()
  local v=surface.AbsoluteSize
  zoom.Scale=math.clamp(math.min((v.X-24)/968,(v.Y-100)/560),.1,1.15)
  remote:FireServer("worldAudit",page,watchMind.id or false,viewMode)
 end
 local function tab(x,txt,fn)
  local b=button(bar,x,5,78,32,txt,14,rgb(48,80,80),ink,fn)
  local pl=game:GetService("Players").LocalPlayer
  local function sync() b.Visible=not pl:GetAttribute("HeelKawnObserverMode") end
  pl:GetAttributeChangedSignal("HeelKawnObserverMode"):Connect(sync);sync()
  pg:GetAttributeChangedSignal("Observe"..txt):Connect(function()
   if pl:GetAttribute("HeelKawnObserverMode") then fn() end
  end)
  return b
 end
 local build=rect(title,0,0,676,480,bg,14)
 build.Visible=false;build.Active=true;build.AnchorPoint=Vector2.new(.5,.5);build.Position=UDim2.fromScale(.5,.5)
 local bs=Instance.new("UIScale");bs.Parent=build
 local mindButton=tab(-84,"Audit",function()
  build.Visible=false;audit.Visible=not audit.Visible
  if audit.Visible then refresh() end
 end)
 mindButton.Text="Minds"
 local blue=rgb(41,68,72)
 local function plans()
  if workspace:GetAttribute("HKTitle") then return end
  audit.Visible=false;build.Visible=not build.Visible
  bs.Scale=math.clamp(math.min((surface.AbsoluteSize.X-24)/676,(surface.AbsoluteSize.Y-110)/480),.1,1.15)
 end
 tab(-168,"Plans",plans)
 pg:GetAttributeChangedSignal("OpenVillagePlans"):Connect(plans)
 caption(build,24,8,510,46,"Village plans",28,gold,Enum.Font.Garamond)
 button(build,586,14,70,32,"Close",13,blue,ink,function()build.Visible=false end)
 caption(build,24,54,624,25,"01    /    Choose a furnished home size",15,sage)
 local choice=1;local sizes={}
 local sizeTips={
  "Compact 1-room shelter (16 wood) with bed, chest, and bench.",
  "Standard 2-bay home (24 wood) with bed, chest, and bench.",
  "Spacious lodge (32 wood) with extra room for fixtures and guests.",
  "Grand manor (48 wood) for large households or shared halls."
 }
 for i,name in ipairs({"Cottage   ·   16","House   ·   24","Lodge   ·   32","Manor   ·   48"}) do
  sizes[i]=button(build,24+(i-1)*158,85,152,37,name,14,i==1 and rgb(75,112,80) or blue,ink,function()
   choice=i
   for k,a in ipairs(sizes) do a.BackgroundColor3=k==i and rgb(75,112,80) or blue end
  end)
  addTip(sizes[i],name:gsub("%s+·%s+"," · ").." wood",sizeTips[i])
 end
 caption(build,24,129,630,25,"02    /    Order a roof style   •   wood prices include a bed, chest and bench",14,sage)
 local msg=caption(build,24,416,629,52,"In Play, point at a structure within 15 studs. Delete strikes it. Insert spends carried materials on repairs.",15,ink)
 local function order(kind,style,n)
  msg.Text="Checking the village register…";remote:FireServer("homestead",kind,style,n)
 end
 for i,name in ipairs({"Juniper","Cinder","Blueglass"}) do
  local tint=({rgb(47,108,86),rgb(154,76,48),rgb(54,90,134)})[i]
  local x=24+(i-1)*211
  local tile=rect(build,x,161,201,72,rgb(30,53,56),8)
  rect(tile,61,33,79,35,rgb(220,192,139))
  for _,u in ipairs({70,116}) do rect(tile,u,42,14,16,rgb(98,62,42));rect(tile,u+2,44,10,12,gold) end
  rect(tile,93,45,14,23,bg)
  for j=0,5 do rect(tile,49+j*7,31-j*4,103-j*14,5,tint) end
  if i==2 then rect(tile,119,6,10,19,rgb(154,99,64)) end
  if i==3 then rect(tile,54,36,93,5,tint) end
  local hb=button(build,x,237,201,36,name,15,tint,ink,function()order("House",i,choice)end)
  local wb=button(build,x,280,201,33,"Workshop   ·   16",14,blue,ink,function()order("Workshop",i,1)end)
  addTip(hb,name.." Home","Order a "..name.." roofed home using the size selected above (Play mode).")
  addTip(wb,name.." Workshop (16 wood)","Order a "..name.."-style open crafting workshop with a workbench.")
 end
 caption(build,24,320,628,24,"03    /    Covered lodge fixtures and garden    •    W wood    F fiber    S stone",14,sage)
 local fixtureTips={
  bed={"Bed (3 wood, 2 fiber)","Restores energy and warmth indoors. Opens a shared lodge if none is built."},
  chest={"Chest (4 wood)","Stores materials and crafted items safely inside a lodge."},
  workbench={"Workbench (4 wood)","Enables toolmaking, repairs, and material experiments."},
  hearth={"Hearth (6 stone)","Provides warmth and cooking inside a covered lodge."},
  garden_bed={"Garden Bed (2 wood)","Plant berries and tend crops near the lodge."}
 }
 for i,row in ipairs({{"bed","Bed  3W 2F"},{"chest","Chest  4W"},{"workbench","Workbench  4W"},{"hearth","Hearth  6S"},{"garden_bed","Garden  2W"}}) do
  local fb=button(build,24+(i-1)*127,351,120,37,row[2],13,blue,ink,function()order(row[1],1,1)end)
  local ft=fixtureTips[row[1]]
  if ft then addTip(fb,ft[1],ft[2]) end
 end
 caption(build,24,388,628,26,"A shared lodge opens when its first fixture is ordered.",13,gold)
 local halls=rect(title,0,0,650,486,bg,14)
 halls.AnchorPoint=Vector2.new(.5,.5);halls.Position=UDim2.fromScale(.5,.5);halls.Active=true;halls.Visible=false
 local fitHall=Instance.new("UIScale");fitHall.Parent=halls
 caption(halls,20,8,202,42,"The Five Councils",25,gold,Enum.Font.Garamond)
 local voice=button(halls,224,13,153,30,"Voice • Resident",13,blue,ink,function()remote:FireServer("councilView","voices",1) end)
 local notices=caption(halls,20,348,610,76,"",14,sage)
 local records={}
 local refreshAt=0
 local openSite,shown,proof
 local ledger=rect(title,0,0,736,558,bg,14)
 ledger.AnchorPoint=Vector2.new(.5,.5);ledger.Position=UDim2.fromScale(.5,.51);ledger.Visible=false;ledger.Active=true
 local zoomLedger=Instance.new("UIScale");zoomLedger.Parent=ledger
 local heading=caption(ledger,23,8,330,43,"Council record",25,gold,Enum.Font.Garamond)
 local statusLine=caption(ledger,23,52,692,45,"",15,ink)
 local receiptLine=caption(ledger,23,102,692,60,"",14,sage)
 local feed=Instance.new("ScrollingFrame");feed.Parent=ledger;feed.Position=at(20,170);feed.Size=at(696,325)
 feed.BackgroundColor3=rgb(22,40,43);feed.BorderSizePixel=0;feed.ScrollBarThickness=6
 local minuteText=caption(feed,14,8,657,310,"",15,ink)
 minuteText.TextYAlignment=Enum.TextYAlignment.Top
 local compare=button(ledger,222,506,194,36,"Ask for an alternative",13,blue,ink,function()
  if openSite then remote:FireServer("councilView","compare",openSite) end
 end)
 compare.Visible=false
 local details=false
 local function familiar(s) return s:match("^HeelKawnian%d+%s+(.+)$") or s:match("^Wanderer%d+%s+(.+)$") or s end
 local function showMinutes()
  if not shown then return end
  local m=shown.minutes or {}
  heading.Text=shown.label.."   /   Minutes"
  statusLine.Text=m.status or shown.last or "No council recorded yet. Call the hall once its table is built."
  local lines={}
  compare.Visible=shown.review~=nil and not shown.trial and not shown.challenge and (not shown.phase or shown.phase=="home")
  if shown.challenge then table.insert(lines,"Richard asked for another approach. Queued for this hall’s next discussion.") end
  if m.ballot and m.project then
   local b=m.ballot
   local issue=({Works="craft and supplies",Homes="housing",Fields="food",Repairs="repairs"})[b.priority] or "this priority"
   table.insert(lines,b.votes.." of "..b.total.." put "..issue.." first.    ·    Chair’s letter    "..b.source)
   table.insert(lines,m.project.where.."    ·    "..m.project.work)
  end
  if m.summary then
   local source=m.summary.source=="Qwen" and "Qwen report" or "Local vote record"
   table.insert(lines,"\n"..source.."   /   "..tostring(m.summary.author or "Chair"))
   table.insert(lines,m.summary.body.."\n")
  end
  if shown.progress then table.insert(lines,shown.progress) end
  local test=shown.trial
  if test and test.work then
   table.insert(lines,(test.where or "Local work").."    ·    "..(test.count>0 and "Completed" or "Under way"))
   table.insert(lines,test.count>0 and (test.done or "The agreed job is complete.") or ("The council asked the village to "..test.work.."."))
  elseif test then table.insert(lines,"An earlier plan is still open.") end
  if shown.review then table.insert(lines,"Last word from the village\n"..shown.review.note.."\n") end
  if shown.compact and shown.compact.action and shown.compact.completed==0 and shown.compact.expires>=(shown.now or 0) then
   table.insert(lines,"The High Council asked us to "..shown.compact.motion..".")
  end
  if details then
   if test then table.insert(lines,test.kind.."    "..test.count.." / "..test.target.." by tick "..test.ends) end
   if m.switch then table.insert(lines,"Resident voices took over    "..m.switch) end
   if shown.modelError then table.insert(lines,"Qwen    "..shown.modelError) end
   local u=shown.directive
   if u then table.insert(lines,"Decision    "..u.kind.."    through tick "..u.expires.."    recorded "..u.completed) end
   if u and u.last then table.insert(lines,"Last result    "..u.activity.."    "..tostring(u.by).."    tick "..u.last) end
  end
  if proof and proof.generation then
   local same=m.letter and m.letter==proof.trace
   local total=#proof.speakers
   if proof.allQwen~=nil then
    local which=same and "This dispatch" or "Previous dispatch"
    local verdict=proof.allQwen and "All speakers and the chair matched Qwen" or proof.complete and "Includes resident decisions" or "Some replies could not be verified"
    table.insert(lines,which.."   ·   "..verdict.."   ·   "..(proof.currentRun and "current save session" or "inherited record"))
   end
   if proof.workResult then
    table.insert(lines,(same and "This saved decision" or "An earlier saved decision").."   ·   "..proof.workResult)
   end
   local line=proof.note or (proof.matched.."/"..total.." Qwen replies matched    •    "..(same and "this dispatch" or "last saved dispatch"))
   if (proof.resident or 0)>0 then
    line=proof.resident.." resident records   •   "..proof.matched.." Qwen matches   /   "..total.." expected   •   "..(proof.complete and "checked" or "incomplete")..(same and " here" or " in an older letter")
   end
   receiptLine.Text="Read back save "..proof.generation.."    •    tick "..proof.tick.."    •    "..proof.players.." player(s)    •    "..proof.people.." surface    •    "..proof.goblins.." Varkesh    •    "..proof.parts.." parts    •    "..proof.letters.." records\n"..line
   if total>0 then
    table.insert(lines,"SAVED DISPATCH    /    tick "..proof.posted.."    /    source per reply")
    for _,r in ipairs(proof.speakers) do
     table.insert(lines,(r.ok and "Matched" or "UNCONFIRMED").."    "..r.name..(r.chair and "   [chair]" or "").."    •    "..r.prior..(r.resident and " earlier statements   /   Resident" or " earlier statements sent   /   Qwen")..(r.issue and ("   "..r.issue) or ""))
    end
    table.insert(lines,"")
   end
  else receiptLine.Text=proof and proof.problem or (direct and "In-memory session. Each statement identifies its source and the prior speaker." or "Save after the chair signs. Verify checks the resident roll and any Qwen replies against their stored prompts.") end
  table.insert(lines,"Around the table")
  for k,r in ipairs(m.speakers or {}) do
   local a=r.reply
   local place=({"The Fork","Emberfell","Lapis Ford","Hall of Salt"})[r.home]
   local label=(details and r.name or familiar(r.name))..(place and ("    ·    "..place) or "")
   local source=a and (a.origin=="Resident" and "Local ballot" or a.origin or "Qwen")
   table.insert(lines,label.."    ·    "..(source or (shown.travel and shown.travel[k]) or "Waiting to speak"))
   if a and details then table.insert(lines,"Seat "..(r.seat or k).."    "..a.priority.."    tick "..a.tick.."    "..tostring(a.traceId)) end
   if a then
    if (details or proof) and k>1 and a.quote and a.quote~="" then table.insert(lines,"Responding to "..m.speakers[k-1].name.."   “"..a.quote.."”") end
    table.insert(lines,a.text.."\n")
   end
  end
  if m.interrupted then
   table.insert(lines,"BEFORE RESTART   /   earlier discussion, excluded from the new vote")
   for _,r in ipairs(m.interrupted) do table.insert(lines,r.name.."    /    "..r.text) end
  end
  if m.letter and (details or not m.summary) then table.insert(lines,details and ("Signed   •   "..m.priority.."   /   "..m.letter) or "The chair signed the letter. Open board to read it.") end
  if m.id and not m.ended then table.insert(lines,"The chair signs at the board after the last speaker.") end
  local n=0;for _,l in ipairs(lines) do n=n+1+math.floor(#l/67)+(l:find("\n") and 1 or 0) end
  local height=math.max(310,n*21+18)
  minuteText.Size=at(657,height);minuteText.Text=table.concat(lines,"\n");feed.CanvasSize=at(0,height+18)
 end
 local function closeLedger()
  ledger.Visible=false;openSite=nil;shown=nil;proof=nil
 end
 local function updateMinutes()
  if openSite then remote:FireServer("councilView","minutes",openSite) end
 end
 local function minutes(i)
  compare.Visible=false;halls.Visible=false;openSite=i;shown=nil;proof=nil
  minuteText.Text="Reading the hall roll…";statusLine.Text="";receiptLine.Text="";feed.CanvasPosition=Vector2.new(0,0)
  zoomLedger.Scale=math.clamp(math.min((surface.AbsoluteSize.X-28)/736,(surface.AbsoluteSize.Y-110)/558),.1,1.16)
  ledger.Visible=true;updateMinutes()
 end
 local detailBtn
 detailBtn=button(ledger,358,16,104,32,"Details",14,blue,ink,function()
  details=not details;detailBtn.Text=details and "Hide details" or "Details";feed.CanvasPosition=Vector2.new(0,0);showMinutes()
 end)
 button(ledger,471,16,141,32,"Open board",14,blue,ink,function()
  local i=openSite;closeLedger();remote:FireServer("councilView","board",i)
 end)
 button(ledger,621,16,93,32,"Back",14,blue,ink,function()closeLedger();halls.Visible=true end)
 local verifier=button(ledger,21,506,184,36,"Verify saved turns",14,rgb(155,103,53),ink,function()
  receiptLine.Text="Reading the checkpoint and original requests…";proof=nil;remote:FireServer("chamberProof",openSite)
 end)
 verifier.Visible=not direct
 caption(ledger,433,499,282,51,"Resident uses local rules and memory. Qwen marks a model reply.",13,sage)
 ledger:GetPropertyChangedSignal("Visible"):Connect(function()if ledger.Visible then halls.Visible=false end end)
 for _,w in ipairs({halls,build,audit}) do w:GetPropertyChangedSignal("Visible"):Connect(function()if w.Visible then closeLedger() end end) end
 local refreshClock=0
 game:GetService("RunService").Heartbeat:Connect(function(dt)
  if ledger.Visible then refreshClock=refreshClock+dt;if refreshClock>1.6 then refreshClock=0;updateMinutes() end end
 end)
 game:GetService("ReplicatedStorage"):WaitForChild("HeelKawnCivData").OnClientEvent:Connect(function(data)
  if type(data)~="table" or not openSite or data.site~=openSite then return end
  if data.type=="councilMinutes" then if shown and data.minutes and shown.minutes and shown.minutes.started~=data.minutes.started then proof=nil;feed.CanvasPosition=Vector2.new(0,0) end;shown=data;showMinutes()
  elseif data.type=="councilProof" then proof=data;feed.CanvasPosition=Vector2.new(0,0);showMinutes() end
 end)
 local stable=rect(title,0,0,650,486,bg,14)
 stable.AnchorPoint=Vector2.new(.5,.5);stable.Position=UDim2.fromScale(.5,.5);stable.Active=true;stable.Visible=false
 local fitStable=Instance.new("UIScale");fitStable.Parent=stable
 local home=1
 local bars={}
 local farms={}
 local note=caption(stable,22,363,606,55,"",14,sage)
 local function pasture()
  remote:FireServer("councilView","pasture",home)
 end
 caption(stable,22,7,410,43,"Village pastures",26,gold,Enum.Font.Garamond)
 button(stable,440,14,110,30,"Councils",13,blue,ink,function()stable.Visible=false;halls.Visible=true;refreshAt=0 end)
 button(stable,560,14,70,30,"Close",13,blue,ink,function()stable.Visible=false end)
 for i,n in ipairs({"The Fork","Emberfell","Lapis Ford"}) do
  farms[i]=button(stable,22+205*(i-1),50,194,33,n,14,blue,ink,function()
   home=i;note.Text="";stable:FindFirstChildOfClass("ScrollingFrame").CanvasPosition=Vector2.zero
   for _,bar in ipairs(bars) do bar.row.Visible=false end
   pasture()
  end)
 end
 local paddock=Instance.new("ScrollingFrame")
 paddock.Size=at(614,266);paddock.Position=at(22,91);paddock.ScrollBarThickness=5
 paddock.BorderSizePixel=0;paddock.BackgroundTransparency=1;paddock.Parent=stable
 for i=1,12 do
  local row=rect(paddock,0,38*(i-1),604,35,i%2==0 and rgb(25,45,48) or rgb(33,56,57),5)
  local bar={row=row,name=caption(row,10,0,182,35,"",14,gold),owner=caption(row,193,0,130,35,"",13,ink),status=caption(row,328,0,164,35,"",13,sage)}
  bar.watch=button(row,501,4,91,27,"View",13,blue,ink,function()
   if bar.id then remote:FireServer("councilView","watchAnimal",bar.id) end
  end)
  row.Visible=false;bars[i]=bar
 end
 local instructions="Stand near a wild animal and hold L to feed it three times, four seconds apart. Horses and goats take berries. Hounds take food. Hold P to ask a companion to wait or follow."
 local rideBtn=button(stable,22,427,292,39,"Tame / Ride / Dismount",14,rgb(59,105,84),ink,function()remote:FireServer("councilView","ride",1) end)
 local goatBtn=button(stable,327,427,299,39,"Tame / Brush goat",14,rgb(136,91,45),ink,function()remote:FireServer("councilView","goat",1) end)
 local function check()
  if stable.Visible then pasture();return end
  remote:FireServer("councilView","read",1)
 end
 button(halls,388,13,156,30,"Follow council",14,blue,ink,function()remote:FireServer("councilView","follow",1) end)
 button(halls,554,13,76,30,"Close",13,blue,ink,function()halls.Visible=false end)
 for i,n in ipairs({"The Fork","Emberfell","Lapis Ford","Varkesh","High Council"}) do
  local y=51+58*(i-1)
  local row=rect(halls,17,y,615,53,rgb(28,49,52),7)
  caption(row,12,0,120,52,n,15,i==5 and gold or ink)
  records[i]=caption(row,133,1,188,51,"Reading…",12,sage)
  button(row,322,9,73,34,"Minutes",12,rgb(55,81,92),ink,function()minutes(i)end)
  button(row,401,9,59,34,"Call",13,rgb(139,93,46),ink,function()remote:FireServer("councilView","summon",i) end)
  button(row,466,9,63,34,"Hall",13,blue,ink,function()remote:FireServer("councilView","track",i) end)
  button(row,535,9,70,34,"Board",13,rgb(63,100,81),ink,function()remote:FireServer("councilView","board",i) end)
 end
 if not direct then
  local due=0
  game:GetService("RunService").Heartbeat:Connect(function()
   if os.clock()<due or workspace:GetAttribute("HKTitle") or not workspace.CurrentCamera then return end
   due=os.clock()+.37
   local core=pg:FindFirstChild("HeelKawnPlayerUI")
   local level=core and tonumber(core:GetAttribute("InterfaceSoundLevel")) or .65
   remote:FireServer("soundFocus",workspace.CurrentCamera.CFrame.Position,math.clamp(level,0,1))
  end)
 end
 local function villageBook()
  local book=rect(title,0,0,758,564,bg,14)
  book.AnchorPoint=Vector2.new(.5,.5);book.Position=UDim2.fromScale(.5,.51);book.Visible=false;book.Active=true
  local fitBook=Instance.new("UIScale");fitBook.Parent=book
  local options={"The Fork","Emberfell","Lapis Ford","Hall of Salt"}
  local tabs={};local selected,page,data,refreshed=1,1,nil,0
  local accent=rgb(56,104,81)
  local warm=rgb(138,88,43)
  caption(book,22,6,370,44,"The village daybook",28,gold,Enum.Font.Garamond)
  local date=caption(book,24,286,401,36,"Daily chronicle",16,gold)
  local function scroll(y,h,fill)
   local frame=Instance.new("ScrollingFrame")
   frame.Parent=book;frame.Position=at(20,y);frame.Size=at(718,h)
   frame.BackgroundColor3=fill;frame.BorderSizePixel=0;frame.ScrollBarThickness=5;frame.ScrollBarImageColor3=sage
   local copy=caption(frame,12,9,683,h-14,"",15,ink)
   copy.TextYAlignment=Enum.TextYAlignment.Top
   return function(line,clear)
    local size=game:GetService("TextService"):GetTextSize(line,15,Enum.Font.GothamMedium,Vector2.new(680,100000))
    local height=math.max(h,math.ceil(size.Y*1.11)+28)
    copy.Size=at(683,height-15);copy.Text=line;frame.CanvasSize=at(0,height)
    if clear then frame.CanvasPosition=Vector2.zero end
   end
  end
  local status=scroll(98,182,rgb(31,54,55))
  local diary=scroll(325,134,rgb(20,38,41))
  local feedback=caption(book,24,461,710,49,"",14,sage)
  local function read(action)
   refreshed=os.clock()+5
   remote:FireServer("councilView",action or "ledger",selected)
  end
  local function display(clear)
   if not data then return end
   page=math.clamp(page,1,math.max(1,#data.days))
   local sheet=data.days[page]
   date.Text=sheet and ("All villages    ·    "..sheet.date) or "Daily chronicle"
   status(data.text.."\nSound   ·   "..(workspace:GetAttribute("HKSound") or "local launcher required"),clear)
   diary(sheet and (table.concat(sheet.lines,"\n\n")..(sheet.older and ("\n\n"..sheet.older.." earlier entries omitted.") or "")) or "No entries today.",clear)
   for j,b in ipairs(tabs) do b.BackgroundColor3=j==selected and accent or blue end
  end
  button(book,526,14,105,31,"Councils",14,blue,ink,function()book.Visible=false;halls.Visible=true;check() end)
  button(book,642,14,96,31,"Close",14,blue,ink,function()book.Visible=false end)
  for j,name in ipairs(options) do
   tabs[j]=button(book,20+(j-1)*181,54,175,34,name,14,blue,ink,function()
    selected=j;data=nil;page=1;status("Reading the village register…",true);feedback.Text="";read()
   end)
  end
  button(book,494,286,118,32,"Earlier day",13,blue,ink,function()page=page+1;display(true) end)
  button(book,620,286,118,32,"Later day",13,blue,ink,function()page=page-1;display(true) end)
  local give=button(book,20,513,216,35,"No appeal",14,blue,ink,function()if data and data.help then read("give") end end)
  local backer=button(book,244,513,264,35,"Back mill  ·  4 wood + 2 stone",13,warm,ink,function()if data and selected<4 then read("charter") end end)
  button(book,516,513,222,35,"View packhorses",14,accent,ink,function()read("freight") end)
  local function resize()
   fitBook.Scale=math.clamp(math.min((surface.AbsoluteSize.X-30)/758,(surface.AbsoluteSize.Y-80)/564),.1,1.14)
  end
  surface:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
  button(halls,20,434,133,34,"Village life",14,warm,ink,function()
   halls.Visible=false;resize();book.Visible=true;data=nil;page=1;feedback.Text="";read()
  end)
  local alert=rect(title,0,0,510,86,bg,10);alert.AnchorPoint=Vector2.new(.5,0);alert.Position=UDim2.fromScale(.5,.15);alert.Visible=false
  local words=caption(alert,13,5,482,76,"",14,gold)
  local serial=0
  game:GetService("ReplicatedStorage"):WaitForChild("HeelKawnCivData").OnClientEvent:Connect(function(d)
   if type(d)~="table" then return end
   if d.type=="villageAppeal" then
    serial=serial+1;local this=serial
    words.Text=d.text.."   ·   Councils → Village life";alert.Visible=not book.Visible
    task.delay(10,function()if this==serial then alert.Visible=false end end);return
   end
   if d.type~="villageLife" or not book.Visible or d.site~=selected then return end
   local focus=pg:FindFirstChild("HeelKawnChronicleFocus")
   if d.dest and focus then book.Visible=false;focus:Fire(d.dest,options[selected].."   ·   Pack train",false);return end
   local clear=data==nil
   if page>1 and data and data.days[page] then
    for j,old in ipairs(d.days) do if old.date==data.days[page].date then page=j;break end end
   end
   data=d
   if d.message or clear then feedback.Text=d.message or "In Play, visit this hall to deliver supplies or fund a press. In Observe, view the horses on their route." end
   give.Text=d.help and ("Give up to 3 "..d.help) or "No appeal";give.BackgroundColor3=d.help and accent or blue
   backer.Visible=selected<4;backer.Text=d.chartered and "Collect mill share" or "Back mill  ·  4 wood + 2 stone"
   display(clear)
  end)
  for _,w in ipairs({surface,halls,build,audit,ledger,stable}) do
   w:GetPropertyChangedSignal("Visible"):Connect(function()if w.Visible then book.Visible=false;alert.Visible=false end end)
  end
  game:GetService("RunService").Heartbeat:Connect(function()if book.Visible and os.clock()>refreshed then read() end end)
  return book
 end
 local daybook=villageBook()
 local function keepersPanel()
  local panel=rect(title,0,0,844,710,bg,14)
  panel.Name="Amarith";panel.AnchorPoint=Vector2.new(.5,.5);panel.Position=UDim2.fromScale(.5,.51)
  panel.Visible=false;panel.Active=true
  local fit=Instance.new("UIScale");fit.Parent=panel
  local violet=rgb(90,75,125);local brass=rgb(129,85,43)
  local selected,last,requestAt=1,nil,0
  local chatMode,lastChat=true,nil
  local proposalId,investigationId
  local entries={"The Fork","Emberfell","Lapis Ford","Hall of Salt","Azhurani","Namarû","Ishkavren","Elythari"}
  local tabs={}
  caption(panel,20,6,450,39,"Amarith   ·   The Land Beyond the Veil",27,gold,Enum.Font.Garamond)
  button(panel,601,12,103,30,"Councils",13,blue,ink,function()panel.Visible=false;halls.Visible=true;check() end)
  button(panel,716,12,106,30,"Close",13,blue,ink,function()panel.Visible=false end)
  local function send(action,question)
   requestAt=os.clock()+3
   remote:FireServer("veilView",action,selected,question)
  end
  local header=caption(panel,22,95,786,33,"",22,gold,Enum.Font.Garamond)
  local status=caption(panel,22,127,795,29,"",14,sage)
  local function scroll(y,h,c)
   local box=Instance.new("ScrollingFrame")
   box.Name="Records";box.Position=at(20,y);box.Size=at(804,h)
   box.BackgroundColor3=c;box.Parent=panel;box.ScrollBarThickness=5
   box.ScrollBarImageColor3=sage;box.BorderSizePixel=0
   local text=caption(box,13,8,766,h-13,"",15,ink)
   text.TextYAlignment=Enum.TextYAlignment.Top
   return function(copy,reset,tail)
    local size=game:GetService("TextService"):GetTextSize(copy,15,Enum.Font.GothamMedium,Vector2.new(762,100000))
    local height=math.max(h,math.ceil(size.Y*1.15)+29)
    text.Text=copy;text.Size=at(766,height-12);box.CanvasSize=at(0,height)
    if tail then box.CanvasPosition=Vector2.new(0,math.max(0,height-h)) elseif reset then box.CanvasPosition=Vector2.zero end
   end
  end
  local review=scroll(161,80,rgb(45,43,67))
  local localFacts=scroll(278,225,rgb(26,51,54))
  local feedback=caption(panel,21,653,798,50,"",14,sage)
  local bed=rect(panel,20,596,658,54,rgb(20,36,43),9)
  local drafts={}
  local ask=Instance.new("TextBox")
  ask.Name="KeeperQuestion";ask.Size=at(634,54);ask.Position=at(12,0);ask.Parent=bed
  ask.Text="";ask.ClearTextOnFocus=false;ask.MultiLine=true;ask.TextWrapped=true;ask.TextYAlignment=Enum.TextYAlignment.Top;ask.BackgroundTransparency=1
  ask.TextXAlignment=Enum.TextXAlignment.Left;ask.Font=Enum.Font.GothamMedium
  ask.TextColor3=ink;ask.PlaceholderColor3=sage;ask.TextSize=14
  ask.PlaceholderText="Ask your keeper about this community…"
  local function submit()
   local q=ask.Text:match("^%s*(.-)%s*$")
   if #q==0 or #q>4000 or (utf8.len(q) or 2001)>2000 or q:gsub("[\n\t]",""):find("%c") then
    feedback.Text="Use up to 2,000 characters (4,000 UTF-8 bytes).";return
   end
   ask.Text=q;feedback.Text="Sending your question…";send("ask",q)
  end
  button(panel,686,596,137,54,"Send to keeper",13,brass,ink,submit)
  for i,name in ipairs(entries) do
   tabs[i]=button(panel,20+(i-1)*101,53,97,35,name,13,blue,ink,function()
    drafts[selected]=ask.Text;ask.Text=drafts[i] or "";selected=i;last=nil;lastChat=nil;proposalId=nil;investigationId=nil;header.Text=name;status.Text="Opening the register…";review("",true);localFacts("",true);feedback.Text="";send("read")
   end)
  end
  for j,data in ipairs({{"watch","Follow keeper"},{"people","View people"},{"deep","Kharadûm"},{"ask","Ask Qwen"}}) do
   local action=data[1]
   button(panel,20+(j-1)*203,510,195,35,data[2],14,action=="ask" and brass or violet,ink,function()send(action)end)
  end
  for j,data in ipairs({{"fly","Fly to people"},{"mark","Mark here"},{"home","To Amarith"},{"back","To mark"},{"patrol","Patrol"}}) do
   local action=data[1]
   button(panel,20+(j-1)*162,552,154,32,data[2],13,blue,ink,function()send(action)end)
  end
  button(panel,20,246,200,27,"Conversation / world facts",12,violet,ink,function()chatMode=not chatMode;lastChat=nil;send("read")end)
  button(panel,230,246,85,27,"Older",12,blue,ink,function()chatMode=true;send("older")end)
  button(panel,320,246,85,27,"Newer",12,blue,ink,function()chatMode=true;send("newer")end)
  local chatPage=caption(panel,415,246,155,27,"",13,sage)
  local approve=button(panel,570,246,122,27,"Confirm task",12,brass,ink,function()if proposalId then send("confirm",proposalId) end end)
  local stop=button(panel,697,246,126,27,"Cancel task",12,blue,ink,function()if investigationId then send("cancel",investigationId) end end)
  approve.Visible=false;stop.Visible=false
  local verifyKeeper=button(panel,463,12,127,30,"Verify review",13,brass,ink,function()
   feedback.Text="Reading the last save and the review ledger…"
   remote:FireServer("keeperProof",selected)
  end)
  verifyKeeper.Visible=not direct
  local function resize()
   fit.Scale=math.clamp(math.min((surface.AbsoluteSize.X-22)/844,(surface.AbsoluteSize.Y-62)/710),.1,1.08)
  end
  button(halls,274,434,125,34,"Amarith",15,violet,ink,function()
   halls.Visible=false;resize();panel.Visible=true;last=nil;header.Text="Keepers of the Veil"
   status.Text="Opening the register…";send("read")
  end)
  surface:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
  for _,w in ipairs({surface,halls,build,audit,ledger,stable,daybook}) do
   w:GetPropertyChangedSignal("Visible"):Connect(function()if w.Visible then panel.Visible=false end end)
  end
  game:GetService("ReplicatedStorage"):WaitForChild("HeelKawnCivData").OnClientEvent:Connect(function(d)
   if not panel.Visible or type(d)~="table" or d.site~=selected then return end
   if d.type=="keeperProof" then feedback.Text=d.message or d.problem or "No match";return end
   if d.type~="veilView" then return end
   proposalId=d.proposalId;investigationId=d.investigationId;approve.Visible=proposalId~=nil;stop.Visible=investigationId~=nil
   if d.accepted and ask.Text==d.accepted then ask.Text="";drafts[selected]=nil end
   if last and last~=d.receipt then feedback.Text="The review changed. Save again to verify this entry." end
   local focus=pg:FindFirstChild("HeelKawnChronicleFocus")
   if d.dest and focus then
    panel.Visible=false;focus:Fire(d.dest,d.index and d.name or d.place,d.cave,d.index);return
   end
   for i,b in ipairs(tabs) do b.BackgroundColor3=i==selected and violet or blue end
   header.Text=d.name.."   /   "..d.place
   status.Text=d.status.."      "..d.mark
   review(d.receipt.."\n"..d.advice,not last or d.receipt~=last)
   if chatMode then
    chatPage.Text="Conversation page "..tostring(d.chatPage or 1).." / "..tostring(d.chatPages or 1)
    local copy=d.chat or "No private correspondence yet."
    if d.profile and d.profile~="" then copy=copy.."\n\nCurrent self-reflection: "..d.profile end
    local changed=lastChat~=copy
    localFacts(copy,false,changed);lastChat=copy
   else chatPage.Text="World observations";localFacts(d.text,not last);lastChat=nil end
   if d.failedQuestion and ask.Text=="" and drafts[selected]~=d.failedQuestion then ask.Text=d.failedQuestion;drafts[selected]=d.failedQuestion end
   if not last or d.message then feedback.Text=d.message or "Mark here records the keeper’s position. Use Observe for camera controls. For council replies, save after signing and open Minutes → Details → Verify saved turns." end
   last=d.receipt
  end)
  game:GetService("RunService").Heartbeat:Connect(function()
   if panel.Visible and os.clock()>requestAt then send("read") end
  end)
 end
 keepersPanel()
 button(halls,164,434,100,34,"Pastures",15,rgb(60,108,85),ink,function()
  halls.Visible=false;stable.Visible=true;fitStable.Scale=fitHall.Scale;note.Text=instructions;refreshAt=0;pasture()
 end)
 for _,w in ipairs({halls,build,audit,ledger,surface}) do
  w:GetPropertyChangedSignal("Visible"):Connect(function()if w.Visible then stable.Visible=false end end)
 end
 button(halls,410,434,218,34,"Touch a nearby rune cache",13,blue,ink,function()remote:FireServer("councilView","rune",1) end)
 local council=tab(-262,"Councils",function()
  audit.Visible=false;build.Visible=false;halls.Visible=not halls.Visible
  fitHall.Scale=math.clamp(math.min((surface.AbsoluteSize.X-24)/650,(surface.AbsoluteSize.Y-105)/486),.1,1.15)
  if halls.Visible then check() end
 end)
 council.Size=at(88,32)
 game:GetService("RunService").Heartbeat:Connect(function()
  if (halls.Visible or stable.Visible) and os.clock()>refreshAt then refreshAt=os.clock()+2;check() end
 end)
 workspace:GetAttributeChangedSignal("HKTitle"):Connect(function()closeLedger();halls.Visible=false;stable.Visible=false end)
 audit:GetPropertyChangedSignal("Visible"):Connect(function()if audit.Visible then halls.Visible=false end end)
 build:GetPropertyChangedSignal("Visible"):Connect(function()if build.Visible then halls.Visible=false end end)
 game:GetService("ReplicatedStorage"):WaitForChild("HeelKawnCivData").OnClientEvent:Connect(function(d)
  if type(d)~="table" then return end
  if d.type=="creatorBoardOpen" then halls.Visible=false;stable.Visible=false;return end
  if d.type~="councilView" then return end
  if d.herd then
   if not stable.Visible or d.farm~=home then return end
   for j,tabButton in ipairs(farms) do tabButton.BackgroundColor3=j==home and rgb(63,107,83) or blue end
   paddock.CanvasSize=at(0,math.max(266,#d.herd*38))
   for j,bar in ipairs(bars) do
    local r=d.herd[j];bar.row.Visible=r~=nil
    if r then
     bar.id=r.id;bar.name.Text=r.name.."   ·   "..r.kind
     bar.owner.Text=r.mine and "Your companion" or r.keeper
     bar.status.Text=r.status..(d.observing and r.rides and r.rides>0 and ("    "..r.rides..(r.rides==1 and " ride" or " rides")) or "")..(r.distance and not d.observing and ("\n"..r.distance.." studs away") or "")
     bar.watch.Visible=d.observing
    end
   end
   rideBtn.Visible=not d.observing;goatBtn.Visible=not d.observing
   if d.observing then note.Text="View moves your camera to the animal. Switch to Play to tame, ride or brush a companion."
   elseif note.Text=="" or note.Text:find("^View moves") then note.Text=instructions end
   return
  end
  if stable.Visible and (d.query=="ride" or d.query=="goat") then
   note.Text=d.message;refreshAt=os.clock()+2;pasture();return
  end
  voice.Text="Voice • "..(d.voice or "Resident")
  for i,txt in ipairs(d.rows) do records[i].Text=txt end
  if d.query~="read" then refreshAt=os.clock()+4 end
  notices.Text=d.message
  local focus=pg:FindFirstChild("HeelKawnChronicleFocus")
  if d.dest and focus then stable.Visible=false;halls.Visible=false;focus:Fire(d.dest,d.label,d.inside and "chamber" or false,d.traveller) end
 end)
 local function healthReport(d,attr,temporary,meshes,textures)
  local phase=attr("HKSavePhase") or "No save yet"
  local generation=attr("HKVerifiedGen")
  local tick=attr("HKVerifiedTick")
  local verified=generation and tick and attr("HKVerifiedBytes")
  local readback=verified and string.format("Save %d at tick %d   /   %d ticks behind   /   %.2f MB",generation,tick,math.max(0,d.tick-tick),verified/1000000) or "No disk readback in this session"
  local timing="Waiting for a completed save"
  if verified and phase=="Verified" then
   timing=string.format("Capture %.0f ms    /    Full preparation %.0f ms    /    Upload %.0f ms",attr("HKSaveCaptureMs") or 0,attr("HKSavePrepareMs") or 0,attr("HKSaveUploadMs") or 0)
  end
  local hint=verified and "Use Verify save to check evidence from the last written snapshot." or "Press Save and wait for a verified snapshot before leaving."
  local alert=false
  if temporary then
   phase="Temporary world";readback="Direct Studio session";timing="Local saves disabled"
   hint="Stopping Play ends this world. Use the launcher for persistence."
  elseif phase=="Capture failed" or phase=="Upload halted" then
   alert=true
   hint=phase=="Capture failed" and "Save failed. Keep the world open, check Output and retry Save." or "Upload halted. Recent changes may be unsaved. Check the launcher and Studio Output."
  elseif attr("HearthSaving") or phase=="Capturing" or phase=="Preparing" or phase=="Uploading" then
   hint="Save in progress. Keep Studio and the launcher open until readback completes."
  end
  if d.error then hint="World update stopped. Check Studio Output before continuing.";alert=true end
  local f=d.fauna
  local wildlife=f and string.format("%d deer    /    %d wolves    /    %d births    /    %d deaths",f.deer,f.wolves,f.births,f.deaths) or "Waiting for wildlife"
  if d.wildlifeFault then wildlife="Wildlife worker stopped. Check Studio Output.";alert=true end
  return {
   {"World",tostring(attr("HeelKawnBuild") or "HeelKawn").."    /    Tick "..d.tick.."    /    "..d.total.." residents    /    "..d.parts.." building parts"},
   {"Save state",phase},
   {"Last readback",readback},
   {"Save timing",timing},
   {"Tutor reviews",string.format("%d deferred    /    %d recovered    /    %d discarded",d.deferred or 0,d.recovered or 0,d.discarded or 0)},
   {"Wildlife",wildlife},
   {"Visual fallbacks",string.format("%d mesh failures    /    %d texture failures    /    Distinct asset pairs on this device",meshes,textures)},
   {"Next step",hint}
  },alert
 end
 local tabs={}
 local lastAudit
 local drawAudit
 local auditTabTips={
  Food="Follow berry sales, cooking, meal purchases and resident eating at the sanctuary.",
  Minds="Select a resident to see their current work, supplies, alternatives and recent results.",
  Qwen="Shows live local Qwen tutor decisions, traces, and signed board letters per resident.",
  Health="Shows world tick, save state, readback timing, wildlife counts, and visual/asset health."
 }
 for i,mode in ipairs({"Minds","Food","Qwen","Health"}) do
  tabs[mode]=button(audit,22+(i-1)*96,10,90,30,mode,14,mode==viewMode and gold or blue,mode==viewMode and bg or ink,function()
   viewMode=mode
   for name,b in pairs(tabs) do
    b.BackgroundColor3=name==mode and gold or blue
    b.TextColor3=name==mode and bg or ink
   end
   if lastAudit and drawAudit then drawAudit(lastAudit) end
   refresh()
  end)
  addTip(tabs[mode],mode.." View",auditTabTips[mode])
 end
 local runner=caption(audit,410,8,235,34,"",13,sage)
 local status=caption(audit,22,44,920,28,"Reading the living roster…",15,sage)
 button(audit,877,10,70,29,"Close",13,blue,ink,function()audit.Visible=false end)
 local info=caption(audit,727,10,74,29,"",13,ink)
 local prevPage=button(audit,654,10,63,29,"Prev",13,blue,ink,function()page=math.max(1,page-1);refresh()end)
 local nextPage=button(audit,803,10,63,29,"Next",13,blue,ink,function()page=page+1;refresh()end)
 local cells={}
 local healthRows={}
 for i=0,8 do
  local row=rect(audit,14,76+i*34,940,33,i==0 and blue or (i%2==0 and rgb(23,43,46) or bg),4)
  local health=rect(audit,14,76+i*34,940,33,i==0 and blue or (i%2==0 and rgb(23,43,46) or bg),4)
  health.Visible=false
  healthRows[i]={health,caption(health,12,0,157,33,i==0 and "System" or "",14,gold),caption(health,175,0,753,33,i==0 and "Current session" or "",14,ink)}
  local widths={174,140,196,159,189,81}
  cells[i]={};local x=9
  for j,k in ipairs({"Resident","Current / last","Qwen choice • trace","Started","Last result","Letter"}) do
   cells[i][j]=caption(row,x,0,widths[j]-10,33,i==0 and k or "",13,i==0 and gold or ink)
   x=x+widths[j]
  end
 end
 local disk=caption(audit,22,390,925,36,"",15,gold)
 local boot=caption(audit,22,425,925,34,"",14,sage)
 local evidence=caption(audit,176,499,766,50,"Save, then verify the snapshot for measured outcomes, signed boards and Qwen actions.",14,sage)
 local verifyAt=0
 local verifyButton=button(audit,22,506,139,36,"Verify save",14,blue,ink,function()
  if os.clock()<verifyAt then return end
  if workspace:GetAttribute("HearthSaving") then evidence.Text="Wait for the current save to finish, then verify it.";return end
  verifyAt=os.clock()+4
  local stamp=verifyAt
  local pending="Checking saved decisions and Qwen…"
  evidence.Text=pending;remote:FireServer("receiptCheck")
  task.delay(15,function()
   if verifyAt==stamp and evidence.Text==pending then evidence.Text="No verification reply yet. Check the launcher connection and try again." end
  end)
 end)
 verifyButton.Visible=not direct
 addTip(verifyButton,"Verify Save","Checks the latest saved world snapshot for measured resident outcomes, signed boards, and Qwen actions.")
 if direct then evidence.Text="Direct Studio • in-memory only. Use the launcher for optional Qwen and local saves." end
 local legend=caption(audit,22,462,925,34,"",13,ink)
 game:GetService("ReplicatedStorage"):WaitForChild("HeelKawnCivData").OnClientEvent:Connect(function(d)
  if type(d)~="table" then return end
  if d.type=="receiptAnswer" then evidence.Text=d.message;return end
  if d.type=="impact" then
   local toast=caption(title,0,0,410,46,d.message,16,ink)
   toast.AnchorPoint=Vector2.new(.5,.5);toast.Position=UDim2.fromScale(.5,.65);toast.BackgroundTransparency=.09;toast.BackgroundColor3=rgb(21,40,41);toast.TextXAlignment=Enum.TextXAlignment.Center
   if title:FindFirstChild("ImpactNotice") then title.ImpactNotice:Destroy() end
   toast.Name="ImpactNotice";task.delay(2.5,function() toast:Destroy() end);return
  end
  if d.type=="planResult" then msg.Text=d.message;return end
  if d.type~="worldAudit" then return end
  if watchMind.id then
   if d.watchMissing==watchMind.id then watchMind.stop() else watchMind.update(d) end
   return
  end
  if not audit.Visible then return end
  lastAudit=d
  drawAudit(d)
 end)
 local focusId
 do
  local card=rect(title,18,170,346,156,bg,12)
  local scale=Instance.new("UIScale");scale.Parent=card
  card.Visible=false
  local person=caption(card,13,6,214,32,"",15,gold)
  local activity=caption(card,13,42,321,42,"",14,ink)
  local note=caption(card,13,85,321,57,"",13,sage)
  local ghost,highlight
  for _,text in ipairs({person,activity,note}) do text.TextTruncate=Enum.TextTruncate.AtEnd end
  local function clear()
   if ghost then ghost:Destroy();ghost=nil end
   if highlight then highlight:Destroy();highlight=nil end
  end
  function watchMind.stop()
   watchMind.id=nil;card.Visible=false;clear()
  end
  function watchMind.update(d)
   if not watchMind.id then return end
   if not pl:GetAttribute("HeelKawnObserverMode") or workspace:GetAttribute("HKTitle") then watchMind.stop();return end
   if not title.Enabled then clear();return end
   if d.watching~=watchMind.id then return end
   if not workspace.CurrentCamera then clear();return end
   if (ghost and not ghost.Parent) or (highlight and not highlight.Parent) then clear() end
   local row
   for _,v in ipairs(d.liveMinds or {}) do if v.id==watchMind.id then row=v;break end end
   if not row then watchMind.stop();return end
   page=d.page
   scale.Scale=math.clamp(math.min(surface.AbsoluteSize.X/590,surface.AbsoluteSize.Y/520),.55,1)
   person.Text=row.name
   activity.Text=string.sub(row.detail,1,#row.task)==row.task and row.detail or (row.task.."   /   "..row.detail)
   note.Text=row.lines[1] or row.latest
   if d.subject and d.subject.Parent then
    if not highlight then
     highlight=Instance.new("Highlight");highlight.FillTransparency=.9;highlight.OutlineColor=gold
     highlight.DepthMode=Enum.HighlightDepthMode.Occluded;highlight.Parent=workspace.CurrentCamera
    end
    highlight.Adornee=d.subject
   elseif highlight then highlight:Destroy();highlight=nil end
   if d.plannedFrame and d.plannedSize then
    if not ghost then
     ghost=Instance.new("Part");ghost.Name="Resident placement preview"
     ghost.Anchored=true;ghost.CanCollide=false;ghost.CanTouch=false;ghost.CanQuery=false
     ghost.CastShadow=false;ghost.Transparency=.82;ghost.Color=sage;ghost.Material=Enum.Material.Neon
     local outline=Instance.new("SelectionBox");outline.Color3=sage;outline.LineThickness=.045
     outline.Adornee=ghost;outline.Parent=ghost
    end
    ghost.Size=d.plannedSize;ghost.CFrame=d.plannedFrame;ghost.Parent=workspace.CurrentCamera
   elseif ghost then ghost:Destroy();ghost=nil end
  end
  button(card,231,8,64,28,"Roster",13,blue,ink,function()watchMind.stop();audit.Visible=true;refresh()end)
  button(card,301,8,34,28,"X",14,blue,ink,watchMind.stop)
  watchMind.pin=button(audit,807,44,137,27,"Watch in world",13,gold,bg,function()
   if not focusId or not pl:GetAttribute("HeelKawnObserverMode") then return end
   watchMind.id=focusId;person.Text="Finding resident";activity.Text="";note.Text=""
   audit.Visible=false;card.Visible=true;refresh()
  end)
  watchMind.pin.Visible=false
  audit:GetPropertyChangedSignal("Visible"):Connect(function() if audit.Visible then watchMind.stop() end end)
  title:GetPropertyChangedSignal("Enabled"):Connect(clear)
  pl:GetAttributeChangedSignal("HeelKawnObserverMode"):Connect(watchMind.stop)
  workspace:GetAttributeChangedSignal("HKTitle"):Connect(watchMind.stop)
 end
 local mindPanel=rect(audit,14,76,940,476,bg,8)
 mindPanel.Visible=false
 local liveRows={}
 local function short(parent,x,y,w,h,n,color)
  local a=caption(parent,x,y,w,h,"",n,color)
  a.TextWrapped=false;a.TextTruncate=Enum.TextTruncate.AtEnd
  return a
 end
 for _,v in ipairs({{12,172,"Resident"},{187,158,"Doing now"},{349,194,"Focus"},{550,380,"Latest activity"}}) do
  short(mindPanel,v[1],0,v[2],29,14,gold).Text=v[3]
 end
 for i=1,8 do
  local b=button(mindPanel,0,30+(i-1)*33,940,31,"",13,blue,ink,function()
   local row=lastAudit and lastAudit.liveMinds and lastAudit.liveMinds[i]
   if row then focusId=row.id;drawAudit(lastAudit) end
  end)
  liveRows[i]={b,short(b,12,0,170,31,14,ink),short(b,187,0,158,31,14,ink),short(b,349,0,194,31,13,sage),short(b,550,0,380,31,13,ink)}
 end
 local detail=short(mindPanel,12,298,916,29,16,gold)
 local supply=short(mindPanel,12,327,916,25,14,sage)
 local events={}
 for i=1,4 do events[i]=short(mindPanel,12,354+(i-1)*28,916,28,14,i==1 and ink or sage) end
 local function showMind(d)
  local focus=d.liveMinds[1]
  for i,r in ipairs(d.liveMinds) do if r.id==focusId then focus=r end end
  focusId=focus and focus.id
  status.Text="Select a resident to follow their decisions.   Gold marks recent activity.     /     World tick "..d.tick
  runner.Text="Local Qwen  /  "..d.runner
  for i,c in ipairs(liveRows) do
   local r=d.liveMinds[i]
   c[1].Visible=r~=nil
   if r then
    c[1].BackgroundColor3=r==focus and rgb(52,94,86) or (i%2==0 and rgb(25,49,50) or rgb(19,39,41))
    c[2].Text=r.name;c[3].Text=r.task;c[4].Text=r.focus;c[5].Text=r.latest
    c[5].TextColor3=r.stamp>=0 and d.tick-r.stamp<=6 and gold or ink
   end
  end
  detail.Text=focus and (focus.name.."    /    "..focus.detail) or "No residents here yet"
  supply.Text=focus and focus.needs or ""
  for i,e in ipairs(events) do e.Text=focus and focus.lines[i] or "" end
 end
 local foodPanel=rect(audit,14,76,940,476,bg,8)
 foodPanel.Visible=false
 local foodLines={}
 for i=1,14 do foodLines[i]=short(foodPanel,12,4+(i-1)*33,916,32,14,i==1 and gold or i%2==0 and sage or ink) end
 drawAudit=function(d)
  local localView=viewMode=="Minds"
  local health=viewMode=="Health"
  local food=viewMode=="Food"
  foodPanel.Visible=food
  local show=localView and d.liveMinds~=nil
  mindPanel.Visible=show
  watchMind.pin.Visible=show and #d.liveMinds>0 and pl:GetAttribute("HeelKawnObserverMode")==true
  for _,element in ipairs({disk,boot,legend,evidence}) do element.Visible=not show and not food end
  verifyButton.Visible=not show and not food and not direct
  prevPage.Visible=not health and not food;nextPage.Visible=prevPage.Visible;info.Visible=prevPage.Visible
  for i=0,8 do
   cells[i][1].Parent.Visible=not health and not show and not food
   healthRows[i][1].Visible=health
  end
  page=d.page;info.Text=page.." / "..d.pages
  if show then showMind(d);return end
  if food then
   local m=d.market
   runner.Text="Sanctuary   /   tick "..d.tick
   status.Text=m and m.status or "Waiting for the sanctuary market"
   for i,line in ipairs(foodLines) do line.Text=m and m.rows[i-1] or "" end
   foodLines[1].Text=m and m.stock or ""
   if m and #m.rows==0 then foodLines[2].Text="Waiting for the first sale, meal or interrupted visit." end
   foodLines[14].Text="This session only. Harvest and eating times show activity, not the origin of individual items."
   return
  end
  runner.Text="Qwen "..d.runner.."    /    "..d.failed.." invalid or failed    /    "..d.discarded.." stale or declined"
  status.Text=d.total.." living NPCs     •     "..d.actions.." Qwen choices     /     "..d.started.." started     /     "..d.observed.." with results     /     "..d.letters.." board letters"
  local headings={"Resident","Current / last","Qwen choice • trace","Review / entry","Result","Letter"}
  local rows=d.rows
  legend.Text="Counts are distinct residents this session. Local turns never count as Qwen responses."
  if localView and d.minds then
   headings={"Resident","Current / last","At entry • estimate","Wins / trials • votes","Last observed","Q wins"}
   rows=d.minds
   legend.Text="Q wins counts successes / measured Qwen choices. Unfinished actions earn no result. Estimates change with experience."
   status.Text=d.total.." living residents    /    Personal decisions and observed results    •    Page "..d.page.." of "..d.pages
  end
  for j=1,6 do cells[0][j].Text=headings[j] end
  for i=1,8 do for j=1,6 do cells[i][j].Text=rows[i] and rows[i][j] or "" end end
  local function attr(k)return workspace:GetAttribute(k)end
  if not localView and attr("HKDecisionLastResult") and attr("HKDecisionLastResult")~="" then
   legend.Text=string.format("Last review  %s   ·   %d ticks   ·   reply %.1fs   ·   decision %.1fs   ·   last save capture %.0f ms",
    attr("HKDecisionLastResult"),attr("HKDecisionAgeTicks") or 0,(attr("HKDecisionWaitMs") or 0)/1000,(attr("HKDecisionReviewMs") or 0)/1000,attr("HKSaveCaptureMs") or 0)
  elseif attr("HKStudioAssetNotice") then legend.Text=attr("HKStudioAssetNotice") end
  if attr("HKModelError") then runner.Text="Tutor   /   "..attr("HKModelError"):sub(1,54) end
  local saved=attr("HKVerifiedGen")
  disk.Text=(saved and ("Session snapshot matched   /   "..saved.."   •   tick "..tostring(attr("HKVerifiedTick")).."   •   "..tostring(attr("HKVerifiedBytes")).." bytes") or "No new disk readback yet. Press Save.").."     /     "..tostring(attr("HearthStatus") or "")
  disk.TextColor3=gold
  if attr("HKSavePhase")=="Upload halted" or attr("HKSavePhase")=="Capture failed" then
   disk.Text="Latest save failed. Check Health before leaving the world."
   disk.TextColor3=rgb(255,158,124)
  end
  if direct then disk.Text="Running directly in Studio. Closing Play ends this world." end
  if health then
   local report,alert=healthReport(d,attr,direct,pl:GetAttribute("HKFallbackMeshes") or 0,pl:GetAttribute("HKFallbackTextures") or 0)
   for i,row in ipairs(report) do
    healthRows[i][2].Text=row[1];healthRows[i][3].Text=row[2]
   end
   status.Text=alert and "Needs attention   /   Check the affected system below" or "Session health   /   Updates every two seconds"
   local g=d.guidance
   legend.Text=g and string.format("Local resource reviews   %d considered    /    %d priority changes    /    %d entered    /    %d successful of %d observed",g.reviewed,g.changed,g.entered,g.success,g.results) or "Full preparation includes capture and scheduling waits."
   disk.TextColor3=alert and rgb(255,158,124) or sage
   disk.Text=direct and "Temporary session" or (attr("HearthStatus") or "Local world")
  end
  boot.Text=d.error or ((attr("HKLoadedTick") and ("Opened save "..tostring(attr("HKLoadedGen")).." at tick "..attr("HKLoadedTick")) or "Started a new world").."     /     Live tick "..d.tick.."     •     "..d.parts.." building components")
 end
 local function overlay()
  pg:SetAttribute("TownOverlay",daybook.Visible or stable.Visible or ledger.Visible or halls.Visible or audit.Visible or build.Visible)
 end
 for _,window in ipairs({halls,audit,build,ledger,daybook,stable}) do window:GetPropertyChangedSignal("Visible"):Connect(overlay) end
 game:GetService("UserInputService").InputBegan:Connect(function(input,processed)
  if not processed and (input.KeyCode==Enum.KeyCode.Delete or input.KeyCode==Enum.KeyCode.Insert) and not workspace:GetAttribute("HKTitle") then
   remote:FireServer("impact",pl:GetMouse().Target,input.KeyCode==Enum.KeyCode.Insert)
  end
  if not processed and (input.KeyCode==Enum.KeyCode.X or input.KeyCode==Enum.KeyCode.Escape) then daybook.Visible=false;stable.Visible=false;closeLedger();halls.Visible=false;audit.Visible=false;build.Visible=false end
 end)
 local elapsed,hallElapsed=0,0
 game:GetService("RunService").Heartbeat:Connect(function(dt)
  if halls.Visible then
   hallElapsed=hallElapsed+(dt or 0)
   if hallElapsed>8 then hallElapsed=0;check() end
  else hallElapsed=0 end
  if audit.Visible or (watchMind.id and title.Enabled) then elapsed=elapsed+(dt or 0);if elapsed>=(viewMode=="Minds" and .8 or 2) then elapsed=0;refresh() end end
 end)
 local function sync()
  local shown=workspace:GetAttribute("HKTitle")==true
  if shown then audit.Visible=false;build.Visible=false;halls.Visible=false end
  surface.Visible=shown;bar.Visible=not shown;opening=false
  if not shown then control:UnbindAction(action);return end
  local generation=workspace:GetAttribute("HearthGeneration") or 0
  local saved=generation>0
  watch.Text=saved and "Continue & Observe" or "Observe World"
  play.Text=saved and "Continue & Play" or "Play"
  meta.Text=saved and ("Session snapshot   "..generation.."     •     Tick   "..(workspace:GetAttribute("HKTitleTick") or 0)) or "New world     •     Three river villages"
  census.Text=(workspace:GetAttribute("HKHallSize") or 4).." Varkesh     /     The Lantern Ward"
  tip.Text="Choose Play or Observe to enter "..tostring(workspace:GetAttribute("HKWorldName") or "this world").."."
  if direct then tip.Text="Temporary world. Choose Observe, then Councils. Stopping Play ends this world." end
  if workspace:GetAttribute("HearthResting") then
   local left=workspace:GetAttribute("HKDeparture")
   if left=="clear" then tip.Text="Saved. Continue this world, or save, stop Play and press Play again to choose another world."
   elseif left=="unknown" then tip.Text="Paused. Checking the launcher connection before closing…"
   elseif left=="hold" then tip.Text="The tutor paused after an incomplete reply. You can resume with resident decisions."
   else tip.Text="Paused. Waiting for Qwen to finish. Keep Studio and the launcher open." end
  end
  local qstate=workspace:GetAttribute("HKQwenConnectionState")
  link.Text=tostring(workspace:GetAttribute("HeelKawnBuild") or "HK347").."    /    Resident minds    /    "..(workspace:GetAttribute("HK304Tutor") and (qstate=="ready" and "Qwen connected" or qstate=="connecting" and "Qwen reconnecting" or "Qwen enabled - awaiting connection") or "Qwen unavailable / local minds").."   •   Click this line to reconnect Qwen"
  local view=surface.AbsoluteSize
  fit.Scale=math.max(.1,math.min(1.24,(view.X-40)/990,(view.Y-100)/520))
 end
 workspace:GetAttributeChangedSignal("HKTitle"):Connect(sync)
 workspace:GetAttributeChangedSignal("HKQwenConnectionState"):Connect(function()if workspace:GetAttribute("HKTitle") then sync() end end)
 workspace:GetAttributeChangedSignal("HKDeparture"):Connect(function()if workspace:GetAttribute("HKTitle") then sync() end end)
 surface:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() if surface.Visible then sync() end end)
 local function update()
  if direct then state.Text="Resident minds   •   Temporary world";return end
  if workspace:GetAttribute("HearthSaving") then state.Text=({Capturing="Capturing…",Preparing="Preparing…",Uploading="Uploading…"})[workspace:GetAttribute("HKSavePhase")] or "Saving…"
  else state.Text=workspace:GetAttribute("HearthStatus") or "Local world" end
 end
 workspace:GetAttributeChangedSignal("HearthStatus"):Connect(update)
 workspace:GetAttributeChangedSignal("HearthSaving"):Connect(update)
 workspace:GetAttributeChangedSignal("HKSavePhase"):Connect(update)
 game:GetService("ReplicatedStorage"):WaitForChild("HeelKawnCivData").OnClientEvent:Connect(function(d)
  if type(d)=="table" and d.type=="hearth" and d.message and d.message~="" then state.Text=d.message end
 end)
 sync();update()
end

-- The world picker is deliberately independent of the world HUD. It runs
-- before the server restores or creates any civilization.
local function worldPicker(remote)
 center.Visible=false
 local panel=box(backdrop,UDim2.fromOffset(760,560),UDim2.fromScale(.5,.5),bg)
 panel.AnchorPoint=Vector2.new(.5,.5)
 local scale=Instance.new("UIScale");scale.Parent=panel
 local function fit()
  local v=backdrop.AbsoluteSize;scale.Scale=math.max(.1,math.min(1.2,(v.X-24)/760,(v.Y-24)/560))
 end
 fit();local resize=backdrop:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
 local function label(x,y,w,h,value,n,color)
  local a=Instance.new("TextLabel");a.BackgroundTransparency=1;a.Position=UDim2.fromOffset(x,y);a.Size=UDim2.fromOffset(w,h)
  a.Text=value;a.TextSize=n;a.TextColor3=color;a.Font=Enum.Font.GothamMedium;a.TextWrapped=true;a.TextXAlignment=Enum.TextXAlignment.Left;a.Parent=panel;return a
 end
 local function button(parent,x,y,w,h,value,cb)
  local a=Instance.new("TextButton");a.Position=UDim2.fromOffset(x,y);a.Size=UDim2.fromOffset(w,h);a.Text=value;a.TextSize=16
  a.TextColor3=ink;a.BackgroundColor3=Color3.fromRGB(49,91,79);a.Font=Enum.Font.GothamBold;a.TextWrapped=true;a.Parent=parent
  local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(0,7);corner.Parent=a;a.Activated:Connect(cb);return a
 end
 label(28,10,400,52,"HeelKawn",38,gold)
 label(30,65,242,34,"Saved games",21,ink)
 local note=label(30,104,704,32,"Reading saved worlds...",15,sage)
 local list=Instance.new("ScrollingFrame");list.Position=UDim2.fromOffset(28,144);list.Size=UDim2.fromOffset(704,232);list.BackgroundColor3=Color3.fromRGB(22,43,46)
 list.BorderSizePixel=0;list.ScrollBarThickness=7;list.CanvasSize=UDim2.fromOffset(0,0);list.Parent=panel
 local name=Instance.new("TextBox");name.Position=UDim2.fromOffset(28,430);name.Size=UDim2.fromOffset(456,44);name.PlaceholderText="World name (optional)";name.Text="";name.ClearTextOnFocus=false
 name.TextSize=18;name.TextColor3=ink;name.BackgroundColor3=Color3.fromRGB(35,57,58);name.Font=Enum.Font.GothamMedium;name.Parent=panel
 local status=label(28,487,704,60,"Your existing worlds are never overwritten.",15,sage)
 local page,pages=1,1;local busy,done=false,false;local pinnedWorld=""
 local pageLabel=label(300,383,180,36,"",15,sage)
 local function invoke(op,mode,world,p)
  local ok,result=pcall(function()return remote:InvokeServer(op,mode,world,p)end)
  if not ok or type(result)~="table" then return nil,"Launcher unavailable. Keep it open and try again." end
  if result.error then return nil,tostring(result.error) end
  return result
 end
 local function choose(mode,world)
  if busy or done then return end
  busy=true;status.Text="Opening world..."
  local result,err=invoke("select",mode,world,1)
  if result and result.selected then done=true;status.Text="Opening "..result.name;return end
  busy=false;status.Text=err or "World selection was not accepted."
 end
 local newButton=button(panel,500,430,232,44,"New Game",function()
  if pinnedWorld and pinnedWorld~="" then
   note.Text="To create a fresh save slot, stop Play and press Play again (current world is protected)."
   status.Text="Tip: Click Continue above to jump right back into your world."
   return
  end
  choose("new",name.Text)
 end)
 newButton.BackgroundColor3=gold; newButton.TextColor3=bg
 local selected,allNames,checks={},{},{}
 local selectAll,deleteSelected,refresh
 local function selection()
  local names={}
  for _,world in ipairs(allNames) do
   if selected[world] then table.insert(names,world) end
  end
  return names
 end
 local function updateChecks()
  local n=#selection()
  local available=pinnedWorld=="" and #allNames>0
  selectAll.Visible=available
  selectAll.Text=n==#allNames and "Clear all" or "Select all"
  deleteSelected.Visible=available
  deleteSelected.Active=n>0;deleteSelected.AutoButtonColor=n>0
  deleteSelected.Text="Delete selected ("..n..")"
  deleteSelected.BackgroundColor3=n>0 and Color3.fromRGB(142,57,51) or Color3.fromRGB(56,69,70)
  for world,check in pairs(checks) do
   check.Text=selected[world] and "\u{2713}" or ""
   check.BackgroundColor3=selected[world] and gold or Color3.fromRGB(35,57,58)
  end
  if pinnedWorld=="" then
   if #allNames==0 then note.Text="Name your first world below or leave the name blank."
   elseif n>0 then note.Text=n.." of "..#allNames.." selected across all pages. Click a row to change your selection."
   else note.Text="Choose a world to load, or tick the boxes to select saves for deletion." end
  end
 end
 local function toggle(world)
  if busy or done then return end
  selected[world]=not selected[world] or nil
  updateChecks()
 end
 local function confirmRemoval(names)
  if done or busy or #names==0 or pinnedWorld~="" then return end
  busy=true
  local overlay=box(panel,UDim2.fromScale(1,1),UDim2.new(),bg)
  overlay.Active=true;overlay.ZIndex=5
  overlay.Name="ConfirmRemoval"
  local function prompt(y,h,value,n,color)
   local t=label(52,y,656,h,value,n,color)
   t.Parent=overlay;t.ZIndex=6;t.TextXAlignment=Enum.TextXAlignment.Center
  end
  prompt(106,54,#names==1 and "Delete this saved game?" or ("Delete "..#names.." saved games?"),26,gold)
  local summary=names[1]
  if #names>1 then
   if #names==#allNames then summary="All saved games on every page are selected."
   elseif #names<=3 then summary=table.concat(names,"  /  ")
   else summary=names[1]..", "..names[2].." and "..(#names-2).." more checked saves." end
  end
  prompt(166,94,summary,19,ink)
  prompt(258,62,"These saves will move to the local .Removed archive. Backups will stay where they are.",16,sage)
  local cancel=button(overlay,122,354,240,52,"Cancel",function()
   if not overlay.Parent then return end
   overlay:Destroy();busy=false
  end)
  cancel.ZIndex=6
  local confirm=button(overlay,398,354,240,52,"Delete ("..#names..")",function()
   if not overlay.Parent then return end
   overlay:Destroy()
   status.Text="Moving selected saves to the local archive..."
   local removed,problem=0,nil
   for i=1,#names,40 do
    local batch=table.move(names,i,math.min(#names,i+39),1,{})
    local r,e=invoke("deleteMany",#batch,batch,1)
    if not r then problem=e;break end
    for _,world in ipairs(r.removed or {}) do
     selected[world]=nil;removed+=1
    end
    local failed=r.failed and r.failed[1]
    if failed and not problem then problem=failed.name.." - "..failed.error end
   end
   busy=false
   if refresh(page) then
    status.Text="Archived "..removed.." of "..#names.."."..(problem and ("  "..problem) or " You can recover these saves from .Removed.")
   end
  end)
  confirm.ZIndex=6;confirm.BackgroundColor3=Color3.fromRGB(142,57,51)
 end
 selectAll=button(panel,326,62,148,40,"Select all",function()
  if busy or done then return end
  local clear=#selection()==#allNames
  table.clear(selected)
  if not clear then for _,world in ipairs(allNames) do selected[world]=true end end
  updateChecks()
 end)
 deleteSelected=button(panel,484,62,248,40,"Delete selected (0)",function()
  confirmRemoval(selection())
 end)
 updateChecks()
 refresh=function(p)
  if busy or done then return end
  busy=true;status.Text="Reading saved worlds..."
  local result,err=invoke("list","","",p)
  busy=false
  if not result then status.Text=err;return end
  for _,child in ipairs(list:GetChildren()) do child:Destroy() end
  table.clear(checks)
  allNames=result.names or {}
  local retained={}
  for _,world in ipairs(allNames) do retained[world]=selected[world] end
  selected=retained
  page=result.page or 1;pages=result.pages or 1;pageLabel.Text="Page "..page.." / "..pages
  local count=0
  local function manage(op,arg,world)
   if busy or done then return nil,"Wait for the current operation." end
   busy=true
   local result,err=invoke(op,arg,world,1)
   busy=false
   return result,err
  end
  for _,row in ipairs(result.worlds or {}) do
   if result.selected=="" or result.selected==row.name then
    count=count+1
    local world=row.name
    local display=world:match("^Dev%-%x+$") and ("Saved world "..tostring((page-1)*40+count)) or world
    local isCurrent=result.selected and result.selected==world
    local detail=tostring(row.modified or "").."   •   Tick "..tostring(row.tick or "?")
    if row.age~=nil then detail=detail.."   •   Age "..tostring(row.age) end
    if row.population~=nil then detail=detail.."   •   "..tostring(row.population).." people" end
    local y=(count-1)*52+6
    if not isCurrent then
     local check=button(list,8,y+4,38,38,"",function()toggle(world)end)
     check.Name="Select_"..world;check.TextSize=24;check.TextColor3=bg
     local outline=Instance.new("UIStroke");outline.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
     outline.Color=sage;outline.Thickness=1.5;outline.Parent=check
     checks[world]=check
    end
    local rowBtn=button(list,54,y,384,46,"",function()
     if busy or done then return end
     if #selection()>0 then toggle(world);return end
     if row.problem then status.Text=tostring(row.problem)..". You can remove this slot safely.";return end
     choose("load",world)
    end)
    local function rowText(top,value,n,color)
     local t=label(10,top,364,21,value,n,color)
     t.Parent=rowBtn;t.TextWrapped=false;t.TextTruncate=Enum.TextTruncate.AtEnd
    end
    rowText(2,display,16,ink)
    rowText(23,row.problem or ((isCurrent and "Continue" or "Load").."  \u{2022}  "..detail),13,row.problem and gold or sage)
    if isCurrent then continue end
    button(list,444,y,82,46,"Rename",function()
     if busy or done then return end
     local new=name.Text
     if new=="" or new==world then status.Text="Type the new name in the box below, then click Rename." return end
     local r,e=manage("rename",new,world)
     if e then status.Text=tostring(e) return end
     if r and r.renamed==true then selected[new]=selected[world];selected[world]=nil;name.Text="";refresh(page);status.Text="Renamed to "..new.."." else status.Text="Launcher did not confirm the rename." end
    end)
    button(list,532,y,78,46,"Backup",function()
     if busy or done then return end
     local r,e=manage("backup","",world)
     if e then status.Text=tostring(e) return end
     status.Text=(r and r.backedUp==true) and ("Backup of "..display.." created.") or "Launcher did not confirm the backup."
    end)
    local del=button(list,616,y,72,46,"Delete",function()confirmRemoval({world}) end)
    del.BackgroundColor3=Color3.fromRGB(96,42,42)
   end
  end
  list.CanvasSize=UDim2.fromOffset(0,count*52+10);list.CanvasPosition=Vector2.new(0,0)
  pinnedWorld=result.selected or ""
  if pinnedWorld~="" then
   newButton.Visible=false; name.Visible=false
   if count==0 then
    local cont=button(list,8,6,674,46,"Continue Game",function()choose("load",pinnedWorld)end)
    cont.BackgroundColor3=gold; cont.TextColor3=bg
   end
   note.Text="Continue the current world. This launcher is connected to one save."
   status.Text="For another world, save, stop Play and press Play again."
  else
   newButton.Visible=true; name.Visible=true
   status.Text=count==0 and "No saved worlds yet. Press New Game to begin!" or "Choose a saved world or press New Game."
  end
  updateChecks()
  return true
 end
 button(panel,28,383,120,36,"Previous",function()refresh(math.max(1,page-1))end)
 button(panel,156,383,120,36,"Next",function()refresh(math.min(pages,page+1))end)
 button(panel,612,383,120,36,"Refresh",function()refresh(page)end)
 refresh(1)
 while not done and gui.Parent and workspace:GetAttribute("HeelKawnStartup")=="Choose your world" do task.wait(.1) end
 resize:Disconnect();panel:Destroy();center.Visible=true;start=os.clock()
end

local function loading()
 local pickerShown=false
 while gui.Parent and not dismissed do
  local view=backdrop.AbsoluteSize
  size.Scale=math.min(1,math.max(.1,(view.X-14)/660),math.max(.1,(view.Y-24)/430))
  local stage=workspace:GetAttribute("HeelKawnStartup")
  if stage=="Choose your world" and not pickerShown then
   local picker=game:GetService("ReplicatedStorage"):FindFirstChild("HeelKawnWorldMenu")
   if picker then pickerShown=true;worldPicker(picker);stage=workspace:GetAttribute("HeelKawnStartup") end
  end
  local errorText=workspace:GetAttribute("HeelKawnStartupError")
  local join=pl:GetAttribute("HeelKawnPlayerStartup") or ""
  local status=stages[stage] or {.02,stage or "Connecting to the world"}
  local hud=pg:FindFirstChild("HeelKawnPlayerUI")
  local ready=hud and hud:GetAttribute("HUDReady")
  local elapsed=math.floor(os.clock()-start)
  local remote=game:GetService("ReplicatedStorage"):FindFirstChild("HeelKawnPlayerAction")
  if ready and not sent and remote and workspace:GetAttribute("HeelKawnActionsReady") then
   remote:FireServer("clientReady");sent=true
  end
  if stage=="Charting the mainland, outer seas and Amarith" then
   local f=workspace:GetAttribute("HeelKawnRegionProgress") or 0
   status={.06+.73*f,"Shaping the islands and Amarith   "..math.floor(100*f).."%"}
  elseif stage=="Running" or (stage=="Starting simulation" and workspace:GetAttribute("HKTitle")) then
   if ready and sent and join=="Avatar ready" then
    if workspace:GetAttribute("HKTitle") then lobby(remote);return end
    if hud:GetAttribute("PlayerStateReady") then return end
   end
   status[2]=(join=="Avatar ready" and "Connecting the controls") or (join~="" and join or "Joining the settlement")
  end
  if stage=="Restoring world state" and workspace:GetAttribute("HearthReturning") then status[2]="Restoring your home and belongings" end
  phase.Text=status[2]..string.format("    %d:%02d",math.floor(elapsed/60),elapsed%60);progress.Size=UDim2.fromScale(status[1],1)
  if errorText and errorText~="" or join:lower():find("error") or join:lower():find("failed") then
   phase.Text="Startup stopped. Open Studio’s Output window for details."
   foot.Text=tostring(errorText~="" and errorText or join):sub(1,126)
   byline.Text="STOP PLAY    /    KEEP THIS LOCAL COPY"
   return true
  end
  if elapsed>0 then
   foot.Text=({"WASD to walk. Hold the right mouse button to look around.","Press N to find timber, stone, berries and the stockpile.","Every inhabitant has a life of their own. Press F to observe.","Try combining two stones. A failed trial keeps the materials."})[math.floor(elapsed/6)%4+1]
  end
  if elapsed>30 and stage=="Running" and not workspace:GetAttribute("HKTitle") then
   show.Visible=true;byline.Visible=false
  end
  if elapsed>90 and (not stage or stage=="Running") then
   phase.Text="Still waiting for the "..(not stage and "server" or not ready and "interface" or "avatar")..". Check Studio’s Output window."
   control:UnbindAction(action)
  end
  task.wait(.15)
 end
end
local ok,keep=xpcall(loading,debug.traceback)
control:UnbindAction(action)
if not ok then warn(keep) end
if not ok or not keep then gui:Destroy() end
