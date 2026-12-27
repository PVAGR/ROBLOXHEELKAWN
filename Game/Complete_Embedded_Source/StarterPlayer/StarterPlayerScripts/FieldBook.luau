-- A read-only field book. Refresh only when in use. One marker, no travel actions.
local Players=game:GetService("Players")
local RS=game:GetService("RunService")
local Input=game:GetService("UserInputService")
local store=game:GetService("ReplicatedStorage")
local me=Players.LocalPlayer
local pg=me:WaitForChild("PlayerGui")
local core=pg:WaitForChild("HeelKawnPlayerUI")
local nav=pg:WaitForChild("HeelKawnUINavigation")
local actions=store:WaitForChild("HeelKawnPlayerAction")
local data=store:WaitForChild("HeelKawnCivData")
local gui=Instance.new("ScreenGui");gui.Name="HKFieldBook";gui.ResetOnSpawn=false;gui.DisplayOrder=23;gui.Parent=pg
local ink=Color3.fromRGB(245,239,221)
local gold=Color3.fromRGB(232,193,126)
local pale=Color3.fromRGB(178,201,189)
local pine=Color3.fromRGB(23,37,36)
local card=Color3.fromRGB(39,57,51)
local green=Color3.fromRGB(70,102,79)
local function item(parent,kind,x,y,w,h,bg)
 local o=Instance.new(kind);o.Size=UDim2.fromOffset(w,h);o.Position=UDim2.fromOffset(x,y)
 o.BackgroundTransparency=bg and 0 or 1;o.BorderSizePixel=0
 if bg then o.BackgroundColor3=bg;local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,8);c.Parent=o end
 o.Parent=parent;return o
end
local function text(parent,x,y,w,h,s,n,c)
 local o=item(parent,"TextLabel",x,y,w,h);o.Text=s;o.TextXAlignment=Enum.TextXAlignment.Left;o.TextWrapped=true
 o.TextSize=n;o.TextColor3=c or ink;o.Font=Enum.Font.GothamMedium;return o
end
local function button(parent,x,y,w,h,s,handler)
 local b=item(parent,"TextButton",x,y,w,h,card);b.Text=s;b.TextColor3=ink;b.TextSize=14;b.Font=Enum.Font.GothamMedium;b.TextWrapped=true;b.Activated:Connect(handler);return b
end
local book=item(gui,"Frame",0,0,724,448,pine);book.Name="FieldBook";book.AnchorPoint=Vector2.new(.5,.5);book.Position=UDim2.fromScale(.5,.5);book.Visible=false;book.Active=true
local outer=Instance.new("UIStroke");outer.Color=green;outer.Parent=book
text(book,20,10,475,31,"Field book",23,gold)
local stamp=text(book,320,9,288,34,"Waiting for the settlement",13,pale);stamp.TextXAlignment=Enum.TextXAlignment.Right
button(book,622,10,84,32,"Close  X",function() book.Visible=false end)
local summary=item(book,"Frame",18,56,688,82,card)
local work=text(summary,14,8,660,21,"",15,ink)
local stock=text(summary,14,30,660,22,"",14,pale)
local facts=text(summary,14,53,660,21,"",13,gold)
local list=item(book,"ScrollingFrame",18,195,242,230)
list.ScrollBarThickness=4;list.ScrollBarImageColor3=green;list.CanvasSize=UDim2.new()
local page=item(book,"Frame",274,195,432,230,card)
local heading=text(page,16,10,400,32,"Choose a place or a person",19,gold)
local details=item(page,"ScrollingFrame",16,46,400,121)
details.CanvasSize=UDim2.fromOffset(0,0);details.ScrollBarThickness=3;details.ScrollBarImageColor3=pale
details.AutomaticCanvasSize=Enum.AutomaticSize.Y
local story=text(details,0,0,390,0,"",14,ink);story.TextYAlignment=Enum.TextYAlignment.Top;story.AutomaticSize=Enum.AutomaticSize.Y
local note=text(book,262,145,444,40,"",13,pale);note.TextXAlignment=Enum.TextXAlignment.Right
local rowButtons={}
local descriptions={
 wood="Look for a tree trunk. Press 1 for empty hands, then aim and press E. Trees also yield bark fiber and seeds when there is room in your pack.",
 stone="Aim at loose rock and press E. With two stones, open Craft (C) and try Stone tool. A failed discovery leaves your material intact.",
 berries="Press E at ripe fruit. Select your berries in Inventory (I), close it and click in the world to eat when hungry.",
 store="Stand beside the stockpile. Aim at it and press Shift + E to give one wood. E alone shares spare wood, stone and berries up to capacity.",
 workshop="Look for the workbench under the roof. Stand close and try 1 wood, 2 stone and 1 fiber in Craft. A bench is included in each furnished home."
}
local names={guild="Village workshop",horse="Horse",goat="Hill goat",hound="Hound",home="My first build",wood="Timber",stone="Loose stone",berries="Ripe berries",store="Stockpile",workshop="Covered bench"}
local keys={"wood","stone","berries","horse","goat","hound","store","home","workshop","guild"}
local snap,active,selected,pin,last,seen,marker,render=nil,"places","wood",nil,-5,-10,nil,nil
local function ask()
 if workspace:GetAttribute("HeelKawnActionsReady") and os.clock()-last>.83 then last=os.clock();actions:FireServer("villageBook") end
end
local function locate(key)
 if not snap or not key then return end
 if snap.places[key] then return snap.places[key] end
 for _,actor in ipairs(snap.people) do
  if actor.id==key then return {position=actor.pos,label=actor.name},actor end
 end
end
local function choosePin(key)
 pin=key;if key then ask() end
 if snap then marker=locate(key) end
end
local track=button(page,16,177,197,37,"Show direction",function()
 if locate(selected) then choosePin(selected);book.Visible=false end
end)
local clear=button(page,222,177,193,37,"Clear marker",function()
 choosePin(nil);core:SetAttribute("GuideTarget","");render()
end)
local placeTab=button(book,18,150,114,34,"Places",function() active="places";selected="wood";list.CanvasPosition=Vector2.zero;render() end)
local peopleTab=button(book,139,150,114,34,"Residents",function() active="people";selected=nil;list.CanvasPosition=Vector2.zero;render() end)
local function distance(pos)
 local base=me.Character and me.Character:FindFirstChild("HumanoidRootPart")
 return base and math.floor((pos-base.Position).Magnitude+.5) or 0
end
render=function()
 if not snap or not book.Visible then return end
 local people=active=="people"
 placeTab.BackgroundColor3=people and card or green
 peopleTab.BackgroundColor3=people and green or card
 stamp.Text=string.format("%d residents    /    %d pieces built",snap.living,snap.components)
 work.Text=snap.places.guild and (snap.district.." workshop    ·    "..snap.uses.." uses    ·    "..snap.spares.." kits ready") or snap.workshop
 stock.Text=snap.stock and string.format("Stores    ·    %d wood    /    %d stone    /    %d food",snap.stock.wood,snap.stock.stone,snap.stock.food) or "Walk closer to the stockpile to check supplies."
 facts.Text=string.format("%d building pieces    /    %d bench tools made    /    %d prepared meals eaten",snap.components,snap.outputs,snap.meals)
 note.Text=people and (snap.observer and "Observer view   /   Personal records" or "In sight of the village   /   F for more detail") or "Available resources within 480 studs of your body"
 local n=people and #snap.people or #keys
 if not selected or (people and not select(2,locate(selected))) then selected=people and snap.people[1] and snap.people[1].id or nil end
 for i=1,math.max(#rowButtons,n) do
  local b=rowButtons[i]
  if not b then
   b=button(list,0,(i-1)*46,230,41,"",function() local e=rowButtons[i];selected=e:GetAttribute("Key");details.CanvasPosition=Vector2.zero;render() end)
   rowButtons[i]=b
  end
  b.Visible=i<=n
  if i<=n then
   local k=people and snap.people[i].id or keys[i]
   local place=locate(k)
   b:SetAttribute("Key",k)
   b.Text=(people and snap.people[i].name or names[k])..(place and ("   ·   "..distance(place.position).." st") or "")
   b.BackgroundColor3=selected==k and green or card;b.TextColor3=place and ink or pale
  end
 end
 list.CanvasSize=UDim2.fromOffset(0,n*46)
 local point,actor=locate(selected)
 track.Active=point~=nil;track.BackgroundColor3=point and green or pine
 track.Text=point and "Show direction" or "No current location"
 clear.Visible=pin~=nil
 if actor then
  heading.Text=actor.name.."   /   "..actor.job
  local lines={"Now   ·   "..actor.task..(actor.route and ("   /   "..actor.route) or "")}
  if actor.mount then lines[#lines+1]="Riding "..actor.mount end
  if snap.observer then
   lines[#lines+1]=actor.choice and ("Choice   ·   "..actor.choice) or "No independent choice recorded yet."
   if actor.last then lines[#lines+1]="Last outcome   ·   "..actor.last end
   if actor.bench then lines[#lines+1]="Bench   ·   "..actor.bench end
   lines[#lines+1]=actor.adjustment and ("Last weather adjustment   ·   "..actor.adjustment) or "No weather-based adjustment recorded yet."
  else lines[#lines+1]="Press F to let your resident act independently. Open this book in observer mode to see individual outcomes." end
  story.Text=table.concat(lines,"\n")
 elseif people then
  heading.Text="Nobody nearby";story.Text="Walk closer to the settlement, or press F to watch the whole community."
 else
  heading.Text=names[selected] or "Choose a destination"
  local j=snap.chapter or {}
  descriptions.home=(j.placed and ("You have ordered "..(j.pieces or 1).." plans. ") or "Press B in a village. Two wood buys a garden. A furnished cottage costs 16 wood. ")..
   (not j.lantern and "Share a log, make a stone tool and commission a village plan to light the third lantern at the village store." or
   not j.bench and "The third lantern bears your mark. Press B to order a covered workbench with four wood." or
   "Your workbench opens new recipes. Bring wood, stone and fiber to it and try making a hafted tool.")
  descriptions.guild=snap.order and ("The council asked "..snap.district.." to "..snap.order..".") or "This marker leads to the village workbench. Repair kits made here help restore damaged structures."
  if selected=="horse" or selected=="goat" or selected=="hound" then
   if point then heading.Text=point.label.."    ·    "..names[selected] end
   if point and point.mine then
    local hint=selected=="horse" and "Stand beside your horse and hold L to ride or dismount. From a distance, call it through Councils → Pastures." or selected=="goat" and ((point.wait or 0)>0 and ("The next coat will be ready in "..point.wait.." seconds.") or "Hold L to brush two fiber from its coat.") or "Hold L to send your hound to a nearby ripe berry bush."
    descriptions[selected]=hint.." Hold P to "..(point.waiting and "ask it to follow." or "ask it to wait.")
   else
    descriptions[selected]="Walk up slowly and hold L for each of three offerings. Wait four seconds between them. Bring "..(selected=="hound" and "three food." or "three red berries.")..(point and (" You have given "..point.trust.." so far.") or "")
   end
  end
  if point and point.feedWindow and point.feedWindow>0 then
   descriptions[selected]=descriptions[selected].." Keep feeding the same animal within "..point.feedWindow.." seconds."
  end
  if selected=="home" and not point then heading.Text="A place of your own" end
  story.Text=(descriptions[selected] or "")..(point and "" or "\n\nNo current marker. Check back as the village changes.")
 end
end
local compass=item(gui,"Frame",0,0,186,32,pine)
compass.Name="Bearing";compass.AnchorPoint=Vector2.new(.5,.5);compass.Visible=false;compass.BackgroundTransparency=.11
local arrow=text(compass,3,2,28,28,"▲",16,gold);arrow.TextXAlignment=Enum.TextXAlignment.Center
local border=Instance.new("UIStroke");border.Color=gold;border.Transparency=.48;border.Parent=compass
local way=text(compass,33,1,148,30,"",12,ink);way.TextTruncate=Enum.TextTruncate.AtEnd;way.TextWrapped=false
local function toggle()
 book.Visible=not book.Visible
 if book.Visible then ask();render() end
end
nav.Event:Connect(function(command)
 if command=="FieldBook" then toggle()
 elseif command=="Close" then book.Visible=false end
end)
Input.InputBegan:Connect(function(input,processed)
 if not processed and not Input:GetFocusedTextBox() and input.KeyCode==Enum.KeyCode.N then toggle() end
end)
local function guide()
 local key=core:GetAttribute("GuideTarget");choosePin(key and key~="" and key or nil)
end
core:GetAttributeChangedSignal("GuideTarget"):Connect(guide);guide()
data.OnClientEvent:Connect(function(d)
 if type(d)~="table" then return end
 if d.type=="villageBook" then
  snap=d;seen=os.clock();marker=locate(pin);render()
 elseif d.type=="modeChange" then snap=nil;marker=nil;pin=nil;book.Visible=false end
end)
task.spawn(function()
 while gui.Parent do
  if book.Visible or pin then ask() end
  if os.clock()-seen>6 then
   marker=nil
   if book.Visible then stamp.Text="Updating…";track.Active=false end
  end
  task.wait(1.6)
 end
end)
local elapsed=0
RS.RenderStepped:Connect(function(dt)
 elapsed=elapsed+dt;if elapsed<.045 then return end;elapsed=0
 local cam=workspace.CurrentCamera
 if not marker or not cam or core:GetAttribute("InterfaceModal") or core:GetAttribute("InterfaceShowHUD")==false then compass.Visible=false;return end
 local v,visible=cam:WorldToScreenPoint(marker.position+Vector3.new(0,3,0))
 local sizes=gui.AbsoluteSize;local w,h=sizes.X,sizes.Y
 if w<235 or h<270 then compass.Visible=false;return end
 local shell=pg:FindFirstChild("HeelKawnInterface")
 local upper=(shell and shell:GetAttribute("HeaderHeight") or 62)+22
 local lower=h-(shell and shell:GetAttribute("BottomReserve") or 118)-90
 if lower<=upper then compass.Visible=false;return end
 local x,y=v.X,v.Y
 if v.Z<=0 then x=w-x;y=h-y end
 local sx=math.clamp(x,100,w-100)
 local sy=math.clamp(y-35,upper,lower)
 if core:GetAttribute("GuideTarget")~="" and core:GetAttribute("GuideTarget") and sx<504 and sy<upper+145 then
  if w>=612 then sx=math.max(sx,506) else sy=math.min(lower,upper+150) end
 end
 compass.Position=UDim2.fromOffset(sx,sy)
 arrow.Rotation=math.deg(math.atan2(y-sy,x-sx))+90
 local range=tonumber(distance(marker.position)) or 999
 if range<=8 then
  compass.BackgroundColor3=green
  way.Text=marker.label.."  ·  "..(pin=="store" and "Shift + E" or pin=="home" and "Here" or "E")
 else
  compass.BackgroundColor3=pine
  way.Text=marker.label.."  ·  "..distance(marker.position).." st"
 end
 compass.Visible=true
end)
