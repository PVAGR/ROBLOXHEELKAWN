import copy,json,tempfile,unittest
from experience_context import recall,pack,size
from test257j import modern
from test258 import obs
from test259l import meal,repair
from test260 import gift
from test252 import Fake
from model_bridge import ResidentMind,validate
from truman import dump

def base(*events):
    p=obs(*events);p['tick']=20;p['exactExpires']=2400
    return p

def source(p,id='trace'):
    return {'id':id,'packet':dump({'observation':p})}

def context(p,derived=None):
    return {'observation':p,'pastIntentionsAndLetters':[],'recordedOutcomes':[],'pastRecordedObservations':[],'derivedEvidence':derived or {}}

class Recall(unittest.TestCase):
    def test_recall_after_snapshot_eviction(self):
        old=base(meal());new=base();new['tick']=30
        x,refs=recall(new,[source(old)]);self.assertEqual(x['personalEvents'],old['personalEvents']);self.assertEqual(refs[0]['sourceTrace'],'trace');self.assertEqual(new['personalEvents'],[])
    def test_same_run_branch_and_actor_only(self):
        new=base();new['tick']=30
        for mut in (lambda x:x.update(identity='other'),lambda x:x.update(worldSession='e'*32),lambda x:x['hostContext'].update(branch='d'*32),lambda x:x.update(tick=31)):
            old=base(meal());mut(old);self.assertEqual(recall(new,[source(old)])[1],[])
    def test_no_legacy_unstamped_or_old_body(self):
        old=base(meal());new=base();new['tick']=30;new['exactScope']['body']=99
        self.assertEqual(recall(new,[source(old)])[1],[])
        old['personalEvents'][0].pop('hostRun');old['personalEvents'][0].pop('hostBranch');self.assertEqual(recall(base(),[source(old)])[1],[])
    def test_age_and_future(self):
        old=base(meal());new=base();new['tick']=3000;self.assertEqual(recall(new,[source(old)])[1],[])
        old['personalEvents'][0]['tick']=21;self.assertEqual(recall(base(),[source(old)])[1],[])
    def test_identical_dedup_conflicts_retained(self):
        e=meal();other=meal(hungerAfter=.9);p=base(e);x,refs=recall(p,[source(base(e,other)),source(base(other),'second')]);self.assertEqual(len(x['personalEvents']),2);self.assertEqual(len(refs),1)
    def test_limit(self):
        rows=[source(base(gift(sequence=i)),str(i)) for i in range(60)];p=base();x,refs=recall(p,rows,limit=4);self.assertEqual(len(refs),4);self.assertEqual(len(x['personalEvents']),4)
    def test_real_bridge_recall_after_restart(self):
        p=base(meal(),repair());q=base();q['tick']=30;f=Fake()
        with tempfile.TemporaryDirectory() as d:
            ResidentMind(d,validate('action',p)).infer('action',p,f)
            m=ResidentMind(d,validate('action',q));m.infer('action',q,f)
            latest=m.rows('SELECT packet FROM traces ORDER BY rowid DESC LIMIT 1')[0];saved=json.loads(latest['packet']);sent=json.loads(f.calls[-1][0][-1]['content'])
            self.assertEqual(saved['observation']['personalEvents'],[]);self.assertEqual(len(saved['recalledPhysicalSources']),2);self.assertIn('food_consumption',{r['stage'] for r in sent['derivedEvidence']['measuredLifeEvents']});self.assertNotIn('recalledPhysicalSources',sent)
    def test_conflicting_historical_event_rejected_by_projection(self):
        p=base(meal());q=base(meal(inputBefore=4,inputAfter=3));q['tick']=30;f=Fake()
        with tempfile.TemporaryDirectory() as d:
            m=ResidentMind(d,validate('action',p));m.infer('action',p,f);m.infer('action',validate('action',q),f)
            self.assertNotIn('measuredLifeEvents',json.loads(f.calls[-1][0][-1]['content'])['derivedEvidence'])

class Pack(unittest.TestCase):
    def test_small_input_preserved(self):
        p=base(meal());c=context(p,{'measuredLifeEvents':[{'stage':'food_consumption'}]});r=pack(c,p,'action');self.assertEqual(r['observation']['personalEvents'],p['personalEvents']);self.assertEqual(r['derivedEvidence'],c['derivedEvidence'])
    def test_large_input_keeps_exact_and_inventory_and_audit(self):
        p=base();p['personalEvents']=[{'kind':'ordinary','data':{'text':'z'*8000}}];p['knownPlaces']=[{'name':'z'*7000}];p['tools']=[{'artifact':'X','type':'stone'}];p['projectEvidence']={'project':'7'};p['currentBlockers']={'construct':{'reason':'no access'}}
        e={'measuredLifeEvents':[{'stage':'food_consumption'}],'physicalStageComparison':[{'conflict':'component kind disagreement'}],'physicalConstruction':[{'data':'y'*7000}], 'exactHistory':[{'state':'unknown'}]}
        c=context(p,e);before=copy.deepcopy(c);r=pack(c,p,'action',budget=6000)
        self.assertEqual(c,before);self.assertEqual(r['observation']['exactOptions'],p['exactOptions']);self.assertEqual(r['observation']['ownInventory'],p['ownInventory']);self.assertEqual(r['observation']['projectEvidence'],p['projectEvidence']);self.assertIn('physicalStageComparison',r['derivedEvidence']);self.assertIn('measuredLifeEvents',r['derivedEvidence']);self.assertLessEqual(size(r),6000);self.assertIn('observation.personalEvents',r['contextSelection']['omitted'])
    def test_no_raw_construction_without_conflict_comparison(self):
        p=base();c=context(p,{'physicalStageComparison':[{'conflict':'x'*9000}],'physicalConstruction':[{'stage':'placement_payment'}]});r=pack(c,p,'action',budget=4000);self.assertNotIn('physicalConstruction',r['derivedEvidence'])
    def test_mandatory_overflow_abstains(self):
        p=base();p['exactOptions'][0]['detail']='x'*5000
        with self.assertRaisesRegex(ValueError,'Mandatory current facts'):pack(context(p),p,'action',budget=3000)
    def test_large_bridge_packet_reaches_model_trace_unchanged(self):
        p=base(meal());p['knownPlaces']=[{'name':'z'*17000}];p=validate('action',p);f=Fake()
        with tempfile.TemporaryDirectory() as d:
            m=ResidentMind(d,p);r=m.infer('action',p,f);saved=json.loads(m.rows('SELECT packet FROM traces')[0]['packet']);sent=json.loads(f.calls[0][0][-1]['content']);self.assertEqual(r['exactToken'],'o2');self.assertEqual(saved['observation'],p);self.assertEqual(sent['observation']['exactOptions'],p['exactOptions']);self.assertLessEqual(size(sent),16000);self.assertIn('measuredLifeEvents',sent['derivedEvidence'])
if __name__=='__main__':unittest.main(verbosity=2)
