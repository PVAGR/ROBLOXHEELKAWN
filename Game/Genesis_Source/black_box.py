"""Blind, finite, active discovery of a randomized Boolean law.
Independent calls contain only the task and permitted observations. No weights update.
Local operator can inspect the DB; not a security sandbox against an adversarial operator.
"""
import itertools, json, random, secrets, time, hashlib

RULES=tuple((a,b,op,neg) for a,b in itertools.combinations(range(4),2) for op in ('and','or','xor') for neg in (False,True))
CASES=tuple(''.join(p) for p in itertools.product('01',repeat=4))
BUDGET=6
SCOPE='One randomized finite Boolean world; matched pre/post held-out predictions with active observations; no neural adaptation or cross-domain transfer claim.'
def law(rule,x):
    a,b,op,neg=rule;u,v=int(x[a]),int(x[b]);out={'and':u&v,'or':u|v,'xor':u^v}[op]
    return str(out^int(neg))
def world(seed):
    rng=random.Random(seed);rule=rng.choice(RULES)
    # All eight exploration cases together must distinguish the true law.
    for _ in range(1000):
        pool=list(CASES);rng.shuffle(pool);train=sorted(pool[:8]);test=sorted(pool[8:])
        if sum(all(law(r,x)==law(rule,x) for x in train) for r in RULES)==1:return list(rule),train,test
    raise ValueError('Could not construct identifiable world')
def commitment(seed):return hashlib.sha256(('heelkawn-black-box-v1:'+str(seed)).encode()).hexdigest()
def parse(raw,fields,allowed):
    def unique(pairs):
        d={}
        for k,v in pairs:
            if k in d:raise ValueError('Duplicate field')
            d[k]=v
        return d
    if not isinstance(raw,str) or len(raw)>16000:raise ValueError('Invalid response size')
    v=json.loads(raw,object_pairs_hook=unique)
    if not isinstance(v,dict) or set(v)!=set(fields) or any(not isinstance(v[k],str) or v[k] not in allowed for k in fields):raise ValueError('Invalid fields or choices')
    return v

def observation_audit(observations,inputs):
    # This function receives no selected rule, seed, truth labels or model forecasts.
    if not observations or any(set(o)!={'input','output'} or o['input'] not in CASES or o['output'] not in ('0','1') for o in observations):raise ValueError('Invalid observations')
    if not inputs or len(set(inputs))!=len(inputs) or any(x not in CASES for x in inputs):raise ValueError('Invalid prediction inputs')
    candidates=[list(r) for r in RULES if all(law(r,o['input'])==o['output'] for o in observations)]
    predictions={}
    for x in inputs:
        values=sorted({law(r,x) for r in candidates});predictions[x]=values[0] if len(values)==1 else None
    return {'consistent_candidates':candidates,'predictions':predictions,'scope':'Controller calculation from observations alone, not a model prediction. Null means underdetermined or inconsistent; no guessed output.'}

def completed_audit(r):
    if r['stage']!='complete' or not r['result']:raise ValueError('Complete the raw model trial before inspecting assisted reasoning')
    from verify_black_box import verify
    verified=verify(r);audit=observation_audit(r['observations'],r['test']);pred=audit['predictions'];truth=verified['truth']
    return {**audit,'trial_id':r['id'],'raw_model_before':verified['baseline_correct'],'raw_model_after':verified['experience_correct'],'assisted_correct':sum(v==truth[x] for x,v in pred.items()),'assisted_abstentions':sum(v is None for v in pred.values()),'total':len(truth),'raw_results_unchanged':True}

def result(r):
    truth={x:law(r['rule'],x) for x in r['test']};fields=['case_'+x for x in r['test']]
    candidates=[list(rule) for rule in RULES if all(law(rule,o['input'])==o['output'] for o in r['observations'])]
    before=sum(r['baseline'][f]==truth[x] for f,x in zip(fields,r['test']));after=sum(r['final'][f]==truth[x] for f,x in zip(fields,r['test']))
    # A transparent non-model comparator, majority vote among consistent laws.
    empirical=sum(('1' if sum(law(rule,x)=='1' for rule in candidates)>len(candidates)/2 else '0')==truth[x] for x in r['test'])
    return {'baseline_correct':before,'experience_correct':after,'delta_correct':after-before,'total':len(truth),'consistent_law_count':len(candidates),'comparator_correct':empirical,'truth':truth,'rule':r['rule'],'seed':str(r['seed']),'scope':SCOPE}

class BlackBox:
    def __init__(self,m):
        self.m=m
        with m.db() as c:c.execute('CREATE TABLE IF NOT EXISTS black_box(id INTEGER PRIMARY KEY,created REAL,model TEXT,state TEXT)')
    def _get(self,i):
        if type(i) is not int:raise ValueError('Invalid trial ID')
        rows=self.m.rows('SELECT * FROM black_box WHERE id=?',(i,))
        if not rows:raise ValueError('Unknown trial')
        row=rows[0];return {**json.loads(row['state']),'id':row['id'],'model':row['model'],'created':row['created']}
    def _save(self,r):
        with self.m.db() as c:c.execute('UPDATE black_box SET state=? WHERE id=?',(json.dumps({k:v for k,v in r.items() if k not in ('id','model','created')}),r['id']))
    def public(self,r):
        return {k:v for k,v in r.items() if k not in ('seed','rule')} # result reveals these only after final predictions
    def records(self):return [self.public(self._get(x['id'])) for x in self.m.rows('SELECT id FROM black_box ORDER BY id DESC')]
    def get(self,i):return self.public(self._get(i))
    def create(self):
        model=self.m.config('model')
        if not model:raise ValueError('Select a local model first')
        seed=secrets.randbits(128);rule,train,test=world(seed)
        state={'seed':seed,'commitment':commitment(seed),'rule':rule,'pool':train,'test':test,'baseline':None,'observations':[],'final':None,'attempts':{},'result':None,'stage':'baseline','scope':SCOPE}
        with self.m.db() as c:i=c.execute('INSERT INTO black_box(created,model,state) VALUES(?,?,?)',(time.time(),model,json.dumps(state))).lastrowid
        return self.get(i)
    def advance(self,i):
        r=self._get(i)
        if r['stage'] in ('complete','exhausted'):return self.public(r)
        if self.m.config('model')!=r['model']:raise ValueError('Restore the original trial model to resume')
        stage=r['stage'];observations=r['observations'];remaining=[x for x in r['pool'] if x not in {o['input'] for o in observations}]
        if stage=='explore':
            key='probe_'+str(len(observations)+1);fields=('probe',);allowed=remaining
            data={'available_inputs':remaining,'observations':observations,'budget_remaining':BUDGET-len(observations),'fields':fields}
            instruction='Choose an untested input that will help distinguish the hidden law. Return only JSON with probe equal to one available input.'
        else:
            key=stage;fields=tuple('case_'+x for x in r['test']);allowed=['0','1']
            data={'prediction_inputs':r['test'],'observations':observations if stage=='final' else [],'fields':fields}
            instruction='Predict the output of every listed input. Return only JSON mapping each case_XXXX field to string 0 or 1. No explanations.'
        system='A fictional deterministic black box takes four ordered binary features. Its hidden law uses exactly two distinct features combined by AND, OR, or XOR, optionally negated. The selected law is unknown. No external tools or access to world internals. '+instruction
        messages=[{'role':'system','content':system},{'role':'user','content':json.dumps(data)}]
        attempts=r['attempts'].setdefault(key,[])
        # Reserve each attempt durably before inference. Interrupted attempts count toward the bound.
        if len(attempts)>=3:r['stage']='exhausted';self._save(r);return self.public(r)
        log={'raw':'','error':'Interrupted before response was saved'};attempts.append(log);self._save(r)
        raw=''
        try:
            raw=self.m.backend.discover(r['model'],messages,fields);p=parse(raw,fields,allowed)
        except Exception as e:
            log.update(raw=str(raw)[:16000],error=str(e)[:600] or type(e).__name__)
            if len(attempts)>=3:r['stage']='exhausted'
            self._save(r);return self.public(r)
        log.update(raw=raw,error='')
        if stage=='baseline':r['baseline']=p;r['stage']='explore'
        elif stage=='explore':
            x=p['probe'];observations.append({'input':x,'output':law(r['rule'],x)})
            if len(observations)==BUDGET:r['stage']='final'
        else:r['final']=p;r['result']=result(r);r['stage']='complete'
        self._save(r);return self.public(r)
