"""Executable synthetic test of the model's Genesis 022 modular-context proposal.
No generated code, real-world claims, or changes to stored records.
"""
import json, random, secrets, time

VERSION='archive-context-v1'
PLAN={'source':'Genesis 022 native discovery:1 / proposal:1 (archived synthetic report)',
      'hypothesis':'Separating action context from narrative retrieval can reduce supplied text without losing necessary information when intent is accurate.',
      'countercondition':'If an apparently fast action requires rationale, intent-only filtering can omit necessary evidence.',
      'policies':['full','outcome_only','modular'],
      'metrics':'Required fields delivered, complete tasks, supplied whitespace-separated words. Word count is not latency, comprehension or fidelity.'}

def simulate(seed):
    if type(seed) is not int or not 0<=seed<2**32:raise ValueError('Seed must be a 32-bit unsigned integer')
    rng=random.Random(seed);cases=[]
    # Balanced task types; the hidden requirement is never provided to policy.
    types=['action']*12+['review']*12+['misclassified']*6
    rng.shuffle(types)
    for i,kind in enumerate(types):
        decision='Decision '+str(i)+' '+ ' '.join(rng.choices(['amber','stone','repair','retain','replace','hold'],k=rng.randint(4,10)))
        reason='Rationale '+str(i)+' '+ ' '.join(rng.choices(['material','history','failure','condition','prior','constraint','observation','uncertain'],k=rng.randint(18,65)))
        fields={'decision':decision,'reason':reason}
        intent='depth' if kind=='review' else 'speed'
        required=['decision'] if kind=='action' else ['decision','reason']
        outputs={}
        for policy in PLAN['policies']:
            selected=['decision','reason'] if policy=='full' or (policy=='modular' and intent=='depth') else ['decision']
            supplied={k:fields[k] for k in selected}
            outputs[policy]={'supplied':supplied,'complete':all(k in supplied for k in required),
                             'missing':[k for k in required if k not in supplied],
                             'words':sum(len(v.split()) for v in supplied.values())}
        cases.append({'id':i,'type':kind,'intent':intent,'required':required,'fields':fields,'outputs':outputs})
    scores={p:{'complete':sum(x['outputs'][p]['complete'] for x in cases),
               'words':sum(x['outputs'][p]['words'] for x in cases),
               'missing_fields':sum(len(x['outputs'][p]['missing']) for x in cases)} for p in PLAN['policies']}
    return {'version':VERSION,'seed':seed,'plan':PLAN,'cases':cases,'scores':scores,
            'scope':'Synthetic field-selection experiment, not a test of human cognition, actual latency, semantic relevance or real-world effectiveness.'}

class ArchiveTrial:
    def __init__(self,m):
        self.m=m
        with m.db() as c:c.execute('CREATE TABLE IF NOT EXISTS archive_trials(id INTEGER PRIMARY KEY, created REAL NOT NULL, result TEXT NOT NULL)')
    def run(self,seed=None):
        result=simulate(secrets.randbits(32) if seed is None else seed)
        with self.m.db() as c:
            ident=c.execute('INSERT INTO archive_trials(created,result) VALUES(?,?)',(time.time(),json.dumps(result,ensure_ascii=False))).lastrowid
        return {'id':ident,**result}
    def records(self,limit=None):
        rows=self.m.rows('SELECT * FROM archive_trials ORDER BY id DESC'+(' LIMIT ?' if limit is not None else ''),(limit,) if limit is not None else ())
        return [{'id':r['id'],'created':r['created'],**json.loads(r['result'])} for r in rows]
    def evidence(self):
        # Independently reproduce exact case data before supplying to correspondence.
        result=[]
        for r in self.records(2):
            try:fresh=simulate(r['seed'])
            except (KeyError,TypeError,ValueError):continue
            if any(r.get(k)!=v for k,v in fresh.items()):continue
            result.append({'ref':'archive_trial:'+str(r['id']),'plan':fresh['plan'],'scores':fresh['scores'],
                           'cases':len(fresh['cases']),'scope':fresh['scope']})
        return result
