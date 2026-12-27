from pathlib import Path
import sys
sys.path.insert(0,'Merge_FirstLight/Tests')
from portable import H,adapt,run
mock=r'''
local V={} V.__index=function(a,k) if k=='Magnitude' then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) end end
local function vec(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0,__type='Vector3'},V) end
V.__add=function(a,b) return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
V.__sub=function(a,b) return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
local C={} C.__mul=function(a) return a end
local function cframe() return setmetatable({},C) end
Vector3={new=vec};Vector2={new=function(x,y) return {X=x or 0,Y=y or 0,__type="Vector2"} end};CFrame={new=cframe,Angles=cframe};Color3={fromRGB=function() return {} end};UDim2={fromOffset=function() return {} end,fromScale=function() return {} end}
Instance={new=function(kind)
 local props={ClassName=kind}
 if kind=="ProximityPrompt" then props.Triggered={Connect=function(_,fn) props.callback=fn end} end
 return setmetatable({}, {__index=props,__newindex=function(_,k,value)
  local expected=kind=="ProximityPrompt" and k=="UIOffset" and "Vector2" or kind=="BillboardGui" and k=="StudsOffset" and "Vector3"
  if expected then assert(type(value)=="table" and value.__type==expected,kind.."."..k..": "..expected.." expected, got "..tostring(type(value)=="table" and value.__type or type(value))) end
  props[k]=value
 end})
end}
Enum={Material={},KeyCode={},Font={}}
'''
test=r'''
local people={}
local function person(id,x,z,isPlayer)
 local p={identityKey=id,alive=true,isPlayer=isPlayer,name=id,inventory={berries=9,food=9}}
 p.model={PrimaryPart={Position=Vector3.new(x,46,z)}};people[#people+1]=p;return p
end
local state={horses={}}
local water=function(x,z) return x>60 and x<70 end
local sys=B.new({state=state,ground=function(x,z) if water(x,z) then return nil end return Vector3.new(x,43,z) end,homes={{x=0,z=0}}})
local data=state.beasts
assert(#data.list==5,'three horses and two hounds')
for _,a in pairs(sys.actors) do
 assert(#a.prompts==2)
 for i,q in ipairs(a.prompts) do
  assert(q.UIOffset.__type=='Vector2' and q.UIOffset.X==0 and q.UIOffset.Y==(i-1)*-72)
  assert(q.Parent==a.core and type(q.callback)=='function')
 end
end
print('PASS all horse and hound prompt offsets and event wiring')
local me=person('me',0,0,true)
local worst,prev=0,{}
local function frames(n)
 for i=1,n do
  sys:move(.05)
  if i%8==0 then sys:think(people,i//8) end
  for _,r in ipairs(data.list) do
   local q=prev[r.id]
   if q and not (sys.actors[r.id].rider) then worst=math.max(worst,math.sqrt((r.x-q.x)^2+(r.z-q.z)^2)) end
   assert(not water(r.x,r.z),'walked into water')
   prev[r.id]={x=r.x,z=r.z}
  end
 end
end
local function place(p,x,z) p.model.PrimaryPart.Position=Vector3.new(x,46,z) end
frames(100)
local horse=sys.actors[1]
for i=1,3 do place(me,horse.row.x,horse.row.z);sys:offer(me,horse);frames(90) end
assert(horse.row.owner=='me' and horse.row.trust==3,'tamed after three offerings')
assert(me.inventory.berries==6)
place(me,horse.row.x+1,horse.row.z);assert(sys:toggle(me):find('Up on') and me.hkMounted)
for i=1,100 do place(me,horse.row.x+.9,horse.row.z);sys:move(.05) end
prev={}
local lx,lz=horse.row.x,horse.row.z
assert(lx>70,'rode past the water band')
water=function() return false end
sys:toggle(me);assert(not me.hkMounted and sys.actors[1]==horse,'same horse remains after dismount')
horse.row.stay=true;frames(100);assert(math.sqrt((horse.row.x-lx)^2+(horse.row.z-lz)^2)<4,'waits where left')
prev={};place(me,lx-120,lz);local x0=horse.row.x;assert(sys:toggle(me):find('coming') and not me.hkMounted)
frames(20);assert(horse.row.x<x0 and horse.row.x>lx-60,'walks to the caller instead of appearing')
frames(500);assert(math.abs(horse.row.x-me.model.PrimaryPart.Position.X)<14,'arrives '..lx..' '..horse.row.x..' '..horse.row.z..' '..me.model.PrimaryPart.Position.X)
-- a resident whose next waypoint is close must not flicker on and off the horse
local npc=person('npc',0,40,false)
local second=sys.actors[2]
second.row.owner='npc';second.row.x,second.row.z=0,40;npc.navigation={target=Vector3.new(-200,46,40)};npc.moveTarget=Vector3.new(3,46,40)
local changes,last=0,false
for t=1,60 do
 npc.moveTarget=Vector3.new(npc.model.PrimaryPart.Position.X-((t%2==0) and 4 or 30),46,40)
 sys:think(people,t);for f=1,8 do sys:move(.05) end
 if (npc.hkMounted==true)~=last then changes=changes+1;last=npc.hkMounted==true end
 place(npc,npc.model.PrimaryPart.Position.X-2,40)
end
assert(changes==1 and npc.hkMounted,'mounted once and stayed: '..changes)
assert(worst<=29*.05+.01,'no animal ever jumped: '..worst)
local hound=sys.actors[4];place(me,hound.row.x,hound.row.z);for i=1,3 do sys:offer(me,hound);frames(90);place(me,hound.row.x,hound.row.z) end
assert(hound.row.owner=='me','hound tamed with food')
local again=B.new({state=state,ground=function(x,z) return Vector3.new(x,43,z) end,homes={{x=0,z=0}}})
assert(#data.list==5 and again:owned('me','horse') and again:owned('me','hound'),'reload keeps the same animals')
do
 local st={horses={}};local told
 local s=B.new({state=st,ground=function(x,z) if x>10 and x<20 then return nil end return Vector3.new(x,43,z) end,homes={},notify=function(_,t) told=t end})
 local _,row=s:add('horse',0,0,1);row.owner='far';row.trust=3
 local p={identityKey='far',alive=true,isPlayer=true,name='far',inventory={},model={PrimaryPart={Position=Vector3.new(50,46,0)}}}
 s:toggle(p)
 for i=1,200 do s:move(.05);if i%8==0 then s:think({p},i//8) end;assert(row.x<=10,'entered water') end
 assert(told and told:find('way across'),'says it cannot cross')
end
print('PASS water stops the horse and the caller is told')
print('PASS taming, riding, waiting, calling, no teleport, no flicker, no water, save and reload')
'''
src=adapt((H/'Beasts.luau').read_text())
run(mock+'\nlocal B=(function()\n'+src+'\nend)()\n'+test)
