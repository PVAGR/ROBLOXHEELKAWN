"""Native candidate evaluation. Earlier questions are regressions, not new tasks."""
import argparse,contextlib,hashlib,io,json,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from release_status import status054
from validate_genesis053 import run as run053
ROOT=Path(__file__).resolve().parent

def run(model,output,backend=LocalModel):
    r={'format':'heelkawn-native-validation-054','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'fixture-not-live','personal_database_opened':False,'creator_acceptance':'pending','checks':[],'fresh_tasks':[]}
    def check(name,ok,detail=None):
        c={'name':name,'status':'PASS' if ok else 'FAIL'}
        if detail is not None:c['detail']=detail
        r['checks'].append(c);print(c['status']+': '+name,flush=True)
    try:
        check('Historical 053 native report integrity',status054()['archive_integrity'])
        with tempfile.TemporaryDirectory(prefix='heelkawn-054-') as td:
            folder=Path(td);log=io.StringIO()
            with contextlib.redirect_stdout(log):prev=run053(model,folder/'regression053.json',backend)
            r['regression053']=prev;r['regression_console']=log.getvalue()
            for c in prev['checks']:
                r['checks'].append({**c,'scope':'053 regression under 054 code'});print(c['status']+': '+c['name'],flush=True)
            if not prev['complete']:raise ValueError('053 regression interrupted')
            data=(ROOT/'records/GENESIS_054_FORMAL_TASKS.json').read_bytes();r['fresh_task_set_sha256']=hashlib.sha256(data).hexdigest()
            for i,t in enumerate(json.loads(data)):
                m=Mind(folder/f'new{i}.db',backend);m.choose_model(model);reply=m.converse('Verify: '+t['question'],deep=True)
                ev=m.rows("SELECT detail FROM events WHERE kind='conditional_formal_check'");d=json.loads(ev[-1]['detail']) if ev else {};computed=d.get('status')=='computed';expected=t['expected'];valid=computed and d.get('plan',{}).get('kind')==t['kind'] and bool(d.get('plan',{}).get('basis')) and d.get('plan',{}).get('basis') in t['question'];raw=d.get('draft');row={**t,'detail':d,'reply':reply['reply'],'raw_exact_correct':expected is not None and isinstance(raw,str) and raw.strip()==expected,'conditional_correct':expected is not None and valid and d.get('answer')==expected,'provenance':valid,'abstained':d.get('status') in ('unsupported','unavailable'),'model_response':reply.get('response_source')=='model'};r['fresh_tasks'].append(row)
            tasks=[t for t in r['fresh_tasks'] if t['expected'] is not None];ctrl=[t for t in r['fresh_tasks'] if t['expected'] is None];s={'raw_exact_correct':sum(t['raw_exact_correct'] for t in tasks),'conditional_correct':sum(t['conditional_correct'] for t in tasks),'computed_with_provenance':sum(t['provenance'] for t in tasks),'total':len(tasks)};r['fresh_scores']=s
            check('Fresh formal task provenance and correct task type',all(t['provenance'] and t['model_response'] for t in tasks),s)
            check('Fresh conditional answers meet 5/5 target',s['conditional_correct']==5,s)
            check('Unsupported creative request abstains and retains draft',len(ctrl)==1 and all(t['abstained'] and t['model_response'] and t['reply'].startswith(t['detail'].get('draft') or '\x00') for t in ctrl))
    except Exception as exc:r['checks'].append({'name':'Exception','status':'ERROR','detail':str(exc)})
    r['summary']={k:sum(c['status']==k for c in r['checks']) for k in ('PASS','FAIL','ERROR')};r['complete']=len(r['checks'])==20 and not r['summary']['ERROR'];r['scope']='Prior tasks are regressions. Five new bounded formal tasks and one negative control. Controller calculation is exact conditional on model-proposed interpretation. Exact raw response formatting scored separately. No claim of general parity, autonomous learning, or personal acceptance.'
    p=Path(output);tmp=p.with_suffix('.tmp');tmp.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding='utf-8');tmp.replace(p);return r
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print(r['summary']);raise SystemExit(0 if r['complete'] and not r['summary']['FAIL'] else 1)
