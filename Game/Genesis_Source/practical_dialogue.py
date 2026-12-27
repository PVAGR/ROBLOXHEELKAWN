"""Explicit conversational entry to the existing bounded solution planner.
No implicit permission to access documents, run tools or enable reflection.
"""
import re,time,json
from discernment import canonical,digest
from solution_architect import SCOPE

NATURAL=re.compile(r'^please investigate\s+(.+?)\s+using your tools[.!]?$',re.I|re.S)
STATUS=re.compile(r'^(?:investigation\s+#|show (?:the )?results of investigation\s+#|how is investigation\s+#)([1-9]\d{0,18})(?: going)?\s*\??$',re.I)
LIST=re.compile(r'^(?:show (?:my |all )?investigations|(?:list (?:my )?)?investigations)[.!?]?$',re.I)
DETAIL=re.compile(r'^(?:show )?investigation\s+#([1-9]\d{0,18})\s+node\s+([1-9]\d{0,2})[.!?]?$',re.I)
CANCEL=re.compile(r'^cancel investigation\s+#([1-9]\d{0,18})\s*[.!]?$',re.I)
COMMAND=re.compile(r'^investigate(?: using ([^:\n]+))?\s*:\s*(.+)$',re.I|re.S)
GROUP=re.compile(r'^(documents|science)\s+(#[1-9]\d{0,18}(?:\s*,\s*#[1-9]\d{0,18}){0,2})$',re.I)
HELP='Use Investigate: question; Investigate using documents #1, #2; science #3: question; Investigation #ID;; Show investigations; Investigation #ID node N; or Cancel investigation #ID. Only explicitly listed sources are authorized.'

def route(text):
    if LIST.fullmatch(text):return {'kind':'list'}
    detail=DETAIL.fullmatch(text)
    if detail:
        ident,node=map(int,detail.groups())
        return {'kind':'node','task':ident,'node':node} if ident<2**63 and 1<=node<=5 else {'kind':'invalid'}
    for pattern,kind in ((STATUS,'status'),(CANCEL,'cancel')):
        match=pattern.fullmatch(text)
        if match:
            ident=int(match[1]);return {'kind':kind,'task':ident} if ident<2**63 else {'kind':'invalid'}
    match=NATURAL.fullmatch(text)
    if match:return {'kind':'queue','question':match[1].strip(),'documents':[],'science':[]}
    # Do not hijack ordinary uses of the verb: reserve only explicit command syntax.
    if not re.match(r'^investigate(?:\s*:|\s+using\b)',text,re.I):return None
    match=COMMAND.fullmatch(text)
    if not match:return {'kind':'invalid'}
    result={'kind':'queue','question':match[2].strip(),'documents':[],'science':[]}
    seen=set()
    if match[1]:
        for g in match[1].split(';'):
            part=GROUP.fullmatch(g.strip())
            if not part:return {'kind':'invalid'}
            name=part[1].lower();ids=[int(x) for x in re.findall(r'#(\d+)',part[2])]
            if name in seen or len(set(ids))!=len(ids) or any(i>=2**63 for i in ids):return {'kind':'invalid'}
            seen.add(name);result[name]=ids
    return result

class PracticalDialogue:
    def __init__(self,m):
        self.m=m
        with m.db() as c:
            c.execute('CREATE TABLE IF NOT EXISTS practical_dialogue_scope(message INTEGER PRIMARY KEY)')
            c.execute('CREATE TABLE IF NOT EXISTS practical_dialogue_tasks(task INTEGER PRIMARY KEY,message INTEGER NOT NULL UNIQUE,binding TEXT NOT NULL)')
    def binding(self,ident,mid,text,question,pins,science):
        return digest(['practical-dialogue-v1',ident,mid,text,question,pins,science])
    def task(self,ident):
        rows=self.m.rows('SELECT t.*,b.message,b.binding,m.text AS original,m.role AS original_role FROM practical_dialogue_tasks b JOIN solution_tasks t ON t.id=b.task JOIN messages m ON m.id=b.message WHERE b.task=?',(ident,))
        if not rows:raise ValueError('No conversational investigation with that ID')
        r=rows[0];parsed=route(r['original'])
        if r['original_role']!='human' or not parsed or parsed['kind']!='queue' or parsed['question']!=r['question'] or sorted(map(str,parsed['documents']))!=sorted(json.loads(r['pins'])) or sorted(map(str,parsed['science']))!=sorted(json.loads(r['science_pins'])) or r['binding']!=self.binding(ident,r['message'],r['original'],r['question'],r['pins'],r['science_pins']):raise ValueError('Invalid investigation binding')
        return r
    def inspect(self,r):
        return self.m.solutions._replay(r,self.m.solutions._docs(r))
    def status(self,r):
        ident=r['id'];status=r['status'];record={'task':ident,'status':status,'verified':False}
        try:state,events,head=self.inspect(r)
        except Exception:
            record['status']='evidence_unavailable';return f'Investigation #{ident}: current evidence or receipt integrity is unavailable. Historical results are withheld.',record
        record['events']=len(events);record['head']=head
        record['completed_nodes']=len(state['results']);record['planned_nodes']=len(state['plan'] or [])
        plan='\n'.join(f'Node {i}: {n["goal"]} (depends on {", ".join(map(str,n["depends"])) or "none"})' for i,n in enumerate(state['plan'] or [],1))
        overview=f'\n\nOriginal undertaking: {r["question"]}'+(f'\n\nModel-selected plan (not independently verified):\n{plan}' if plan else '')
        if status=='complete':
            record['verified']=True
            result='\n'.join(f'Node {i}: '+canonical(value) for i,value in enumerate(state['results'],1))
            return f'Investigation #{ident}: completed; computational receipts replayed.{overview}\n\nController results:\n{result}\n\nModel interpretation (not independently verified):\n{state["conclusion"]["answer"]}\n\n{SCOPE}\nAsk "Investigation #{ident} node N" for an operation and its receipt.',record
        suffix=' Background work is paused; enable reflection in Settings to allow scheduling.' if self.m.config('reflection')!='1' and status in ('queued','running') else ''
        return f'Investigation #{ident}: {status}. {len(state["results"])} completed operations; {len(events)} recorded events. No final result is available.{suffix}{overview}',record
    def catalog(self):
        # Bounded newest-first index; no model inference and no unrelated workspace tasks.
        rows=self.m.rows('SELECT task FROM practical_dialogue_tasks ORDER BY task DESC LIMIT 11')
        entries=[];lines=[]
        for row in rows[:10]:
            ident=row['task']
            try:
                r=self.task(ident);_,rec=self.status(r)
                state=rec['status'];question=r['question'] if state!='evidence_unavailable' else None
            except Exception:state='binding_unavailable';question=None
            entry={'task':ident,'status':state};entries.append(entry)
            lines.append(f'#{ident} — {state}'+(f': {question[:200]}' if question else ''))
        more=len(rows)>10
        text='Conversational investigations (newest first):\n'+('\n'.join(lines) if lines else 'No conversational investigations yet.')
        if more:text+='\nOnly the ten newest are listed; older IDs can still be requested directly.'
        return text+'\nAsk "Investigation #ID" for current results.',{'status':'listed','verified':False,'entries':entries,'truncated':more}
    def node(self,r,n):
        ident=r['id'];record={'task':ident,'node':n,'status':'node_unavailable','verified':False}
        try:state,events,head=self.inspect(r)
        except Exception:
            record['status']='evidence_unavailable';return f'Investigation #{ident}: current evidence or receipt integrity is unavailable. Historical results are withheld.',record
        if n>len(state['results']):return f'Investigation #{ident}, node {n}: no completed operation is available.',record
        event=next(e for e in events if e['kind']=='operation' and e['node']==n and 'rejected' not in e['outcome'])
        plan=state['plan'][n-1]
        record.update(status='node_replayed',verified=True,receipt=event['receipt'],head=head,sequence=event['seq'])
        return (f'Investigation #{ident}, node {n}: replayed computational receipt.\n'
                f'Model-selected goal: {plan["goal"]}\n'
                f'Dependency node IDs: {canonical(plan["depends"])}\n'
                f'Operation request: {canonical(event["request"]["payload"])}\n'
                f'Controller output: {canonical(event["outcome"])}\n'
                f'Receipt (event {event["seq"]}): {event["receipt"]}\nCurrent chain head: {head}\n{SCOPE}'),record
    def converse(self,text,routing):
        # Caller holds mind.work. Serialize validation, queue/cancel and the two transcript
        # records under the database lock; insertion and queue binding commit together.
        with self.m.lock:
            kind=routing['kind'];prepared=None;r=None;error=None
            if kind=='queue':
                try:
                    prepared=self.m.solutions.prepare(routing['question'],routing['documents'])
                    science=canonical({str(i):self.m.science.application_source(i)['head'] for i in routing['science']})
                except (ValueError,KeyError,TypeError):error='Invalid question or unavailable authorized evidence.'
            elif kind in ('status','cancel','node'):
                try:r=self.task(routing['task'])
                except Exception:error='Unknown or damaged conversational investigation.'
            elif kind!='list':error=HELP
            if not error and kind=='status':reply,record=self.status(r)
            if not error and kind=='list':reply,record=self.catalog()
            if not error and kind=='node':reply,record=self.node(r,routing['node'])
            with self.m.db() as c:
                mid=c.execute("INSERT INTO messages(role,text,created,inquiry) VALUES('human',?,?,NULL)",(text,time.time())).lastrowid
                c.execute('INSERT INTO practical_dialogue_scope VALUES(?)',(mid,))
                if error:reply=error;record={'status':'rejected','verified':False}
                elif kind=='queue':
                    try:ident=self.m.solutions.insert(c,prepared)
                    except ValueError:reply='The investigation queue is full. No new undertaking was created.';record={'status':'rejected','verified':False}
                    else:
                        c.execute('UPDATE solution_tasks SET science_pins=? WHERE id=?',(science,ident))
                        c.execute('INSERT INTO practical_dialogue_tasks VALUES(?,?,?)',(ident,mid,self.binding(ident,mid,text,*prepared,science)))
                        paused=c.execute("SELECT value FROM config WHERE key='reflection'").fetchone()[0]!='1'
                        reply=f'Investigation #{ident} queued. It has not yet been completed. '+('Background work is paused; enable reflection in Settings to allow scheduling. ' if paused else 'The local scheduler can advance it when eligible. ')+f'Ask "Investigation #{ident}" to check progress or results, or "Cancel investigation #{ident}" to cancel pending work.'
                        record={'task':ident,'status':'queued','verified':False,'reflection_paused':paused}
                elif kind=='cancel':
                    ident=r['id'];changed=bool(c.execute("UPDATE solution_tasks SET status='cancelled' WHERE id=? AND status IN ('queued','running')",(ident,)).rowcount)
                    reply=f'Investigation #{ident}: '+('cancelled.' if changed else 'not pending; no change made.')
                    record={'task':ident,'status':'cancelled' if changed else r['status'],'verified':False}
                response=c.execute("INSERT INTO messages(role,text,created,inquiry) VALUES('mind',?,?,NULL)",(reply,time.time())).lastrowid
                c.execute('INSERT INTO practical_dialogue_scope VALUES(?)',(response,))
                self.m.engine_identity.record(c,response,mid,'','practical_dialogue',None)
                record.update(route=kind,reply_sha256=digest(reply))
                c.execute('INSERT INTO events(kind,detail,created) VALUES(?,?,?)',('practical_dialogue',canonical({'message':mid,'response':response,**record}),time.time()))
            return {'reply':reply,'inquiry':None,'message_id':mid,'response_id':response,'response_source':'practical_dialogue','engine_model':'','model_error':None,'evidence_check':None,'practical_dialogue':record}
