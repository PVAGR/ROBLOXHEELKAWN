"""Matched-call transfer of verified algorithm examples to related unseen contracts.
No generated Python execution, production promotion, or claim of generalization.
"""
import itertools,json,random,time
from creation import compile_algorithm, SCHEMA, VERSION as CREATION_VERSION
from discernment import canonical,digest

VERSION='engineering-transfer-v1'
TASKS={
 'negative_runs':('positive_runs','Count contiguous runs of strictly negative integers; empty input returns 0.'),
 'maximum_drawdown':('initial_stock','Return the largest decline from any earlier running balance to a later running balance, starting at zero. Return 0 if no decline occurs.'),
}
SCOPE='Paired one-draft algorithm-example transfer; same test cases and output budget, unequal input context; not a general intelligence measure.'

def oracle(task,values):
    if task=='negative_runs':return sum(x<0 and (i==0 or values[i-1]>=0) for i,x in enumerate(values))
    if task=='maximum_drawdown':
        p=[0,*itertools.accumulate(values)]
        return max(p[i]-p[j] for j in range(len(p)) for i in range(j+1))
    raise ValueError('Unknown transfer task')

def measure(task,source,seed):
    try:run=compile_algorithm(source)
    except (ValueError,TypeError,SyntaxError,RecursionError):run=None
    rng=random.Random(seed)
    groups=[('exhaustive',[v for n in range(6) for v in itertools.product((-1,0,1),repeat=n)]),('sampled',[tuple(rng.randint(-100,100) for _ in range(rng.randint(6,64))) for _ in range(64)])]
    results=[]
    for name,cases in groups:
        correct=0
        for v in cases:
            if run is None:continue
            try:out=run(v)
            except (ValueError,ArithmeticError):continue
            correct+=type(out) is int and out==oracle(task,v)
        results.append({'group':name,'correct':correct,'total':len(cases)})
    return {'groups':results,'passed':all(g['correct']==g['total'] for g in results),'correct':sum(g['correct'] for g in results),'total':sum(g['total'] for g in results)}

class EngineeringTransfer:
    def __init__(self,m):
        self.m=m
        with m.db() as c:c.execute('''CREATE TABLE IF NOT EXISTS engineering_transfers(id INTEGER PRIMARY KEY, task TEXT NOT NULL, model TEXT NOT NULL, fp TEXT NOT NULL, version TEXT NOT NULL, parent INTEGER NOT NULL, parent_receipt TEXT NOT NULL, payload TEXT NOT NULL, receipt TEXT NOT NULL, created REAL NOT NULL, UNIQUE(task,model,fp,version))''')
    def _profile(self):return self.m.creation._profile()
    def _receipt(self,r):return digest([r[k] for k in ('task','model','fp','version','parent','parent_receipt','payload')])
    def _parent(self,r):
        rows=self.m.rows('SELECT * FROM creation_attempts WHERE id=?',(r['parent'],))
        if not rows:return None
        p=rows[0]
        if p['task']!=TASKS[r['task']][0] or p['status']!='passed' or p['model']!=r['model'] or p['fp']!=r['fp'] or p['version']!=CREATION_VERSION or p['receipt']!=r['parent_receipt'] or not self.m.creation._valid(p):return None
        return p
    def _valid(self,r):
        try:
            if r['version']!=VERSION or self._receipt(r)!=r['receipt'] or not self._parent(r):return False
            p=json.loads(r['payload']);order=p['order'];arms=p['arms'];status=p['status']
            if sorted(order)!=['assisted','direct'] or list(arms)!=order[:len(arms)] or len(arms)>2:return False
            for a in arms.values():
                if set(a)!={'source','error'} or a['source'] is not None and (not isinstance(a['source'],str) or len(a['source'])>2400):return False
            if status=='complete':
                if len(arms)!=2 or type(p['seed']) is not int:return False
                return p['results']=={k:measure(r['task'],a['source'],p['seed']) for k,a in arms.items()}
            return status in ('running','failed','stale') and p['seed'] is None and p['results'] is None
        except (ValueError,KeyError,TypeError,RecursionError,SyntaxError):return False
    def _next(self,model,fp):
        for task,(original,_) in TASKS.items():
            rows=self.m.rows('SELECT * FROM engineering_transfers WHERE task=? AND model=? AND fp=? AND version=?',(task,model,fp,VERSION))
            if rows:
                r=rows[0]
                try:running=json.loads(r['payload'])['status']=='running'
                except (ValueError,KeyError,TypeError):running=False
                if running and self._valid(r):return r,None
                continue
            parents=self.m.rows("SELECT * FROM creation_attempts WHERE task=? AND model=? AND fp=? AND version=? AND status='passed' ORDER BY id DESC",(original,model,fp,CREATION_VERSION))
            for p in parents:
                if self.m.creation._valid(p):return None,(task,p)
        return None,None
    def eligible(self):
        model,fp=self._profile()
        return bool(fp and any(self._next(model,fp)))
    def _save(self,r,p,initial=False):
        # canonical sorts keys; preserve chronological arm order separately via explicit order.
        r['payload']=json.dumps(p,ensure_ascii=False,separators=(',',':'))
        r['receipt']=self._receipt(r)
        with self.m.db() as c:
            if initial:r['id']=c.execute('INSERT INTO engineering_transfers(task,model,fp,version,parent,parent_receipt,payload,receipt,created) VALUES(:task,:model,:fp,:version,:parent,:parent_receipt,:payload,:receipt,:created)',r).lastrowid
            else:c.execute('UPDATE engineering_transfers SET payload=?,receipt=? WHERE id=?',(r['payload'],r['receipt'],r['id']))
        return {'status':'transfer_'+p['status'],'transfer':r['id']}
    def advance(self):
        model,fp=self._profile()
        if not fp:return {'status':'model_fingerprint_unavailable'}
        r,new=self._next(model,fp)
        if not r and not new:return {'status':'transfer_no_work'}
        if new:
            task,parent=new;order=['direct','assisted'];random.SystemRandom().shuffle(order)
            r={'task':task,'model':model,'fp':fp,'version':VERSION,'parent':parent['id'],'parent_receipt':parent['receipt'],'created':time.time()}
            p={'status':'running','order':order,'arms':{},'seed':None,'results':None}
            return self._save(r,p,True)
        p=json.loads(r['payload']);parent=self._parent(r)
        if not parent:return {'status':'transfer_stale'}
        arm=p['order'][len(p['arms'])] if len(p['arms'])<2 else None
        if arm is None:
            p['seed']=random.SystemRandom().randrange(2**63-1)
            p['results']={k:measure(r['task'],a['source'],p['seed']) for k,a in p['arms'].items()}
            if self._profile()!=(model,fp) or not self._parent(r):p.update(status='stale',seed=None,results=None)
            else:p['status']='complete'
            return self._save(r,p)
        packet={'contract':TASKS[r['task']][1],'signature':'candidate(values)','input':'List of 0-64 integers, each -100 through 100','example':None if arm=='direct' else {'contract':TASKS[r['task']][0],'source':parent['source']}}
        try:
            raw=self.m.backend.structured_response(model,[{'role':'system','content':'Write a pure Python-subset algorithm. Only candidate(values), local integer variables, assignments, if/else, for item in values (not nested), return integer, integer arithmetic, comparisons and booleans. No calls, indexing, imports, attributes, while, files or network. Example, if supplied, is for a different task; adapt it. Return JSON with source.'},{'role':'user','content':canonical(packet)}],SCHEMA,num_predict=768)
        except Exception as exc:
            p['status']='failed';p['failure']=str(exc)[:300];return self._save(r,p)
        if self._profile()!=(model,fp) or not self._parent(r):p['status']='stale';return self._save(r,p)
        source=None;error=None
        try:
            if not isinstance(raw,str) or len(raw)>8000:raise ValueError('Invalid output length')
            obj=json.loads(raw)
            if not isinstance(obj,dict) or set(obj)!={'source'}:raise ValueError('Invalid candidate object')
            source=obj['source']
            if not isinstance(source,str) or len(source)>2400:source=None;raise ValueError('Invalid source')
            compile_algorithm(source)
        except (ValueError,TypeError,SyntaxError,RecursionError) as exc:error=str(exc)[:300]
        p['arms'][arm]={'source':source,'error':error}
        return self._save(r,p)
    def records(self,limit=12):
        rows=self.m.rows('SELECT * FROM engineering_transfers ORDER BY id DESC LIMIT ?',(limit,))
        for r in rows:
            r['verified']=self._valid(r)
            try:r['study']=json.loads(r.pop('payload'))
            except (ValueError,TypeError):r['study']=None
            if not r['verified'] and r['study']:r['study']['results']=None
        return rows
