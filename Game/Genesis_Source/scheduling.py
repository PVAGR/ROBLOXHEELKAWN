"""Second bounded experimental domain: single-machine weighted tardiness.
Search a developer-defined compositional policy space, evaluate on unseen cases,
retain only reproducible improvements. No generated code or real-world actions.
"""
import itertools
import json
import random
import re
import time

VERSION = 'scheduling-v1'
SCOPE = 'Synthetic single-machine scheduling: all jobs available at time zero, no interruption or setup costs. No real-world productivity claim.'
OBJECTIVE = 'Minimize total weighted tardiness; each job contributes weight * max(0, completion - deadline).'
POLICIES = ('fifo',) + tuple(f'{a}:{b}:{c}' for a,b,c in itertools.product(range(3), repeat=3) if (a,b,c)!=(0,0,0))
EDD = '0:1:0'


def relevant(text):
    tokens=set(re.findall(r'[a-z]+',text.lower()))
    return bool(tokens & {'schedule','scheduling','scheduler','jobs','job','tasks','task'} and tokens & {'deadline','deadlines','tardiness','lateness','duration','durations','queue','weighted','sequencing'})


def validate(case):
    if not isinstance(case,dict) or set(case)!={'jobs'} or not isinstance(case['jobs'],list) or not 1<=len(case['jobs'])<=9:
        raise ValueError('Expected 1 to 9 jobs')
    for j in case['jobs']:
        if not isinstance(j,dict) or set(j)!={'duration','deadline','weight'} or any(type(v) is not int for v in j.values()):
            raise ValueError('Expected integer duration, deadline and weight')
        if not (1<=j['duration']<=30 and 0<=j['deadline']<=270 and 1<=j['weight']<=20): raise ValueError('Job values out of bounds')
    return case['jobs']


def cases(seed,count):
    rng=random.Random(seed); out=[]
    for _ in range(count):
        jobs=[{'duration':rng.randint(1,12),'deadline':rng.randint(4,45),'weight':rng.randint(1,10)} for _ in range(rng.randint(4,8))]
        out.append({'jobs':jobs})
    return out


def evaluate(case,policy):
    jobs=validate(case)
    if policy not in POLICIES: raise ValueError('Unknown scheduling policy')
    if policy=='fifo': order=list(range(len(jobs)))
    else:
        a,b,c=map(int,policy.split(':'))
        order=sorted(range(len(jobs)),key=lambda i:(a*jobs[i]['duration']+b*jobs[i]['deadline']-c*jobs[i]['weight'],i))
    t=0; total=0; completions=[]
    for i in order:
        j=jobs[i]; t+=j['duration']; cost=j['weight']*max(0,t-j['deadline']); total+=cost
        completions.append({'job':i,'completion':t,'weighted_tardiness':cost})
    return {'order':order,'completions':completions,'weighted_tardiness':total}


def optimal_cost(case):
    """Exact subset DP: choose last job in each subset. <=512 states."""
    jobs=validate(case); n=len(jobs); size=1<<n; elapsed=[0]*size; best=[0]*size
    for mask in range(1,size):
        bit=mask & -mask; i=bit.bit_length()-1
        elapsed[mask]=elapsed[mask^bit]+jobs[i]['duration']
        best[mask]=min(best[mask^(1<<j)]+jobs[j]['weight']*max(0,elapsed[mask]-jobs[j]['deadline']) for j in range(n) if mask & (1<<j))
    return best[-1]


def score(rows): return sum(r['weighted_tardiness'] for r in rows)


def compute(seed):
    if type(seed) is not int or not 0<=seed<2**31: raise ValueError('Invalid seed')
    training=cases(seed,24); held=cases(seed+2**31,16)
    scores={p:score([evaluate(c,p) for c in training]) for p in POLICIES}
    chosen=min(POLICIES,key=lambda p:scores[p])
    # Selection is frozen before evaluation; no held-out tuning.
    heldscores={p:score([evaluate(c,p) for c in held]) for p in ('fifo',EDD,chosen)}
    oracle=sum(optimal_cost(c) for c in held)
    return {'version':VERSION,'scope':SCOPE,'objective':OBJECTIVE,'seed':seed,'candidate_count':len(POLICIES),
            'selected':chosen,'training_cases':training,'heldout_cases':held,'training_scores':scores,
            'heldout_scores':heldscores,'oracle_cost':oracle,'passed':heldscores[chosen]<heldscores['fifo'] and heldscores[chosen]<=heldscores[EDD]}


def reconstruct(record):
    try:
        if record['version']!=VERSION or record['passed'] is not True: return None
        expected=compute(record['seed'])
        if not expected['passed'] or any(record.get(k)!=v for k,v in expected.items()): return None
        chosen=expected['selected']; scores=expected['heldout_scores']
        return {'experiment_id':record['id'],'version':VERSION,'scope':SCOPE,'objective':OBJECTIVE,'selected':chosen,
                'heldout_count':len(expected['heldout_cases']),'measurement':'TOTAL weighted tardiness across all held-out scheduling cases.',
                'totals':{'fifo':scores['fifo'],'earliest_deadline':scores[EDD],'selected':scores[chosen],'exact_optimum':expected['oracle_cost']},
                'provenance':'Recomputed from seed. Selection searched training cases only. Exact optimum computed by subset dynamic programming.'}
    except (KeyError,ValueError,TypeError,IndexError): return None


class Scheduling:
    def __init__(self,mind): self.m=mind
    def records(self):
        out=[]
        for r in self.m.rows('SELECT * FROM experiments WHERE version=? ORDER BY id DESC',(VERSION,)):
            try: out.append(dict(id=r['id'],created=r['created'],**json.loads(r['report'])))
            except (TypeError,ValueError): continue
        return out
    def learned_policy(self):
        for r in self.records()[:20]:
            if reconstruct(r): return r['selected']
        return 'fifo'
    def run(self,seed=None):
        if seed is None: seed=random.SystemRandom().randrange(2**30)
        r=compute(seed)
        with self.m.db() as c: i=c.execute('INSERT INTO experiments(version,report,created) VALUES(?,?,?)',(VERSION,json.dumps(r),time.time())).lastrowid
        self.m.event('experiment',f'#{i}: scheduling {r["selected"]}; held-out {"passed" if r["passed"] else "not improved"}')
        return next(x for x in self.records() if x['id']==i)
    def predict(self,case):
        p=self.learned_policy(); return {'policy':p,**evaluate(case,p)}
    def state(self):
        records=self.records(); latest=records[0] if records else None
        return {'policy':self.learned_policy(),'latest':{k:latest[k] for k in ('id','candidate_count','selected','heldout_scores','oracle_cost','passed')} if latest else None}
