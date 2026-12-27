"""Portable two-process restart using real world scripts, WS and SQLite. Engine service mocks."""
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
  parts.append('for i=1,'+str({'rejoin':30100,'return':60000,'widen':99000,'upgrade':90000,'reopen':120000,'npc':193010,'plans':180000,'watch':160000}[mode])+' do game:GetService("HttpService"):GenerateGUID(false) end')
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
 parts.append(play.split('assert(serializeWorld().simTick==0)')[0]+r'''
local w=worldFixture
local T=HKDiag.town
local R=HKDiag.river
local tick=serializeWorld().simTick
assert(T and T.state)
local function same(a,b,label)
 if type(a)~=type(b) then error(label.." type mismatch") end
 if type(a)=='table' then
  for k,v in pairs(a)do same(v,b[k],label..'.'..tostring(k))end
  for k in pairs(b)do assert(a[k]~=nil,label..'.'..tostring(k)..' added') end
 else assert(a==b,label..' '..tostring(a)..' vs '..tostring(b))end
end
if previous then
 local old=assert(w.save.Continuity.inspect(previous))
 local fresh=serializeWorld()
 assert(old.simTick==fresh.simTick)
 for _,key in ipairs({"inventory","needs","position","skills","heritage"}) do same(old.accounts["123"][key],fresh.accounts["123"][key],key) end
 for _,key in ipairs({"construction","simTick","deepRoad","creatorBoard","stockpile"}) do same(old[key],fresh[key],key) end
 if old.riverCouncil.districts then same(old.riverCouncil.districts,fresh.riverCouncil.districts,"districts") end
 print("PASS saved inventory, skills, location, tick, Varkesh, boards, components, plans",tick,#T.state.buildings,w.construction.count())
end
''')
 if mode=='play' and os.environ.get("HK_SOAK_301"):
  parts.append(r'''
press("Observe new world");pump(20)
local last=0
for cycle=1,15 do
 pump(360)
 local n=serializeWorld().simTick
 print("Observer test",cycle,"tick",n,"buildings",#T.state.buildings,"halls",workspace:GetAttribute("HeelKawnGatheringHallCount"))
 assert(not Survival.clockFault and n>last,"clock paused")
 last=n
end
assert(last>426)
assert(not T.moveFault)
for i=1,3 do
 local count=0
 for _,q in ipairs(T.state.buildings) do if q.town==i then count=count+1 end end
 print("Autonomous orders",R.towns[i].name,count)
end
print("PASS portable observer clock",last)
''')
 elif mode=='play':
  parts.append(r'''
-- Reproduce a blocked first lot before inhabitants spend their starting timber.
local block=R.towns[1].center
local oldWorkshop=Survival.workshop
Survival.workshop={x=block.X-46,z=block.Z-42,hx=8,hz=8,layout="grand",rows={}}
assert(#T.state.buildings==0)
for i=1,3 do
 assert((R.towns[i].center-R.towns[i%3+1].center).Magnitude>2000)
 print("Town",i,R.towns[i].name,#R.census(i))
end
for _,case in ipairs({{1,1,11,42,"bed","chest"},{3,1,4,7,"bed"},{2,1,13,12,"bed","workbench"},{3,2,9,4,"bed","workbench"}}) do
 local a=R.census(case[1])[case[2]]
 a.inventory.wood=case[3];a.inventory.fiber=case[4];a.needs.energy=.8;a.needs.hunger=.9
 for n=5,#case do
  local kind=case[n]
  a.task={type="furnish",kind=kind}
  local before=a.inventory.wood
  Survival.executeFurnishing(a,a.task)
  local last=a:sparkState().facilities and a:sparkState().facilities[kind]
  if not last then local ok,note=T.build(a,kind,1,1,0);error("Fixture "..kind.." failed "..tostring(note)) end
  local r=w.construction.getComponent(last.id)
  assert(r and r.progress==1 and r.type==kind and w.construction.getOverheadCover(r.position,r.position.Y+4))
  assert(a.inventory.wood==before-w.construction.getComponentType(kind).cost.wood)
  assert(#w.construction.facilityPoints(kind,r.position,r.rotationY,1)>0,"no standing points")
  if case[1]==1 then assert(math.abs(r.position.X-Survival.workshop.x)>8 or math.abs(r.position.Z-Survival.workshop.z)>8) end
  local paid=a.inventory.wood;local total=w.construction.count()
  local success,note=T.build(a,kind,1,1,0)
  assert(success and note=="Already installed." and paid==a.inventory.wood and w.construction.count()==total)
  print("PASS funded fixture",case[1],kind,r.position.X,r.position.Z)
 end
end
Survival.workshop=oldWorkshop
print("PASS reserved workshop bypass and duplicate charge prevention")
press("Play new world")
assert(not player.observerMode)
for size=4,1,-1 do
 local cost=({16,24,32,48})[size]
 player.inventory.wood=cost
 local ok,msg,rows=T.build(player,"House",size%3+1,size,5)
 assert(ok,msg)
 assert(player.inventory.wood==0)
 print("PASS plan",size,#rows,cost)
end
local ok=T.build(player,"House",1,1,5);assert(not ok)
player.inventory.wood=16
local ok,msg=T.build(player,"Workshop",1,1,6);assert(ok,msg)
print("PASS workshop and refusal")
local board=HKDiag.creatorBoard
assert(not T.R.boardReady("concord"))
press("Councils");press("Refresh");press("Councils")
for n=6,138,6 do T.civicStep(n) end
assert(T.state.works[5].labor==0)
for n=144,360,6 do T.civicStep(n) end
for i=1,5 do
 local d=T.handle(player,"board",i,360,false)
 assert(d.type=="creatorBoardOpen",i)
 assert(board.mountLive(HKDiag.creatorLetters,d.village,w.construction))
 assert(T.halls[i].stage==4)
 print("PASS completed hall",i,d.village,T.state.works[i].builder)
end
local origin=root.CFrame
local horse
for _,a in pairs(T.beasts.actors) do if a.row.kind=="horse" and not a.row.owner and not horse then horse=a end end
local function beside() root.CFrame=CFrame.new(Vector3.new(horse.row.x,horse.row.y+3,horse.row.z)) end
player.inventory.berries=3
beside();T.handle(player,"ride",1,360,true);assert(player.inventory.berries==3,"ride stays locked")
for offering=1,3 do beside();T.handle(player,"ride",1,360+offering,false);for f=1,100 do T.beasts:move(.05) end end
assert(horse.row.owner==player.identityKey and player.inventory.berries==0,"three offerings tame a horse")
beside();press("Councils");press("Tame / Ride / Dismount");pump(2)
assert(player.hkMounted and T.speed(player,16,361)==31)
do -- ride there on the ground; a sudden relocation would rightly leave the horse behind
 local from,to=root.Position,T.caches[1]+Vector3.new(0,3,0)
 local n=math.ceil((to-from).Magnitude/3)
 for k=1,n do local x=from+(to-from)*(k/n);local g=T.R.ground(x.X,x.Z);root.CFrame=CFrame.new(Vector3.new(x.X,g and g.Y+3 or x.Y,x.Z));T.beasts:move(.1) end
 root.CFrame=CFrame.new(to);T.beasts:move(.1)
end
press("Touch a nearby rune cache");pump(2)
assert(not player.hkMounted and player.deepTrade and player.deepTrade.silver==10 and T.speed(player,16,361)==22,"horse waits above ground; windstep still applies")
press("Touch a nearby rune cache");pump(2)
assert(player.deepTrade.silver==10)
press("Tame / Ride / Dismount");pump(2)
assert(not player.hkMounted and T.speed(player,16,900)==16)
root.CFrame=origin
print("PASS ride lock, taming, windstep, silver, repeat refusal and dismount")
local fake={enabled=function()return true end,available=function()return true end,reserve=function()return true end,release=function()end,session=function()return "sim" end,receipts=function()return {} end}
local calls=0
fake.request=function(kind,snap)
 assert(kind=="letter" and snap.meeting)
 local run=T.assembly.run;assert(run and #run.people==#snap.meeting.participants)
 for k,a in ipairs(run.people) do
  local h=T.halls[run.j.site]
  assert(a.body==a.person.model and a.root.Anchored and a.person.councilDuty)
  if k==1 and snap.meeting.phase=="report" then
   assert(a.q.phase=="writing" and (h.board.Position-a.root.Position).Magnitude<4.25)
  else assert(a.q.phase=="seated" and (a.root.Position-h.chairs[a.q.slot].Position).Magnitude<1.9) end
 end
 calls=calls+1
 return {priority="Works",quote=#snap.meeting.turns==0 and "" or "Fixture",model="qwen3.5:9b",traceId=string.rep("a",32),contextDigest=string.rep("a",64),write=true,text="Fixture "..snap.name.." "..snap.meeting.phase}
end
local saveRound=T.state.round
local before=T.state.next
local ok=0
local old=board.enabled
board.enabled=function()return true end
for i=1,5 do
 local memory=board.new()
 T.state.round=i;T.state.next=0
 local first=calls;local origins={};local last={};local mounted={}
 for n=1,5400 do
  if n%3==1 then T.meeting(board,memory,n,fake,"Clear") end
  if not T.state.journey then
   assert(#memory.rows==1,"No letter "..i.." "..tostring(T.latest).." / "..tostring(T.state.works[i].result).." / "..memory.status)
   break
  end
  for _,a in ipairs(T.assembly.run.people) do
   local pos=a.root.Position
   if not origins[a.root] then origins[a.root]=pos end
   if last[a.root] then assert((pos-last[a.root]).Magnitude<3.5,"Skipped leg "..a.name) end
   last[a.root]=pos
   if a.q.mounted then mounted[a.root]=true end
  end
  T.assembly.move(.1)
  if n==2 then assert(calls==first) end
 end
 assert(not T.state.journey,"Trip stalled "..i.." "..tostring(T.halls[i].live))
 for rootPart,pos in pairs(origins) do
  assert((rootPart.Position-pos).Magnitude<.12 and not rootPart.Parent:GetAttribute("CouncilDuty"),"Return failed")
  assert((mounted[rootPart]==true)==(i==5))
 end
 local row=assert(memory.rows[1],"Missing meeting "..i.." "..memory.status)
 assert(row.attendance and #row.attendance.roll==calls-first-1)
 assert(row.authorId==row.evidence.meeting.participants[1].identity)
 assert(row.village==T.handle(player,"board",i,360,false).village)
 assert(#row.evidence.meeting.turns==(i==5 and 4 or math.min(8,#R.census(i))))
 assert(board.page(memory,nil,row.village,"advice").rows[1].issueTopic=="meeting")
 print("PASS controlled speaker exchange and leader report",row.village,#row.evidence.meeting.turns)
 local a=T.state.works[i];a.letters=nil;a.chair=nil;a.lastLetter=nil;a.result=nil
end
T.state.round=saveRound;T.state.next=before
board.enabled=old
T.latest=nil
print("PASS five council routes, controlled replies",calls)
press("Plans");player.inventory.wood=16;press("Juniper");pump(1);assert(player.inventory.wood==0)
print("PASS client order paid")

pump(60)
''')
 else:parts.append('press("Load & observe");pump(24)')
 if mode!='reopen':parts.append('press("Save & title");pump(28);assert(HKDiag.restCommitted,tostring(w.save.getSaveInfo().lastError))')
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
   for mode in ['play','reopen']:subprocess.run([sys.executable,'-u',__file__,d,mode],check=True)
