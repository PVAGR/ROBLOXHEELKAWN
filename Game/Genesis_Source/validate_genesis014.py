"""Genesis 014: preserve native checks and separately grade scoped evidence reading."""
import argparse,json,time,tempfile
from pathlib import Path
from mind import LocalModel
from validate_genesis013 import run as regression
from allocation_reading import reading_input,expected,grade
ROOT=Path(__file__).resolve().parent

def replay_013():
    old=json.loads((ROOT/'records'/'GENESIS_013_NATIVE_VALIDATION_REPORT.json').read_text(encoding='utf-8'))
    evidence=next(c['evidence'] for c in old['checks'] if c['name'].startswith('Relevant investigation receives evidence'))
    packet=json.loads(evidence['evidence_log'][0]['packet']); inp=reading_input(packet); exp=expected(inp)
    # Structured reconstruction of two errors in the actual review, not a raw model JSON response.
    incorrect=dict(exp,case_selected_weighted_optional=inp['aggregate']['selected_weighted_optional'],hypothetical_minimum_avoidable=exp['hypothetical_minimum_unmet'])
    bad=grade(json.dumps(incorrect),inp); good=grade(json.dumps(exp),inp)
    ok=(inp['single_case']['supply']==155 and inp['single_case']['essential_demand']==154 and exp['case_selected_weighted_optional']==10 and exp['aggregate_selected_weighted_optional']==2259 and exp['hypothetical_minimum_unmet']==7 and exp['hypothetical_minimum_avoidable']==0 and set(bad['mismatched_fields'])=={'case_selected_weighted_optional','hypothetical_minimum_avoidable'} and good['status']=='matched')
    return ok,{'scope':'Replay of structured claims reconstructed from Genesis 013 review errors; no fresh inference. Hypothetical supply is explicitly changed, not measured.','incorrect':bad,'correct':good}

def run(model,destination,backend=LocalModel,fixture_seed=None):
    if fixture_seed is not None and backend is LocalModel: raise ValueError('Native runs cannot override seed')
    destination=Path(destination); report={'format':'heelkawn-native-validation-014','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Isolated synthetic minds; numerical investigation reading and all 37 prior checks. No personal database or neural training.','started':time.time(),'checks':[],'complete':False}
    def save():
        destination.parent.mkdir(parents=True,exist_ok=True); tmp=destination.with_suffix('.tmp'); tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8'); tmp.replace(destination)
    def check(name,fn):
        start=time.monotonic()
        try: ok,evidence=fn(); status='PASS' if ok else 'FAIL'
        except Exception as e: status='ERROR'; evidence={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'seconds':round(time.monotonic()-start,2),'evidence':evidence}); print(f'{status}: {name}',flush=True); save()
    check('Recorded 013 scope and scarcity errors rejected by independent structured grader',replay_013)
    with tempfile.TemporaryDirectory(prefix='heelkawn-014-') as d:
        reg=regression(model,Path(d)/'regression.json',backend,fixture_seed=fixture_seed)
        report['checks'].extend(reg['checks']); report['regression_complete']=reg['complete']; report['qualitative_dialogue']=reg.get('qualitative_dialogue',{'status':'ERROR'}); save()
        def live_reading():
            c=next((x for x in reg['checks'] if x['name'].startswith('Relevant investigation receives evidence')),None)
            if not c or c['status']!='PASS': return False,{'reason':'Inherited investigation did not pass'}
            ev=c['evidence']; raw=ev['study'].get('evidence_reading')
            if not raw: return False,{'reason':'Missing persisted evidence reading'}
            actual=json.loads(raw); packet=json.loads(ev['evidence_log'][-1]['packet']); inp=reading_input(packet)
            recomputed=grade(actual['raw'],inp)
            return actual==recomputed and actual['status']=='matched',{'reading':actual,'independent_regrade':recomputed,'scope':'Raw structured model response must match; no substitution or retry. Review prose remains separately unverified.'}
        check('Live investigation review separately reads scoped metrics and hypothetical scarcity correctly',live_reading)
    report['finished']=time.time(); report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')}; report['complete']=len(report['checks'])==39 and report['regression_complete']; report['requires_human_review']='Structured reading does not certify free-form reasoning or novelty. No neural weight updates.'; save(); return report

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--model',default='qwen3.5:9b'); p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json'); a=p.parse_args()
    print('Genesis 014 | isolated native validation. Your personal mind is not opened.',flush=True); r=run(a.model,a.output); print('Report:',a.output,flush=True); print('Summary:',r['summary'],flush=True); print('Qualitative dialogue:',r['qualitative_dialogue']['status'],flush=True); raise SystemExit(0 if r['complete'] and r['summary']['PASS']==39 and r['qualitative_dialogue']['status']!='ERROR' else 1)
