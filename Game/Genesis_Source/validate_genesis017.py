"""Fast milestone validation, separate from unchanged Genesis 016 full regression."""
import argparse,json,time,tempfile
from pathlib import Path
from mind import Mind,LocalModel
from app import idle_step
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    destination=Path(destination); report={'format':'heelkawn-native-validation-017','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Synthetic conversation and model-authored proposals; no personal mind access or automatic source changes. Qualitative value requires human review.','checks':[],'transcript':[],'complete':False}
    def save():
        tmp=destination.with_suffix('.tmp'); tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(destination)
    def check(name,fn):
        try: ok,data=fn(); status='PASS' if ok else 'FAIL'
        except Exception as e: status='ERROR'; data={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'evidence':data});print(status+': '+name,flush=True);save();return status=='PASS'
    with tempfile.TemporaryDirectory(prefix='heelkawn-017-') as d:
        path=Path(d)/'mind.sqlite3'; mind=Mind(path,backend); identity=mind.config('identity')
        if check('Local model installed',lambda:(model in backend.models(),{'available':backend.models()})):
            mind.choose_model(model)
            prompts=[('What do you think makes an idea worth sharing?',False),('My fictional principle of the Silent Orchard is that a teacher should give a learner enough to begin, then leave room for independent discovery. Do not treat this as established truth.',True),('How might that principle fail when a new apprentice is working with fragile equipment? Offer a third option between abandoning them and doing everything for them.',True),('Could the same principle change how an AI learns from a human? Identify one concrete test that might prove your suggestion wrong.',True),('Now unrelated: give me two practical ideas for making a fantasy city feel ancient.',False),('Returning to the Silent Orchard, what should we change in our own learning relationship?',True)]
            def dialogue():
                nonlocal mind
                for i,(text,deep) in enumerate(prompts):
                    if i==5: mind=Mind(path,backend)
                    r=mind.converse(text,deep=deep);report['transcript'].append({'human':text,'deep':deep,'result':r});save()
                ok=all(x['result']['response_source']=='model' and x['result']['reply'] for x in report['transcript']) and mind.config('identity')==identity
                return ok,{'turns':len(report['transcript']),'identity_preserved':mind.config('identity')==identity,'scope':'Transport and persistence only. Review actual answer quality, transfer, continuity, and novelty manually.'}
            check('Six conversational turns across philosophy, application, topic change and restart',dialogue)
            first=None
            def proposal():
                nonlocal first
                first=mind.evolution.generate('What should we improve in how this mind learns through conversation?');return bool(first['proposal']['source_refs']),first
            if check('Model authors a development request with valid local source references',proposal):
                def feedback():
                    nonlocal mind
                    note='Keep the next proposal distinct. Prioritize a falsifiable test on a different subject, not extra arithmetic tests.'
                    mind.evolution.review(first['id'],'needs_revision',note);mind=Mind(path,backend);r=mind.evolution.records()[0];bundle=mind.evolution.correspondence(r['id']);return r['feedback']==note and r['raw']==first['raw'] and note in bundle['text'] and mind.config('identity')==identity,{'record':r,'correspondence':bundle['text']}
                check('Proposal, feedback and engineer correspondence survive restart',feedback)
                def next_proposal():
                    # Trigger the actual scheduler without waiting or touching personal data.
                    mind.set_config('reflection','1');mind.set_config('evolution_idle','1')
                    r=idle_step(mind,time.time()+121)
                    if not r: return False,{'reason':'No idle proposal produced','events':mind.rows('SELECT * FROM events ORDER BY id DESC LIMIT 4')}
                    prior=next((x for x in r['evidence'] if x['ref']=='proposal:'+str(first['id'])),None)
                    return r['id']!=first['id'] and prior is not None and prior['verdict']=='needs_revision',{'record':r,'prior_feedback_delivered':prior,'scope':'Distinct stored text and actual feedback delivery; substantive improvement requires review.'}
                check('Idle scheduler authors a different request with previous feedback in context',next_proposal)
        else: report['blocked']='Restore local Ollama/model before live milestone validation.'
    report['complete']=len(report['checks'])==5;report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')}; report['qualitative_review']='REVIEW_REQUIRED: assess natural dialogue, transfer, third option, self-critique, relevance of cited records, proposal novelty and response to feedback. No AGI or weight update claim.';save();return report

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();print('Genesis 017 | isolated conversation and reciprocal development milestone.',flush=True);r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary'],flush=True);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==5 else 1)
