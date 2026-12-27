"""Bounded, deterministic experimentation; no generated code, tools or network.
All conclusions refer to explicit synthetic cases, not real-world efficacy.
"""
import json
import random
import time

VERSION = 'allocation-v1'
POLICIES = ('equal', 'conservation_first', 'essential_first', 'essential_plus_conservation')
SCOPE = 'Synthetic finite-resource allocation. Assumptions and objective are developer-defined; no real-world policy or general intelligence claim.'


def validate_case(case):
    if not isinstance(case, dict) or set(case) != {'supply','households'}:
        raise ValueError('Expected supply and households')
    supply, homes = case['supply'], case['households']
    if type(supply) is not int or not 0 <= supply <= 2000 or not isinstance(homes,list) or not 1 <= len(homes) <= 30:
        raise ValueError('Supply or household count out of bounds')
    for h in homes:
        if not isinstance(h,dict) or set(h) != {'essential','optional','conservation'} or any(type(v) is not int for v in h.values()):
            raise ValueError('Households require integer essential, optional and conservation')
        if not (1 <= h['essential'] <= 100 and 0 <= h['optional'] <= 100 and 0 <= h['conservation'] <= 10):
            raise ValueError('Household values out of bounds')
    return supply, homes


def allocate(case, policy):
    supply, homes = validate_case(case)
    if policy not in POLICIES: raise ValueError('Unknown policy')
    essential = [h['essential'] for h in homes]
    optional = [h['optional'] for h in homes]
    cap = [a+b for a,b in zip(essential,optional)]
    conservation = [h['conservation'] for h in homes]
    amounts = [0]*len(homes)
    # Unit-by-unit allocation: bounded by validated supply; deterministic ties.
    for _ in range(min(supply,sum(cap))):
        eligible = [i for i in range(len(homes)) if amounts[i]<cap[i]]
        if policy == 'equal':
            key=lambda i:(amounts[i],i)
        elif policy == 'conservation_first':
            key=lambda i:(-conservation[i],amounts[i],i)
        else:
            unmet=[i for i in eligible if amounts[i]<essential[i]]
            if unmet:
                eligible=unmet
                key=lambda i:(amounts[i]/essential[i],i)
            elif policy=='essential_plus_conservation':
                key=lambda i:(-conservation[i],amounts[i]-essential[i],i)
            else:
                key=lambda i:(amounts[i]-essential[i],i)
        amounts[min(eligible,key=key)]+=1
    return amounts


def evaluate(case, policy):
    supply, homes=validate_case(case)
    a=allocate(case,policy)
    unmet=sum(max(0,h['essential']-v) for h,v in zip(homes,a))
    avoidable=max(0,unmet-max(0,sum(h['essential'] for h in homes)-supply))
    bonus=sum(max(0,v-h['essential'])*h['conservation'] for h,v in zip(homes,a))
    return {'allocation':a,'unmet_essential':unmet,'avoidable_shortfall':avoidable,
            'conservation_bonus':bonus,'unused':supply-sum(a)}


def cases(seed, count):
    rng=random.Random(seed)
    out=[]
    for _ in range(count):
        homes=[{'essential':rng.randint(8,35),'optional':rng.randint(5,25),'conservation':rng.randint(0,10)} for _ in range(rng.randint(3,8))]
        needed=sum(h['essential'] for h in homes)
        out.append({'supply':rng.randint(needed//2,needed+sum(h['optional'] for h in homes)), 'households':homes})
    return out


def score(rows):
    # Explicit priority: prevent avoidable deprivation first, then maximize bonus.
    return (sum(r['avoidable_shortfall'] for r in rows), -sum(r['conservation_bonus'] for r in rows))


def fit(training):
    results={p:[evaluate(c,p) for c in training] for p in POLICIES}
    chosen=min(POLICIES,key=lambda p:score(results[p]))
    return chosen,{p:list(score(v)) for p,v in results.items()}


class Experiments:
    def __init__(self,mind):
        self.m=mind
        with mind.db() as c:
            c.execute('CREATE TABLE IF NOT EXISTS experiments(id INTEGER PRIMARY KEY, version TEXT NOT NULL, report TEXT NOT NULL, created REAL NOT NULL)')
    def records(self):
        return [dict(id=r['id'],created=r['created'],**json.loads(r['report'])) for r in self.m.rows('SELECT * FROM experiments WHERE version=? ORDER BY id DESC',(VERSION,))]
    def learned_policy(self):
        # Use only a policy that actually passed the declared held-out check.
        for r in self.records():
            if r.get('version')==VERSION and r.get('passed') is True and r.get('selected') in POLICIES:
                return r['selected']
        return 'conservation_first'
    def run(self,seed=None):
        if seed is None: seed=random.SystemRandom().randrange(1,2**30)
        if type(seed) is not int or not 0 <= seed < 2**31: raise ValueError('Invalid seed')
        training=cases(seed,24); heldout=cases(seed+2**31,16)
        previous=self.learned_policy()
        chosen,scores=fit(training)
        # Frozen selection: held-out results cannot influence selection.
        baseline='conservation_first'
        before=[evaluate(c,baseline) for c in heldout]
        after=[evaluate(c,chosen) for c in heldout]
        b,a=score(before),score(after)
        passed=a[0]==0 and a<b
        report={'version':VERSION,'scope':SCOPE,'seed':seed,'previous':previous,'selected':chosen,
                'baseline':baseline,'training_count':len(training),'heldout_count':len(heldout),
                'objective':'Minimize avoidable essential shortfall; then maximize weighted optional allocation.',
                'training_cases':training,'training_scores':scores,'heldout_cases':heldout,
                'baseline_results':before,'selected_results':after,'baseline_score':list(b),'selected_score':list(a),
                'heldout_all_policy_scores':{p:list(score([evaluate(c,p) for c in heldout])) for p in POLICIES},
                'passed':passed,'interpretation':'Passed within these synthetic assumptions only.' if passed else 'Not improved under the declared test; no policy promoted.'}
        with self.m.db() as c:
            sid=c.execute('INSERT INTO experiments(version,report,created) VALUES(?,?,?)',(VERSION,json.dumps(report),time.time())).lastrowid
        self.m.event('experiment',f'#{sid}: {chosen}, synthetic held-out check {"passed" if passed else "not passed"}')
        return next(r for r in self.records() if r['id']==sid)
    def predict(self,case):
        p=self.learned_policy()
        return {'policy':p,'scope':SCOPE,**evaluate(case,p)}
    def state(self):
        r=self.records()
        keys=('id','version','selected','baseline','previous','training_count','heldout_count','baseline_score','selected_score','passed','interpretation','scope')
        return {'policy':self.learned_policy(),'latest':{k:r[0][k] for k in keys} if r else None}
