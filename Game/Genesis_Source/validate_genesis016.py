"""Genesis 016: preserve unaided checkpoint, independently verify tool-assisted path."""
import argparse,json,time,tempfile
from pathlib import Path
from mind import LocalModel
from validate_genesis015 import run as regression
import experiment_measurement as m
import measurement_ledger as ledger
ROOT=Path(__file__).resolve().parent

def replay_015():
    report=json.loads((ROOT/'records'/'GENESIS_015_NATIVE_VALIDATION_REPORT.json').read_text(encoding='utf-8'))
    observed=report['checks'][-1]['evidence']['measurement']; result=m.grade(observed['raw'],observed['input'])
    worked=ledger.calculate(observed['input'])
    return (observed==result and len(result['mismatched_fields'])==6 and worked['totals']==result['expected']),{'raw_regrade':result,'independent_ledger':worked,'scope':'Actual archived 015 live failure replay; no fresh inference.'}

def run(model,destination,backend=LocalModel,fixture_seed=None):
    if fixture_seed is not None and backend is LocalModel: raise ValueError('Native runs cannot override seed')
    destination=Path(destination); report={'format':'heelkawn-native-validation-016','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Isolated synthetic minds; unaided measurement remains independently graded; tool-assisted interpretation is separate. No personal database or neural training.','started':time.time(),'checks':[],'complete':False}
    def save():
        destination.parent.mkdir(parents=True,exist_ok=True); tmp=destination.with_suffix('.tmp'); tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8'); tmp.replace(destination)
    def check(name,fn):
        start=time.monotonic()
        try: ok,evidence=fn(); status='PASS' if ok else 'FAIL'
        except Exception as e: status='ERROR'; evidence={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'seconds':round(time.monotonic()-start,2),'evidence':evidence}); print(f'{status}: {name}',flush=True); save()
    check('Recorded Genesis 015 live arithmetic failure independently reproduced with worked ledger',replay_015)
    with tempfile.TemporaryDirectory(prefix='heelkawn-016-') as d:
        reg=regression(model,Path(d)/'regression.json',backend,fixture_seed=fixture_seed)
        report['checks'].extend(reg['checks']); report['regression_complete']=reg['complete']; report['qualitative_dialogue']=reg.get('qualitative_dialogue',{'status':'ERROR'}); save()
        def persisted():
            c=next((x for x in reg['checks'] if x['name'].startswith('Relevant investigation receives evidence')),None)
            if not c or c['status']!='PASS': return False,{'reason':'Inherited investigation did not pass'}
            study=c['evidence']['study']; stored=json.loads(study['measurement_ledger']); raw=json.loads(study['experiment_measurement']); packet=json.loads(c['evidence']['evidence_log'][-1]['packet']); inp=m.probe(packet); recomputed=ledger.calculate(inp)
            return stored==recomputed and raw['expected']==recomputed['totals'],{'stored':stored,'recomputed':recomputed,'unaided_status':raw['status'],'scope':'Independent arithmetic ledger; does not upgrade the unaided check.'}
        check('Worked measurement ledger retained in investigation and independently recomputed',persisted)
        def assisted():
            c=next((x for x in reg['checks'] if x['name'].startswith('Relevant investigation receives evidence')),None)
            if not c or c['status']!='PASS': return False,{'reason':'Inherited investigation did not pass'}
            packet=json.loads(c['evidence']['evidence_log'][-1]['packet']); source=packet['counterexample']['case']['supply']; cases=[]
            for offset,swap in ((1,True),(2,False)):
                inp=m.probe({'counterexample':{'case':{'supply':source+offset}}})
                if swap: inp['allocation_a'],inp['allocation_b']=inp['allocation_b'],inp['allocation_a']
                worked=ledger.calculate(inp); answer=ledger.read_model(backend,model,worked); cases.append({'ledger':worked,'answer':answer})
            return all(x['answer']['status']=='matched' for x in cases),{'cases':cases,'scope':'Two distinct fresh synthetic comparisons with opposite preferred policy labels; tool-assisted only, raw responses graded without correction.'}
        check('Live model interprets independent calculation ledger for two fresh policy comparisons',assisted)
    report['finished']=time.time(); report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')}; report['complete']=len(report['checks'])==44 and report['regression_complete']; report['requires_human_review']='Tool-assisted results do not certify unaided arithmetic, prose, design, or novelty. No neural weight updates.'; save(); return report

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--model',default='qwen3.5:9b'); p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json'); a=p.parse_args()
    print('Genesis 016 | isolated native validation. Your personal mind is not opened.',flush=True); r=run(a.model,a.output); print('Report:',a.output,flush=True); print('Summary:',r['summary'],flush=True); print('Qualitative dialogue:',r['qualitative_dialogue']['status'],flush=True); raise SystemExit(0 if r['complete'] and r['summary']['PASS']==44 and r['qualitative_dialogue']['status']!='ERROR' else 1)
