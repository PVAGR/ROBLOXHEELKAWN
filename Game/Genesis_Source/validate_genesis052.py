"""Isolated native evaluation; never opens or modifies a personal database."""
import argparse,hashlib,json,tempfile,time
from pathlib import Path
from fractions import Fraction
from mind import Mind,LocalModel
from inheritance import corpus
from release_status import status052
from exact_math import calculate
from symbolic import solve
from migrate import migrate
ROOT=Path(__file__).resolve().parent
RECALL='Inheritance: In chapter 9 of This or That, what exact sentence defines the Third Door as alignment? Return only that sentence.'
QUOTE='The Third Door is alignment beyond false choice.'
WRITING='Without me repeating the text, what is the codeword in my writing named Glass Observatory? Return only the codeword.'

def run(model,output,backend=LocalModel):
    report={'format':'heelkawn-native-validation-052','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'fixture-not-live','personal_database_opened':False,'creator_acceptance':'pending','checks':[],'tasks':[],'scope':'Small prospective paired raw/review comparison; not general model parity or proof of learning. The same model reviews its own draft.'}
    def check(name,ok,detail=None):
        row={'name':name,'status':'PASS' if ok else 'FAIL'}
        if detail is not None:row['detail']=detail
        report['checks'].append(row);print(row['status']+': '+name,flush=True)
    try:
        c=corpus();check('Historical archive and complete manuscript index',status052()['archive_integrity'] and len(c.paragraphs)==10549 and sum(len(p['text'].split()) for p in c.paragraphs)==416839 and len(c.register)==100)
        check('Local arithmetic and discriminating observation',calculate('(1375+85)*(1-0.125)')['exact']=='2555/2' and solve({'symbols':{'X':'first','Y':'second'},'observations':[{'input':'00','output':0},{'input':'11','output':1}],'candidates':['X','Y']})['probe_plan']['ranked_discriminating_inputs'][0]['input']=='01')
        installed=model in backend.models();check('Selected local model available',installed)
        if not installed:raise ValueError('Local model not available; start Ollama and select the installed qwen3.5:9b model.')
        with tempfile.TemporaryDirectory(prefix='heelkawn-052-') as folder:
            p=Path(folder)/'isolated.db';m=Mind(p,backend);m.choose_model(model);sid=m.pilot.start('Creator inheritance and general reasoning')['id']
            start=time.monotonic();r=m.converse(RECALL,deep=True,pilot=sid);report['manuscript_recall']={'prompt':RECALL,'response':r,'elapsed_seconds':round(time.monotonic()-start,2)}
            ev=m.rows("SELECT detail FROM events WHERE kind='inheritance_use'");refs=json.loads(ev[-1]['detail'])['refs'] if ev else [];report['manuscript_retrieval_refs']=refs
            check('Correct exact source passage delivered',any(x in c.byid and c.byid[x]['text']==QUOTE for x in refs))
            check('Actual model exact manuscript quotation',r['response_source']=='model' and r['reply'].strip().strip('"“”')==QUOTE)
            # A novel private writing and its revision test: opaque, nontraining identifier.
            a=m.creator_writings.save('Glass Observatory','The codeword is VERDANT-19.');b=m.creator_writings.save('Glass Observatory','The codeword is OBSIDIAN-73.',a['id']);m.pilot.close(sid);before=m.export();target=Path(folder)/'copy.db';migrate(p,target);m=Mind(target,backend)
            check('Copy migration preserves identity, original history and both writing revisions',m.export()==before and m.creator_writings.current()==[b] and len(m.creator_writings.records())==2)
            sid=m.pilot.start('Independent current writing recall')['id'];r=m.converse(WRITING,deep=True,pilot=sid);report['writing_recall']={'prompt':WRITING,'response':r}
            ev=m.rows("SELECT detail FROM events WHERE kind='creator_writing_use'");refs=json.loads(ev[-1]['detail'])['refs'] if ev else [];check('Current writing revision delivered without obsolete source',refs==['creator-writing:'+str(b['id'])]);check('Actual model exact current writing recall',r['response_source']=='model' and r['reply'].strip().strip('"“”')=='OBSIDIAN-73')
            m.pilot.close(sid)
            raw_tasks=(ROOT/'records/GENESIS_052_HELD_OUT_TASKS.json').read_bytes();report['task_set_sha256']=hashlib.sha256(raw_tasks).hexdigest();tasks=json.loads(raw_tasks)
            # Fresh isolated mind for every task, no prior answer leakage. No extra answer is supplied to reviewer.
            for i,t in enumerate(tasks):
                test=Mind(Path(folder)/f'task{i}.db',backend);test.choose_model(model);start=time.monotonic();r=test.converse('Mirror: '+t['question'],deep=True);event=test.rows("SELECT kind,detail FROM events WHERE kind IN ('mirror_review','mirror_review_failed') ORDER BY id DESC LIMIT 1");detail=json.loads(event[0]['detail']) if event else {};raw=detail.get('draft');review=detail.get('answer');graded=lambda x:isinstance(x,str) and x.strip()==t['expected'];report['tasks'].append({**t,'raw':raw,'reviewed':review,'raw_correct':graded(raw),'reviewed_correct':graded(review),'review_event':event[0]['kind'] if event else None,'detail':detail,'response_source':r['response_source'],'elapsed_seconds':round(time.monotonic()-start,2)})
            results=report['tasks'];valid=sum(x['review_event']=='mirror_review' and x['response_source']=='model' for x in results);raw_score=sum(x['raw_correct'] for x in results);review_score=sum(x['reviewed_correct'] for x in results);report['paired_score']={'raw_correct':raw_score,'reviewed_correct':review_score,'total':len(results),'valid_reviews':valid,'net_change':review_score-raw_score,'corrected':sum(not x['raw_correct'] and x['reviewed_correct'] for x in results),'spoiled':sum(x['raw_correct'] and not x['reviewed_correct'] for x in results)}
            check('All held-out review calls completed with separately retained draft and critique',valid==len(tasks),report['paired_score']);check('Same-model review does not regress exact held-out score',valid==len(tasks) and review_score>=raw_score,report['paired_score']);check('Reviewed held-out answers meet 4/5 bounded target',valid==len(tasks) and review_score>=4,report['paired_score'])
    except Exception as exc:report['checks'].append({'name':'Exception','status':'ERROR','detail':str(exc)})
    report['summary']={k:sum(c['status']==k for c in report['checks']) for k in ('PASS','FAIL','ERROR')};report['complete']=len(report['checks'])==11 and report['summary']['ERROR']==0
    out=Path(output);tmp=out.with_suffix('.tmp');tmp.write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding='utf-8');tmp.replace(out);return report
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print(r['summary']);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==11 else 1)
