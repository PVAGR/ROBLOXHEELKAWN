import copy,json,tempfile,unittest
from unittest.mock import patch
from project_reasoning import physical_stage_comparison as compare
from test252 import Fake,packet
import model_bridge as b

def payment(inc='A',tick=4):
    return {'tick':tick,'kind':'physicalPaymentObserved','data':{'component':1,'incarnation':inc,'kind':'workbench','paid':{'wood':4},'before':{'wood':5},'after':{'wood':1},'projectId':7,'prepared':False}}
def geometry(inc='A',tick=5):
    return {'tick':tick,'kind':'physicalGeometryObserved','data':{'component':1,'incarnation':inc,'kind':'workbench','beforeProgress':.4,'afterProgress':1,'geometryRevision':3}}
def access(inc='A',tick=6):
    return {'tick':tick,'kind':'physicalAccessObserved','data':{'component':1,'incarnation':inc,'kind':'workbench','geometryRevision':3,'activity':'benchCraft'}}
def output(inc='A',tick=7):
    e=payment(inc,tick);e['kind']='physicalBenchOutputObserved';e['data'].update(artifact='tool1',toolType='axe');return e
def obs(*events):return {**packet(),'personalEvents':list(events)}
class StageComparison(unittest.TestCase):
    def test_all_stages_not_habitation_or_productivity(self):
        r=compare(obs(payment(),geometry(),access(),output()))[0]
        self.assertTrue(all(v['status']=='host_reported' for v in r['stageEvidence'].values()))
        for k in ('currentAccess','habitation','laterProductivity'):self.assertEqual(r[k],'unknown')
        self.assertEqual(r['projectBinding'],'unverified');self.assertEqual(r['reportedProjectHints'],['7'])
    def test_incarnation_isolation(self):
        rows=compare(obs(payment('A'),geometry('B'),access('B')));by={r['incarnation']:r for r in rows}
        self.assertEqual(by['A']['stageEvidence']['geometry_completed']['status'],'unknown');self.assertEqual(by['B']['stageEvidence']['placement_payment']['status'],'unknown')
    def test_duplicate_exact(self):
        self.assertEqual(compare(obs(payment(),payment())),compare(obs(payment())))
    def test_conflicting_payment_withholds(self):
        e=payment();e['data']['before']['wood']=6;e['data']['after']['wood']=2
        self.assertEqual(compare(obs(payment(),e))[0]['stageEvidence']['placement_payment'],{'status':'conflicting_observations'})
    def test_repeated_artifact_withholds(self):
        self.assertEqual(compare(obs(output(tick=6),output(tick=7)))[0]['stageEvidence']['paid_tool_output']['status'],'conflicting_observations')
    def test_future_and_invalid_arithmetic_rejected(self):
        bad=payment();bad['data']['after']['wood']=3
        self.assertEqual(compare(obs(bad,geometry(tick=11))),[])
    def test_staleness_not_current(self):
        r=compare(obs(access(tick=1)))[0];self.assertEqual(r['stageEvidence']['access_at_observation']['ageTicks'],9);self.assertEqual(r['currentAccess'],'unknown')
    def test_kind_disagreement(self):
        e=geometry();e['data']['kind']='bed';self.assertIn('conflict',compare(obs(payment(),e))[0])
    def test_repeated_access_allowed(self):
        r=compare(obs(access(tick=4),access(tick=7)))[0];self.assertEqual(r['stageEvidence']['access_at_observation']['tick'],7)
    def test_paired_identical_input_fixture(self):
        p=b.validate('action',obs(payment(),geometry(),access(),output()));a=Fake();c=Fake()
        with tempfile.TemporaryDirectory() as d:b.ResidentMind(d,p).infer('action',p,a)
        with tempfile.TemporaryDirectory() as d,patch('model_bridge.physical_stage_comparison',return_value=[]):b.ResidentMind(d,p).infer('action',p,c)
        enhanced=json.loads(a.calls[-1][0][-1]['content']);baseline=json.loads(c.calls[-1][0][-1]['content'])
        self.assertIn('physicalStageComparison',enhanced['derivedEvidence']);enhanced['derivedEvidence'].pop('physicalStageComparison');self.assertEqual(enhanced,baseline)
        self.assertEqual(a.calls[-1][1],c.calls[-1][1]);self.assertEqual(a.calls[-1][0][0],c.calls[-1][0][0])
if __name__=='__main__':unittest.main()
