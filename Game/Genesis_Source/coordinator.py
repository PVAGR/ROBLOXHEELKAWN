"""Single fair local scheduler; durable controller receipts, not model self-reports."""
import json,time
from autonomy import enabled,repair_structural

INTERVAL=120
MAX_PER_HOUR=10
REQUEST_INTERVAL=10
REQUEST_MAX_PER_HOUR=16
REQUEST_LANE="solution_architect"
READINESS_BACKOFF=900
FRESH_TRIGGERS={'world','will','commons','commons_comparison','specialization','document_review','research_synthesis','instrument','intelligence_benchmark','external_research','solution_architect','workshop','critical_intellect','corrective_creation','scientific_inquiry'}
FRESH_LANES=FRESH_TRIGGERS | {'lab','experiential','embodied'}
NO_WORK={'awaiting_creator','already_examined','insufficient_evidence','duplicate_question','original_model_required','insufficient_sources','review_required','saturated','no_work','world_inactive','world_blocked','world_no_model','model_fingerprint_unavailable','duplicate_experiment','will_no_work','commons_no_work','commons_blocked','commons_comparison_no_work','specialization_no_work','creation_no_work','transfer_no_work'}
FAILED={'error','world_failed','reflection_failed','world_source_invalid','review_failed','review_stale','review_exhausted','will_failed','will_recovery_invalid','commons_failed','commons_invalid','commons_comparison_failed','commons_comparison_invalid','commons_comparison_stale','specialization_failed','specialization_invalid','specialization_stale','document_review_failed','document_review_stale','synthesis_failed','synthesis_stale','instrument_failed','instrument_stale','benchmark_failed','benchmark_stale','external_failed','external_stale','solution_failed','solution_stale','creation_failed','creation_rejected','creation_stale','transfer_stale','transfer_failed','workshop_blocked','critique_failed','critique_stale','correction_blocked','science_failed'}

def init(m):
    with m.db() as c:
        c.execute('CREATE TABLE IF NOT EXISTS cognitive_jobs(id INTEGER PRIMARY KEY, lane TEXT NOT NULL, started REAL NOT NULL, finished REAL, state TEXT NOT NULL, outcome TEXT)')
        c.execute('CREATE INDEX IF NOT EXISTS cognitive_jobs_lane ON cognitive_jobs(lane,started)')
        c.execute('CREATE TABLE IF NOT EXISTS cognitive_readiness(lane TEXT PRIMARY KEY, failures INTEGER NOT NULL, first_failure REAL NOT NULL, last_failure REAL NOT NULL, retry_at REAL NOT NULL, error TEXT NOT NULL, recovered REAL)')

def recover(m,now=None):
    """Call only with an exclusive server instance lock; never replay unknown side effects."""
    init(m)
    with m.db() as c:
        return c.execute("UPDATE cognitive_jobs SET state='interrupted',finished=?,outcome=? WHERE state='running'",(time.time() if now is None else now,'Previous process ended before receipt; module recovery applies')).rowcount

def _verified(m):
    r=m.ouroboros.advance()
    return m.adaptive.advance() if r['status']=='saturated' else r

def _development(m):
    from autonomous_lab import summary,dump
    from world_history import valid_record
    attempted=set()
    for x in m.rows("SELECT detail FROM events WHERE kind='autonomy_development_attempt'"):
        try:attempted.add(json.loads(x['detail']).get('lab'))
        except (ValueError,TypeError,AttributeError):continue
    done=next((r for r in reversed(m.lab.records()) if r['status']=='complete' and r['id'] not in attempted and valid_record(m,r)),None)
    if done:
        m.event('autonomy_development_attempt',dump({'lab':done['id']}))
        measured={'ref':'lab:'+str(done['id']),'question':done['question'],'measurement':summary(done['result']),'transfer':done['transfer'],'scope':'Bounded experiment and small holdout; not general intelligence.'}
        return m.evolution.generate('Propose an actionable improvement grounded in the measured experiment; avoid repeated proposals.',evidence_override=[measured]+m.evolution.evidence()[:8])
    if m.engineering.eligible():return m.engineering.advance()
    return None

def readiness_probe(m,now):
    """Isolate readiness exceptions without using the work budget or erasing the fault record."""
    init(m)
    previous={r['lane']:r for r in m.rows('SELECT * FROM cognitive_readiness')}
    def check(name,fn):
        row=previous.get(name)
        if row and row['recovered'] is None and now<row['retry_at']:return False
        try:result=bool(fn())
        except Exception as exc:
            with m.db() as c:
                c.execute('INSERT INTO cognitive_readiness VALUES(?,1,?,?,?,?,NULL) ON CONFLICT(lane) DO UPDATE SET failures=failures+1,last_failure=excluded.last_failure,retry_at=excluded.retry_at,error=excluded.error,recovered=NULL',(name,now,now,now+READINESS_BACKOFF,type(exc).__name__))
            return False
        if row and row['recovered'] is None:
            with m.db() as c:c.execute('UPDATE cognitive_readiness SET recovered=? WHERE lane=?',(now,name))
        return result
    return check

def lanes(m,now=None):
    # Combined R9 permission retained for synthetic lab, personal, peer and world work.
    combined=enabled(m)
    yes=lambda k:m.config(k)=='1'
    check=readiness_probe(m,time.time() if now is None else now)
    definitions=[
        ('structural',lambda:combined,600,lambda:repair_structural(m)),
        ('agenda',lambda:yes('agenda_idle'),600,m.agenda.advance),
        ('lab',lambda:combined,120,m.lab.advance),
        ('memory',lambda:hasattr(m.backend,'embedding_profile') and hasattr(m.backend,'embed_texts'),120,m.living_memory.advance),
        ('discovery',lambda:yes('discovery_idle'),600,m.discovery.advance),
        ('learning',lambda:yes('learning_idle'),900,m.learning.advance),
        ('experiential',lambda:yes('learning_idle') and m.experiential.eligible(),120,m.experiential.advance),
        ('embodied',lambda:combined and m.embodied.eligible(),120,m.embodied.advance),
        ('development',lambda:yes('evolution_idle') and combined,900,lambda:_development(m)),
        ('creation',lambda:yes('evolution_idle') and combined and m.creation.eligible(),900,m.creation.advance),
        ('engineering_transfer',lambda:yes('evolution_idle') and combined and m.engineering_transfer.eligible(),900,m.engineering_transfer.advance),
        ('verified',lambda:m.ouroboros.enabled(),300,lambda:_verified(m)),
        ('research',lambda:True,600,m.research.advance),
        ('document_review',lambda:m.research.document_review.eligible(),120,m.research.document_review.advance),
        ('research_synthesis',lambda:m.research.synthesis.eligible(),120,m.research.synthesis.advance),
        ('external_research',lambda:m.research.external.eligible(),120,m.research.external.advance),
        ('corrective_creation',lambda:m.corrections.eligible(),120,m.corrections.advance),
        ('critical_intellect',lambda:m.critical.eligible(),120,m.critical.advance),
        ('workshop',lambda:m.workshop.eligible(),120,m.workshop.advance),
        ('solution_architect',lambda:m.solutions.eligible(),120,m.solutions.advance),
        ('scientific_inquiry',lambda:m.science.eligible(),120,m.science.advance),
        ('instrument',lambda:m.instrument.eligible(),120,m.instrument.advance),
        ('intelligence_benchmark',lambda:m.intelligence_benchmark.eligible(),120,m.intelligence_benchmark.advance),
        ('individuality',lambda:combined and m.personal.eligible(),900,m.personal.advance),
        ('collective',lambda:combined and m.collective_learning.eligible(),900,m.collective_learning.advance),
        ('will',lambda:combined and m.will.eligible(),600,m.will.advance),
        ('commons_comparison',lambda:combined and m.civilization.discovery.eligible(),120,m.civilization.discovery.advance),
        ('specialization',lambda:combined and m.civilization.specialization.eligible(),120,m.civilization.specialization.advance),
        ('commons',lambda:combined and m.civilization.eligible(),900,m.civilization.advance),
        ('world',lambda:combined and m.truman.eligible(),900,m.truman.advance),
    ]
    return [(name,check(name,allowed),cooldown,fn) for name,allowed,cooldown,fn in definitions]

def tick(m,now=None):
    if m.config('reflection')!='1' or not m.config('model') or not m.work.acquire(blocking=False):return None
    try:
        init(m); now=time.time() if now is None else now
        if m.rows("SELECT id FROM cognitive_jobs WHERE state='running' LIMIT 1"):return None
        # Explicitly queued investigations use their own bounded budget, and
        # retain the same single worker, pause and receipt safeguards.
        priority=False
        requested=readiness_probe(m,now)(REQUEST_LANE,m.solutions.eligible)
        if requested:
            last_request=m.rows("SELECT * FROM cognitive_jobs WHERE lane=? ORDER BY started DESC,id DESC LIMIT 1",(REQUEST_LANE,))
            count=m.rows("SELECT COUNT(*) AS n FROM cognitive_jobs WHERE lane=? AND started>?",(REQUEST_LANE,now-3600))[0]['n']
            delay=900 if last_request and last_request[0]['state'] in ('empty','failed','interrupted') else REQUEST_INTERVAL
            if count<REQUEST_MAX_PER_HOUR and (not last_request or now-last_request[0]['started']>=delay):
                priority=True;name=REQUEST_LANE;fn=m.solutions.advance
        if not priority:
            recent=m.rows("SELECT MAX(created) AS t FROM messages WHERE role='human'")[0]['t']
            if recent is not None and now-recent<INTERVAL:return None
            latest=m.rows('SELECT MAX(started) AS t FROM cognitive_jobs')[0]['t']
            if latest is not None and now-latest<INTERVAL:return None
            if m.rows('SELECT COUNT(*) AS n FROM cognitive_jobs WHERE lane!=? AND started>?',(REQUEST_LANE,now-3600))[0]['n']>=MAX_PER_HOUR:return None
            last={x['lane']:x for x in m.rows('SELECT j.* FROM cognitive_jobs j WHERE j.id=(SELECT k.id FROM cognitive_jobs k WHERE k.lane=j.lane ORDER BY k.started DESC,k.id DESC LIMIT 1)')}
            candidates=lanes(m,now)
            if recent is None and not any(allowed and name in FRESH_TRIGGERS for name,allowed,_,_ in candidates):
                if not readiness_probe(m,now)('world_history',lambda:m.truman.evidence(1)):return None
            ready=[]
            for name,allowed,cooldown,fn in candidates:
                if name==REQUEST_LANE:continue
                if recent is None and name not in FRESH_LANES:continue
                prev=last.get(name)
                if prev and prev['state'] in ('empty','failed','interrupted'):cooldown=max(cooldown,900)
                if allowed and (not prev or now-prev['started']>=cooldown):ready.append((prev['started'] if prev else -1,name,fn))
            if not ready:return None
            _,name,fn=min(ready,key=lambda x:x[:2])
        # Readiness probes can be expensive. Recheck admission under the same
        # local DB lock as the receipt, so a committed pause/new human turn
        # before admission cannot start new background work. An already
        # admitted inference is not preempted by this check.
        with m.db() as c:
            settings=dict(c.execute("SELECT key,value FROM config WHERE key IN ('reflection','model')").fetchall())
            if settings.get('reflection')!='1' or not settings.get('model'):return None
            recent=c.execute("SELECT MAX(created) FROM messages WHERE role='human'").fetchone()[0]
            if not priority and recent is not None and now-recent<INTERVAL:return None
            if priority and not c.execute("SELECT id FROM solution_tasks WHERE status IN ('queued','running') LIMIT 1").fetchone():return None
            i=c.execute("INSERT INTO cognitive_jobs(lane,started,state) VALUES(?,?,'running')",(name,now)).lastrowid
        try:
            result=fn();status=result.get('status') if isinstance(result,dict) else None
            state='failed' if status in FAILED else 'empty' if result is None or status in NO_WORK else 'finished'
            outcome=json.dumps({'status':status,'returned_result':result is not None},ensure_ascii=False)
        except Exception as exc:
            result=None;state='failed';outcome=json.dumps({'error':str(exc)[:600]},ensure_ascii=False)
        with m.db() as c:c.execute('UPDATE cognitive_jobs SET state=?,finished=?,outcome=? WHERE id=?',(state,max(now,time.time()),outcome,i))
        return {'job':i,'lane':name,'state':state,'result':result}
    finally:m.work.release()

def state(m):
    init(m)
    return {'scope':'Controller execution receipts; finished does not mean verified learning.', 'jobs':m.rows('SELECT * FROM cognitive_jobs ORDER BY id DESC LIMIT 100'),'readiness_faults':m.rows('SELECT * FROM cognitive_readiness ORDER BY last_failure DESC'),'max_per_hour':MAX_PER_HOUR,'minimum_interval_seconds':INTERVAL,'requested_solution_max_per_hour':REQUEST_MAX_PER_HOUR,'requested_solution_interval_seconds':REQUEST_INTERVAL}
