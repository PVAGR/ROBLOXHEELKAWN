"""Isolated independent discovery milestone; never touches personal data."""
import argparse,json,tempfile,time
from pathlib import Path
from mind import Mind,LocalModel
from app import idle_step
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel):
    destination=Path(destination);report={'format':'heelkawn-native-validation-020','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Integrated founder dialogue, inquiry, critique, feedback and correspondence; no verified novelty or outcomes.','checks':[],'transcript':[],'complete':False}
    def save():
        tmp=destination.with_suffix('.tmp');tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8');tmp.replace(destination)
    def check(name,fn):
        try:ok,evidence=fn();status='PASS' if ok else 'FAIL'
        except Exception as e:status='ERROR';evidence={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'evidence':evidence});print(status+': '+name,flush=True);save();return status=='PASS'
    with tempfile.TemporaryDirectory(prefix='heelkawn-020-') as d:
        path=Path(d)/'mind.sqlite3';mind=Mind(path,backend);identity=mind.config('identity');record=None
        if check('Local model installed',lambda:(model in backend.models(),{'available':backend.models()})):
            mind.choose_model(model)
            def dialogue():
                for text in ['In my fictional town, artisans preserve old tools because each repair tells a story. Some young makers instead want easier access to modern tools. What competing interests matter here?','Another idea: an archive should preserve the reasons a decision was made, not only the final decision. What is the cost of that?']:
                    r=mind.converse(text,deep=True);report['transcript'].append({'human':text,'result':r})
                return all(x['result']['response_source']=='model' for x in report['transcript']),{'scope':'Conversation transport; qualitative evaluation separate.'}
            check('Natural dialogue supplies distinct experiences without prescribing an inquiry',dialogue)
            def independent():
                nonlocal record
                mind.set_config('reflection','1');mind.set_config('discovery_idle','1');record=idle_step(mind,time.time()+121)
                return bool(record and record['review'] is None and len(record['draft']['source_refs'])>=2),record if record else {'diagnostics':mind.rows("SELECT * FROM events WHERE kind IN ('discovery_invalid','reflection_error','discovery_idle_attempt') ORDER BY id")}
            if check('Idle scheduler selects and drafts a sourced question and alternative',independent):
                def critique():
                    nonlocal mind,record
                    mind=Mind(path,backend);r=mind.discovery.advance();ok=r['id']==record['id'] and r['raw']==record['raw'] and bool(r['review']) and mind.config('identity')==identity;record=r;return ok,r
                if check('Separate model critique resumes the same draft after restart',critique):
                    def feedback():
                        nonlocal mind
                        mind.discovery.review(record['id'],'needs_revision','Synthetic reviewer: interesting hypothesis, but no actual outcome measured. Compare against the strongest alternative.');mind=Mind(path,backend);r=mind.discovery.get(record['id']);export=mind.discovery.correspondence(record['id']);return r['verdict']=='needs_revision' and len(mind.export()['discovery_feedback'])==1 and 'no actual outcome measured' in export['text'] and 'Untested' in export['text'],{'record':r,'correspondence':export}
                    check('Human criticism and complete discovery correspondence persist',feedback)
                    def proposal():
                        r=mind.evolution.generate('Review recent inquiry, critique and human feedback; identify a useful development improvement.');return any(x['ref']=='discovery:'+str(record['id']) and x['verdict']=='needs_revision' for x in r['evidence']),r
                    check('Engineering proposal receives discovery and its attributed feedback',proposal)
            def founder_dialogue():
                from founder import brief
                r=mind.converse('What have you discovered or proposed in your own development? Tell me what remains untested.',deep=True)
                report['transcript'].append({'human':'What have you discovered or proposed in your own development? Tell me what remains untested.','result':r})
                b=brief(mind);events=mind.rows("SELECT * FROM events WHERE kind='founder_context' ORDER BY id DESC LIMIT 1")
                return bool(r['response_source']=='model' and events and (b['discoveries'] or b['proposals'])),{'brief':b,'events':events,'reply':r,'scope':'Context delivery and live reply; substance requires human review.'}
            check('Founder can discuss local suggestions in natural dialogue',founder_dialogue)
            def unrelated():
                before=len(mind.rows("SELECT * FROM events WHERE kind='founder_context'"));r=mind.converse('Give me a short description of a mountain village.');report['transcript'].append({'human':'Give me a short description of a mountain village.','result':r});return r['response_source']=='model' and len(mind.rows("SELECT * FROM events WHERE kind='founder_context'"))==before,r
            check('Unrelated ordinary dialogue does not inherit development records',unrelated)
            def export():
                from founder import correspondence,brief
                other=Mind(path,backend);b=brief(other);e=correspondence(other);return other.config('identity')==identity and bool(b['discoveries'] and b['proposals']) and 'discovery correspondence #' in e['text'] and 'development request #' in e['text'],{'brief':b,'correspondence':e}
            check('Founder inbox and combined engineering export survive restart',export)
        else:report['blocked']='Restore Ollama/model before live validation.'
        report['generation_diagnostics']=mind.rows("SELECT * FROM events WHERE kind IN ('experience_invalid','experience_recovered','evolution_invalid','evolution_recovered','discovery_invalid','reflection_error','experience_semantic_error') ORDER BY id")
    report['complete']=len(report['checks'])==9;report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')};report['qualitative_review']='REVIEW_REQUIRED: assess usefulness, connection, alternative, constraint judgment, disconfirmation and engineering proposal; no verified discovery claim.';save();return report
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('--model',default='qwen3.5:9b');p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json');a=p.parse_args();print('Genesis 020 | isolated founder-facing conversational milestone.',flush=True);r=run(a.model,a.output);print('Report:',a.output,'\nSummary:',r['summary'],flush=True);raise SystemExit(0 if r['complete'] and r['summary']['PASS']==9 else 1)
