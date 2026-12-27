"""Replay contrasting community registers through ResidentMind with a deterministic GUID double."""
import sys
sys.path.insert(0,'Merge_FirstLight/Tests')
from portable import H,run,adapt
run('local M=(function()\n'+adapt((H/'ResidentMind.luau').read_text())+'\nend)()\n'+r'''
table.clone=table.clone or function(t)local x={} for k,v in pairs(t) do x[k]=v end return x end
local id=0
game={GetService=function()return {GenerateGUID=function() id=id+1;return string.format("%032x",id)end}end}
local places={"The Fork","Emberfell","Lapis Ford","Hall of Salt"}
local function replay(b,challenge,quiet)
 local m={people={},turns={},phase="turn",village="concord",challenge=challenge}
 for i,name in ipairs({"Wanderer2 Reed","HeelKawnian5 Stone","HeelKawnian7 Oak","Tavik"}) do
  local mem={}
  local p={identityKey=name,name=name,profession=({"Miner","Woodcutter","Farmer","Miner"})[i],sparkState=function()return mem end}
  if i==4 then p.soul={craft=3} end
  m.people[i]={identity=name,home=i,name=name,person=p}
 end
 local lines={}
 for i,a in ipairs(m.people) do
  m.index=i;b[i].community=places[i];local r=M.reply(m,{publicWorks=b[i]})
  if not quiet then print(a.name,r.text) end
  assert(not lines[r.text] and not r.text:find('HeelKawnian') and not r.text:find('tick') and not r.text:find('work steps'))
  assert((i==1 and r.quote=="") or (i>1 and r.quote~="" and m.turns[i-1].text:find(r.quote,1,true)))
  if i==4 then assert(not r.text:find("no workshop")) end
  lines[r.text]=true;r.name=a.name;r.register=b[i];table.insert(m.turns,r);M.heard(m,r)
 end
 m.phase="report";m.index=1;local r=M.reply(m,{});local project=assert(M.plan(m,r.priority))
 if not quiet then print(r.text) end
 local agenda=M.options(m,{})
 assert(agenda.vote==r.priority and agenda.job==project.work and agenda.beneficiary==project.where)
 assert(r.text:find(project.where,1,true) and r.text:find(project.work,1,true))
 return project,m
end
local function set()
 local b={}
 for i=1,4 do
  b[i]={residents=3,homes=4,farms=3,workshops=1,sharedFood=18,stone=10,timber=16,planted=3,ripe=1}
 end
 b[4]={residents=16,homes=13,workshops=0,schools=1,saltStone=16,farms=4,sharedFood=80,housing={unhoused=0}}
 return b
end
local b=set();local plan,m=replay(b)
assert(plan.action=="bundle" and plan.home==1 and plan.support>=2)
assert(m.turns[3].priority=="Fields" and m.turns[4].priority~="Homes")
local b=set();b[1].farms=0;b[1].sharedFood=0;b[2].unhoused=2;b[3].ripe=0;b[4].housing={unhoused=2,vacant=1}
local plan,m=replay(b);assert(m.ideas[4].action=="settleHome")
local b=set();for _,x in ipairs(b) do x.damage=1 end
assert(replay(b,nil,true).action=="repair")
local b=set();local plan=replay(b,{kind="Works",count=0},true);assert(plan.kind~="Works")
for i=1,140 do
 local b=set()
 for j,x in ipairs(b)do
  x.farms=(i+j)%3;x.homes=(i*j)%6;x.sharedFood=(i+j)%18;x.spares=(i+j)%3;x.workshops=(i+j)%2;x.damage=i%13==0 and 1 or 0
 end
 b[4].housing={unhoused=i%4,vacant=i%2};b[4].saltStone=i%3;b[4].schools=i%2
 local plan,m=replay(b,nil,true)
 assert(plan.home>=1 and plan.home<=4 and plan.action)
end
print("PASS 144 meetings, factual choices, meaningful last-turn links, challenges and exact village selection")
''')
