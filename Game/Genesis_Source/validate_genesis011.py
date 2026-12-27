"""Genesis 011 acceptance: keep all 30 checks, add observed variant replay and a live qualifier case."""
import argparse,json,tempfile,time,uuid
from pathlib import Path
from mind import Mind,LocalModel
from validate_genesis010 import run as regression
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel,fixture_seed=None):
    if fixture_seed is not None and backend is LocalModel: raise ValueError('Native runs cannot override seed')
    destination=Path(destination)
    report={'format':'heelkawn-native-validation-011','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Isolated synthetic minds; exact-source extraction normalization and qualifier retention; no personal database or neural training.','started':time.time(),'checks':[],'complete':False}
    def save():
        destination.parent.mkdir(parents=True,exist_ok=True); tmp=destination.with_suffix('.tmp'); tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8'); tmp.replace(destination)
    def check(name,fn):
        start=time.monotonic()
        try: ok,evidence=fn(); status='PASS' if ok else 'FAIL'
        except Exception as e: status='ERROR'; evidence={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'seconds':round(time.monotonic()-start,2),'evidence':evidence}); print(f'{status}: {name}',flush=True); save()
    save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-011-') as d:
        def replay():
            # Replay the exact extracted fields from the founder's 010 report.
            old=json.loads((ROOT/'records'/'GENESIS_010_NATIVE_VALIDATION_REPORT.json').read_text(encoding='utf-8'))
            pending=next(c['evidence']['pending'] for c in old['checks'] if c['status']=='FAIL')
            raw={k:pending[k] for k in ('subject','value','quote')}
            text='I have been reflecting on how we organize the fictional archive. '+raw['quote']+'. I wanted to share this detail with you in ordinary conversation.'
            p=Path(d)/'replay.db'; m=Mind(p,backend); sid=m.add_message('human',text); proposed=m.lessons.propose(sid,text,json.dumps(raw)); before=m.lessons.records(); candidates=m.lessons.candidates(); audit=m.rows("SELECT detail FROM events WHERE kind='lesson_normalized'")
            approved=None
            if proposed and not before and candidates and candidates[0]['value']=='violet before dawn': approved=Mind(p,backend).lessons.resolve(sid,'accept')
            m=Mind(p,backend); packet=m.lessons.packet(raw['subject']); ok=proposed and not before and approved=='accepted' and bool(packet) and packet[0]['value']=='violet before dawn' and len(audit)==1 and json.loads(audit[0]['detail'])['raw_value']==raw['value'] and m.lessons.candidates()[0]['status']=='accepted'
            return ok,{'scope':'Recorded output replay, not fresh model inference; surrounding text reconstructed from original validator.','raw':raw,'pending':candidates,'before':before,'approval':approved,'packet':packet,'audit':audit}
        check('Recorded Genesis 010 extraction variant normalizes with provenance and survives review/restart',replay)
        def qualifiers():
            label='Veyra'+uuid.uuid4().hex[:8]; subject=label+' bridge rule'; expected='not open unless the beacon is lit'; text=f'I have been reflecting on the geography of a fictional region. The {subject} is {expected}. This detail matters to the story.'
            p=Path(d)/'qualifiers.db'; m=Mind(p,backend); m.choose_model(model); reply=m.converse(text); candidates=m.lessons.candidates(); before=m.lessons.records(); approved=None
            if candidates and not before and candidates[0]['subject']==subject.casefold() and candidates[0]['value']==expected:
                approved=Mind(p,backend).lessons.resolve(candidates[0]['source'],'accept')
            m=Mind(p,backend); packet=m.lessons.packet(subject)
            return reply['response_source']=='model' and approved=='accepted' and bool(packet) and packet[0]['value']==expected,{'dialogue':reply,'pending':candidates,'before':before,'expected':expected,'approval':approved,'packet':packet,'scope':'One fresh live extraction case, with negation and condition; review simulated by validator.'}
        check('Live longer-prose extraction preserves negation and condition through review and restart',qualifiers)
        reg=regression(model,Path(d)/'regression.json',backend,fixture_seed=fixture_seed); report['checks'].extend(reg['checks']); report['regression_complete']=reg['complete']
    report['finished']=time.time(); report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')}; report['complete']=len(report['checks'])==32 and report['regression_complete']; report['requires_human_review']='Open-ended dialogue, implicit semantic learning, independent novelty and long-form reasoning remain unverified. No model weight updates.'; save(); return report

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--model',default='qwen3.5:9b'); p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json'); a=p.parse_args()
    print('Genesis 011 | isolated native validation. Your personal mind is not opened.',flush=True); r=run(a.model,a.output); print('Report:',a.output,flush=True); print('Summary:',r['summary'],flush=True); raise SystemExit(0 if r['complete'] and r['summary']['PASS']==32 else 1)
