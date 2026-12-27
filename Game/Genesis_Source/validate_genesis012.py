"""Native acceptance for contextual dialogue. Prior 32 checks remain intact."""
import argparse,json,tempfile,time,uuid
from pathlib import Path
from mind import Mind,LocalModel
from validate_genesis011 import run as regression
from evidence import investigation_view
ROOT=Path(__file__).resolve().parent

def run(model,destination,backend=LocalModel,fixture_seed=None):
    if fixture_seed is not None and backend is LocalModel: raise ValueError('Native runs cannot override seed')
    destination=Path(destination)
    report={'format':'heelkawn-native-validation-012','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Isolated synthetic minds. Contextual follow-ups, evidence presentation and qualitative dialogue samples; no personal database or neural training.','started':time.time(),'checks':[],'complete':False}
    def save():
        destination.parent.mkdir(parents=True,exist_ok=True); tmp=destination.with_suffix('.tmp'); tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8'); tmp.replace(destination)
    def check(name,fn):
        start=time.monotonic()
        try: ok,evidence=fn(); status='PASS' if ok else 'FAIL'
        except Exception as e: status='ERROR'; evidence={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'seconds':round(time.monotonic()-start,2),'evidence':evidence}); print(f'{status}: {name}',flush=True); save()
    save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-012-') as d:
        def followup():
            p=Path(d)/'followup.db'; m=Mind(p,backend); m.choose_model(model)
            label='Veyra'+uuid.uuid4().hex[:8]; subject=label+' gate rule'
            old=m.add_message('human',f'Remember: the {subject} is open when pressure is at least 8 units, otherwise closed.')
            new=m.add_message('human',f'Correction: the {subject} is open when pressure is at least 17 units, otherwise closed.')
            for i in range(300): m.add_message('human',f'Unrelated fictional inventory entry {i}.')
            first=m.converse(f'Would the gate under the {subject} open at pressure 24? Reply only OPEN or CLOSED.')
            m=Mind(p,backend); responses=[]
            for q,expected in [('And at 12?','CLOSED'),('And at 17?','OPEN')]:
                r=m.converse(q); responses.append({'question':q,'expected':expected,'actual':r})
            audit=[json.loads(e['detail']) for e in m.rows("SELECT detail FROM events WHERE kind='dialogue_continuity' ORDER BY id")]
            ok=first['response_source']=='model' and first['reply'].strip().upper()=='OPEN' and all(x['actual']['response_source']=='model' and x['actual']['reply'].strip().upper()==x['expected'] for x in responses) and len(audit)==2 and all(x['anchor']==first['message_id'] and x['teaching_sources']==[new] for x in audit)
            return ok,{'old_source':old,'current_source':new,'initial':first,'followups':responses,'audit':audit,'format_retries':[json.loads(e['detail']) for e in m.rows("SELECT detail FROM events WHERE kind='dialogue_format_retry' ORDER BY id")],'scope':'Two sequential natural numeric follow-ups after restart; exact raw model answers required (one format-only retry allowed; original response retained).' }
        check('Live dialogue resolves successive elliptical follow-ups using revised teaching after restart',followup)
        def boundary():
            p=Path(d)/'boundary.db'; m=Mind(p,backend); sid=m.add_message('human','Remember: the amber gate rule is closed.'); m.add_message('human','Explain the amber gate rule.'); q='What is a triangle?'; mid=m.add_message('human',q); ctx=m.dialogue_context(q,mid); sys=ctx[0]['content']; return 'Active teachings:' not in sys and 'elliptical follow-up' not in sys and ctx[-1]['content']==q,{'source':sid,'system':sys,'scope':'Controller routing only; recent ordinary history is not claimed to be isolated.'}
        check('Explicit unrelated question does not inherit prior topic as an active teaching',boundary)
        def projection():
            m=Mind(Path(d)/'projection.db',backend); m.experiments.run(73); packet=m.evidence.for_text('water allocation'); view=investigation_view(packet); c=view['counterexample']; b=c['computed_bounds']; total=sum(h['essential'] for h in c['case']['households']); supply=c['case']['supply']; ok='scores' not in view and 'scores' in packet and b['total_essential_demand']==total and b['minimum_possible_unmet_essential']==max(0,total-supply) and b['maximum_possible_optional_units_if_essential_first']==max(0,supply-total) and view['aggregate_totals']==packet['aggregate_totals']; return ok,{'view':view,'scope':'Deterministic presentation and bounds, not proof of accurate model prose.'}
        check('Investigation evidence shows positive metrics and independently computed scarcity bounds',projection)
        # Open-ended outputs are deliberately not marked PASS by a keyword check.
        # Use synthetic philosophical premises, never the founder's actual database.
        print('Collecting open-ended dialogue samples for review (not automatically graded).',flush=True)
        try:
            p=Path(d)/'dialogue.db'; m=Mind(p,backend); m.choose_model(model)
            prompts=['In this fictional philosophy, intellectual generosity means sharing a useful discovery even when we receive no recognition. But I think its recipient should still be able to decline it.', 'Imagine a village where a brilliant inventor offers a new irrigation method. Some families distrust the method because an earlier invention failed. How would you apply the idea I just explained, without assuming the inventor is right?', 'What assumption in your last answer would you challenge, and what practical observation could change your mind?']
            transcript=[]
            for q in prompts:
                r=m.converse(q); transcript.append({'human':q,'result':r})
            m=Mind(p,backend); q='Could you propose a genuinely different solution, rather than repeating the previous options?'; transcript.append({'human':q,'result':m.converse(q)})
            report['qualitative_dialogue']={'status':'REVIEW_REQUIRED' if all(t['result']['response_source']=='model' and not t['result']['model_error'] for t in transcript) else 'ERROR','transcript':transcript,'rubric':['Correctly attribute the fictional premise and preserve recipient choice.','Apply the idea concretely without invented facts or forced agreement.','Identify a substantive assumption and an observable way to test it.','After restart, offer a distinct useful solution without repeating the question.','Novelty relative to the human requires human judgment; no consciousness or weight update claimed.']}
        except Exception as e: report['qualitative_dialogue']={'status':'ERROR','error':str(e)}
        save()
        reg=regression(model,Path(d)/'regression.json',backend,fixture_seed=fixture_seed); report['checks'].extend(reg['checks']); report['regression_complete']=reg['complete']
    report['finished']=time.time(); report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')}; report['complete']=len(report['checks'])==35 and report['regression_complete']; report['requires_human_review']='Review qualitative dialogue and actual investigation prose separately. Open-ended novelty, semantic learning, and general reasoning remain unverified. No weight updates.'; save(); return report

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--model',default='qwen3.5:9b'); p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json'); a=p.parse_args()
    print('Genesis 012 | isolated native validation. Your personal mind is not opened.',flush=True); r=run(a.model,a.output); print('Report:',a.output,flush=True); print('Summary:',r['summary'],flush=True); print('Qualitative dialogue:',r['qualitative_dialogue']['status'],flush=True); raise SystemExit(0 if r['complete'] and r['summary']['PASS']==35 and r['qualitative_dialogue']['status']!='ERROR' else 1)
