"""One local background work coordinator; ordinary dialogue takes the shared work lock."""
import json,time
from autonomous_lab import dump

def enabled(m):
    return all(m.config(k)=='1' for k in ('reflection','agenda_idle','discovery_idle','learning_idle'))

def _structural(r):
    q=r['question'].casefold()
    return 'generative linking' in q and any(w in q for w in ('spurious','isomorphism','false positive'))

def _measurements(m,i):
    out=[]
    for row in m.rows("SELECT id,detail FROM events WHERE kind='evidence_run_grounding' ORDER BY id"):
        try:
            data=json.loads(row['detail'])
            if data.get('pursuit')==i and data.get('operation')=='generative_link_structural_probe':out.append((row['id'],data))
        except (TypeError,ValueError):pass
    return out

def repair_structural(m):
    """Recover the wrongly concluded R8 pursuit, without editing old steps.
    Only controller-run matching measurements can trigger a resume. No retry loop.
    """
    model=m.config('model')
    for r in m.agenda.records():
        if not _structural(r) or r['status'] not in ('blocked','concluded') or r['model']!=model or not r['steps']:continue
        last=r['steps'][-1]['step']
        if r['status']=='concluded' and not __import__('agenda').explicitly_blocked(last['stop_reason']):continue
        i=r['id']; prior=_measurements(m,i)
        if any('grounding:'+str(j) in last['source_refs'] for j,_ in prior):continue
        if len(r['steps'])>=4:continue
        if not prior:
            # Persist each case independently; restart resumes the remaining cases.
            from generative_linking import structural_link_probe, LINK_CASES
            case_results={};attempts={}
            for row in m.rows("SELECT kind,detail FROM events WHERE kind IN ('evidence_run_link_case','evidence_run_link_start') ORDER BY id"):
                try:
                    d=json.loads(row['detail'])
                    if d.get('pursuit')!=i or d.get('model')!=model or not d.get('case'):continue
                    if row['kind']=='evidence_run_link_start':attempts[d['case']]=attempts.get(d['case'],0)+1
                    else:case_results[d['case']]=d['result']
                except (TypeError,ValueError,KeyError):pass
            case=next((case for case in LINK_CASES if case[0] not in case_results and attempts.get(case[0],0)<2),None)
            if case is not None:
                m.event('evidence_run_link_start',dump({'operation':'generative_link_structural_probe','pursuit':i,'model':model,'case':case[0],'coordinator':'autonomy'}))
                result=structural_link_probe(m,r,cases=(case,))
                m.event('evidence_run_link_case',dump({'pursuit':i,'model':model,'case':case[0],'result':result}))
                return {'status':'structural_case_measured','pursuit':i,'summary':result['summary']}
            if not case_results:continue
            cases=[]
            for case in LINK_CASES:
                if case[0] in case_results:cases.extend(case_results[case[0]]['cases'])
                else:cases.append({'case':case[0],'draft':None,'review':None,'error':'Interrupted twice; no result'})
            result=dict(next(iter(case_results.values())))
            result['cases']=cases
            for stage in ('draft','review'):
                valid=[x for x in cases if x.get(stage) is not None];claims=sum(x[stage]['label']=='MATCH' for x in valid);tp=sum(x.get('expected')=='MATCH' and x[stage]['correct'] for x in valid)
                result['summary'][stage]={'correct':sum(x[stage]['correct'] for x in valid),'completed':len(valid),'total':len(cases),'false_positive_match_claims':sum(x.get('expected')=='NONMATCH' and x[stage]['label']=='MATCH' for x in valid),'valid_positive_matches':tp,'precision_on_match_claims':tp/claims if claims else None}
            m.event('evidence_run_grounding',dump(result));return {'status':'structural_measured','pursuit':i,'summary':result['summary']}
        if not prior[-1][1].get('summary',{}).get('draft',{}).get('completed'):continue
        # Preserve one active pursuit; leave benchmark available for later review.
        if any(x['status']=='active' for x in m.agenda.records()):continue
        # Preserve the prior concluded/blocked entry and every historical step; append a controller correction.
        if m.agenda.changed_sources(r,m.agenda.catalog()):continue
        with m.db() as c:
            c.execute("UPDATE pursuits SET status='active' WHERE id=? AND status=?",(i,r['status']))
            c.execute('INSERT INTO pursuit_controls(pursuit,created,action,reason) VALUES(?,?,?,?)',(i,time.time(),'resume','Controller correction: previous conclusion explicitly left this question unresolved; matching structural benchmark now available. All historical steps retained.'))
        m.event('autonomy_reopened',dump({'pursuit':i,'measurement':prior[-1][0]}));return {'status':'structural_reopened','pursuit':i}
    return None

def tick(m,now=None):
    if not enabled(m) or not m.config('model') or not m.work.acquire(blocking=False):return None
    try:
        now=time.time() if now is None else now
        recent=m.rows("SELECT MAX(created) AS t FROM messages WHERE role='human'")[0]['t']
        if recent is None or now-recent<120:return None
        last=m.rows("SELECT MAX(created) AS t FROM events WHERE kind='autonomy_tick'")[0]['t']
        if last is not None and now-last<120:return None
        if m.rows("SELECT COUNT(*) AS n FROM events WHERE kind='autonomy_tick' AND created>?",(now-3600,))[0]['n']>=10:return None
        with m.db() as c:c.execute('INSERT INTO events(kind,detail,created) VALUES(?,?,?)',('autonomy_tick','Local work coordinator',now))
        # Rate-limit this additional lane to avoid displacing all experiments.
        last_personal=m.rows("SELECT MAX(created) AS t FROM events WHERE kind='individual_idle_attempt'")[0]['t']
        result=None
        if m.personal.eligible() and (last_personal is None or now-last_personal>=900):
            with m.db() as c:c.execute('INSERT INTO events(kind,detail,created) VALUES(?,?,?)',('individual_idle_attempt','Source-linked self-reflection',now))
            result=m.personal.advance()
        last_collective=m.rows("SELECT MAX(created) AS t FROM events WHERE kind='collective_idle_attempt'")[0]['t']
        if result is None and m.collective_learning.eligible() and (last_collective is None or now-last_collective>=900):
            with m.db() as c:c.execute('INSERT INTO events(kind,detail,created) VALUES(?,?,?)',('collective_idle_attempt','Explicitly exchanged peer evidence',now))
            result=m.collective_learning.advance()
        last_world=m.rows("SELECT MAX(created) AS t FROM events WHERE kind='truman_idle_attempt'")[0]['t']
        if result is None and m.truman.eligible() and (last_world is None or now-last_world>=900):
            with m.db() as c:c.execute('INSERT INTO events(kind,detail,created) VALUES(?,?,?)',('truman_idle_attempt','Bounded simulated world',now))
            result=m.truman.advance()
        if result is None:result=repair_structural(m)
        if result is None:
            active=next((r for r in m.agenda.records() if r['status']=='active'),None)
            if active:result=m.agenda.advance()
        # Thereafter work on self-selected, executable problems, not repeated architectural debates.
        if result is None:
            # Only one engineering proposal per completed experiment, if opted in. No repeated idle proposal loop.
            completed=next((r for r in m.lab.records() if r['status']=='complete'),None)
            attempted={json.loads(x['detail']).get('lab') for x in m.rows("SELECT detail FROM events WHERE kind='autonomy_development_attempt'")}
            if completed and m.config('evolution_idle')=='1' and completed['id'] not in attempted:
                from autonomous_lab import summary
                m.event('autonomy_development_attempt',dump({'lab':completed['id']}))
                measured={'ref':'lab:'+str(completed['id']),'question':completed['question'],'measurement':summary(completed['result']),'transfer':completed['transfer'],'scope':'Finite simulation and small paired holdout; not general intelligence.'}
                r=m.evolution.generate('Only propose an actionable improvement grounded in the new measured experiment. Do not repeat older architecture proposals.',evidence_override=[measured]+m.evolution.evidence()[:8]);result={'status':'development_proposal','lab':completed['id'],'proposal':r['id']}
            elif m.config('evolution_idle')=='1' and m.engineering.eligible():result=m.engineering.advance()
            else:result=m.lab.advance()
        info={k:v for k,v in result.items() if k in ('status','lab','summary')}
        m.event('autonomy_outcome',dump(info));return result
    except Exception as exc:
        m.event('autonomy_error',dump({'error':str(exc)[:600]}));return {'status':'error','error':str(exc)[:600]}
    finally:m.work.release()
