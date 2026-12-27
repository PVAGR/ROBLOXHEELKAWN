"""Read-only offline audit of the supplied native report; no Roblox or Ollama."""
import json, pathlib, unittest
ROOT=pathlib.Path(__file__).resolve().parent

def load(name):
    return next(json.loads(line) for line in (ROOT/'evidence'/name).read_text(encoding='utf-8-sig').splitlines() if line.startswith('{'))
S=load('settlement_3532.txt'); M=load('movement_3532.txt'); I=load('infrastructure_3532.txt')
people={p['id']:p for p in S['people']}
def deficit(p):
    q=p['project']['next']; return {k:max(0,v-p['inventory'].get(k,0)) for k,v in q['cost'].items()}
class NativeAudit(unittest.TestCase):
    def test_same_snapshot(self):
        self.assertEqual({x['tick'] for x in (S,M,I)}, {3532})
        self.assertEqual({x['build'] for x in (S,M,I)}, {'HK275-rest-and-stability'})
    def test_stale_material_examples(self):
        for actor in ('HeelKawnian3:0','HeelKawnian5:0','Wanderer1:0'):
            p=people[actor]; self.assertEqual(p['task'],'construct'); self.assertEqual(p['construction']['status'],'Travelling');self.assertEqual(p['project']['detail'],'Missing material for planned component'); self.assertTrue(all(v==0 for v in deficit(p).values()))
    def test_resource_observations(self):
        self.assertEqual(S['counts']['woodlandTimberHarvested'],523);self.assertEqual(S['counts']['stoneActuallyMined'],57);self.assertEqual(I['cultivation']['wood'],350);self.assertEqual(S['stockpile']['wood'],11)
    def test_motion_observation(self):
        r=S['integration']['routeEvidence']['motion'];self.assertEqual(r['commandedWithoutSampledDisplacement'],19588);self.assertEqual(r['commanded'],28661)
        self.assertGreater(r['commandedWithoutSampledDisplacement']/r['commanded'],.68)
    def test_model_observation(self):
        self.assertEqual(S['counts']['genesisModelDecision'],8); self.assertEqual(S['counts']['genesisDecision'],512);self.assertEqual(S['integration']['shadow']['counts']['not_applied'],19)
    def test_workshop_and_homes(self):
        self.assertEqual(S['workshop']['status'],'complete'); self.assertEqual(S['workshop']['uses'],0); self.assertEqual(S['habitation']['adequate'],2);self.assertEqual(S['componentStats']['total'],90)
    def test_no_save(self):
        self.assertFalse(S['save']['available']);self.assertEqual(S['save']['saveCount'],0)
if __name__=='__main__':
    for actor in ('HeelKawnian3:0','HeelKawnian5:0','Wanderer1:0'):
        p=people[actor];print(actor, 'carried wood',p['inventory']['wood'],'required',p['project']['next']['cost'],'deficit',deficit(p),'status',p['construction']['status'], 'old detail',p['project']['detail'],flush=True)
    unittest.main(verbosity=2)
