from pathlib import Path
from lxml import etree as E
import hashlib,json,difflib
P=Path(__file__).resolve().parent
base=P/'HeelKawn_239_Interface.rbxlx'; out=P/'HeelKawn_240_Village_Board.rbxlx'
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
changes={};prefix='StarterPlayer/StarterPlayerScripts/';srv='ServerStorage/HeelKawn/'
def patch(k,fn):changes[k]=fn(old[k])
s=old[prefix+'HeelKawnInterface'];s=rep(s,'local expanded=false','local expanded=true')
# Do not cover child screen buttons with a full-screen active surface. Main deck stays visible.
s=rep(s,'header.BackgroundTransparency=.12','header.BackgroundTransparency=.12;header.Active=false')
# Prevent late modal adoption from hiding all open windows; only explicit user opens cause exclusivity.
s=rep(s,' if isOpen(e) then closeAll(key);current=key;status() end',' if isOpen(e) and current==nil then current=key;status() end')
# Inventory and the rest of the deck remain independently accessible even if panel tracking is late.
s=rep(s,' discover();resize()\nend',' discover();resize()\n if core:GetAttribute("HUDReady") and entries.Inventory then gui:SetAttribute("NavigationReady",true) end\nend')
s=rep(s,'status();refresh()','core:GetAttributeChangedSignal("HUDReady"):Connect(refresh)\nstatus();refresh()')
# Keep a fallback command panel in the original core if this script failed before ready.
changes[prefix+'HeelKawnInterface']=s
s=old[prefix+'HeelKawnPlayerUI']
s=rep(s,' local function act(action,...)\n  local a=table.pack(...)',' local function act(action,...)\n  if observing and not (action=="sprint" and select(1,...)==false) then return end\n  local a=table.pack(...)')
s=rep(s,' local function togglePack() if observing then return end;',' local function togglePack()')
s=rep(s,'if UserInputService:GetFocusedTextBox() or observing then return end\n  local now=os.clock(); if now-lastPackKey','if UserInputService:GetFocusedTextBox() then return end\n  local now=os.clock(); if now-lastPackKey')
s=rep(s,'if UserInputService:GetFocusedTextBox() or observing then return Enum.ContextActionResult.Pass end\n  if state==Enum.UserInputState.Begin then inventoryKey() end','if UserInputService:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end\n  if state==Enum.UserInputState.Begin then inventoryKey() end')
s=rep(s,'if observing and (command=="Inventory" or command=="Craft"','if observing and (command=="Craft"')
s=rep(s,'   if observing then possessions.commerce.close(); setSprint(false); heldMouse=false; pack.Visible=false; possessions.closeChest(); possessions.drag=nil; builder.Visible=false; craft.Visible=false; armed=nil end','   if observing then possessions.commerce.close(); setSprint(false); heldMouse=false; possessions.closeChest(); possessions.drag=nil; builder.Visible=false; craft.Visible=false; armed=nil end\n   possessions.instructions.Text=observing and "Observer inventory: read-only. Press F for direct play. I closes." or "Select an item or drag to a hotbar slot. Mouse: drag outside to drop; Shift-drag to give. Touch: use Drop. I/U closes."\n   possessions.dropButton.Visible=not observing;possessions.clearButton.Visible=not observing;possessions.repairButton.Visible=not observing')
s=rep(s,' function possessions.clickKey(key)\n  if key==',' function possessions.clickKey(key)\n  if observing then possessions.feedback.Text=titleFor(key).." | "..tostring(amount(key));return end\n  if key==')
s=rep(s,'function possessions.assign(key,index)\n  if key==','function possessions.assign(key,index)\n  if observing then return end\n  if key==')
s=rep(s,'if selected>1 then possessions.manualEmpty[assigned[selected]]','if not observing and selected>1 then possessions.manualEmpty[assigned[selected]]')
s=rep(s,'if not hoverOwner or not hoverOwner.Parent or observing or not screenGui.Enabled','if not hoverOwner or not hoverOwner.Parent or not screenGui.Enabled')
# Physical board click is reserved for the board UI, not ordinary world selection/action.
s=rep(s,'  local target=mouse.Target\n  local animal,id,carcass=possessions.wildlifeTarget(target)','  local target=mouse.Target\n  if target and target:GetAttribute("CreatorBoardVillage") then return end\n  local animal,id,carcass=possessions.wildlifeTarget(target)')
s=rep(s,'    local node=player:GetMouse().Target\n    if selection~=node','    local node=player:GetMouse().Target\n    if node and node:GetAttribute("CreatorBoardVillage") then return end\n    if selection~=node')
# Add fallback buttons after the existing callbacks have actually connected. No replacement panels.
s=rep(s,' screenGui:SetAttribute("HUDReady",true)',''' do
  local fallback=Instance.new("ScreenGui");fallback.Name="HeelKawnEmergencyNavigation";fallback.ResetOnSpawn=false;fallback.DisplayOrder=26;fallback.Parent=screenGui.Parent
  local menu=frame("EssentialTabs",fallback,8,52,324,36);menu.BackgroundTransparency=.1
  for i,row in ipairs({{"Inventory [I]","Inventory"},{"Craft [C]","Craft"},{"Build [B]","Build"},{"Trade [K]","Trade"}}) do
   local command=row[2];button(menu,row[1],(i-1)*81+2,2,77,32,function() screenGui.Parent.HeelKawnUINavigation:Fire(command) end)
  end
  task.spawn(function() while fallback.Parent do local shell=screenGui.Parent:FindFirstChild("HeelKawnInterface");fallback.Enabled=not (shell and shell:GetAttribute("NavigationReady"));task.wait(.5) end end)
 end
 screenGui:SetAttribute("HUDReady",true)''')
changes[prefix+'HeelKawnPlayerUI']=s
s=old[srv+'Construction'];s=rep(s,'function Construction.getComponent(id)','function Construction.creatorBoardHost(id)\n local r,p=components[id],visuals[id]\n return r and r.progress>=1 and p and p.Parent and p or nil\nend\n\nfunction Construction.getComponent(id)')
# Persist settlement attribution on kit placements too (existing receipt semantics retained).
s=rep(s,'materials={personal={["kit_"..typeName]=1},communal={}}','materials={personal={["kit_"..typeName]=1},communal={},settlement=actor.settlementId or "founding"}')
changes[srv+'Construction']=s
s=old[srv+'CreatorBoard'];s=rep(s,'return {rows={},nextId=1,','return {mounts={},mountRefs={},rows={},nextId=1,')
s=rep(s,'function B.choose(s,people,now)','function B.choose(s,people,now,available)')
s=rep(s,'if eligible(p) and now>=','if eligible(p) and (not available or available(p)) and now>=')
s=rep(s,'local r={person=p,identity=p.identityKey,','local r={person=p,village=B.village(p),identity=p.identityKey,')
s=rep(s,'if not enabled or not eligible(p) or p.identityKey~=r.identity','if not enabled or not eligible(p) or B.village(p)~=r.village or p.identityKey~=r.identity')
s=rep(s,'local row={id=s.nextId,authorId=r.identity,','local row={id=s.nextId,village=r.village,authorId=r.identity,')
s=rep(s,'if #s.rows==0 and s.evicted==0 then return nil end\n return {version=1,nextId=s.nextId,evicted=s.evicted,rows=table.clone(s.rows)}','if #s.rows==0 and s.evicted==0 and next(s.mountRefs)==nil then return nil end\n return {version=1,nextId=s.nextId,evicted=s.evicted,rows=table.clone(s.rows),mountRefs=table.clone(s.mountRefs)}')
s=rep(s,'s.rows=rows;s.nextId=data.nextId;s.evicted=data.evicted;return true','''local refs={};if data.mountRefs~=nil then
  if type(data.mountRefs)~='table' then return false end
  local n=0;for v,r in pairs(data.mountRefs) do n=n+1;if n>128 or not validVillage(v) or type(r)~='table' or not number(r.id) or r.id<1 or r.id%1~=0 or not text(r.incarnation,160) or (r.kind~=nil and r.kind~='wall' and r.kind~='post' and r.kind~='stockpile_shed') or (r.side~=nil and r.side~=1 and r.side~=-1) then return false end;refs[v]={id=r.id,incarnation=r.incarnation,kind=r.kind,side=r.side} end
 end
 s.mountRefs=refs;s.rows=rows;s.nextId=data.nextId;s.evicted=data.evicted;return true''')
# local validVillage must precede restore (not forward-referenced implicitly).
a=(P/'village_board_addition.lua').read_text();a=a.replace("local function validVillage(v) return type(v)=='string' and #v>0 and #v<=160 end\n",'');s=rep(s,'local LIMIT=128','local LIMIT=128\nlocal function validVillage(v) return type(v)==\'string\' and #v>0 and #v<=160 end')
s=rep(s,'function B.page(s,before)\n local rows={}\n for i=#s.rows,1,-1 do local r=s.rows[i];if not before or r.id<before then rows[#rows+1]=r;if #rows>=8 then break end end end\n local more=#rows>0 and #s.rows>0 and rows[#rows].id>s.rows[1].id\n return {rows=rows,nextBefore=more and rows[#rows].id or nil,total=#s.rows,','''function B.page(s,before,village)
 local rows={};local total=0;local more=false
 for i=#s.rows,1,-1 do local r=s.rows[i];if not village or (r.village or 'founding')==village then total=total+1;if not before or r.id<before then if #rows<8 then rows[#rows+1]=r else more=true end end end end
 return {rows=rows,nextBefore=more and rows[#rows].id or nil,total=total,''')
s=rep(s,'function B.step(s,people,tick,brain,weather)','function B.step(s,people,tick,brain,weather,available)')
s=rep(s,'local p=B.choose(s,people,now);','local p=B.choose(s,people,now,available);')
s=rep(s,'B.finish(s,r,ok and result or nil,os.clock(),B.enabled())','B.finish(s,r,ok and result or nil,os.clock(),B.enabled() and (not available or available(p)))')
s=rep(s,'return B\n',a+'\nreturn B\n');changes[srv+'CreatorBoard']=s
s=old['ServerScriptService/HeelKawnWorld'];s=rep(s,'HK239-interface','HK240-village-board')
# Add functions directly before scheduler integration, after all dependencies and remotes are in scope.
anchor='function HKDiag.schedulerFault(err)';s=rep(s,anchor,(P/'world_board_addition.lua').read_text()+'\n'+anchor)
s=rep(s,'pcall(HKDiag.creatorBoard.step,HKDiag.creatorLetters,people,simTick,HKDiag.genesis,currentWeather)','pcall(HKDiag.boardStep)')
s=rep(s,'local before,requestId=...; if before~=nil','local before,requestId,village=...; if village==nil then village="founding" end; if type(village)~="string" or #village<1 or #village>160 then return end; if before~=nil')
s=rep(s,'local data=HKDiag.creatorBoard.page(HKDiag.creatorLetters,before);data.type="creatorBoardPage";','''local live=HKDiag.creatorBoard.mountLive(HKDiag.creatorLetters,village,Construction)
        local data=HKDiag.creatorBoard.page(HKDiag.creatorLetters,before,village);data.village=village;data.placed=live
        if not live then data.status="Board not yet built in this village" end
        data.type="creatorBoardPage";''')
changes['ServerScriptService/HeelKawnWorld']=s
s=old[prefix+'CreatorBoardUI'];s=rep(s,'local nextBefore,selected,pageBefore;','local village="founding"\nlocal nextBefore,selected,pageBefore;')
s=rep(s,"actions:FireServer('creatorBoardPage',before,id)","actions:FireServer('creatorBoardPage',before,id,village)")
s=rep(s,"civ.OnClientEvent:Connect(function(data)\n if type(data)~='table'",'''local function openVillage(v)
 if type(v)~='string' or #Players:GetPlayers()~=1 then return end
 if village~=v then village=v;selected=nil;nextBefore=nil;pending=false;requestId=requestId+1;last=-100 end
 title.Text="CREATOR'S BOARD — "..village
 if not frame.Visible then frame.Visible=true else request(nil) end
end
civ.OnClientEvent:Connect(function(data)
 if type(data)=='table' and data.type=='creatorBoardOpen' then openVillage(data.village);return end
 if type(data)~='table' ''')
s=rep(s,"data.requestId~=requestId or not frame.Visible","data.requestId~=requestId or data.village~=village or not frame.Visible")
s=rep(s,"status.Text=data.status..' | '","status.Text=(data.placed and 'Mounted | ' or 'Not built | ')..data.status..' | '")
s=rep(s,"body.Text='No letters received. Silence is valid. If the local model is unavailable, no substitute text is generated.'","body.Text=data.placed and 'No letters received. Silence is valid. If the local model is unavailable, no substitute text is generated.' or 'The village has not completed its first building. Its physical board will be mounted when construction qualifies.'")
s=rep(s," frame.Visible=not frame.Visible\nend"," if frame.Visible then frame.Visible=false else openVillage(village) end\nend")
s=rep(s,"latest.Activated:Connect(function()request(nil)end)",'''-- Free-camera inspection is not constrained by the avatar's ClickDetector distance.
local UIS=game:GetService('UserInputService')
UIS.InputBegan:Connect(function(input,processed)
 if processed or UIS:GetFocusedTextBox() or input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
 local hit=player:GetMouse().Target
 local v=hit and hit:GetAttribute('CreatorBoardVillage')
 if v then openVillage(v) end
end)
latest.Activated:Connect(function()request(nil)end)''')
changes[prefix+'CreatorBoardUI']=s
for k,s in changes.items():m[k].text=s
expected={**old,**changes};t.write(str(out),encoding='utf-8',xml_declaration=False)
check=E.parse(str(out));mm=scripts(check);assert {k:v.text or '' for k,v in mm.items()}==expected
for k in changes:mm[k].text=old[k]
assert E.tostring(check,method='c14n')==E.tostring(E.parse(str(base)),method='c14n')
for k,s in expected.items():
 d=P/'Complete_Embedded_Source'/(k+'.luau');d.parent.mkdir(parents=True,exist_ok=True);d.write_text(s)
for n,k in [('CreatorBoard',srv+'CreatorBoard'),('CreatorBoardUI',prefix+'CreatorBoardUI')]: (P/(n+'.luau')).write_text(expected[k])
(P/'CHANGES_240.patch').write_text(''.join(''.join(difflib.unified_diff(old[k].splitlines(True),s.splitlines(True),fromfile='a/'+k+'.luau',tofile='b/'+k+'.luau')) for k,s in changes.items()))
(P/'MANIFEST_240.json').write_text(json.dumps({'base_sha256':sha(base.read_bytes()),'candidate_sha256':sha(out.read_bytes()),'changed_existing':list(changes),'unchanged_existing':len(old)-len(changes),'source_sha256':{k:sha(v.encode()) for k,v in expected.items()}},indent=2))
print('PASS',len(changes),'changed',len(old)-len(changes),'unchanged; non-source XML identical')
