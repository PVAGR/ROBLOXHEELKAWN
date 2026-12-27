"""Isolated acceptance: preserve all 35 checks and add entity-integrity tests."""
import argparse,json,tempfile,time,uuid
from pathlib import Path
from mind import Mind,LocalModel
from validate_genesis012 import run as regression
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel,fixture_seed=None):
    if fixture_seed is not None and backend is LocalModel: raise ValueError('Native runs cannot override seed')
    destination=Path(destination)
    report={'format':'heelkawn-native-validation-013','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Isolated synthetic minds; subject integrity and scoped format continuity. No personal database or neural training.','started':time.time(),'checks':[],'complete':False}
    def save():
        destination.parent.mkdir(parents=True,exist_ok=True); tmp=destination.with_suffix('.tmp'); tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8'); tmp.replace(destination)
    def check(name,fn):
        start=time.monotonic()
        try: ok,evidence=fn(); status='PASS' if ok else 'FAIL'
        except Exception as e: status='ERROR'; evidence={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'seconds':round(time.monotonic()-start,2),'evidence':evidence}); print(f'{status}: {name}',flush=True); save()
    save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-013-') as d:
        def replay():
            original=json.loads((ROOT/'records'/'GENESIS_012_NATIVE_VALIDATION_REPORT.json').read_text(encoding='utf-8'))
            candidate=next(c['evidence']['pending'] for c in original['checks'] if c['status']=='FAIL' and 'extracts an exact-source' in c['name'])
            raw={k:candidate[k] for k in ('subject','value','quote')}; text='I have been reflecting on how we organize the fictional archive. '+raw['quote']+' I wanted to share this detail with you in ordinary conversation.'
            p=Path(d)/'replay.db'; m=Mind(p,backend); sid=m.add_message('human',text); proposed=m.lessons.propose(sid,text,json.dumps(raw)); before=m.lessons.records(); pending=m.lessons.candidates(); expected='veyrad2de1fcc lantern rule'; audit=m.rows("SELECT detail FROM events WHERE kind='lesson_normalized'"); approved=None
            if proposed and not before and pending and pending[0]['subject']==expected and pending[0]['value']==raw['value']: approved=m.lessons.resolve(sid,'accept')
            packet=Mind(p,backend).lessons.packet(expected)
            ok=approved=='accepted' and len(packet)==1 and packet[0]['subject']==expected and packet[0]['value']==raw['value'] and len(audit)==1 and json.loads(audit[0]['detail'])['raw_subject']==raw['subject']
            return ok,{'raw':raw,'pending':pending,'before':before,'approval':approved,'packet':packet,'audit':audit,'scope':'Recorded 012 failure replay; not live inference.'}
        check('Recorded Genesis 012 missing-subject variant restores complete source identity before review',replay)
        def two_entities():
            p=Path(d)/'distinct.db'; m=Mind(p,backend); m.choose_model(model); labels=['Veyra'+uuid.uuid4().hex[:8] for _ in range(2)]; outcomes=[]
            for label,kind,value in zip(labels,['lantern','bridge'],['violet before dawn','not open unless the beacon is lit']):
                subject=label+' '+kind+' rule'; text=f'I have been reflecting on the geography of a fictional archive. The {subject} is {value}. This detail matters to the story.'
                r=m.converse(text); rows=m.lessons.candidates(); pending=next((x for x in rows if x['source']==r['message_id']),None); before=m.lessons.records(); approved=None
                if pending and pending['status']=='pending' and pending['subject']==subject.casefold() and pending['value']==value and not any(x['source']==r['message_id'] for x in before): approved=m.lessons.resolve(pending['source'],'accept')
                outcomes.append({'subject':subject.casefold(),'value':value,'dialogue':r,'pending':pending,'approval':approved})
            m=Mind(p,backend); records=m.lessons.records(); ok=len(records)==2 and all(x['dialogue']['response_source']=='model' and x['approval']=='accepted' and any(r['subject']==x['subject'] and r['value']==x['value'] and r['active'] for r in records) for x in outcomes)
            return ok,{'outcomes':outcomes,'records':records,'scope':'Two fresh live extractions with distinct named subjects; simulated human approvals.'}
        check('Two live named teachings retain separate identities and qualifiers across restart',two_entities)
        reg=regression(model,Path(d)/'regression.json',backend,fixture_seed=fixture_seed); report['checks'].extend(reg['checks']); report['regression_complete']=reg['complete']; report['qualitative_dialogue']=reg.get('qualitative_dialogue',{'status':'ERROR'})
    report['finished']=time.time(); report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')}; report['complete']=len(report['checks'])==37 and report['regression_complete']; report['requires_human_review']='Open-ended reasoning and novelty remain unverified; format retries are not factual verification. No neural weight updates.'; save(); return report

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--model',default='qwen3.5:9b'); p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json'); a=p.parse_args()
    print('Genesis 013 | isolated native validation. Your personal mind is not opened.',flush=True); r=run(a.model,a.output); print('Report:',a.output,flush=True); print('Summary:',r['summary'],flush=True); print('Qualitative dialogue:',r['qualitative_dialogue']['status'],flush=True); raise SystemExit(0 if r['complete'] and r['summary']['PASS']==37 and r['qualitative_dialogue']['status']!='ERROR' else 1)
