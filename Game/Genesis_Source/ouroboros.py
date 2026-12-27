"""Persistent, independently scored learning in bounded decision domains.
No model output is executed, no source code is rewritten, no external actions.
The controller learns a portfolio of feasible policies; the language model can
propose one of the available methods. Promotion requires fresh, replayable tests.
"""
import hashlib,json,random,secrets,time
from computational_lab import solve,oracle,DOMAINS

VERSION='ouroboros-portfolio-v1'
MENUS={'allocation':('value_first','value_density','cost_first'),
       'scheduling':('shortest_first','deadline_first','slack_first')}
SCOPE='Controller policy learning on synthetic allocation or scheduling objectives. Feasible heuristic portfolio, not neural training, general intelligence, or a real-world guarantee.'

def dump(x):return json.dumps(x,sort_keys=True,ensure_ascii=False,separators=(',',':'))
def digest(x):return hashlib.sha256(dump(x).encode()).hexdigest()

def inputs(domain,rows,capacity):
    if domain not in MENUS or not isinstance(rows,list) or not 1<=len(rows)<=200:raise ValueError('Select allocation or scheduling and 1 to 200 pairs.')
    if any(not isinstance(r,list) or len(r)!=2 or any(type(v) is not int or not 1<=v<=1000000 for v in r) for r in rows):raise ValueError('Each pair must contain two positive integers up to 1000000.')
    if domain=='allocation':
        if type(capacity) is not int or not 0<=capacity<=200000000:raise ValueError('Allocation needs a nonnegative integer budget.')
    elif capacity is not None:raise ValueError('Scheduling does not accept a budget.')

def valid_policy(domain,policy):
    return isinstance(policy,list) and bool(policy) and policy[0]=='input_order' and len(policy)==len(set(policy)) and all(x in ('input_order',)+MENUS[domain] for x in policy)

def run_strategy(domain,rows,capacity,strategy):
    if strategy not in ('cost_first','slack_first'):return solve(domain,rows,capacity,strategy)
    order=sorted(range(len(rows)),key=lambda i:(rows[i][0] if strategy=='cost_first' else rows[i][1]-rows[i][0],i))
    selected=[];used=score=0
    for i in order:
        cost,value=rows[i]
        if used+cost<=(capacity if domain=='allocation' else value):
            selected.append(i);used+=cost;score+=value if domain=='allocation' else 1
    return {'selected':selected,'used':used,'score':score}

def feasible(domain,rows,capacity,result):
    ids=result['selected'];used=0;score=0
    if len(ids)!=len(set(ids)) or any(type(i) is not int or not 0<=i<len(rows) for i in ids):return False
    for i in ids:
        a,b=rows[i];used+=a
        if used>(capacity if domain=='allocation' else b):return False
        score+=b if domain=='allocation' else 1
    return used==result['used'] and score==result['score']

def portfolio(domain,rows,capacity,policy):
    inputs(domain,rows,capacity)
    if not valid_policy(domain,policy):raise ValueError('Invalid portfolio.')
    results=[]
    for s in policy:
        r=run_strategy(domain,rows,capacity,s)
        if not feasible(domain,rows,capacity,r):raise ValueError('Infeasible controller result.')
        results.append({**r,'strategy':s})
    return max(results,key=lambda x:x['score'])

def evaluate(plan):
    if plan.get('version')!=VERSION or not isinstance(plan.get('seeds'),list) or len(plan['seeds'])!=2 or len(set(plan['seeds']))!=2 or any(type(x) is not int or not 0<=x<2**64 for x in plan['seeds']):raise ValueError('Invalid seed commitment.')
    domain=plan['domain'];base=plan['baseline'];candidate=base+[plan['candidate']]
    if not valid_policy(domain,base) or not valid_policy(domain,candidate):raise ValueError('Invalid experiment plan.')
    batches=[]
    for seed in plan['seeds']:
        rng=random.Random(seed);cases=[]
        for i in range(24):
            # Distinct regular and constrained cases; candidate committed first.
            if domain=='allocation':
                rows=[[rng.randint(1,15),rng.randint(1,40)] for _ in range(8)];cap=rng.randint(8,24) if i<12 else rng.randint(3,10)
            else:
                rows=[[rng.randint(1,12),rng.randint(6,40) if i<12 else rng.randint(3,20)] for _ in range(8)];cap=None
            b=portfolio(domain,rows,cap,base);c=portfolio(domain,rows,cap,candidate);o=oracle(domain,rows,cap)
            if o['score']<max(b['score'],c['score']):raise ValueError('Oracle disagreement.')
            cases.append({'rows':rows,'capacity':cap,'baseline':b,'candidate':c,'oracle':o})
        scores={'gain':sum(x['candidate']['score']-x['baseline']['score'] for x in cases),'losses':sum(x['candidate']['score']<x['baseline']['score'] for x in cases),'wins':sum(x['candidate']['score']>x['baseline']['score'] for x in cases),'regret':sum(x['oracle']['score']-x['candidate']['score'] for x in cases)}
        batches.append({'seed':seed,'cases':cases,'scores':scores})
    accept=len(batches)==2 and all(b['scores']['gain']>0 and b['scores']['losses']==0 for b in batches)
    return {'version':VERSION,'batches':batches,'accepted':accept,'scope':SCOPE}

class Ouroboros:
    def __init__(self,mind):
        self.m=mind
        with mind.db() as c:c.executescript('''CREATE TABLE IF NOT EXISTS ouroboros_settings(key TEXT PRIMARY KEY,value TEXT NOT NULL);
        INSERT OR IGNORE INTO ouroboros_settings VALUES('enabled','0');
        CREATE TABLE IF NOT EXISTS ouroboros_trials(id INTEGER PRIMARY KEY,created REAL NOT NULL,domain TEXT NOT NULL,plan TEXT NOT NULL,commitment TEXT NOT NULL,result TEXT,result_digest TEXT,finished REAL,status TEXT NOT NULL DEFAULT 'committed');
        CREATE TABLE IF NOT EXISTS ouroboros_controls(id INTEGER PRIMARY KEY,created REAL NOT NULL,domain TEXT NOT NULL,trial INTEGER NOT NULL,reason TEXT NOT NULL);
        CREATE TABLE IF NOT EXISTS ouroboros_uses(id INTEGER PRIMARY KEY,created REAL NOT NULL,domain TEXT NOT NULL,detail TEXT NOT NULL);''')
    def enabled(self):return self.m.rows("SELECT value FROM ouroboros_settings WHERE key='enabled'")[0]['value']=='1'
    def enable(self,value):
        if type(value) is not bool:raise ValueError('Expected true or false.')
        with self.m.db() as c:c.execute("UPDATE ouroboros_settings SET value=? WHERE key='enabled'",('1' if value else '0',))
    def records(self):
        rows=self.m.rows('SELECT * FROM ouroboros_trials ORDER BY id')
        for r in rows:
            for k in ('plan','result'):
                if r[k] is not None:r[k]=json.loads(r[k])
        return rows
    def active(self,domain):
        if domain not in MENUS:raise ValueError('Unknown domain.')
        policy=['input_order'];ids=[]
        revoked={r['trial'] for r in self.m.rows('SELECT trial FROM ouroboros_controls WHERE domain=?',(domain,))}
        try:
            for r in self.records():
                if r['domain']!=domain or r['status']!='adopted' or r['id'] in revoked:continue
                p=r['plan'];result=r['result']
                if p['domain']!=domain or p['baseline']!=policy or digest(p)!=r['commitment'] or digest(result)!=r['result_digest'] or result!=evaluate(p) or not result['accepted']:continue
                policy=policy+[p['candidate']];ids.append(r['id'])
        except (ValueError,TypeError,KeyError,ArithmeticError):return ['input_order'],[]
        return policy,ids
    def rollback(self,domain,reason):
        if not isinstance(reason,str) or not 1<=len(reason)<=500:raise ValueError('Give a short rollback reason.')
        _,ids=self.active(domain)
        if ids:
            with self.m.db() as c:c.execute('INSERT INTO ouroboros_controls(created,domain,trial,reason) VALUES(?,?,?,?)',(time.time(),domain,ids[-1],reason))
        return self.status()
    def advance(self,domain=None,proposal=None):
        if domain is not None and domain not in MENUS:raise ValueError('Unknown domain.')
        # Resume committed plans after interruption. One trial at a time.
        rows=self.records();pending=next((r for r in rows if r['status']=='committed'),None)
        if pending:return self.finish(pending)
        options=[]
        for d in MENUS:
            if domain is not None and d!=domain:continue
            base,ids=self.active(d)
            for s in MENUS[d]:
                if s in base:continue
                # At most one attempt per baseline and candidate; no indefinite retrial shopping.
                if any(r['domain']==d and r['plan']['baseline']==base and r['plan']['candidate']==s for r in rows):continue
                options.append((d,base,s))
        if proposal is not None:options=[x for x in options if x[2]==proposal]
        if not options:return {'status':'saturated','scope':SCOPE}
        # Model-authored computational lab proposals may prioritize exploration,
        # but their prior results never substitute for fresh acceptance tests.
        prior={}
        for record in self.m.computational.records(8):
            try:
                if self.m.computational.verify(record) and record['result']['scores']['candidate']>record['result']['scores']['baseline']:
                    prior.setdefault((record['domain'],record['plan']['strategy']),record['id'])
            except (ValueError,KeyError,TypeError,ArithmeticError):pass
        gaps={d:0 for d in MENUS}
        for row in self.m.rows('SELECT domain,detail FROM ouroboros_uses ORDER BY id DESC LIMIT 50'):
            try:
                x=json.loads(row['detail'])
                if x['optimality_proven']:gaps[row['domain']]+=max(0,x['answer']['score']-x['learned']['score'])
            except (ValueError,KeyError,TypeError):pass
        d,base,candidate=max(options,key=lambda x:(gaps[x[0]]>0,(x[0],x[2]) in prior))
        # Candidate fixed before independently drawn evaluation seeds.
        seed=secrets.randbits(64);other=secrets.randbits(64)
        if other==seed:other=(seed+1)%(2**64)
        plan={'version':VERSION,'domain':d,'baseline':base,'candidate':candidate,'origin':'verified prior computational proposal' if (d,candidate) in prior else 'controller exploration' if proposal is None else 'explicit bounded proposal','source_trial':prior.get((d,candidate)),'seeds':[seed,other]}
        with self.m.db() as c:i=c.execute('INSERT INTO ouroboros_trials(created,domain,plan,commitment) VALUES(?,?,?,?)',(time.time(),d,dump(plan),digest(plan))).lastrowid
        return self.finish(next(r for r in self.records() if r['id']==i))
    def finish(self,r):
        p=r['plan'];d=r['domain']
        if digest(p)!=r['commitment'] or p['domain']!=d:raise ValueError('Trial commitment invalid.')
        result=evaluate(p);base,_=self.active(d)
        status='adopted' if result['accepted'] and base==p['baseline'] else 'rejected' if base==p['baseline'] else 'stale'
        with self.m.db() as c:c.execute("UPDATE ouroboros_trials SET result=?,result_digest=?,finished=?,status=? WHERE id=? AND status='committed'",(dump(result),digest(result),time.time(),status,r['id']))
        self.m.event('ouroboros_trial',dump({'trial':r['id'],'domain':d,'status':status,'scores':[b['scores'] for b in result['batches']]}))
        return {'status':status,'trial':r['id'],'domain':d,'candidate':p['candidate'],'scores':[b['scores'] for b in result['batches']],'scope':SCOPE}
    def decide(self,domain,rows,capacity=None,exact=True):
        inputs(domain,rows,capacity)
        if type(exact) is not bool:raise ValueError('Invalid exact setting.')
        policy,ids=self.active(domain);base=portfolio(domain,rows,capacity,['input_order']);chosen=portfolio(domain,rows,capacity,policy)
        optimal=None
        if exact and len(rows)<=12:
            o=oracle(domain,rows,capacity);used=sum(rows[i][0] for i in o['selected']);optimal={**o,'used':used,'strategy':'exact_oracle'}
            if not feasible(domain,rows,capacity,optimal) or optimal['score']<chosen['score']:raise ValueError('Exact check disagreement.')
        result={'domain':domain,'rows':rows,'capacity':capacity,'policy':policy,'trials':ids,'baseline':base,'learned':chosen,'answer':optimal or chosen,'optimality_proven':optimal is not None,'scope':SCOPE}
        with self.m.db() as c:c.execute('INSERT INTO ouroboros_uses(created,domain,detail) VALUES(?,?,?)',(time.time(),domain,dump(result)))
        return result
    def status(self):
        records=self.records();return {'enabled':self.enabled(),'scope':SCOPE,'policies':{d:{'methods':self.active(d)[0],'trials':self.active(d)[1]} for d in MENUS},'trials':[{'id':r['id'],'domain':r['domain'],'candidate':r['plan']['candidate'],'status':r['status'],'scores':[b['scores'] for b in r['result']['batches']] if r['result'] else []} for r in records], 'uses':self.m.rows('SELECT COUNT(*) AS n FROM ouroboros_uses')[0]['n']}
    def evidence(self,query):
        import re
        domains=[]
        if re.search(r'(?i)\b(?:knapsack|allocation|allocate)\b',query) or (re.search(r'(?i)\bbudget\b',query) and re.search(r'(?i)\b(?:maximize|optim[iz]|subset|select items)\w*',query)):domains.append('allocation')
        if re.search(r'(?i)\b(?:schedule|scheduling|jobs)\b',query) and re.search(r'(?i)\bdeadline\w*\b',query):domains.append('scheduling')
        out=[]
        for d in domains:
            p,ids=self.active(d)
            if ids:out.append({'domain':d,'verified_portfolio':p,'trials':['ouroboros:'+str(i) for i in ids],'scope':SCOPE,'instruction':'Use only as bounded heuristic evidence, not a real-world result. Exact local decision tool available for explicit structured inputs.'})
        return out
