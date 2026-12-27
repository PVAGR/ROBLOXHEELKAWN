import json,tempfile,unittest
from pathlib import Path
from assess_practical054 import run
class Fixture:
    @classmethod
    def models(cls):return ['fixture']
    @classmethod
    def chat(cls,*args,**kwargs):return 'Deliberately ungraded fixture answer.'
    research_chat=chat
class Missing(Fixture):
    @classmethod
    def models(cls):return []
class Tests(unittest.TestCase):
    def test_full_isolated_fixture(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/'report.json';r=run('fixture',p,Fixture);self.assertTrue(r['complete'],r.get('error'));self.assertEqual(len(r['cases']),12);self.assertEqual(r['backend'],'fixture-not-live');self.assertFalse(r['personal_database_opened']);self.assertEqual(r['summary']['quality'],'pending independent transcript review');self.assertEqual(json.loads(p.read_text(encoding='utf-8')),r);self.assertTrue(all(x['passed'] for x in r['checks']),r['checks'])
    def test_missing_model_report(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/'report.json';r=run('fixture',p,Missing);self.assertFalse(r['complete']);self.assertTrue(p.exists());self.assertIn('error',r)
if __name__=='__main__':unittest.main()
