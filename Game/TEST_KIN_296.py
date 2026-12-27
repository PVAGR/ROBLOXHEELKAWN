"""Deterministic portable integration. No live model or native physics."""
from pathlib import Path
exec(Path('TEST_HALL_296.py').read_text().split('with tempfile.TemporaryDirectory() as td:')[0])
class FamilyTest(Test):
 def handle(self,msg):
  if msg.startswith('decode|'):return literal(json.loads(msg[7:]))
  return super().handle(msg)
class KinBackend(Ollama):
 @classmethod
 def call(cls,path,payload,timeout):
  p=json.loads(payload['messages'][-1]['content'])['observation']
  assert p['identity']=='varkesh:Isha' and p['hall']['family']['stage']=='young'
  assert len(p['hall']['family']['parents'])==2
  if 'format' in payload:
   assert all(o['action'] in ('keepWatch','learnCraft') for o in p['exactOptions'])
   token=next(o['token'] for o in p['exactOptions'] if o['action']=='keepWatch')
   content=json.dumps(dict(action=token,goal='Observe the hall',prediction='I will finish watch',reflection='Learn from watching'))
  else:
   assert p['perspective']['intention']['observed'] is True
   content='ADVICE learning\nDear Richard, I am Isha and I have finished a watch. Please check the teaching hours.'
  return {'message':{'content':content},'done':True,'model':bridge.MODEL,'done_reason':'stop'}
Ollama=KinBackend
code=code.split('for _,p in ipairs(D.people) do assert(#D.offers')[0]+r"""
workspace:SetAttribute("HeelKawnGenesisModel",false)
D.pauseLocal=false
local s=D.state
local function restore(k)
 local q=assert(load('return '..pipe('decode|'..json(s)),'restore','t',{}))()
 assert(q~=s and q.ward~=s.ward)
 D.init(workspace,geo,R,q,k,B,C)
 s=D.state
 assert(#D.people==#s.folk and #R.census(4)==#s.folk)
 for i,p in ipairs(D.people) do assert(p.soul==s.folk[i] and p.identityKey=='varkesh:'..p.name) end
end
local halfway,pregnant,chosen,reported=false,false,false,false
local ids={}
for k=1,4000 do
 clock=clock+.4
 D.step(k,'clear')
 assert(s.food>=0 and s.salt>=0 and #s.folk+s.ward.expected<=12)
 if not halfway and s.ward.lots[1] and s.ward.lots[1].stage==2 then
  local q=s.ward.lots[1];local paid=s.salt
  restore(k)
  assert(s.ward.lots[1].stage==2 and s.salt==paid and D.lots[1] and s.folk[q.builder].trip.site==1)
  halfway=true
 end
 if not pregnant and s.ward.expected>0 then
  restore(k);pregnant=true
 end
 if s.folk[5] and not chosen and k>=s.folk[5].next then
  local p=D.people[5];assert(not p.soul.adult and not p.soul.trip)
  assert(not D.commit(p,{type='raidStore',destination=1},nil,{},k))
  workspace:SetAttribute("HeelKawnGenesisModel",true)
  local opts=D.offers(p)
  B.advice(p,opts,k,C,'clear')
  local option,id=B.advice(p,opts,k,C,'clear')
  assert(option and id and D.commit(p,option,id,opts,k),'No exact youth offer')
  workspace:SetAttribute("HeelKawnGenesisModel",false)
  chosen=true
 elseif chosen and not reported and not s.folk[5].trip then
  local p=D.people[5]
  assert(p.soul.decisions==1 and p.spark.genesis.intention.observed==true)
  B.flushExact()
  workspace:SetAttribute("HeelKawnGenesisModel",true)
  C.step(b,{},k,B,'clear',function(who) return who==p end)
  assert(#b.rows==1 and b.rows[1].authorId=='varkesh:Isha' and b.rows[1].village=='varkesh',b.status)
  assert(C.restore(C.new(),C.export(b)))
  workspace:SetAttribute("HeelKawnGenesisModel",false)
  reported=true;restore(k)
  print("PASS new child identity, youth-only exact choice, recorded goal and result, isolated board delivery via mock Ollama")
 end
 if k%800==0 then print("Tick",k,"people",#s.folk,"lots",#s.ward.lots,"pantry",s.food,"expecting",s.ward.expected) end
end
assert(halfway and pregnant and chosen and reported)
restore(4000)
assert(#s.folk==12 and #s.ward.lots==11 and s.ward.expected==0 and not s.ward.active)
local grand=0
for i,r in ipairs(s.folk) do
 assert(not ids[r.identityKey]);ids[r.identityKey]=true
 assert(r.adult and #r.children<=3 and #r.memory<=24)
 if i>4 then
  assert(r.lessons>=2 and r.role~='young learner' and s.ward.lots[r.home].child==i)
  for _,j in ipairs(r.parents) do
   local a=s.folk[j];assert(r.line[a.name] and (a.children[1]==i or a.children[2]==i or a.children[3]==i))
   if j>4 then grand=grand+1 end
  end
 end
 if r.partner then
  local o=s.folk[r.partner]
  assert(o.partner==i and not r.line[o.name] and not o.line[r.name])
  for key in pairs(r.line) do assert(not o.line[key]) end
 end
 if i~=5 then assert(r.decisions==0) end
end
assert(grand>0)
local visits=0
for _,r in ipairs(s.folk) do if r.heard then visits=visits+1;assert(r.heard.from and r.heard.story) end end
assert(visits>0 and D.lots[s.folk[5].home]:FindFirstChild("Household"))
print("PASS physical family visits, inherited door seals and stories marked as hearsay",visits)
local first=D.observe(D.people[5],4000).hall.family
assert(first.homes==8 and first.terraces==2 and first.schools==1 and #first.traditions==3)
assert(D.caveFloor(8,863,15)==12 and D.caveFloor(-15,863,15)==12)
for i,q in ipairs(s.ward.lots) do assert(q.stage==3 and q.finished and D.lots[i]) end
print("PASS staged construction, reserved food, two generations, lineage exclusions, 12 individual lives, school, terraces and 8 homes")
D.pauseLocal=true
for k=4001,4250 do D.step(k,'clear') end
assert(not s.ward.customs[3].since)
s.salt=3
local t=4250
for n=1,3 do
 local p=D.people[n];local target=R.towns[n]
 target.pool.food=6;target.pool.stone=0
 local opts=D.offers(p);local selected
 for _,o in ipairs(opts) do if o.type=='tradeSalt' and o.destination==n then selected=o end end
 assert(D.commit(p,selected,nil,opts,t))
 while p.soul.trip do t=t+1;assert(t<8000);D.step(t,'clear') end
 assert(target.pool.food==5 and target.pool.stone==1)
end
assert(s.ward.customs[3].since and s.ward.customs[3].voices==3)
restore(t)
assert(#D.observe(D.people[1],t).hall.family.traditions==4)
print("PASS four distinct traditions through real work, shared adoption, bounded journal and physical reconstruction")
local worker={spark={projects={shelter={status='active',imagination={pendingCost={wood=5}}}}},inventory={wood=3},needs={hunger=.9,energy=.8},task={type="chop",resourceTarget={name='Tree16'}},sparkState=function(self)return self.spark end}
local function weights(tick)
 local opts={{type="chop",resourceTarget={name="Tree16"},weight=1},{type="chop",resourceTarget={name="Tree17"},weight=1},{type="mine",weight=1}}
 B.reflect(worker,opts,tick)
 return opts[1].weight,opts[2].weight
end
for k=1,2 do B.outcome(worker,'chop',false,k,nil,'journey') end
local bad,better=weights(3);assert(bad<1 and better>1)
worker.inventory.wood=5
local x,y=weights(4);assert(y==1 and x<1)
worker.needs.hunger=.1;assert(weights(5)==1);worker.needs.hunger=.9
assert(weights(400)==1)
B.outcome(worker,'chop',true,6,nil,'work');assert(weights(7)==1)
assert(#worker.spark.genesis.workJournal==3)
print("PASS individual learning, different tree, funded cost, hunger guard, expiry and successful retry")
"""
with tempfile.TemporaryDirectory() as td:
 home=Path(td)/'Resident_Minds'
 FamilyTest(None).run(code)
 assert len(list(home.rglob('*.sqlite3')))>=1
