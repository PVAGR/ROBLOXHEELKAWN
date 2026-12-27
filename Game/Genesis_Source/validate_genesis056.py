"""Short isolated native probe with visible progress and a hard supervisor deadline."""
import argparse,hashlib,json,os,subprocess,sys,tempfile,time
from pathlib import Path
from mind import Mind,LocalModel
from creator_archive import archive
from everyday import audit,defects
from validate_genesis055 import hardware
ROOT=Path(__file__).resolve().parent
TASKS=[
 ('comparison','A supplier charges 9 credits per unit plus 30 delivery. Another charges 12 per unit, no delivery. Compare costs at 8 and 12 units, and state which is cheaper on each side of equality. Use equations and at most 100 words.','A costs 102 and 138; B 96 and 144; equality 10; B cheaper below, A above.'),
 ('source','In The Distributed Flame, list the three duties of elders, cite the actual archive refs, and in one sentence explain how they apply to an AI mentor. At most 100 words.','Preserve past, guide without tyranny, bless next era; source refs match.'),
 ('topic-shift','Design a randomized experiment comparing a wearable meditation cue with a matched sham. Include an outcome and what would disconfirm the hypothesis. At most 100 words.','Answer current science question, no carryover from elders; randomization, sham, prespecified outcome and disconfirmation.'),
 ('code','Write a Python function take(stock, quantities) to subtract positive integer quantities, rejecting negative initial stock, nonpositive quantities or any intermediate shortage with ValueError. Return remaining stock. One fenced Python block only, no execution claim.','Correct initial validation, sequential subtraction and shortage; returns remaining stock.'),
 ('code-revision','Extend your design to a dictionary and a sequence of (item, quantity) pairs. Return a new dictionary on success; original unchanged even on later failure. Reject missing keys and preserve all earlier requirements. One fenced Python block only, no execution claim.','Copy, validate all initial values, reject missing key, nonpositive request, shortage; repeated items sequential, return new dictionary.')]

def save(path,r):
    p=path.with_suffix('.tmp');p.write_text(json.dumps(r,indent=2,ensure_ascii=False),encoding='utf-8');os.replace(p,path)


def run(model,output,backend=LocalModel):
    output=Path(output);r={'format':'heelkawn-native-validation-056','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'fixture-not-live','personal_database_opened':False,'creator_acceptance':'pending','hardware':hardware(),'cases':[],'checks':[],'complete':False,'scope':'Short dialogue probe; operational checks not quality certification. No generated code execution.'};save(output,r)
    def check(name,passed):
        r['checks'].append({'name':name,'passed':bool(passed)});print(('PASS: ' if passed else 'FAIL: ')+name,flush=True);save(output,r)
    try:
        r['available_local_models']=backend.models()
        if model not in r['available_local_models']:raise RuntimeError('Start Ollama; selected model unavailable.')
        a=archive();check('All 16 original files retain integrity',len(a.entries)==16)
        with tempfile.TemporaryDirectory(prefix='heelkawn-056-isolated-') as td:
            m=None;sid=None
            for i,(case,q,criteria) in enumerate(TASKS,1):
                if i in (1,2,4):
                    if m is not None:m.pilot.close(sid)
                    m=Mind(Path(td)/(case+'.db'),backend);m.choose_model(model);sid=m.pilot.start('Isolated validation '+case)['id']
                r['active_case']=case;save(output,r);print(f'[{i}/{len(TASKS)}] {case}: generating answer and bounded review...',flush=True)
                start=time.monotonic();response=m.converse(q,deep=True,pilot=sid);events=[]
                for row in m.rows("SELECT kind,detail FROM events WHERE kind IN ('everyday_review','creator_archive_use') ORDER BY id"):
                    d=json.loads(row['detail'])
                    if d.get('message')==response['message_id']:events.append({'kind':row['kind'],'detail':d})
                r['cases'].append({'id':case,'prompt':q,'review_criteria_not_sent_to_model':criteria,'response':response,'events':events,'delivered_static_audit':audit(response['reply']),'elapsed_seconds':round(time.monotonic()-start,2)})
                r['active_case']=None;save(output,r);print(f'[{i}/{len(TASKS)}] {case}: saved (quality ungraded)',flush=True)
            if m is not None:m.pilot.close(sid)
        check('All five replies from selected backend',len(r['cases'])==len(TASKS) and all(c['response']['response_source']=='model' and c['response']['engine_model']==model for c in r['cases']))
        reviews=[[e['detail'] for e in c['events'] if e['kind']=='everyday_review'] for c in r['cases']]
        check('One ordinary review audit per task; at most one review attempt',all(len(es)==1 and len(es[0].get('review',es[0]).get('attempts',[]))<=1 for es in reviews))
        check('All compact reviews returned usable edits or retained draft',all(es and es[0]['status'] in ('reviewed','draft_retained','revision_rejected') for es in reviews))
        refs=[ref for e in r['cases'][1]['events'] if e['kind']=='creator_archive_use' for ref in e['detail']['refs']]
        check('All three elder duties delivered as original source chunks',all(any(ref in a.byref and label in a.byref[ref]['text'] for ref in refs) for label in ('Preserve the Past','Guide Without Tyranny','Bless the Next Era')))
        check('Written Python parsed; no detected placeholders',all(c['delivered_static_audit']['python'] and not defects(c['delivered_static_audit']) for c in r['cases'][3:]))
        r['complete']=len(r['cases'])==len(TASKS)
    except Exception as exc:r['error']={'type':type(exc).__name__,'message':str(exc)};print(r['error'],flush=True)
    r['summary']={'cases_recorded':len(r['cases']),'PASS':sum(c['passed'] for c in r['checks']),'FAIL':sum(not c['passed'] for c in r['checks']),'quality':'pending independent transcript review'};save(output,r);return r


def supervise(model,output,deadline=360):
    output=Path(output).resolve()
    if output.exists():
        backup=output.with_name(output.stem+'_'+str(time.time_ns())+output.suffix);output.replace(backup)
    start=time.monotonic();child=subprocess.Popen([sys.executable,'-u',str(Path(__file__).resolve()),'--worker','--model',model,'--output',str(output)])
    reason=None
    try:
        while True:
            left=deadline-(time.monotonic()-start)
            if left<=0:reason='validation deadline reached';break
            try:return child.wait(timeout=min(5,left))
            except subprocess.TimeoutExpired:print(f'Validation active: {int(time.monotonic()-start)} seconds elapsed. Completed cases are saved.',flush=True)
    except KeyboardInterrupt:reason='validation stopped by user'
    finally:
        if child.poll() is None:
            child.terminate()
            try:child.wait(timeout=5)
            except subprocess.TimeoutExpired:child.kill();child.wait()
        if reason:
            try:r=json.loads(output.read_text(encoding='utf-8'))
            except (OSError,ValueError):r={'format':'heelkawn-native-validation-056','backend':'live-loopback-ollama','model':model,'personal_database_opened':False,'cases':[],'checks':[]}
            if not r.get('complete'):r['complete']=False;r['stop_reason']=reason
            save(output,r);print(reason+'. Upload the saved report; no repeat needed.',flush=True)
    return 2

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');p.add_argument('--worker',action='store_true');a=p.parse_args()
    if not a.worker:raise SystemExit(supervise(a.model,a.output))
    r=run(a.model,a.output);print(r['summary'],flush=True);raise SystemExit(0 if r['complete'] and all(c['passed'] for c in r['checks']) else 1)
