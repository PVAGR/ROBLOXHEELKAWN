"""Run the actual Luau choice, board, route and receipt code with deterministic mock Ollama replies."""
from TEST_RETURN_301 import Driver,T,H,adapt,mock,literal
import model_bridge as bridge
import tempfile,json,sqlite3,contextlib
from pathlib import Path
from unittest.mock import patch
import VERIFY_WORLD as verifier

class Ollama(bridge.Backend):
 @classmethod
 def model_fingerprint(cls,m):return "fixture"
 @classmethod
 def call(cls,path,payload,timeout):
  p=json.loads(payload['messages'][-1]['content'])['observation']
  assert p['hall']['people']=='Varkesh'
  if 'format' in payload:
   goal,place={'Kesh':('raidStore','Lapis Ford'),'Orri':('tradeSalt','Emberfell'),'Tavik':('tradeSalt','The Fork'),'Zurra':('quarrySalt','salt')}[p['name']]
   offered=p['exactOptions']
   target=next(o for o in offered if o['action']==goal and place in o['detail'])
   content=json.dumps(dict(action=target['token'],goal='Visit '+place,prediction='Bring supplies home',reflection='Remember '+place))
  else:
   assert len(p['hall']['memory'])>=3 and p['hall']['priorReason'].startswith('Remember')
   content='ADVICE coordination\nDear Richard, this is a simulated report from '+p['name']+'.'
  return {'message':{'content':content},'done':True,'model':bridge.MODEL,'done_reason':'stop'}
class Test(Driver):
 def handle(self,msg):
  kind,raw=msg.split('|',1)
  if kind=='world':
   self.world=json.loads(raw);return 'true'
  p=json.loads(raw)
  if kind=='receipt':
   res=bridge.receipt_batch(home,p)
   assert len(res['acked'])==len(p),res
  else:
   p=bridge.validate(kind,p)
   res=bridge.ResidentMind(home,p).infer(kind,p,Ollama)
  return literal(res)
def module(n):return 'local '+n+'=(function()\n'+adapt((H/(n+'.luau')).read_text())+'\nend)()\n'
code=(T/'engine.lua').read_text()+mock+''.join(module(n) for n in ['GenesisBrain','CreatorBoard','RiverCouncil','DeepRoad'])+r"""
local B,C,R,D=GenesisBrain,CreatorBoard,RiverCouncil,DeepRoad
game.Players.LocalPlayer=new('Player',game.Players)
workspace:SetAttribute("HeelKawnGenesisModel",true)
workspace:SetAttribute("HeelKawnCreatorBoardDisabled",false)
B.beginHost(nil,true);B.shadow.enabled=true
local b=C.new()
R.init({world=workspace,letters=b,people={},tick=0,branches={},center=V(400,52,1301),pool={wood=1,stone=7,food=4},ground=function(x,z)return V(x,60,z)end,clear=function()return true end,found=function(i,k)return {} end,record=noop,refresh=noop,open=noop,marker=function()return new('Part',workspace)end})
D.excavate()
local geo={heightAt=function(x,z)return 52 end}
D.init(workspace,geo,R,nil,0,B,C)
assert(D.caveFloor(88,575,15)==12 and D.caveFloor(-72,551,22)==20 and D.caveFloor(0,654,15)==12)
C.council=R;D.pauseLocal=true
B.proposalObserver=function(payload,result,village) assert(C.recordProposal(b,payload,result,village)) end
B.proposalStatus=function(id,status) C.proposalStatus(b,id,status) end
B.request=function(kind,p)
 local q=kind=='receipt' and p or assert(B.hostObservation(p))
 local answer=pipe(kind..'|'..json(q))
 assert(answer:sub(1,6)~='BROKEN',answer)
 return assert(load('return '..answer,'row','t',{}))()
end
for _,p in ipairs(D.people) do assert(#D.offers(p)>=10) end
for tick=1,41 do
 clock=clock+.4
 D.step(tick,'clear')
 B.shadowCall("sweep",D.people,tick)
end
for i,p in ipairs(D.people) do
 assert(p.soul.decisions==1 and p.task and p.task.genesisExact.entered,p.name.." did not enter a decision")
 assert(not D.commit(p,D.offers(p)[1],p.soul.trace,D.offers(p),42))
end
print("PASS four independent scheduled decisions through the normal simulation clock")
assert(#b.proposals==4)
local s=D.state
assert(s.salt==4 and s.folk[1].trip.target==3 and s.folk[2].trip.target==2 and s.folk[3].trip.target==1)
workspace:SetAttribute("HeelKawnGenesisModel",false)
local food={}
for i,t in ipairs(R.towns)do food[i]=t.pool.food end
for k=42,530 do D.step(k,"clear") end
for i,t in ipairs(R.towns)do assert(t.pool.food==food[i]-1,t.name) end
assert(s.folk[1].contacts[3].at and not s.folk[1].contacts[2].at)
assert(s.folk[1].trip.returning and s.folk[1].cargo==1)
local cargo=0
for i,p in ipairs(D.people)do cargo=cargo+p.soul.cargo end
local seen=s.food
s.meal=2000
for k=531,1250 do D.step(k,"clear") end
assert(s.food==seen+cargo and s.salt==6)
B.flushExact()
assert(B.stats.exactQueued==0 and B.stats.exactEntered==4)
assert(B.shadow.errors==0)
workspace:SetAttribute("HeelKawnGenesisModel",true)
for i,p in ipairs(D.people) do
 assert(not p.soul.trip and p.soul.journeys==1)
 clock=clock+50
 C.step(b,{},1260+i,B,'clear',function(p) return true end)
 assert(#b.rows==i,b.status)
 assert(b.rows[i].authorId==p.identityKey and b.rows[i].village=='varkesh')
end
assert(C.restore(C.new(),C.export(b)))
print("PASS exact target selection for 4 goblins, three separate stores, salt and cargo conservation, individual contacts and letters")
pipe('world|'..json({deepRoad=s,creatorBoard=C.export(b),run=B.session()}))
s.trust=2
for _,o in ipairs(D.offers(D.people[1])) do assert(o.type~='raidStore' or o.destination~=1) end
local p=D.people[1]
local prior=R.towns[3].pool.food
R.state.projects[3].lit=true
p.soul.trip={target=3,kind='raidStore',distance=5000,started=1270}
D.step(1280,'clear')
assert(p.soul.trip.returning and p.soul.cargo==0 and R.towns[3].pool.food==prior)
local old=s.folk[1].memory
local m=s.folk[1].trip.distance
D.init(workspace,geo,R,s,1280,B,C)
assert(D.people[1].soul.trip.distance==m and D.people[1].soul.memory==old)
print("PASS truce gate, defended target and mid-trip reconstruction")
"""
with tempfile.TemporaryDirectory() as td:
 home=Path(td)/'Resident_Minds'
 d=Test(None)
 d.run(code)
 assert len(list((home/d.world['run']).glob('*.sqlite3')))==4
 for file in (home/d.world['run']).glob('*.sqlite3'):
  with contextlib.closing(sqlite3.connect(file)) as db:
   assert db.execute('SELECT count(*) FROM traces where applied is not null and outcome is not null').fetchone()[0]==1
   assert db.execute('select count(*) from inference_attempts where error is null').fetchone()[0]==2
 print("PASS production prompt and response path with simulated Ollama, four isolated resident stores, applied and outcome receipts")
 # Compare the board serialized by Lua with each live-schema database.
 def tables(a):
  if isinstance(a,list):return {i:tables(x) for i,x in enumerate(a,1)}
  if isinstance(a,dict):return {k:tables(x) for k,x in a.items()}
  return a
 import io
 data=tables(d.world)
 data.update(hostLineage={'run':d.world['run']},accounts={},construction={'components':{}},people={},riverCouncil=dict(ids={1:1,2:2},edges={i:dict(a=i,b=i%3+1,status='pending') for i in (1,2,3)}),settlements={i:dict(name='test'+str(i),members={}) for i in (1,2)})
 with patch.object(verifier,'health',return_value=d.world['run']),patch.object(verifier,'checkpoint',return_value=(1,1290,'test',data)):
  out=io.StringIO()
  with contextlib.redirect_stdout(out):verifier.audit(home.parent)
  assert 'HALL VERIFIED' in out.getvalue(),out.getvalue()
  data['creatorBoard']['rows'][1]['text']='swap'
  out=io.StringIO()
  with contextlib.redirect_stdout(out):verifier.audit(home.parent)
  assert 'HALL PENDING' in out.getvalue()
 print("PASS Hall monitor all four exact entries, deliveries and rejection of mismatched letter")
