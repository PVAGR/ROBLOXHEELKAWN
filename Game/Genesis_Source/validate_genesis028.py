"""Prospective experiment with model-authored plan and review; retain previous checks."""
import argparse,json,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from prospective import evaluate,assessment
from validate_genesis027 import run as previous
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    destination=Path(destination);r={'format':'heelkawn-native-validation-028','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Prospective model-selected synthetic experiment; raw review, no claim of general improvement.','checks':[],'complete':False}
    def save():
        r['summary']={k:sum(c['status']==k for c in r['checks']) for k in ('PASS','FAIL','ERROR')};tmp=destination.with_suffix('.tmp');tmp.write_text(json.dumps(r,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(destination)
    def check(name,ok,evidence):
        r['checks'].append({'name':name,'status':'PASS' if ok else 'FAIL','evidence':evidence});print(r['checks'][-1]['status']+': '+name,flush=True);save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-028-') as d:
        try:
            r['prior_027']=previous(model,Path(d)/'previous.json',backend);save()
            p=Path(d)/'prospective.db';m=Mind(p,backend);m.choose_model(model);m.archive_trial.run();plan=m.prospective.plan();ident=plan['id']
            check('Model selects an admissible experiment and commits predictions before results',plan['result'] is None and plan['review'] is None and plan['plan']['source_ref']==plan['source']['ref'],plan)
            m=Mind(p,backend);x=m.prospective.execute(ident);result=x['result'];fresh=evaluate(result['seed'],plan['plan']['policy']);fresh['prediction_evaluation']=assessment(plan['plan'],fresh)
            check('Fresh experiment reproduces all 50 cases and independent prediction evaluation',result==fresh and x['plan']==plan['plan'] and x['executed']>=plan['created'] and m.prospective.execute(ident)==x,{'scores':result['scores'],'evaluation':result['prediction_evaluation'],'record':x})
            m=Mind(p,backend);y=m.prospective.revise(ident)
            check('Separate raw model review agrees with independently evaluated predictions',y['review']['assessment']==result['prediction_evaluation']['assessment'] and y['reviewed']>=x['executed'],{'review':y['review'],'raw':y['review_raw'],'expected':result['prediction_evaluation']})
            m=Mind(p,backend);packet=m.prospective.evidence();check('Prospective plan, results and review persist and enter engineering evidence',m.prospective.get(ident)==y and m.export()['prospective_trials'][0]==y and len(packet)==1 and packet[0] in m.evolution.evidence(),packet)
        except Exception as e:
            r['checks'].append({'name':'Genesis 028 exception','status':'ERROR','evidence':{'type':type(e).__name__,'error':str(e),'diagnostics':m.rows("SELECT * FROM events WHERE kind='prospective_invalid'") if 'm' in locals() else []}})
    r['complete']=len(r['checks'])==4 and not any(c['status']=='ERROR' for c in r['checks']) and r.get('prior_027',{}).get('complete',False);save();return r

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);prev=r.get('prior_027',{});old=prev.get('prior_026',{});print('Report:',a.output,'\nGenesis 028:',r['summary'],'\nGenesis 027:',prev.get('summary'),'\nGenesis 026:',old.get('summary'));raise SystemExit(0 if r['complete'] and r['summary']['PASS']==4 and prev['summary']['PASS']==4 and old['summary']['PASS']==7 else 1)
