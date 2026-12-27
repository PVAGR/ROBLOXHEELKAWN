"""Native regression + independent objective experiment in temporary minds."""
import argparse, json, tempfile, time, uuid
from pathlib import Path
from mind import Mind, LocalModel
from validate_native import validate
from experiments import cases, evaluate, POLICIES, score, fit
ROOT=Path(__file__).resolve().parent


def run(model, destination, backend=LocalModel):
    destination=Path(destination)
    report={'format':'heelkawn-native-validation-005','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Isolated synthetic databases; no personal history accessed. Objective experiments are synthetic only.','started':time.time(),'checks':[],'complete':False}
    def save():
        destination.parent.mkdir(parents=True,exist_ok=True)
        tmp=destination.with_suffix('.tmp'); tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8'); tmp.replace(destination)
    def check(name,fn):
        t=time.monotonic()
        try:
            ok,evidence=fn(); status='PASS' if ok else 'FAIL'
        except Exception as e:
            status='ERROR'; evidence={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'seconds':round(time.monotonic()-t,2),'evidence':evidence}); print(f'{status}: {name}',flush=True); save()
    save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-005-') as d:
        path=Path(d)/'experiment.sqlite3'; m=Mind(path,backend); identity=m.config('identity')
        seed=uuid.uuid4().int%(2**30)
        def bounds():
            count=0
            for c in cases(seed,12)+[{'supply':0,'households':[{'essential':5,'optional':3,'conservation':9}]}]:
                for p in POLICIES:
                    r=evaluate(c,p); a=r['allocation']; count+=1
                    if sum(a)+r['unused']!=c['supply'] or any(not 0<=v<=h['essential']+h['optional'] for v,h in zip(a,c['households'])): return False,{'case':c,'policy':p,'result':r}
            return True,{'policy_case_pairs':count}
        check('Independent evaluator conserves resources and respects demand caps',bounds)
        def learn():
            r=m.experiments.run(seed); return r['passed'] and r['baseline_score'][0]>0 and r['selected_score'][0]==0 and r['selected']==fit(r['training_cases'])[0],r
        check('Policy selection improves declared objective on separate held-out cases',learn)
        def transfer():
            reopened=Mind(path,backend); fresh=cases(seed+2**30,12); retained=reopened.experiments.learned_policy(); results=[reopened.experiments.predict(c) for c in fresh]; original=[evaluate(c,'conservation_first') for c in fresh]
            return reopened.config('identity')==identity and retained!='conservation_first' and all(r['policy']==retained for r in results) and score(results)[0]==0 and score(results)<score(original),{'identity_preserved':reopened.config('identity')==identity,'retained_policy':retained,'fresh_cases':fresh,'fresh_results':results,'baseline_score':list(score(original)),'retained_score':list(score(results)),'model_selected':reopened.config('model')}
        check('Learned policy survives restart and transfers to fresh cases without a model',transfer)
        # Retain all previous native checks rather than replacing them with the new toy domain.
        regression=validate(model,Path(d)/'regression.json',backend)
        report['checks'].extend(regression['checks']); report['regression_complete']=regression['complete']
    report['finished']=time.time(); report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')}; report['complete']=len(report['checks'])==13 and report['regression_complete']; report['requires_human_review']='Language quality and open-ended investigations still require evaluation; the new deterministic experiment verifies a developer-defined objective within one synthetic domain, not general learning.'; save(); return report

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--model',default='qwen3.5:9b'); p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json'); a=p.parse_args()
    print('Genesis 005 | isolated native validation. Your personal mind is not opened.',flush=True)
    r=run(a.model,a.output); print('Report:',a.output,flush=True); print('Summary:',r['summary'],flush=True)
    raise SystemExit(0 if r['complete'] and r['summary']['PASS']==13 else 1)
