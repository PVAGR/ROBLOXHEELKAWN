"""Isolated prospective comparison; the advantage is measured, not assumed."""
import argparse,json,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from gut_trial import SCOPE,GROUPS
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    dest=Path(destination);r={'format':'heelkawn-native-validation-036','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':SCOPE,'checks':[],'complete':False}
    def save():
        r['summary']={k:sum(x['status']==k for x in r['checks']) for k in ('PASS','FAIL','ERROR')};tmp=dest.with_suffix('.tmp');tmp.write_text(json.dumps(r,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(dest)
    def check(name,ok,evidence):
        r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(r['checks'][-1]['status']+': '+name,flush=True);save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-036-') as d:
        m=None
        try:
            available=backend.models();check('Local model installed',model in available,{'available':available})
            if model not in available:return r
            path=Path(d)/'m.db';m=Mind(path,backend);m.choose_model(model)
            p=m.gut_trial.create();c,e=(m.gut_trial.messages(p,a) for a in ('control','experience'));cd,ed=(json.loads(x[-1]['content']) for x in (c,e));expected=ed.pop('prior_measured_outcomes');blank=cd.pop('prior_measured_outcomes')
            check('Matched prompts differ only by reproducible prior outcomes; no test seed or cases',c[0]==e[0] and cd==ed and not blank and expected==p['training'] and len(expected)==4 and p['test_seeds'] is None and p['result'] is None,{'control':c,'experience':e,'training_seeds':p['training_seeds'],'arm_order':p['arm_order']})
            p=m.gut_trial.decide(p['id']);check('Both raw decisions committed before test generation',set(p['choices'])=={'control','experience'} and all(json.loads(p['raw'][a])==p['choices'][a] for a in p['choices']) and p['committed']>=p['created'] and p['test_seeds'] is None,p)
            m=Mind(path,backend);x=m.gut_trial.execute(p['id']);check('Independent held-out evaluation in four groups, both model arms and empirical comparator',m.gut_trial.verify(x) and len(x['result']['groups'])==len(GROUPS) and all(all(0<=v<=g['oracle'] for v in g['scores'].values()) for g in x['result']['groups'].values()),x)
            check('Experience-informed arm exceeds unaided model on normalized held-out score',x['result']['experience_delta']>0,{'result':x['result'],'interpretation':'A tie or loss is an informative negative result, not a controller defect; no superiority is assumed.'})
            m=Mind(path,backend);check('Restart preserves choices and results without re-inference or reseeding',m.gut_trial.decide(x['id'])==x and m.gut_trial.execute(x['id'])==x and m.gut_trial.verify(x),{'id':x['id'],'verified':m.gut_trial.verify(x)})
            ev=m.gut_trial.evidence();check('Measured comparison enters engineering and pursuit evidence, not personal outcome history',len(ev)==1 and ev[0] in m.evolution.evidence() and ev[0] in m.agenda.catalog() and not m.judgment.records() and m.export()['gut_trials']==[x],ev)
        except Exception as exc:r['checks'].append({'name':'Genesis 036 exception','status':'ERROR','evidence':{'type':type(exc).__name__,'error':str(exc),'diagnostics':m.rows("SELECT * FROM events WHERE kind='gut_trial_invalid'") if m else []}})
    r['complete']=len(r['checks'])==7 and not any(x['status']=='ERROR' for x in r['checks']);save();return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
