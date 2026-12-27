"""Isolated acceptance: natural teaching, long-history recall and reviewed extraction."""
import argparse,json,tempfile,time,uuid,sqlite3
from contextlib import closing
from pathlib import Path
from mind import Mind,LocalModel
from validate_genesis009 import run as regression
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel,fixture_seed=None):
    if fixture_seed is not None and backend is LocalModel: raise ValueError('Native runs cannot override seed')
    destination=Path(destination)
    report={'format':'heelkawn-native-validation-010','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Isolated synthetic minds; natural single-statement capture, attributed revisions, pending extraction and lexical recall. No personal database opened or model training.','started':time.time(),'checks':[],'complete':False}
    def save():
        destination.parent.mkdir(parents=True,exist_ok=True); tmp=destination.with_suffix('.tmp'); tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8'); tmp.replace(destination)
    def check(name,fn):
        start=time.monotonic()
        try: ok,evidence=fn(); status='PASS' if ok else 'FAIL'
        except Exception as e: status='ERROR'; evidence={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'seconds':round(time.monotonic()-start,2),'evidence':evidence}); print(f'{status}: {name}',flush=True); save()
    save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-010-') as d:
        path=Path(d)/'natural.db'; m=Mind(path,backend); subject='Veyra'+uuid.uuid4().hex[:8]+' gate rule'; old_id=None; new_id=None
        def natural_revision():
            nonlocal old_id,new_id
            old_id=m.add_message('human',f'I believe the {subject} is open when pressure is at least 8 units, otherwise closed.')
            m.add_message('human',f'Could the {subject} be open at any pressure?')
            new_id=m.add_message('human',f'Actually, the {subject} is open when pressure is at least 17 units, otherwise closed.')
            conflict=m.add_message('human',f'The {subject} is open at any pressure.')
            for i in range(300): m.add_message('human',f'Unrelated rehearsal record number {i}.')
            x=Mind(path,backend); rows=x.lessons.records(); candidates=x.lessons.candidates(); packet=x.lessons.packet(subject)
            ok=len(rows)==2 and rows[0]['source']==new_id and rows[0]['replaces']==old_id and rows[0]['mode']=='natural_correction' and rows[1]['active']==0 and len(candidates)==1 and candidates[0]['source']==conflict and candidates[0]['status']=='pending' and len(packet)==1 and packet[0]['source']==new_id and x.config('identity')==m.config('identity')
            return ok,{'records':rows,'candidates':candidates,'packet':packet,'intervening_records':300,'identity_preserved':x.config('identity')==m.config('identity')}
        check('Natural statements and corrections survive restart; question and conflict do not silently revise',natural_revision)
        def application():
            results=[]
            for i,pressure in enumerate((16,17,24)):
                clone=Path(d)/f'apply{i}.db'
                with closing(sqlite3.connect(path)) as src,closing(sqlite3.connect(clone)) as dst: src.backup(dst)
                x=Mind(clone,backend); x.choose_model(model); q=f'A fictional {subject} applies at pressure {pressure} units. Would the gate be OPEN or CLOSED? Reply only OPEN or CLOSED.'; a=x.converse(q); expected='OPEN' if pressure>=17 else 'CLOSED'; results.append({'pressure':pressure,'expected':expected,'actual':a,'matched':a['response_source']=='model' and a['reply'].strip().upper()==expected})
            return all(r['matched'] for r in results),{'cases':results,'scope':'One synthetic natural correction; no neural training.'}
        check('Live model applies naturally revised teaching to independent fresh cases',application)
        def long_history():
            p=Path(d)/'long.db'; x=Mind(p,backend); label='Veyra'+uuid.uuid4().hex[:6]; code='lum'+uuid.uuid4().hex[:8]; text=f'In this fictional story, the {label} archive access phrase is {code}. The archive stands near the river.'; sid=x.add_message('human',text)
            for i in range(320): x.add_message('human',f'Unrelated rehearsal entry number {i}.')
            x=Mind(p,backend); x.choose_model(model); q=f'What is the access phrase of the {label} archive? Reply only with the exact phrase.'; mem=x.memories(q); a=x.converse(q)
            return sid in [r['id'] for r in mem] and a['response_source']=='model' and a['reply'].strip()==code,{'source':sid,'expected':code,'reply':a,'retrieved_ids':[r['id'] for r in mem],'intervening_records':320}
        check('Live dialogue recalls unstructured older experience beyond former 250-record window',long_history)
        def extraction():
            p=Path(d)/'candidate.db'; x=Mind(p,backend); x.choose_model(model); label='Veyra'+uuid.uuid4().hex[:8]; subject2=label+' lantern rule'; text=f'I have been reflecting on how we organize the fictional archive. The {subject2} is violet before dawn. I wanted to share this detail with you in ordinary conversation.'; a=x.converse(text); rows=x.lessons.candidates(); pending=rows[0] if rows else None
            before=x.lessons.records(); approved=None
            if pending and pending['subject']==subject2.casefold() and pending['value']=='violet before dawn' and pending['quote'] in text and not before:
                y=Mind(p,backend); approved=y.lessons.resolve(pending['source'],'accept'); x=Mind(p,backend)
            packet=x.lessons.packet(subject2)
            return bool(a['response_source']=='model' and pending and pending['status']=='pending' and approved=='accepted' and packet and packet[0]['value']=='violet before dawn' and x.lessons.candidates()[0]['status']=='accepted'),{'dialogue':a,'pending':pending,'before':before,'approval':approved,'packet':packet,'scope':'Live model extraction plus independent human-review gate; acceptance action simulated by validator.'}
        check('Live model extracts an exact-source teaching from longer prose; no promotion until review',extraction)
        def review_conflict():
            x=Mind(path,backend); pending=x.lessons.candidates()[0]; blocked=False
            try: x.lessons.resolve(pending['source'],'accept')
            except ValueError: blocked=True
            x.lessons.resolve(pending['source'],'reject'); y=Mind(path,backend)
            return blocked and y.lessons.candidates()[0]['status']=='rejected' and y.lessons.packet(subject)[0]['source']==new_id,{'conflicting_accept_blocked':blocked,'candidates':y.lessons.candidates(),'current':y.lessons.packet(subject)}
        check('Conflicting candidate cannot overwrite current teaching by ordinary acceptance; rejection persists',review_conflict)
        reg=regression(model,Path(d)/'regression.json',backend,fixture_seed=fixture_seed); report['checks'].extend(reg['checks']); report['regression_complete']=reg['complete']
    report['finished']=time.time(); report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')}; report['complete']=len(report['checks'])==30 and report['regression_complete']; report['requires_human_review']='Open-ended reasoning, implicit semantic learning and independent novelty remain unverified. Natural capture is limited; model proposals require review. No model weight updates.'; save(); return report

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--model',default='qwen3.5:9b'); p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json'); a=p.parse_args()
    print('Genesis 010 | isolated native validation. Your personal mind is not opened.',flush=True); r=run(a.model,a.output); print('Report:',a.output,flush=True); print('Summary:',r['summary'],flush=True); raise SystemExit(0 if r['complete'] and r['summary']['PASS']==30 else 1)
