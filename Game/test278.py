"""Actual scheduler excerpt and mocked inference transport; no native execution."""
import unittest,tempfile,threading,time,json,subprocess,sys
from pathlib import Path
from unittest.mock import patch
from lua_test_harness import run,extract
from test276 import packet
import model_bridge as b
P=Path(__file__).resolve().parent
W=(P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
SERVICE=extract(W,'function Survival.standingService()','function Survival.requestStandingRoute(')
PRE='''local now=0;local sliceTime=.006;local serviced={};simTick=0;os.clock=function()return now end
local function row(lane,id) return {lane=lane,caller=lane,created=0,id=id,job={total=0}} end
local u,e,p=row('urgent','u'),row('execution','e'),row('planning','p')
local s={rows={u,e,p},queue={u,e,p},stats={units=0,slices=0,completed=0,maxServiceGap=0},unitsPerTick=320,quantum=32}
Survival={standingWork=s,standingRowValid=function(r)return true end,standingRemove=function()error('unexpected cancellation')end}
Construction={resumeStandingSearch=function(job,units)now=now+sliceTime;job.total=job.total+units;return false,nil,nil,units end}
'''
class Routes(unittest.TestCase):
 def test_one_slice_per_tick_still_serves_all_lanes(self):
  run(PRE+SERVICE+'''for i=1,10 do simTick=i;Survival.standingService();Survival.standingService() end;assert(s.stats.slices==10 and s.stats.laneSlices.urgent==3 and s.stats.laneSlices.execution==5 and s.stats.laneSlices.planning==2);assert(p.job.total==64 and s.nextLaneIndex==1)''')
 def test_full_budget_weights_and_no_extra_work(self):
  run(PRE+SERVICE+'''sliceTime=0;simTick=1;Survival.standingService();assert(s.stats.lastTickUnits==320 and s.stats.slices==10 and s.stats.laneSlices.urgent==3 and s.stats.laneSlices.execution==5 and s.stats.laneSlices.planning==2);assert(s.nextLaneIndex==1)''')
 def test_no_queue_does_not_advance_cursor(self):
  run(PRE+SERVICE+'''s.queue={};simTick=1;Survival.standingService();assert(not s.nextLaneIndex and s.stats.slices==0);s.queue={u};simTick=2;Survival.standingService();assert(s.nextLaneIndex==2 and u.job.total==32)''')
 def test_fifo_within_lane_under_one_slice_budget(self):
  run(PRE+SERVICE+'''local p2=row('planning','p2');s.rows[#s.rows+1]=p2;s.queue[#s.queue+1]=p2;for i=1,10 do simTick=i;Survival.standingService() end;assert(p.job.total==32 and p2.job.total==32)''')
 def test_completed_and_invalidated_still_respected(self):
  run(PRE+SERVICE+'''local removed=0;Survival.standingRowValid=function(r)return r~=u,'actor_changed' end;Survival.standingRemove=function(r,why)assert(why=='actor_changed');removed=removed+1;for i=#s.rows,1,-1 do if s.rows[i]==r then table.remove(s.rows,i)end end;for i=#s.queue,1,-1 do if s.queue[i]==r then table.remove(s.queue,i)end end end;Construction.resumeStandingSearch=function(job,units)now=now+.006;return true,{'path'},nil,1 end;simTick=1;Survival.standingService();assert(removed==1 and e.done and e.path[1]=='path' and not e.job and #s.queue==1 and s.stats.completed==1)''')
class ConstructionQueries(unittest.TestCase):
 def test_workpoint_query_reduction_and_exact_output(self):
  old=(P/'Review/HK277/workPoints_277.luau').read_text();new=extract((P/'Complete_Embedded_Source/ServerStorage/HeelKawn/Construction.luau').read_text(),'function Construction.workPoints(','function Construction.furnishingCandidates')
  setup='''local Construction={};local calls={surface=0,stand=0,aim=0};local mt={};local function v(x,y,z)return setmetatable({X=x,Y=y,Z=z,Magnitude=math.sqrt(x*x+y*y+z*z)},mt)end
mt.__add=function(a,b)return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end;mt.__sub=function(a,b)return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end;Vector3={new=v};math.clamp=function(x,a,b)return math.max(a,math.min(b,x))end
local function aabb(c)return {minX=-2,maxX=2,minZ=-2,maxZ=2,minY=c.bottom}end
local function standSurface(x,z,foot,highest,memo)calls.surface=calls.surface+1;if x<0 and z<0 then return nil end;if foot<0 then return nil end;return foot>=1 and 1 or 0 end
function Construction.workStanding(c,q,r)calls.stand=calls.stand+1;return q.X>=0 end
function Construction.workAim(c,q)calls.aim=calls.aim+1;return {v(0,q.Y,0)}end
function Construction.workReach(c)return 8 end
local function signature(rows)local a={};for _,q in ipairs(rows)do a[#a+1]=string.format('%.3f,%.3f,%.3f',q.X,q.Y,q.Z)end;return table.concat(a,';')end
'''
  run(setup+old+'''local baseline=Construction.workPoints;'''+new+'''for _,case in ipairs({{0,0,3,0,0},{0,0,3,1,1},{1,-1,4,0,1},{2,0,3,nil,-2}})do local c={position=v(0,0,0),bottom=case[5]};local origin=v(case[1],case[3],case[2]);calls={surface=0,stand=0,aim=0};local a=baseline(c,origin,case[4],1);local first=calls.surface;local st=calls.stand;calls={surface=0,stand=0,aim=0};local r=Construction.workPoints(c,origin,case[4],1);assert(signature(a)==signature(r));assert(calls.surface<first and calls.stand<=st)end''')
class Inference(unittest.TestCase):
 def setUp(self):
  self.t=tempfile.TemporaryDirectory();self.addCleanup(self.t.cleanup);self.root=Path(self.t.name);b.chat_state.pending=False
 def wait(self,s,job):
  until=time.monotonic()+3
  while time.monotonic()<until:
   r=s.poll(job)
   if not r.get('pending'):return r
   time.sleep(.005)
  self.fail('worker timeout')
 def test_claim_exclusive_and_owned_release(self):
  token=b.claim_inference(self.root,'action');self.assertEqual(json.loads(b.hold_path(self.root).read_text())['token'],token)
  with self.assertRaises(b.InferenceUncertain):b.claim_inference(self.root,'letter')
  with self.assertRaises(b.InferenceUncertain):b.release_inference(self.root,'other')
  b.release_inference(self.root,token);self.assertFalse(b.hold_path(self.root).exists())
 def test_restart_during_dispatch_refuses_without_inference(self):
  s=b.Service(self.root,object());gate=threading.Event();seen=threading.Event()
  def work(*a):self.assertTrue(b.hold_path(self.root).is_file());seen.set();gate.wait(2);return {'traceId':'fixture'}
  with patch.object(b.ResidentMind,'infer',side_effect=work) as infer:
   j=s.submit('action',packet())['job'];self.assertTrue(seen.wait(1));self.assertTrue(b.Service(self.root,object()).submit('action',packet())['unavailable']);gate.set();self.assertEqual(self.wait(s,j)['traceId'],'fixture');self.assertEqual(infer.call_count,1)
  self.assertFalse(b.hold_path(self.root).exists())
 def test_process_exit_after_claim_is_held(self):
  r=subprocess.run([sys.executable,'-c','import model_bridge as b,os,sys;b.claim_inference(sys.argv[1],"action");os._exit(17)',str(self.root)],cwd=P,capture_output=True,timeout=5)
  self.assertEqual(r.returncode,17);self.assertTrue(b.Service(self.root,object()).submit('action',packet())['unavailable'])
 def test_corrupt_existing_marker_fails_closed(self):
  b.hold_path(self.root).write_text('');s=b.Service(self.root,object())
  with patch.object(b.ResidentMind,'infer') as m:self.assertTrue(s.submit('action',packet())['unavailable']);m.assert_not_called()
 def test_marker_io_failure_refuses_before_inference(self):
  s=b.Service(self.root,object())
  with patch.object(b,'claim_inference',side_effect=OSError('disk full')),patch.object(b.ResidentMind,'infer') as m:self.assertTrue(s.submit('action',packet())['unavailable']);m.assert_not_called()
 def test_incomplete_terminal_response_retains_marker(self):
  for done in (None,False,1):
   with patch.object(b.LocalModel,'call',return_value={'model':b.MODEL,'done':done}):
    with self.assertRaises(b.InferenceUncertain):b.Backend.call('/api/chat',{'model':b.MODEL})
 def test_completed_response_clears_pending_even_if_wrong_model(self):
  with patch.object(b.LocalModel,'call',return_value={'model':'wrong','done':True}):
   with self.assertRaises(ValueError):b.Backend.call('/api/chat',{'model':b.MODEL})
  self.assertFalse(b.chat_state.pending)
 def test_masked_transport_failure_still_holds(self):
  s=b.Service(self.root,object())
  def fail(*a):
   try:b.Backend.call('/api/chat',{'model':b.MODEL})
   except b.InferenceUncertain:raise ValueError('audit write failed')
  with patch.object(b.LocalModel,'call',side_effect=TimeoutError('timeout')),patch.object(b.ResidentMind,'infer',side_effect=fail):
   self.assertTrue(self.wait(s,s.submit('action',packet())['job'])['unavailable'])
  self.assertTrue(s.status()['uncertainHold']);self.assertTrue(b.hold_path(self.root).exists())
 def test_probe_marker_before_call_and_removal_after_completion(self):
  class Fake:
   @staticmethod
   def model_fingerprint(model):return 'fixture'
   def structured_response(inner,*a,**kw):
    self.assertTrue(b.hold_path(self.root).exists());return '{"ready":"ready"}'
  with patch.object(b,'DATA',self.root):self.assertEqual(b.preflight(Fake(),self.root/'pin.json'),'fixture')
  self.assertFalse(b.hold_path(self.root).exists())
 def test_probe_interrupted_retains_marker(self):
  class Fake:
   @staticmethod
   def model_fingerprint(model):return 'fixture'
   def structured_response(inner,*a,**kw):raise KeyboardInterrupt()
  with patch.object(b,'DATA',self.root):
   with self.assertRaises(KeyboardInterrupt):b.preflight(Fake(),self.root/'pin.json')
  self.assertTrue(b.hold_path(self.root).exists())
 def test_worker_start_failure_holds(self):
  s=b.Service(self.root,object())
  with patch.object(b.threading.Thread,'start',side_effect=RuntimeError('thread failed')):self.assertTrue(s.submit('action',packet())['unavailable'])
  self.assertTrue(b.hold_path(self.root).exists());self.assertIsNone(s.active)
 def test_launcher_marker_blocks_before_ollama(self):
  import launch_heelkawn as l
  b.claim_inference(self.root,'action')
  with patch.object(b,'DATA',self.root),patch.object(l,'verify',return_value=1),patch.object(l,'ensure_ollama') as start:
   with self.assertRaisesRegex(RuntimeError,'marker present'):l.main()
   start.assert_not_called()
 def test_real_loopback_terminal_and_nonterminal_contract(self):
  from http.server import ThreadingHTTPServer,BaseHTTPRequestHandler
  root=self.root;seen=[]
  class Handler(BaseHTTPRequestHandler):
   def log_message(self,*a):pass
   def do_POST(self):
    req=json.loads(self.rfile.read(int(self.headers['Content-Length'])));seen.append((b.hold_path(root).is_file(),req['stream']))
    payload=json.dumps({'model':b.MODEL,'done':len(seen)==1,'done_reason':'stop','message':{'content':'{"ready":"ready"}'}}).encode()
    self.send_response(200);self.send_header('Content-Length',str(len(payload)));self.end_headers();self.wfile.write(payload)
  server=ThreadingHTTPServer(('127.0.0.1',0),Handler);t=threading.Thread(target=server.serve_forever,daemon=True);t.start()
  class Fixture(b.Backend):
   base='http://127.0.0.1:'+str(server.server_port)
   @classmethod
   def model_fingerprint(cls,model):return 'fixture'
  try:
   with patch.object(b,'DATA',root):
    self.assertEqual(b.preflight(Fixture,root/'pin.json'),'fixture');self.assertFalse(b.hold_path(root).exists())
    with self.assertRaises(b.InferenceUncertain):b.preflight(Fixture,root/'pin.json')
   self.assertEqual(seen,[(True,False),(True,False)]);self.assertTrue(b.hold_path(root).exists())
  finally:server.shutdown();server.server_close();t.join()
 def test_direct_script_does_not_launch(self):
  r=subprocess.run([sys.executable,str(P/'model_bridge.py')],capture_output=True,text=True,timeout=5);self.assertNotEqual(r.returncode,0);self.assertIn('no inference started',r.stderr)
if __name__=='__main__':unittest.main(verbosity=2)
