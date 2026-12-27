import copy,json,tempfile,unittest
from pathlib import Path
from lua_test_harness import run,extract
from test253 import trans
from test265 import PRE,Q
from test252 import Fake
from test258 import obs,ev
from test261 import context
from experience_context import settlement_experiences,pack,recall
import model_bridge as bridge
P=Path(__file__).parent;S=P/'Complete_Embedded_Source'
W=(S/'ServerScriptService/HeelKawnWorld.luau').read_text();B=(S/'ServerStorage/HeelKawn/GenesisBrain.luau').read_text();PERSON=(S/'ServerStorage/HeelKawn/Person.luau').read_text();BOARD=(S/'ServerStorage/HeelKawn/CreatorBoard.luau').read_text();UI=(S/'StarterPlayer/StarterPlayerScripts/CreatorBoardUI.luau').read_text()
def quarry():return ev('quarryObservation',dict(resource='stone',amount=1,cell='1:2:3',tool='woodPickaxe',artifact='p1',carriedBefore=2,carriedAfter=3))
def warmth():return ev('hearthWarmthObserved',dict(componentId=1,incarnation='x',warmthBefore=.9,warmthAfter=.97))
def deadline():return ev('buildDeadlineObserved',dict(action='furnish',project='bed',age=100,phaseAge=70,routeWait=40,stationary=20,reason='Route calculation deadline'))
class Quarry(unittest.TestCase):
 def test_visible_face_and_artifact_bound(self):run(PRE+Q+'''resource='stone';local t=Survival.quarryOption(p);assert(t.quarryResource=='stone' and t.quarryToolId=='p1' and t.quarryCell=='cell');p.task=t;pick.id='replacement';Survival.quarryStep(p,t);assert(calls==0 and p.task==nil and events[1].reason:find('changed'))''')
 def test_changed_face_no_first_commit(self):run(PRE+Q+'''local t=Survival.quarryOption(p);resource='stone';p.task=t;Survival.quarryStep(p,t);assert(calls==0 and p.inventory.stone==0 and p.task==nil)''')
 def test_remote_survey_may_observe_different_material(self):run(PRE+Q+'''local site=Survival.quarrySite(p);p.quarrySite=site;root.Position=v(5,13,0);local t=Survival.quarryOption(p);assert(t.quarryResource=='unobserved');root.Position=site.stand;resource='stone';p.task=t;Survival.quarryStep(p,t);assert(calls==1 and p.inventory.stone==1 and events[1].artifact=='p1' and events[1].carriedAfter-events[1].carriedBefore==1)''')
 def test_travel_and_work_distinguished(self):run(PRE+Q+'''resource='stone';local t=Survival.quarryOption(p);t.quarryBatch=true;p.task=t;simTick=279;Survival.quarryStep(p,t);assert(t.quarryArrivedTick==279 and calls==1);simTick=281;Survival.quarryStep(p,t);assert(calls==2 and p.task==t);simTick=370;Survival.quarryStep(p,t);assert(calls==2 and not p.task and events[#events].reason=='Quarry work deadline after arrival')''')
 def test_no_tool_or_capacity_is_reported(self):run(PRE+Q+'''local t=Survival.quarryOption(p);p.task=t;tools.Shovel=nil;Survival.quarryStep(p,t);assert(calls==0 and events[1].reason:find('Required tool'))''')
 def test_expiry_and_project_mapping(self):self.assertIn('if age<=270 then return false end',W);self.assertIn('t.intentProjectId=q.id;t.intentProjectKind=d.intentKind',W);self.assertIn('for k,v in pairs(d) do',extract(W,'function Survival.taskFromDesire','-- Plan a backpack'))
class Offers(unittest.TestCase):
 def test_actual_description_and_stale_tool(self):
  f=extract(B,'local exactSerial,objectSerial','local function queueExact')
  run('''local B={session=function()return 'run' end};local function finite(n)return type(n)=='number' end;local Exact={freeze=function(scope,selected) return {},{{token='o1',action=selected[1].action,target=selected[1].target,incarnation=selected[1].incarnation}} end};'''+f+'''local d={type='excavateVoxel',weight=1,quarry=true,quarryResource='stone',quarryToolType='woodPickaxe',quarryToolId='p1',quarryCell='cell',quarryBatch=true,quarryTarget=8,intentKind='hearth',prerequisiteItem='stone'};local a=describe(d);assert(a.detail:find('artifact=p1') and a.detail:find('stoneTarget=8') and a.detail:find('intentKind=hearth') and a.detail:find('face=stone'));d.quarryToolId='p2';assert(describe(d).preconditions~=a.preconditions)''')
 def test_stale_response_skips_offer_encoding(self):
  from test252 import PRE as E, B as OLD_B
  E=E.replace(OLD_B,B,1)
  run(E+"begin();now=121;B.fairTurn=function()return false end;opts[1]=setmetatable({type='construct',weight=1},{__pairs=function()error('should not inspect stale offer')end});assert(not B.advice(p,opts,11,C,'clear'))")
 def test_selection_deadline_reason(self):
  from test252 import PRE as E, B as OLD_B
  E=E.replace(OLD_B,B,1)
  run(E+'''begin();now=121;local ok,reason=B.pendingReview(p,11,'clear');assert(not ok and reason:find('120%-second'));assert(not B.advice(p,opts,11,C,'clear'));B.flushExact();cb();assert(events[1].reason:find('120%-second'))''')
class Evidence(unittest.TestCase):
 def test_fuel_paired_wood_debit(self):
  e=ev('hearthFuelObserved',dict(componentId=1,incarnation='x',woodConsumed=1,burnUntil=250,woodBefore=2,woodAfter=1));self.assertEqual(settlement_experiences(obs(e))[0]['status'],'measured_fuel_debit');e['data']['woodAfter']=2;self.assertEqual(settlement_experiences(obs(e)),[])
 def test_quarry_requires_delta_not_just_claim(self):
  q=quarry();self.assertEqual(settlement_experiences(obs(q))[0]['status'],'measured_gain');q['data']['carriedAfter']=2;self.assertEqual(settlement_experiences(obs(q)),[])
 def test_no_unstamped_or_wrong_run(self):
  q=quarry();q.pop('hostRun');q.pop('hostBranch');self.assertEqual(settlement_experiences(obs(q)),[]);q=quarry();q['hostRun']='e'*32;self.assertEqual(settlement_experiences(obs(q)),[])
 def test_reject_epoch_and_conflicting_cell(self):
  q=quarry();r=copy.deepcopy(q);r['data'].update(carriedBefore=8,carriedAfter=9);self.assertEqual(settlement_experiences(obs(q,r)),[]);q['data']['bodyEpoch']=99;self.assertEqual(settlement_experiences(obs(q)),[])
 def test_heat_is_sample_not_meeting(self):
  p=obs(warmth(),ev('hearthFuelObserved',dict(componentId=1,incarnation='x',woodConsumed=1,burnUntil=250)),ev('hearthRestObserved',dict(componentId=1,incarnation='x',warmth=.8)));self.assertEqual({r['status'] for r in settlement_experiences(p)},{'reported_arrival','reported_paid_fuel','measured_warmth_sample'});p['personalEvents'][0]['data']['warmthAfter']=1;self.assertEqual(len(settlement_experiences(p)),2)
 def test_deadline_is_not_physical_cause(self):self.assertEqual(settlement_experiences(obs(deadline()))[0]['status'],'deadline_only')
 def test_run_stamp_for_real_event_and_board(self):
  f=extract(PERSON,'function Person:sparkState()','function Person:sparkObserve');run('local Person={hostObservationScope=function()return {run="R",branch="B"}end};'+f+'''local p=setmetatable({identityKey='A',fullName=function()return 'A'end},{__index=Person});for _,k in ipairs({'quarryObservation','hearthWarmthObserved','hearthFuelObserved','hearthRestObserved','buildDeadlineObserved'}) do p:sparkEvent(1,k,{carriedBefore=0,carriedAfter=1}) end;p:sparkEvent(1,'ordinary',{});local B=(function()\n'''+trans(BOARD)+'''\nend)();local r=B.snapshot(p,1,{});for i=1,5 do assert(r.personalEvents[i].hostRun=='R' and r.personalEvents[i].hostBranch=='B')end;assert(not r.personalEvents[6].hostRun)''')
 def test_integrated_projection_keeps_inventory_distinct(self):
  p=obs(quarry(),warmth(),deadline());p['ownInventory']['stone']=0;f=Fake()
  with tempfile.TemporaryDirectory() as d:bridge.ResidentMind(d,p).infer('action',p,f)
  ctx=json.loads(f.calls[0][0][-1]['content']);self.assertEqual(ctx['observation']['ownInventory']['stone'],0);self.assertEqual(len(ctx['derivedEvidence']['settlementExperiences']),3)
 def test_crowded_prompt_preserves_compact_evidence(self):
  p=obs(quarry(),warmth(),deadline());p['personalEvents'] += [{'kind':'ordinary','data':{'text':'x'*2000}}]*10;d={'settlementExperiences':settlement_experiences(p)};r=pack(context(p,d),p,'action');self.assertEqual(r['derivedEvidence']['settlementExperiences'],d['settlementExperiences']);self.assertEqual(r['observation']['exactOptions'],p['exactOptions'])
 def test_unknown_storage_not_displayed_as_zero(self):self.assertNotIn('qty(stored.wood or 0)',UI);self.assertIn("body.Text=body.Text..'\\n\\n'..evidenceSummary(r.evidence)",UI)
if __name__=='__main__':unittest.main()
