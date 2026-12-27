"""Repair prospective planning, then assess actual model rule application on fresh cases."""
import argparse,json,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from semantic_trial import score,ARMS
from validate_genesis028 import run as previous
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    destination=Path(destination);r={'format':'heelkawn-native-validation-029','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Paired fictional rule application; raw answers retained; no general comprehension claim.','checks':[],'complete':False}
    def save():
        r['summary']={k:sum(c['status']==k for c in r['checks']) for k in ('PASS','FAIL','ERROR')};tmp=destination.with_suffix('.tmp');tmp.write_text(json.dumps(r,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(destination)
    def check(name,ok,evidence):
        r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(r['checks'][-1]['status']+': '+name,flush=True);save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-029-') as d:
        try:
            r['prior_028']=previous(model,Path(d)/'previous.json',backend);save()
            plans=[c['evidence'] for c in r['prior_028']['checks'] if c['name'].startswith('Model selects') and c['status']=='PASS']
            if not plans:raise ValueError('No admissible prior prospective plan; semantic experiment not executed')
            policy=plans[0]['plan']['policy'];p=Path(d)/'semantic.db';m=Mind(p,backend);m.choose_model(model);x=m.semantic_trial.run(policy)
            r['trial']=x;save()
            check('Same questions, matched source text and twelve raw responses',len(x['cases'])==4 and all(set(c['responses'])==set(ARMS) and all(c['responses'][a]['input'][1]['content']==c['arms'][a]['text'] and c['responses'][a]['input'][2]['content']==c['question'] for a in ARMS) for c in x['cases']),{'policy':policy,'scores':x['scores']})
            check('Model applies full rules and acknowledges missing evidence',x['scores']['full']['task_correct']==4 and all(x['scores'][a]['grounded_correct']==4 and x['scores'][a]['invalid']==0 for a in ARMS),x['scores'])
            m=Mind(p,backend);packet=m.semantic_trial.evidence();check('Raw scores reproduce after restart and enter engineering evidence',score(x['cases'])==x['scores'] and m.semantic_trial.records()[0]==x and m.export()['semantic_trials'][0]==x and len(packet)==1 and packet[0] in m.evolution.evidence(),packet)
        except Exception as e:r['checks'].append({'name':'Genesis 029 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e)}})
    r['complete']=len(r['checks'])==3 and not any(c['status']=='ERROR' for c in r['checks']) and r.get('prior_028',{}).get('complete',False);save();return r

def total(r):
    counts=dict(r['summary'])
    for key,value in r.items():
        if key.startswith('prior_') and isinstance(value,dict):
            for k,v in total(value).items():counts[k]+=v
    return counts

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);counts=total(r);print('Report:',a.output,'\nGenesis 029:',r['summary'],'\nCombined:',counts);raise SystemExit(0 if r['complete'] and counts=={'PASS':18,'FAIL':0,'ERROR':0} else 1)
