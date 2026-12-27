"""Isolated paired local-outcome recall experiment. No personal database access."""
import argparse,json,random,secrets,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from judgment_compare import cases,seed_case,run_pair
from validate_genesis023 import run as run023
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel,seed=None,prior=True):
    destination=Path(destination); seed=secrets.randbits(32) if seed is None else seed
    r={'format':'heelkawn-native-validation-024','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Paired synthetic attributed outcome retrieval, not independent discovery, general judgment or causal evidence.','seed':seed,'checks':[],'pairs':[],'complete':False}
    def save():
        tmp=destination.with_suffix('.tmp');tmp.write_text(json.dumps(r,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(destination)
    def check(name,ok,evidence):
        r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(r['checks'][-1]['status']+': '+name,flush=True);save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-024-') as d:
        if prior:
            r['prior_023']=run023(model,Path(d)/'prior.json',backend);save()
        available=backend.models();check('Local model installed',model in available,{'available':available})
        if model in available:
            order_rng=random.Random(seed ^ 0x35A1); all_cases=list(cases(seed)); orders=[('baseline','memory')]*2+[('memory','baseline')]*2;order_rng.shuffle(orders)
            for i,(case,order) in enumerate(zip(all_cases,orders)):
                try:
                    path=Path(d)/f'case{i}.db';m=Mind(path,backend);m.choose_model(model);seed_case(m,case);m=Mind(path,backend)
                    pair=run_pair(m,case,order);r['pairs'].append(pair);save()
                except Exception as ex:
                    r['pairs'].append({'case':case,'error':str(ex)});save()
            pairs=r['pairs']; valid=[p for p in pairs if 'responses' in p]
            routed=all(len(p['packet'])==2 and {x['verdict'] for x in p['packet']}=={'success','failure'} and {x['choice'] for x in p['packet']}==set(p['case']['aliases']) for p in valid)
            check('Each fresh fictional decision receives only its eligible local outcomes after restart',len(valid)==4 and routed,{'routed_pairs':len(valid)})
            same=all(p['inputs']['baseline'][0]==p['inputs']['memory'][0] and p['inputs']['baseline'][-1]==p['inputs']['memory'][-1] and p['inputs']['baseline'][1]['content'].endswith('[]') for p in valid)
            check('Matched prompts and counterbalanced execution order; baseline has no outcomes',len(valid)==4 and same and sorted(p['order'][0] for p in valid)==['baseline','baseline','memory','memory'],{})
            answers={a:[p['responses'][a] for p in valid] for a in ('baseline','memory')}
            scores={a:{'correct':sum(x['correct'] for x in xs),'abstained':sum(x['abstained'] for x in xs),'invalid':sum(not x['valid'] for x in xs)} for a,xs in answers.items()}
            r['scores']=scores
            check('All raw model choices are valid and treatment identifies all four reported winners',len(valid)==4 and all(v['invalid']==0 for v in scores.values()) and scores['memory']['correct']==4,scores)
            check('Outcome-informed arm exceeds same-model baseline on reported-winner accuracy',len(valid)==4 and all(v['invalid']==0 for v in scores.values()) and scores['memory']['correct']>scores['baseline']['correct'],{'scores':scores,'scope':'Baseline abstention is epistemically appropriate, not a reasoning error. Higher accuracy here means access to local reports, not improved general intelligence.'})
    r['complete']=len(r['checks'])==5;r['summary']={k:sum(x['status']==k for x in r['checks']) for k in ('PASS','FAIL','ERROR')};save();return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');p.add_argument('--seed',type=int);a=p.parse_args();r=run(a.model,a.output,seed=a.seed);print('Report:',a.output,'\nSummary:',r['summary'],'\nGenesis 023:',r.get('prior_023',{}).get('summary'));raise SystemExit(0 if r['complete'] and r['summary']['PASS']==5 and r['prior_023']['summary']['PASS']==7 else 1)
