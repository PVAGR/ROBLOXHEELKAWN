"""Use the real game and physical assembly controller with simulated engine services.
Inject a tutor interruption and late reply. No generated replies are claimed as live Qwen.
"""
import TEST_RETURN_301 as rt
import os,sys,subprocess,tempfile
from pathlib import Path
base=rt.Driver.run
def run(self,text):
 if 'local saveRound=T.state.round' in text:
  text=text.replace('local saveRound=T.state.round',r'''
local mind=HKDiag.genesis.resident
assert(mind and mind==T.mind and not mind.tutor)
local proof=fake.request
local replies=0
local genuine=mind.reply
mind.reply=function(m,snap)
 proof("letter",snap)
 assert(snap.publicWorks.residents>0)
 return genuine(m,snap)
end
fake.resident=mind
fake.session=HKDiag.genesis.session
local stage=1
fake.reply=function() replies=replies+1 end
fake.enabled=function()return stage~=1 end
fake.request=function(kind,snap)
 if stage==2 then return {unavailable=true,error="Chat response lacks explicit terminal completion"} end
 if stage==3 then return {write=true,model="qwen3.5:9b",text="Missing proof"} end
 if stage==4 then return proof(kind,snap) end
 if stage==6 then task.wait(500);return proof(kind,snap) end
 if stage==5 and #snap.meeting.turns==0 then return proof(kind,snap) end
 if stage==5 then return {unavailable=true,error="Inference on hold"} end
 error("Unexpected tutor request")
end
local real=R.letters
local saveRound=T.state.round''').replace(' local memory=board.new()',r'''
 stage=i;mind.qwenFirst=i>1
 local memory=board.new();R.letters=memory''')
  text=text.replace(' print("PASS controlled speaker exchange',r'''
 assert((row.origin=="Resident")==(i~=4))
 assert(row.model==(i==4 and "qwen3.5:9b" or mind.name))
 local turns=row.evidence.meeting.turns
 for j,r in ipairs(turns) do
  if i~=4 and not(i==5 and j==1) then
   assert(r.origin=="Resident" and r.prior==j-1 and r.traceId:sub(1,2)=="R-")
   assert(r.register.residents>0)
   if j>1 then assert(r.quote~="" and turns[j-1].text:find(r.quote,1,true)) end
  end
 end
 local a=T.state.works[i]
 local trial=assert(a.trials[1])
 assert(trial.target==1 and row.project.home and row.project.action==trial.action)
 if i==5 then
  for home=1,4 do
   T.steward.advance(home,"chop",trial.started+2,"fixture")
   T.steward.advance(home,"mine",trial.started+3,"fixture")
  end
  assert(trial.count==0 and a.directive.completed==0,"gathering credited as finished work")
  local home=trial.home
  T.steward.advance(home%4+1,trial.action,trial.started+3,"fixture")
  assert(trial.count==0,"wrong village credited")
  if trial.forResident then
   T.steward.advance(home,trial.action,trial.started+3,"different builder")
   assert(trial.count==0 and a.directive.completed==0,"wrong household credited")
  end
  local actor=trial.forResident or "fixture"
  T.steward.advance(home,trial.action,trial.started+4,actor)
  T.steward.advance(home,trial.action,trial.started+5,"duplicate")
  assert(a.directive.completed==1 and trial.count==1 and trial.recent==actor)
 end
 mind.review(T,i==5 and trial.started+6 or trial.ends+1)
 assert(a.review.met==(i==5) and row.review and #a.trials==0)
 assert(a.review.count==(i==5 and 1 or 0))
 print("PASS measured review",row.review)
 if i==5 then
  assert(row.prior==4 and replies==#T.state.works[4].minutes.speakers+2)
  real.rows[1]=row;real.nextId=2
 end
 print("PASS controlled speaker exchange''')
  text=text.replace('T.state.round=saveRound;T.state.next=before',r'''
R.letters=real;stage=6
local called=T.handle(player,"compare",5,7000,true)
assert(called.challenge and called.challenge.count==1)
local original=real.rows[1]
real.meetingRetry=0
local sent=false
for n=7003,12500 do
 if n%3==1 then T.meeting(board,real,n,fake,"Clear") end
 if real.meeting and real.meeting.waiting and not real.meeting.embedded then sent=true end
 T.assembly.move(.1)
 if not T.state.journey then break end
end
assert(sent and #real.rows==2 and real.rows[2].question and real.rows[2].origin=="Resident",T.latest)
assert(real.rows[1]==original and not T.state.works[5].challenge and not T.state.journey)
local seen={}
for _,turn in ipairs(real.rows[2].evidence.meeting.turns)do
 assert(turn.register.creatorQuestion and not seen[turn.traceId]);seen[turn.traceId]=true
end
print("PASS Richard requested another approach, unreturned request timed out, four distinct resident turns and renewed post")
mind.reply=genuine;mind.qwenFirst=false
local p=R.census(1)[1];local task={};local beforeTest=mind.factor(p,{type="testWood"},1)
assert(beforeTest==1)
mind.begin(p,task,"testWood",nil,10,true)
mind.finish(p,task,"testWood",true,11)
mind.finish(p,task,"testWood",false,11)
local d=p:sparkState().genesis.torres
assert(d.mentored==1 and d.teacherSuccess==1 and mind.factor(p,{type="testWood"},11)>1)
assert(mind.factor(R.census(1)[2],{type="testWood"},11)==1)
for k=1,2 do
 local task={}
 mind.begin(p,task,"testWood",nil,12+k,false)
 mind.finish(p,task,"testWood",false,12+k)
end
assert(mind.factor(p,{type="testWood"},15)<.8)
assert(mind.factor(p,{type="testWood"},500)>mind.factor(p,{type="testWood"},15))
local q={}
mind.begin(p,q,"break",nil,24,false)
p.controlEpoch=(p.controlEpoch or 0)+1
mind.finish(p,q,"break",true,25)
assert(not d.actions["break"])
p.controlEpoch=p.controlEpoch-1
print("PASS independent memory, confirmed teacher weighting, first result, stale body rejection, failures and recovery")
T.state.round=saveRound;T.state.next=before''')
 return base(self,text)
rt.Driver.run=run
if __name__=='__main__':
 if len(sys.argv)==3:rt.vm(sys.argv[1],sys.argv[2])
 else:
  with tempfile.TemporaryDirectory() as d:
   from council_proof_301 import panel
   from VERIFY_WORLD import checkpoint
   from unittest.mock import patch
   root=Path(d);home=root/'My_World';home.mkdir()
   for mode in ['play','reopen']:subprocess.run([sys.executable,'-Bu',__file__,str(home),mode],check=True)
   x=panel(root,5)
   print('Resident panel',x)
   assert x['complete'] and x['resident']==5 and x['matched']==0
   saved=checkpoint(root)
   records=saved[3]['creatorBoard']['rows']
   records[2]['evidence']['meeting']['turns'][3]['quote']='deliberately altered'
   with patch('council_proof_301.checkpoint',return_value=saved):
    y=panel(root,5)
    assert not y['complete'] and y['resident']==4 and not y['speakers'][2]['ok']
    del records[2]
    z=panel(root,5)
    assert not z['complete'] and z['resident']==4 and z['matched']==0
   print('PASS real SQLite readback, altered quote rejected and simulated tutor turn missing its ledger never counted as verified')
