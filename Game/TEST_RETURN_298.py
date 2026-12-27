"""Portable three-process restart using real world scripts, WS and SQLite. Engine service mocks."""
import sys,json,tempfile,threading,subprocess,ctypes as ct,os
from pathlib import Path
from TEST_HEARTH import T,S,W,C,H,adapt,geo,literal,root
import lua_test_harness as lh
import local_checkpoint as cp
sys.path.insert(0,str(root/'vendor'))
from websockets.sync.client import connect
token='7'*64
class Driver:
 def __init__(self,url):
  self.url=url; self.sockets={}; self.serial=0; self.chunks=0
 def handle(self,msg):
  op,rest=msg.split('|',1)
  if op=='decode':return literal(json.loads(rest))
  if op=='connect':
   self.serial+=1;self.sockets[self.serial]=connect(self.url,compression=None);return str(self.serial)
  if op=='close':
   self.sockets.pop(int(rest)).close();return 'true'
  key,payload=rest.split('|',1)
  ws=self.sockets[int(key)]
  ws.send(payload);self.chunks+=1
  return ws.recv(timeout=10)
 def run(self,text):
  lib=lh.lib;ptr=ct.c_void_p
  cbtype=ct.CFUNCTYPE(ct.c_int,ptr)
  lib.lua_pushcclosure.argtypes=[ptr,cbtype,ct.c_int];lib.lua_pushcclosure.restype=None
  lib.lua_setglobal.argtypes=[ptr,ct.c_char_p];lib.lua_setglobal.restype=None
  lib.lua_pushlstring.argtypes=[ptr,ct.c_char_p,ct.c_size_t];lib.lua_pushlstring.restype=ptr
  @cbtype
  def call(L):
   try:ans=self.handle(lib.lua_tolstring(L,1,None).decode()).encode()
   except Exception as e:ans=('BROKEN '+repr(e)).encode()
   lib.lua_pushlstring(L,ans,len(ans));return 1
  L=lib.luaL_newstate();lib.luaL_openlibs(L)
  try:
   lib.lua_pushcclosure(L,call,0);lib.lua_setglobal(L,b'pipe')
   status=lib.luaL_loadstring(L,text.encode())
   if not status:status=lib.lua_pcallk(L,0,0,0,0,None)
   if status:
    import re
    reason=lib.lua_tolstring(L,-1,None).decode(errors='replace')
    line=re.search(r']:(\d+):',reason)
    if line:print('Failing line',text.split('\n')[int(line[1])-1][:160])
    raise AssertionError(reason)
  finally:
   lib.lua_close(L)
   for ws in self.sockets.values():ws.close()
mock=r"""
local function json(v)
 if type(v)=='number' then return string.format('%.17g',v) end
 if type(v)=='string' then return '"'..v:gsub('[%z\1-\31\\"]',function(c)return string.format('\\u%04x',string.byte(c)) end)..'"' end
 if type(v)~='table' then return tostring(v) end
 local z={}
 if v[1] or next(v)==nil then for i,a in ipairs(v) do z[i]=json(a) end;return '['..table.concat(z,',')..']' end
 for k,a in pairs(v) do z[#z+1]=json(k)..':'..json(a) end
 return '{'..table.concat(z,',')..'}'
end
function inst:JSONEncode(v)return json(v) end
function inst:JSONDecode(v)
 local arr=pipe('decode|'..v)
 return assert(load('return '..arr,'wire','t',{}))()
end
function inst:CreateWebStreamClient(kind,options)
 assert(options.Url=='ws://localhost:8768')
 local k=assert(tonumber(pipe('connect|')))
 local ws={Error=signal('Error'),Closed=signal('Closed'),MessageReceived=signal('message'),ConnectionState=Enum.WebStreamClientState.Open}
 function ws:Send(raw)self.MessageReceived:Fire(pipe('send|'..k..'|'..raw))end
 function ws:Close()pipe('close|'..k)end
 return ws
end
local atClose={}
function game:BindToClose(callback)atClose[#atClose+1]=callback end
"""
def vm(folder,mode):
 db=Path(folder)/'world.sqlite3';store=cp.Store(db,create=mode=='play')
 srv=cp.start(store,token,0)
 threading.Thread(target=srv.serve_forever,daemon=True).start()
 driver=Driver('ws://127.0.0.1:'+str(srv.socket.getsockname()[1]))
 prev=store.load()
 parts=[(T/'engine.lua').read_text(),mock]
 if mode!='play':
  parts.append('for i=1,'+str({'rejoin':30000,'return':60000,'widen':99000,'upgrade':90000,'reopen':120000,'npc':193000,'plans':180000,'watch':160000}[mode])+' do game:GetService("HttpService"):GenerateGUID(false) end')
  parts.append("local previous=game:GetService('HttpService'):JSONDecode("+literal(prev[4].decode())+")")
 for f in sorted(S.rglob('*.luau')):
  path=f.relative_to(S).with_suffix('').as_posix()
  s=geo() if f==H/'WorldGeo.luau' else adapt(f.read_text())
  if f==H/'Config.luau':s=s.replace('Config.LOCAL_CHECKPOINT_TOKEN = nil','Config.LOCAL_CHECKPOINT_TOKEN = "'+token+'"')
  if f==W:
   anchor='Players.PlayerAdded:Connect(onPlayerAdded)'
   s=s.replace(anchor,anchor+'\nworldFixture={people=people,players=playerPeople,trees=trees,bushes=bushes,stones=stones,pile=stockpilePart,stock=stockpile,construction=Construction,save=WorldSave,person=Person}')
  parts.append('source("'+path+'",[=======['+s+']=======])')
 play=(T/'play.lua').read_text().replace("'FieldBook','Chronicle'","'FieldBook','Origins','RiverHall','Peoples','Chronicle'")
 play=play.replace("local function snapshot()",r"""
assert(workspace:GetAttribute("HKTitle") and root.Anchored)
local function snapshot()""").replace("local function book()",r"""
local function book()""").replace("print('PASS field book',book().workshop)", "assert(not HKDiag.sessionReady)").replace("assert(hud:GetAttribute('HUDReady') and hud:GetAttribute('PlayerStateReady') and not pg.FirstLight)",r"""
assert(pg.HKWorld and not pg.FirstLight and workspace:GetAttribute("HKTitle") and root.Anchored)
local function press(label)
 for _,v in ipairs(pg.HKWorld:GetDescendants()) do if v.ClassName=='TextButton' and v.Text==label then v.Activated:Fire();return end end
 error("Menu did not offer "..label)
end
assert(serializeWorld().simTick==0)
press('Observe new world');pump(20)
assert(not workspace:GetAttribute("HKTitle") and not root.Anchored and player.observerMode and hud:GetAttribute("FreeObserverActive"))
press('Save');pump(25)
assert(workspace:GetAttribute("HearthGeneration")>0)
press('Save & title');pump(20)
assert(workspace:GetAttribute("HKTitle") and workspace:GetAttribute("HearthResting") and root.Anchored)
local frozen=serializeWorld().simTick
pump(25);assert(serializeWorld().simTick==frozen)
press('Load & play');pump(22)
assert(not player.observerMode and not workspace:GetAttribute("HearthResting") and not root.Anchored)
print("PASS title holds tick zero, free observation, direct Save, Save & title, resume and play")
assert(hud:GetAttribute('HUDReady') and hud:GetAttribute('PlayerStateReady') and not pg.FirstLight)""")
 play=play.replace("panel('Guide')\nclick(pg.HeelKawnOnboarding", "if hud:GetAttribute('ActivePanel')~='Guide' then key('H') end;panel('Guide')\nclick(pg.HeelKawnOnboarding")
 if mode=='npc':
  parts.append(play.split('assert(serializeWorld().simTick==0)')[0]+r'''
local w=worldFixture
press("Load & observe");pump(25)
local a=w.people[1]
assert(a and not a.isPlayer and a.alive and not a.isChild)
a.model:PivotTo(frame(-140,63,130))
a.inventory.wood=8;a.inventory.stone=0;a.inventory.fiber=57
a.needs.hunger=.95;a.needs.energy=.9;a.needs.warmth=.97
a.homeSite=nil;a.shelterSite={x=79,z=-21.2,groundY=53,hx=8,hz=8};a.constructWorkId=nil
a.furnishGoal=nil;a.task={type="construct"}
local n=w.construction.count()
Survival.planStep(a,a.task,"House")
assert(a.homeSite and a.homeSite.x<0 and a.inventory.wood==0 and not a.shelterSite and w.construction.count()==n+6)
print("PASS NPC replaced stalled survey, chose clear ground, paid for whole house")
local fake={inventory={wood=8,fiber=57,stone=0},freeFor=function()return 0 end}
local free=Survival.prerequisiteGather(fake,"stone")
assert(free.type=="dropSurplus" and free.item=="fiber")
local gather=Survival.furnishingSupplyOption(fake,{stone=6},"hearth","Test",1)
assert(gather.type=="dropSurplus" and gather.item=="fiber")
a.inventory.fiber=0
local opt=Survival.furnishingSupplyOption(a,{stone=6},"hearth","Test",1)
assert(opt and opt.prerequisiteItem=="stone")
print("PASS blocked pack releases surplus fiber, hearth seeks real stone",opt.type)
a.model:PivotTo(frame(-180,63,130))
a.inventory.wood=8;a.task={type="workshopBuild"}
Survival.workshop=nil
Survival.planStep(a,a.task,"Workshop")
local q=assert(Survival.workshopRestore(Survival.workshop))
local _,_,stage=Survival.workshopState(q)
assert(stage=="complete" and #q.rows==6 and a.inventory.wood==0)
print("PASS NPC built a complete workshop with restored component references")
press("Save & title");pump(15)
assert(workspace:GetAttribute("HKTitle") and HKDiag.restCommitted)
''')
 elif mode=='plans':
  parts.append(play.split('assert(serializeWorld().simTick==0)')[0]+r'''
local w=worldFixture
local at=serializeWorld().simTick
assert(at==workspace:GetAttribute("HKLoadedTick"))
press("Load & observe");pump(26);press("Audit");pump(10)
local a=assert(packets.worldAudit)
assert(a.total>=12 and a.actions==0 and a.started==0 and a.observed==0 and #a.rows==8)
press("Next");pump(12);assert(packets.worldAudit.page==2)
press("Build");press("Moss Cottage");pump(16)
assert(packets.planResult and packets.planResult.message:find("Play"))
print("PASS audit page, unserved actors do not count, observer denied construction",a.total)
remote:FireServer("setControlMode","active");pump(18)
assert(not player.observerMode)
for i,label in ipairs({"Moss Cottage","Ember Lodge","Blue Lantern","Reedwright","Copper Kiln","Tidewright"}) do
 body:PivotTo(frame(100+i*32,63,135))
 player.inventory.wood=8
 local n=w.construction.count()
 packets.planResult=nil;press(label)
 local outcome=assert(packets.planResult)
 print(label,outcome.message)
 assert(player.inventory.wood==0 and w.construction.count()==n+6,outcome.message)
 local paid=0;local count=0
 for _,r in ipairs(w.construction.getAllComponents()) do
  if r.id>0 and r.creator==player.name and math.abs(r.position.X-100-i*32)<17 and math.abs(r.position.Z-135)<18 then
   assert(w.construction.personalPlacement(player,r))
   paid=paid+r.payment.personal.wood;count=count+1
   if r.type=="wide_floor" then
    player.inventory.wood=8
    assert(not w.construction.homestead(player,"House",2,r.position-V(0,.25,0),at))
    assert(player.inventory.wood==8 and w.construction.count()==n+6)
   end
  end
 end
 assert(paid==8 and count==6)
 pump(16)
end
player.inventory.wood=7;press("Copper Kiln");assert(player.inventory.wood==7 and packets.planResult.message:find("Carry"))
print("PASS six distinct plans, paid personal placement, refused overlap and insufficient funds")
body:PivotTo(frame(29,63,21))
press("Save");pump(32)
assert(workspace:GetAttribute("HKVerifiedGen")==workspace:GetAttribute("HearthGeneration") and workspace:GetAttribute("HKVerifiedBytes")>0 and workspace:GetAttribute("HKVerifiedTick")>=at)
press("Audit");pump(15)
local match=false
for _,ui in ipairs(pg.HKWorld:GetDescendants()) do if ui.ClassName=="TextLabel" and ui.Text:find("Disk readback matched",1,true) then match=true end end
assert(match)
print("PASS Save and Audit readback")
press("Verify save");pump(5)
local evidence=assert(packets.receiptAnswer).message
print("Saved-run check",evidence)
assert(evidence:find("Live Qwen unconfirmed",1,true) and evidence:find("0/15 starts",1,true))
press("Save & title");pump(25)
assert(workspace:GetAttribute("HKTitle") and HKDiag.restCommitted)
''')
 elif mode=='watch':
  parts.append(play.split('assert(serializeWorld().simTick==0)')[0]+r'''
local at=serializeWorld().simTick
assert(at>0 and workspace:GetAttribute("HKTitleTick")==at)
assert(workspace:GetAttribute("HearthGeneration")>0 and #HKDiag.deep.people>=5)
pump(40);assert(serializeWorld().simTick==at)
press("Load & observe");pump(26)
assert(player.observerMode and hud:GetAttribute("FreeObserverActive"))
local input=game.UserInputService
local function key(k)
 local e={KeyCode=Enum.KeyCode[k],UserInputType=Enum.UserInputType.Keyboard}
 input.InputBegan:Fire(e,false);input.InputEnded:Fire(e,false);pump(14)
end
local function clickwhere(ui,label)
 for _,v in ipairs(ui:GetDescendants()) do
  if v.ClassName=='TextButton' and v.Text:find(label,1,true) and v.Visible then v.Activated:Fire();pump(14);return end
 end
 error("Missing "..label)
end
key("F7");clickwhere(pg.HKRiverHall,"Emberfell");clickwhere(pg.HKRiverHall,"Track Emberfell")
local shot=workspace.CurrentCamera.CFrame.Position
assert((shot-HKDiag.river.towns[2].center).Magnitude<60)
key("F8");clickwhere(pg.HKDeepRoad,"Lantern Ward");clickwhere(pg.HKDeepRoad,"Track lower ward")
assert(workspace.CurrentCamera.CFrame.Position.Y<31)
assert(serializeWorld().simTick>at and not Survival.clockFault)
press("Save & title");pump(20)
assert(workspace:GetAttribute("HKTitle") and HKDiag.restCommitted)
print("PASS saved game startup held, Load & observe, free camera at Emberfell and in the ward, Save & title")
''')
 elif mode=='play':
  parts.append(play.split("pump(880)")[0]+r"""
key('F6');panel('Origins');pump(10)
assert(packets.hearth)
remote:FireServer('hearth','rest');pump(12)
assert(workspace:GetAttribute('HearthResting') and HKDiag.restCommitted)
click(pg.HKOrigins,'Resume');pump(12)
assert(not root.Anchored and not workspace:GetAttribute('HearthResting'))
print('PASS resuming a manual save')

remote:FireServer('hearth','draw',2,player.heritage.serial);pump(28)
assert(player.heritage.pending and worldFixture.save.localInfo().available)
key('X');panel('')
assert(player.firstJourney.placed and player.firstJourney.firstPiece and player.firstJourney.lantern)
assert(w.pile:FindFirstChild('FoundersLight'))
remote:FireServer('villageBook');pump(7)
assert(packets.villageBook.places.home)
print('PASS third lantern delivered and first build marked in Field book')
do
 local h=pg.HKRiverHall
 key('F7');pump(10);panel('RiverHall')
 local R=HKDiag.river
 assert(#packets.riverCouncil.towns==3 and #packets.riverCouncil.routes==4)
 for i,t in ipairs(R.towns)do
  assert(#R.census(i)>0 and t.board.Parent and HKDiag.creatorBoard.mountLive(HKDiag.creatorLetters,t.id,nil))
 end
 click(h,'Emberfell');pump(9)
 assert(packets.riverCouncil.selected==2)
 player.inventory.wood=2;local q=R.state.projects[2]
 click(h,'Give 1 wood');pump(8)
 assert(player.inventory.wood==2 and q.wood==0,'remote contribution')
 body:PivotTo(frame(R.towns[2].center+V(1,3,2)))
 click(h,'Give 1 wood');pump(7)
 assert(player.inventory.wood==1 and q.wood==1)
 click(h,'Council votes');pump(5)
 click(h,'River atlas');pump(5)
 assert((R.towns[2].center-R.towns[3].center).Magnitude>950)
 for i=2,3 do assert((R.towns[i].center-R.towns[1].center).Magnitude>700 and R.towns[i].branch.structures.Storage.CanQuery) end
 print("PASS distant village centers and both supply chests queryable")
 local credits=player.heritage.credits
 click(h,'Record sighting');pump(8);assert(player.heritage.credits==credits)
 body:PivotTo(frame(R.head(1,workspace:GetAttribute('RiverTick'))+V(0,5,0)));pump(8)
 assert(workspace:FindFirstChild('Neris'))
 click(h,'Record sighting');pump(8);assert(player.heritage.credits==credits+1)
 click(h,'Record sighting');pump(8);assert(player.heritage.credits==credits+1)
 click(h,'Track creature');pump(10);panel('')
 body:PivotTo(frame(7,63,11));pump(10)
 assert(not workspace:FindFirstChild('Neris'))
 workspace:SetAttribute("HeelKawnCreatorBoardDisabled",false)
 local board=HKDiag.creatorBoard
 for i,t in ipairs(R.towns) do
  local author=R.census(i)[1]
  local req=board.begin(HKDiag.creatorLetters,author,workspace:GetAttribute('RiverTick'),os.clock())
  assert(req and req.snapshot.councilNotice.village==t.name)
  assert(board.finish(HKDiag.creatorLetters,req,{write=true,model='test fixture',text='Synthetic advice test '..i,adviceTopic='coordination'},os.clock(),true))
  t.board:FindFirstChildOfClass("ClickDetector").MouseClick:Fire(pl);pump(17)
  local page=packets.creatorBoardPage
  assert(page and page.placed and page.village==t.id and #page.rows==1 and page.rows[1].authorId==author.identityKey,'page '..i)
  key('X');pump(6)
 end
 local author=R.census(4)[1]
 assert(HKDiag.creatorBoard.mountLive(HKDiag.creatorLetters,'varkesh',nil) and #R.census(4)==4)
 local req=board.begin(HKDiag.creatorLetters,author,workspace:GetAttribute('RiverTick'),os.clock())
 assert(req.snapshot.hall and not req.snapshot.councilNotice)
 assert(board.finish(HKDiag.creatorLetters,req,{write=true,model='test fixture',text='Synthetic hall test',adviceTopic='coordination'},os.clock(),true))
 HKDiag.deep.board:FindFirstChildOfClass("ClickDetector").MouseClick:Fire(pl);pump(17)
 local pg4=packets.creatorBoardPage
 assert(pg4.placed and pg4.village=='varkesh' and #pg4.rows==1 and pg4.rows[1].authorId==author.identityKey)
 key('X');pump(6)
 print('PASS distinct fourth underground Creator board, author and filter')
 local author=R.census(2)[1]
 local payload={name=author.name,identity=author.identityKey,tick=workspace:GetAttribute("RiverTick")}
 local trace=string.rep("a",32)
 assert(board.recordProposal(HKDiag.creatorLetters,payload,{advice={action="mine",goal="test",prediction="test",reflection="test"},focus="mine",model="fixture",traceId=trace,proposal=trace,contextDigest=string.rep("b",64)},"1"))
 workspace:SetAttribute("HeelKawnCreatorBoardDisabled",true)
 print("PASS council, 3 distinct Creator boards, attributed fixture letters, proximity checks, one survey reward, creature culling")
end

do
 local ui=pg.HKDeepRoad
 key('F8');pump(9);panel('DeepRoad')
 click(ui,'Nimari');pump(6);click(ui,'Choose Nimari');pump(8)
 assert(player.ancestry==2 and body.Head:FindFirstChild('LineageSign'))
 click(ui,'Lantern Ward');pump(6);assert(packets.deepRoad.ward and packets.deepRoad.folk[1].family)
 click(ui,'Next resident');pump(6);click(ui,'See memories');pump(6)
 click(ui,'Varkesh minds');pump(6);assert(packets.deepRoad.folk[4].name=='Zurra')
 click(ui,'Orri');pump(6);click(ui,'Track Orri');pump(6);panel('')
 key('F8');pump(9);panel('DeepRoad')
 workspace:SetAttribute("HeelKawnCreatorBoardDisabled",false)
 click(ui,'Open Varkesh');pump(17)
 assert(packets.creatorBoardPage.village=="varkesh" and packets.creatorBoardPage.placed)
 key('X');pump(8);workspace:SetAttribute("HeelKawnCreatorBoardDisabled",true)
 if not ui.DeepRoad.Visible then key('F8');pump(10) end
 print('PASS resident selector, tracking and remote Varkesh board')
 click(ui,'Hall of Salt');pump(5)
 player.inventory.berries=4
 click(ui,'Give 2 berries');pump(8);assert(player.inventory.berries==4)
 body:PivotTo(frame(8,31,525))
 click(ui,'Give 2 berries');pump(8);click(ui,'Give 2 berries');pump(8)
 assert(player.inventory.berries==0 and HKDiag.deep.state.trust==2 and player.deepTrade.silver==4)
 click(ui,'Reedwater boatyard');pump(5)
 body:PivotTo(frame(640,45,481))
 player.inventory.wood=4;player.inventory.stone=1;player.inventory.fiber=0
 click(ui,'Sell skiff');pump(7);assert(player.deepTrade.sales==0)
 click(ui,'Frame hull');pump(7)
 assert(player.deepTrade.stock==1 and player.inventory.wood==1 and player.inventory.stone==0)
 click(ui,'Fit sail');pump(7);assert(player.deepTrade.stock==2 and player.deepTrade.silver==2)
 click(ui,'Sell skiff');pump(7);click(ui,'Sell skiff');pump(8)
 assert(player.deepTrade.sales==1 and player.deepTrade.silver==11 and player.deepTrade.stock==0)
 click(ui,'Track the boatyard');pump(8);panel('')
 print('PASS F8 people, adornment, remote barter refusal, two gifts, frame, fit, sell, duplicate refusal')
end

local serial=player.heritage.serial
for i=1,STRESS do
 pump(700)
 local info=worldFixture.save.localInfo()
 assert(info.available and not info.fenced and not Survival.clockFault and not HKDiag.wildlifeFault and not worldFixture.save.getSaveInfo().lastError,worldFixture.save.getSaveInfo().lastError or tostring(HKDiag.wildlifeFault))
 print("PLAY seconds",math.floor(os.clock()-10),"generation",info.generation,"VM KB",math.floor(collectgarbage('count')))
end
assert(player.heritage.serial==serial)
-- Simulate a return leg with already-collected food. This fixture tests durability only.
local road=HKDiag.deep.state
if STRESS>=6 then
 assert(#road.folk>4 and #road.ward.lots>0)
 print("PASS living ward at save",#road.folk,"residents",#road.ward.lots,"lots")
 key('F8');pump(10);local ui=pg.HKDeepRoad
 click(ui,'Varkesh minds');pump(6);click(ui,'More');pump(6)
 click(ui,'Isha');pump(6);click(ui,'Track Isha');pump(6);panel('')
 print("PASS first child selection and tracking")
end
-- Preserve any active builder during the restart test.
local returning=road.folk[2]
if returning.trip and returning.trip.site and not returning.trip.returning then
 repeat pump(20) until not returning.trip or returning.trip.returning
end
returning.trip={target=2,kind="raidStore",distance=342,started=serializeWorld().simTick,returning=true,success=true}
returning.mode="Returning";returning.cargo=1
returning.contacts[2].opinion=-1
returning.memory={{tick=serializeWorld().simTick,kind="test",detail="Saved trip fixture"}}
body:PivotTo(frame(-72,15,654))
player.needs.energy=.735
body.Humanoid.Health=83
worldFixture.people[1].humanoid.Health=71
key('F6');pump(6);click(pg.HKOrigins,'Save & pause');pump(6)
assert(workspace:GetAttribute('HearthResting') and HKDiag.restCommitted and root.Anchored)
assert(pg.HKOrigins.Origins)

local before=worldFixture.save.localInfo().generation
local tick=serializeWorld().simTick
pump(100)
assert(serializeWorld().simTick==tick and worldFixture.save.localInfo().generation==before)
print("PASS save and pause",tick,before)
game.Players.PlayerRemoving:Fire(pl)
for _,f in ipairs(atClose)do f()end
assert(worldFixture.save.localInfo().generation==before)
""".replace('STRESS',str(int(os.getenv('HK_STRESS','6')))))
 else:
  parts.append(play.split("local function snapshot()")[0]+r"""
local w=worldFixture
assert(workspace:GetAttribute("HKTitle") and workspace:GetAttribute("HearthReturning"))
game.ReplicatedStorage.HeelKawnPlayerAction:FireServer("openWorld","active")
assert(not workspace:GetAttribute("HKTitle") and not root.Anchored)
local old,rev,err=w.save.Continuity.inspect(previous)
assert(old,err)
local fresh=serializeWorld()
local function same(a,b,label)
 if type(a)~=type(b) then error(label..' type '..type(a)..' vs '..type(b)) end
 if type(a)=='table' then
  for k,v in pairs(a)do same(v,b[k],label..'.'..tostring(k))end
  for k in pairs(b)do assert(a[k]~=nil,label..'.'..tostring(k)..' added') end
 else assert(a==b,label..' '..tostring(a)..' vs '..tostring(b))end
end
local a,b=old.accounts['123'],fresh.accounts['123']
for _,key in ipairs({'deepTrade','ancestry','identityKey','profession','alignment','health','position','needs','inventory','skills','craftKnowledge','heritage','hotbar','firstJourney','tutorialSeen','relationships','tutorialRevision','familyLife','appearance','surname','memories','ageTicks','progression'})do same(a[key],b[key],'player.'..key) end
assert(b.heritage.pending and b.hotbar and b.firstJourney.placed)
assert(pl:GetAttribute("HearthReturn") and w.pile:FindFirstChild('FoundersLight'))
assert(w.construction.count()==#old.construction.components)
assert(fresh.hostLineage.parentRun==old.hostLineage.run and fresh.hostLineage.world==old.hostLineage.world)
if old.deepRoad and old.deepRoad.version==2 then
 assert(fresh.deepRoad.version==3 and #fresh.deepRoad.folk==4)
 for i,r in ipairs(old.deepRoad.folk) do for k,value in pairs(r) do same(value,fresh.deepRoad.folk[i][k],"founder."..k) end end
 for _,key in ipairs({'stockpile','construction','simTick','time','weather','wildlife','creatorBoard','resources','riverCouncil'})do same(old[key],fresh[key],'upgraded '..key)end
 print('PASS HK295 founders, supplies, memories, trips, player and village councils')
elseif old.deepRoad and old.deepRoad.version==1 then
 assert(fresh.deepRoad.version==3 and #fresh.deepRoad.folk==4 and fresh.deepRoad.food==old.deepRoad.food+old.deepRoad.carried)
 for _,key in ipairs({'stockpile','construction','simTick','time','weather','wildlife','creatorBoard'})do same(old[key],fresh[key],'upgraded '..key)end
 for i,previous in ipairs(old.settlements) do
  local now=fresh.settlements[i]
  same(previous.members,now.members,'village membership');same(previous.stockpile,now.stockpile,'stock')
 end
 assert(#fresh.resources.trees==#old.resources.trees+24)
 print('PASS HK294 membership, supplies, cargo, player, construction, letter provenance and old contracts')
elseif old.riverCouncil==nil then
 assert(#fresh.people==#old.people+6 and #fresh.settlements==2)
 for i=1,#old.people do
  local p=fresh.people[i]
  same(p.identityKey,old.people[i].identityKey,'original resident identity')
  same(p.position,old.people[i].position,'original position')
 end
 for _,key in ipairs({'stockpile','construction','simTick','time','weather','resources','wildlife','creatorBoard'})do same(old[key],fresh[key],'upgraded '..key)end
 assert(#HKDiag.river.census(2)==3 and #HKDiag.river.census(3)==3)
 print('PASS added neighboring villages to prior checkpoint, existing residents unchanged')
else
for _,key in ipairs({'simTick','time','stockpile','stage','weather','totalBirths','totalDeaths','resources','landWorks','trenches','construction','familyGraves','wildlife','knowledge','clans','settlements','deepRoad','riverCouncil','footpaths','creatorBoard','activeQuests','environment','reasoningRandom','kernel','harmony','custodyDrops'}) do if key=='deepRoad' and old.deepRoad==nil then assert(fresh.deepRoad and fresh.deepRoad.version==3) else same(old[key],fresh[key],'world.'..key) end end
assert(#fresh.people==#old.people)
for i,v in ipairs(old.people)do
 for _,key in ipairs({'name','identityKey','position','health','needs','heritage','skills','inventory','profession','ageTicks','craftKnowledge','relationships','memories','parents','childrenNames','partnerName'})do same(v[key],fresh.people[i][key],'resident.'..key) end
end
end
print('PASS verified restart before advancing time',old.simTick,#old.people,#old.construction.components)
""")
  if mode in ('upgrade','widen'):parts.append('HKDiag.requestSave();assert(worldFixture.save.localInfo().generation>0)')
  elif mode=='reopen':parts.append("assert(root.Position.X==a.position.x and root.Position.Y==a.position.y and root.Position.Z==a.position.z);print('PASS original location on second read')")
  elif mode=='rejoin':
   parts.append(r"""
assert(root.Position.X==-72 and root.Position.Y==15 and root.Position.Z==654 and player.deepTrade.sales==1 and player.ancestry==2)
local traveler=HKDiag.deep.people[2].soul
assert(traveler.cargo==1 and traveler.trip.returning and traveler.contacts[2].opinion==-1 and traveler.memory[1].detail=="Saved trip fixture")
print("PASS lower gallery position, race, trade and mid-return cargo, opinion, memory and trip")
body:PivotTo(frame(29,63,21))
pl.CharacterRemoving:Fire(body)
body.PrimaryPart=nil
game.Players.PlayerRemoving:Fire(pl)
for _,f in ipairs(atClose) do f()end
assert(HKDiag.accounts['123'].position.x==29)
print('PASS ordinary leave with avatar already removed')
""")
  else:parts.append("assert(root.Position.X==29 and root.Position.Z==21);print('PASS ordinary leave position restored')")
 try:
  driver.run('\n'.join(parts))
  actual=store.load()
  print('PASS',mode,'generation',actual[0],'tick',actual[1],'bytes',len(actual[4]),'socket requests',driver.chunks)
  if mode not in ('return','reopen'):assert actual[0]>prev[0]
 finally:srv.shutdown()
if __name__=='__main__':
 if len(sys.argv)==3:vm(sys.argv[1],sys.argv[2])
 else:
  with tempfile.TemporaryDirectory() as d:
   for mode in ['play','rejoin','return']:subprocess.run([sys.executable,'-u',__file__,d,mode],check=True)
