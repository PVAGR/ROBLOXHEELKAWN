"""One opt-in, read-only project revision; immutable criteria and replayed evidence."""
import json,time
from discernment import canonical,digest
from critical_intellect import VERSION as REVIEW_VERSION,validate

VERSION='corrective-creation-v1'
SCOPE='A single new project under unchanged exact checks and source versions. Passing checks is not proof of overall usefulness. No production source edits.'

class CorrectiveCreation:
    def __init__(self,m):
        self.m=m
        with m.db() as c:c.execute('''CREATE TABLE IF NOT EXISTS project_corrections(parent INTEGER PRIMARY KEY,child INTEGER UNIQUE,parent_pin TEXT NOT NULL,review_receipt TEXT NOT NULL,child_pin TEXT,status TEXT NOT NULL,error TEXT,receipt TEXT NOT NULL,created REAL NOT NULL)''')
    def _review(self,i):
        r=self.m.rows('SELECT * FROM critical_reviews WHERE project=?',(i,))
        if not r or r[0]['status']!='complete':raise ValueError('No completed critique')
        r=r[0];p=json.loads(r['packet']);v=json.loads(r['result'])
        if r['version']!=REVIEW_VERSION or r['receipt']!=digest([REVIEW_VERSION,i,p,r['model'],r['fp'],r['status'],v,r['error']]) or p!=self.m.critical._packet(i):raise ValueError('Review evidence changed')
        validate(v,p)
        return r,p
    def _capacity(self):
        return 4-self.m.rows("SELECT COUNT(*) AS n FROM solution_tasks WHERE status IN ('queued','running')")[0]['n']
    def _candidate(self):
        if self.m.rows("SELECT COUNT(*) AS n FROM workshop_projects WHERE status='active'")[0]['n']>=4:return None
        cap=self._capacity()
        for r in self.m.rows("SELECT p.* FROM workshop_projects p JOIN project_correction_optins a ON a.project=p.id JOIN critical_reviews v ON v.project=p.id LEFT JOIN project_corrections c ON c.parent=p.id WHERE p.status='complete' AND v.status='complete' AND c.parent IS NULL AND a.pin=p.pin ORDER BY p.id"):
            if len(json.loads(r['parts']))<=cap:return r
        return None
    def eligible(self):return self._candidate() is not None
    def _digest(self,parent,child,pin,review,child_pin,status,error):return digest([VERSION,parent,child,pin,review,child_pin,status,error])
    def _record(self,c,r,review,child,child_pin,status,error=None):
        pin=r['pin'];i=r['id'];receipt=self._digest(i,child,pin,review,child_pin,status,error)
        c.execute('INSERT INTO project_corrections VALUES(?,?,?,?,?,?,?,?,?)',(i,child,pin,review,child_pin,status,error,receipt,time.time()))
    def advance(self):
        with self.m.lock:
            r=self._candidate()
            if r is None:return None
            review=self.m.rows('SELECT receipt FROM critical_reviews WHERE project=?',(r['id'],))[0]['receipt']
            try:
                rv,p=self._review(r['id']);parts=self.m.workshop._parts(r)
                bad=[x for x in p['checks'] if x['status']!='pass']
                if not bad:
                    with self.m.db() as c:self._record(c,r,review,None,None,'no_revision')
                    return {'status':'correction_not_needed','parent':r['id']}
                model=self.m.config('model');fp=self.m.adaptive.fingerprint(model)
                if not fp or (rv['model'],rv['fp'])!=(model,fp) or any((t['model'],t['fp'])!=(model,fp) for t in parts):raise ValueError('Original model required')
                prepared=[]
                for i,t in enumerate(parts,1):
                    docs=self.m.solutions._docs(t)
                    refs=[f"node {x['node']} field {x['field']} ({x['status']})" for x in bad if x['part']==i]
                    # Do not supply the target answer. Original question may itself contain it.
                    suffix='\nRe-evaluate the original investigation independently. Preserve node/field meaning. Check inputs and method.'
                    if refs:suffix+=' Prior acceptance discrepancy: '+', '.join(refs)+'.'
                    q=t['question']+suffix
                    prep=self.m.solutions.prepare(q,list(docs))
                    if prep[1]!=t['pins']:raise ValueError('Source authorization changed')
                    prepared.append(prep)
                with self.m.db() as c:
                    children=[{'task':self.m.solutions.insert(c,t),'question':t[0],'pins':t[1]} for t in prepared]
                    row={'title':r['title'],'brief':r['brief'],'parts':canonical(children),'checks':r['checks']}
                    pin=self.m.workshop._pin(row)
                    child=c.execute("INSERT INTO workshop_projects(title,brief,parts,pin,status,created,checks) VALUES(?,?,?,?,'active',?,?)",(row['title'],row['brief'],row['parts'],pin,time.time(),row['checks'])).lastrowid
                    self._record(c,r,review,child,pin,'queued')
                return {'status':'correction_queued','parent':r['id'],'child':child}
            except Exception as e:
                with self.m.db() as c:self._record(c,r,review,None,None,'correction_blocked',str(e)[:300])
                return {'status':'correction_blocked','parent':r['id']}
    def records(self,limit=10):
        out=[]
        with self.m.lock:
            for r in self.m.rows('SELECT * FROM project_corrections ORDER BY parent DESC LIMIT ?',(limit,)):
                r['scope']=SCOPE;r['outcome']='unavailable'
                try:
                    if r['receipt']!=self._digest(r['parent'],r['child'],r['parent_pin'],r['review_receipt'],r['child_pin'],r['status'],r['error']):raise ValueError('Link receipt changed')
                    p=self.m.rows('SELECT * FROM workshop_projects WHERE id=?',(r['parent'],))[0]
                    rv,before=self._review(r['parent'])
                    if p['pin']!=r['parent_pin'] or rv['receipt']!=r['review_receipt']:raise ValueError('Original evidence changed')
                    if r['child'] is None:r['outcome']=r['status'];out.append(r);continue
                    child=self.m.rows('SELECT * FROM workshop_projects WHERE id=?',(r['child'],))[0]
                    if child['pin']!=r['child_pin'] or self.m.workshop._pin(child)!=child['pin'] or (p['brief'],p['checks'])!=(child['brief'],child['checks']):raise ValueError('Revision criteria changed')
                    pt=self.m.workshop._parts(p);ct=self.m.workshop._parts(child)
                    if len(pt)!=len(ct) or any(a['pins']!=b['pins'] for a,b in zip(pt,ct)):raise ValueError('Revision source scope changed')
                    if child['status']!='complete':r['outcome']=child['status'];out.append(r);continue
                    if not self.m.rows('SELECT project FROM critical_reviews WHERE project=?',(child['id'],)):r['outcome']='awaiting_review';out.append(r);continue
                    cr,after=self._review(child['id'])
                    if (cr['model'],cr['fp'])!=(rv['model'],rv['fp']) or any((t['model'],t['fp'])!=(rv['model'],rv['fp']) for t in ct):raise ValueError('Revision model differs')
                    old=before['checks'];new=after['checks']
                    r['before']=old;r['after']=new
                    # A changed node purpose can defeat numeric acceptance. Keep the scope explicit.
                    r['outcome']='exact_checks_recovered' if new and all(x['status']=='pass' for x in new) else 'exact_checks_not_met'
                except Exception:r['outcome']='unavailable';r['integrity_or_source_error']=True
                out.append(r)
        return out
