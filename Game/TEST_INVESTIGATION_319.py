"""Mock model and adapted Lua execution, not native Roblox or Qwen."""
import json,tempfile,unittest,sqlite3
from pathlib import Path
from unittest.mock import Mock
import model_bridge as b
from TEST_COMMUNION_318 import packet,response,adapt,run
ROOT=Path(__file__).resolve().parent
class Investigation(unittest.TestCase):
 def test_model_plan_and_ledger(self):
  p=packet();p['facts']['question']='Investigate housing in Hall of Salt.'
  with tempfile.TemporaryDirectory() as d:
   backend=Mock();reply={'answer':'I propose a visit. Confirm it first.','reflection':'I value evidence.','investigation':{'site':4,'topic':'housing'}}
   backend.call.return_value={**response(),'message':{'content':json.dumps(reply)}}
   result=b.communion_review(d,backend,p,'d'*64)
   self.assertEqual(result['investigation'],reply['investigation'])
   with sqlite3.connect(Path(d)/'Amarith_Reviews.sqlite3') as db:self.assertEqual(json.loads(db.execute('select response from communion').fetchone()[0]),reply)
 def test_invalid_plan(self):
  for plan in ({'site':9,'topic':'housing'},{'site':True,'topic':'food'},{'site':4,'topic':'destroy'},{'site':4,'topic':'food','command':'give'}):
   self.assertFalse(b.investigation_plan(plan))
   with tempfile.TemporaryDirectory() as d:
    backend=Mock();backend.call.return_value={**response(),'message':{'content':json.dumps({'answer':'x','reflection':'y','investigation':plan})}}
    with self.assertRaises(ValueError):b.communion_review(d,backend,packet(),'d'*64)
 def test_report_bound_and_no_new_plan(self):
  p=packet();p['facts']['investigationRecord']={'id':'e'*32,'state':'completed','samples':[{'tick':1},{'tick':2}]};p['facts']['reportFor']='f'*32
  with self.assertRaises(ValueError):b.communion_input(p)
  p['facts']['reportFor']='e'*32
  with tempfile.TemporaryDirectory() as d:
   backend=Mock();backend.call.return_value=response();b.communion_review(d,backend,p,'d'*64)
   call=backend.call.call_args.args[1];self.assertNotIn('investigation',call['format']['properties']);self.assertIn('automatic report request',call['messages'][0]['content'])
   self.assertEqual(json.loads(call['messages'][1]['content'])['observations']['investigationRecord'],p['facts']['investigationRecord'])
 def test_lua_authorize_arrive_sample_cancel_and_report(self):
  src=adapt((ROOT/'Complete_Embedded_Source/ServerStorage/HeelKawn/Amarith.luau').read_text())
  run('''script={Parent={Frontier={},VeilCraft={},Kharadum={}}};require=function()return {}end
local mt={};local function vec(x,y,z)return setmetatable({X=x,Y=y,Z=z},mt)end
mt.__add=function(a,b)return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
mt.__sub=function(a,b)return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
mt.__mul=function(a,b)return vec(a.X*b,a.Y*b,a.Z*b)end
mt.__index=function(a,k)if k=='Magnitude' then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) elseif k=='Unit' then return a*(1/a.Magnitude) end end
math.atan2=math.atan2 or math.atan
Vector3={new=vec};CFrame={new=function()end}
local V=(function()\n'''+src+'''\nend)()
local function up(f,name,value)
 for i=1,100 do local n,v=debug.getupvalue(f,i);if not n then break end;if n==name then if value~=nil then debug.setupvalue(f,i,value) end;return v end end
 error('missing '..name)
end
local receive=up(V.step,'receive');local propose=up(receive,'propose');local confirm=up(V.handle,'confirm');local cancel=up(V.handle,'cancel');local investigate=up(V.step,'investigate')
local t={brain={session=function()return 'run'end},title=function(i)return 'Site '..i end,centers={vec(10,0,0),vec(20,0,0),vec(30,0,0)},state={works={{labor=0,kitsMade=2,usedKits=1},{labor=0},{labor=0},{labor=0},{labor=0}}},R={census=function()return {}end,towns={{pool={food=9,wood=2,stone=3}}}}}
up(receive,'t',t);local k={x=0,y=0,z=0,auto=20,mode='In Amarith'};local id=string.rep('a',32)
assert(not propose(k,{site=9,topic='food'},id,1));assert(propose(k,{site=1,topic='food'},id,1));assert(not k.trip and not k.investigation)
assert(not confirm(k,'wrong',2));assert(not confirm(k,id,602));assert(confirm(k,id,3));assert(k.trip and not k.auto and k.investigation.state=='travel')
assert(not confirm(k,id,4));investigate(k,4);assert(#k.investigation.samples==0)
up(V.move,'s',{keepers={k}});up(V.move,'f',{move=function()end});up(V.move,'draw',function()end)
for n=1,1000 do if not k.trip then break end;V.move(.24) end
assert(not k.trip and k.x==10 and k.y==20 and k.z==0);investigate(k,5);assert(k.investigation.state=='observing' and #k.investigation.samples==1 and k.investigation.samples[1].food==9)
investigate(k,64);assert(#k.investigation.samples==1);t.R.towns[1].pool.food=12;investigate(k,65);assert(k.investigation.state=='completed' and k.investigation.samples[2].food==12 and k.investigation.reportStatus=='pending')
-- Automatic report is not a creator letter or public advice.
up(receive,'s',{keepers={[1]=k}});k.investigation.reportStatus='requested';k.last={traceId='public'}
local input={site=1,worldSession='run',tick=70,identity='watch:1',facts={question='report',reportFor=id}}
local reply={model='qwen3.5:9b',run='run',observed=70,watcher='watch:1',traceId=string.rep('b',32),fingerprint=string.rep('c',64),answer='food rose',reflection='evidence'}
up(receive,'ready',{ok=true,result=reply,input=input});receive();assert(k.investigation.report=='food rose' and k.investigation.reportStatus=='received' and not k.letters and k.last.traceId=='public')
assert(propose(k,{site=1,topic='food'},id,80));assert(confirm(k,id,81));assert(not cancel(k,'wrong',82));assert(cancel(k,id,83));assert(not k.trip and k.investigation.state=='cancelled' and k.investigationHistory[1].report=='food rose')
assert(propose(k,{site=1,topic='food'},id,90));assert(confirm(k,id,91));investigate(k,3092);assert(k.investigation.state=='timed out' and #k.investigation.samples==0)
''')
if __name__=='__main__':unittest.main(verbosity=2)
