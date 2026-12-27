"""Isolated live tests; historical scores not overwritten; no personal database access."""
import argparse,hashlib,json,tempfile,contextlib,io
from pathlib import Path
from mind import Mind,LocalModel
from creator_archive import archive
from release_status import status053
from validate_genesis052 import run as run052
ROOT=Path(__file__).resolve().parent
ARCHIVE_QUESTION='Archive: In The Dharmic Quest, quote exactly both consecutive sentences beginning Your purpose is not to extinguish it, ending with into a blaze. Return only those two sentences.'
ARCHIVE_QUOTE='Your purpose is not to extinguish it. Your purpose is to fan it into a blaze.'

def scores(tasks):
    graded=lambda x,t:isinstance(x,str) and x.strip()==t['expected']
    rows=[]
    for t in tasks:
        valid=t.get('review_event')=='mirror_review' and t.get('response_source')=='model' and isinstance(t.get('reviewed'),str)
        raw=t.get('raw');final=t.get('reviewed') if valid else raw
        rows.append({'id':t['id'],'review_valid':valid,'raw_correct':graded(raw,t),'valid_review_correct':valid and graded(t['reviewed'],t),'delivered_answer_component':final,'delivered_correct':graded(final,t)})
    return {'total':len(rows),'valid_reviews':sum(x['review_valid'] for x in rows),'raw_correct':sum(x['raw_correct'] for x in rows),'valid_review_correct':sum(x['valid_review_correct'] for x in rows),'delivered_correct':sum(x['delivered_correct'] for x in rows),'corrected':sum(not x['raw_correct'] and x['delivered_correct'] for x in rows),'spoiled':sum(x['raw_correct'] and not x['delivered_correct'] for x in rows),'rows':rows}

def run(model,output,backend=LocalModel):
    report={'format':'heelkawn-native-validation-053','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'fixture-not-live','personal_database_opened':False,'creator_acceptance':'pending','checks':[],'formal_tasks':[]}
    def check(name,ok,detail=None):
        r={'name':name,'status':'PASS' if ok else 'FAIL'}
        if detail is not None:r['detail']=detail
        report['checks'].append(r);print(r['status']+': '+name,flush=True)
    try:
        a=archive();check('Historical evidence and exact 16-file archive',status053()['archive_integrity'] and len(a.entries)==16 and sum(e['words'] for e in a.entries)==46599 and all(a.texts[c['source_id']][c['start']:c['end']]==c['text'] for c in a.chunks))
        with tempfile.TemporaryDirectory(prefix='heelkawn-053-') as folder:
            folder=Path(folder);log=io.StringIO()
            with contextlib.redirect_stdout(log):prior=run052(model,folder/'regression052.json',backend)
            report['regression052']=prior;report['legacy_regression_console']=log.getvalue()
            # The prior validator counted missing reviews as wrong. Preserve its raw output but use effective fallback scoring here.
            for row in prior['checks'][:8]:
                report['checks'].append({**row,'scope':'052 regression under 053 code'});print(row['status']+': '+row['name'],flush=True)
            if not prior['complete']:raise ValueError('052 regression interrupted')
            s=scores(prior['tasks']);report['mirror_scores']=s;check('All five schema review calls valid',s['valid_reviews']==5,s);check('Delivered answer components do not regress',s['delivered_correct']>=s['raw_correct'],s);check('Delivered answer components meet 4/5 target',s['delivered_correct']>=4,s)
            m=Mind(folder/'archive.db',backend);m.choose_model(model);r=m.converse(ARCHIVE_QUESTION,deep=True);ev=m.rows("SELECT detail FROM events WHERE kind='creator_archive_use'");refs=json.loads(ev[-1]['detail'])['refs'] if ev else [];report['archive_recall']={'prompt':ARCHIVE_QUESTION,'response':r,'refs':refs};check('Exact archive source delivered',any(ARCHIVE_QUOTE in a.byref[x]['text'] for x in refs));check('Actual model exact personal archive quotation',r['response_source']=='model' and r['reply'].strip().strip('"“”')==ARCHIVE_QUOTE)
            data=(ROOT/'records/GENESIS_053_FORMAL_TASKS.json').read_bytes();report['formal_task_set_sha256']=hashlib.sha256(data).hexdigest()
            for i,t in enumerate(json.loads(data)):
                m=Mind(folder/f'formal{i}.db',backend);m.choose_model(model);r=m.converse('Verify: '+t['question'],deep=True);events=m.rows("SELECT detail FROM events WHERE kind='conditional_formal_check'");d=json.loads(events[-1]['detail']) if events else {};raw=d.get('draft');assisted=d.get('answer');report['formal_tasks'].append({**t,'detail':d,'reply':r['reply'],'raw_correct':isinstance(raw,str) and raw.strip()==t['expected'],'conditional_correct':d.get('status')=='computed' and assisted==t['expected']})
            check('All formal plans calculated with provenance',all(t['detail'].get('status')=='computed' for t in report['formal_tasks']));check('Conditional formal answers meet 4/4 new-task target',sum(t['conditional_correct'] for t in report['formal_tasks'])==4,{'raw_correct':sum(t['raw_correct'] for t in report['formal_tasks']),'conditional_correct':sum(t['conditional_correct'] for t in report['formal_tasks']),'total':len(report['formal_tasks'])})
    except Exception as exc:report['checks'].append({'name':'Exception','status':'ERROR','detail':str(exc)})
    report['scope']='052 questions are regressions, not new held-out questions. Formal plans are model interpretations; only calculation is independently checked. No general parity or learning claim.';report['summary']={k:sum(c['status']==k for c in report['checks']) for k in ('PASS','FAIL','ERROR')};report['complete']=len(report['checks'])==16 and not report['summary']['ERROR'];out=Path(output);tmp=out.with_suffix('.tmp');tmp.write_text(json.dumps(report,indent=2,ensure_ascii=False),encoding='utf-8');tmp.replace(out);return report
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();r=run(a.model,a.output);print(r['summary']);raise SystemExit(0 if r['complete'] and not r['summary']['FAIL'] else 1)
