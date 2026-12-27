"""Bounded algorithm creation: interpret a deliberately small Python subset, never exec.
Controller contracts and independent oracles; no production writes or automatic promotion.
"""
import ast,itertools,json,random,time,re
from engineering import BIN,CMP,bounded
from discernment import canonical,digest

VERSION='creation-v1'
SCOPE='Pure sequence algorithms; finite exhaustive and sampled tests, not general correctness or live source replacement.'
CONTRACTS={
 'positive_runs':'Return the number of contiguous runs of strictly positive integers in values. Empty input returns 0.',
 'initial_stock':'Return the smallest nonnegative initial inventory needed so that every running sum of the signed changes in values stays nonnegative. Empty input returns 0.',
}
SCHEMA={'type':'object','properties':{'source':{'type':'string'}},'required':['source'],'additionalProperties':False}

def oracle(task,values):
    if task=='positive_runs':return sum(x>0 and (i==0 or values[i-1]<=0) for i,x in enumerate(values))
    if task=='initial_stock':return max(0,-min(itertools.accumulate(values),default=0))
    raise ValueError('Unknown contract')

def compile_algorithm(source):
    if not isinstance(source,str) or not 1<=len(source)<=2400:raise ValueError('Invalid source length')
    tree=ast.parse(source)
    if len(list(ast.walk(tree)))>180 or len(tree.body)!=1 or type(tree.body[0]) is not ast.FunctionDef:raise ValueError('One bounded function required')
    f=tree.body[0];a=f.args
    if f.name!='candidate' or f.decorator_list or f.returns or getattr(f,'type_params',[]) or a.posonlyargs or a.kwonlyargs or a.vararg or a.kwarg or a.defaults or a.kw_defaults or len(a.args)!=1 or a.args[0].arg!='values' or a.args[0].annotation:raise ValueError('Use candidate(values)')
    names=set()
    def local(n):
        if type(n) is not ast.Name or not re.fullmatch('[a-z][a-z0-9_]{0,23}',n.id) or n.id=='values':raise ValueError('Invalid local variable')
        names.add(n.id)
    def expr(n):
        t=type(n)
        if t is ast.Constant:bounded(n.value)
        elif t is ast.Name:local(n)
        elif t is ast.BinOp and type(n.op) in BIN:expr(n.left);expr(n.right)
        elif t is ast.UnaryOp and type(n.op) in (ast.Not,ast.USub,ast.UAdd):expr(n.operand)
        elif t is ast.Compare and all(type(x) in CMP for x in n.ops):
            expr(n.left)
            for x in n.comparators:expr(x)
        elif t is ast.BoolOp and type(n.op) in (ast.And,ast.Or):
            for x in n.values:expr(x)
        elif t is ast.IfExp:expr(n.test);expr(n.body);expr(n.orelse)
        else:raise ValueError('Unsupported expression: '+t.__name__)
    def block(body,loop=False):
        for n in body:
            t=type(n)
            if t is ast.Assign and len(n.targets)==1:local(n.targets[0]);expr(n.value)
            elif t is ast.AugAssign and type(n.op) in BIN:local(n.target);expr(n.value)
            elif t is ast.If:expr(n.test);block(n.body,loop);block(n.orelse,loop)
            elif t is ast.For and not loop and not n.orelse and type(n.iter) is ast.Name and n.iter.id=='values':local(n.target);block(n.body,True)
            elif t is ast.Return and n.value is not None:expr(n.value)
            else:raise ValueError('Unsupported statement: '+t.__name__)
    block(f.body)
    if len(names)>16:raise ValueError('Too many local variables')
    def run(values):
        if not isinstance(values,(list,tuple)) or len(values)>64 or any(type(x) is not int or abs(x)>100 for x in values):raise ValueError('Invalid sequence')
        env={};fuel=8192
        def burn():
            nonlocal fuel
            fuel-=1
            if fuel<0:raise ValueError('Execution budget exceeded')
        def get(n):
            if n.id not in env:raise ValueError('Uninitialized local')
            return env[n.id]
        def ev(n):
            burn();t=type(n)
            if t is ast.Constant:return n.value
            if t is ast.Name:return get(n)
            if t is ast.BinOp:return bounded(BIN[type(n.op)](ev(n.left),ev(n.right)))
            if t is ast.UnaryOp:
                v=ev(n.operand);return bounded(not v if type(n.op) is ast.Not else -v if type(n.op) is ast.USub else +v)
            if t is ast.IfExp:return ev(n.body if ev(n.test) else n.orelse)
            if t is ast.Compare:
                left=ev(n.left)
                for op,r in zip(n.ops,n.comparators):
                    right=ev(r)
                    if not CMP[type(op)](left,right):return False
                    left=right
                return True
            if t is ast.BoolOp:
                v=ev(n.values[0])
                for child in n.values[1:]:
                    if type(n.op) is ast.And and not v or type(n.op) is ast.Or and v:return v
                    v=ev(child)
                return v
            raise ValueError('Unsupported expression')
        def execute(body):
            for n in body:
                burn();t=type(n)
                if t is ast.Assign:env[n.targets[0].id]=bounded(ev(n.value))
                elif t is ast.AugAssign:env[n.target.id]=bounded(BIN[type(n.op)](get(n.target),ev(n.value)))
                elif t is ast.Return:return True,bounded(ev(n.value))
                elif t is ast.If:
                    done,v=execute(n.body if ev(n.test) else n.orelse)
                    if done:return done,v
                elif t is ast.For:
                    for item in values:
                        burn();env[n.target.id]=item;done,v=execute(n.body)
                        if done:return done,v
                else:raise ValueError('Unsupported statement')
            return False,None
        done,result=execute(f.body)
        if not done or type(result) is not int:raise ValueError('Integer return required')
        return result
    return run

def measure(task,source,seed):
    run=compile_algorithm(source);rng=random.Random(seed)
    groups=[('exhaustive',[v for n in range(6) for v in itertools.product((-1,0,1),repeat=n)]),('sampled',[tuple(rng.randint(-100,100) for _ in range(rng.randint(6,64))) for _ in range(64)])]
    results=[];failures=[]
    for name,cases in groups:
        correct=0
        for v in cases:
            expected=oracle(task,v)
            try:observed=run(v)
            except (ValueError,ArithmeticError) as exc:observed={'error':str(exc)}
            if type(observed) is int and observed==expected:correct+=1
            elif len(failures)<6:failures.append({'group':name,'values':list(v),'expected':expected,'observed':observed})
        results.append({'group':name,'correct':correct,'total':len(cases)})
    return {'groups':results,'passed':all(g['correct']==g['total'] for g in results),'counterexamples':failures,'scope':SCOPE}

class Creation:
    def __init__(self,m):
        self.m=m
        with m.db() as c:c.execute('''CREATE TABLE IF NOT EXISTS creation_attempts(id INTEGER PRIMARY KEY,task TEXT NOT NULL,model TEXT NOT NULL,fp TEXT NOT NULL,version TEXT NOT NULL,attempt INTEGER NOT NULL,parent INTEGER,seed INTEGER NOT NULL,status TEXT NOT NULL,source TEXT,result TEXT,error TEXT,receipt TEXT,created REAL NOT NULL,UNIQUE(task,model,fp,version,attempt))''')
    def _profile(self):
        model=self.m.config('model');fp=self.m.adaptive.fingerprint(model) if model else None
        return model,fp
    def _next(self,model,fp):
        for task in CONTRACTS:
            rows=self.m.rows('SELECT * FROM creation_attempts WHERE task=? AND model=? AND fp=? AND version=? ORDER BY attempt DESC',(task,model,fp,VERSION))
            if not rows:return task,1,None
            r=rows[0]
            if r['status']=='staged':return task,r['attempt'],r
            if r['attempt']==1 and r['status'] in ('failed','rejected') and self._valid(r):return task,2,r
        return None
    def eligible(self):
        if not hasattr(self.m.backend,'structured_response'):return False
        model,fp=self._profile()
        return bool(fp and self._next(model,fp))
    def _receipt(self,r):
        return digest([r[k] for k in ('id','task','model','fp','version','attempt','parent','seed','status','source','result','error')])
    def _valid(self,r):
        try:
            if r['version']!=VERSION or r['receipt']!=self._receipt(r):return False
            if r['status'] in ('passed','failed'):
                result=measure(r['task'],r['source'],r['seed']);return canonical(result)==r['result'] and result['passed']==(r['status']=='passed')
            if r['status']=='staged':compile_algorithm(r['source'])
            return True
        except (ValueError,TypeError,KeyError,SyntaxError,RecursionError):return False
    def records(self,limit=12):
        rows=self.m.rows('SELECT * FROM creation_attempts ORDER BY id DESC LIMIT ?',(limit,))
        for r in rows:
            r['verified']=self._valid(r)
            if r['result']:
                try:r['result']=json.loads(r['result'])
                except (ValueError,TypeError):r['result']=None;r['verified']=False
        return rows
    def _save(self,r,status,source=None,result=None,error=None):
        r.update(status=status,source=source,result=canonical(result) if result is not None else None,error=error)
        r['receipt']=self._receipt(r)
        with self.m.db() as c:c.execute('UPDATE creation_attempts SET status=?,source=?,result=?,error=?,receipt=? WHERE id=?',(status,source,r['result'],error,r['receipt'],r['id']))
        return {'status':'creation_'+status,'candidate':r['id'],'measurement':result}
    def advance(self):
        model,fp=self._profile()
        if not fp:return {'status':'model_fingerprint_unavailable'}
        next_=self._next(model,fp)
        if not next_:return {'status':'creation_no_work'}
        task,attempt,parent=next_
        if parent and parent['status']=='staged':
            if not self._valid(parent):
                with self.m.db() as c:c.execute("UPDATE creation_attempts SET status='stale',error='Candidate receipt invalid' WHERE id=?",(parent['id'],))
                return {'status':'creation_stale','candidate':parent['id']}
            result=measure(task,parent['source'],parent['seed'])
            if self._profile()!=(model,fp):return self._save(parent,'stale',source=parent['source'],error='Model changed')
            return self._save(parent,'passed' if result['passed'] else 'failed',source=parent['source'],result=result)
        packet={'contract':CONTRACTS[task],'signature':'candidate(values)','input':'List of 0-64 integers, each -100 through 100','revision':None if parent is None else {'source':parent['source'],'result':json.loads(parent['result']) if parent['result'] else None,'error':parent['error']}}
        source=None;error=None
        try:
            raw=self.m.backend.structured_response(model,[{'role':'system','content':'Write a pure Python-subset algorithm. Only candidate(values), local integer variables, assignments, if/else, for item in values (not nested), return integer, integer arithmetic, comparisons and booleans. No calls, indexing, imports, attributes, while, files, network or external access. Return JSON with source. Do not claim installation.'},{'role':'user','content':canonical(packet)}],SCHEMA,num_predict=768)
            if not isinstance(raw,str) or len(raw)>8000:raise ValueError('Invalid output length')
            obj=json.loads(raw)
            if not isinstance(obj,dict) or set(obj)!={'source'}:raise ValueError('Invalid candidate object')
            source=obj['source'] if isinstance(obj['source'],str) else None
            compile_algorithm(source)
        except Exception as exc:error=str(exc)[:300]
        status='stale' if self._profile()!=(model,fp) else 'rejected' if error else 'staged'
        # Allocate the sampled evaluation seed only after candidate generation.
        seed=random.SystemRandom().randrange(2**63-1)
        r={'task':task,'model':model,'fp':fp,'version':VERSION,'attempt':attempt,'parent':parent['id'] if parent else None,'seed':seed,'status':status,'source':source[:2400] if source else None,'result':None,'error':error,'created':time.time()}
        with self.m.db() as c:
            r['id']=c.execute('INSERT INTO creation_attempts(task,model,fp,version,attempt,parent,seed,status,source,result,error,created) VALUES(:task,:model,:fp,:version,:attempt,:parent,:seed,:status,:source,:result,:error,:created)',r).lastrowid
            c.execute('UPDATE creation_attempts SET receipt=? WHERE id=?',(self._receipt(r),r['id']))
        return {'status':'creation_'+status,'candidate':r['id']}
