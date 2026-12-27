"""Native acceptance: inherited checks plus independent scheduling and evidence routing."""
import argparse, json, tempfile, time, uuid
from pathlib import Path
from mind import Mind, LocalModel
import scheduling as s
from validate_genesis007 import run as regression
ROOT=Path(__file__).resolve().parent
QUERY='In the recorded synthetic job scheduling experiment, what were the total held-out weighted tardiness costs for FIFO and the selected policy? Reply in exactly this form: baseline=NUMBER; selected=NUMBER. Use the experiment evidence, not estimates.'


def run(model,destination,backend=LocalModel,fixture_seed=None):
    if fixture_seed is not None and backend is LocalModel: raise ValueError("Native runs cannot override random seed")
    destination=Path(destination)
    report={'format':'heelkawn-native-validation-008','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Isolated synthetic databases; two bounded experimental domains, not general learning. No personal mind accessed.','started':time.time(),'checks':[],'complete':False}
    def save():
        destination.parent.mkdir(parents=True,exist_ok=True); tmp=destination.with_suffix('.tmp'); tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8'); tmp.replace(destination)
    def check(name,fn):
        t=time.monotonic()
        try: ok,evidence=fn(); status='PASS' if ok else 'FAIL'
        except Exception as e: status='ERROR'; evidence={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'seconds':round(time.monotonic()-t,2),'evidence':evidence}); print(f'{status}: {name}',flush=True); save()
    save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-008-') as d:
        path=Path(d)/'two-domains.sqlite3'; m=Mind(path,backend); seed=uuid.uuid4().int%(2**30) if fixture_seed is None else fixture_seed
        # No resampling or retrying to hide a failed independent test.
        def learn():
            nonlocal r,allocation
            allocation=m.experiments.run(seed); r=m.scheduling.run(seed)
            p=s.reconstruct(r); h=r['heldout_scores']; lower=r['oracle_cost']; chosen=r['selected']
            ok=bool(p) and r['candidate_count']==27 and lower<=h[chosen]<=h[s.EDD] and h[chosen]<h['fifo']
            return ok,{'experiment':r,'packet':p,'seed':seed}
        r=None; allocation=None
        check('Scheduling searches composite policies and beats FIFO without losing to earliest deadline on held-out cases',learn)
        def transfer():
            x=Mind(path,backend); fresh=s.cases(seed+2**32,12); p=x.scheduling.learned_policy(); outputs=[x.scheduling.predict(c) for c in fresh]; selected=s.score(outputs); fifo=s.score([s.evaluate(c,'fifo') for c in fresh]); edd=s.score([s.evaluate(c,s.EDD) for c in fresh]); optimum=sum(s.optimal_cost(c) for c in fresh)
            ok=bool(r and r['passed']) and p==r['selected'] and x.config('identity')==m.config('identity') and x.config('model')=='' and optimum<=selected<fifo
            return ok,{'policy':p,'model_selected':x.config('model'),'identity_preserved':x.config('identity')==m.config('identity'),'fresh_cases':fresh,'results':outputs,'total_weighted_tardiness':{'fifo':fifo,'earliest_deadline':edd,'selected':selected,'exact_optimum':optimum}}
        check('Retained scheduling policy transfers to fresh cases after restart without model',transfer)
        def separation():
            x=Mind(path,backend); p=x.evidence.for_text('job scheduling deadlines'); a=x.evidence.for_text('water allocation'); mixed=x.evidence.for_text('job scheduling deadlines and water allocation'); other=x.evidence.for_text('What is music?'); bad=json.loads(json.dumps(r)); bad['oracle_cost']+=1
            # Check a corrupted database copy, not merely an in-memory dictionary.
            corrupt=Mind(Path(d)/'corrupt.sqlite3',backend); rec=corrupt.scheduling.run(seed)
            with corrupt.db() as c: c.execute('UPDATE experiments SET report=? WHERE id=?',(json.dumps({k:v for k,v in bad.items() if k not in ('id','created')}),rec['id']))
            checks={'scheduling_only':bool(p and p['experiment_id']==r['id'] and p['version']==s.VERSION),'allocation_only':bool(a and a['experiment_id']==allocation['id'] and a['version']=='allocation-v1'),'mixed_excluded':mixed is None,'unrelated_excluded':other is None,'tampered_rejected':s.reconstruct(bad) is None and corrupt.evidence.for_text('job scheduling deadlines') is None and corrupt.scheduling.learned_policy()=='fifo'}
            return all(checks.values()),{'checks':checks,'allocation_id':allocation['id'],'scheduling_id':r['id']}
        check('Evidence routing separates domains and rejects altered scheduling results',separation)
        def recall():
            x=Mind(path,backend); x.choose_model(model); ans=x.converse(QUERY); e=ans.get('evidence_check') or {}; log=x.evidence.history(); expected=[r['heldout_scores']['fifo'],r['heldout_scores'][r['selected']]]
            ok=ans['response_source']=='model' and e.get('scope')=='schedule_aggregate' and e.get('expected')==expected and e.get('actual')==expected and e.get('model_matched') is True and bool(log) and log[-1]['experiment']==r['id'] and json.loads(log[-1]['packet'])['version']==s.VERSION
            return ok,{'expected':expected,'reply':ans,'evidence_log':log[-1] if log else None}
        check('Live model recalls scheduling totals from correct domain after restart without correction',recall)
        reg=regression(model,Path(d)/'regression.json',backend); report['checks'].extend(reg['checks']); report['regression_complete']=reg['complete']
    report['finished']=time.time(); report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')}; report['complete']=len(report['checks'])==22 and report['regression_complete']; report['requires_human_review']='Open-ended dialogue and investigation prose remain unverified. Candidate formulas, domains and objectives are developer-defined; no cross-domain learning transfer or neural training established.'; save(); return report

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--model',default='qwen3.5:9b'); p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json'); a=p.parse_args()
    print('Genesis 008 | isolated native validation. Your personal mind is not opened.',flush=True); r=run(a.model,a.output); print('Report:',a.output,flush=True); print('Summary:',r['summary'],flush=True); raise SystemExit(0 if r['complete'] and r['summary']['PASS']==22 else 1)
