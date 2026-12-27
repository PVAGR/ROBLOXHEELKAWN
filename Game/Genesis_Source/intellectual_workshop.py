"""Persistent explicit projects; deterministic, receipt-grounded Markdown deliverables."""
import hashlib,json,time
from discernment import canonical,digest
from instrument import integer
from critical_intellect import checks_normalized

VERSION='workshop-v1'
SCOPE='Completed computational work and source citations, not independently verified interpretations or proof of project usefulness.'
PENDING=('queued','running')

class Workshop:
    def __init__(self,m):
        self.m=m
        with m.db() as c:
            c.execute('CREATE TABLE IF NOT EXISTS workshop_projects(id INTEGER PRIMARY KEY,title TEXT NOT NULL,brief TEXT NOT NULL,parts TEXT NOT NULL,pin TEXT NOT NULL,status TEXT NOT NULL,created REAL NOT NULL,report TEXT,report_hash TEXT,error TEXT)')
            if 'checks' not in [r[1] for r in c.execute('PRAGMA table_info(workshop_projects)')]:c.execute('ALTER TABLE workshop_projects ADD COLUMN checks TEXT')
            c.execute('CREATE TABLE IF NOT EXISTS project_correction_optins(project INTEGER PRIMARY KEY,pin TEXT NOT NULL)')
    def _pin(self,r):
        fields=[VERSION,r['title'],r['brief'],json.loads(r['parts'])]
        if r.get('checks') is not None:fields.append(json.loads(r['checks']))
        return digest(fields)
    def queue(self,title,brief,questions,documents,checks=None,auto_correct=False):
        if type(auto_correct) is not bool:raise ValueError('Invalid correction permission')
        if not isinstance(title,str) or not 1<=len(title.strip())<=120:raise ValueError('Title must be 1-120 characters')
        if not isinstance(brief,str) or not 1<=len(brief.strip())<=1200:raise ValueError('Brief must be 1-1200 characters')
        if not isinstance(questions,list) or not 1<=len(questions)<=3:raise ValueError('Choose 1-3 investigation questions')
        checks=checks_normalized([] if checks is None else checks,len(questions))
        with self.m.lock:
            prepared=[self.m.solutions.prepare(q,documents) for q in questions]
            if len({q.casefold() for q,_ in prepared})!=len(prepared):raise ValueError('Questions must be distinct')
            with self.m.db() as c:
                if c.execute("SELECT COUNT(*) FROM workshop_projects WHERE status='active'").fetchone()[0]>=4:raise ValueError('Too many active projects')
                parts=[{'task':self.m.solutions.insert(c,p),'question':p[0],'pins':p[1]} for p in prepared]
                r={'title':title.strip(),'brief':brief.strip(),'parts':canonical(parts),'checks':canonical(checks)}
                ident=c.execute("INSERT INTO workshop_projects(title,brief,parts,pin,status,created,checks) VALUES(?,?,?,?,'active',?,?)",(r['title'],r['brief'],r['parts'],self._pin(r),time.time(),r['checks'])).lastrowid
                if auto_correct:c.execute('INSERT INTO project_correction_optins VALUES(?,?)',(ident,self._pin(r)))
                return ident
    def _parts(self,r):
        if self._pin(r)!=r['pin']:raise ValueError('Project metadata changed')
        parts=json.loads(r['parts'])
        if not 1<=len(parts)<=3 or len({p['task'] for p in parts})!=len(parts):raise ValueError('Invalid project membership')
        out=[]
        for p in parts:
            rows=self.m.rows('SELECT * FROM solution_tasks WHERE id=?',(p['task'],))
            if not rows or (rows[0]['question'],rows[0]['pins'])!=(p['question'],p['pins']):raise ValueError('Project task changed or missing')
            out.append(rows[0])
        return out
    def _build(self,r,parts):
        # Render untrusted strings as JSON-escaped code blocks; no active HTML, links, or commands.
        def block(value):return '\n'.join('    '+line for line in json.dumps(value,ensure_ascii=False,sort_keys=True,indent=2).split('\n'))+'\n'
        text='# HeelKawn workshop report\n\nProject '+str(r['id'])+'\n\n'+SCOPE+'\n\n## Project brief\n\n'+block({'title':r['title'],'brief':r['brief']})
        if r.get('checks') and json.loads(r['checks']):text+='\n## Creator-declared acceptance checks (evaluated separately)\n\n'+block(json.loads(r['checks']))
        for i,t in enumerate(parts,1):
            if t['status']!='complete':raise ValueError('Incomplete investigation')
            state,events,last=self.m.solutions._replay(t,self.m.solutions._docs(t))
            if not state['conclusion'] or not last:raise ValueError('Missing verified conclusion')
            text+='\n## Investigation '+str(i)+'\n\n'+block({'task':t['id'],'question':t['question'],'model':t['model'],'fingerprint':t['fp'],'authorized_source_hashes':json.loads(t['pins']),'receipt_head':last})
            text+='\n### Plan and measured outputs\n\n'
            for j,(node,result) in enumerate(zip(state['plan'],state['results']),1):
                text+=block({'node':j,'goal':node['goal'],'depends':node['depends'],'result':result})
            text+='\n### Model interpretation (not independently verified)\n\n'+block(state['conclusion'])
            text+='\n### Receipt index\n\n'+block([{'seq':e['seq'],'kind':e['kind'],'node':e['node'],'receipt':e['receipt'],'rejection':e['outcome'].get('rejected')} for e in events])
        if len(text.encode('utf-8'))>1500000:raise ValueError('Report exceeds size limit')
        return text
    def _ready(self,r):
        try:
            parts=self._parts(r)
            return all(t['status'] not in PENDING for t in parts) or any(t['status'] not in (*PENDING,'complete') for t in parts)
        except (ValueError,TypeError,KeyError):return True
    def eligible(self):
        return any(self._ready(r) for r in self.m.rows("SELECT * FROM workshop_projects WHERE status='active' ORDER BY id"))
    def advance(self):
        with self.m.lock:
            r=next((r for r in self.m.rows("SELECT * FROM workshop_projects WHERE status='active' ORDER BY id") if self._ready(r)),None)
            if not r:return None
            parts=[]
            try:parts=self._parts(r);report=self._build(r,parts)
            except (ValueError,TypeError,KeyError,IndexError,OverflowError,RecursionError) as e:
                # Stop only pending tasks with verified project membership.
                with self.m.db() as c:
                    for t in parts:c.execute("UPDATE solution_tasks SET status='cancelled' WHERE id=? AND status IN ('queued','running')",(t['id'],))
                    c.execute("UPDATE workshop_projects SET status='blocked',error=? WHERE id=? AND status='active'",(str(e)[:300],r['id']))
                return {'status':'workshop_blocked','project':r['id']}
            with self.m.db() as c:c.execute("UPDATE workshop_projects SET status='complete',report=?,report_hash=? WHERE id=? AND status='active'",(report,hashlib.sha256(report.encode('utf-8')).hexdigest(),r['id']))
            return {'status':'complete','project':r['id']}
    def cancel(self,ident):
        integer(ident,1,2**63-1)
        with self.m.lock:
            rows=self.m.rows("SELECT * FROM workshop_projects WHERE id=? AND status IN ('active','blocked')",(ident,))
            if not rows:return False
            parts=self._parts(rows[0])
            with self.m.db() as c:
                for t in parts:c.execute("UPDATE solution_tasks SET status='cancelled' WHERE id=? AND status IN ('queued','running')",(t['id'],))
                c.execute("UPDATE workshop_projects SET status='cancelled' WHERE id=?",(ident,))
            return True
    def report(self,ident):
        integer(ident,1,2**63-1)
        with self.m.lock:
            rows=self.m.rows("SELECT * FROM workshop_projects WHERE id=? AND status='complete'",(ident,))
            if not rows:raise ValueError('No completed report')
            r=rows[0];report=self._build(r,self._parts(r))
            if r['report']!=report or r['report_hash']!=hashlib.sha256(report.encode('utf-8')).hexdigest():raise ValueError('Report integrity mismatch')
            return {'id':ident,'filename':f'HeelKawn_project_{ident}.md','text':report,'sha256':r['report_hash'],'scope':SCOPE}
    def records(self,limit=10):
        out=[]
        with self.m.lock:
            for r in self.m.rows('SELECT * FROM workshop_projects ORDER BY id DESC LIMIT ?',(limit,)):
                r.pop('report');r['report_available']=False;r['tasks']=[]
                try:
                    r['tasks']=[{'id':t['id'],'question':t['question'],'status':t['status']} for t in self._parts(r)]
                    if r['status']=='complete':self.report(r['id']);r['report_available']=True
                except (ValueError,TypeError,KeyError,IndexError,OverflowError,RecursionError):r['integrity_or_source_error']=True
                out.append(r)
        return out
