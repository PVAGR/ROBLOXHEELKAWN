"""Walk actual portable controller actors through an interruption, checkpoint and summit.
Studio services and Ollama generation are test doubles. Uses real Lua, bridge and SQLite.
"""
import tempfile,json
from pathlib import Path
import TEST_RETURN_300 as rt
import model_bridge as bridge

class Replies(bridge.Backend):
 @classmethod
 def model_fingerprint(cls,m):return 'assembly-test'
 @classmethod
 def call(cls,path,payload,timeout):
  obs=json.loads(payload['messages'][-1]['content'])['observation']
  m=obs['meeting']
  assert len(m['participants'])==4
  index=len(m['turns'])
  assert m['participants'][index%4]['identity']==obs['identity']
  if m['phase']=='report':assert index==4
  assert 'round table' in payload['messages'][0]['content']
  print('TEST transport',obs['identity'],m['phase'],index)
  return {'message':{'content':'LETTER\nTest testimony of '+obs['name']+' at '+str(index)},'model':bridge.MODEL,'done':True,'done_reason':'stop'}
base=rt.Driver.run
pipe=rt.Driver.handle
def route(self,msg):
 if not msg.startswith('testimony|'):return pipe(self,msg)
 try:
  raw=json.loads(msg.split('|',1)[1])
  for k in ('ownInventory','traits','skills','needs'):
   if raw.get(k)==[]:raw[k]={}
  packet=bridge.validate('letter',raw)
  response=bridge.ResidentMind(home,packet).infer('letter',packet,Replies)
  assert response['write']
  return rt.literal(response)
 except Exception as e:
  print('BRIDGE REFUSAL',str(e));raise
common=r"""
local B=HKDiag.creatorBoard
local memory=HKDiag.creatorLetters
B.enabled=function()return true end
HKDiag.boardStep=function() end
local brain={enabled=function()return true end,available=function()return true end,reserve=function()return true end,release=function()end,session=function()return string.rep("1",32) end,receipts=function()return {} end}
local sent=0
local function infer(kind,snap)
 local state=T.assembly.run
 assert(state and #state.people==4)
 for slot,a in ipairs(state.people) do
  assert(a.body==a.person.model and a.body:GetAttribute('CouncilDuty') and a.root.Anchored)
  if snap.meeting.phase=='report' and slot==1 then
   assert(a.q.phase=='writing' and (a.root.Position-T.halls[5].board.Position).Magnitude<4.25)
  else assert(a.q.phase=='seated') end
 end
 sent=sent+1
 local raw=pipe('testimony|'..json(snap))
 return assert(load('return '..raw,'response','t',{}))()
end
local function frame(n)
 if n%3==1 then T.meeting(B,memory,n,brain,'Clear') end
 T.assembly.move(.1)
end
"""
outbound=r"""
press('Observe new world')
for n=6,360,6 do T.civicStep(n) end
assert(T.R.boardReady('concord'))
local goblins=R.census(4)
for _,p in ipairs(goblins) do p.soul.trip={test=true} end
T.handle(player,'summon',5,0,true)
frame(1)
assert(not T.state.journey and T.state.call and T.D.councilCall)
for _,p in ipairs(goblins) do p.soul.trip=nil end
print('PASS no summit while all Varkesh are away')
T.state.call=nil;T.D.councilCall=nil
local function refuse(how)
 memory.meetingRetry=0
 T.state.call=nil
 T.handle(player,'summon',1,0,true)
 local nreq=0
 brain.request=function()
  nreq=nreq+1
  if how=='offline' then return {unavailable=true} end
  return {model=how=='other' and 'other-model' or 'qwen3.5:9b',write=true,text='Test',traceId=string.rep('f',32),contextDigest=string.rep('1',64)}
 end
 for n=1,2100 do
  frame(n)
  if not T.state.journey then break end
  if how=='lost' and n==5 then
   local a=T.assembly.run.people[2]
   a.person.controlEpoch=(a.person.controlEpoch or 0)+1
  elseif how=='moved' and nreq==1 then
   local a=T.assembly.run.people[2]
   a.body:PivotTo(CFrame.new(a.root.Position+Vector3.new(0,0,2)))
  elseif how=='board' and T.state.journey.phase=='writing' then
   T.halls[1].board.CanQuery=false;T.halls[1].board.Parent=nil
  end
 end
 assert(not T.state.journey and #memory.rows==0 and not memory.meeting and not brain.meetingActive,tostring(T.latest))
 if how=='lost' then assert(nreq==0)
 elseif how=='board' then assert(nreq==#R.census(1));T.halls[1].board.Parent=T.halls[1].plaque;T.halls[1].board.CanQuery=true
 else assert(nreq==1) end
 for _,p in ipairs(R.census(1)) do assert(not p.councilDuty and not p.model.PrimaryPart.Anchored) end
 print('PASS no letter and clean release',how,nreq)
end
for _,mode in ipairs({'lost','moved','offline','other','board'}) do refuse(mode) end
memory.meetingRetry=0
brain.request=infer
press("Councils")
local found=0
for _,v in ipairs(pg.HKWorld:GetDescendants()) do
 if v.ClassName=='TextButton' and v.Text=='Call' then
  found=found+1
  if found==5 then v.Activated:Fire() end
 end
end
assert(found==5 and T.state.call and T.state.call.site==5)
for n=1,264 do frame(n) end
assert(workspace:GetAttribute("HKCouncilFocus"))
press("Follow council")
pump(4)
assert(hud:GetAttribute("FreeObserverActive") and player.observerMode)
print("PASS five call buttons and observer camera follow")
assert(sent==0 and #T.assembly.run.people==4)
local riding=0
for _,a in ipairs(T.assembly.run.people) do if a.q.mounted then riding=riding+1 end end
assert(riding>=2,'No riders '..riding)
print('PASS save on the road',riding,'riding')
"""
inbound=r"""
assert(T.state.journey and T.state.journey.site==5 and #T.assembly.run.people==4)
for _,a in ipairs(T.assembly.run.people) do
 local q=a.q
 assert((a.root.Position-Vector3.new(q.x,q.y+(q.saddleY or (q.mounted and 4.5 or a.person.soul and 2.13 or 3)),q.z)).Magnitude<.18,'saved rider height')
end
print('PASS physical actors rebound at saved positions')
brain.request=infer
for n=265,5200 do
 frame(n)
 if not T.state.journey then break end
end
assert(not T.state.journey and sent==5 and #memory.rows==1,tostring(T.latest)..' sent '..sent..' rows '..#memory.rows)
local row=memory.rows[1]
assert(row.model=='qwen3.5:9b' and row.village=='concord' and #row.attendance.roll==4 and #row.evidence.meeting.turns==4)
assert(row.authorId==row.attendance.roll[1].id)
for i,a in ipairs(row.attendance.roll)do
 assert(a.ride>500 and a.studs>a.ride and a.id==row.evidence.meeting.turns[i].identity)
 print('PASS attended',a.name,a.home,a.studs,a.ride)
end
assert(T.halls[5].wax and T.state.works[5].letters==1)
print('PASS one chair dispatch, four original ledger turns and all released')
press("Load & observe");pump(3)
press("Save & title");pump(28);assert(HKDiag.restCommitted)
"""
def execute(self,s):
 if '-- Reproduce a blocked first lot' in s:
  i=s.index('-- Reproduce a blocked first lot')
  j=s.index('press("Save & title");pump(28)',i)
  return base(self,s[:i]+common+outbound+s[j:])
 i=s.rindex('press("Load & observe");pump(24)')
 if self.verify:
  return base(self,s[:i]+'''assert(not T.state.journey and T.halls[5].wax and #HKDiag.creatorLetters.rows==1 and #HKDiag.creatorLetters.rows[1].attendance.roll==4)
print("PASS sealed letter and travel evidence survived another restart")''')
 return base(self,s[:i]+common+inbound)
if __name__=='__main__':
 rt.Driver.run=execute;rt.Driver.handle=route;rt.Driver.verify=False
 with tempfile.TemporaryDirectory() as d:
  home=Path(d)/'Resident_Minds'
  rt.vm(Path(d),'play');rt.vm(Path(d),'reopen')
  rt.Driver.verify=True;rt.vm(Path(d),'return')  # independent mock GUID range on third boot
