"""Run inherited live validation and new evidence bridge tests in isolated minds."""
import argparse, json, re, tempfile, time, uuid
from pathlib import Path
from mind import Mind, LocalModel
from evidence import reconstruct
from validate_genesis005 import run as regression
ROOT=Path(__file__).resolve().parent


def run(model,destination,backend=LocalModel):
    destination=Path(destination)
    report={'format':'heelkawn-native-validation-007','model':model,'backend':'live-loopback-ollama' if backend is LocalModel else 'test-fixture','scope':'Isolated synthetic databases; no personal mind accessed. Scoped numerical grounding and inherited checks, not general learning.','started':time.time(),'checks':[],'complete':False}
    def save():
        destination.parent.mkdir(parents=True,exist_ok=True); tmp=destination.with_suffix('.tmp'); tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8'); tmp.replace(destination)
    def check(name,fn):
        t=time.monotonic()
        try: ok,evidence=fn(); status='PASS' if ok else 'FAIL'
        except Exception as e: status='ERROR'; evidence={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'seconds':round(time.monotonic()-t,2),'evidence':evidence}); print(f'{status}: {name}',flush=True); save()
    save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-007-') as d:
        path=Path(d)/'evidence.sqlite3'; m=Mind(path,backend); seed=uuid.uuid4().int%(2**30); r=m.experiments.run(seed)
        def recompute():
            p=reconstruct(r); altered=json.loads(json.dumps(r)); altered['selected_score'][0]+=1; failed=json.loads(json.dumps(r)); failed['passed']=False
            checks={'recomputed':p is not None,'tampered_rejected':reconstruct(altered) is None,'failed_rejected':reconstruct(failed) is None,'irrelevant_excluded':m.evidence.for_text('How do triangles work?') is None}
            return all(checks.values()),{'checks':checks,'packet':p}
        check('Recompute experiment evidence, reject altered or failed results, exclude irrelevant topics',recompute)
        def recall():
            nonlocal m
            m=Mind(path,backend); p=m.evidence.for_text('water allocation'); m.choose_model(model)
            q='In the recorded synthetic water allocation experiment, what were the total held-out avoidable essential shortfalls for conservation_first and the selected policy? Reply in exactly this form: baseline=NUMBER; selected=NUMBER. Use the experiment evidence, not estimates.'
            answer=m.converse(q); expected=[p['scores']['conservation_first'][0],p['scores'][p['selected']][0]]; match=re.fullmatch(r'baseline\s*=\s*(\d+)\s*;\s*selected\s*=\s*(\d+)',answer['reply'],re.I); actual=list(map(int,match.groups())) if match else None
            h=m.evidence.history(); ok=answer['response_source']=='model' and actual==expected and answer.get('evidence_check',{}).get('model_matched') is True and bool(h) and h[-1]['target']==answer['message_id'] and h[-1]['experiment']==r['id']
            return ok,{'expected':expected,'actual':actual,'reply':answer,'evidence_log':h[-1] if h else None}
        check('Live dialogue uses recomputed numerical evidence after restart',recall)
        def single_case():
            p=m.evidence.for_text('water allocation')
            q='In the recorded synthetic water allocation experiment, what were the avoidable essential shortfalls in the single case counterexample for conservation_first and the selected policy? Reply in exactly this form: baseline=NUMBER; selected=NUMBER. Use the experiment evidence, not estimates.'
            answer=m.converse(q); e=answer.get('evidence_check') or {}; h=m.evidence.history()[-1]; packet=json.loads(h['packet']); expected=[p['counterexample'][k]['avoidable_shortfall'] for k in ('baseline','selected')]
            ok=answer['response_source']=='model' and e.get('actual')==expected and e.get('model_matched') is True and 'scores' not in packet and h['target']==answer['message_id']
            return ok,{'expected':expected,'reply':answer,'evidence_log':h}
        check('Live dialogue distinguishes single counterexample from aggregate',single_case)
        def injected_error():
            class Wrong:
                @classmethod
                def models(cls): return ['deliberately-wrong-fixture']
                @classmethod
                def chat(cls,*args,**kwargs): return 'baseline=999999; selected=1'
            x=Mind(Path(d)/'correction.sqlite3',Wrong); x.experiments.run(seed); x.choose_model('deliberately-wrong-fixture')
            q='In the recorded synthetic water allocation experiment, what were the total held-out avoidable essential shortfalls for conservation_first and the selected policy? Reply in exactly this form: baseline=NUMBER; selected=NUMBER. Use the experiment evidence, not estimates.'
            answer=x.converse(q); e=answer.get('evidence_check') or {}; persisted=Mind(Path(d)/'correction.sqlite3',Wrong).export(); expected=e.get('expected')
            ok=answer['response_source']=='verified_evidence' and e.get('model_matched') is False and e.get('actual')==[999999,1] and answer['reply']=='baseline=%d; selected=%d'%tuple(expected) and any(z['kind']=='evidence_check' and '999999' in z['detail'] for z in persisted['events']) and 'Controller corrected' in persisted['messages'][-1]['text']
            return ok,{'scope':'Deliberately incorrect fixture, not a live-model result. Raw mismatch retained.', 'reply':answer}
        check('Controller detects and corrects injected numerical error with provenance',injected_error)

        def inquiry():
            # Separate database avoids the numerical test prompt driving research selection.
            pth=Path(d)/'study.sqlite3'; x=Mind(pth,backend); exp=x.experiments.run(seed); x.choose_model(model); x.add_message('human','A village stores rainwater in shared tanks. During drought, households compete for the remaining supply.'); x.add_message('human','Community gardens can use mulch to reduce evaporation. Families want fair access to water without exhausting the reserve.'); planned=x.research.advance(); drafted=x.research.advance(); x=Mind(pth,backend); reviewed=x.research.advance(); h=x.evidence.history(); ok=planned['stage']=='planned' and drafted['stage']=='drafted' and reviewed['stage']=='reviewed' and [(z['context'],z['target'],z['experiment']) for z in h]==[('drafted',planned['id'],exp['id']),('reviewed',planned['id'],exp['id'])]
            return ok,{'study':reviewed,'evidence_log':h,'scope':'Delivery and persistence verified; review prose still requires human evaluation.'}
        check('Relevant investigation receives evidence at draft and review across restart',inquiry)
        reg=regression(model,Path(d)/'regression.json',backend); report['checks'].extend(reg['checks']); report['regression_complete']=reg['complete']
    report['finished']=time.time(); report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')}; report['complete']=len(report['checks'])==18 and report['regression_complete']; report['requires_human_review']='Check whether natural-language investigation uses evidence correctly and respects its synthetic scope; Raw model numerical recall must pass independently of any controller correction; free-form prose remains unverified.'; save(); return report

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--model',default='qwen3.5:9b'); p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json'); a=p.parse_args()
    print('Genesis 007 | isolated native validation. Your personal mind is not opened.',flush=True); r=run(a.model,a.output); print('Report:',a.output,flush=True); print('Summary:',r['summary'],flush=True); raise SystemExit(0 if r['complete'] and r['summary']['PASS']==18 else 1)
