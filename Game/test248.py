"""Stage 1 verification: real Lua module with minimal Lua 5.4 stubs, no Studio physics."""
import unittest, zipfile, hashlib, json, re
from pathlib import Path
from lua_test_harness import run
P=Path(__file__).parent; R=P/'Complete_Embedded_Source'
B=(R/'ServerStorage/HeelKawn/GenesisBrain.luau').read_text()
U=(R/'StarterPlayer/StarterPlayerScripts/CreatorBoardUI.luau').read_text()
W=(R/'ServerScriptService/HeelKawnWorld.luau').read_text()
I=(R/'StarterPlayer/StarterPlayerScripts/HeelKawnInterface.luau').read_text()
PRE='''table.clone=function(x)local y={} for k,v in pairs(x) do y[k]=v end return y end
math.clamp=function(n,a,b)return math.min(b,math.max(a,n))end
typeof=type
local B=(function()\n'''+B+'''\nend)()
local S=B.shadow;S.enabled=true
local p={identityKey='resident-A',alive=true,model={},controlEpoch=2,bodyEpoch=4}
local t={type='roam'};p.task=t;local opts={{type='roam',weight=1},{type='roam',weight=3,kind='survey'},{type='mine',weight=2}}
local function bind()S.bind(p,t,'proposal-A',opts[2],opts,3)end
local function last()local r=B.shadowReport(true);return r.events[#r.events]end
'''
class Shadow(unittest.TestCase):
 def lua(self,x):run(PRE+x)
 def test_legacy_selection_not_exact(self):self.lua("local d,n=B.modelChoice(opts,'roam');assert(d==opts[2] and n==6);bind();local e=last();assert(e.data.mode=='legacy_category_advisory' and e.data.hostOption.ordinal==2 and e.data.hostOption.kind=='survey')")
 def test_scope_and_copy(self):self.lua("local row={};S.request(p,row,opts,1);opts[2].kind='changed';local e=last();assert(e.data.options[2].kind=='survey' and e.scope.actor=='resident-A' and e.scope.bodyEpoch==4 and e.scope.controlEpoch==2 and e.data.options[2].token~=e.data.options[1].token)")
 def test_generation_roundtrip(self):self.lua("local row={};S.request(p,row,opts,1);S.sweep({p},8);S.response(row,{proposal='a',focus='mine'},true,1,2.5);local e=last();assert(e.kind=='generated' and e.tick==8 and e.data.observedTick==1 and B.shadowReport(false).requestRoundTripP95==2.5)")
 def test_invalid_not_silence(self):self.lua("local row={};S.request(p,row,opts,1);S.response(row,{error='timeout'},false,1,5);assert(last().kind=='response_unavailable' and last().data.reason=='timeout')")
 def test_rejected(self):self.lua("local row={};S.request(p,row,opts,1);S.rejected(row,4,'abc');assert(last().kind=='not_applied')")
 def test_phase_and_entered(self):self.lua("bind();p.navigationState='budget_wait';S.sample(p,t,4);S.sample(p,t,5);p.navigationState='active_route';S.sample(p,t,6);local a=B.shadowReport(false).active[1];assert(a.phaseTicks.computational_wait==2 and a.phaseTicks.physical_travel==1 and B.shadowReport(false).counts.executor_entered==1)")
 def test_activity_and_evidence(self):self.lua("bind();S.activity(p,t,4,'material_cost_check_or_fetch');S.activity(p,t,4,'material_cost_check_or_fetch');S.workEvidence(p,t,5,'roam',false,'journey');assert(last().kind=='work_evidence' and B.shadowReport(false).active[1].activityCounts.material_cost_check_or_fetch==1)")
 def test_outcome_false_preserved(self):self.lua("bind();S.outcome(p,t,false,6);S.outcome(p,t,true,7);S.transition(p,t,8,'clear',false);local e=last();assert(e.kind=='observed_outcome_then_end' and e.data.observed==false and B.shadowReport(false).counts.legacy_outcome==1)")
 def test_no_fabricated_success(self):self.lua("bind();S.transition(p,t,8,'clear',false);assert(last().kind=='terminal_unknown' and last().data.observed==nil and #B.shadowReport(false).active==0)")
 def test_explicit_timeout_interruption(self):self.lua("bind();S.transition(p,t,8,'computational deadline',true);assert(last().kind=='interrupted' and last().data.reason=='computational deadline')")
 def test_unhooked_replacement(self):self.lua("bind();p.task={type='chop'};S.sweep({p},7);assert(last().kind=='terminal_unknown')")
 def test_control_and_body_epoch(self):self.lua("bind();p.controlEpoch=3;S.sweep({p},4);assert(last().kind=='interrupted');bind();p.model={};S.sweep({p},5);assert(last().data.reason=='body or control changed')")
 def test_death_and_missing(self):self.lua("bind();p.alive=false;S.sweep({p},4);assert(last().data.reason=='resident absent or dead');p.alive=true;bind();S.sweep({},5);assert(#B.shadowReport(false).active==0)")
 def test_furnishing_fact_not_terminal_claim(self):self.lua("bind();S.fact(p,t,4,'furnishing_progress',{id=4,incarnation='c'},true,1);assert(last().kind=='executor_fact' and last().data.progress==1);S.transition(p,t,5,'clear',false);assert(last().kind=='terminal_unknown' and last().data.lastFact.componentId==4)")
 def test_wrong_task_no_receipt(self):self.lua("bind();S.outcome(p,{},true,8);assert(last().kind=='bound');S.sample(p,{},8);assert(last().kind=='bound')")
 def test_bounded_ring_order(self):self.lua("S.capacity=3;for i=1,7 do S.attachRejected(p,i,'p') end;local r=B.shadowReport(true);assert(r.retained==3 and r.counts.evicted==4 and r.events[1].eventId==5 and r.events[3].eventId==7)")
 def test_flag_and_error_isolation(self):self.lua("S.enabled=false;B.shadowCall('attachRejected',p,1,'p');assert(S.size==0);S.enabled=true;B.shadowCall('doesNotExist');assert(S.errors==1);B.shadowCall('attachRejected',p,2,'p');assert(S.size==1 and S.callCount==2)")
 def test_options_cap(self):self.lua("local many={};for i=1,70 do many[i]={type='roam',weight=i} end;local row={};S.request(p,row,many,2);assert(#last().data.options==64 and last().data.omitted==6)")
 def test_ui_clamp_actual_function(self):
  f=U[U.index('local function clampWindow'):U.index('if manual then',U.index('local function clampWindow'))];run('math.clamp=function(n,a,b)return math.min(b,math.max(a,n))end\n'+f+'''\nfor _,v in ipairs({{1400,900},{800,600},{320,240}}) do for _,p in ipairs({{-100,-100,2000,2000},{900,900,1,1},{30,20,700,400}}) do local x,y,w,h=clampWindow(p[1],p[2],p[3],p[4],v[1],v[2]);assert(x>=8 and y>=8 and x+w<=v[1]-8 and y+h<=v[2]-8) end end''')
 def test_ui_compiles_and_isolation(self):run(U,False);self.assertIn('ManualBoardLayout',I);self.assertIn('not boardEntry.node:GetAttribute("ManualBoardLayout")',I);self.assertIn('local oldListScroll=list.CanvasPosition',U);self.assertIn('HeelKawnBoardManualDisabled',U)
 def test_world_hooks(self):
  for hook in ['"bind"','"sample"','"transition"','"sweep"','"activity"','"workEvidence"']:self.assertIn('HKDiag.genesis.shadowCall('+hook,W)
  self.assertIn('base.shadow=HKDiag.genesis.shadowReport(false)',W)
  self.assertIn('HeelKawnShadowDisabled',W)
 def test_archive_invariants(self):
  with zipfile.ZipFile(P/'Review/HK247_BASELINE.zip') as z:
   original=z.read('model_bridge.py').decode();self.assertEqual((P/'model_bridge.py').read_text(),original.replace('BUILD=247','BUILD=248'))
   original=z.read('Complete_Embedded_Source/StarterPlayer/StarterPlayerScripts/HeelKawnInterface.luau').decode();self.assertEqual(I,original.replace('if boardEntry and boardEntry.node.Parent then','if boardEntry and boardEntry.node.Parent and not boardEntry.node:GetAttribute("ManualBoardLayout") then'))
   n=0
   for name in z.namelist():
    if name.startswith('Genesis_Source/') and name.endswith('.py'):self.assertEqual((P/name).read_bytes(),z.read(name));n+=1
   self.assertEqual(n,161)
  m=json.loads((P/'MANIFEST_248.json').read_text());self.assertEqual(m['unchanged_scripts'],42);self.assertEqual(hashlib.sha256((P/'HeelKawn_248_Stage1_Shadow.rbxlx').read_bytes()).hexdigest(),m['candidate_sha256'])
if __name__=='__main__':unittest.main(verbosity=2)
