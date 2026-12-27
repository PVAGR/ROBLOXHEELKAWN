from pathlib import Path
from lxml import etree as E
import sys,hashlib,json,difflib
P=Path(__file__).resolve().parent
base=Path(sys.argv[1]) if len(sys.argv)>1 else P/'HeelKawn_238_Genesis_Embodiment.rbxlx'
out=Path(sys.argv[2]) if len(sys.argv)>2 else P
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();names=[]
  while x is not None and x.tag=='Item':names.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(names));assert k not in d;d[k]=s
 return d
def rep(s,a,b):
 assert s.count(a)==1,(a[:100],s.count(a));return s.replace(a,b,1)
t=E.parse(str(base));m=scripts(t);old={k:v.text or '' for k,v in m.items()};assert len(old)==46
changes={}
prefix='StarterPlayer/StarterPlayerScripts/'
def get(n):return old[prefix+n]
def put(n,s):changes[prefix+n]=s
s=get('InterfacePolicy')
s=rep(s,'math.max(.8,math.min(1.2,','math.max(.5,math.min(1.4,')
s=rep(s,'  showNotices=value.showNotices~=false,','  showNotices=value.showNotices~=false,\n  showHUD=value.showHUD~=false,\n  showTracker=value.showTracker~=false,\n  toolbarScale=snap(value.toolbarScale,1),')
a=s.index('function P.layout(');b=s.index('function P.fit(',a)
s=s[:a]+'''function P.layout(w,h,keepHUD,rawPreferences,itemCount,expanded)
 w=math.max(1,w);h=math.max(1,h)
 local preferences=P.preferences(rawPreferences)
 itemCount=math.max(1,math.floor(tonumber(itemCount) or 9))
 local toolbarScale=math.min(preferences.toolbarScale,math.max(.2,(w-12)/420))
 local logicalWidth=math.max(1,(w-12)/toolbarScale)
 local deckWidth=math.min(logicalWidth,1040)
 local columns=math.max(1,math.min(itemCount,math.floor(deckWidth/102)))
 local rows=expanded==false and 0 or math.ceil(itemCount/columns)
 local dense=preferences.toolbarDensity=="compact" or logicalWidth<580
 local buttonHeight=dense and 25 or 31
 local buttonTop=38
 local rowStep=buttonHeight+4
 local header=buttonTop+rows*rowStep+4
 local hotScale=math.min(preferences.hudScale*(w>=860 and .84 or 1),math.max(0.1,(w-24)/636))
 local bottom=(keepHUD==false or not preferences.showHUD) and 18 or 12+58*hotScale+12+42*hotScale+10
 local top=header*toolbarScale+16
 local available=math.max(1,h-top-bottom-8)
 return {columns=columns,rows=rows,deckWidth=deckWidth,header=header,headerPixels=header*toolbarScale,toolbarScale=toolbarScale,buttonHeight=buttonHeight,buttonTop=buttonTop,rowStep=rowStep,hotScale=hotScale,top=top,bottom=bottom,modalWidth=math.max(1,w-24),modalHeight=available,centerY=top+available/2,preferences=preferences}
end
function P.hudVisible(preferences,panel)
 return P.preferences(preferences).showHUD and (panel==nil or panel=="" or panel=="Inventory")
end
''' + s[b:]
put('InterfacePolicy',s)
s=get('HeelKawnInterface')
s=rep(s,'local mainItems={{"Inventory","Inventory [I]"},{"Craft","Craft [C]"},{"Build","Build [B]"},{"Trade","Trade [K]"},{"Journal","Journal [M]"},{"World","World"},{"Chronicle","Chronicle"},{"Guide","Guide [H]"},{"Settings","Interface [O]"}}','''local resize
local expanded=false
local menu=button(header,"Menu",function() expanded=not expanded;if resize then resize() end end)
local settingsButton=button(header,"Settings",function() nav:Fire("Settings") end)
local headerScale=Instance.new("UIScale");headerScale.Parent=header
local mainItems={{"Inventory","Inventory [I]"},{"Craft","Craft [C]"},{"Build","Build [B]"},{"Trade","Trade [K]"},{"Journal","Journal [M]"},{"World","World"},{"Chronicle","Chronicle"},{"Inspector","Inspector"},{"Guide","Guide [H]"},{"Relationships","Relationships"},{"FreeObserver","Free camera [V]"}}
if RunService:IsStudio() then
 table.insert(mainItems,{"CreatorBoard","Creator's Board"})
 table.insert(mainItems,{"Creator","Diagnostics"})
 table.insert(mainItems,{"Companions","Companions"})
end''')
s=rep(s,'local resize\nlocal journal=','buttons.Settings=settingsButton\nlocal journal=')
s=rep(s,'settings.Size=UDim2.fromOffset(620,520)','settings.Size=UDim2.fromOffset(620,664)')
s=rep(s,'local resetSettings=button(settings,','''local toolbarValue=settingsRow("Menu size",444)
local toolbarMinus=button(settings,"−",function() preferences.toolbarScale-=.1;savePreferences() end);toolbarMinus.Position=UDim2.fromOffset(258,448);toolbarMinus.Size=UDim2.fromOffset(46,30)
local toolbarPlus=button(settings,"+",function() preferences.toolbarScale+=.1;savePreferences() end);toolbarPlus.Position=UDim2.fromOffset(432,448);toolbarPlus.Size=UDim2.fromOffset(46,30)
local visibilityValue=settingsRow("Survival HUD",492)
local visibilityButton=button(settings,"Change",function() preferences.showHUD=not preferences.showHUD;savePreferences() end);visibilityButton.Position=UDim2.fromOffset(432,496);visibilityButton.Size=UDim2.fromOffset(110,30)
local trackerValue=settingsRow("Tutorial tracker",540)
local trackerButton=button(settings,"Change",function() preferences.showTracker=not preferences.showTracker;savePreferences() end);trackerButton.Position=UDim2.fromOffset(432,544);trackerButton.Size=UDim2.fromOffset(110,30)
local resetSettings=button(settings,''')
s=s.replace('fromOffset(18,446)','fromOffset(18,588)').replace('fromOffset(322,446)','fromOffset(322,588)').replace('fromOffset(18,492);settingsFoot','fromOffset(18,634);settingsFoot')
s=rep(s,' noticeValue.Text=preferences.showNotices and "Shown" or "Hidden"',' noticeValue.Text=preferences.showNotices and "Shown" or "Hidden"\n toolbarValue.Text=math.floor(preferences.toolbarScale*100+.5).."%"\n visibilityValue.Text=preferences.showHUD and "Shown" or "Hidden"\n trackerValue.Text=preferences.showTracker and "Shown" or "Hidden"')
s=rep(s,'GuideWindow="Guide"}','GuideWindow="Guide",CreatorBoardWindow="CreatorBoard",RelationshipWindow="Relationships"}')
s=rep(s,' if entries[key] then return end',' if entries[key] and entries[key].node==node then return end')
s=rep(s,'  if changing then return end','  if changing or entries[key]~=e then return end')
s=rep(s,' local guide=pg:FindFirstChild("HeelKawnOnboarding")',''' local board=pg:FindFirstChild("HeelKawnCreatorBoard")
 if board then local f=board:FindFirstChild("CreatorBoardWindow");if f then observeEntry("CreatorBoard",f) end end
 local relation=pg:FindFirstChild("HeelKawnFriendship")
 if relation then local f=relation:FindFirstChild("RelationshipWindow");if f then observeEntry("Relationships",f) end end
 local guide=pg:FindFirstChild("HeelKawnOnboarding")''')
a=s.index(' layout=P.layout(w,h,current==nil');b=s.index(' sizeFor(journal,752,470)',a)
s=s[:a]+''' layout=P.layout(w,h,current==nil or current=="Inventory",preferences,#mainItems,expanded)
 headerScale.Scale=layout.toolbarScale
 header.Size=UDim2.fromOffset(layout.deckWidth,layout.header)
 identity.Position=UDim2.fromOffset(9,3);identity.Size=UDim2.new(.31,-12,0,30);identity.TextSize=13
 clock.Visible=layout.deckWidth>=760
 if clock.Visible then identity.Size=UDim2.new(.23,-10,0,30) end
 clock.Position=UDim2.new(.23,0,0,3);clock.Size=UDim2.new(.15,-5,0,30)
 local start=clock.Visible and .39 or .32
 local remaining=1-start
 for i,b in ipairs({menu,mode,settingsButton,close}) do
  b.Position=UDim2.new(start+(i-1)*remaining/4,2,0,4);b.Size=UDim2.new(remaining/4,-4,0,30);b.TextSize=12
 end
 menu.Text=expanded and "Hide menu" or "Menu"
 for i,v in ipairs(mainItems) do local b=buttons[v[1]];local c=(i-1)%layout.columns;local r=math.floor((i-1)/layout.columns);b.Position=UDim2.new(c/layout.columns,4,0,layout.buttonTop+r*layout.rowStep);b.Size=UDim2.new(1/layout.columns,-8,0,layout.buttonHeight);b.TextSize=preferences.toolbarDensity=="compact" and 11 or 12;b.Visible=expanded end
''' + s[b:]
s=rep(s,'Settings={620,520}','Settings={620,664},CreatorBoard={860,620},Relationships={420,460}')
s=rep(s,'if bar then bar.Visible=current==nil or current=="Inventory";','if bar then bar.Visible=P.hudVisible(preferences,current);')
s=rep(s,'if hud then hud.Visible=current==nil or current=="Inventory";','if hud then hud.Visible=P.hudVisible(preferences,current);')
s=rep(s,'gui:SetAttribute("HeaderHeight",layout.header+18)','gui:SetAttribute("HeaderHeight",layout.top)')
s=rep(s,' core:SetAttribute("InterfaceShowNotices",preferences.showNotices)',' core:SetAttribute("InterfaceShowNotices",preferences.showNotices)\n core:SetAttribute("InterfaceShowHUD",preferences.showHUD)\n core:SetAttribute("InterfaceShowTracker",preferences.showTracker)')
s=rep(s,' elseif command=="Settings" then settings.Visible=not settings.Visible',''' elseif command=="Settings" then settings.Visible=not settings.Visible
 elseif command=="CreatorBoard" and (not entries.CreatorBoard or #Players:GetPlayers()~=1) then notify("Creator's Board is available in solo Studio.")
 elseif command=="Relationships" and (not entries.Relationships or not entries.Relationships.node.Parent.Enabled) then notify("Relationship choices are available only in the resident preview during direct play.")
 elseif command=="Inspector" and not entries.Inspector then notify("Inspector is not ready.")''')
# shell fallback hides only once the matching frame has been adopted
s=rep(s,' if board then local f=board:FindFirstChild("CreatorBoardWindow");if f then observeEntry("CreatorBoard",f) end end',' if board then local f=board:FindFirstChild("CreatorBoardWindow");if f then observeEntry("CreatorBoard",f);board:SetAttribute("ManagedByInterface",true) end end')
s=rep(s,' if relation then local f=relation:FindFirstChild("RelationshipWindow");if f then observeEntry("Relationships",f) end end',' if relation then local f=relation:FindFirstChild("RelationshipWindow");if f then observeEntry("Relationships",f);relation:SetAttribute("ManagedByInterface",true) end end')
# update notices position and scale without overriding visibility from its owner
s=rep(s,' local startup=core:FindFirstChild',''' local chron=pg:FindFirstChild("HeelKawnChronicle");local event=chron and chron:FindFirstChild("ChronicleLatestEvent")
 if event then local sc=event:FindFirstChild("InterfaceScale") or Instance.new("UIScale");sc.Name="InterfaceScale";sc.Scale=math.min(preferences.hudScale,math.max(.1,(w-24)/340));sc.Parent=event;event.Position=UDim2.new(.5,0,1,-layout.bottom-8) end
 local startup=core:FindFirstChild''')
s=rep(s,' and entries.Trade then break',' and entries.Trade and (not RunService:IsStudio() or entries.CreatorBoard) then break')
put('HeelKawnInterface',s)
s=get('CreatorBoardUI')
s=rep(s,"local open=button(gui,'Creator\\'s Board',", "local open=button(gui,'Creator\\'s Board',") # anchor check
s=rep(s,"local frame=Instance.new('Frame');frame.AnchorPoint", "open.Name='CreatorBoardToggle'\nlocal frame=Instance.new('Frame');frame.Name='CreatorBoardWindow';frame.Active=true;frame.AnchorPoint")
s=rep(s,"open.Activated:Connect(function() frame.Visible=not frame.Visible;if frame.Visible then pending=false;last=-100;request(nil) else pending=false;requestId=requestId+1 end end)\nclose.Activated:Connect(function() frame.Visible=false;pending=false;requestId=requestId+1 end)",'''local function toggle()
 if #Players:GetPlayers()~=1 then return end
 frame.Visible=not frame.Visible
end
frame:GetPropertyChangedSignal('Visible'):Connect(function()
 pending=false;requestId=requestId+1
 if frame.Visible then last=-100;request(nil) end
end)
open.Activated:Connect(toggle)
close.Activated:Connect(function() frame.Visible=false end)
local function syncLauncher() open.Visible=#Players:GetPlayers()==1 and not gui:GetAttribute('ManagedByInterface') end
gui:GetAttributeChangedSignal('ManagedByInterface'):Connect(syncLauncher);syncLauncher()
task.spawn(function()
 local nav=gui.Parent:WaitForChild('HeelKawnUINavigation',60)
 if nav then nav.Event:Connect(function(c) if c=='CreatorBoard' then toggle() end end) end
end)''')
s=rep(s,'  open.Visible=allowed','  syncLauncher()')
put('CreatorBoardUI',s)
s=get('HeelKawnAmbience')
s=rep(s,"local panel=Instance.new('Frame'); panel.AnchorPoint", "local panel=Instance.new('Frame'); panel.Name='RelationshipWindow'; panel.Active=true; panel.AnchorPoint")
s=rep(s," toggle.Activated:Connect(function() panel.Visible=true; toggle.Visible=false; refresh() end)\n close.Activated:Connect(function() panel.Visible=false; toggle.Visible=true end)",''' local function syncLauncher() toggle.Visible=not panel.Visible and not gui:GetAttribute('ManagedByInterface') end
 local function togglePanel() if available() then panel.Visible=not panel.Visible end end
 panel:GetPropertyChangedSignal('Visible'):Connect(function() syncLauncher();if panel.Visible then task.spawn(refresh) end end)
 gui:GetAttributeChangedSignal('ManagedByInterface'):Connect(syncLauncher)
 toggle.Activated:Connect(togglePanel)
 close.Activated:Connect(function() panel.Visible=false end)
 task.spawn(function() local nav=pg:WaitForChild('HeelKawnUINavigation',60);if nav then nav.Event:Connect(function(c) if c=='Relationships' then togglePanel() end end) end end)''')
s=rep(s,'panel.Visible=false; toggle.Visible=true; clear()','panel.Visible=false; syncLauncher(); clear()')
put('HeelKawnAmbience',s)
s=get('HeelKawnPlayerUI')
s=rep(s,'if command=="World" then toggleWorld() elseif command=="FreeObserver"','if command=="World" then toggleWorld() elseif command=="Inspector" then detail.Visible=not detail.Visible;if detail.Visible and not selection then title.Text="World inspection";body.Text="Use Free camera in observer mode and select an object.";stamp.Text="Select an object" end elseif command=="FreeObserver"')
s=s.replace('bar.Visible=not screenGui:GetAttribute("InterfaceModal") or screenGui:GetAttribute("ActivePanel")=="Inventory"; hud.Visible=bar.Visible','bar.Visible=screenGui:GetAttribute("InterfaceShowHUD")~=false and (not screenGui:GetAttribute("InterfaceModal") or screenGui:GetAttribute("ActivePanel")=="Inventory"); hud.Visible=bar.Visible')
put('HeelKawnPlayerUI',s)
s=get('HeelKawnOnboarding')
s=rep(s,'tracker.Visible=(active and not paused or finished) and not guide.Visible','tracker.Visible=core:GetAttribute("InterfaceShowTracker")~=false and (active and not paused or finished) and not guide.Visible')
s=rep(s,'if not guide.Visible and (core:GetAttribute("ActivePanel") or "")=="" then tracker.Visible=true','if core:GetAttribute("InterfaceShowTracker")~=false and not guide.Visible and (core:GetAttribute("ActivePanel") or "")=="" then tracker.Visible=true')
s=rep(s,'guide:GetPropertyChangedSignal("Visible"):Connect(update)','guide:GetPropertyChangedSignal("Visible"):Connect(update)\ncore:GetAttributeChangedSignal("InterfaceShowTracker"):Connect(update)')
put('HeelKawnOnboarding',s)
s=get('Chronicle')
s=rep(s,'local notice=button(gui,','''local function canShowNotice()
 local core=gui.Parent:FindFirstChild("HeelKawnPlayerUI")
 return not core or (core:GetAttribute("InterfaceShowNotices")~=false and not core:GetAttribute("InterfaceModal"))
end
local notice=button(gui,''')
s=rep(s,'notice.Visible=not frame.Visible','notice.Visible=not frame.Visible and canShowNotice()')
s=rep(s,'  if not authorized() then notice.Visible=false','  if not canShowNotice() then notice.Visible=false end\n  if not authorized() then notice.Visible=false')
put('Chronicle',s)
k='ServerScriptService/HeelKawnWorld';s=old[k]
s=rep(s,'HK238-genesis-embodiment','HK239-interface')
s=rep(s,'return math.clamp(math.floor(n*10+.5)/10,.8,1.2)','return math.clamp(math.floor(n*10+.5)/10,.5,1.4)')
s=rep(s,'  showNotices=value.showNotices~=false,','  showNotices=value.showNotices~=false,\n  showHUD=value.showHUD~=false,\n  showTracker=value.showTracker~=false,\n  toolbarScale=snap(value.toolbarScale,1),')
changes[k]=s
for key,code in changes.items():m[key].text=code
expected={**old,**changes};f=out/'HeelKawn_239_Interface.rbxlx';t.write(str(f),encoding='utf-8',xml_declaration=False)
check=E.parse(str(f));mm=scripts(check);assert {k:v.text or '' for k,v in mm.items()}==expected
for key in changes:mm[key].text=old[key]
assert E.tostring(check,method='c14n')==E.tostring(E.parse(str(base)),method='c14n')
for key,code in expected.items():
 dest=out/'Complete_Embedded_Source'/(key+'.luau');dest.parent.mkdir(parents=True,exist_ok=True);dest.write_text(code)
(out/'CreatorBoardUI.luau').write_text(changes[prefix+'CreatorBoardUI'])
(out/'CHANGES_239.patch').write_text(''.join(''.join(difflib.unified_diff(old[key].splitlines(True),code.splitlines(True),fromfile='a/'+key+'.luau',tofile='b/'+key+'.luau')) for key,code in changes.items()))
(out/'MANIFEST_239.json').write_text(json.dumps({'base_sha256':sha(base.read_bytes()),'candidate_sha256':sha(f.read_bytes()),'changed_existing':list(changes),'unchanged_existing':len(old)-len(changes),'source_sha256':{key:sha(v.encode()) for key,v in expected.items()}},indent=2))
print(f'PASS: {len(old)-len(changes)} sources unchanged, {len(changes)} modified; remaining XML identical')
