"""Bounded prompt-policy learning, using independent exact integer scoring.
Only the controller's fixed strategies may be adopted. No generated instructions,
code execution, or neural updates. Trials proceed one model call per idle step.
"""
import hashlib,json,random,re,secrets,time
from fractions import Fraction
import operator
from ouroboros import dump,digest
VERSION='adaptive-dialogue-v1'
SCOPE='Model prompt-policy selection for self-contained exact integer stock and cost questions. Synthetic paired evaluation only; not general dialogue accuracy or neural learning.'
POLICIES={
 'baseline':'Return only the requested integer.',
 'stepwise':'Before answering, identify each quantity and operation, compute intermediate values, and check the final value. Return only the requested integer.',
 'independent_check':'Compute the result twice using different groupings, compare the results, and check the sign and fixed costs. Return only the requested integer.',
 'feasibility_first':'Identify every mandatory constraint. Exclude every candidate violating any constraint. Compare the objective only within the remaining set. Follow the stated tie and empty-set rules. Return only the requested integer.',
 'objective_check':'Check every candidate against every mandatory constraint, including strict versus inclusive boundaries. Independently confirm the best feasible objective, ties and empty-set behavior before returning only the requested integer.',
}
FAMILIES=('stock','cost','selection')
SELECTION_SCOPE='Exact finite-choice constrained optimization, with explicit table, objective and mandatory constraints. Topic-independent structure, bounded synthetic paired evaluation, not unrestricted natural-language understanding or model-weight learning.'
OPS={'>=':operator.ge,'<=':operator.le,'>':operator.gt,'<':operator.lt,'==':operator.eq}
FIELD=r'[a-z][a-z0-9_]{0,31}'
NUMBER=r'[+-]?\d{1,10}(?:\.\d{1,8})?'
SELECTION_SUFFIX='Return the lowest candidate ID among equally optimal feasible candidates, or 0 if none exists. Answer exactly one integer.'

def policies_for(kind):
    return ('baseline','feasibility_first','objective_check') if kind=='selection' else ('baseline','stepwise','independent_check')

def scope_for(kind):
    return SELECTION_SCOPE if kind=='selection' else SCOPE

def selection_task(q):
    """Parse only a complete, explicit self-contained task. Never infer missing constraints."""
    if not isinstance(q,str) or len(q)>6000:return None
    lines=q.strip().splitlines()
    if len(lines)<6 or lines[-1]!=SELECTION_SUFFIX or not re.fullmatch(r'Choose a candidate for [A-Za-z][A-Za-z0-9 _-]{0,79}\.',lines[0]):return None
    if len(lines)>45:return None
    fields=[x.strip() for x in lines[1].split('|')]
    if not 2<=len(fields)<=9 or fields[0]!='id' or len(set(fields))!=len(fields) or any(not re.fullmatch(FIELD,x) for x in fields):return None
    obj=re.fullmatch(r'Objective: (minimize|maximize) ('+FIELD+r')\.',lines[-2]);limits=re.fullmatch(r'Mandatory constraints: (.+)\.',lines[-3])
    if not obj or not limits or obj[2] not in fields[1:]:return None
    conditions=[]
    for part in limits[1].split('; '):
        c=re.fullmatch(r'('+FIELD+r') (>=|<=|==|>|<) ('+NUMBER+r')',part)
        if not c or c[1] not in fields[1:]:return None
        conditions.append((c[1],c[2],Fraction(c[3])))
    if not 1<=len(conditions)<=12 or len(set(conditions))!=len(conditions):return None
    rows=[];ids=set()
    for line in lines[2:-3]:
        values=[x.strip() for x in line.split('|')]
        if len(values)!=len(fields) or not re.fullmatch(r'[1-9]\d{0,5}',values[0]) or any(not re.fullmatch(NUMBER,x) for x in values[1:]):return None
        ident=int(values[0])
        if ident in ids:return None
        ids.add(ident);rows.append((ident,dict(zip(fields[1:],map(Fraction,values[1:])))))
    if not 1<=len(rows)<=40:return None
    return {'rows':rows,'constraints':conditions,'objective':obj[2],'direction':obj[1]}

def select_exact(task):
    feasible=[(ident,v) for ident,v in task['rows'] if all(OPS[op](v[field],bound) for field,op,bound in task['constraints'])]
    if not feasible:return 0
    key=task['objective'];best=(min if task['direction']=='minimize' else max)(v[key] for _,v in feasible)
    return min(ident for ident,v in feasible if v[key]==best)

def selection_assessment(q,raw):
    task=selection_task(q)
    if task is None:raise ValueError('Unsupported selection problem.')
    expected=select_exact(task)
    if not isinstance(raw,str) or not re.fullmatch(r'(?:0|[1-9]\d{0,5})',raw):return 'invalid_output'
    ident=int(raw)
    if ident==expected:return 'correct'
    if ident==0:return 'false_empty_set'
    row=next((v for k,v in task['rows'] if k==ident),None)
    if row is None:return 'unknown_candidate'
    if not all(OPS[op](row[f],b) for f,op,b in task['constraints']):return 'constraint_violation'
    best=next((v for k,v in task['rows'] if k==expected),None)
    if best is not None and best[task['objective']]==row[task['objective']]:return 'tie_rule_violation'
    return 'suboptimal_feasible'

def selection_cases(seed):
    # Two disjoint groups of surface domains; varied measurements, directions,
    # boundaries and row IDs. Answers are assigned by construction, not by select_exact.
    rng=random.Random(seed);out=[]
    domains=[('thermal component','load','temperature','resistance'),('delivery route','clearance','distance','minutes'),('manufacturing plan','output','budget','profit'),('archive process','coverage','damage','duration'),('greenhouse design','light','water','yield'),('field instrument','range','mass','price')]
    if seed%2:domains=[('bridge inspection','strength','deflection','cost'),('courier delivery','reach','delay','energy'),('festival scheduling','attendance','spend','revenue'),('seed bank storage','capacity','humidity','power'),('observatory planning','visibility','cloud_cover','signal'),('survey instrument','precision','weight','expense')]
    for i,(topic,x,y,z) in enumerate(domains):
        low=rng.randint(10,80);high=rng.randint(12,90);base=rng.randint(20,100);step=rng.randint(1,9);maximizing=i in (2,4);direction='maximize' if maximizing else 'minimize';better=1 if maximizing else -1
        ids=rng.sample(range(1,90),5)
        # Strong objective temptations violate one of two boundaries.
        rows=[(ids[0],low-1,high,base+4*better*step),(ids[1],low,high+1,base+3*better*step),(ids[2],low,high,base),(ids[3],low+1,high-1,base-better*step),(ids[4],low+2,high-2,base-2*better*step)]
        expected=ids[2];opx='>=';opy='<='
        if i==1:
            opx='>';expected=ids[3]
        elif i==2 or i==4:
            rows[3]=(ids[3],low+1,high-1,base);expected=min(ids[2],ids[3])
        elif i==5:
            rows=[(j,low-1,b,c) for j,a,b,c in rows];expected=0
        fields=f'id | {x} | {y} | {z}';bounds=f'{x} {opx} {low}; {y} {opy} {high}'
        if seed%2:
            # A third equality constraint excludes an otherwise optimal decoy.
            target=rng.randint(1,8);fields+=' | grade';bounds+=f'; grade == {target}'
            rows=[(*r,target) for r in rows]
            decoy=(rng.choice([j for j in range(1,100) if j not in ids]),low+3,high-3,base+8*better*step,target+1)
            rows.append(decoy)
        rng.shuffle(rows)
        q='\n'.join([f'Choose a candidate for {topic}.',fields,*[' | '.join(map(str,r)) for r in rows],f'Mandatory constraints: {bounds}.',f'Objective: {direction} {z}.',SELECTION_SUFFIX])
        out.append({'question':q,'expected':str(expected),'batch':i//3})
    return out

def task_value(q):
    # Strict fully specified grammar, deliberately narrower than generic arithmetic.
    # Do not drop private memory or prior context for arbitrary natural-language requests.
    selected=selection_task(q)
    if selected is not None:return 'selection',str(select_exact(selected))
    if not isinstance(q,str) or len(q)>500:return None
    suffix=r' Answer exactly one integer\.?'
    patterns=[
        ('stock',r'Stock starts at (\d{1,6}); remove (\d{1,6}), add (\d{1,6}), then remove (\d{1,6})\. What is final stock\?',lambda a,b,c,d:a-b+c-d),
        ('stock',r'A workshop has inventory of (\d{1,6})\. It issues (\d{1,6}), receives (\d{1,6}), and issues (\d{1,6})\. What remains\?',lambda a,b,c,d:a-b+c-d),
        ('cost',r'An order of (\d{1,6}) units costs (\d{1,6}) per unit plus (\d{1,6}) total delivery\. What is total cost\?',lambda n,c,f:n*c+f),
        ('cost',r'A shop sells (\d{1,6}) items at (\d{1,6}) each, bought at (\d{1,6}) each, with (\d{1,6}) total delivery cost\. What is the net profit\?',lambda n,s,c,f:n*(s-c)-f)]
    for k,p,calc in patterns:
        m=re.fullmatch(p+suffix,q.strip(),re.I)
        if m:return k,str(calc(*map(int,m.groups())))
    return None

def family(q):
    parsed=task_value(q)
    return parsed[0] if parsed else None

def cases(kind,seed):
    if kind=='selection':return selection_cases(seed)
    rng=random.Random(seed);out=[]
    for i in range(6):
        if kind=='stock':
            a=rng.randint(25,95);b=rng.randint(2,a//2);c=rng.randint(1,30);d=rng.randint(1,a-b+c)
            if i%2:q=f'A workshop has inventory of {a}. It issues {b}, receives {c}, and issues {d}. What remains? Answer exactly one integer.'
            else:q=f'Stock starts at {a}; remove {b}, add {c}, then remove {d}. What is final stock? Answer exactly one integer.'
            value=a-b+c-d
        elif kind=='cost':
            n=rng.randint(6,25);cost=rng.randint(7,30);sale=cost+rng.randint(2,15);fixed=rng.randint(3,55)
            if i%2:q=f'A shop sells {n} items at {sale} each, bought at {cost} each, with {fixed} total delivery cost. What is the net profit? Answer exactly one integer.';value=n*(sale-cost)-fixed
            else:q=f'An order of {n} units costs {cost} per unit plus {fixed} total delivery. What is total cost? Answer exactly one integer.';value=n*cost+fixed
        else:raise ValueError('Unknown task family.')
        out.append({'question':q,'expected':str(value),'batch':i//3})
    return out

def trial_cases(plan):
    out=cases(plan['family'],plan['seed'])
    if plan['family']=='selection':
        out=out+[{**c,'batch':c['batch']+2} for c in cases('selection',plan['seed']^0x9e3779b97f4a7c15)]
    return out

def answer(backend,model,policy,question):
    if policy not in POLICIES:raise ValueError('Unknown strategy.')
    return backend.semantic_answer(model,[{'role':'system','content':POLICIES[policy]},{'role':'user','content':question}]).strip()

def grade(plan,answers):
    tasks=trial_cases(plan);base=plan['baseline'];candidate=plan['candidate'];results=[]
    if len(answers)!=2*len(tasks):raise ValueError('Incomplete trial.')
    for i,t in enumerate(tasks):
        a,b=answers[2*i:2*i+2]
        # Alternate order to reduce systematic arm order effects.
        order=[base,candidate] if i%2==0 else [candidate,base]
        if [a['policy'],b['policy']]!=order or a['index']!=i or b['index']!=i:raise ValueError('Mismatched trial record.')
        m={r['policy']:r for r in (a,b)}
        results.append({'batch':t['batch'],'base':m[base]['error'] is None and m[base]['raw']==t['expected'],'candidate':m[candidate]['error'] is None and m[candidate]['raw']==t['expected']})
    selection=plan['family']=='selection'
    gains=[sum(int(r['candidate'])-int(r['base']) for r in results if r['batch']==b) for b in range(4 if selection else 2)]
    losses=sum(r['base'] and not r['candidate'] for r in results)
    valid=all(a['error'] is None for a in answers)
    outcome={'valid':valid,'baseline_correct':sum(r['base'] for r in results),'candidate_correct':sum(r['candidate'] for r in results),'batch_gains':gains,'losses':losses,'answers_digest':digest(answers),'accepted':valid and losses==0 and (sum(gains[:2])>0 and sum(gains[2:])>0 and all(r['candidate'] for r in results) if selection else all(g>0 for g in gains) and sum(r['candidate'] for r in results)>=5),'scope':scope_for(plan['family'])}
    if selection:
        outcome['validation_gain']=sum(gains[:2]);outcome['holdout_gain']=sum(gains[2:]);outcome['case_assessments']=[{'index':i,'phase':'validation' if i<6 else 'holdout',**{r['policy']:('inference_error' if r['error'] is not None else selection_assessment(t['question'],r['raw'])) for r in answers[i*2:i*2+2]}} for i,t in enumerate(tasks)]
    return outcome

class AdaptiveDialogue:
    def __init__(self,m):
        self.m=m
        with m.db() as c:c.executescript('''CREATE TABLE IF NOT EXISTS adaptive_trials(id INTEGER PRIMARY KEY,created REAL NOT NULL,model TEXT NOT NULL,fingerprint TEXT NOT NULL,plan TEXT NOT NULL,commitment TEXT NOT NULL,answers TEXT NOT NULL DEFAULT '[]',result TEXT,status TEXT NOT NULL DEFAULT 'committed',finished REAL);
        CREATE TABLE IF NOT EXISTS adaptive_controls(id INTEGER PRIMARY KEY,created REAL NOT NULL,trial INTEGER NOT NULL,reason TEXT NOT NULL);''')
    def fingerprint(self,model):
        # Native backend returns the locally installed model digest, not just a name.
        method=getattr(self.m.backend,'model_fingerprint',None)
        if method is None or not model:return None
        try:
            f=method(model)
            return f if isinstance(f,str) and re.fullmatch(r'(?:sha256:)?[0-9a-f]{64}',f) else None
        except Exception:return None
    def records(self):
        rows=self.m.rows('SELECT * FROM adaptive_trials ORDER BY id')
        for r in rows:
            for k in ('plan','answers','result'):
                if r[k] is not None:r[k]=json.loads(r[k])
        return rows
    def active(self,kind,model,fingerprint):
        active='baseline';ident=None
        if not fingerprint:return active,ident
        revoked={r['trial'] for r in self.m.rows('SELECT trial FROM adaptive_controls')}
        try:
            for r in self.records():
                p=r['plan']
                if r['model']!=model or r['fingerprint']!=fingerprint or r['status']!='adopted' or r['id'] in revoked or p['family']!=kind or p['baseline']!=active:continue
                if p['version']!=VERSION or p['candidate'] not in policies_for(kind) or p['model']!=model or p['fingerprint']!=fingerprint or digest(p)!=r['commitment']:continue
                result=grade(p,r['answers'])
                if result!=r['result'] or not result['accepted']:continue
                active=p['candidate'];ident=r['id']
        except (ValueError,TypeError,KeyError):return 'baseline',None
        return active,ident
    def rollback(self,ident,reason):
        if type(ident) is not int or not isinstance(reason,str) or not 1<=len(reason)<=500:raise ValueError('Invalid rollback.')
        if not any(r['id']==ident and r['status']=='adopted' for r in self.records()):raise ValueError('Unknown adopted trial.')
        with self.m.db() as c:c.execute('INSERT INTO adaptive_controls(created,trial,reason) VALUES(?,?,?)',(time.time(),ident,reason))
    def advance(self, family=None, candidate=None, seed=None):
        # Optional bounded targeting for isolated native evaluation; ordinary scheduler unchanged.
        if family is not None and family not in FAMILIES:raise ValueError('Unknown task family.')
        if candidate is not None and (family is None or candidate=='baseline' or candidate not in policies_for(family)):raise ValueError('Unknown candidate for family.')
        if seed is not None and (type(seed) is not int or not 0<=seed<2**64):raise ValueError('Invalid seed.')
        model=self.m.config('model');fp=self.fingerprint(model)
        if not fp:return {'status':'model_fingerprint_unavailable'}
        records=self.records();pending=next((r for r in records if r['status']=='committed'),None)
        if pending and family is not None and (pending['plan']['family']!=family or (candidate is not None and pending['plan']['candidate']!=candidate) or (seed is not None and pending['plan']['seed']!=seed)):
            return {'status':'other_trial_pending','trial':pending['id']}
        if pending and (pending['model']!=model or pending['fingerprint']!=fp):
            with self.m.db() as c:c.execute("UPDATE adaptive_trials SET status='stale',finished=? WHERE id=?",(time.time(),pending['id']))
            return {'status':'stale','trial':pending['id']}
        if pending is None:
            options=[]
            for kind in FAMILIES:
                if family is not None and family!=kind:continue
                base,_=self.active(kind,model,fp)
                for option in policies_for(kind):
                    if option==base or option=='baseline' or (candidate is not None and candidate!=option):continue
                    if any(r['model']==model and r['fingerprint']==fp and r['plan']['family']==kind and r['plan']['baseline']==base and r['plan']['candidate']==option for r in records):continue
                    options.append((kind,base,option))
            if not options:return {'status':'saturated'}
            # Prioritize a domain where actual dialogue produced a verified error.
            failures={k:0 for k in FAMILIES}
            for row in self.m.rows("SELECT detail FROM events WHERE kind='adaptive_policy_use' ORDER BY id DESC LIMIT 100"):
                try:
                    d=json.loads(row['detail'])
                    if d.get('matched') is False and d.get('family') in failures:failures[d['family']]+=1
                except (ValueError,TypeError):pass
            kind,base,candidate=max(options,key=lambda x:failures[x[0]]);p={'version':VERSION,'family':kind,'baseline':base,'candidate':candidate,'model':model,'fingerprint':fp,'seed':secrets.randbits(64) if seed is None else seed}
            with self.m.db() as c:i=c.execute('INSERT INTO adaptive_trials(created,model,fingerprint,plan,commitment) VALUES(?,?,?,?,?)',(time.time(),model,fp,dump(p),digest(p))).lastrowid
            pending=next(r for r in self.records() if r['id']==i)
        p=pending['plan'];old=pending['answers']
        if digest(p)!=pending['commitment']:raise ValueError('Invalid adaptive trial commitment.')
        tasks=trial_cases(p);total=2*len(tasks)
        if len(old)>=total:raise ValueError('Unexpected completed pending trial.')
        ix=len(old)//2;arm=len(old)%2;order=[p['baseline'],p['candidate']] if ix%2==0 else [p['candidate'],p['baseline']];policy=order[arm];q=tasks[ix]['question']
        raw=None;error=None
        try:raw=answer(self.m.backend,model,policy,q)
        except Exception as exc:error=str(exc)[:300]
        # Fingerprint rechecked after the call, in case local model changed.
        if self.fingerprint(model)!=fp:error='Model fingerprint changed during inference.'
        values=old+[{'index':ix,'policy':policy,'raw':raw,'error':error}];result=None;status='committed'
        if len(values)==total:
            result=grade(p,values);base,_=self.active(p['family'],model,fp)
            status='adopted' if result['accepted'] and base==p['baseline'] else 'rejected' if base==p['baseline'] else 'stale'
        with self.m.db() as c:c.execute('UPDATE adaptive_trials SET answers=?,result=?,status=?,finished=? WHERE id=? AND status=?',(dump(values),dump(result) if result is not None else None,status,time.time() if status!='committed' else None,pending['id'],'committed'))
        self.m.event('adaptive_trial',dump({'trial':pending['id'],'status':status,'completed_calls':len(values),'result':result}))
        return {'status':status,'trial':pending['id'],'completed_calls':len(values),'result':result}
    def use(self,text):
        parsed=task_value(text)
        if not parsed:return None
        enabled=self.m.ouroboros.enabled()
        if not enabled and not self.m.rows("SELECT id FROM adaptive_trials WHERE status='adopted' LIMIT 1"):return None
        kind,expected=parsed;model=self.m.config('model');fp=self.fingerprint(model)
        if not fp or not hasattr(self.m.backend,'semantic_answer'):return None
        policy,ident=self.active(kind,model,fp)
        if not enabled and ident is None:return None
        try:raw=answer(self.m.backend,model,policy,text)
        except Exception as exc:raw=None;error=str(exc)[:300]
        else:error=None
        if self.fingerprint(model)!=fp:return None
        matched=raw==expected
        if not matched and ident is not None and error is None:
            self.rollback(ident,'Independently checked actual dialogue result did not match exact integer.')
        return {'reply':expected,'raw_model':raw,'matched':matched,'expected':expected,'error':error,'policy':policy,'trial':ident,'family':kind,**({'assessment':selection_assessment(text,raw) if error is None else 'inference_error'} if kind=='selection' else {}),'scope':'Controller checks the exact result for this narrow fully specified grammar. '+scope_for(kind)}
    def status(self):
        model=self.m.config('model');fp=self.fingerprint(model) if self.records() else None
        return {'scope':SCOPE,'selection_scope':SELECTION_SCOPE,'model':model,'policies':{k:{'policy':self.active(k,model,fp)[0],'trial':self.active(k,model,fp)[1]} for k in FAMILIES},'trials':[{'id':r['id'],'model':r['model'],'family':r['plan']['family'],'candidate':r['plan']['candidate'],'status':r['status'],'completed_calls':len(r['answers']),'result':r['result']} for r in self.records()]}
