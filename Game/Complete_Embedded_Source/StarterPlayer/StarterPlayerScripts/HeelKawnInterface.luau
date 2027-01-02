-- One client UI shell. Existing gameplay panels retain their original callbacks
-- and server authority; this layer owns navigation, placement and exclusivity.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Lighting=game:GetService("Lighting")
local TweenService=game:GetService("TweenService")
local GuiService=game:GetService("GuiService")
local P=require(script.Parent:WaitForChild("InterfacePolicy"))
local player=Players.LocalPlayer
local pg=player:WaitForChild("PlayerGui")
local core=pg:WaitForChild("HeelKawnPlayerUI",60)
if not core then return end
local nav=pg:WaitForChild("HeelKawnUINavigation",60)
if not nav then return end
local remote=ReplicatedStorage:WaitForChild("HeelKawnPlayerAction")
local dataEvent=ReplicatedStorage:WaitForChild("HeelKawnCivData")
local dark=Color3.fromRGB(17,36,37)
local card=Color3.fromRGB(39,62,57)
local gold=Color3.fromRGB(239,193,116)
local ink=Color3.fromRGB(241,235,221)
local muted=Color3.fromRGB(178,201,189)
local green=Color3.fromRGB(75,104,83)
local preferences=P.preferences(nil)
local function round(o,r)
 local c=Instance.new("UICorner");c.CornerRadius=UDim.new(0,r or 8);c.Parent=o
end
local function border(o)
 local s=Instance.new("UIStroke");s.Color=Color3.fromRGB(90,100,87);s.Transparency=.45;s.Thickness=1;s.Parent=o
end
local gui=Instance.new("ScreenGui");gui.Name="HeelKawnInterface";gui.ResetOnSpawn=false;gui.IgnoreGuiInset=false;gui.DisplayOrder=24;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=pg
local root=Instance.new("Frame");root.Name="SafeArea";root.Size=UDim2.fromScale(1,1);root.BackgroundTransparency=1;root.Active=false;root.Parent=gui
local photoGui=Instance.new("ScreenGui");photoGui.Name="HeelKawnScreenshotMode";photoGui.ResetOnSpawn=false;photoGui.IgnoreGuiInset=false;photoGui.DisplayOrder=1000;photoGui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;photoGui.Parent=pg
local photoButton=Instance.new("TextButton");photoButton.Name="ScreenshotModeToggle";photoButton.AnchorPoint=Vector2.new(1,0);photoButton.Position=UDim2.new(1,-14,0,14);photoButton.Size=UDim2.fromOffset(170,34);photoButton.BackgroundColor3=dark;photoButton.BackgroundTransparency=.12;photoButton.BorderSizePixel=0;photoButton.TextColor3=ink;photoButton.Font=Enum.Font.GothamMedium;photoButton.TextSize=13;photoButton.Text="Screenshot Mode";photoButton.AutoButtonColor=true;photoButton.Parent=photoGui;round(photoButton,6);border(photoButton)
local photoMode=false
local photoSnapshot={}
local function setScreenshotMode(on)
 if photoMode==on then return end
 if on then
  photoSnapshot={}
  for _,child in ipairs(pg:GetChildren()) do
   if child:IsA("ScreenGui") and child~=photoGui then photoSnapshot[child]=child.Enabled;child.Enabled=false end
  end
  core:SetAttribute("HUDHidden",true);photoMode=true;photoButton.Text="Exit Screenshot Mode"
 else
  for child,enabled in pairs(photoSnapshot) do if child and child.Parent then child.Enabled=enabled end end
  photoSnapshot={};core:SetAttribute("HUDHidden",false);photoMode=false;photoButton.Text="Screenshot Mode"
 end
end
photoButton.Activated:Connect(function() setScreenshotMode(not photoMode) end)
player.CharacterAdded:Connect(function() if photoMode then task.defer(function() setScreenshotMode(false) end) end end)
local function frame(parent,name)
 local o=Instance.new("Frame");o.Name=name;o.BackgroundColor3=dark;o.BorderSizePixel=0;o.Parent=parent;round(o);border(o);return o
end
local function label(parent,text,size)
 local o=Instance.new("TextLabel");o.Text=text;o.TextColor3=ink;o.Font=Enum.Font.GothamMedium;o.TextSize=size or 14;o.BackgroundTransparency=1;o.TextXAlignment=Enum.TextXAlignment.Left;o.TextTruncate=Enum.TextTruncate.AtEnd;o.Parent=parent;return o
end
local function button(parent,text,callback)
 local b=Instance.new("TextButton");b.Text=text;b.TextColor3=ink;b.Font=Enum.Font.GothamMedium;b.TextSize=14;b.TextWrapped=true;b.BackgroundColor3=card;b.BorderSizePixel=0;b.AutoButtonColor=false;b:SetAttribute("BaseColor",card);b.Parent=parent;round(b,6)
 local stroke=Instance.new("UIStroke");stroke.Color=Color3.fromRGB(113,124,108);stroke.Transparency=.72;stroke.Thickness=1;stroke.Parent=b
 local function base() return b:GetAttribute("BaseColor") or card end
 local function color(value,time)
  if preferences.reducedMotion then b.BackgroundColor3=value else TweenService:Create(b,TweenInfo.new(time),{BackgroundColor3=value}):Play() end
 end
 b.MouseEnter:Connect(function() color(base():Lerp(Color3.new(1,1,1),.09),.10) end)
 b.MouseLeave:Connect(function() color(base(),.12) end)
 b.SelectionGained:Connect(function() b.BackgroundColor3=base():Lerp(gold,.14);stroke.Transparency=.2 end)
 b.SelectionLost:Connect(function() b.BackgroundColor3=base();stroke.Transparency=.72 end)
 b.Activated:Connect(callback);return b
end
local header=frame(root,"Navigation")
header.AnchorPoint=Vector2.new(.5,0);header.Position=UDim2.new(.5,0,0,6);header.BackgroundTransparency=.12;header.Active=false
local identity=label(header,"HEELKAWN  ·  Connecting…",16);identity.TextColor3=gold
local sky="";local clock=label(header,"",13);clock.TextColor3=muted;clock.TextXAlignment=Enum.TextXAlignment.Right
local mode=button(header,"Play / Observe [F]",function() nav:Fire("Close");remote:FireServer("toggleMode") end)
local close=button(header,"Close [X]",function() nav:Fire("Close") end)
local field=button(header,"Field book [N]",function() nav:Fire("FieldBook") end)
local origins=button(header,"Origins",function() nav:Fire("Origins") end)
local resize
local expanded=false
local menu=button(header,"Menu",function() expanded=not expanded;if resize then resize() end end)
local settingsButton=button(header,"Settings",function() nav:Fire("Settings") end)
local headerScale=Instance.new("UIScale");headerScale.Parent=header
local mainItems={{"DeepRoad","Peoples [F8]"},{"RiverHall","Three Fires [F7]"},{"FieldBook","Field book [N]"},{"Inventory","Inventory [I]"},{"Craft","Craft [C]"},{"Build","Build pieces [B]"},{"Trade","Trade [K]"},{"Journal","Journal [M]"},{"World","World"},{"Chronicle","Chronicle"},{"Inspector","Inspector"},{"Guide","Guide [H]"},{"FreeObserver","Free camera [V]"}}
if RunService:IsStudio() then
 if workspace:GetAttribute("HeelKawnGenesisModel")==true then table.insert(mainItems,{"CreatorBoard","Creator's Board"}) end
 table.insert(mainItems,{"Creator","Diagnostics"})
 table.insert(mainItems,{"Companions","Companions"})
end
local observeItems={
 {"FreeObserver","Fly & inspect [V]\nClick a person or place"},
 {"World","World overview\nVillages and wildlife"},
 {"Chronicle","Event history\nRead or revisit a scene"},
 {"Councils","Councils\nRead votes and reports"},
 {"Plans","Village plans\nBrowse projects"},
 {"Audit","Minds\nWatch residents decide"},
 {"Journal","Journal [M]\nNotes and guides"},
 {"Guide","Controls [H]\nLearn the keys"}
}
local UIS=game:GetService("UserInputService")
local tipCard=Instance.new("Frame");tipCard.BackgroundColor3=Color3.fromRGB(14,24,28);tipCard.BorderSizePixel=0;tipCard.Size=UDim2.fromOffset(250,54);tipCard.AutomaticSize=Enum.AutomaticSize.Y;tipCard.Visible=false;tipCard.Active=false;tipCard.ZIndex=95;tipCard.Parent=gui
local tipCorner=Instance.new("UICorner");tipCorner.CornerRadius=UDim.new(0,7);tipCorner.Parent=tipCard
local tipStroke=Instance.new("UIStroke");tipStroke.Thickness=1;tipStroke.Color=gold;tipStroke.Transparency=0.4;tipStroke.Parent=tipCard
local tipPad=Instance.new("UIPadding");tipPad.PaddingLeft=UDim.new(0,8);tipPad.PaddingRight=UDim.new(0,8);tipPad.PaddingTop=UDim.new(0,6);tipPad.PaddingBottom=UDim.new(0,6);tipPad.Parent=tipCard
local tipLayout=Instance.new("UIListLayout");tipLayout.Padding=UDim.new(0,2);tipLayout.SortOrder=Enum.SortOrder.LayoutOrder;tipLayout.Parent=tipCard
local tipHead=Instance.new("TextLabel");tipHead.BackgroundTransparency=1;tipHead.Size=UDim2.new(1,0,0,16);tipHead.AutomaticSize=Enum.AutomaticSize.Y;tipHead.Font=Enum.Font.GothamBold;tipHead.TextSize=12;tipHead.TextColor3=gold;tipHead.TextXAlignment=Enum.TextXAlignment.Left;tipHead.TextWrapped=true;tipHead.ZIndex=96;tipHead.LayoutOrder=1;tipHead.Parent=tipCard
local tipDesc=Instance.new("TextLabel");tipDesc.BackgroundTransparency=1;tipDesc.Size=UDim2.new(1,0,0,14);tipDesc.AutomaticSize=Enum.AutomaticSize.Y;tipDesc.Font=Enum.Font.Gotham;tipDesc.TextSize=11;tipDesc.TextColor3=ink;tipDesc.TextXAlignment=Enum.TextXAlignment.Left;tipDesc.TextWrapped=true;tipDesc.ZIndex=96;tipDesc.LayoutOrder=2;tipDesc.Parent=tipCard
local tipOwner=nil
local function placeMenuTip()
 if not tipOwner or not tipCard.Visible then return end
 local m=UIS:GetMouseLocation()
 local v=gui.AbsoluteSize
 local w=math.max(200,tipCard.AbsoluteSize.X)
 local h=math.max(40,tipCard.AbsoluteSize.Y)
 tipCard.Position=UDim2.fromOffset(math.clamp(m.X+12,6,math.max(6,v.X-w-6)),math.clamp(m.Y+16,6,math.max(6,v.Y-h-6)))
end
local function addMenuTip(el,title,body)
 el.MouseEnter:Connect(function() tipOwner=el;tipHead.Text=title;tipDesc.Text=body;tipCard.Visible=true;placeMenuTip() end)
 el.MouseMoved:Connect(function() if tipOwner==el then placeMenuTip() end end)
 el.MouseLeave:Connect(function() if tipOwner==el then tipOwner=nil;tipCard.Visible=false end end)
end
local menuTips={
 FreeObserver={"Free Camera [V]","Fly freely around the world and click any resident or building to inspect them."},
 World={"World Overview","Browse World Tree landmarks, settlements, groups, people, history, and wildlife."},
 Chronicle={"Chronicle","Read the full chronological event log, meetings, speeches, and resident decisions."},
 Councils={"Councils","View active councils, herd counts, and community deliberations."},
 Plans={"Village Plans [B]","Browse or order homes, workshops, and covered lodge fixtures."},
 Audit={"Resident minds","Select a resident to follow their choices, work sites and results. Health shows saves."},
 Journal={"Journal [M]","Open your personal records, settlement standing, market, and callings."},
 Guide={"Controls [H]","View keyboard, mouse, and camera shortcuts."},
 FieldBook={"Field Book [N]","Open your personal field notes, discoveries, and crafting knowledge."},
 Inventory={"Inventory [I]","View carried materials, tools, seeds, and private Taur wallet."},
 Craft={"Craft [C]","Craft tools and items from your carried materials."},
 Build={"Build pieces [B]","Choose a part, rotate with Z and click to place. Village plans opens larger projects."},
 Trade={"Trade [K]","View nearby trade offers and sanctuary stall prices."},
 DeepRoad={"Peoples [F8]","Inspect known peoples, cultures, and distant settlements."},
 RiverHall={"Three Fires [F7]","Open the Three Fires council and regional assembly panel."},
 Inspector={"Inspector","Inspect the currently selected resident, animal, or building."},
 CreatorBoard={"Creator's Board","Inspect Genesis AI model status and creator diagnostics."},
 Creator={"Diagnostics","Open developer diagnostics and settlement reports."},
 Companions={"Companions","View companions and attached animals."}
}
local buttons={}
for _,v in ipairs(mainItems) do
 local key=v[1];buttons[key]=button(header,v[2],function() expanded=false;if resize then resize() end;nav:Fire(key) end)
 local mt=menuTips[key]; if mt then addMenuTip(buttons[key],mt[1],mt[2]) end
end
for _,v in ipairs(observeItems) do
 local key=v[1]
 if not buttons[key] then
  buttons[key]=button(header,v[2],function()
   expanded=false;resize();pg:SetAttribute("Observe"..key,os.clock())
  end)
  local mt=menuTips[key]; if mt then addMenuTip(buttons[key],mt[1],mt[2]) end
 end
end
addMenuTip(mode,"Play / Observe [F]","Switch between inhabiting your character and flying freely as an Observer.")
addMenuTip(field,"Field Book [N]","Open your personal field notes, discoveries, and crafting knowledge.")
addMenuTip(origins,"Origins","View your character's origin, ancestry, and starting conditions.")
addMenuTip(menu,"Menu / Observer Tools","Expand or collapse the full menu of world tools and panels.")
addMenuTip(settingsButton,"Settings","Adjust UI scale, camera, and display preferences.")
player:GetAttributeChangedSignal("HeelKawnObserverMode"):Connect(function()
 expanded=false;if resize then resize() end
end)
buttons.Settings=settingsButton
local journal=frame(root,"Journal");journal.Visible=false;journal.AnchorPoint=Vector2.new(.5,.5);journal.Size=UDim2.fromOffset(752,470)
local jt=label(journal,"JOURNAL",19);jt.TextColor3=gold;jt.Position=UDim2.fromOffset(16,8);jt.Size=UDim2.fromOffset(600,30)
local jc=button(journal,"Close",function() journal.Visible=false end);jc.Position=UDim2.fromOffset(632,8);jc.Size=UDim2.fromOffset(104,32)
local pages={
 {name="Life",panels={"IdentityPanel","TrustPanel","ProgressionPanel","FrashokeretiPanel"}},
 {name="Settlement",panels={"CommunityPanel","CommunityActionPanel","ClanPanel","ClanDecisionPanel","FarmPanel","KnowledgePanel"}},
 {name="Social",panels={"TrustActionsPanel"}},
 {name="Market",panels={"TradePanel"}},
 {name="Conflict",panels={"ConflictPanel"}},
 {name="Ritual",panels={"RitualPanel"}},
 {name="Callings",panels={"QuestPanel"}},
 {name="Explore",panels={}},
}
local pageByName={};local currentPage="Life"
for i,p in ipairs(pages) do
 local b=button(journal,p.name,function() nav:Fire("Journal:"..p.name) end)
 b.Position=UDim2.fromOffset(12+((i-1)%4)*183,50+math.floor((i-1)/4)*36);b.Size=UDim2.fromOffset(177,32);p.button=b
 local scroll=Instance.new("ScrollingFrame");scroll.Name=p.name;scroll.Position=UDim2.fromOffset(12,126);scroll.Size=UDim2.fromOffset(728,332);scroll.BackgroundTransparency=1;scroll.BorderSizePixel=0;scroll.ScrollBarThickness=5;scroll.CanvasSize=UDim2.new();scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y;scroll.Visible=false;scroll.Parent=journal
 local layout=Instance.new("UIListLayout");layout.Padding=UDim.new(0,9);layout.SortOrder=Enum.SortOrder.LayoutOrder;layout.HorizontalAlignment=Enum.HorizontalAlignment.Center;layout.Parent=scroll
 p.scroll=scroll;p.rows={};pageByName[p.name]=p
end
local function note(p,t)
 local l=label(p.scroll,t,14);l.Size=UDim2.new(1,-20,0,52);l.TextWrapped=true;l.TextTruncate=Enum.TextTruncate.None;l.TextYAlignment=Enum.TextYAlignment.Center;l.LayoutOrder=-100;l.TextColor3=muted
end
note(pageByName.Life,"Your personal record, relationships and current responsibilities.")
note(pageByName.Settlement,"Records and responsibilities appear when the world provides them.")
note(pageByName.Social,"Available social actions depend on whom you know and the resident's current authority.")
note(pageByName.Market,"Settlement market actions appear after the market is built. For nearby material offers, use Trade [K].")
note(pageByName.Conflict,"Current conflict records and available settlement actions.")
note(pageByName.Ritual,"Ritual choices appear once the settlement has a shrine. Eligibility and cooldowns still apply.")
note(pageByName.Callings,"Active community callings appear when the world issues them.")
local explore=pageByName.Explore
note(explore,"Use observer mode to inspect the living world. Studio tools are separate from ordinary play.")
local function exploreButton(text,command)
 local b=button(explore.scroll,text,function() nav:Fire(command) end);b.Size=UDim2.new(1,-20,0,44)
end
exploreButton("World overview · Observer mode","World")
exploreButton("Historical chronicle","Chronicle")
exploreButton("Free camera [V] · Observer mode","FreeObserver")
exploreButton("Toggle resident decision bubbles","DecisionBubbles")
if RunService:IsStudio() then
 exploreButton("Companions, combat, magic and material lab · Studio only","Companions")
 exploreButton("Creator diagnostics [F10]","Creator")
end
local settings=frame(root,"InterfaceSettings");settings.Visible=false;settings.Size=UDim2.fromOffset(620,664)
local settingsTitle=label(settings,"INTERFACE & COMFORT",20);settingsTitle.TextColor3=gold;settingsTitle.Position=UDim2.fromOffset(18,10);settingsTitle.Size=UDim2.fromOffset(460,32)
local settingsClose=button(settings,"Close",function() settings.Visible=false end);settingsClose.Position=UDim2.fromOffset(506,10);settingsClose.Size=UDim2.fromOffset(96,32)
local settingsIntro=label(settings,"Tune the layout, sound and visual activity. Preferences are bounded to safe values and saved with this resident.",14);settingsIntro.TextColor3=muted;settingsIntro.TextWrapped=true;settingsIntro.TextTruncate=Enum.TextTruncate.None;settingsIntro.Position=UDim2.fromOffset(18,52);settingsIntro.Size=UDim2.fromOffset(584,48)
local settingsValues={}
local preferenceSaveSerial=0
local function settingsRow(name,y)
 local l=label(settings,name,15);l.Position=UDim2.fromOffset(18,y);l.Size=UDim2.fromOffset(190,38)
 local value=label(settings,"",15);value.TextColor3=gold;value.TextXAlignment=Enum.TextXAlignment.Center;value.Position=UDim2.fromOffset(312,y);value.Size=UDim2.fromOffset(112,38);settingsValues[name]=value
 return value
end
local function savePreferences()
 preferences=P.preferences(preferences)
 if resize then resize() end
 preferenceSaveSerial+=1;local serial=preferenceSaveSerial
 task.delay(.15,function() if serial==preferenceSaveSerial then remote:FireServer("interfaceSettings",preferences) end end)
end
local windowValue=settingsRow("Window size",108)
local windowMinus=button(settings,"−",function() preferences.windowScale-=.1;savePreferences() end);windowMinus.Position=UDim2.fromOffset(258,112);windowMinus.Size=UDim2.fromOffset(46,30)
local windowPlus=button(settings,"+",function() preferences.windowScale+=.1;savePreferences() end);windowPlus.Position=UDim2.fromOffset(432,112);windowPlus.Size=UDim2.fromOffset(46,30)
local hudValue=settingsRow("Survival HUD size",156)
local hudMinus=button(settings,"−",function() preferences.hudScale-=.1;savePreferences() end);hudMinus.Position=UDim2.fromOffset(258,160);hudMinus.Size=UDim2.fromOffset(46,30)
local hudPlus=button(settings,"+",function() preferences.hudScale+=.1;savePreferences() end);hudPlus.Position=UDim2.fromOffset(432,160);hudPlus.Size=UDim2.fromOffset(46,30)
local placementValue=settingsRow("Window position",204)
local placement=button(settings,"Change",function() preferences.panelPlacement=preferences.panelPlacement=="top" and "center" or "top";savePreferences() end);placement.Position=UDim2.fromOffset(432,208);placement.Size=UDim2.fromOffset(110,30)
local densityValue=settingsRow("Top toolbar",252)
local density=button(settings,"Change",function() preferences.toolbarDensity=preferences.toolbarDensity=="comfortable" and "compact" or "comfortable";savePreferences() end);density.Position=UDim2.fromOffset(432,256);density.Size=UDim2.fromOffset(110,30)
local soundValue=settingsRow("HeelKawn sound",300)
local soundMinus=button(settings,"−",function() preferences.soundLevel-=.25;savePreferences() end);soundMinus.Position=UDim2.fromOffset(258,304);soundMinus.Size=UDim2.fromOffset(46,30)
local soundPlus=button(settings,"+",function() preferences.soundLevel+=.25;savePreferences() end);soundPlus.Position=UDim2.fromOffset(432,304);soundPlus.Size=UDim2.fromOffset(46,30)
local motionValue=settingsRow("Interface motion",348)
local motion=button(settings,"Change",function() preferences.reducedMotion=not preferences.reducedMotion;savePreferences() end);motion.Position=UDim2.fromOffset(432,352);motion.Size=UDim2.fromOffset(110,30)
local noticeValue=settingsRow("World notices",396)
local noticesButton=button(settings,"Change",function() preferences.showNotices=not preferences.showNotices;savePreferences() end);noticesButton.Position=UDim2.fromOffset(432,400);noticesButton.Size=UDim2.fromOffset(110,30)
local toolbarValue=settingsRow("Menu size",444)
local toolbarMinus=button(settings,"−",function() preferences.toolbarScale-=.1;savePreferences() end);toolbarMinus.Position=UDim2.fromOffset(258,448);toolbarMinus.Size=UDim2.fromOffset(46,30)
local toolbarPlus=button(settings,"+",function() preferences.toolbarScale+=.1;savePreferences() end);toolbarPlus.Position=UDim2.fromOffset(432,448);toolbarPlus.Size=UDim2.fromOffset(46,30)
local visibilityValue=settingsRow("Survival HUD",492)
local visibilityButton=button(settings,"Change",function() preferences.showHUD=not preferences.showHUD;savePreferences() end);visibilityButton.Position=UDim2.fromOffset(432,496);visibilityButton.Size=UDim2.fromOffset(110,30)
local trackerValue=settingsRow("Tutorial tracker",540)
local trackerButton=button(settings,"Change",function() preferences.showTracker=not preferences.showTracker;savePreferences() end);trackerButton.Position=UDim2.fromOffset(432,544);trackerButton.Size=UDim2.fromOffset(110,30)
local resetSettings=button(settings,"Reset interface",function() preferences=P.preferences(nil);savePreferences() end);resetSettings.Position=UDim2.fromOffset(18,588);resetSettings.Size=UDim2.fromOffset(280,42)
local openGuide=button(settings,"Open help and tutorial",function() settings.Visible=false;nav:Fire("Guide") end);openGuide.Position=UDim2.fromOffset(322,588);openGuide.Size=UDim2.fromOffset(280,42)
local settingsFoot=label(settings,"O opens this screen · automatic fitting still keeps every window inside the viewport.",12);settingsFoot.TextColor3=muted;settingsFoot.TextWrapped=true;settingsFoot.TextTruncate=Enum.TextTruncate.None;settingsFoot.Position=UDim2.fromOffset(18,634);settingsFoot.Size=UDim2.fromOffset(584,22)
local function renderSettings()
 windowValue.Text=math.floor(preferences.windowScale*100+.5).."%"
 hudValue.Text=math.floor(preferences.hudScale*100+.5).."%"
 placementValue.Text=preferences.panelPlacement=="top" and "Below toolbar" or "Centered"
 densityValue.Text=preferences.toolbarDensity=="compact" and "Compact" or "Comfortable"
 soundValue.Text=math.floor(preferences.soundLevel*100+.5).."%"
 motionValue.Text=preferences.reducedMotion and "Reduced" or "Standard"
 noticeValue.Text=preferences.showNotices and "Shown" or "Hidden"
 toolbarValue.Text=math.floor(preferences.toolbarScale*100+.5).."%"
 visibilityValue.Text=preferences.showHUD and "Shown" or "Hidden"
 trackerValue.Text=preferences.showTracker and "Shown" or "Hidden"
end
renderSettings()
local legacy={}
for _,p in ipairs(pages) do for i,name in ipairs(p.panels) do legacy[name]={page=p,order=i} end end
local hidden={StarvingWarn=true,NeedsPanel=true,InventoryPanel=true,ActionBar=true,ScaleToggle=true,CollapseToggle=true,ResetUILayout=true,WeatherPanel=true,ClockPanel=true}
local forceOn={IdentityPanel=true,TrustPanel=true,FrashokeretiPanel=true,KnowledgePanel=true,ConflictPanel=true,}
local function adopt()
 for _,o in ipairs(core:GetChildren()) do
  if hidden[o.Name] and o:IsA("GuiObject") then
   o.Visible=false
   if not o:GetAttribute("InterfaceHidden") then o:SetAttribute("InterfaceHidden",true);o:GetPropertyChangedSignal("Visible"):Connect(function() if o.Visible then o.Visible=false end end) end
  elseif legacy[o.Name] and o:IsA("GuiObject") then
   local l=legacy[o.Name];o.BackgroundColor3=card;o.BackgroundTransparency=0;border(o);o.AnchorPoint=Vector2.zero;o.Position=UDim2.new();o.LayoutOrder=l.order
   -- Preserve the existing fixed dimensions and internal placements. Wider
   -- legacy cards fit the 728px scroll; narrow cards are centered.
   local p=l.page
   if o.Size.X.Offset>236 then o.Parent=p.scroll
   else
    local n=math.floor((l.order-1)/3)+1;local col=(l.order-1)%3
    local row=p.rows[n]
    if not row then row=Instance.new("Frame");row.Name="RecordRow"..n;row.Size=UDim2.fromOffset(708,1);row.LayoutOrder=n*3-2;row.BackgroundTransparency=1;row.Parent=p.scroll;p.rows[n]=row end
    o.Parent=row;o.Position=UDim2.fromOffset(col*236+math.max(0,(236-o.Size.X.Offset)/2),0)
    local function measure()
     local h=0;for _,v in ipairs(row:GetChildren()) do if v:IsA("GuiObject") and v.Visible then h=math.max(h,v.Size.Y.Offset) end end
     row.Visible=h>0;row.Size=UDim2.fromOffset(708,math.max(1,h))
    end
    o:GetPropertyChangedSignal("Visible"):Connect(measure);o:GetPropertyChangedSignal("Size"):Connect(measure);measure()
   end
   if forceOn[o.Name] then o.Visible=true end
  end
 end
end
adopt()
local modalNames={Origins="Origins",FieldBook="FieldBook",PersonalPack="Inventory",ExperimentBench="Craft",LocalMaterialExchange="Trade",WorldOverview="World",LiveInspector="Inspector",ChronicleFrame="Chronicle",GuideWindow="Guide",CreatorBoardWindow="CreatorBoard",RelationshipWindow="Relationships"}
local entries={};local current=nil;local changing=false
local layout=P.layout(math.max(1,root.AbsoluteSize.X),math.max(1,root.AbsoluteSize.Y),true,preferences)
local function isOpen(e)
 if not e.node.Parent then return false end
 if e.property=="Enabled" then return e.node.Enabled==true end
 return e.node.Visible==true
end
local function setOpen(e,v)
 if not e.node.Parent then return end
 if e.property=="Enabled" then e.node.Enabled=v else e.node.Visible=v end
end
local function sizeFor(o,w,h)
 local s=o:FindFirstChild("InterfaceScale")
 if not s then s=Instance.new("UIScale");s.Name="InterfaceScale";s.Parent=o end
 s.Scale=P.fit(layout,w,h,preferences.windowScale)
 if preferences.panelPlacement=="top" then o.AnchorPoint=Vector2.new(.5,0);o.Position=UDim2.new(.5,0,0,layout.top)
 else o.AnchorPoint=Vector2.new(.5,.5);o.Position=UDim2.new(.5,0,0,layout.centerY) end
end
local message=label(root,"",15);message.Name="NavigationNotice";message.BackgroundTransparency=.08;message.BackgroundColor3=dark;message.TextColor3=gold;message.TextWrapped=true;message.TextXAlignment=Enum.TextXAlignment.Center;message.AnchorPoint=Vector2.new(.5,0);message.Visible=false;round(message)
local messageId=0
local function notify(t)
 messageId+=1;local id=messageId;message.Text=t;message.Visible=true
 task.delay(4,function() if messageId==id then message.Visible=false end end)
end
local function hearthState()
 local s=workspace:GetAttribute("HearthStatus") or ""
 local paused=workspace:GetAttribute("HearthResting")
 local label=paused and "Paused" or s=="Saving..." and "Saving…" or (s:match("^Save blocked") or s:match("^Unsaved")) and "Save failed" or "Origins"
 origins.Text=label
 origins.TextColor3=(label=="Save failed" or paused) and gold or ink
 if paused and s:match("^Saved") then notify("Saved and paused. Stop Play now or choose Resume in Origins.")
 elseif label=="Save failed" then notify("Save failed. Keep the launcher open and check Studio Output.") end
end
workspace:GetAttributeChangedSignal("HearthStatus"):Connect(hearthState)
workspace:GetAttributeChangedSignal("HearthResting"):Connect(hearthState)
hearthState()
local function faultNotice()
 local fault=workspace:GetAttribute("HeelKawnStartupError")
 if type(fault)=="string" and fault~="" then
  messageId+=1
  message.Visible=true
  message.Text="World paused. Open Studio Output for details, then stop Play."
  message.TextColor3=Color3.fromRGB(255,180,139)
 end
end
workspace:GetAttributeChangedSignal("HeelKawnStartupError"):Connect(faultNotice)
faultNotice()
local function status()
 core:SetAttribute("InterfaceModal",current~=nil)
 core:SetAttribute("ActivePanel",current or "")
 gui:SetAttribute("ActivePanel",current or "")
 close.Visible=current~=nil;field.Visible=current==nil
 for k,b in pairs(buttons) do local c=k==current and green or card;b:SetAttribute("BaseColor",c);b.BackgroundColor3=c end
end
local function closeAll(except)
 changing=true
 for k,e in pairs(entries) do if k~=except and isOpen(e) then setOpen(e,false) end end
 changing=false
end
local function observeEntry(key,node,property)
 if entries[key] and entries[key].node==node then return end
 local e={node=node,property=property or "Visible"};entries[key]=e
 node:GetPropertyChangedSignal(e.property):Connect(function()
  if changing or entries[key]~=e then return end
  if isOpen(e) then closeAll(key);current=key;expanded=false
  elseif current==key then current=nil end
  status()
 end)
 if isOpen(e) and current==nil then current=key;status() end
end
observeEntry("Journal",journal)
observeEntry("Settings",settings)
local function discover()
 adopt()
 for _,o in ipairs(core:GetChildren()) do
  if modalNames[o.Name] and o:IsA("GuiObject") then observeEntry(modalNames[o.Name],o) end
 end
 local modeGui=pg:FindFirstChild("HeelKawnModeSwitch")
 if modeGui then
  local group=modeGui:FindFirstChild("ModeControls");if group then group.Visible=false end
  local detail=modeGui:FindFirstChild("LiveInspector");if detail then observeEntry("Inspector",detail) end
 end
 local chron=pg:FindFirstChild("HeelKawnChronicle")
 if chron then
  local b=chron:FindFirstChild("ChronicleButton");if b then b.Visible=false end
  local f=chron:FindFirstChild("ChronicleFrame");if f then observeEntry("Chronicle",f) end
 end
 local board=pg:FindFirstChild("HeelKawnCreatorBoard")
 if board then local f=board:FindFirstChild("CreatorBoardWindow");if f then observeEntry("CreatorBoard",f);board:SetAttribute("ManagedByInterface",true) end end
 local relation=pg:FindFirstChild("HeelKawnFriendship")
 if relation then local f=relation:FindFirstChild("RelationshipWindow");if f then observeEntry("Relationships",f);relation:SetAttribute("ManagedByInterface",true) end end
 local road=pg:FindFirstChild("HKDeepRoad")
 if road and road:FindFirstChild("DeepRoad") then observeEntry("DeepRoad",road.DeepRoad) end
 local hall=pg:FindFirstChild("HKRiverHall")
 if hall and hall:FindFirstChild("RiverHall") then observeEntry("RiverHall",hall.RiverHall) end
 local heritage=pg:FindFirstChild("HKOrigins")
 if heritage and heritage:FindFirstChild("Origins") then observeEntry("Origins",heritage.Origins) end
 local book=pg:FindFirstChild("HKFieldBook")
 if book and book:FindFirstChild("FieldBook") then observeEntry("FieldBook",book.FieldBook) end
 local guide=pg:FindFirstChild("HeelKawnOnboarding")
 if guide then local f=guide:FindFirstChild("GuideWindow");if f then observeEntry("Guide",f) end end
 local dev=pg:FindFirstChild("HeelKawnObserver");if dev then observeEntry("Creator",dev,"Enabled") end
 local launcher=pg:FindFirstChild("HeelKawnCreatorLauncher");if launcher then local b=launcher:FindFirstChild("CreatorToggle");if b then b.Visible=false end end
 local lab=pg:FindFirstChild("HeelKawnDuplicateTestUI");if lab then observeEntry("Companions",lab,"Enabled") end
end
local function selectPage(name)
 local p=pageByName[name] or pages[1];currentPage=p.name
 for _,x in ipairs(pages) do local c=x==p and green or card;x.scroll.Visible=x==p;x.button:SetAttribute("BaseColor",c);x.button.BackgroundColor3=c end
 for _,o in ipairs(p.scroll:GetDescendants()) do if forceOn[o.Name] and o:IsA("GuiObject") then o.Visible=true end end
 p.scroll.CanvasPosition=Vector2.zero
end
selectPage("Life")
resize=function()
 local w,h=root.AbsoluteSize.X,root.AbsoluteSize.Y;if w<10 or h<10 then return end
 local observing=player:GetAttribute("HeelKawnObserverMode")==true
 local items=observing and observeItems or mainItems
 layout=P.layout(w,h,current==nil or current=="Inventory",preferences,#items,expanded)
 headerScale.Scale=layout.toolbarScale
 header.Size=UDim2.fromOffset(layout.deckWidth,layout.header)
 identity.Position=UDim2.fromOffset(9,3);identity.Size=UDim2.new(.31,-12,0,30);identity.TextSize=13
 clock.Visible=layout.deckWidth>=760
 if clock.Visible then identity.Size=UDim2.new(.23,-10,0,30) end
 clock.Position=UDim2.new(.23,0,0,3);clock.Size=UDim2.new(.15,-5,0,30)
 local start=clock.Visible and .39 or .32
 local remaining=1-start
 for i,b in ipairs({menu,mode,origins,settingsButton,close}) do
  b.Position=UDim2.new(start+(i-1)*remaining/5,2,0,4);b.Size=UDim2.new(remaining/5,-4,0,30);b.TextSize=12
 end
 if layout.deckWidth<660 then mode.Text="Mode";settingsButton.Text="Settings";field.Text="Book";close.Text="Close" else field.Text="Field book [N]";close.Text="Close [X]" end
 field.Position=close.Position;field.Size=close.Size;field.TextSize=12;field.Visible=current==nil
 field.BackgroundColor3=green;field:SetAttribute("BaseColor",green)
 menu.Text=expanded and "Close menu" or observing and "Observer tools" or "Menu"
 for _,b in pairs(buttons) do b.Visible=false end
 local cols=observing and math.min(4,layout.columns) or layout.columns
 local step=observing and 49 or layout.rowStep
 if observing and expanded then header.Size=UDim2.fromOffset(layout.deckWidth,layout.buttonTop+math.ceil(#items/cols)*step+4) end
 for i,v in ipairs(items) do
  local b=buttons[v[1]]
  local col=(i-1)%cols;local row=math.floor((i-1)/cols)
  b.Position=UDim2.new(col/cols,4,0,layout.buttonTop+row*step)
  b.Size=UDim2.new(1/cols,-8,0,observing and 45 or layout.buttonHeight)
  b.Text=v[2];b.TextSize=observing and 12 or preferences.toolbarDensity=="compact" and 11 or 12
  b.Visible=expanded
 end
 sizeFor(journal,752,470)
 local fixed={DeepRoad={764,494},RiverHall={800,510},Origins={724,492},FieldBook={724,448},Inventory={528,440},Craft={454,538},Trade={474,498},World={780,550},Inspector={310,420},Chronicle={580,430},Guide={620,456},Settings={620,664},Relationships={420,460}}
 for k,d in pairs(fixed) do local e=entries[k];if e and e.node.Parent then
  local o=e.node;o.Size=UDim2.fromOffset(d[1],d[2]);sizeFor(o,d[1],d[2])
 end end
 local boardEntry=entries.CreatorBoard
 if boardEntry and boardEntry.node.Parent and not boardEntry.node:GetAttribute("ManualBoardLayout") then
  local o=boardEntry.node
  local wBoard=math.max(1,math.min(1400,layout.modalWidth)*math.min(1,preferences.windowScale))
  local hBoard=math.max(1,math.min(900,layout.modalHeight)*math.min(1,preferences.windowScale))
  o.Size=UDim2.fromOffset(wBoard,hBoard)
  local s=o:FindFirstChild("InterfaceScale")
  if s then s.Scale=1 end -- Do not shrink the requested reading font with the modal.
  if preferences.panelPlacement=="top" then o.AnchorPoint=Vector2.new(.5,0);o.Position=UDim2.new(.5,0,0,layout.top)
  else o.AnchorPoint=Vector2.new(.5,.5);o.Position=UDim2.new(.5,0,0,layout.centerY) end
 end
 local dev=pg:FindFirstChild("HeelKawnObserver")
 if dev then for name,d in pairs({Panel={360,550},ExportWindow={850,560},PeopleWindow={760,550}}) do
  local o=dev:FindFirstChild(name);if o then o.Size=UDim2.fromOffset(d[1],d[2]);sizeFor(o,d[1],d[2]) end
 end end
 local lab=pg:FindFirstChild("HeelKawnDuplicateTestUI");local labWindow=lab and lab:FindFirstChild("StudioLabWindow")
 if labWindow then sizeFor(labWindow,510,450) end
 renderSettings()
 message.AnchorPoint=Vector2.new(.5,1);message.Position=UDim2.new(.5,0,1,-layout.bottom-68);message.Size=UDim2.fromOffset(math.min(480,w-24),44)
 local chron=pg:FindFirstChild("HeelKawnChronicle");local event=chron and chron:FindFirstChild("ChronicleLatestEvent")
 if event then local sc=event:FindFirstChild("InterfaceScale") or Instance.new("UIScale");sc.Name="InterfaceScale";sc.Scale=math.min(preferences.hudScale,math.max(.1,(w-24)/620));sc.Parent=event;event.Position=UDim2.new(.5,0,1,-layout.bottom-8) end
 local startup=core:FindFirstChild("HeelKawnStartupStatus");if startup then startup.Position=UDim2.new(.5,0,0,layout.top);startup.Size=UDim2.fromOffset(math.min(390,w-24),56) end
 local bar=core:FindFirstChild("SurvivalHotbar");local hud=core:FindFirstChild("SurvivalNeeds")
 for _,o in pairs({bar=bar,hud=hud}) do local s=o:FindFirstChild("InterfaceScale") or Instance.new("UIScale");s.Name="InterfaceScale";s.Scale=layout.hotScale;s.Parent=o;o.AnchorPoint=Vector2.new(.5,1) end
 if bar then bar.Visible=P.hudVisible(preferences,current);bar.Position=UDim2.new(.5,0,1,-12) end
 if hud then hud.Visible=P.hudVisible(preferences,current);hud.Position=UDim2.new(.5,0,1,-(24+58*layout.hotScale)) end
 local prompt=core:FindFirstChild("InteractionPrompt")
 if prompt then prompt.Size=UDim2.fromOffset(math.min(600,w-24),64);prompt.Position=UDim2.new(.5,0,1,-layout.bottom) end
 local notices=core:FindFirstChild("NoticeStack");if notices then notices.Position=UDim2.new(1,-14,0,layout.top);notices.Size=UDim2.fromOffset(math.min(280,math.floor(w*.44)),156);notices.Visible=preferences.showNotices and current==nil and w>=700 end

 gui:SetAttribute("HeaderHeight",layout.top)
 gui:SetAttribute("BottomReserve",layout.bottom)
 core:SetAttribute("InterfaceWindowScale",preferences.windowScale)
 core:SetAttribute("InterfaceHUDScale",preferences.hudScale)
 core:SetAttribute("InterfacePanelPlacement",preferences.panelPlacement)
 core:SetAttribute("InterfaceToolbarDensity",preferences.toolbarDensity)
 core:SetAttribute("InterfaceSoundLevel",preferences.soundLevel)
 core:SetAttribute("InterfaceReducedMotion",preferences.reducedMotion)
 core:SetAttribute("InterfaceShowNotices",preferences.showNotices)
 core:SetAttribute("InterfaceShowHUD",preferences.showHUD)
 core:SetAttribute("InterfaceShowTracker",preferences.showTracker)
end
-- The toolbar never sends a simulated gameplay success. It only routes UI.
nav.Event:Connect(function(command)
 if type(command)~="string" then return end
 if command=="WorldUnavailable" then notify("Press F to observe your resident, then open World.")
 elseif command=="PlayUnavailable" then notify("Return to direct play with F to use that action.")
 elseif command=="Close" then closeAll();current=nil;expanded=false;status();resize()
 elseif command=="Settings" then settings.Visible=not settings.Visible
 elseif command=="CreatorBoard" and (not entries.CreatorBoard or #Players:GetPlayers()~=1) then notify("Creator's Board is available in solo Studio.")
 elseif command=="Relationships" and (not entries.Relationships or not entries.Relationships.node.Parent.Enabled) then notify("Relationship choices are available only in the resident preview during direct play.")
 elseif command=="Inspector" and not entries.Inspector then notify("Inspector is not ready.")
 elseif command=="Journal" then
  if journal.Visible then journal.Visible=false else selectPage(currentPage);journal.Visible=true end
 elseif command:sub(1,8)=="Journal:" then selectPage(command:sub(9));journal.Visible=true
 end
end)
local greeted=false
dataEvent.OnClientEvent:Connect(function(d)
 if type(d)~="table" then return end
 if d.type=="playerState" and not greeted and player:GetAttribute("HearthReturn") then
  greeted=true
  task.spawn(function()
   while pg:FindFirstChild("FirstLight") do task.wait(.25) end
   local j=d.firstJourney or {}
   if j.placed then notify("Welcome back. Open the Field book and choose My first build to find your way home.")
   else notify("Welcome back. Press H for the guide or N to find supplies.") end
  end)
 end
 if d.type=="hearthMilestone" then notify(d.text) end
 if type(d.weather)=="string" then sky=d.weather:sub(1,1):upper()..d.weather:sub(2) end
 if d.type=="playerState" then
  if d.interfaceSettings and not P.samePreferences(preferences,d.interfaceSettings) then preferences=P.preferences(d.interfaceSettings);renderSettings();if resize then resize() end end
  identity.Text="◆  "..tostring(d.fullName or "HeelKawn");mode.Text=layout and layout.deckWidth<660 and "Mode" or d.mode=="observer" and "Play [F]" or "Observe [F]"
 elseif d.type=="interfaceSettings" then if not P.samePreferences(preferences,d.settings) then preferences=P.preferences(d.settings);renderSettings();if resize then resize() end end
 elseif d.type=="modeChange" then mode.Text=d.mode=="observer" and "Return to play [F]" or "Observe [F]" end
end)
UIS.InputBegan:Connect(function(input,processed)
 if UIS:GetFocusedTextBox() then return end
 if input.KeyCode==Enum.KeyCode.ButtonB and current~=nil then nav:Fire("Close");GuiService.SelectedObject=buttons.Inventory;return end
 if input.KeyCode==Enum.KeyCode.ButtonSelect then GuiService.SelectedObject=buttons[current] or buttons.Inventory;notify("Controller focus moved to the top command deck.");return end
 if not processed and input.KeyCode==Enum.KeyCode.O then nav:Fire("Settings") end
end)
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
local function refresh()
 discover();resize()
 if core:GetAttribute("HUDReady") and entries.Inventory then gui:SetAttribute("NavigationReady",true) end
end
-- Wait for actual client widgets; they may arrive in a different order.
task.spawn(function()
 for _=1,40 do refresh();if core:GetAttribute("HUDReady") and entries.World and entries.Chronicle and entries.Guide and entries.Trade and entries.FieldBook then break end;task.wait(.25) end
end)
pg.ChildAdded:Connect(function() task.defer(refresh) end)
core.ChildAdded:Connect(function(o) if modalNames[o.Name] or legacy[o.Name] or hidden[o.Name] or o.Name=="SurvivalHotbar" or o.Name=="SurvivalNeeds" then task.defer(refresh) end end)
pg.DescendantAdded:Connect(function(o)
 if modalNames[o.Name] or o.Name=="StudioLabWindow" or o.Name=="ModeControls" or o.Name=="ExportWindow" or o.Name=="PeopleWindow" then task.defer(refresh) end
end)
gui:GetAttributeChangedSignal("ActivePanel"):Connect(resize)
player.CharacterAdded:Connect(function() nav:Fire("Close") end)
task.spawn(function() while gui.Parent do
 local time=Lighting.ClockTime;local hour=math.floor(time)%24;local minute=math.floor((time%1)*60);clock.Text=string.format("%02d:%02d  ·  %s",hour,minute,sky~="" and sky or ((hour>=6 and hour<18) and "Day" or "Night"))
 task.wait(1)
end end)
core:GetAttributeChangedSignal("HUDReady"):Connect(refresh)
status();refresh()
