"""Private communion protocol, durable generated receipts and actual adapted Lua acceptance. No native Qwen/Studio."""
import json,sqlite3,tempfile,unittest,sys,time
from pathlib import Path
from unittest.mock import Mock,patch
import model_bridge as b
ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT/'Merge_FirstLight/Tests'))
from portable import adapt,run

def packet(site=1):
    return {'name':b.WATCH_NAMES[site-1],'site':site,'identity':'watch:'+str(site),'worldSession':'a'*32,'tick':50,'options':['Fields','Homes'],'facts':{'place':'The Fork','people':['Dawn'],'question':'Why are the gardens empty?\nPlease explain in detail.'},'previous':'','hostContext':{'schema':'heelkawn.host-context/1','world':'b'*32,'branch':'c'*32,'run':'a'*32,'origin':'fresh','snapshotStorage':'available_not_verified','mutationJournal':'unavailable'}}

def response(answer=None):
    return {'done':True,'model':b.MODEL,'done_reason':'stop','message':{'content':json.dumps({'answer':answer or 'The records do not establish the cause.\n'+'I would compare seed stock and access. '*15,'reflection':'I am interested in agricultural evidence.'})}}

class Communion(unittest.TestCase):
    def test_private_schema_long_answer_and_ledger(self):
        p=packet();p['facts']['question']+=' Details.'*100
        with tempfile.TemporaryDirectory() as d:
            backend=Mock();backend.call.return_value=response();r=b.communion_review(d,backend,p,'d'*64)
            self.assertGreater(len(r['answer']),230);self.assertNotIn('priority',r)
            self.assertEqual(r['watcher'],'watch:1')
            call=backend.call.call_args.args[1];self.assertEqual(call['format']['required'],['answer','reflection']);self.assertNotIn(b.WATCH_VOICES[0],call['messages'][0]['content'])
            with sqlite3.connect(Path(d)/'Amarith_Reviews.sqlite3') as db:
                self.assertEqual(db.execute('select watcher from communion where id=?',(r['traceId'],)).fetchone(),('watch:1',))
                self.assertIsNone(db.execute("select name from sqlite_master where name='reviews'").fetchone())
    def test_validation(self):
        p=packet();b.validate('communion',p)
        for q in ['x'*2001,'\x00bad','é'*2001,'   ']:
            p['facts']['question']=q
            with self.assertRaises(ValueError):b.validate('communion',p)
        p=packet();p['name']='Oreth'
        with self.assertRaises(ValueError):b.validate('communion',p)
        p=packet();p['facts']['earlier']=[{'question':'q','answer':'a','at':51,'id':'e'*32}]
        with self.assertRaises(ValueError):b.validate('communion',p)
    def test_history_is_scoped_and_bounded(self):
        p=packet(4);p['facts']['profile']='I value practical mining.'
        p['facts']['earlier']=[{'question':'Earlier '+str(i),'answer':'garden seeds' if i==7 else 'stone','at':i,'id':f'{i:032x}'} for i in range(10,0,-1)]
        with tempfile.TemporaryDirectory() as d:
            backend=Mock();backend.call.return_value=response();b.communion_review(d,backend,p,'d'*64)
            seen=json.loads(backend.call.call_args.args[1]['messages'][1]['content']);self.assertEqual(seen['name'],'Oreth');self.assertEqual(seen['selfReflection'],p['facts']['profile']);self.assertLessEqual(len(seen['correspondenceNewestFirst']),7)
            self.assertTrue(all(row in p['facts']['earlier'] for row in seen['correspondenceNewestFirst']))
    def test_reject_incomplete_or_action_response(self):
        with tempfile.TemporaryDirectory() as d:
            backend=Mock();backend.call.return_value={**response(),'done_reason':'length'}
            with self.assertRaises(ValueError):b.communion_review(d,backend,packet(),'d'*64)
            backend.call.return_value=response();backend.call.return_value['message']['content']='{"priority":"Fields","advice":"x","check":"y"}'
            with self.assertRaises(ValueError):b.communion_review(d,backend,packet(),'d'*64)
            self.assertFalse((Path(d)/'Amarith_Reviews.sqlite3').exists())
    def test_service_single_gate(self):
        with tempfile.TemporaryDirectory() as d:
            backend=Mock();backend.call.return_value=response();s=b.Service(Path(d),backend=backend,verified_digest='d'*64,require_verified=True)
            with patch.object(b,'installed_digest',return_value='d'*64):
                job=s.submit('communion',packet())['job']
                for _ in range(200):
                    r=s.poll(job)
                    if not r.get('pending'):break
                    time.sleep(.01)
                self.assertIn('answer',r);self.assertFalse(b.hold_path(Path(d)).exists())
    def test_lua_private_acceptance_does_not_change_public_advice(self):
        src=adapt((ROOT/'Complete_Embedded_Source/ServerStorage/HeelKawn/Amarith.luau').read_text())
        run('''script={Parent={Frontier={},VeilCraft={},Kharadum={}}};require=function()return {}end
Vector3={new=function()end};CFrame={new=function()end}
local V=(function()\n'''+src+'''\nend)()
local function up(f,name,value)
 for i=1,100 do local n,v=debug.getupvalue(f,i);if not n then break end;if n==name then if value~=nil then debug.setupvalue(f,i,value) end;return v end end
 error('missing '..name)
end
local receive=up(V.step,'receive');local k={last={priority='Homes',traceId='public'},reviews=2,lastFacts={}}
up(receive,'s',{keepers={[1]=k}});up(receive,'t',{brain={session=function()return 'run'end}})
up(receive,'chatPages',{});up(receive,'failedQuestions',{});up(receive,'errors',{})
local input={site=1,worldSession='run',tick=12,identity='watch:1',facts={question='hello'}}
local reply={model='qwen3.5:9b',run='run',observed=12,watcher='watch:1',traceId=string.rep('a',32),fingerprint=string.rep('b',64),answer='long answer',reflection='new interest'}
up(receive,'ready',{ok=true,result=reply,input=input});receive()
assert(k.last.traceId=='public' and k.reviews==2 and k.letters[1].answer=='long answer' and k.privateProfile=='new interest')
reply.watcher='watch:2';up(receive,'ready',{ok=true,result=reply,input=input});receive()
assert(#k.letters==1 and up(receive,'failedQuestions')[1]=='hello')
''')
if __name__=='__main__':unittest.main(verbosity=2)
