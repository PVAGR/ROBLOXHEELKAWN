"""Actual adapted frontier functions and mock model protocol, not native gameplay."""
import json,sqlite3,tempfile,unittest,sys,time,os
from pathlib import Path
from unittest.mock import Mock,patch
import model_bridge as b
from TEST_FRONTIER_320 import PRE,POST,adapt,run
ROOT=Path(__file__).resolve().parent
SRC=Path(os.environ.get('HK_FRONTIER_SOURCE',str(ROOT/'Complete_Embedded_Source/ServerStorage/HeelKawn/Frontier.luau')))
SETUP='''
local action=up(F.step,'action');local study=up(action,'study');local begin=up(choose,'beginLesson');local finish=up(action,'finishLesson');local offer=up(up(choose,'modelChoice'),'offers')
local n,m=h.folk[1],h.folk[2];local a={i=5,j=1,n=n};local key='Heat-tempered alloy'
h.nodes={{x=0,y=0,z=0,stock=3},{x=2,y=0,z=0,stock=3}}
m.knowledge[key]={tick=900,method='paid practice'};m.practice[key]=6
n.focus=100;n.genes.aptitude=80
'''
class FrontierLife(unittest.TestCase):
 def case(self,code):run(PRE+adapt(SRC.read_text())+POST+SETUP+code)
 def test_contact_and_practice(self):self.case('''
 assert(begin(a,1000,m.id));assert(m.lessonHost.student==n.id and n.activity=='Learning');assert(not n.knowledge[key]);n.arrived=1001;assert(finish(a,1020));assert(n.knowledge[key].teacher==m.id and n.knowledge[key].sourceTick==900 and h.lessons==1 and not m.lessonHost)
 assert(h.stock==20 and h.goods==0);assert(not finish(a,1021));assert(study(a,h,n,1100));assert(h.stock==19 and h.goods==0);n.focus=100;assert(study(a,h,n,1200));assert(h.goods==1 and n.knowledge[key].practicedAt==1200)
 ''')
 def test_refuse_distant_expired_or_unpracticed_teacher(self):self.case('''
 m.practice[key]=0;assert(not begin(a,1000,m.id));m.practice[key]=6;assert(begin(a,1000,m.id));n.x=10;n.arrived=1001;assert(not finish(a,1020));assert(not n.knowledge[key]);n.x=0;assert(begin(a,1100,m.id));n.arrived=1101;assert(not finish(a,1201));assert(not n.knowledge[key])
 ''')
 def test_exclusive_teacher(self):self.case('''
 assert(begin(a,1000,m.id));local c={i=5,j=3,n=h.folk[3]};assert(not begin(c,1001,m.id));assert(m.lessonHost.student==n.id)
 ''')
 def test_production_cooldown_and_demand(self):self.case('''
 h.goods=6;n.practice[key]=6;n.knowledge[key]={tick=1};assert(not study(a,h,n,1000));assert(h.stock==20);h.goods=0;assert(study(a,h,n,1000));assert(not study(a,h,n,1001));assert(h.stock==19)
 ''')
 def test_exact_choice_and_execution(self):self.case('''
 local run=string.rep('a',32);local p={site=5,identity=n.id,worldSession=run,tick=1000,options={'learn:'..m.id,'defer'}}
 local r={actor=n.id,run=run,observed=1000,model='qwen3.5:9b',traceId=string.rep('b',32),fingerprint=string.rep('c',32),choice='learn:'..m.id}
 assert(not F.acceptModel(p,r,1400,run));r.actor=m.id;assert(not F.acceptModel(p,r,1010,run));r.actor=n.id;r.choice='practice';assert(not F.acceptModel(p,r,1010,run));r.choice='learn:'..m.id
 assert(F.acceptModel(p,r,1010,run));assert(not F.acceptModel(p,r,1011,run));assert(not n.knowledge[key]);choose(a,1020);assert(n.activity=='Learning' and n.modelSelections==1 and n.modelWork.id==r.traceId);n.arrived=1021;action(a,1040);assert(not F.acceptModel(p,r,1041,run));assert(n.lastModelOutcome.completed and n.lastModelOutcome.stage=='Learning' and n.lastModelOutcome.run==run and n.knowledge[key].teacher==m.id)
 ''')
 def test_model_packet_rotation(self):self.case('''
 local actors={};for j,x in ipairs(h.folk) do actors[j]={i=5,j=j,n=x} end;up(F.modelPacket,'people',{[5]=actors})
 local p=F.modelPacket(5,1000,string.rep('a',32));assert(p.identity==n.id and p.options[1]=='practice');assert(p.facts.known==false);local q=F.modelPacket(5,1001,string.rep('a',32));assert(q.identity==m.id and q.facts.known==true)
 ''')
 def test_stale_teacher_revalidated(self):self.case('''
 n.modelIntent={id='test',choice='learn:'..m.id,at=1000,expires=1360};m.hunger=10;choose(a,1020);assert(not n.modelWork and not n.modelSelections and not n.knowledge[key]);assert(not n.modelIntent)
 ''')

def packet():return {'site':5,'identity':'frontier:5:1','name':'Suren','tick':1000,'worldSession':'a'*32,'options':['practice','learn:frontier:5:2','defer'],'facts':{'food':8,'stock':5},'hostContext':{'schema':'heelkawn.host-context/1','world':'b'*32,'branch':'c'*32,'run':'a'*32,'origin':'fresh','snapshotStorage':'available_not_verified','mutationJournal':'unavailable'}}
def response(choice='practice'):return {'done':True,'model':b.MODEL,'done_reason':'stop','message':{'content':json.dumps({'choice':choice})}}
class Bridge(unittest.TestCase):
 def test_validate(self):
  b.validate('frontier',packet())
  for choice in ('learn:frontier:6:2','learn:frontier:5:1','teleport'):
   p=packet();p['options'].append(choice)
   with self.assertRaises(ValueError):b.validate('frontier',p)
 def test_generated_not_executed(self):
  with tempfile.TemporaryDirectory() as d:
   backend=Mock();backend.call.return_value=response();r=b.frontier_review(d,backend,packet(),'d'*64)
   self.assertEqual(r['actor'],'frontier:5:1');self.assertNotIn('completed',r)
   with sqlite3.connect(Path(d)/'Frontier_Decisions.sqlite3') as db:self.assertEqual(db.execute('select actor from decisions').fetchone(),('frontier:5:1',))
   backend.call.return_value=response('teleport')
   with self.assertRaises(ValueError):b.frontier_review(d,backend,packet(),'d'*64)
 def test_shared_gate(self):
  with tempfile.TemporaryDirectory() as d:
   backend=Mock();backend.call.return_value=response();s=b.Service(Path(d),backend=backend,verified_digest='d'*64,require_verified=True)
   with patch.object(b,'installed_digest',return_value='d'*64):
    job=s.submit('frontier',packet())['job']
    for _ in range(200):
     r=s.poll(job)
     if not r.get('pending'):break
     time.sleep(.01)
    self.assertEqual(r['choice'],'practice');self.assertFalse(b.hold_path(Path(d)).exists())
if __name__=='__main__':unittest.main(verbosity=2)
