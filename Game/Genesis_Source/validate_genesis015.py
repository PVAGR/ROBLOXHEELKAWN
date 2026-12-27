"""Isolated acceptance: preserve all 39 checks; measure actual policy outcomes."""
import argparse,json,time,tempfile
from pathlib import Path
from mind import LocalModel
from validate_genesis014 import run as regression
import experiment_measurement as m
ROOT=Path(__file__).resolve().parent

def replay_014():
    old=json.loads((ROOT/'records'/'GENESIS_014_NATIVE_VALIDATION_REPORT.json').read_text(encoding='utf-8'))
    ev=next(c['evidence'] for c in old['checks'] if c['name'].startswith('Relevant investigation receives evidence'))
    c=json.loads(ev['evidence_log'][0]['packet'])['counterexample']
    inp={'case':c['case'],'allocation_a':c['baseline']['allocation'],'allocation_b':c['selected']['allocation']}
    exp=m.expected(inp)
    # Reconstruct the proposed test's erroneous substitution of the theoretical bound for actual outcomes.
    bad=m.grade(json.dumps(dict(exp,a_actual_unmet=exp['minimum_unmet'],a_avoidable=0,b_actual_unmet=exp['minimum_unmet'],b_avoidable=0)),inp)
    ok=exp['minimum_unmet']==15 and exp['a_actual_unmet']==79 and exp['a_avoidable']==64 and exp['b_actual_unmet']==15 and exp['b_avoidable']==0 and set(bad['mismatched_fields'])=={'a_actual_unmet','a_avoidable'}
    return ok,{'recomputed':exp,'incorrect':bad,'scope':'Recorded draft test formula replay using actual synthetic vectors; not fresh model inference.'}

def run(model,destination,backend=LocalModel,fixture_seed=None):
    if fixture_seed is not None and backend is LocalModel: raise ValueError('Native runs cannot override seed')
    destination=Path(destination); report={'format':'heelkawn-native-validation-015','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Isolated synthetic minds; realized outcome measurement and all 39 prior checks. No personal database or neural training.','started':time.time(),'checks':[],'complete':False}
    def save():
        destination.parent.mkdir(parents=True,exist_ok=True); tmp=destination.with_suffix('.tmp'); tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8'); tmp.replace(destination)
    def check(name,fn):
        start=time.monotonic()
        try: ok,evidence=fn(); status='PASS' if ok else 'FAIL'
        except Exception as e: status='ERROR'; evidence={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'seconds':round(time.monotonic()-start,2),'evidence':evidence}); print(f'{status}: {name}',flush=True); save()
    check('Recorded Genesis 014 test formula cannot conceal measured baseline failure',replay_014)
    with tempfile.TemporaryDirectory(prefix='heelkawn-015-') as d:
        reg=regression(model,Path(d)/'regression.json',backend,fixture_seed=fixture_seed)
        report['checks'].extend(reg['checks']); report['regression_complete']=reg['complete']; report['qualitative_dialogue']=reg.get('qualitative_dialogue',{'status':'ERROR'}); save()
        def live_measurement():
            c=next((x for x in reg['checks'] if x['name'].startswith('Relevant investigation receives evidence')),None)
            if not c or c['status']!='PASS': return False,{'reason':'Inherited investigation did not pass'}
            ev=c['evidence']; raw=ev['study'].get('experiment_measurement')
            if not raw: return False,{'reason':'Missing persisted measurement'}
            actual=json.loads(raw); packet=json.loads(ev['evidence_log'][-1]['packet']); inp=m.probe(packet); recomputed=m.grade(actual['raw'],inp)
            return actual==recomputed and actual['status']=='matched' and recomputed['expected']['a_avoidable']>0 and recomputed['expected']['b_avoidable']==0,{'measurement':actual,'independent_regrade':recomputed,'scope':'Separate live structured raw response; free-form experimental design is not automatically graded.'}
        check('Live investigation measures distinct actual outcomes under identical scarcity',live_measurement)
    report['finished']=time.time(); report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')}; report['complete']=len(report['checks'])==41 and report['regression_complete']; report['requires_human_review']='Structured measurements do not certify prose, experiment design, or novelty. No neural weight updates.'; save(); return report

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--model',default='qwen3.5:9b'); p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json'); a=p.parse_args()
    print('Genesis 015 | isolated native validation. Your personal mind is not opened.',flush=True); r=run(a.model,a.output); print('Report:',a.output,flush=True); print('Summary:',r['summary'],flush=True); print('Qualitative dialogue:',r['qualitative_dialogue']['status'],flush=True); raise SystemExit(0 if r['complete'] and r['summary']['PASS']==41 and r['qualitative_dialogue']['status']!='ERROR' else 1)
