-- A guided first session, based on actual player movement and server responses.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local RS=game:GetService("RunService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local P=require(script.Parent:WaitForChild("InterfacePolicy"))
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local core=pg:WaitForChild("HeelKawnPlayerUI",60);if not core then return end
local nav=pg:WaitForChild("HeelKawnUINavigation",60);if not nav then return end
local remote=ReplicatedStorage:WaitForChild("HeelKawnPlayerAction")
local dataEvent=ReplicatedStorage:WaitForChild("HeelKawnCivData")
local bg=Color3.fromRGB(17,36,37);local card=Color3.fromRGB(39,62,57);local gold=Color3.fromRGB(239,193,116);local ink=Color3.fromRGB(241,235,221);local muted=Color3.fromRGB(178,201,189)
local gui=Instance.new("ScreenGui");gui.Name="HeelKawnOnboarding";gui.ResetOnSpawn=false;gui.IgnoreGuiInset=false;gui.DisplayOrder=26;gui.Parent=pg
local function rounded(o)
 local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,8);c.Parent=o
end
local function frame(name)
 local f=Instance.new("Frame");f.Name=name;f.BackgroundColor3=bg;f.BorderSizePixel=0;f.Visible=false;f.Parent=gui;rounded(f);return f
end
local function text(parent,t,x,y,w,h,size,color)
 local l=Instance.new("TextLabel");l.Text=t;l.Position=UDim2.fromOffset(x,y);l.Size=UDim2.fromOffset(w,h);l.TextSize=size;l.TextColor3=color or ink;l.Font=Enum.Font.GothamMedium;l.BackgroundTransparency=1;l.TextWrapped=true;l.TextXAlignment=Enum.TextXAlignment.Left;l.TextYAlignment=Enum.TextYAlignment.Center;l.Parent=parent;return l
end
local function button(parent,t,x,y,w,h,fn)
 local b=Instance.new("TextButton");b.Text=t;b.Position=UDim2.fromOffset(x,y);b.Size=UDim2.fromOffset(w,h);b.BackgroundColor3=card;b.TextColor3=ink;b.TextSize=14;b.TextWrapped=true;b.Font=Enum.Font.GothamMedium;b.Parent=parent;rounded(b);b.Activated:Connect(fn);return b
end
local guide=frame("GuideWindow");guide.Size=UDim2.fromOffset(620,456);guide.AnchorPoint=Vector2.new(.5,.5);guide.Position=UDim2.fromScale(.5,.5);guide.Active=true
local title=text(guide,"The Third Lantern",20,12,480,36,23,gold)
local subtitle=text(guide,"FIRST LIGHT     /     The Fork     ·     A settlement between the two trees",20,52,580,32,15,muted)
local scroll=Instance.new("ScrollingFrame");scroll.Position=UDim2.fromOffset(20,132);scroll.Size=UDim2.fromOffset(580,226);scroll.BackgroundTransparency=1;scroll.ScrollBarThickness=5;scroll.BorderSizePixel=0;scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y;scroll.CanvasSize=UDim2.new();scroll.Parent=guide
local stack=Instance.new("UIListLayout");stack.Padding=UDim.new(0,6);stack.Parent=scroll
local intro=text(scroll,"",0,0,562,0,15,ink);intro.AutomaticSize=Enum.AutomaticSize.Y
local guidePages={
 {name="The valley",body=[=[Two lanterns burn above the village store. The highest hook is empty. The first builder to help supply the village can hang a third light there.

Choose Next action for a single suggestion as you play. The tutorial walks you through gathering, crafting and building. The Field book will mark your work so you can find it after a long walk.

F7 opens Three Fires. F8 lets you choose your people, visit the cave market or sell a skiff. H reopens this guide. Save in Origins.]=]},
 {name="Controls",body=[=[WASD  Walk                 Shift  Sprint
E  Context interaction     1–8  Select hotbar
I  Inventory               C  Craft
B  Build pieces             K  Nearby trade
M  Journal                 F  Play / observe
N  Field book              Shift + E  Store one wood
V  Free observer           E  Interact
X  Close / cancel          H  This guide
O  Interface settings

Controller: View/Select focuses the top command deck. B closes the current screen. D-pad left/right or LB/RB cycles the hotbar.

On touch, tap a hotbar or Inventory item to select it. Drag to a hotbar slot or open chest to transfer; scrolling cancels the gesture. In an open chest, select an item and tap Deposit selected instead of dragging. With a mouse, click to select or drag to assign. Select food, close Inventory and click in the world to eat. Press B to choose a building piece. Rotate with Z, click to place and press X to stop. Look under Furnish for beds, benches and gardens.]=]},
 {name="Living world",body=[=[Your resident has needs, relationships, possessions and responsibilities. The simulation continues through real supplies, travel and world conditions.

At a workbench you can craft advanced tools, repair worn tools and work rawhide. Trade can offer immediate exchanges or production commissions. A commission is a request with a real producer and delivery process, not an instant reward.

The plan book assigns street plots and installs furniture. Observer mode lets your resident act autonomously; World and Chronicle expose current and historical records.]=]},
 {name="Systems",body=[=[Inventory holds real possessions and assigns them to the eight-slot hotbar. Craft turns available materials into tools and supplies. The village assigns your order to a surveyed street plot.

Trade shows nearby exchanges and production commissions. Journal groups identity, relationships, settlement, conflict, ritual and callings. World explains the current living simulation while observing. Chronicle records what actually happened.

Guide contains first steps and reference pages. Interface changes screen scale, placement, toolbar density, sound, motion and notices. The top command deck keeps these systems together; opening one replaces the previous screen.]=]},
 {name="Studio lab",body=[=[Studio-only experiments are deliberately separated from ordinary play. Open Journal → Explore → Companions.

Companions: select a character, duplicate it, then compare Follow, Hold, Wander, Return and Dismiss.
Combat: change stance, mark a training target, coordinate attacks and cease combat.
Magic: test guardians, wisps and element combinations.
Materials: spawn samples and apply discovered elements.

These are development controls for verifying future systems. They are not ordinary progression or proof that every laboratory feature is finished.]=]},
}
local currentGuidePage=1
local guideTabButtons={}
local completionPrefix=""
local function renderGuidePage()
 local page=guidePages[currentGuidePage];intro.Text=completionPrefix..page.body;scroll.CanvasPosition=Vector2.zero
 for i,b in ipairs(guideTabButtons) do local selected=i==currentGuidePage;b.BackgroundColor3=selected and Color3.fromRGB(75,104,83) or card;b.TextColor3=selected and gold or ink end
end
for i,page in ipairs(guidePages) do
 local n=i;local b=button(guide,page.name,20+(i-1)*116,92,111,30,function() currentGuidePage=n;completionPrefix="";renderGuidePage() end);guideTabButtons[i]=b
end
renderGuidePage()
title.Font=Enum.Font.Garamond;title.TextSize=33
local function goldline(parent,x,y,w,h,angle)
 local f=Instance.new("Frame");f.BorderSizePixel=0;f.BackgroundColor3=gold;f.Size=UDim2.fromOffset(w,h);f.Position=UDim2.fromOffset(x,y);f.Rotation=angle or 0;f.Parent=parent
 return f
end
local function rim(panel)
 local st=Instance.new("UIStroke");st.Color=Color3.fromRGB(136,153,118);st.Transparency=.4;st.Parent=panel
 local grad=Instance.new("UIGradient");grad.Rotation=44;grad.Color=ColorSequence.new(Color3.fromRGB(255,255,255),Color3.fromRGB(176,210,203));grad.Parent=panel
end
rim(guide)
goldline(guide,274,31,201,1);goldline(guide,475,28,7,7,45)
local tracker=frame("FirstSteps");tracker.Size=UDim2.fromOffset(400,116);tracker.Position=UDim2.fromOffset(12,94)
rim(tracker)
local progress=text(tracker,"",12,3,376,15,10,gold)
local stepTitle=text(tracker,"",12,18,376,20,15,ink)
local hint=text(tracker,"",12,38,376,34,12,muted)
local progressTrack=Instance.new("Frame");progressTrack.Position=UDim2.fromOffset(12,76);progressTrack.Size=UDim2.fromOffset(376,6);progressTrack.BackgroundColor3=card;progressTrack.BorderSizePixel=0;progressTrack.Parent=tracker;rounded(progressTrack)
local progressFill=Instance.new("Frame");progressFill.Size=UDim2.fromScale(0,1);progressFill.BackgroundColor3=gold;progressFill.BorderSizePixel=0;progressFill.Parent=progressTrack;rounded(progressFill)
local active,paused,finished,seen,received=false,false,false,false,false
local index,done,skipped=1,0,0
local direct=true
local moved,lastRoot,lastPos=0,nil,nil
local beginButton
local latest={}
local adaptive=false
local conditions={}
local function suggestion()
 local inv=conditions.inventory or {}
 local n=conditions.needs or {}
 local full=(n.hunger or 1)
 local danger=conditions.guideWeather=="storm" or conditions.guideWeather=="rain" or (n.warmth or 1)<.45
 local edible=(inv.food or 0)+(inv.berries or 0)+(inv.sunlightBerries or 0)+(inv.lunarBerries or 0)
 local function gatherFood()
  if (conditions.inventoryUsed or 0)>=(conditions.inventoryCapacity or 99) and (inv.berries or 0)==0 then
   return "Make room for food","Take spare wood to the stockpile. Aim at it and use Shift + E to store one wood, or use a chest.","store"
  end
  return "Find ripe berries","Follow the berry marker. Select hands with 1, aim at ripe fruit and press E.","berries"
 end
 if full<.45 then
  if edible==0 then return gatherFood() end
  return "Eat from your pack","Open Inventory (I), select food or berries, close Inventory and click in the world to eat."
 end
 if danger and not conditions.guideCovered then
  return "Get under a roof","Find a covered bench or a nearby building. Stand beneath the roof until this warning clears.","workshop"
 end
 if edible==0 then return gatherFood() end
 if (n.energy or 1)<.3 then return "Find a place to rest","Look for a bed in a nearby home. Move close and use its interaction prompt." end
 if not latest.placed then
  if (inv.wood or 0)<5 and (inv.kit_wide_foundation or 0)<1 then
   return "Gather timber for your first home","A foundation costs 5 wood. You have "..(inv.wood or 0)..". Aim at a tree with empty hands and press E.","wood"
  end
  return "Start your shelter","Open Build (B), choose Shelter and select a foundation. Aim at clear level ground and click when green."
 end
 if not conditions.guideCovered and not latest.bed then
  return "Make a covered room","Use B > Shelter. Support the roof with walls and leave a door opening. Step under the roof to check it."
 end
 if not latest.bed then return "Furnish your shelter","Open B > Furnish and select Bed. Check the material cost and leave the doorway clear." end
 if not latest.tool then
  if (inv.stone or 0)<2 then return "Gather two stones","Select hands, aim at loose stone and press E. Two stones let you try a tool.","stone" end
  return "Make your first tool","Open Craft (C) and choose Stone tool."
 end
 return "Explore the market","Open Inventory (I) and select Taur / Log. Compare prices before visiting the Root Sanctuary."
end
local function aim()
 if adaptive then
  local _,_,marker=suggestion()
  core:SetAttribute("GuideTarget",direct and not guide.Visible and marker or "")
  return
 end
 local step=P.STEPS[index]
 local target=active and not paused and direct and step and step.target or ""
 if active and not paused and direct and step and step.id=="shared" and (latest.carriedWood or 0)<1 then target="wood" end
 if active and not paused and direct and step and (step.id=="build" or step.id=="placed") and (latest.carriedWood or 0)<2 and not latest.kit and not latest.placed then target="wood" end
 if active and not paused and direct and step and step.id=="tool" and (latest.carriedStone or 0)<2 and not latest.tool then target="stone" end
 core:SetAttribute("GuideTarget",target)
end
local function finish()
 active=false;paused=false;finished=true;seen=true;remote:FireServer("tutorialDone")
 title.Text="Your first journey";subtitle.Text=string.format("%d of %d introductions completed · %d postponed",done,#P.STEPS,skipped)
 currentGuidePage=1;completionPrefix="You can continue living in HeelKawn at your own pace. The Guide always remains available with H.\n\n";renderGuidePage()
 beginButton.Text="Restart tutorial";tracker.Visible=false;guide.Visible=false
end
local function update()
 aim()
 tracker.Visible=direct and core:GetAttribute("InterfaceShowTracker")~=false and (adaptive or active and not paused or finished) and not guide.Visible and (core:GetAttribute("ActivePanel") or "")==""
 progressTrack.Visible=not adaptive
 if adaptive then
  progress.Text="NEXT ACTION    /    H FOR GUIDE"
  stepTitle.Text,hint.Text=suggestion()
 end
 if active and P.STEPS[index] then
  local s=P.STEPS[index];progress.Text=string.format("THE THIRD LANTERN     ·     %02d / %02d",index,#P.STEPS);stepTitle.Text=s.title;hint.Text=s.hint;progressFill.Size=UDim2.fromScale((index-1)/#P.STEPS,1)
  if s.id=="shared" and (latest.carriedWood or 0)<1 then hint.Text="Gather wood with E first. Then return to the stockpile and press Shift + E." end
  if s.id=="placed" and not latest.placed and not latest.kit then
   hint.Text="Gather two wood. Choose B > Furnish > Garden bed and aim at level ground."
  end
  if s.id=="tool" and (latest.carriedStone or 0)<2 then hint.Text="Gather two stones first. If your pack is full, transfer spare resources to the stockpile." end
 end
 if finished then progress.Text=skipped==0 and "FIRST JOURNEY COMPLETE" or "FIRST JOURNEY ENDED";stepTitle.Text=latest.lantern and "The third lantern is yours" or "The valley is open"
 hint.Text=latest.bench and "Try a hafted tool at your workbench." or "Open B > Furnish and check the workbench cost." end
 if beginButton then beginButton.Text=active and "Resume tutorial" or finished and "Restart tutorial" or "Begin tutorial" end
end
local function advance(event,postpone)
 if not active or paused then return end
 local step=P.STEPS[index]
 if not step or (not postpone and not P.matches(step,event)) then return end
 if postpone then skipped+=1 else done+=1 end
 index+=1
 if index>#P.STEPS then finish() end; update()
end
button(guide,"Next action",20,378,176,48,function()
 active=false;paused=false;finished=false;adaptive=true;guide.Visible=false;update()
end)
beginButton=button(guide,"Begin tutorial",206,378,196,48,function()
 adaptive=false
 if not active then active=true;finished=false;index=1;done=0;skipped=0;moved=0;lastRoot=nil;title.Text="The Third Lantern";subtitle.Text="FIRST LIGHT     /     The Fork     ·     A settlement between the two trees";currentGuidePage=1;completionPrefix="";renderGuidePage() end
 paused=false;guide.Visible=false;update()
end)
beginButton.BackgroundColor3=Color3.fromRGB(63,113,89)
button(guide,"Explore freely",412,378,188,48,function()
 adaptive=false
 active=false;paused=false;finished=false;seen=true;remote:FireServer("tutorialDone");guide.Visible=false;update()
end)
button(guide,"Close",506,12,94,32,function() paused=false;guide.Visible=false;update() end)
button(tracker,"Later / dismiss",12,84,140,26,function() if adaptive then adaptive=false;seen=true;remote:FireServer("tutorialDone");update() elseif finished then finished=false;update() else advance(nil,true) end end)
button(tracker,"Pause / guide",158,84,124,26,function() if active then paused=true end;guide.Visible=true;update() end)
local function toggle()
 guide.Visible=not guide.Visible
 if guide.Visible and active then paused=true elseif not guide.Visible then paused=false end
 update()
end
nav.Event:Connect(function(c) if c=="Guide" then toggle() end end)
UIS.InputBegan:Connect(function(input,processed) if not processed and not UIS:GetFocusedTextBox() and input.KeyCode==Enum.KeyCode.H then toggle() end end)
guide:GetPropertyChangedSignal("Visible"):Connect(function() if not guide.Visible then paused=false end;update() end)
core:GetAttributeChangedSignal("InterfaceShowTracker"):Connect(update)
core:GetAttributeChangedSignal("ActivePanel"):Connect(function()
 local panel=core:GetAttribute("ActivePanel")
 if panel and panel~="" then advance(panel,false) end
 update()
end)
local function fitTracker()
 local shell=pg:FindFirstChild("HeelKawnInterface");local cam=workspace.CurrentCamera
 if not cam then return end
 local width=cam.ViewportSize.X
 local preferred=tonumber(core:GetAttribute("InterfaceHUDScale")) or 1
 local scale=tracker:FindFirstChild("InterfaceScale") or Instance.new("UIScale");scale.Name="InterfaceScale";scale.Scale=math.min(preferred,math.max(.2,(width-24)/400));scale.Parent=tracker
 tracker.Position=UDim2.fromOffset(12,shell and shell:GetAttribute("HeaderHeight") or P.layout(width,cam.ViewportSize.Y).top)
end
local t=0
RS.Heartbeat:Connect(function(dt)
 t+=dt;if t<.25 then return end;t=0;fitTracker()
 local character=player.Character;local root=character and character:FindFirstChild("HumanoidRootPart");local hum=character and character:FindFirstChildOfClass("Humanoid")
 if active and not paused and direct and not core:GetAttribute("InterfaceModal") and root and hum and hum.MoveDirection.Magnitude>.1 and root==lastRoot and lastPos then
  local d=(root.Position-lastPos).Magnitude;if d<12 then moved+=d end;if moved>=8 then advance("move",false) end
 end
 lastRoot=root;lastPos=root and root.Position or nil
end)
dataEvent.OnClientEvent:Connect(function(d)
 if type(d)~="table" then return end
 if d.type=="playerState" or (d.type=="actionResult" and d.firstJourney and d.inventory) then
  if d.type=="playerState" then conditions=d;direct=d.mode~="observer" end
  local horseTamed=latest.horseTamed;latest=table.clone(d.firstJourney or {});latest.horseTamed=d.horseTamed==true or (d.horseTamed==nil and horseTamed==true)
  latest.kit=d.inventory and (d.inventory.kit_wooden_step or 0)>0
  latest.carriedStone=d.inventory and d.inventory.stone or 0;latest.carriedWood=d.inventory and d.inventory.wood or 0
  while active and direct and not paused and P.milestone(P.STEPS[index],latest) do advance(P.STEPS[index].event,false) end
  update()
  if d.type=="playerState" and direct and not workspace:GetAttribute("HKTitle") and not received then received=true;seen=d.tutorialSeen==true and (tonumber(d.tutorialRevision) or 0)>=220
   if not seen and player:GetAttribute("HearthReturn") and next(d.firstJourney or {}) then
    active=true;index=1;done=0;update()
   elseif not seen then task.spawn(function()
    for _=1,60 do if core:GetAttribute("HUDReady") and pg:FindFirstChild("HeelKawnInterface") then break end;task.wait(.25) end
    if direct and not seen and not active and not finished then adaptive=true;update() end
   end) end
  end
 elseif d.type=="modeChange" then direct=d.mode~="observer";if not direct then guide.Visible=false end;update()
 else local event=P.actionEvidence(d);if event then advance(event,false) end end
end)
update();fitTracker()
