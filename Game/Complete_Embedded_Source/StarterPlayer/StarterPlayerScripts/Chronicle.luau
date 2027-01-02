-- HeelKawn Chronicle: existing bounded factual history, not a second ledger.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "HeelKawnChronicle"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset=false
gui.DisplayOrder=12
gui.Parent = player:WaitForChild("PlayerGui")

local tipBox = Instance.new("Frame")
tipBox.BackgroundColor3 = Color3.fromRGB(14, 24, 28)
tipBox.BorderSizePixel = 0
tipBox.Size = UDim2.fromOffset(250, 56)
tipBox.AutomaticSize = Enum.AutomaticSize.Y
tipBox.Visible = false
tipBox.Active = false
tipBox.ZIndex = 90
tipBox.Parent = gui
local tipCorner = Instance.new("UICorner"); tipCorner.CornerRadius = UDim.new(0, 7); tipCorner.Parent = tipBox
local tipStroke = Instance.new("UIStroke"); tipStroke.Thickness = 1; tipStroke.Color = Color3.fromRGB(255, 215, 130); tipStroke.Transparency = 0.4; tipStroke.Parent = tipBox
local tipPad = Instance.new("UIPadding"); tipPad.PaddingLeft = UDim.new(0, 8); tipPad.PaddingRight = UDim.new(0, 8); tipPad.PaddingTop = UDim.new(0, 6); tipPad.PaddingBottom = UDim.new(0, 6); tipPad.Parent = tipBox
local tipLayout = Instance.new("UIListLayout"); tipLayout.Padding = UDim.new(0, 2); tipLayout.SortOrder = Enum.SortOrder.LayoutOrder; tipLayout.Parent = tipBox
local tipHead = Instance.new("TextLabel"); tipHead.BackgroundTransparency = 1; tipHead.Size = UDim2.new(1, 0, 0, 16); tipHead.AutomaticSize = Enum.AutomaticSize.Y; tipHead.Font = Enum.Font.GothamBold; tipHead.TextSize = 12; tipHead.TextColor3 = Color3.fromRGB(255, 215, 130); tipHead.TextXAlignment = Enum.TextXAlignment.Left; tipHead.TextWrapped = true; tipHead.ZIndex = 91; tipHead.LayoutOrder = 1; tipHead.Parent = tipBox
local tipDesc = Instance.new("TextLabel"); tipDesc.BackgroundTransparency = 1; tipDesc.Size = UDim2.new(1, 0, 0, 14); tipDesc.AutomaticSize = Enum.AutomaticSize.Y; tipDesc.Font = Enum.Font.Gotham; tipDesc.TextSize = 11; tipDesc.TextColor3 = Color3.fromRGB(235, 235, 235); tipDesc.TextXAlignment = Enum.TextXAlignment.Left; tipDesc.TextWrapped = true; tipDesc.ZIndex = 91; tipDesc.LayoutOrder = 2; tipDesc.Parent = tipBox
local tipTarget = nil
local function positionTip()
 if not tipTarget or not tipBox.Visible then return end
 local m = UserInputService:GetMouseLocation()
 local v = gui.AbsoluteSize
 local w = math.max(200, tipBox.AbsoluteSize.X)
 local h = math.max(40, tipBox.AbsoluteSize.Y)
 tipBox.Position = UDim2.fromOffset(math.clamp(m.X + 12, 6, math.max(6, v.X - w - 6)), math.clamp(m.Y - 22, 6, math.max(6, v.Y - h - 6)))
end
local function attachTip(el, title, body)
 el.MouseEnter:Connect(function() tipTarget = el; tipHead.Text = title; tipDesc.Text = body; tipBox.Visible = true; positionTip() end)
 el.MouseMoved:Connect(function() if tipTarget == el then positionTip() end end)
 el.MouseLeave:Connect(function() if tipTarget == el then tipTarget = nil; tipBox.Visible = false end end)
end

-- CHRONICLE button, bottom-left
local btn = Instance.new("TextButton")
btn.Name = "ChronicleButton"
btn.Size = UDim2.new(0, 84, 0, 26)
btn.Position = UDim2.new(0, 10, 1, -38)
btn.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
btn.TextColor3 = Color3.fromRGB(255, 215, 130)
btn.Text = "Journal"
btn.TextScaled = false; btn.TextSize = 11
btn.Visible=false
-- Reveal the Journal button only in authorized Observer Mode; keep it hidden otherwise.
task.spawn(function()
 while gui.Parent do
  task.wait(1)
  local auth = player:GetAttribute("HeelKawnObserverMode")==true and (game:GetService("RunService"):IsStudio() or (game.CreatorType==Enum.CreatorType.User and player.UserId==game.CreatorId))
  if btn.Visible ~= auth then btn.Visible = auth end
 end
end)
btn.Parent = gui

-- Hidden dark frame, about half the screen tall
local frame = Instance.new("Frame")
frame.Name = "ChronicleFrame"
frame.Size = UDim2.new(0, 580, 0, 430)
frame.Position = UDim2.new(0.5, -290, 0.5, -215)
frame.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
frame.BorderSizePixel = 2
frame.BorderColor3 = Color3.fromRGB(255, 215, 130)
frame.Visible = false
frame.Parent = gui

-- Header
local header = Instance.new("TextLabel")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 30)
header.BackgroundColor3 = Color3.fromRGB(25, 25, 32)
header.TextColor3 = Color3.fromRGB(255, 215, 130)
header.Font = Enum.Font.GothamBold
header.TextSize = 18
header.Text = "HISTORY: 0 EVENTS"
header.Parent = frame

-- ScrollingFrame holding all lines
local scroll = Instance.new("ScrollingFrame")
scroll.Name = "Scroll"
scroll.Position = UDim2.new(0, 0, 0, 30)
scroll.Size = UDim2.new(1, 0, 1, -30)
scroll.BackgroundTransparency = 1
scroll.ScrollBarThickness = 3
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.ScrollingDirection = Enum.ScrollingDirection.Y
scroll.Parent = frame

-- Copyable TextBox (click it, Ctrl+A, Ctrl+C) holding ALL lines
local content = Instance.new("TextBox")
content.Name = "Content"
content.Size = UDim2.new(1, -12, 0, 0)
content.Position = UDim2.new(0, 6, 0, 6)
content.BackgroundTransparency = 1
content.TextColor3 = Color3.fromRGB(235, 235, 235)
content.Font = Enum.Font.Code
content.TextSize = 14
content.TextXAlignment = Enum.TextXAlignment.Left
content.TextYAlignment = Enum.TextYAlignment.Top
content.TextWrapped = true
content.MultiLine = true
content.TextEditable = false
content.ClearTextOnFocus = false
content.AutomaticSize = Enum.AutomaticSize.Y
content.Text = ""
content.Parent = scroll

local lines = {}
local MAX_LINES = 500
local function addLine(text)
	table.insert(lines, text)
	if #lines > MAX_LINES then
		table.remove(lines, 1)
	end
	header.Text = "HISTORY: " .. #lines .. " EVENTS"
	-- Truncate text to avoid exceeding TextBox limit (200k chars)
	local fullText = table.concat(lines, "\n")
	if #fullText > 100000 then
		-- Keep only the most recent portion
		local cut = #fullText - 90000
		fullText = "..." .. fullText:sub(cut)
	end
	content.Text = fullText
	-- auto-scroll to bottom
	task.defer(function()
		scroll.CanvasPosition = Vector2.new(0, scroll.AbsoluteCanvasSize.Y)
	end)
end



local logEvent = ReplicatedStorage:WaitForChild("HeelKawnLog")
logEvent.OnClientEvent:Connect(function(batch)
 if type(batch)~="string" then return end
 for line in string.gmatch(batch,"[^\n]+") do
  lines[#lines+1]=line; if #lines>MAX_LINES then table.remove(lines,1) end
 end
 if frame.Visible and scroll.Visible then content.Text=table.concat(lines,"\n"):sub(-90000); header.Text="RAW LOG: "..#lines.." retained lines" end
end)
local actions=ReplicatedStorage:WaitForChild("HeelKawnPlayerAction")
local civ=ReplicatedStorage:WaitForChild("HeelKawnCivData")
local panel=Instance.new("Frame"); panel.Size=UDim2.new(1,0,1,-30); panel.Position=UDim2.fromOffset(0,30); panel.BackgroundColor3=Color3.fromRGB(15,15,20); panel.Parent=frame
local function button(parent,text,x,y,w,h)
 local b=Instance.new("TextButton"); b.Text=text; b.Position=UDim2.fromOffset(x,y); b.Size=UDim2.fromOffset(w,h); b.BackgroundColor3=Color3.fromRGB(38,41,49); b.TextColor3=Color3.fromRGB(238,234,220); b.TextSize=13; b.Font=Enum.Font.Gotham; b.Parent=parent; return b
end
local mode=button(frame,"Raw log",490,2,84,26)
attachTip(mode,"Raw Log / History","Toggle between the formatted event Chronicle and the raw server console log.")
local latest=button(panel,"Latest",6,4,70,26); local older=button(panel,"Older",80,4,70,26)
attachTip(latest,"Latest Events","Jump back to the most recent recorded events.")
attachTip(older,"Older Events","Load the previous page of retained history.")
local search=Instance.new("TextBox"); search.Position=UDim2.fromOffset(156,4); search.Size=UDim2.fromOffset(250,26); search.BackgroundColor3=Color3.fromRGB(34,36,43); search.TextColor3=Color3.fromRGB(240,240,240); search.PlaceholderText="Name, event or @15000 for tick"; search.Text=""; search.ClearTextOnFocus=false; search.TextSize=13; search.Parent=panel
local find=button(panel,"Search",410,4,76,26)
attachTip(find,"Search Chronicle","Filter by resident name, keyword, or @tick (e.g. @15000).")
local records=button(panel,"Records",490,4,84,26); local recordsMode=false; local biographiesMode=false; local decisionsMode=false
attachTip(records,"Cycle Record Mode","Cycles between Events, Archive Records, People Biographies, and Decisions.")
local function historyMode() return decisionsMode and "decisionPage" or biographiesMode and "biographyPage" or recordsMode and "recordsPage" or "chroniclePage" end
local list=Instance.new("ScrollingFrame"); list.Position=UDim2.fromOffset(6,67); list.Size=UDim2.new(1,-12,1,-225); list.BackgroundTransparency=1; list.ScrollBarThickness=6; list.CanvasSize=UDim2.new(); list.AutomaticCanvasSize=Enum.AutomaticSize.Y; list.Parent=panel
local layout=Instance.new("UIListLayout"); layout.Padding=UDim.new(0,3); layout.SortOrder=Enum.SortOrder.LayoutOrder; layout.Parent=list
local detailScroll=Instance.new("ScrollingFrame"); detailScroll.Position=UDim2.new(0,8,1,-124);detailScroll.Size=UDim2.new(1,-16,0,120);detailScroll.BackgroundTransparency=1;detailScroll.ScrollBarThickness=5;detailScroll.CanvasSize=UDim2.new();detailScroll.AutomaticCanvasSize=Enum.AutomaticSize.Y;detailScroll.Parent=panel
local detail=Instance.new("TextBox"); detail.Size=UDim2.new(1,-9,0,0);detail.AutomaticSize=Enum.AutomaticSize.Y;detail.BackgroundTransparency=1; detail.TextColor3=Color3.fromRGB(220,220,220); detail.TextSize=13; detail.TextWrapped=true; detail.TextXAlignment=Enum.TextXAlignment.Left; detail.TextYAlignment=Enum.TextYAlignment.Top;detail.TextEditable=false;detail.ClearTextOnFocus=false;detail.MultiLine=true; detail.Text="Observer mode required. Select a recorded event to focus its location."; detail.Parent=detailScroll
local before,filter,lastPage=nil,"",nil
local requestId,lastSent,focusRequestId=0,-100,0
local pending,queued=false,false
local selectedRow=nil
local function authorized()
 return player:GetAttribute("HeelKawnObserverMode")==true and (game:GetService("RunService"):IsStudio() or (game.CreatorType==Enum.CreatorType.User and player.UserId==game.CreatorId))
end
local function send()
 if not authorized() then pending=false; return end
 lastSent=os.clock(); pending=true; actions:FireServer(historyMode(),before,filter,requestId)
end
local function request(cursor)
 if not authorized() then detail.Text="Creator Observer Mode required to read factual history."; return end
 before=cursor; requestId+=1; pending=true
 if queued then return end
 local delayFor=math.max(0,.65-(os.clock()-lastSent))
 if delayFor==0 then send() else queued=true; task.delay(delayFor,function() queued=false; send() end) end
end
local function selectedDetail(r)
 local message=r.detail or r.text or "Recorded event"
 if r.said then message=r.actor..": "..r.said..((r.reply and r.other~="") and ("\n"..r.other..": "..r.reply) or "") end
 return message..(type(r.participants)=="table" and #r.participants>0 and ("\nAttendees: "..table.concat(r.participants,", ")) or "")..((r.outcome and r.outcome~="") and "\nOutcome: "..r.outcome or "")..(r.attempt and ("\nEvent / meeting ID: "..r.attempt) or "")
end
local placeButton=button(panel,"Recorded place",6,0,137,26);placeButton.Position=UDim2.new(0,6,1,-154)
local personButton=button(panel,"Current actor",149,0,136,26);personButton.Position=UDim2.new(0,149,1,-154)
local otherButton=button(panel,"Other participant",291,0,140,26);otherButton.Position=UDim2.new(0,291,1,-154)
local meetingButton=button(panel,"Related events",437,0,137,26);meetingButton.Position=UDim2.new(0,437,1,-154)
attachTip(placeButton,"Recorded Place","Fly the Observer camera to where this event happened.")
attachTip(personButton,"Current Actor","Fly the Observer camera to the main resident's current location.")
attachTip(otherButton,"Other Participant","Fly the Observer camera to the other person involved in this event.")
attachTip(meetingButton,"Related Events / Minutes","Show connected events with the same ID, or open Full Minutes for a meeting.")
local function focusRecorded(r)
 if not r or not authorized() then return end
 local q=r.position;local event=player.PlayerGui:FindFirstChild("HeelKawnChronicleFocus")
 if q and type(q.x)=="number" and type(q.y)=="number" and type(q.z)=="number" and event then event:Fire(Vector3.new(q.x,q.y,q.z));detail.Text=selectedDetail(r).."\nRecorded location requested." else detail.Text=selectedDetail(r).."\nNo available recorded location." end
end
local function focusPerson(identity)
 local r=selectedRow
 if not r or not authorized() then return end
 if type(identity)~="string" or identity=="" then detail.Text=selectedDetail(r).."\nNo stable identity for this participant.";return end
 focusRequestId+=1;local wanted=focusRequestId;local connection
 connection=civ.OnClientEvent:Connect(function(data)
  if type(data)~="table" or data.type~="chronicleFocus" or data.requestId~=wanted then return end
  connection:Disconnect();connection=nil
  if wanted~=focusRequestId or selectedRow~=r or not authorized() then return end
  local p=data.position;local event=player.PlayerGui:FindFirstChild("HeelKawnChronicleFocus")
  if data.available==true and type(p)=="table" and type(p.x)=="number" and type(p.y)=="number" and type(p.z)=="number" and event then
   event:Fire(Vector3.new(p.x,p.y,p.z),"Current participant: "..tostring(data.name));detail.Text=selectedDetail(r).."\nCurrent participant focused: "..tostring(data.name)
  else detail.Text=selectedDetail(r).."\nParticipant unavailable; use Recorded place." end
 end)
 actions:FireServer("chronicleFocus",identity,wanted)
 task.delay(2,function() if connection then connection:Disconnect();connection=nil;if wanted==focusRequestId and selectedRow==r and authorized() then detail.Text=selectedDetail(r).."\nNo current participant response; retry or use Recorded place." end end end)
end
local function selectRow(r)
 if not authorized() then return end
 focusRequestId+=1;selectedRow=r;detailScroll.CanvasPosition=Vector2.zero
 meetingButton.Text=r.category=="meeting" and "Full minutes" or "Related events"
 detail.Text=selectedDetail(r);focusRecorded(r)
end
placeButton.Activated:Connect(function() focusRequestId+=1;focusRecorded(selectedRow) end)
personButton.Activated:Connect(function() if selectedRow then focusPerson(selectedRow.actorIdentity) end end)
otherButton.Activated:Connect(function() if selectedRow then focusPerson(selectedRow.otherIdentity) end end)
meetingButton.Activated:Connect(function()
	local r=selectedRow
	if not r or not authorized() then return end
	if type(r.attempt)~="string" or #r.attempt>79 then detail.Text=selectedDetail(r).."\nNo searchable event identifier.";return end
	recordsMode=false;biographiesMode=false;decisionsMode=false;records.Text="Records";filter="="..r.attempt;search.Text=filter;lastPage=nil;request(nil)
end)
local close=button(frame,"X",4,2,28,26); close.Activated:Connect(function() frame.Visible=false end)
local function canShowNotice()
 local core=gui.Parent:FindFirstChild("HeelKawnPlayerUI")
 return not core or (core:GetAttribute("InterfaceShowNotices")~=false and not core:GetAttribute("InterfaceModal"))
end
local notice=button(gui,"",0,0,620,60); notice.Name="ChronicleLatestEvent"; notice.AnchorPoint=Vector2.new(0.5,1); notice.Position=UDim2.new(.5,0,1,-80); notice.Visible=false; notice.TextTruncate=Enum.TextTruncate.None;notice.TextWrapped=true;notice.TextSize=15;notice.TextYAlignment=Enum.TextYAlignment.Center;notice.TextXAlignment=Enum.TextXAlignment.Center
-- Living feed: chronological WorldBox-style notices for ordinary and significant events.
local dock=Instance.new("Frame")
dock.Name="EventDock";dock.Visible=false;dock.BackgroundColor3=Color3.fromRGB(16,37,36)
dock.BackgroundTransparency=.09;dock.BorderSizePixel=0;dock.Parent=gui
Instance.new("UICorner",dock).CornerRadius=UDim.new(0,10)
local rim=Instance.new("UIStroke",dock);rim.Color=Color3.fromRGB(174,150,94);rim.Transparency=.48
local feed=Instance.new("ScrollingFrame")
feed.Name="LivingFeed";feed.Position=UDim2.fromOffset(5,32);feed.Size=UDim2.new(1,-10,1,-37)
feed.BackgroundTransparency=1;feed.ScrollBarThickness=3;feed.CanvasSize=UDim2.new()
feed.AutomaticCanvasSize=Enum.AutomaticSize.Y;feed.ScrollingDirection=Enum.ScrollingDirection.Y
feed.BorderSizePixel=0;feed.Parent=dock
local feedLayout=Instance.new("UIListLayout",feed)
feedLayout.Padding=UDim.new(0,3);feedLayout.SortOrder=Enum.SortOrder.LayoutOrder
local feedHead=Instance.new("TextLabel",dock)
feedHead.Position=UDim2.fromOffset(10,0);feedHead.Size=UDim2.new(1,-141,0,32)
feedHead.BackgroundTransparency=1;feedHead.TextColor3=Color3.fromRGB(241,206,137)
feedHead.TextSize=12;feedHead.Font=Enum.Font.GothamBold;feedHead.TextXAlignment=Enum.TextXAlignment.Left
feedHead.Text="WORLD EVENTS"
local side=button(dock,"Left",0,3,44,25);side.Position=UDim2.new(1,-128,0,3)
local less=button(dock,"-",0,3,34,25);less.Position=UDim2.new(1,-80,0,3)
local moreRows=button(dock,"+",0,3,36,25);moreRows.Position=UDim2.new(1,-42,0,3)
local right=true
local count=2
local function fitDock()
 local size=gui.AbsoluteSize
 local n=math.min(count,math.max(1,math.floor((size.Y-230)/47)))
 dock.Size=UDim2.fromOffset(math.min(math.max(245,size.X*.215),338,size.X-16),n==0 and 32 or 37+n*47)
 dock.AnchorPoint=Vector2.new(right and 1 or 0,.5)
 dock.Position=UDim2.new(right and 1 or 0,right and -12 or 12,.57,0)
 feed.Visible=n>0;side.Text=right and "Left" or "Right"
end
side.Activated:Connect(function()right=not right;fitDock()end)
less.Activated:Connect(function()count=math.max(0,count-1);fitDock()end)
moreRows.Activated:Connect(function()count=math.min(6,count+1);fitDock()end)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitDock);fitDock()
local feedRows={}
local lastMeeting=0
local function openEventRow(r)
	if not r or not authorized() then return end
	recordsMode=false;biographiesMode=false;decisionsMode=false; records.Text="Records"
	panel.Visible=true;scroll.Visible=false;mode.Text="Raw log"
	frame.Visible=true;notice.Visible=false;dock.Visible=false;lastPage=nil
	if r.category=="meeting" and type(r.attempt)=="string" and #r.attempt<=79 then
		filter="="..r.attempt; search.Text=filter
	else filter=""; search.Text="" end
	request(nil)
	selectRow(r)
end
local inspectHistory=Instance.new("BindableEvent")
inspectHistory.Name="InspectHistory";inspectHistory.Parent=gui
inspectHistory.Event:Connect(function(key,decisions)
 if not authorized() or type(key)~="string" or #key==0 or #key>79 then return end
 recordsMode=false;biographiesMode=false;decisionsMode=decisions==true
 panel.Visible=true;scroll.Visible=false;mode.Text="Raw log";records.Text="Records"
 frame.Visible=true;notice.Visible=false;dock.Visible=false
 lastPage=nil;selectedRow=nil;focusRequestId+=1
 filter="#"..key;search.Text=filter;list.CanvasPosition=Vector2.zero
 detail.Text="Loading records for this resident..."
 request(nil)
end)
local latestEvent,noticeEvent=nil,nil
notice.Activated:Connect(function()
	if not authorized() then return end
	local r=noticeEvent or (feedRows[1] and feedRows[1].rowData)
	openEventRow(r)
end)
local lastFeedId=nil
local function rebuildFeed(data)
 if lastFeedId==data.nextId then return end
 lastFeedId=data.nextId
	for _,child in ipairs(feed:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
	feedRows={}
	local rows=table.clone(data.rows or {})
 if noticeEvent and noticeEvent.category=="meeting" then
  local found=false
  for i=1,math.min(8,#rows) do if rows[i].id==noticeEvent.id then found=true end end
  if not found then table.insert(rows,1,noticeEvent) end
 end
	for index=1,math.min(8,#rows) do
		local r=rows[index]
  local row=Instance.new("TextButton")
  row.Size=UDim2.new(1,-4,0,44);row.BackgroundColor3=Color3.fromRGB(32,59,54)
  row.Text="";row.LayoutOrder=index;row.Parent=feed
  Instance.new("UICorner",row).CornerRadius=UDim.new(0,6)
  local tag=Instance.new("TextLabel",row)
  tag.Position=UDim2.fromOffset(8,1);tag.Size=UDim2.new(1,-16,0,16)
  tag.BackgroundTransparency=1;tag.TextColor3=Color3.fromRGB(225,194,124)
  tag.TextSize=10;tag.Font=Enum.Font.GothamBold;tag.TextXAlignment=Enum.TextXAlignment.Left
  tag.Text=string.upper(tostring(r.category or "event")).."    /    "..tostring(r.tick)
  local body=Instance.new("TextLabel",row)
  body.Position=UDim2.fromOffset(8,16);body.Size=UDim2.new(1,-16,0,27)
  body.BackgroundTransparency=1;body.TextColor3=Color3.fromRGB(235,239,219);body.TextSize=11
  body.Font=Enum.Font.Gotham;body.TextWrapped=true;body.TextTruncate=Enum.TextTruncate.AtEnd
  body.TextXAlignment=Enum.TextXAlignment.Left
  local text=tostring(r.text or "")
  body.Text=text:match("^.- | .- | (.+)$") or text
		row.Activated:Connect(function() openEventRow(r) end)
		feedRows[#feedRows+1]={row=row,rowData=r,meeting=r.category=="meeting"}
		if r.category=="meeting" and r.id>lastMeeting then
			lastMeeting=r.id
			task.spawn(function() for i=1,4 do row.BackgroundColor3=Color3.fromRGB(70,50,20); task.wait(.12); row.BackgroundColor3=Color3.fromRGB(32,59,54); task.wait(.12) end end)
		end
	end
	feedHead.Text="WORLD EVENTS"
end
mode.Activated:Connect(function()
 panel.Visible=not panel.Visible; scroll.Visible=not panel.Visible; mode.Text=panel.Visible and "Raw log" or "History"
 if panel.Visible then request(nil) else content.Text=table.concat(lines,"\n"):sub(-90000); header.Text="RAW LOG: "..#lines.." retained lines" end
end)
records.Activated:Connect(function()
 if decisionsMode then decisionsMode=false;recordsMode=false;biographiesMode=false
 elseif biographiesMode then biographiesMode=false;decisionsMode=true
 elseif recordsMode then recordsMode=false;biographiesMode=true
 else recordsMode=true end
 records.Text=decisionsMode and "Events" or biographiesMode and "Decisions" or recordsMode and "People" or "Records"
 selectedRow=nil;focusRequestId+=1;detail.Text="Select a retained record.";lastPage=nil
 for _,child in ipairs(list:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end;request(nil)
end)
local tabTips={
 ["All events"]="Show all retained world events in chronological order.",
 ["Meetings"]="Filter to council and village meetings. Select one to read Full Minutes.",
 ["Speech"]="Filter to resident conversations, reports, and spoken exchanges.",
 ["Decisions"]="Filter to resident choice reviews, goals, and decision reasoning.",
 ["People"]="Browse individual resident biographies and life histories."
}
for index,name in ipairs({"All events","Meetings","Speech","Decisions","People"}) do
 local tab=button(panel,name,6+(index-1)*114,35,110,26)
 attachTip(tab,name,tabTips[name])
 tab.Activated:Connect(function()
  if not authorized() then return end
  recordsMode=false;decisionsMode=index==4;biographiesMode=index==5
  records.Text=decisionsMode and "Events" or biographiesMode and "Decisions" or "Records"
  filter=index==2 and "!meeting" or index==3 and "!talk" or ""
  search.Text=filter;lastPage=nil;selectedRow=nil;focusRequestId+=1
  detail.Text=index==2 and "Select a meeting, then Full minutes to read contributions and the outcome." or "Select a record."
  list.CanvasPosition=Vector2.zero;request(nil)
 end)
end
latest.Activated:Connect(function() request(nil) end)
older.Activated:Connect(function() if not pending and lastPage and lastPage.more and #lastPage.rows>0 then request(lastPage.rows[#lastPage.rows].id) end end)
find.Activated:Connect(function() filter=string.sub(search.Text,1,80); request(nil) end)
search.FocusLost:Connect(function(enter) if enter then filter=string.sub(search.Text,1,80); request(nil) end end)
local function meetingMinutes(data)
 local lines={}
 local people,seen={},{}
 local function attendee(name)
  if type(name)=="string" and name~="" and not seen[name] then
   seen[name]=true;table.insert(people,name)
  end
 end
 local result
 for i=#data.rows,1,-1 do
  local row=data.rows[i]
  for _,name in ipairs(row.participants or {}) do attendee(name) end
  if row.said or row.reply then attendee(row.actor);attendee(row.other) end
  local prefix="Tick "..tostring(row.tick).."  /  "
  if row.said then
   table.insert(lines,prefix..(row.actor or "Speaker").."\n"..row.said)
   if row.reply then table.insert(lines,prefix..(row.other or "Reply").."\n"..row.reply) end
  else
   table.insert(lines,prefix..(row.detail or row.text or "Record"))
  end
  if row.kind=="village_meeting_end" or row.kind=="social_conversation" then result=row.outcome or row.detail end
  if row.outcome and row.outcome~="" and row.outcome~=row.detail then table.insert(lines,row.outcome) end
 end
 local intro={"MEETING MINUTES"}
 if #people>0 then table.insert(intro,"Present  /  "..table.concat(people,", ")) end
 if result then table.insert(intro,"Recorded result  /  "..result)
 elseif data.before then table.insert(intro,"Use Latest for the most recent records.")
 else table.insert(intro,"No closing record on this page.") end
 if data.more then table.insert(intro,"Older opens the preceding contributions.") end
 detail.Text=table.concat(intro,"\n").."\n\n"..table.concat(lines,"\n\n")
end
local function render(data)
 if not biographiesMode and lastPage and lastPage.type==data.type and lastPage.nextId==data.nextId and lastPage.before==data.before and lastPage.search==data.search then return end
 if not lastPage or lastPage.search~=data.search or lastPage.before~=data.before then
  detailScroll.CanvasPosition=Vector2.zero;list.CanvasPosition=Vector2.zero
 end
 lastPage=data; header.Text=decisionsMode and ("OBSERVED DECISIONS | "..data.retained.." retained") or biographiesMode and ("HEELKAWNIAN PEOPLE | "..data.retained.." biographies") or recordsMode and ("HEELKAWNIAN RECORDS | "..data.retained.."/"..data.capacity.." | omitted "..data.omitted) or ("CHRONICLE | "..tostring(data.retained).." retained | "..tostring(data.evicted or 0).." older omitted")
 for _,child in ipairs(list:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
 for index,row in ipairs(data.rows or {}) do
  local r=row; local b=button(list,"",0,0,1,45); b.LayoutOrder=filter:sub(1,1)=="=" and -index or index; b.Size=UDim2.new(1,-8,0,biographiesMode and 130 or recordsMode and 72 or 45); b.TextWrapped=true; b.TextXAlignment=Enum.TextXAlignment.Left
  local state=r.success==true and "Completed" or r.success==false and "Ended / failed" or "Recorded"
  b.Text="Tick "..tostring(r.tick).." | "..tostring(r.category or "event").." / "..state.." | "..r.text
  b.Activated:Connect(function() selectRow(r)
  end)
 end
 if #data.rows==0 then detail.Text="No matching retained events."
 elseif filter:sub(1,1)=="=" and data.rows[1].category=="meeting" then
  meetingMinutes(data)
 elseif filter:sub(1,1)=="#" then
  detail.Text="Select a record above to inspect this resident's history."
 end
 older.Active=data.more==true; older.AutoButtonColor=data.more==true
end
civ.OnClientEvent:Connect(function(data)
 if not pending or type(data)~="table" or data.type~=historyMode() or not authorized() or data.requestId~=requestId or data.before~=before or data.search~=filter then return end
 pending=false
	if data.type=="chroniclePage" and before==nil and filter=="" then
		local r=data.rows and data.rows[1]
		if r and (not latestEvent or r.id>latestEvent.id) then
			local previous=latestEvent and latestEvent.id or 0
			local preferred=r
			for _,row in ipairs(data.rows) do if row.id>previous and row.category=="meeting" then preferred=row;break end end
			local message=preferred.text or "Recorded event";local cut=utf8.offset(message,150)
			latestEvent=r;noticeEvent=preferred;notice.Text="Tick "..tostring(preferred.tick).." | "..(cut and message:sub(1,cut-1).." ... (click for full event)" or message)
		end
		rebuildFeed(data)
		dock.Visible=not frame.Visible and authorized() and canShowNotice()
	end
 if panel.Visible and frame.Visible then render(data) end
end)
scroll.Visible=false; header.Text="LIVING CHRONICLE"; local function toggle() frame.Visible=not frame.Visible; dock.Visible=false;notice.Visible=false; if frame.Visible then if panel.Visible then request(nil) else content.Text=table.concat(lines,"\n"):sub(-90000) end end end
btn.Activated:Connect(toggle)
task.spawn(function() local nav=gui.Parent:WaitForChild("HeelKawnUINavigation",60);if nav then nav.Event:Connect(function(command) if command=="Chronicle" then toggle() end end) end end)
player:GetAttributeChangedSignal("HeelKawnObserverMode"):Connect(function() if not authorized() then requestId+=1; pending=false; focusRequestId+=1;selectedRow=nil;notice.Visible=false;dock.Visible=false;feedRows={};lastMeeting=0;lastFeedId=nil;for _,v in ipairs(feed:GetChildren()) do if v:IsA("TextButton") then v:Destroy() end end;latestEvent=nil;noticeEvent=nil;lastPage=nil;lines={};content.Text=""; for _,child in ipairs(list:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end; detail.Text="Enter Observer Mode to read factual history." elseif frame.Visible and panel.Visible then request(nil) end end)
task.spawn(function()
	while gui.Parent do
		task.wait(3)
		if frame.Visible or not canShowNotice() then dock.Visible=false elseif authorized() and not frame.Visible then dock.Visible=true end
		if not authorized() then dock.Visible=false
  elseif frame.Visible and panel.Visible then
   if pending then
    if not queued and os.clock()-lastSent>=3 then send() end
   elseif before==nil then request(before) end
  elseif not frame.Visible then
   if pending and before==nil and filter=="" and historyMode()=="chroniclePage" then
    if not queued and os.clock()-lastSent>=3 then send() end
   else recordsMode=false;biographiesMode=false;decisionsMode=false;records.Text="Records";filter="";search.Text="";request(nil) end
  end
 end
end)