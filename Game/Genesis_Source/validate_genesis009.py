"""Isolated acceptance, including conversational revision and application."""
import argparse,json,tempfile,time,uuid
from contextlib import closing
from pathlib import Path
from mind import Mind,LocalModel
from validate_genesis008 import run as regression
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel,fixture_seed=None):
    if fixture_seed is not None and backend is LocalModel: raise ValueError('Native runs cannot override seed')
    destination=Path(destination)
    report={'format':'heelkawn-native-validation-009','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Isolated synthetic minds; explicit attributed teaching revisions and bounded application, not general learning or training. No personal database opened.','started':time.time(),'checks':[],'complete':False}
    def save():
        destination.parent.mkdir(parents=True,exist_ok=True); tmp=destination.with_suffix('.tmp'); tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8'); tmp.replace(destination)
    def check(name,fn):
        start=time.monotonic()
        try: ok,evidence=fn(); status='PASS' if ok else 'FAIL'
        except Exception as e: status='ERROR'; evidence={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'seconds':round(time.monotonic()-start,2),'evidence':evidence}); print(f'{status}: {name}',flush=True); save()
    save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-009-') as d:
        path=Path(d)/'revision.sqlite3'; m=Mind(path,backend); subject='Veyra'+uuid.uuid4().hex[:8]+' gate rule'; old='open when pressure is at least 8 units'; new='open when pressure is at least 17 units, otherwise closed'; old_id=None; new_id=None
        def revision():
            nonlocal old_id,new_id
            old_id=m.add_message('human',f'Remember: the {subject} is {old}.')
            # Retain a conflicting unmarked observation without silently making it an active lesson.
            m.add_message('human',f'The {subject} might be different.')
            new_id=m.add_message('human',f'Correction: the {subject} is {new}.')
            m.add_message('human',f'Remember: the {subject} is open at any pressure.')
            for i in range(270): m.add_message('human',f'Unrelated rehearsal record number {i}.')
            x=Mind(path,backend); rows=x.lessons.records(); packet=x.lessons.packet('Explain the '+subject); unrelated=x.lessons.packet('Explain music'); ident=x.config('identity')==m.config('identity');
            ok=ident and len(rows)==2 and rows[0]['source']==new_id and rows[0]['replaces']==old_id and rows[0]['active']==1 and rows[1]['active']==0 and len(packet)==1 and packet[0]['value']==new and not unrelated and x.config('model')==''
            return ok,{'identity_preserved':ident,'records':rows,'packet':packet,'unrelated':unrelated,'model_selected':x.config('model'),'intervening_records':270}
        check('Explicit teaching revision survives restart and long history without model; conflict does not silently replace it',revision)
        import sqlite3
        frozen=Path(d)/'frozen.db'
        with closing(sqlite3.connect(path)) as src,closing(sqlite3.connect(frozen)) as dst: src.backup(dst)
        def recall():
            x=Mind(path,backend); x.choose_model(model); q=f'According to the current {subject}, what is the minimum pressure for opening? Reply only with the integer.'; a=x.converse(q)
            uses=x.rows("SELECT detail FROM events WHERE kind='lesson_use' ORDER BY id DESC LIMIT 1"); source=json.loads(uses[0]['detail']) if uses else None
            return a['response_source']=='model' and a['reply'].strip()=='17' and source=={'message':a['message_id'],'sources':[new_id]}, {'question':q,'expected':'17','actual':a,'lesson_use':source}
        check('Live dialogue recalls the revised rule, not its superseded value',recall)
        def application():
            # Each fresh query sees the same frozen teaching history, never earlier test answers.
            results=[]
            for i,pressure in enumerate((12,17,23)):
                clone=Path(d)/f'apply{i}.db'
                with closing(sqlite3.connect(frozen)) as src,closing(sqlite3.connect(clone)) as dst: src.backup(dst)
                x=Mind(clone,backend)
                x.choose_model(model)
                q=f'A fictional {subject} applies at pressure {pressure} units. Would the gate be OPEN or CLOSED? Reply only OPEN or CLOSED.'
                a=x.converse(q); expected='OPEN' if pressure>=17 else 'CLOSED'
                results.append({'pressure':pressure,'expected':expected,'actual':a,'matched':a['response_source']=='model' and a['reply'].strip().upper()==expected})
            return all(r['matched'] for r in results),{'cases':results,'scope':'Three unseen applications of one synthetic taught rule; no neural training.'}
        check('Live model applies the revised rule to three fresh cases including boundary',application)
        reg=regression(model,Path(d)/'regression.json',backend,fixture_seed=fixture_seed); report['checks'].extend(reg['checks']); report['regression_complete']=reg['complete']
    report['finished']=time.time(); report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')}; report['complete']=len(report['checks'])==25 and report['regression_complete']; report['requires_human_review']='Open-ended dialogue, implicit learning, and independent novelty remain unverified. Explicit teaching uses named subjects and human revisions, not model training.'; save(); return report

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--model',default='qwen3.5:9b'); p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json'); a=p.parse_args()
    print('Genesis 009 | isolated native validation. Your personal mind is not opened.',flush=True); r=run(a.model,a.output); print('Report:',a.output,flush=True); print('Summary:',r['summary'],flush=True); raise SystemExit(0 if r['complete'] and r['summary']['PASS']==25 else 1)
