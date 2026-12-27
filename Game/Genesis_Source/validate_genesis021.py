"""Run live 020 and the separate semantic transfer milestone, using isolated minds."""
import argparse,json,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from validate_genesis020 import run as run020
from experience import tokens
ROOT=Path(__file__).resolve().parent
TRANSFER='A new volunteer is overwhelmed by choices when planning a neighborhood mural. What would you suggest?'
UNRELATED='What color is a clear daytime sky?'

def run(model,destination,backend=LocalModel,include020=True):
    destination=Path(destination);report={'format':'heelkawn-native-validation-021','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','checks':[],'transcript':[],'complete':False}
    def save():
        tmp=destination.with_suffix('.tmp');tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(destination)
    def check(name,fn):
        try:ok,evidence=fn();status='PASS' if ok else 'FAIL'
        except Exception as e:status='ERROR';evidence={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'evidence':evidence});print(status+': '+name,flush=True);save();return status=='PASS'
    if include020:
        with tempfile.TemporaryDirectory(prefix='heelkawn-020-prereq-') as t:
            prior=run020(model,Path(t)/'report.json',backend);report['prior_020']=prior;save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-021-') as d:
        path=Path(d)/'mind.db';m=Mind(path,backend);ident=m.config('identity');r=None
        if check('Local model installed',lambda:(model in backend.models(),{'available':backend.models()})):
            m.choose_model(model)
            def synthesize():
                nonlocal r
                for text in ['In a fictional music lesson, a teacher gives beginners a few options instead of a detailed score. Why might that help, and when might it fail?','Could that reasoning transfer to an apprentice learning how to design a garden?']:
                    x=m.converse(text);report['transcript'].append({'human':text,'result':x})
                r=m.experience.generate();m.experience.review(r['id'],'useful','Tentative educational idea only; do not infer proven benefits.');return bool(r['candidate']['source_ids']) and all(x['result']['response_source']=='model' for x in report['transcript']),r
            if check('Sourced experience generated and reviewed',synthesize):
                def transfer():
                    nonlocal m
                    m=Mind(path,backend);# Fixed prompt never receives generated keywords.
                    x=m.converse(TRANSFER,deep=True);report['transcript'].append({'human':TRANSFER,'result':x});events=m.rows("SELECT * FROM events WHERE kind IN ('experience_use','experience_semantic_route','experience_semantic_error') ORDER BY id")
                    overlap=tokens(TRANSFER)&tokens(' '.join(r['candidate']['keywords']));routes=[json.loads(e['detail']) for e in events if e['kind']=='experience_semantic_route'];return len(overlap)<2 and any(a['message']==x['message_id'] and any(i['id']==r['id'] for i in a['selections']) for a in routes) and x['response_source']=='model' and m.config('identity')==ident,{'keyword_overlap':sorted(overlap),'events':events,'reply':x,'scope':'Fixed paraphrase, model-selected relevance; answer quality reviewed separately.'}
                check('Unprompted paraphrase retrieves reviewed experience after restart',transfer)
                def unrelated():
                    x=m.converse(UNRELATED,deep=True);report['transcript'].append({'human':UNRELATED,'result':x});events=m.rows("SELECT * FROM events WHERE kind IN ('experience_use','experience_semantic_route','experience_semantic_error') ORDER BY id");routes=[json.loads(e['detail']) for e in events if e['kind']=='experience_semantic_route' and json.loads(e['detail'])['message']==x['message_id']];return bool(routes and not routes[-1]['selections'] and x['response_source']=='model'),{'events':events,'reply':x}
                check('Unrelated question receives no experiential hypothesis',unrelated)
                def revoked():
                    nonlocal m
                    m.experience.review(r['id'],'needs_revision','Boundary unclear.');m=Mind(path,backend);x=m.converse(TRANSFER,deep=True);events=[json.loads(e['detail']) for e in m.rows("SELECT * FROM events WHERE kind='experience_use'")];return not any(e['message']==x['message_id'] for e in events) and m.experience.records()[0]['verdict']=='needs_revision' and x['response_source']=='model',{'reply':x,'events':events,'history':m.experience.records()}
                check('Withdrawn experience excluded after restart; history preserved',revoked)
        report['generation_diagnostics']=m.rows("SELECT * FROM events WHERE kind IN ('experience_invalid','experience_recovered','evolution_invalid','evolution_recovered','discovery_invalid','reflection_error','experience_semantic_error') ORDER BY id")
    report['complete']=len(report['checks'])==5;report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')};report['qualitative_review']='REVIEW_REQUIRED: relevance, actual insight transfer and human usefulness; no neural learning claim.';save();return report
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');p.add_argument('--skip020',action='store_true');a=p.parse_args();r=run(a.model,a.output,include020=not a.skip020);print('Report:',a.output,'\nSummary:',r['summary'],'\nGenesis 020:',r.get('prior_020',{}).get('summary','not run'));raise SystemExit(0 if r['complete'] and r['summary']['PASS']==5 and (a.skip020 or r['prior_020']['summary']['PASS']==9) else 1)
