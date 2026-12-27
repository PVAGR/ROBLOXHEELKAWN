"""Isolated live computational discovery milestone; no personal DB."""
import argparse,json,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from computational_lab import DOMAINS,grade
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    dest=Path(destination);r={'format':'heelkawn-native-validation-035','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Two model-selected bounded computational experiments, not physical discovery or general intelligence.','checks':[],'complete':False}
    def save():
        r['summary']={k:sum(x['status']==k for x in r['checks']) for k in ('PASS','FAIL','ERROR')};tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(r,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(dest)
    def check(name,ok,evidence):
        r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(r['checks'][-1]['status']+': '+name,flush=True);save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-035-') as d:
        m=None
        try:
            available=backend.models();check('Local model installed',model in available,{'available':available})
            if model not in available:return r
            path=Path(d)/'m.db';m=Mind(path,backend);m.choose_model(model)
            plans=[m.computational.plan(domain) for domain in DOMAINS];check('Two model-authored strategies and predictions committed before case generation',all(p['result'] is None and p['plan']['strategy'] in DOMAINS[p['domain']]['candidates'] for p in plans) and not m.computational.evidence(),plans)
            executed=[m.computational.execute(p['id']) for p in plans]
            for p in executed:
                x=p['result'];check(p['domain']+' executes 24 matched unseen cases and exact oracle bounds',len(x['cases'])==24 and sum(x['scores'][k] for k in ('wins','ties','losses'))==24 and all(c['oracle']['score']>=max(c['candidate']['score'],c['baseline']['score']) for c in x['cases']) and p['executed']>=p['created'],p)
            reviewed=[m.computational.review(p['id']) for p in executed]
            check('Raw model interpretations match independently measured comparisons and prediction assessments',all(all(p['review'][k]==v for k,v in grade(p['plan'],p['result']).items()) for p in reviewed),[{'id':p['id'],'raw':p['review_raw'],'review':p['review'],'expected':grade(p['plan'],p['result'])} for p in reviewed])
            m=Mind(path,backend);check('Both trials reproduce after restart; re-execution and review preserve exact history',all(m.computational.verify(p) and m.computational.execute(p['id'])==p and m.computational.review(p['id'])==p for p in reviewed),[{'id':p['id'],'scores':p['result']['scores'],'verified':m.computational.verify(p)} for p in reviewed])
            evidence=m.computational.evidence();check('Measured findings reach engineering evidence and pursuit catalog without changing personal outcomes',len(evidence)==2 and all(e in m.evolution.evidence() and e in m.agenda.catalog() for e in evidence) and not m.judgment.records() and len(m.export()['computational_trials'])==2,evidence)
        except Exception as e:r['checks'].append({'name':'Genesis 035 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e),'diagnostics':m.rows("SELECT * FROM events WHERE kind='computational_invalid'") if m else []}})
    r['complete']=len(r['checks'])==7 and not any(x['status']=='ERROR' for x in r['checks']);save();return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
