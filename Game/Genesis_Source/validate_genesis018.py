"""Focused isolated live milestone. Does not open personal databases."""
import argparse,json,tempfile
from pathlib import Path
from mind import Mind,LocalModel
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    destination=Path(destination); report={'format':'heelkawn-native-validation-018','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Experiential hypotheses and cross-domain dialogue; qualitative judgment and review still required.','checks':[],'transcript':[],'complete':False}
    def save():
        tmp=destination.with_suffix('.tmp');tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(destination)
    def check(name,fn):
        try: ok,evidence=fn();status='PASS' if ok else 'FAIL'
        except Exception as e: status='ERROR';evidence={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'evidence':evidence});print(status+': '+name,flush=True);save();return status=='PASS'
    with tempfile.TemporaryDirectory(prefix='heelkawn-018-') as d:
        path=Path(d)/'mind.sqlite3';mind=Mind(path,backend);identity=mind.config('identity');record=None
        if check('Local model installed',lambda:(model in backend.models(),{'available':backend.models()})):
            mind.choose_model(model)
            def dialogue():
                for text in ['A fictional teaching: a musician learns improvisation better with a few constraints than with an exhaustive score. What are the limits of that idea?','How could this apply to an apprentice designing a garden rather than playing music? Offer a concrete test.']:
                    r=mind.converse(text,deep=True);report['transcript'].append({'human':text,'result':r})
                return all(x['result']['response_source']=='model' for x in report['transcript']),{'scope':'Live transport; substance reviewed separately.'}
            check('Natural discussion and transfer across two domains',dialogue)
            def synthesis():
                nonlocal record
                record=mind.experience.generate('Find a transferable insight from the dialogue, including its limits.');return record['verdict']=='pending' and not mind.experience.packet(' '.join(record['candidate']['keywords'])),record
            if check('Model synthesizes a sourced insight, boundary, transfer and test; pending is excluded',synthesis):
                def reviewed():
                    nonlocal mind
                    mind.experience.review(record['id'],'useful','Tentative only; apply to learning, not safety-critical operation.');mind=Mind(path,backend);p=mind.experience.packet(' '.join(record['candidate']['keywords']));return bool(p) and p[0]['id']==record['id'] and mind.config('identity')==identity,{'packet':p,'record':mind.experience.records()[0]}
                if check('Reviewed hypothesis and human qualification survive restart',reviewed):
                    def applied():
                        # Use model-generated retrieval terms; no answer provided or graded as correct.
                        text='Consider this new problem: a novice designing a school project. How might the following concepts help? '+', '.join(record['candidate']['keywords'])+'. Give a complete practical answer and a limitation.'
                        r=mind.converse(text,deep=True);report['transcript'].append({'human':text,'result':r});events=mind.rows("SELECT * FROM events WHERE kind='experience_use' ORDER BY id DESC LIMIT 1");return bool(events) and r['response_source']=='model' and record['id'] in json.loads(events[0]['detail'])['experiences'],{'reply':r,'routing':events,'scope':'Retrieval and live response; human evaluates actual transfer.'}
                    check('Live dialogue uses reviewed experiential context on a fresh problem',applied)
                    def rejected():
                        mind.experience.review(record['id'],'needs_revision','Do not generalize until the boundary is clearer.');reopened=Mind(path,backend);return not reopened.experience.packet(' '.join(record['candidate']['keywords'])) and len(reopened.export()['experience_reviews'])==2,{'record':reopened.experience.records()[0],'reviews':reopened.export()['experience_reviews']}
                    check('Revision request removes hypothesis from future retrieval without deleting history',rejected)
            def proposal():
                r=mind.evolution.generate('Review actual dialogue and experiential feedback. Propose a specific development improvement and falsifiable test.');return bool(r['proposal']['source_refs']),r
            check('HeelKawn authors its own next engineering request',proposal)
        else: report['blocked']='Restore Ollama/model before live validation.'
    report['complete']=len(report['checks'])==7;report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')};report['qualitative_review']='REVIEW_REQUIRED: inspect actual transfer, insight, boundaries, feedback interpretation and engineering request. No proof of general intelligence or weight training.';save();return report
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();print('Genesis 018 | isolated experiential learning and reciprocal development milestone.',flush=True);r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary'],flush=True);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==7 else 1)
