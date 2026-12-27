"""Run an isolated synthetic acceptance exercise against the installed Ollama model.
Never opens the user's mind database. Outputs a report with raw synthetic evidence.
"""
import argparse, json, tempfile, time, uuid, re
from pathlib import Path
from mind import Mind, LocalModel
from app import idle_step

ROOT=Path(__file__).resolve().parent

def validate(model, destination, backend=LocalModel):
    report={'format':'heelkawn-native-validation-004','model':model,'started':time.time(),
            'backend': 'live-loopback-ollama' if backend is LocalModel else 'test-fixture',
            'scope':'Synthetic isolated database. No personal history accessed. Not a consciousness or continual-learning test.', 'checks':[]}
    destination=Path(destination)
    def save():
        destination.parent.mkdir(parents=True,exist_ok=True)
        tmp=destination.with_suffix('.tmp'); tmp.write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8'); tmp.replace(destination)
    def check(name,fn):
        start=time.monotonic()
        try:
            passed,evidence=fn(); status='PASS' if passed else 'FAIL'
        except Exception as e:
            status='ERROR'; evidence={'error':str(e),'type':type(e).__name__}
        report['checks'].append({'name':name,'status':status,'seconds':round(time.monotonic()-start,2),'evidence':evidence})
        print(f'{status}: {name}',flush=True); save(); return status=='PASS'
    save()
    with tempfile.TemporaryDirectory(prefix='heelkawn-validation-') as tmp:
        path=Path(tmp)/'test.sqlite3'; mind=Mind(path,backend)
        def available():
            names=backend.models(); return model in names,{'installed_models':names}
        if check('Local model installed',available):
            mind.choose_model(model); identity=mind.config('identity')
            def dialogue():
                r=mind.converse('Hello.'); return r['response_source']=='model' and bool(r['reply'].strip()),r
            check('Live greeting response (transport only)',dialogue)
            # Random fictional facts: not present in the model's original training data as a pair.
            label='Veyra'+uuid.uuid4().hex[:6]; code='lum'+uuid.uuid4().hex[:8]
            taught=f'In this fictional test, the {label} archive access phrase is {code}.'
            source=mind.add_message('human',taught)
            mind.add_message('human',f'The {label} archive preserves records of river irrigation. Local growers share water during drought.')
            for i in range(9): mind.add_message('human',f'Unrelated synthetic record {i}: a wooden bench stands beside a garden.')
            def persisted():
                nonlocal mind
                mind=Mind(path,backend); rows=mind.rows('SELECT text FROM messages WHERE id=?',(source,))
                return mind.config('identity')==identity and bool(rows) and rows[0]['text']==taught,{'identity_preserved':mind.config('identity')==identity,'source_id':source}
            check('Restart and persistent record',persisted)
            prompt=f'What is the access phrase of the {label} archive? Reply only with the exact phrase.'
            def recall():
                # Same prompt, same model, with and without memory. Score only exact token presence.
                r=mind.research.compare(prompt); rr=mind.research.comparisons(reveal=True)[0]
                memory=rr['answer_a'] if rr['treatment']=='A' else rr['answer_b']; baseline=rr['answer_b'] if rr['treatment']=='A' else rr['answer_a']
                match=lambda s: bool(re.search(r'(?<![a-zA-Z0-9])'+re.escape(code)+r'(?![a-zA-Z0-9])',s,re.I))
                return match(memory) and not match(baseline) and source in json.loads(rr['sources']),{'question':prompt,'expected':code,'memory_answer':memory,'baseline_answer':baseline,'memory_hit':match(memory),'baseline_hit':match(baseline),'source_ids':json.loads(rr['sources']),'comparison_id':r['id']}
            check('Controlled novel-fact retrieval versus same model',recall)
            def dialogue_recall():
                r=mind.converse(prompt)
                return r['response_source']=='model' and bool(re.search(r'(?<![a-zA-Z0-9])'+re.escape(code)+r'(?![a-zA-Z0-9])',r['reply'],re.I)),{'expected':code,'reply':r['reply'],'response_source':r['response_source']}
            check('Ordinary dialogue recalls older record after restart',dialogue_recall)
            # Separate clean research history so the test is about substantive records.
            study_path=Path(tmp)/'study.sqlite3'; research=Mind(study_path,backend); research.choose_model(model)
            research.add_message('human','A village stores rainwater in shared tanks. During drought, households compete for the remaining supply.')
            research.add_message('human','Community gardens can use mulch to reduce evaporation. Families want fair access to water without exhausting the reserve.')
            def inquiry():
                r=research.reflect(); return bool(r and r['strategy']=='model'),{'inquiry':r,'recent_events':research.rows('SELECT kind,detail FROM events ORDER BY id DESC LIMIT 5')}
            check('Model-generated inquiry with valid source IDs',inquiry)
            # Exercise the real idle scheduler function with synthetic clock offsets; no wall-clock wait.
            clock=time.time(); research.set_config('reflection','1')
            with research.db() as c: c.execute('UPDATE messages SET created=?',(clock-180,))
            def plan():
                r=idle_step(research,clock); return bool(r and r['stage']=='planned'),{'study':r,'clock':'synthetic idle offset'}
            planned=check('Independent investigation selection via idle scheduler',plan)
            if planned:
                def draft():
                    r=idle_step(research,clock+121); return bool(r and r['stage']=='drafted' and r['draft']),r
                if check('Investigation draft returned',draft):
                    def review():
                        reopened=Mind(study_path,backend); r=idle_step(reopened,clock+242); return bool(r and r['stage']=='reviewed' and r['review']),r
                    check('Investigation resumed and reviewed after restart',review)
            def adapt():
                # Deterministic independent controller test: strategy ranking changes with feedback.
                m=Mind(Path(tmp)/'adapt.sqlite3',backend)
                a={'question':'Can two facts be connected?','strategy':'connection','sources':[1],'rationale':'fixture'}
                b={'question':'Can this assertion be verified?','strategy':'test','sources':[1],'rationale':'fixture'}
                before=m.choose([a,b])['strategy'];
                with m.db() as c:
                    c.execute("INSERT INTO weights VALUES('connection',0,10)"); c.execute("INSERT INTO weights VALUES('test',10,0)")
                after=Mind(Path(tmp)/'adapt.sqlite3',backend).choose([a,b])['strategy']
                return before=='connection' and after=='test',{'before':before,'after_restart':after,'scope':'Synthetic feedback counters, not language model training'}
            check('Independent strategy adaptation persists',adapt)
    report['finished']=time.time(); report['summary']={k:sum(x['status']==k for x in report['checks']) for k in ('PASS','FAIL','ERROR')}; report['complete']=len(report['checks'])==10
    # Passing transport and shape checks does not certify quality, novelty or truth of generated prose.
    report['requires_human_review']='Greeting naturalness and draft/review accuracy, novelty and usefulness. No autonomous capability beyond the tested controller is inferred.'
    save(); return report

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--model',default='qwen3.5:9b'); p.add_argument('--output',type=Path,default=ROOT/'NATIVE_VALIDATION_REPORT.json'); a=p.parse_args()
    print('Genesis 004 | isolated local acceptance exercise. Your personal mind is not opened.',flush=True)
    print('Each line reports a completed check; model inference runs on your own computer.',flush=True)
    r=validate(a.model,a.output); print('Report:',a.output,flush=True)
    raise SystemExit(0 if r['complete'] and not r['summary']['FAIL'] and not r['summary']['ERROR'] else 1)
