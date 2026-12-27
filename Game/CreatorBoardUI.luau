-- Private Studio Creator reader. No client can submit a letter.
local Players=game:GetService('Players')
local ReplicatedStorage=game:GetService('ReplicatedStorage')
local player=Players.LocalPlayer
if not game:GetService('RunService'):IsStudio() then return end
local actions=ReplicatedStorage:WaitForChild('HeelKawnPlayerAction')
local civ=ReplicatedStorage:WaitForChild('HeelKawnCivData')
local gui=Instance.new('ScreenGui');gui.Name='HeelKawnCreatorBoard';gui.ResetOnSpawn=false;gui.DisplayOrder=22;gui.Parent=player:WaitForChild('PlayerGui')
local TextService=game:GetService('TextService')
local gold=Color3.fromRGB(230,201,137);local pale=Color3.fromRGB(235,232,220);local dark=Color3.fromRGB(25,29,28)
local function rounded(node,radius)
 local c=Instance.new('UICorner');c.CornerRadius=UDim.new(0,radius);c.Parent=node
end
local function button(parent,txt,pos,size)
 local b=Instance.new('TextButton');b.Text=txt;b.Position=pos;b.Size=size;b.BackgroundColor3=Color3.fromRGB(43,49,45);b.TextColor3=gold;b.Font=Enum.Font.GothamMedium;b.TextSize=14;b.TextWrapped=true;b.BorderSizePixel=0;b.Parent=parent;rounded(b,5);return b
end
local function label(parent,txt,pos,size)
 local l=Instance.new('TextLabel');l.Text=txt;l.Position=pos;l.Size=size;l.BackgroundTransparency=1;l.TextColor3=pale;l.Font=Enum.Font.Gotham;l.TextSize=14;l.TextWrapped=true;l.Parent=parent;return l
end
local open=button(gui,'Creator\'s Board',UDim2.new(0,10,1,-70),UDim2.fromOffset(126,28))
open.Name='CreatorBoardToggle'
local frame=Instance.new('Frame');frame.Name='CreatorBoardWindow';frame:SetAttribute('ReaderRevision','HK253-storage-reader');frame.Active=true;frame.AnchorPoint=Vector2.new(.5,.5);frame.Position=UDim2.fromScale(.5,.5);frame.Size=UDim2.fromScale(.62,.64);frame.BackgroundColor3=dark;frame.BorderColor3=gold;frame.Visible=false;frame.Parent=gui
rounded(frame,8);frame.BorderSizePixel=0
local outline=Instance.new('UIStroke');outline.Color=gold;outline.Transparency=.65;outline.Thickness=1;outline.Parent=frame
local constraint=Instance.new('UISizeConstraint');constraint.MaxSize=Vector2.new(1400,900);constraint.Parent=frame
local title=label(frame,'CREATOR\'S BOARD',UDim2.fromOffset(12,6),UDim2.new(1,-64,0,28));title.TextColor3=gold;title.TextSize=18;title.TextXAlignment=Enum.TextXAlignment.Left
local close=button(frame,'X',UDim2.new(1,-42,0,8),UDim2.fromOffset(32,32))
local status=label(frame,'Waiting for world...',UDim2.fromOffset(12,38),UDim2.new(1,-24,0,34));status.TextXAlignment=Enum.TextXAlignment.Left
local latest=button(frame,'Refresh',UDim2.new(0,10,0,110),UDim2.new(.24,-14,0,30));local older=button(frame,'Older',UDim2.new(.24,4,0,110),UDim2.new(.20,-8,0,30))
local function readerPane(name,pos,size)
 local f=Instance.new('ScrollingFrame');f.Name=name;f.Position=pos;f.Size=size;f.BackgroundColor3=Color3.fromRGB(19,22,21);f.BorderSizePixel=0;f.ScrollBarThickness=8;f.ScrollBarImageColor3=Color3.fromRGB(152,169,157);f.AutomaticCanvasSize=Enum.AutomaticSize.None;f.CanvasSize=UDim2.fromOffset(0,0);f.ScrollingDirection=Enum.ScrollingDirection.Y;f.ScrollingEnabled=true;f.Active=true;f.ClipsDescendants=true;f.Parent=frame;rounded(f,6);return f
end
local list=readerPane('ReportList',UDim2.fromOffset(10,148),UDim2.new(.32,-14,1,-184))
local layout=Instance.new('UIListLayout');layout.Padding=UDim.new(0,5);layout.SortOrder=Enum.SortOrder.LayoutOrder;layout.Parent=list
local scroll=readerPane('ReportReader',UDim2.new(.32,4,0,148),UDim2.new(.68,-14,1,-184))
local body=label(scroll,'No letters selected.',UDim2.fromOffset(10,10),UDim2.new(1,-30,0,24));body.Name='ReportText';body.Active=false;body.TextXAlignment=Enum.TextXAlignment.Left;body.TextYAlignment=Enum.TextYAlignment.Top;body.TextSize=20
-- Normal reading uses a non-editable label, not a focus-capturing text box.
-- Select mode retains the previous ability to copy the original evidence.
local copyBody=Instance.new('TextBox');copyBody.Name='SelectableReport';copyBody.BackgroundTransparency=1;copyBody.TextColor3=pale;copyBody.Font=body.Font;copyBody.TextXAlignment=body.TextXAlignment;copyBody.TextYAlignment=body.TextYAlignment;copyBody.TextWrapped=true;copyBody.MultiLine=true;copyBody.TextEditable=true;copyBody.Active=true;copyBody.ClearTextOnFocus=false;copyBody.Visible=false;copyBody.Parent=scroll
local selecting=false
local selectButton=button(frame,'Select all',UDim2.new(0,10,1,-30),UDim2.fromOffset(100,24));selectButton.TextSize=12
local hint=label(frame,'Scroll either pane',UDim2.new(0,116,1,-30),UDim2.new(1,-154,0,24));hint.TextSize=12;hint.TextColor3=Color3.fromRGB(164,178,167);hint.TextXAlignment=Enum.TextXAlignment.Left
local function canvasHeight(measured,padding,viewport)
 return math.max(viewport,math.ceil(measured)+padding)
end
local function clampScroll(y,content,viewport)
 return math.clamp(y,0,math.max(0,content-viewport))
end
local function measureReader()
 if scroll.AbsoluteSize.X<=30 then return end
 local width=scroll.AbsoluteSize.X-30
 local oldY=scroll.CanvasPosition.Y
 local extent=TextService:GetTextSize(body.Text,body.TextSize,body.Font,Vector2.new(width,1000000))
 local height=math.max(body.TextSize+4,math.ceil(extent.Y)+8)
 body.Size=UDim2.fromOffset(width,height)
 copyBody.Position=body.Position;copyBody.Size=body.Size;copyBody.TextSize=body.TextSize
 if copyBody.Text~=body.Text then copyBody.Text=body.Text end
 local canvas=canvasHeight(height,24,scroll.AbsoluteWindowSize.Y)
 scroll.CanvasSize=UDim2.fromOffset(0,canvas)
 scroll.CanvasPosition=Vector2.new(0,clampScroll(oldY,canvas,scroll.AbsoluteWindowSize.Y))
end
local rebuildingList=false
local function measureList()
 if rebuildingList then return end
 local measured,count=0,0
 for _,c in ipairs(list:GetChildren()) do if c:IsA('TextButton') then measured=measured+c.Size.Y.Offset;count=count+1 end end
 measured=measured+math.max(0,count-1)*layout.Padding.Offset
 local canvas=canvasHeight(measured,8,list.AbsoluteWindowSize.Y)
 local oldY=list.CanvasPosition.Y
 list.CanvasSize=UDim2.fromOffset(0,canvas)
 list.CanvasPosition=Vector2.new(0,clampScroll(oldY,canvas,list.AbsoluteWindowSize.Y))
end
body:GetPropertyChangedSignal('Text'):Connect(measureReader)
body:GetPropertyChangedSignal('TextSize'):Connect(measureReader)
scroll:GetPropertyChangedSignal('AbsoluteSize'):Connect(measureReader)
layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(measureList)
list:GetPropertyChangedSignal('AbsoluteSize'):Connect(measureList)
selectButton.Activated:Connect(function()
 selecting=not selecting;body.Visible=not selecting;copyBody.Visible=selecting
 selectButton.Text=selecting and 'Read mode' or 'Select all'
 hint.Text=selecting and 'Ctrl+C copies selected text' or 'Scroll either pane'
 if selecting then
  copyBody.Text=body.Text
  copyBody:CaptureFocus()
  task.defer(function()
   if selecting and copyBody:IsFocused() then copyBody.CursorPosition=#copyBody.Text+1;copyBody.SelectionStart=1 end
  end)
 else copyBody:ReleaseFocus();copyBody.Text=body.Text end
end)
measureReader();measureList()
local village="founding"
local mode="advice"
local nextBefore,selected,pageBefore,selectedTopic;local requestId=0;local last=0;local pending=false
local function request(before)
 if pending or os.clock()-last<.6 then return end
 last=os.clock();pending=true;requestId=requestId+1;local id=requestId;pageBefore=before
 actions:FireServer('creatorBoardPage',before,id,village,mode)
 task.delay(5,function() if requestId==id and pending then pending=false;status.Text='No server reply. Refresh to retry.' end end)
end
local evidenceButton=button(frame,'Show evidence',UDim2.new(.44,4,0,110),UDim2.new(.30,-8,0,30))
local selectedRow,showEvidence
local adviceButton=button(frame,'Development advice',UDim2.new(0,10,0,76),UDim2.new(.38,-14,0,30))
local reportsButton=button(frame,'Dispatches',UDim2.new(.38,4,0,76),UDim2.new(.31,-8,0,30))
local logButton=button(frame,'Action log',UDim2.new(.69,4,0,76),UDim2.new(.31,-14,0,30))
local smaller=button(frame,'A-',UDim2.new(.74,4,0,110),UDim2.new(.13,-8,0,30))
local larger=button(frame,'A+',UDim2.new(.87,4,0,110),UDim2.new(.13,-14,0,30))
local manual=workspace:GetAttribute('HeelKawnBoardManualDisabled')~=true
local readingSize=manual and 20 or 34
local function applyReadingSize()
 body.TextSize=readingSize
 for _,c in ipairs(list:GetChildren()) do if c:IsA('TextButton') then c.TextSize=math.clamp(math.floor(readingSize*.70),13,22);c.Size=UDim2.new(1,-12,0,math.max(46,c.TextSize*2+12)) end end
 measureReader();measureList()
end
smaller.Activated:Connect(function()readingSize=math.max(manual and 16 or 24,readingSize-2);applyReadingSize() end)
larger.Activated:Connect(function()readingSize=math.min(manual and 48 or 46,readingSize+2);applyReadingSize() end)
-- Board-only window controls; the global launcher continues to own visibility.
local function clampWindow(x,y,w,h,vw,vh)
 local aw,ah=math.max(1,vw-16),math.max(1,vh-16)
 w=math.clamp(w,math.min(460,aw),aw);h=math.clamp(h,math.min(300,ah),ah)
 return math.clamp(x,8,math.max(8,vw-w-8)),math.clamp(y,8,math.max(8,vh-h-8)),w,h
end
if manual then
 frame:SetAttribute('ManualBoardLayout',true)
 frame.AnchorPoint=Vector2.new(0,0);constraint.MaxSize=Vector2.new(10000,10000)
 title.Size=UDim2.new(1,-146,0,28);title.Active=true
 local reset=button(frame,'Reset',UDim2.new(1,-119,0,8),UDim2.fromOffset(72,32));reset.TextSize=14
 local grip=button(frame,'◢',UDim2.new(1,-30,1,-28),UDim2.fromOffset(28,26));grip.TextSize=22;grip.ZIndex=5
 -- Reserve a footer so the handle never covers readable text or the scrollbar.
 list.Size=UDim2.new(.32,-14,1,-184);scroll.Size=UDim2.new(.68,-14,1,-184)
 local inputService=game:GetService('UserInputService')
 local x,y,w,h;local drag;local view=gui.AbsoluteSize
 local function apply()
  local v=gui.AbsoluteSize;if v.X<1 or v.Y<1 then return end
  x,y,w,h=clampWindow(x,y,w,h,v.X,v.Y)
  frame.Position=UDim2.fromOffset(x,y);frame.Size=UDim2.fromOffset(w,h)
 end
 local function defaultWindow()
  local v=gui.AbsoluteSize;if v.X<1 or v.Y<1 then return end
  w=math.min(720,v.X*.60);h=math.min(480,v.Y*.60);x=(v.X-w)/2;y=(v.Y-h)/2;apply()
 end
 local function begin(input,kind)
  if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
  if not x then defaultWindow() end;if not x then return end
  drag={kind=kind,input=input,origin=input.Position,x=x,y=y,w=w,h=h}
 end
 title.InputBegan:Connect(function(input)begin(input,'move')end)
 grip.InputBegan:Connect(function(input)begin(input,'size')end)
 inputService.InputChanged:Connect(function(input)
  if not drag then return end
  if not frame.Visible then drag=nil;return end
  if input~=drag.input and not (drag.input.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement) then return end
  local dx,dy=input.Position.X-drag.origin.X,input.Position.Y-drag.origin.Y
  if drag.kind=='move' then x,y=drag.x+dx,drag.y+dy else
   local v=gui.AbsoluteSize;w=math.min(drag.w+dx,v.X-drag.x-8);h=math.min(drag.h+dy,v.Y-drag.y-8)
  end
  apply()
 end)
 inputService.InputEnded:Connect(function(input)if drag and input==drag.input then drag=nil end end)
 reset.Activated:Connect(function()drag=nil;defaultWindow()end)
 gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()drag=nil;if x then apply() else defaultWindow() end end)
 frame:GetPropertyChangedSignal('Visible'):Connect(function()drag=nil;if frame.Visible then if x then apply() else defaultWindow() end end end)
 defaultWindow()
end

applyReadingSize()
local function markMode()
 for _,pair in ipairs({{adviceButton,'advice'},{reportsButton,'letters'},{logButton,'proposals'}}) do pair[1].BackgroundColor3=pair[2]==mode and Color3.fromRGB(72,99,81) or Color3.fromRGB(43,49,45) end
end
local function setMode(m)
 if mode==m then return end
 mode=m;markMode();selected=nil;selectedTopic=nil;selectedRow=nil;nextBefore=nil;pending=false;requestId=requestId+1;body.Text='Loading...';list.CanvasPosition=Vector2.new(0,0);scroll.CanvasPosition=Vector2.new(0,0)
 for _,c in ipairs(list:GetChildren()) do if c:IsA('TextButton') then c:Destroy() end end
 -- Server shares a half-second page rate limit. Defer safely across rapid tab changes.
 local generation=requestId
 task.delay(math.max(.05,.65-(os.clock()-last)),function() if requestId==generation and frame.Visible then request(nil) end end)
end
adviceButton.Activated:Connect(function()setMode('advice')end)
reportsButton.Activated:Connect(function()setMode('letters')end)
logButton.Activated:Connect(function()setMode('proposals')end)
markMode()
local function topicLabel(topic)
 if topic=='unclassified' then return 'Unclassified advice' elseif topic=='meeting' then return 'Village meetings' elseif topic=='observation' then return 'Routine observation' end
 return topic and (topic:sub(1,1):upper()..topic:sub(2)) or 'Report'
end
local function markSelection()
 for _,c in ipairs(list:GetChildren()) do if c:IsA('TextButton') then c.BackgroundColor3=c:GetAttribute('ReportId')==selected and Color3.fromRGB(63,87,71) or Color3.fromRGB(43,49,45) end end
end
local function evidenceSummary(e)
 if type(e)~='table' then return 'Recorded facts unavailable.' end
 local lines={'RECORDED FACTS (at observation tick; not live)'}
 local inv=e.ownInventory or {};local stored=e.storedInventory or {};local needs=e.needs or {}
 local function qty(v) return type(v)=='number' and tostring(v) or 'not recorded' end
 local function pct(v) return type(v)=='number' and tostring(math.floor(v*100+.5))..'%' or 'not recorded' end
 lines[#lines+1]='Food fullness '..pct(needs.hunger)..' | Energy '..pct(needs.energy)..' | Warmth '..pct(needs.warmth)
 if e.hall then
  local h=e.hall
  if h.family then
   local f=h.family
   lines[#lines+1]=f.stage.."   /   "..(f.partner and "Partner "..f.partner or "No partner").."   /   "..(f.childCount or #f.children).." children   /   "..f.lessons.." lessons"
   lines[#lines+1]=f.homes.." homes   /   "..f.terraces.." terraces   /   "..f.schools.." schools"
   if f.project then lines[#lines+1]=f.builder.." working on "..f.project.."   /   stage "..f.phase end
   if #f.traditions>0 then lines[#lines+1]="Customs   "..table.concat(f.traditions,", ") end
  end
  lines[#lines+1]=h.role.."   /   "..tostring(e.activity)
  lines[#lines+1]="Hall pantry "..qty(h.pantry).."  |  Salt "..qty(h.salt).."  |  Grove "..qty(h.grove).."  |  Garden "..qty(h.garden)
  lines[#lines+1]="Carrying "..qty(inv.food).." food and "..qty(inv.salt).." salt"
  for _,o in ipairs(h.contacts or {}) do
   lines[#lines+1]=o.name.."  |  opinion "..qty(o.opinion).."  |  "..(o.lastResult or "No personal visit yet")
  end
  for _,m in ipairs(h.memory or {}) do lines[#lines+1]="Tick "..m.tick.."  •  "..m.detail end
  return table.concat(lines,string.char(10))
 end
 lines[#lines+1]='Carried: Wood '..qty(inv.wood)..' | Stone '..qty(inv.stone)..' | Fiber '..qty(inv.fiber)..' | Food '..qty(inv.food)..' | Berries '..qty(inv.berries)
 lines[#lines+1]='Remembered own chest: Wood '..qty(stored.wood)..' | Stone '..qty(stored.stone)..' | Fiber '..qty(stored.fiber)..' (not verified live)'
 local costs=e.materialCosts or {};local kinds={};for k in pairs(costs) do kinds[#kinds+1]=k end;table.sort(kinds)
 for _,k in ipairs(kinds) do
  local cost=costs[k];local parts={};local keys={};for resource in pairs(cost) do keys[#keys+1]=resource end;table.sort(keys)
  for _,resource in ipairs(keys) do parts[#parts+1]=resource..' '..qty(inv[resource])..' carried + '..qty(stored[resource])..' stored / '..qty(cost[resource])..' required' end
  if #parts>0 then lines[#lines+1]=k..': '..table.concat(parts,', ') end
 end
 local shelter=type(e.projects)=='table' and e.projects.shelter
 local step=type(shelter)=='table' and shelter.currentConstruction
 if type(step)=='table' and step.observedTick==e.tick and type(step.component)=='string' and type(step.funded)=='boolean' then
  local missing={};local keys={};for k,n in pairs(step.deficit or {}) do if type(k)=='string' and type(n)=='number' and n>0 then keys[#keys+1]=k end end;table.sort(keys)
  for _,k in ipairs(keys) do missing[#missing+1]=k..' '..qty(step.deficit[k]) end
  if step.site then lines[#lines+1]=string.format("Planned position   %.1f, %.1f, %.1f",step.site.x,step.site.y,step.site.z) end
  local state=step.paid==true and 'previously paid; no new cost' or step.funded and 'carried materials sufficient' or ('carried deficit: '..(#missing>0 and table.concat(missing,', ') or 'not recorded'))
  lines[#lines+1]='Observed shelter step: '..step.component..' | '..state..' | access not established'
 end
 local hist=type(shelter)=='table' and shelter.lastMaterialFailure
 if type(hist)=='table' and type(hist.detail)=='string' then lines[#lines+1]='Historical material failure (tick '..qty(hist.tick)..'): '..hist.detail..' — not a current shortage finding.' end
 lines[#lines+1]='Remembered storage must be reached and retrieved. Shared supplies, kits, site and access are separate.' 
 local m=e.movement or {};if m.state or m.blocker then lines[#lines+1]='Movement: '..tostring(m.state or 'not recorded')..(m.blocker and (' — '..m.blocker) or '') end
 return table.concat(lines,'\n')
end
local function familiar(s)
 return s:match("^HeelKawnian%d+%s+(.+)$") or s:match("^Wanderer%d+%s+(.+)$") or s
end
local function show(r)
 selected=r.id;selectedRow=r;selectedTopic=r.issueTopic
 local meeting=r.evidence and r.evidence.meeting
 body.Text=(meeting and 'A letter from the council, in the hand of ' or 'A letter from ')..r.author..'\n\n'..r.text
 if r.civicPreference and showEvidence then body.Text="Council preference  /  "..r.civicPreference.."\n"..body.Text end
 if r.issueTopic and not meeting then body.Text='About '..topicLabel(r.issueTopic)..'\n\n'..body.Text elseif r.adviceTopic=='observation' then body.Text='ROUTINE OBSERVATION\n\n'..body.Text end
 if r.actionProposal then body.Text='ACTION PROPOSAL (not a command)\n'..tostring(r.proposalStatus)..'\n\n'..body.Text end
 if r.repeated then body.Text=body.Text..'\n\nRepeated advice; retained as a separate observation.' end
 if meeting then
  local council=r.village=="concord" and "High Council" or "Village council"
  local author=showEvidence and r.author or familiar(r.author)
  body.Text=council.."    ·    A letter from "..author.."\n\n"..r.text
  if r.ballot and showEvidence then
   body.Text=body.Text.."\n\nPriority vote    "..r.ballot.votes.." of "..r.ballot.total.."    ·    Chair    "..r.ballot.source
  end
  if r.question then body.Text=body.Text.."\n\n"..r.question end
  if r.project and r.origin~="Resident" then
   body.Text=body.Text.."\n\nVillage work order\n"..r.project.where.." will try to "..r.project.work.."."
  end
  if r.review then body.Text=body.Text.."\n\nHow it went\n"..r.review
  elseif r.test then body.Text=body.Text.."\n\n"..(r.project and ("Waiting to hear from "..r.project.where..".") or "The council is waiting for word.") end
  body.Text=body.Text.."\n\nAround the table"
  for j,turn in ipairs(meeting.turns or {}) do
   local a=r.attendance and r.attendance.roll[j]
   local speaker=showEvidence and turn.name or familiar(turn.name)
   body.Text=body.Text.."\n\n"..speaker..(a and ("    ·    "..a.home) or "").."\n“"..turn.text.."”"
  end
  if showEvidence and r.test then body.Text=body.Text.."\n\nCheck by tick "..r.test.ends.."    "..(r.project and r.project.action or "earlier work") end
  -- Ledger references stay available under the evidence toggle.
  if showEvidence and r.attendance then
   body.Text=body.Text.."\n\nSigned tick "..r.attendance.posted.."  |  "..r.model.."  |  "..tostring(r.traceId)
   for _,turn in ipairs(meeting.turns or {}) do body.Text=body.Text.."\n"..turn.name.."  "..(turn.origin or "Qwen").."  "..tostring(turn.tick).."  "..tostring(turn.traceId) end
  end
 end
 -- Separate recorded quantities from authored prose, even with detailed evidence closed.
 if showEvidence then body.Text=body.Text..'\n\n'..evidenceSummary(r.evidence) end
 if showEvidence then local ok,evidence=pcall(function() return game:GetService('HttpService'):JSONEncode(r.evidence) end);body.Text=body.Text..'\n\n--- Recorded input (not part of the letter) ---\nModel: '..r.model..' | Trace: '..tostring(r.traceId or 'legacy')..' | Context: '..tostring(r.contextDigest or 'legacy')..'\n'..(ok and evidence or 'Unavailable') end
 measureReader();scroll.CanvasPosition=Vector2.new(0,0);markSelection()
end
evidenceButton.Activated:Connect(function()showEvidence=not showEvidence;evidenceButton.Text=showEvidence and 'Hide evidence' or 'Show evidence';if selectedRow then local y=scroll.CanvasPosition.Y;show(selectedRow);scroll.CanvasPosition=Vector2.new(0,clampScroll(y,scroll.CanvasSize.Y.Offset,scroll.AbsoluteWindowSize.Y)) end end)
local labels={founding="The Fork",["1"]="Emberfell",["2"]="Lapis Ford"}
local function openVillage(v,label)
 if type(v)~='string' or #Players:GetPlayers()~=1 then return end
 if village~=v then village=v;selected=nil;selectedTopic=nil;selectedRow=nil;nextBefore=nil;pending=false;requestId=requestId+1;last=-100 end
 if label then labels[v]=label end
 title.Text="CREATOR'S BOARD — "..(labels[village] or village)
 if not frame.Visible then frame.Visible=true else request(nil) end
end
civ.OnClientEvent:Connect(function(data)
 if type(data)=='table' and data.type=='creatorBoardOpen' then openVillage(data.village,data.label);return end
 if type(data)~='table'  or data.type~='creatorBoardPage' or data.requestId~=requestId or data.village~=village or (data.mode or 'letters')~=mode or not frame.Visible then return end
 pending=false;nextBefore=data.nextBefore;older.Visible=nextBefore~=nil
 status.Text=(data.placed and 'Mounted | ' or 'Not built | ')..data.status..' | '..data.total..' retained, '..data.evicted..' older in ledger | '..data.errors..' unavailable'
 if mode=='advice' then status.Text=(data.placed and '' or 'Not built | ')..tostring(data.total)..' topics  |  '..tostring((data.reportCount or 0)-(data.observations or 0))..' dispatches  |  '..tostring(data.errors or 0)..' unavailable' end
 if mode=='proposals' then status.Text=tostring(data.total)..' recent proposals | '..tostring(data.evicted)..' older in local ledger | proposals are not executed commands' end
 local oldListScroll=list.CanvasPosition
 rebuildingList=true
 for _,c in ipairs(list:GetChildren()) do if c:IsA('TextButton') then c:Destroy() end end
 local choice
 for i,r in ipairs(data.rows) do
  local name=r.issueTopic and (topicLabel(r.issueTopic)..' | '..tostring(r.relatedCount)) or ((r.evidence and r.evidence.meeting) and 'Meeting report' or r.author)
  local title=r.project and (r.project.where..'\n'..r.project.object..'\n'..(r.review and 'Reply received' or 'Awaiting word')) or (name..'\n#'..r.id..' | tick '..r.observedTick)
  local b=button(list,title,UDim2.fromOffset(0,0),UDim2.new(1,-11,0,86));b.LayoutOrder=i;b:SetAttribute('ReportId',r.id);b.Activated:Connect(function()show(r)end)
  if r.id==selected or (selectedTopic and r.issueTopic==selectedTopic) then choice=r end
 end
 applyReadingSize()
 rebuildingList=false;measureList();if choice then list.CanvasPosition=Vector2.new(0,clampScroll(oldListScroll.Y,list.CanvasSize.Y.Offset,list.AbsoluteWindowSize.Y)) end
 if choice then if not selectedRow or selectedRow.id~=choice.id or selectedRow.relatedCount~=choice.relatedCount or selectedRow.review~=choice.review or selectedRow.proposalStatus~=choice.proposalStatus then local oldScroll=scroll.CanvasPosition;show(choice);scroll.CanvasPosition=Vector2.new(0,clampScroll(oldScroll.Y,scroll.CanvasSize.Y.Offset,scroll.AbsoluteWindowSize.Y)) else selectedRow=choice;markSelection() end elseif #data.rows>0 then show(data.rows[1]) elseif #data.rows==0 then selected=nil;selectedTopic=nil;selectedRow=nil;body.Text=data.placed and (mode=='proposals' and 'No action proposals received yet.' or mode=='advice' and 'Awaiting a development proposal or a signed council dispatch.' or 'No reports received yet. Unavailable responses are not fabricated.') or 'The village has not completed its first building. Its physical board will be mounted when construction qualifies.' end
end)
local function toggle()
 if #Players:GetPlayers()~=1 then return end
 if frame.Visible then frame.Visible=false else openVillage(village) end
end
frame:GetPropertyChangedSignal('Visible'):Connect(function()
 pending=false;requestId=requestId+1
 if frame.Visible then pageBefore=nil;local generation=requestId;task.delay(math.max(.05,.65-(os.clock()-last)),function()if requestId==generation and frame.Visible then request(nil) end end) end
end)
open.Activated:Connect(toggle)
close.Activated:Connect(function() frame.Visible=false end)
local function syncLauncher() open.Visible=#Players:GetPlayers()==1 and not gui:GetAttribute('ManagedByInterface') end
gui:GetAttributeChangedSignal('ManagedByInterface'):Connect(syncLauncher);syncLauncher()
task.spawn(function()
 local nav=gui.Parent:WaitForChild('HeelKawnUINavigation',60)
 if nav then nav.Event:Connect(function(c) if c=='CreatorBoard' then toggle() end end) end
end)
-- Free-camera inspection is not constrained by the avatar's ClickDetector distance.
local UIS=game:GetService('UserInputService')
UIS.InputBegan:Connect(function(input,processed)
 if processed or UIS:GetFocusedTextBox() or input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
 local hit=player:GetMouse().Target
 local v=hit and hit:GetAttribute('CreatorBoardVillage')
 if v then openVillage(v) end
end)
latest.Activated:Connect(function()request(nil)end)
older.Activated:Connect(function()if nextBefore then selected=nil;selectedTopic=nil;request(nextBefore)end end)
task.spawn(function()
 while gui.Parent do
  task.wait(4)
  local allowed=#Players:GetPlayers()==1
  syncLauncher()
  if not allowed then frame.Visible=false;pending=false;body.Text='';selected=nil;selectedTopic=nil;selectedRow=nil
  elseif frame.Visible and pageBefore==nil and not selecting and scroll.CanvasPosition.Y<1 and list.CanvasPosition.Y<1 then request(nil) end
 end
end)
