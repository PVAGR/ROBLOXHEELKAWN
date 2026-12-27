"""Local controller evidence, not model self-report or proof of cognition."""
import hashlib, json, time
from pathlib import Path

ROOT=Path(__file__).resolve().parent
FILES=('neural_registry.py','neural_train.py','neural_development.py','experience.py','consolidation.py','evolution.py','practical_dialogue.py','app.py','index.html','mind.py','active_memory.py','conceptual_bridge.py','generative_linking.py','discovery.py','agenda.py','work_evidence.py','work_evidence.html','autonomous_lab.py','autonomy.py','engineering.py','personal_development.py','collective_learning.py','truman.py','coordinator.py','operations.py','model_runtime.py','living_memory.py','laboratory_capabilities.py','experiential_learning.py','world_history.py','independent_will.py','embodied_policy.py','civilization.py','commons_cooperation.py','commons_discovery.py','commons_specialization.py','commons_labor.py','document_review.py','discernment.py','research_synthesis.py','instrument.py','intelligence_benchmark.py','external_research.py','solution_architect.py','creation.py','engineering_transfer.py','intellectual_workshop.py','critical_intellect.py','corrective_creation.py','scientific_inquiry.py','scientific_dialogue.py')
SCOPE='Controller-recorded local evidence. Model drafts and critiques are not measured experiments; a missing trace is not proof no reasoning occurred. Hashes are not remote attestation.'

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest() if path.is_file() else None

def report(m, root=ROOT):
    root=Path(root)
    with m.db() as c:
        def rows(sql,args=()):return [dict(r) for r in c.execute(sql,args)]
        tables={r['name'] for r in rows("SELECT name FROM sqlite_master WHERE type='table'")}
        counts={n:rows('SELECT COUNT(*) AS n FROM '+n)[0]['n'] for n in ('messages','events','discoveries','discovery_feedback','pursuits','pursuit_steps','learning_selections','cb_mentions','cb_aliases','autonomous_lab','engineering_candidates','personal_reflections','collective_learning','truman_turns','cognitive_jobs','experiential_trials','embodied_trials','embodied_uses','truman_seasons','will_objectives','will_steps','will_recoveries','commons_actions','commons_comparisons','commons_specializations','document_reviews','document_review_steps','research_syntheses','instrument_tasks','instrument_steps','intelligence_runs','intelligence_calls','external_tasks','external_snapshots','solution_tasks','solution_events','practical_dialogue_tasks','creation_attempts','engineering_transfers','scientific_tasks','scientific_probes') if n in tables}
        config={r['key']:r['value'] for r in rows("SELECT key,value FROM config WHERE key IN ('identity','model','reflection','agenda_idle','discovery_idle','learning_idle','evolution_idle')")}
        messages=rows('SELECT m.id,m.role,m.created,m.text,e.human_message,e.model,e.response_source FROM messages m LEFT JOIN dialogue_engines e ON e.message=m.id ORDER BY m.id DESC LIMIT 20')
        for r in messages:
            r['text_chars']=len(r['text']);r['text']=r['text'][:1600]
        events=rows('SELECT id,kind,detail,created FROM events ORDER BY id DESC LIMIT 150')
        for e in events:
            try:e['data']=json.loads(e['detail'])
            except (TypeError,ValueError):pass
            e['detail']=e['detail'][:3000]
        discoveries=rows('SELECT id,created,model,draft,evidence,review,verdict,feedback FROM discoveries ORDER BY id DESC LIMIT 8')
        for d in discoveries:
            for k in ('draft','evidence','review'):
                if d[k] is not None:d[k]=json.loads(d[k])
            d['scope']='Draft and optional model critique; verdict/feedback is attributed, not independently measured.'
        pursuits=rows('SELECT id,created,model,status,question,plan FROM pursuits ORDER BY id DESC LIMIT 8')
        for pursuit in pursuits:
            pursuit['plan']=json.loads(pursuit['plan'])
            pursuit['steps']=rows('SELECT id,created,model,step FROM pursuit_steps WHERE pursuit=? ORDER BY id',(pursuit['id'],))
            for step in pursuit['steps']:step['step']=json.loads(step['step'])
            pursuit['controls']=rows('SELECT id,created,action,reason FROM pursuit_controls WHERE pursuit=? ORDER BY id',(pursuit['id'],))
        runs=rows("SELECT id,kind,detail,created FROM events WHERE kind LIKE 'evidence_run_%' ORDER BY id DESC LIMIT 50")
        for r in runs:r['data']=json.loads(r.pop('detail'))
    return {'scientific_inquiries':m.science.records(),'project_corrections':m.corrections.records(),'critical_reviews':m.critical.records(),'workshop_projects':m.workshop.records(),'engineering_transfers':m.engineering_transfer.records(),'creation_attempts':m.creation.records(),'solution_tasks':m.solutions.records(),'external_research':m.research.external.records(),'intelligence_benchmarks':m.intelligence_benchmark.records(3),'instrument_tasks':m.instrument.records(),'research_syntheses':m.research.synthesis.records(details=False),'document_reviews':m.research.document_review.records(details=False),'civilization':m.civilization.state(),'independent_will':m.will.state(),'embodied_policy':m.embodied.state(),'world_history':__import__('world_history').catalog(m),'experiential_trials':m.experiential.records()[:20],'living_memory':m.living_memory.state(),'cognitive_activity':__import__('coordinator').state(m),'truman':m.truman.state(),'collective_learning':m.collective_learning.state(),'individuality':m.personal.state(),'engineering_candidates':m.engineering.records(),'autonomous_lab':m.lab.records(12),'autonomy':{'enabled':__import__('autonomy').enabled(m),'scope':'Local background coordinator; executable finite experiments, stored reflections and paired holdout tests. No unrestricted code or network execution.'},'format':'heelkawn-work-evidence-r9','captured_at':time.time(),'scope':SCOPE,'source_root':str(root),'database':str(m.path),'source_sha256':{n:digest(root/n) for n in FILES},'settings':config,'counts':counts,'recent_messages':messages,'recent_events':events,'discoveries':discoveries,'pursuits':pursuits,'work_receipts':runs}

def investigate(m,focus=''):
    """One bounded real discovery action: resume an unfinished draft or create and review one."""
    if not isinstance(focus,str) or len(focus)>1000:raise ValueError('Focus must be at most 1000 characters')
    import uuid
    run=uuid.uuid4().hex; start=time.time()
    def log(kind,**data):m.event('evidence_run_'+kind,json.dumps({'run':run,**data},ensure_ascii=False))
    with m.work:
        log('start',operation='discovery_and_critique',focus=focus,model=m.config('model'))
        try:
            prior=m.rows('SELECT id FROM discoveries WHERE review IS NULL ORDER BY id DESC LIMIT 1')
            r=m.discovery.advance(focus)
            log('step',discovery=r['id'],stage='review_saved' if r['review'] else 'draft_saved',resumed=bool(prior))
            if not r['review']:
                r=m.discovery.advance()
                log('step',discovery=r['id'],stage='review_saved' if r['review'] else 'review_missing')
            result={'discovery':r['id'],'review_saved':bool(r['review']),'elapsed_seconds':round(time.time()-start,3),'scope':'Actual persisted model investigation and critique; no empirical test executed.'}
            log('complete',**result);return result
        except Exception as exc:
            log('failed',error=str(exc)[:500],elapsed_seconds=round(time.time()-start,3));raise

# Engineer-authored fixed paired pilot; not a self-invented or general intelligence test.
CASES=(('simple','All glims are blue. A is a glim. Is A blue?','YES'),('simple','No vims are red. B is a vim. Is B red?','NO'),('compound','The lamp lights exactly when A is true and B is false. A is true; B is true. Does the lamp light?','NO'),('compound','Exactly one of P and Q is true. Q is false. Is P true?','YES'))

def friction_pilot(m):
    import uuid
    run=uuid.uuid4().hex;model=m.config('model')
    if not model:raise ValueError('Select an installed local model first.')
    def log(kind,**data):m.event('evidence_run_'+kind,json.dumps({'run':run,**data},ensure_ascii=False))
    with m.work:
        log('start',operation='friction_pilot',model=model,scope='Engineer-authored paired exploratory pilot; four tasks, two prompts, no learning update.')
        results=[]
        try:
            for i,(complexity,question,expected) in enumerate(CASES):
                for mode in (('direct','review') if i%2==0 else ('review','direct')):
                    instructions=('Answer directly.' if mode=='direct' else 'Before answering, check the premises and consider whether the opposite answer is possible.')
                    started=time.monotonic();error=None;raw=''
                    try:
                        fn=getattr(m.backend,'compact_review',None)
                        msgs=[{'role':'system','content':instructions+(' Return JSON with one answer field, YES or NO.' if fn else ' Output only YES or NO.')},{'role':'user','content':question}]
                        if fn:
                            raw=fn(model,msgs,{'type':'object','properties':{'answer':{'type':'string','enum':['YES','NO']}},'required':['answer']},num_predict=64)
                            answer=json.loads(raw)['answer']
                        else:
                            raw=m.backend.chat(model,msgs);answer=raw.strip()
                    except Exception as exc:error=str(exc)[:400];answer=''
                    row={'case':i+1,'complexity':complexity,'question':question,'expected':expected,'mode':mode,'answer':answer,'raw':raw[:2000],'correct':None if error else answer==expected,'error':error,'seconds':round(time.monotonic()-started,3)}
                    results.append(row);log('trial',**row)
            summary={mode:{'correct':sum(r['correct'] is True for r in results if r['mode']==mode),'completed':sum(r['error'] is None for r in results if r['mode']==mode),'seconds':round(sum(r['seconds'] for r in results if r['mode']==mode),3)} for mode in ('direct','review')}
            log('complete',summary=summary,scope='Small paired pilot only; prompt-mode comparison, not a test of subjective curiosity or proof of general growth.');return {'run':run,'summary':summary,'results':results}
        except Exception as exc:log('failed',error=str(exc)[:500]);raise
