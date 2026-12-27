"""HK280 focused actual Lua excerpts, isolated SQLite and loopback transport. No native renderer/model."""
import copy,json,sqlite3,tempfile,threading,unittest
from pathlib import Path
from lua_test_harness import run,extract
from test253 import trans
from test279 import W,PRE,WR,TR
import test276,test252
import local_checkpoint as L
P=Path(__file__).parent
S=(P/'Complete_Embedded_Source/ServerStorage/HeelKawn/WorldSave.luau').read_text()
D=extract(W,'function Survival.terrainDeferred','function Survival.prepareSite')
class Terrain(unittest.TestCase):
 def test_foreground_fifo(self):
  run(PRE+WR+'''local a={task={},model={},alive=true};local b={task={},model={},alive=true};assert(not LandWorks.foregroundTurn(a,true));assert(not LandWorks.foregroundTurn(b,true));now=101;assert(not LandWorks.foregroundTurn(b,false));assert(LandWorks.foregroundTurn(a,false));assert(LandWorks.foregroundTurn(b,false));assert(not LandWorks.foregroundDemand(now))''')
 def test_scope_and_expiry(self):
  run(PRE+WR+'''local a={task={},model={},alive=true};local b={task={},model={},alive=true};assert(not LandWorks.foregroundTurn(a,true));a.bodyEpoch=1;assert(LandWorks.foregroundTurn(b,false));assert(not LandWorks.foregroundTurn(a,true));a.task={};assert(LandWorks.foregroundTurn(b,false));assert(not LandWorks.foregroundTurn(a,true));now=103;assert(LandWorks.foregroundTurn(b,false))''')
 def test_background_and_manual(self):
  run(PRE+WR+'''local a={task={},model={},alive=true};assert(not LandWorks.foregroundTurn(a,true));LandWorks.lastBackgroundTerrainWall=99;assert(not LandWorks.backgroundTurn());assert(LandWorks.foregroundTurn({isPlayer=true},false));assert(not LandWorks.foregroundTurn({isPlayer=true},true));now=102;assert(not LandWorks.foregroundTurn(a,true));assert(LandWorks.backgroundTurn())''')
 def test_busy_is_not_failure(self):
  run('''simTick=9;local n=0;Survival={count=function()n=n+1 end};local p={task={}};local t=p.task;'''+D+'''assert(Survival.terrainDeferred(p,t,'Terrain work is busy; retry shortly'));assert(Survival.terrainDeferred(p,t,'Wait for next earthwork tick'));assert(n==1 and t.terrainDeferredCount==1);assert(not Survival.terrainDeferred(p,t,'No tool'));simTick=10;assert(Survival.terrainDeferred(p,t,'Wait for next earthwork tick') and n==2);p.task={};assert(not Survival.terrainDeferred(p,t,'Wait for next earthwork tick'))''')
 def test_irrigation_keeps_task_and_energy(self):
  f=extract(W,'function doDigTrench','-- ================= PHASE 15')
  run('''simTick=10;Survival={count=function()end};local busy=true;local writes=0;local calls=0;structures={Farm={Position={X=1,Z=2}}};Config={IRRIGATION_FARM_BONUS=1,TRENCH_DIG_ENERGY=.1};Trench={irrigationMult=function()return 1 end,digAt=function()if busy then return nil,'Terrain work is busy; retry shortly' end;writes=writes+1;return {cx=1,cz=2}end};moveTo=function()return true end;WorldPersistence={executeAction=function()calls=calls+1 end};local p={task={digPos={X=1,Z=2}},needs={energy=.5},model={SetAttribute=function()end},gainSkill=function()end,adjustAlignment=function()end,fullName=function()return 'A'end};local t=p.task;'''+D+f+'''doDigTrench(p);assert(p.task==t and p.needs.energy==.5 and writes==0 and calls==0);busy=false;simTick=11;doDigTrench(p);assert(not p.task and p.needs.energy==.4 and writes==1 and calls==1)''')
 def test_survey_continuity(self):
  f=trans(extract(W,'function Survival.prepareSite','-- The sandbox consumes'))
  run('''simTick=10;local busy=true;local vec={__sub=function()return {Magnitude=0}end};Vector3={new=function()return setmetatable({},vec)end};local q={version=2,stage='prepare',site={x=4,z=4,hx=1,hz=1},reference=8,columns={{x=4,z=4}},operations=0,failures=0};local project={steps=0};local state={terrainPreparation=q,projects={}};local p={task={},model={PrimaryPart={Position=Vector3.new()}},inventory={},sparkState=function()return state end,sparkProject=function()return project end,fieldTool=function()return {}end,freeFor=function()return 2 end};local t=p.task;Survival={count=function()end,terrainColumn=function()return {top=12,y=8}end};LandWorks={ray=function()return {}end,levelPlan=function()return {cell={x=1,z=1},action='cut'}end,level=function()if busy then return false,'Terrain work is busy; retry shortly' end;return true end};moveTo=function()return true end;local function accept()return true end;'''+D+f+'''for i=1,5 do simTick=10+i;assert(Survival.prepareSite(p,t,nil,accept,'uneven'));assert(q.stage=='prepare' and q.failures==0 and q.operations==0 and not q.obstacle)end;busy=false;assert(Survival.prepareSite(p,t,nil,accept,'uneven'));assert(q.operations==1 and project.steps==1 and q.failures==0)''')
 def test_failed_wet_transition_not_published(self):
  run(PRE+WR+TR+'''Trench.importState({{cx=0,cz=0,x=0,z=0,groundY=10,wet=true},{cx=1,cz=0,x=4,z=0,groundY=10,wet=false}});now=102;fail=true;assert(not pcall(Trench.processFlow,'rain'));for _,c in ipairs(Trench.exportState())do if c.cx==1 then assert(c.wet==false)end end;assert(LandWorks.writeTelemetry.failed==1)''')
 def test_resource_alternative_resets_point_stall(self):
  f=trans(extract(W,'function Survival.nextResourcePoint','function Survival.resourceApproach')+extract(W,'function Survival.observeTaskMotion','function Survival.executeLivingTask'))
  run('''simTick=100;local vec=setmetatable({},{__sub=function()return {Magnitude=0}end});local t={resourceApproach={node={},choice=1,points={{},{}},began=90}};local p={task=t,model={PrimaryPart={Position=vec}},moveTarget={}};p.motionSample={task=t,tick=99,pos=vec,stationary=31,journeyStationary=31,travelTicks=31,stalledTravelTicks=31};HKDiag={};Survival={recoverStalledTravel=function()return false end,routeStop=function()end,count=function()end};'''+f+'''assert(Survival.observeTaskMotion(p,t));assert(p.motionSample.stationary==0 and p.motionSample.journeyStationary==0 and t.resourceApproach.choice==2);for i=1,17 do simTick=100+i;assert(not Survival.observeTaskMotion(p,t));assert(p.task==t)end''')
class Reasoning(unittest.TestCase):
 def test_missing_stack_measured_zero(self):
  run(test276.PRE+'''p.inventory.wood=nil;Survival.observeShelterStep(p,t,q,a,cost,'material_shortfall');local r=Survival.currentShelterStep(p,simTick);assert(r and r.carried.wood==0 and r.deficit.wood==8 and not r.funded);p.inventory.wood='bad';assert(not Survival.currentShelterStep(p,simTick))''')
 def test_sparse_known_stack_actual_communal_debit(self):
  import test264
  run(test264.BASE+test264.COLLECT+test264.BUNDLE+'''Person.isStackItem=function(k)return k=='fiber' or k=='wood' end;p.inventory.fiber=nil;pool.fiber=2;p.freeFor=function(self,k)return 10-(self.inventory[k] or 0)end;p.addItem=function(self,k,n)local a=math.min(n,self:freeFor(k));self.inventory[k]=(self.inventory[k] or 0)+a;return a end;assert(Survival.fetchConstructionBundle(p,t,{fiber=2})=='ready');assert(p.inventory.fiber==2 and pool.fiber==0);assert(not Survival.availableConstructionSlice(p,pool,{unknown=1}));p.inventory.fiber=false;assert(not Survival.availableConstructionSlice(p,pool,{fiber=1}))''')
 def test_crowded_inventory_and_historical_blocker(self):
  run('''table.clone=function(t)local r={};for k,v in pairs(t)do r[k]=v end;return r end;local B=(function()\n'''+trans(test276.C)+'''\nend)();local q={id=1,status='active',detail='Missing material',blocker={code='missing_material',detail='Missing material',tick=5}};local p={identityKey='A',fullName=function()return 'A'end,spark={projects={shelter=q}},inventory={wood=8}};for i=1,60 do p.inventory['a'..i]=i end;B.currentShelterProvider=function()return {required={wood=8,stone=0},carried={wood=8,stone=0},funded=true}end;local r=B.snapshot(p,9,{});local n=0;for _ in pairs(r.ownInventory)do n=n+1 end;assert(n==48 and r.ownInventory.wood==8 and r.ownInventory.stone==0);assert(r.projects.shelter.detail==nil and r.projects.shelter.lastMaterialFailure.tick==5 and q.detail=='Missing material');q.detail='Cannot reach foundation';q.blocker={code='access',detail=q.detail};r=B.snapshot(p,10,{});assert(r.projects.shelter.detail==q.detail)''')
 def test_ambiguous_only_offers_do_not_request(self):
  run(test252.PRE+'''local o={opts[1],table.clone(opts[1])};assert(not B.advice(p,o,10,C,'clear'));assert(not cb and B.stats.requested==0);assert(not B.advice(p,opts,11,C,'clear'));assert(cb and B.stats.requested==1)''')
 def test_reservation_refusal_not_request(self):
  run(test252.PRE+'''local old=B.reserve;B.reserve=function()return false end;assert(not B.advice(p,opts,10,C,'clear'));assert(not cb and B.stats.requested==0);B.reserve=old;assert(not B.advice(p,opts,11,C,'clear'));assert(cb and B.stats.requested==1)''')

def world(tick=10,world='a'*32):
 d={k:{} for k in L.PHYSICAL};d.update(simTick=tick,time={'tick':tick},hostLineage={'schema':'heelkawn.host-context/1','world':world,'branch':'b'*32,'run':'c'*32,'checkpointTick':tick,'snapshotStorage':'available_not_verified','mutationJournal':'unavailable','origin':'fresh'},construction={'components':{1:{'id':1,'type':'bed','position':{1:2,2:3,3:4}}}},people={1:{'name':'Dawn','inventory':{'wood':4,'stone':0,7:'sparse'}}},landWorks={'edits':{1:{'x':-4,'material':'Ground'}}})
 return d

def wire(v):
 if not isinstance(v,dict):return v
 return {'rows':[[k,wire(v[k])] for k in sorted(v,key=lambda k:(isinstance(k,str),k))]}
def raw(tick=10,**kw):
 r={'version':2,'checksumFormat':'typed-wire-v1','revision':1,'writer':'studio-fixture','savedAt':100,'wire':wire(world(tick,**kw))};r['checksum']=L.checksum(r);return json.dumps(r,ensure_ascii=False,separators=(',',':')).encode()
class Persistence(unittest.TestCase):
 def setUp(self):self.t=tempfile.TemporaryDirectory();self.addCleanup(self.t.cleanup);self.path=Path(self.t.name)/'world.sqlite3';self.store=L.Store(self.path,create=True)
 def test_atomic_roundtrip_and_restart(self):
  self.assertEqual(self.store.load()[0],0);r=raw();self.assertEqual(self.store.commit(0,r),1);self.assertEqual(L.Store(self.path).load()[-1],r);self.assertEqual(L.decode_wire(json.loads(r)['wire']),world())
 def test_generation_cas_and_lost_ack(self):
  r=raw();self.store.commit(0,r);self.assertEqual(self.store.commit(0,r),1);self.assertEqual(self.store.commit(1,raw(11)),2)
  with self.assertRaises(ValueError):self.store.commit(1,raw(12))
  with self.assertRaises(ValueError):self.store.commit(2,raw(11,world='d'*32))
  self.assertEqual(self.store.load()[1],11)
 def test_two_generations_and_tick_fence(self):
  for i in range(3):self.store.commit(i,raw(10+i))
  with sqlite3.connect(self.path) as c:self.assertEqual(c.execute('select generation from checkpoints order by generation').fetchall(),[(2,),(3,)])
  with self.assertRaises(ValueError):self.store.commit(3,raw(9))
 def test_invalid_and_corrupt_fail_closed(self):
  with self.assertRaises(ValueError):self.store.commit(0,raw().replace(b'Dawn',b'Fake'))
  self.assertEqual(self.store.load()[0],0);self.store.commit(0,raw())
  with sqlite3.connect(self.path) as c:c.execute("UPDATE checkpoints SET digest='bad'")
  with self.assertRaises(ValueError):L.Store(self.path)
 def test_missing_database_never_recreated(self):
  self.path.unlink()
  with self.assertRaises(FileNotFoundError):L.Store(self.path)
  self.assertFalse(self.path.exists())
 def test_interrupted_upload_and_auth(self):
  s=L.Session(self.store,'token');r=raw();call=lambda op,**data:s.call(dict(token='token',op=op,**data))
  with self.assertRaises(ValueError):s.call(dict(token='wrong',op='load'))
  call('begin',generation=0,bytes=len(r));
  with self.assertRaises(ValueError):call('write',offset=1,hex=r.hex())
  with self.assertRaises(ValueError):call('commit')
  self.assertEqual(self.store.load()[0],0);call('begin',generation=0,bytes=len(r));call('write',offset=0,hex=r.hex());self.assertEqual(call('commit')['generation'],1)
 def test_loopback_actual_transport(self):
  from websockets.sync.client import connect
  server=L.start(self.store,'token',0);th=threading.Thread(target=server.serve_forever,daemon=True);th.start()
  try:
   with connect('ws://127.0.0.1:'+str(server.socket.getsockname()[1]),proxy=None) as ws:
    def c(op,**data):
     ws.send(json.dumps(dict(id='test',token='token',op=op,**data)));result=json.loads(ws.recv(timeout=3));self.assertEqual(result['id'],'test');self.assertNotIn('error',result['result']);return result['result']
    r=raw();c('begin',generation=0,bytes=len(r));c('write',offset=0,hex=r.hex());self.assertEqual(c('commit')['generation'],1);self.assertEqual(c('load')['bytes'],len(r));self.assertEqual(bytes.fromhex(c('read',offset=0)['hex']),r)
  finally:server.shutdown();th.join(timeout=3)
 def test_actual_lua_checksum_and_roundtrip(self):
  # Use the unchanged real Lua typed encoder/validator, cross-language checksum.
  code=extract(S,'local function computeChecksum','local function prepareSave')+extract(S,'do\n local V={}; WorldSave.Continuity=V','-- HK280 isolated local physical checkpoint')
  def lua(v):
   if isinstance(v,dict):return '{'+','.join('['+lua(k)+']='+lua(x) for k,x in v.items())+'}'
   if isinstance(v,list):return '{'+','.join(lua(x) for x in v)+'}'
   return json.dumps(v,ensure_ascii=False)
  r=json.loads(raw());d=world();d['people'][1]['name']='Dawn é';d['people'][1]['fraction']=.12345678901234567;r['wire']=wire(d);r['checksum']=L.checksum(r)
  run('local WorldSave={};'+code+'local d='+lua(d)+';local envelope='+lua(r)+''';assert(computeChecksum(envelope)==envelope.checksum);local restored,rev=WorldSave.Continuity.inspect(envelope);assert(rev==1 and restored.people[1].inventory[7]=='sparse' and restored.people[1].name==d.people[1].name);local v=WorldSave.Continuity.fixture(d);assert(WorldSave.Continuity.inspect(v).simTick==d.simTick)''')
 def test_disabled_and_bad_scope_no_datastore(self):
  prefix='''warn=function()end;local cfg={};local opens=0;local studio=true;game={GetService=function(_,k)if k=='DataStoreService' then return {GetDataStore=function()opens=opens+1;error('unexpected')end}end;return {IsStudio=function()return studio end}end};script={Parent={Config={}}};require=function()return cfg end;local function loadWorldSave()\n'''
  run(prefix+trans(S)+'\nend;local s=loadWorldSave();assert(not s.localEnabled() and opens==0);cfg.LOCAL_CHECKPOINT_TOKEN=string.rep("a",64);studio=false;assert(not pcall(loadWorldSave) and opens==0);studio=true;cfg.STUDIO_SAVE_TEST_NAMESPACE="test_scope";assert(not pcall(loadWorldSave) and opens==0)')
 def test_host_checkpoint_wiring_and_fault_guard(self):
  self.assertIn('WorldSave.startLocalAutoSave(Config.AUTOSAVE_INTERVAL,serializeWorld)',W);self.assertIn('Survival.assertSaveBoundary()',extract(W,'function serializeWorld()','-- Restores the full world state'));self.assertIn('not Survival.tickInFlight',extract(W,'function Survival.assertSaveBoundary','function Survival.restorePersonalInventory'));self.assertIn('WorldSave.loadLocalCheckpoint()',W);self.assertIn('fenced=true;saveInfo.lastError',S)
if __name__=='__main__':unittest.main(verbosity=2)
