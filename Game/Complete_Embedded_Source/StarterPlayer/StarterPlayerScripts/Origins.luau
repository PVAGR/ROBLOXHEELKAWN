-- Player-owned view. Only the server may draw and settle a preview.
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
local gui=Instance.new("ScreenGui");gui.Name="HKOrigins";gui.ResetOnSpawn=false;gui.DisplayOrder=23;gui.Parent=pg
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

local frame=item(gui,"Frame",0,0,724,492,pine)
frame.Name="Origins";frame.AnchorPoint=Vector2.new(.5,.5);frame.Position=UDim2.fromScale(.5,.5);frame.Visible=false;frame.Active=true
local model
local bridge=text(frame,20,474,685,16,"",11,pale)
local function connection()
 bridge.Text="Qwen   /   "..tostring(workspace:GetAttribute("HeelKawnGenesisConnection") or "Waiting for a resident request"):sub(1,65).."    ·    "..tostring(workspace:GetAttribute("HeelKawnModelApplied") or 0).." choices applied"
end
workspace:GetAttributeChangedSignal("HeelKawnGenesisConnection"):Connect(connection)
workspace:GetAttributeChangedSignal("HeelKawnModelApplied"):Connect(connection)
connection()
local function ask(cmd,index)
 actions:FireServer("hearth",cmd,index or 0,model and model.serial or -1)
end
text(frame,20,9,123,34,"Origins",28,gold).Font=Enum.Font.Garamond
local status=text(frame,146,9,223,34,"",13,pale)
button(frame,375,10,92,32,"Save",function() ask("save") end)
local rest=button(frame,474,10,141,32,"Save & pause",function() ask("rest") end)
rest.BackgroundColor3=green
button(frame,624,10,80,32,"Close",function() frame.Visible=false end)
local render
local function update()
 local paused=workspace:GetAttribute("HearthResting")
 status.Text=workspace:GetAttribute("HearthStatus") or "Unsaved session"
 rest.Text=paused and "Resume" or "Save & pause"
 if model and render then render(model) end
end
workspace:GetAttributeChangedSignal("HearthStatus"):Connect(update)
workspace:GetAttributeChangedSignal("HearthResting"):Connect(update)
update()
local balance=text(frame,20,49,678,27,"Reading your lineage...",15,ink)
text(frame,20,78,116,22,"TRAIT",12,pale)
text(frame,145,78,240,22,"YOUR PATH",12,pale)
text(frame,418,78,260,22,"POSSIBLE PATH",12,gold)
local current,candidate,choices={},{},{}
for i,name in ipairs({"Body","Mind","Heart","Gift"}) do
 local y=104+(i-1)*49
 local index=i
 choices[i]=button(frame,18,y,110,44,name,function() ask("draw",index) end)
 current[i]=text(frame,145,y,265,44,"",14,ink)
 candidate[i]=text(frame,418,y,288,44,"",14,gold)
end
local all=button(frame,18,304,205,36,"Preview all four",function() ask("draw",0) end)
local keep=button(frame,230,304,215,36,"Keep current",function() ask("keep") end)
local accept=button(frame,452,304,254,36,"Accept preview",function() ask("accept") end)
accept.BackgroundColor3=green
local hint=text(frame,20,346,683,38,"",14,gold)
local work=text(frame,20,387,685,38,"",14,ink)
local odds=text(frame,20,426,685,45,"",13,pale)
render=function(v)
 model=v
 balance.Text=tostring(v.credits).." chances    /    Gift awakens after 3 building practices    /    "..v.builds.." of 3"
 for i,name in ipairs({"Body","Mind","Heart","Gift"}) do
  current[i].Text=v.current[i]
  candidate[i].Text=v.preview and v.preview[i] or "—"
  choices[i].Text=v.preview and name or name.."   ↻"
  choices[i].Active=not v.preview
 end
 all.Visible=not v.preview;keep.Visible=v.preview~=nil;accept.Visible=v.preview~=nil
 hint.Text=(workspace:GetAttribute("HearthResting") and "Wait for Saved above. Stop Play to leave the valley here, or select Resume.") or v.message or (v.preview and "Your preview stays until you decide. Keeping your old traits still spends the chance." or "Choose one trait or all four. Each preview costs one chance up front. Your learned skills stay.")
 work.Text="Earn one by practicing building and two of woodcutting, foraging, tooling or farming. Cap 5.\nThis cycle  ·  "..(v.work~="" and v.work or "Start with a harvest")
 odds.Text="Per trait draw  ·  "..v.odds
end
data.OnClientEvent:Connect(function(v) if type(v)=="table" and v.type=="hearth" then render(v) end end)
frame:GetPropertyChangedSignal("Visible"):Connect(function() if frame.Visible then ask("view");update() end end)
Input.InputBegan:Connect(function(input,processed)
 if not processed and not Input:GetFocusedTextBox() and input.KeyCode==Enum.KeyCode.F6 then nav:Fire("Origins") end
end)
task.spawn(function() while gui.Parent do task.wait(4);if frame.Visible then ask("view") end end end)
nav.Event:Connect(function(cmd)
 if cmd=="Origins" then frame.Visible=not frame.Visible
 elseif cmd=="Close" then frame.Visible=false end
end)
