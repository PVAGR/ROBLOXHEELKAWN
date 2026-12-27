"""Retain all 026 live checks, then run reproducible archive trial and model correspondence."""
import argparse,json,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from archive_trial import simulate
from validate_genesis026 import run as previous
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    destination=Path(destination)
    r={'format':'heelkawn-native-validation-027','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Raw model evidence comparison and executable synthetic field-selection trial; no real-world efficacy claim.','checks':[],'complete':False}
    def save():
        r['summary']={k:sum(c['status']==k for c in r['checks']) for k in ('PASS','FAIL','ERROR')};tmp=destination.with_suffix('.tmp');tmp.write_text(json.dumps(r,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(destination)
    def check(name,ok,evidence):
        r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(r['checks'][-1]['status']+': '+name,flush=True);save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-027-') as d:
        try:
            r['prior_026']=previous(model,Path(d)/'previous.json',backend);save()
            path=Path(d)/'trial.db';m=Mind(path,backend);m.choose_model(model)
            x=m.archive_trial.run();scores=x['scores'];fresh=simulate(x['seed'])
            check('Executable archive trial records all three policies and exact case results',len(x['cases'])==30 and all(x[k]==v for k,v in fresh.items()),x)
            check('Compare completeness and text volume; preserve adverse countercases',scores['full']['complete']==30 and scores['modular']['complete']==24 and scores['outcome_only']['complete']==12 and scores['outcome_only']['words']<scores['modular']['words']<scores['full']['words'] and scores['modular']['missing_fields']==6,{'scores':scores,'scope':x['scope']})
            m=Mind(path,backend);packet=m.archive_trial.evidence();check('Trial survives restart and reproduced evidence reaches correspondence',len(packet)==1 and packet[0]['scores']==scores and packet[0] in m.evolution.evidence() and m.export()['archive_trials'][0]['cases']==x['cases'],packet)
            try:
                proposal=m.evolution.generate('Assess archive_trial:'+str(x['id'])+' as a synthetic experiment. Cite this exact record; identify the incomplete modular cases and propose a better test. Do not claim measured latency or real-world learning.')
                check('Model authors a follow-up request citing the executed experiment',packet[0]['ref'] in proposal['proposal']['source_refs'],proposal)
            except Exception as e:
                r['checks'].append({'name':'Model authors a follow-up request citing the executed experiment','status':'ERROR','evidence':{'error':str(e),'diagnostics':m.rows("SELECT * FROM events WHERE kind='evolution_invalid'")}})
        except Exception as e:r['checks'].append({'name':'Genesis 027 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e)}})
    r['complete']=len(r['checks'])==4 and not any(c['status']=='ERROR' for c in r['checks']) and r.get('prior_026',{}).get('complete',False);save();return r

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary'],'\nGenesis 026:',r.get('prior_026',{}).get('summary'));raise SystemExit(0 if r['complete'] and r['summary']['PASS']==4 and r['prior_026']['summary']['PASS']==7 else 1)
