-- Peoples, the southern road, and the Reedwater yard.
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
local gui=Instance.new("ScreenGui");gui.Name="HKDeepRoad";gui.ResetOnSpawn=false;gui.DisplayOrder=24;gui.Parent=pg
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
local frame=node(gui,"Frame",0,0,764,494,dark);frame.Name="DeepRoad";frame.AnchorPoint=Vector2.new(.5,.5);frame.Position=UDim2.fromScale(.5,.5);frame.Active=true;frame.Visible=false
local names={"Dhorai","Nimari","Sylven","Varkesh"}
local titles={"Kiln keepers","Tide callers","Seed singers","Salt clan"}
local skills={"Building  +  Tooling","Trading  +  Building","Foraging  +  Farming","Hunting  +  Woodcutting"}
local lore={
 "The Dhorai mark a tool with two cuts. One names the maker. One promises repairs. Their copper crests honor the first shared forge.",
 "Nimari pilots inherit a sail pattern, never a vessel. Selling a first hull pays for the next one. Their sea-glass fins catch the morning light.",
 "Sylven families trade winter stories in packets of seed. A berry grove is a promise to feed a traveler. Their leaf crests mark a garden kept in trust.",
 "Varkesh goblins hear the grain of timber through the stone ceiling of their homes. Their violet ears honor the echo that led them beneath the ridge."
}
local colors={rgb(153,75,39),rgb(24,103,124),rgb(62,110,55),rgb(98,69,126)}
local chosen,tab,data=1,1,nil
local guides={v(8,56,419),v(640,44,481),v(8,30,525)}
local target
local pin=node(gui,"Frame",0,0,334,34,dark);pin.AnchorPoint=Vector2.new(.5,0);pin.Position=UDim2.new(.5,0,0,91);pin.Visible=false
local pinLabel=label(pin,10,0,280,34,"",14,gold)
button(pin,300,1,32,31,"×",function() target=nil;pin.Visible=false end)
local function go(i)
 nav:Fire("Close");frame.Visible=false
 local focus=pg:FindFirstChild("HeelKawnChronicleFocus")
 local who=i>3 and data and data.folk[i-3]
 local dest=i==0 and data.ward.guide or who and who.location or guides[i]
 if me:GetAttribute("HeelKawnObserverMode") and dest and focus then
  target=nil;pin.Visible=false
  focus:Fire(dest,who and who.name or i==0 and "Lantern Ward" or i==2 and "Reedwater" or "The Deep Road",dest.Y<35)
 else target=i end
end
local function ask(cmd)send:FireServer("deepRoad",cmd,chosen) end
local render
label(frame,21,9,287,45,"The Deep Road",32,gold).Font=Enum.Font.Garamond
local status=label(frame,304,9,383,44,"Reading the salt ledger…",14,pale)
button(frame,699,11,45,34,"X",function()nav:Fire("Close");frame.Visible=false end,card)
local pages,keys,options={},{},{}
for i,n in ipairs({"Peoples","Hall of Salt","Reedwater boatyard","Varkesh minds","Lantern Ward"}) do
 pages[i]=node(frame,"Frame",20,112,724,312,card);pages[i].Visible=false
 keys[i]=button(frame,20+(i-1)*145,61,140,41,n,function()tab=i;if data then render() end end)
end
local minds=pages[4]
local mindIndex=1
local selectors={}
local offsetIndex=0
for i,n in ipairs({"Kesh","Orri","Tavik","Zurra"}) do
 selectors[i]=button(minds,14+(i-1)*144,10,136,43,n,function()mindIndex=offsetIndex+i;if data then render() end end,dark)
end
local more=button(minds,592,10,117,43,"More   ›",function()
 if data then mindIndex=(offsetIndex+4)%#data.folk+1;if offsetIndex+4>=#data.folk then mindIndex=1 end;render() end
end)
local ward=pages[5]
local census=label(ward,15,5,690,30,"",17,gold)
local work=label(ward,15,35,690,27,"",14,pale)
local household=node(ward,"Frame",13,68,342,168,dark)
local current=label(household,11,3,320,32,"",17,gold)
local lineage=label(household,11,36,320,86,"",14,paper)
button(household,10,125,152,34,"Next resident  ›",function()
 if data then mindIndex=mindIndex%#data.folk+1;render() end
end)
button(household,170,125,161,34,"See memories",function()tab=4;render()end)
local festival={}
for i=1,4 do
 local row=node(ward,"Frame",365,68+42*(i-1),345,39,dark)
 festival[i]={label(row,9,0,329,20,"",14,gold),label(row,9,19,329,18,"",12,pale)}
end
local diary=label(ward,15,242,501,62,"",14,paper)
local history=1
button(ward,524,242,185,29,"Earlier entry",function()
 if data and #data.ward.history>0 then history=history%#data.ward.history+1;render() end
end)
button(ward,524,277,185,28,"Track lower ward",function()go(0)end)
local calling=label(minds,15,57,694,36,"",16,gold)
local opinions=label(minds,15,95,694,32,"",14,pale)
local logRows={}
for i=1,3 do logRows[i]=label(minds,15,129+(i-1)*38,692,37,"",14,paper) end
button(minds,14,257,340,43,"Open Varkesh Creator’s Board",function()ask("letters") end)
local locate=button(minds,365,257,344,43,"Track resident",function()go(3+mindIndex)end,dark)
local f=pages[1]
for i,n in ipairs(names) do
 options[i]=button(f,15,14+(i-1)*72,211,65,n.."   /   "..titles[i],function()chosen=i;if data then render() end end,colors[i])
end
local title=label(f,249,12,451,41,"",27,gold)
local body=label(f,249,58,451,89,"",16)
local bonus=label(f,249,153,454,46,"",16,gold)
label(f,249,202,451,46,"Choose freely the first time. Change later at The Fork’s store. Every people can follow every trade.",14,pale)
local choose=button(f,249,252,450,44,"Choose",function() ask("choose") end)
local hall=pages[2]
label(hall,15,11,691,36,"The Varkesh  /  southern ridge",25,gold)
local clan=label(hall,15,57,688,47,"",16)
local note=label(hall,15,108,685,52,"",15,pale)
label(hall,15,165,688,47,"Give berries twice at the counter to protect The Fork. Follow the side galleries past the houses to the violet seam and the cistern gardens.",15)
button(hall,15,224,218,64,"Track cave mouth",function()go(1)end,dark)
button(hall,246,224,225,64,"Give 2 berries\n+2 silver   /   +1 trust",function()ask("share")end)
button(hall,484,224,225,64,"Sell 2 stone\n+3 silver",function()ask("sell")end)
local yard=pages[3]
local order=label(yard,16,7,690,45,"",22,gold)
local cargo=label(yard,16,52,690,41,"",15,pale)
local phases={}
for i,r in ipairs({{"Frame hull","3 wood and 1 stone","frame"},{"Fit sail","1 wood and 1 fiber\nor 2 silver for fiber","fit"},{"Sell skiff","Earn 9 silver","launch"}})do
 phases[i]=button(yard,16+(i-1)*235,99,222,104,r[1].."\n"..r[2],function()ask(r[3])end)
end
button(yard,16,216,341,47,"Track the boatyard",function()go(2)end,dark)
button(yard,367,216,340,47,"Buy 1 food for 3 silver",function()ask("supply")end)
label(yard,16,267,696,36,"The next village takes delivery by river. The berth reopens 96 ticks after sale.",14,pale)
local alert=label(frame,21,431,721,50,"",15,gold)
local untilTime=0
render=function()
 for i=1,5 do keys[i].BackgroundColor3=tab==i and green or card;pages[i].Visible=tab==i end
 if not data.folk[mindIndex] then mindIndex=1 end
 offsetIndex=math.floor((mindIndex-1)/4)*4
 more.Visible=#data.folk>4
 for i,b in ipairs(selectors) do
  local who=data.folk[offsetIndex+i]
  b.Visible=who~=nil;b.Text=who and who.name or ""
  b.BackgroundColor3=offsetIndex+i==mindIndex and green or dark
 end
 local resident=data.folk[mindIndex]
 local w,f=data.ward,resident.family
 census.Text=f.population.." residents     •     "..w.expected.." expected     /     "..f.homes.." homes     /     "..f.terraces.." terraces     /     "..f.schools.." schools"
 work.Text=f.project and (f.builder.."   /   "..f.project.."   •   "..({"Travelling","Chamber cut","Frame raised"})[f.phase+1]) or ("No active build     •     "..data.salt.." blocks available     /     "..data.food.." food in store")
 current.Text=resident.name.."   /   "..resident.role
 local line=string.char(10)
 lineage.Text=(f.born and ("Born at "..f.born.."    •    House "..f.home) or "Founder").."    •    "..f.lessons.." lessons"..line..
  "Parents   "..(#f.parents>0 and table.concat(f.parents," & ") or "—")..line.."Partner   "..(f.partner or "—")..line..
  "Children ("..f.childCount..")   "..(#f.children>0 and table.concat(f.children,", ",math.max(1,#f.children-2)) or "—")
 for i,h in ipairs(w.rituals) do
  festival[i][1].Text=h.title.."   •   "..(h.since and "Since "..h.since or math.min(3,h.count).."/3 acts   "..math.min(2,h.voices).."/2 voices")
  festival[i][2].Text=h.detail
 end
 local entry=w.history[history]
 diary.Text=entry and ("Tick "..entry.tick.."   /   "..entry.text) or "Follow either descent to the lower crossing. New chambers extend south."
 calling.Text=resident.role.."   •   "..resident.state.."   /   "..resident.choices.." Qwen   •   "..resident.locals.." local duties"
 local contactLines={}
 for i,c in ipairs(resident.contacts) do
  local mood=not c.at and "unvisited" or string.format("%+d",c.opinion)
  contactLines[i]=({"The Fork","Emberfell","Lapis Ford"})[i].."  "..mood
 end
 opinions.Text="Relations     "..table.concat(contactLines,"    /    ")
 for i,l in ipairs(logRows) do
  local row=resident.recent[i]
  l.Text=row and ("Tick "..row.tick.."    •    "..row.detail) or (i==1 and "No trip recorded yet. Waiting for a decision." or "")
 end
 locate.Text="Track "..resident.name
 local a=data.trade
 status.Text=(names[data.race] or "Unchosen").."    /    "..a.silver.." silver    /    "..a.sales.." skiffs sold"
 title.Text=names[chosen].."   ·   "..titles[chosen];body.Text=lore[chosen]
 bonus.Text=skills[chosen].."    /    +20% base skill gain"
 choose.Text=data.race==chosen and "Your people   ·   "..names[chosen] or "Choose "..names[chosen]
 choose.BackgroundColor3=colors[chosen]
 clan.Text="Pantry  "..data.food.."   /   Grove  "..data.fruit.."   /   Trust  "..data.trust.." of 6     ·     "..data.mode
 note.Text="Tick "..data.at.."    /    "..data.last
 order.Text=data.buyer.."   ·   "..(data.remaining>0 and "Shipping in progress  /  "..data.remaining.." ticks" or "Skiff order open")
 cargo.Text=data.wood.." wood     "..data.stone.." stone     "..data.fiber.." fiber     "..data.berries.." berries     /     "..({"No hull","Hull ready","Ready to sell"})[a.stock+1]
 for i,b in ipairs(phases)do b.BackgroundColor3=i==a.stock+1 and green or dark end
 if os.clock()>=untilTime then alert.Text=({"Every people has two equal training bonuses. Your learned skills and Origins stay.","An allied village or a lit watch protects The Fork against a raid.","Stand on the dock to build and trade. Unfinished hulls stay with your character.","Qwen answered "..(workspace:GetAttribute("HKResponses") or 0).." / "..(workspace:GetAttribute("HKEligible") or 0).." NPCs   •   "..(workspace:GetAttribute("HKLastMind") or "Awaiting the first reply").."",""..w.reason.."   /   Food "..data.food.." of "..w.threshold.."   •   Give berries or sell stone at the Hall."})[tab] end
end
receive.OnClientEvent:Connect(function(m)
 if type(m)~="table" or m.type~="deepRoad" then return end
 if not data and m.race>0 then chosen=m.race end
 data=m
 if m.msg~="" then alert.Text=m.msg;untilTime=os.clock()+4 end
 render()
end)
nav.Event:Connect(function(cmd)
 if cmd=="DeepRoad" then frame.Visible=not frame.Visible;if frame.Visible then ask("view") end
 elseif cmd=="Close" then frame.Visible=false end
end)
input.InputBegan:Connect(function(k,used) if not used and not input:GetFocusedTextBox() and k.KeyCode==Enum.KeyCode.F8 then nav:Fire("DeepRoad") end end)
task.spawn(function()
 while gui.Parent do
  task.wait(1.4)
  if frame.Visible or target and (target>3 or target==0) then ask("view") end
 end
end)
run.RenderStepped:Connect(function()
 if not target then return end
 pin.Visible=not frame.Visible
 local body=me.Character;local r=body and body.PrimaryPart
 local camera=workspace.CurrentCamera
 if not r or not camera or not camera.CFrame then return end
 if target==1 and (r.Position-guides[1]).Magnitude<19 then target=3 end
 local person=target>3 and data and data.folk[target-3]
 local dest=target==0 and data.ward.guide or person and person.location or guides[target]
 if not dest then return end
 local delta=dest-r.Position
 local side=delta:Dot(camera.CFrame.RightVector);local front=delta:Dot(camera.CFrame.LookVector)
 local arrow=math.abs(side)<math.abs(front)*.3 and (front>0 and "↑" or "↓") or (side>0 and "→" or "←")
 pinLabel.Text=arrow.."    "..(target==0 and "Lantern Ward" or person and person.name or ({"Southern gate","Reedwater","Salt market"})[target]).."   /   "..math.floor(delta.Magnitude).." studs"
end)
