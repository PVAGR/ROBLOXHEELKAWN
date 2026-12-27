"""Deterministic portable integration. No live model or native physics."""
from pathlib import Path
exec(Path('TEST_HALL_299.py').read_text().split('with tempfile.TemporaryDirectory() as td:')[0])
class FamilyTest(Test):
 def handle(self,msg):
  if msg.startswith("newborn|"):
   obs=json.loads(msg[8:])
   assert bridge.hall_identity(obs["name"]) and not bridge.hall_identity("Kori-14")
   return "true"
  if msg.startswith('decode|'):return literal(json.loads(msg[7:]))
  return super().handle(msg)
class KinBackend(Ollama):
 @classmethod
 def call(cls,path,payload,timeout):
  p=json.loads(payload['messages'][-1]['content'])['observation']
  if p['tick']>=6500:
   assert bridge.hall_identity(p['name']) and p['identity']=='varkesh:'+p['name']
   if 'format' not in payload:
    assert p['perspective']['intention']['observed'] is True
    return {'message':{'content':'ADVICE coordination\nThis is a test report from '+p['name']+' after a completed watch in the Hall.'},'done':True,'model':bridge.MODEL,'done_reason':'stop'}
   token=next(o['token'] for o in p['exactOptions'] if o['action']=='keepWatch')
   content=json.dumps(dict(action=token,goal='Guard the crossing',prediction='I can finish a watch',reflection='Remember the watches'))
   return {'message':{'content':content},'done':True,'model':bridge.MODEL,'done_reason':'stop'}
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
for k=1,6000 do
 clock=clock+.4
 D.step(k,'clear')
 assert(s.food>=0 and s.salt>=0 and #s.folk+s.ward.expected<=4+#s.ward.lots)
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
restore(6000)
print("Census",#s.folk,#s.ward.lots,s.food)
assert(#s.folk>12 and #s.ward.lots>12 and s.folk[13].name=="Kori-13")
assert(D.caveFloor(104,688,16)==12)
local later=D.observe(D.people[13],6000)
assert(later.identity=="varkesh:Kori-13" and later.hall.family.home)
pipe('newborn|'..json(later))

local grand=0
for i,r in ipairs(s.folk) do
 assert(not ids[r.identityKey]);ids[r.identityKey]=true
 assert(#r.memory<=24)
 if i>4 then
  assert((not r.adult or r.role~='young learner') and s.ward.lots[r.home].child==i)
  for _,j in ipairs(r.parents) do
   local a=s.folk[j];local linked=false;for _,child in ipairs(a.children) do if child==i then linked=true end end;assert(r.line[a.name] and linked)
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
local first=D.observe(D.people[5],6000).hall.family
assert(first.homes>8 and first.terraces>2 and first.schools==1 and #first.traditions==3)
assert(D.caveFloor(8,863,15)==12 and D.caveFloor(-15,863,15)==12)
for i,q in ipairs(s.ward.lots) do assert(i==s.ward.active or (q.stage==3 and q.finished and D.lots[i])) end
print("PASS staged construction, reserved food, two generations, lineage exclusions, dynamic identities, school, terraces and crosscuts")
D.pauseLocal=true
for k=6001,6500 do D.step(k,'clear') end
assert(not s.ward.customs[3].since)
s.salt=3
local t=6500
for n=1,3 do
 local p=D.people[n];local target=R.towns[n]
 target.pool.food=6;target.pool.stone=0
 local opts=D.offers(p);local selected
 for _,o in ipairs(opts) do if o.type=='tradeSalt' and o.destination==n then selected=o end end
 assert(D.commit(p,selected,nil,opts,t))
 while p.soul.trip do t=t+1;assert(t<10000);D.step(t,'clear') end
 assert(target.pool.food==5 and target.pool.stone==1)
end
assert(s.ward.customs[3].since and s.ward.customs[3].voices==3)
restore(t)
assert(#D.observe(D.people[1],t).hall.family.traditions==4)
print("PASS four distinct traditions through real work, shared adoption, bounded journal and physical reconstruction")
workspace:SetAttribute("HeelKawnGenesisModel",true)
t=t+20
local before=B.stats.exactEntered
for _,p in ipairs(D.people) do
 clock=clock+60;t=t+1
 local opts=D.offers(p);assert(not p.soul.trip and not p.task)
 B.advice(p,opts,t,C,'clear')
 local o,id=B.advice(p,opts,t,C,'clear')
 assert(o and o.type=="keepWatch" and id and D.commit(p,o,id,opts,t),p.name.." missed a turn")
end
workspace:SetAttribute("HeelKawnGenesisModel",false)
for k=t+1,t+48 do D.step(k,"clear") end
for _=1,15 do B.flushExact() end
assert(B.stats.exactQueued==0)
B.coverage(D.people)
assert(B.stats.exactEntered-before==#D.people and workspace:GetAttribute("HKResponses")==#D.people)
for i,p in ipairs(D.people) do assert(p.spark.genesis.intention.observed==true) end
workspace:SetAttribute("HeelKawnGenesisModel",true)
for i,p in ipairs(D.people) do
 clock=clock+600
 local prior=#b.rows
 C.step(b,{},t+50+i,B,'clear',function(who)return who==p end)
 assert(#b.rows==prior+1 and b.rows[#b.rows].authorId==p.identityKey,b.status)
end
assert(C.restore(C.new(),C.export(b)))
local proof=B.audit(D.people,1,t)
print("Audit total, actions, entered, outcomes, letters",proof.total,proof.actions,proof.started,proof.observed,proof.letters)
assert(proof.total==#D.people and proof.actions==proof.total and proof.started==proof.total and proof.observed==proof.total and proof.letters==proof.total)
pipe("world|"..json({run=B.session(),n=#D.people}))
print("PASS separate mock Ollama inference, entry and successful outcome for every resident",#D.people)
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
workspace:SetAttribute("HeelKawnGenesisModel",false)
D.pauseLocal=false
for k=t+49,12000 do
 clock=clock+.4
 D.step(k,"clear")
 assert(s.food>=0 and s.salt>=0 and #s.folk+s.ward.expected<=4+#s.ward.lots)
end
local n=#s.folk
restore(12000)
assert(#s.folk==n and n>=29 and not workspace:GetAttribute("HKCrestWarning"))
print("PASS isolated lower ward at tick 12000, residents and lots",n,#s.ward.lots)
"""
with tempfile.TemporaryDirectory() as td:
 home=Path(td)/'Resident_Minds'
 driver=FamilyTest(None)
 driver.run(code)
 files=list((home/driver.world['run']).glob('*.sqlite3'))
 assert len(files)==driver.world['n']
 for file in files:
  with contextlib.closing(sqlite3.connect(file)) as db:
   assert db.execute('SELECT count(*) FROM traces where applied is not null and outcome is not null').fetchone()[0]>=1
 print('PASS per-resident model ledger count',len(files))
