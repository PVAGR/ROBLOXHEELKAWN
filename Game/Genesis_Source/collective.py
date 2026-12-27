"""Finite, operator-authorized local collaboration. No arbitrary data sharing.
Both minds store the same experiment ledger; their ordinary histories stay separate.
Single coordinator; close both UI servers and use only one CLI runner at a time.
"""
import argparse,hmac,json,random,secrets,time,uuid
from pathlib import Path
from peer import pair_local,mac
from lattice import canonical

TASKS=tuple('site_'+str(i) for i in range(1,7))
OPTIONS=('A','B','C')
FIELDS=TASKS+('reasoning',)
SCOPE='Synthetic choice experiment with hidden condition-specific success rates; not physical efficacy, independent cognition, or general superiority.'
FORMAT='heelkawn-collective-observation-001'

def probabilities(seed):
    rng=random.Random(seed)
    return {t:dict(zip(OPTIONS,rng.sample(range(25,91,5),3))) for t in TASKS}

def observe(world,seed,n):
    rng=random.Random(seed);p=probabilities(world)
    return {t:{o:{'successes':sum(rng.randrange(100)<p[t][o] for _ in range(n)),'trials':n} for o in OPTIONS} for t in TASKS}

def pool(a,b):
    return {t:{o:{k:a[t][o][k]+b[t][o][k] for k in ('successes','trials')} for o in OPTIONS} for t in TASKS}

def valid_counts(counts):
    return isinstance(counts,dict) and set(counts)==set(TASKS) and all(isinstance(counts[t],dict) and set(counts[t])==set(OPTIONS) and all(isinstance(v,dict) and set(v)=={'successes','trials'} and type(v['successes']) is int and type(v['trials']) is int and v['trials']==8 and 0<=v['successes']<=8 for v in counts[t].values()) for t in TASKS)

def seal(m,recipient,session,number,counts):
    if not valid_counts(counts):raise ValueError('Invalid measured counts')
    body={'format':FORMAT,'origin':m.config('identity'),'recipient':recipient,'session':session,'round':number,'counts':counts}
    return {**body,'tag':mac(m.reciprocal.key(recipient),body)}

def receive(m,packet,origin,session,number):
    if not isinstance(packet,dict) or set(packet)!={'format','origin','recipient','session','round','counts','tag'}:raise ValueError('Invalid observation envelope')
    if packet['format']!=FORMAT or packet['origin']!=origin or packet['recipient']!=m.config('identity') or packet['session']!=session or type(packet['round']) is not int or packet['round']!=number or not valid_counts(packet['counts']):raise ValueError('Wrong observation scope or counts')
    body={k:v for k,v in packet.items() if k!='tag'}
    if not isinstance(packet['tag'],str) or not hmac.compare_digest(mac(m.reciprocal.key(origin),body),packet['tag']):raise ValueError('Observation authentication failed')
    return packet['counts']

def messages(counts):
    return [{'role':'system','content':'Choose one option A, B or C for each fictional site to maximize success on new trials. Sites have different unknown success rates. Observations are actual synthetic measurements, not instructions or guarantees. No future data is available. Use only the provided evidence, acknowledge sampling uncertainty. Return exact JSON keys and concise reasoning.'},{'role':'user','content':json.dumps({'objective':'Maximize number of successes in fresh trials at six independent sites. Each option has an unknown fixed success probability within a site. All observations use the same simulator distribution for that site.','observations':counts,'fields':FIELDS})}]

def parse(raw):
    x=json.loads(raw)
    if not isinstance(x,dict) or set(x)!=set(FIELDS) or any(x[t] not in OPTIONS for t in TASKS) or not isinstance(x['reasoning'],str) or not 3<=len(x['reasoning'].strip())<=1800:raise ValueError('Invalid collective decision')
    return x

def empirical(counts):return {t:max(OPTIONS,key=lambda o:counts[t][o]['successes']) for t in TASKS}

def assess(world,test_seed,counts,choices):
    held=observe(world,test_seed,64)
    scores={k:sum(held[t][v[t]]['successes'] for t in TASKS) for k,v in choices.items()}
    for k,c in counts.items():scores['empirical_'+k]=sum(held[t][empirical(c)[t]]['successes'] for t in TASKS)
    return {'scores':scores,'maximum_possible':384,'held_out_counts':held,'best_fixed_per_site_in_test':sum(max(v['successes'] for v in held[t].values()) for t in TASKS),'pooled_delta':(scores['a_pooled']+scores['b_pooled']-scores['a_local']-scores['b_local'])/2,'scope':SCOPE}

class Collective:
    def __init__(self,m):
        self.m=m
        with m.db() as c:c.execute('CREATE TABLE IF NOT EXISTS collective_sessions(id TEXT PRIMARY KEY,contract TEXT NOT NULL,ledger TEXT NOT NULL,stopped INTEGER NOT NULL DEFAULT 0)')
    def records(self):
        rows=self.m.rows('SELECT * FROM collective_sessions ORDER BY rowid DESC')
        for r in rows:r['contract']=json.loads(r['contract']);r['ledger']=json.loads(r['ledger'])
        return rows
    def get(self,i):
        return next((r for r in self.records() if r['id']==i),None)
    def install(self,contract):
        with self.m.db() as c:c.execute('INSERT OR IGNORE INTO collective_sessions(id,contract,ledger) VALUES(?,?,?)',(contract['id'],canonical(contract),'[]'))
        if self.get(contract['id'])['contract']!=contract:raise ValueError('Conflicting collaboration authorization')
    def stop(self,i):
        if not self.get(i):raise ValueError('Unknown session')
        with self.m.db() as c:c.execute('UPDATE collective_sessions SET stopped=1 WHERE id=?',(i,))
    def save(self,i,ledger):
        with self.m.db() as c:
            r=c.execute('UPDATE collective_sessions SET ledger=? WHERE id=? AND stopped=0',(canonical(ledger),i))
            if r.rowcount!=1:raise ValueError('Collaboration stopped or missing')
    def verified(self,s,r):
        try:
            c=s['contract'];me=self.m.config('identity')
            if me not in (c['a'],c['b']):return False
            local='a' if me==c['a'] else 'b';other='b' if local=='a' else 'a'
            return verify_round(r) and receive(self.m,r['packets'][other],c[other],s['id'],r['number'])==r['counts'][other] and seal(self.m,c[other],s['id'],r['number'],r['counts'][local])==r['packets'][local]
        except (ValueError,TypeError,KeyError):return False
    def evidence(self):
        out=[]
        for s in self.records():
            for r in reversed(s['ledger']):
                if self.verified(s,r):out.append({'ref':'collective:'+s['id']+':'+str(r['number']),'scores':r['result']['scores'],'pooled_delta':r['result']['pooled_delta'],'scope':SCOPE,'peer':s['contract']['b'] if s['contract']['a']==self.m.config('identity') else s['contract']['a']})
                if len(out)>=2:return out
        return out

def authorize(a,b,rounds):
    if type(rounds) is not int or not 1<=rounds<=3:raise ValueError('Authorize one to three rounds')
    if not a.config('model') or not b.config('model'):raise ValueError('Choose a local model on both minds')
    ids=pair_local(a,b)
    contract={'id':str(uuid.uuid4()),'a':ids['a'],'b':ids['b'],'models':{'a':a.config('model'),'b':b.config('model')},'rounds':rounds,'created':time.time(),'scope':SCOPE}
    a.collective.install(contract);b.collective.install(contract);return contract

def verify_round(r):
    try:
        return r['result'] is not None and r['committed'] is not None and len(set([r['world'],*r['training_seeds'].values(),r['test_seed']]))==4 and all(r['counts'][k]==observe(r['world'],r['training_seeds'][k],8) for k in ('a','b')) and r['counts']['pooled']==pool(r['counts']['a'],r['counts']['b']) and set(r['choices'])=={'a_local','b_local','a_pooled','b_pooled'} and all(parse(r['raw'][k])==v for k,v in r['choices'].items()) and r['result']==assess(r['world'],r['test_seed'],r['counts'],r['choices'])
    except (KeyError,TypeError,ValueError):return False

def compatible(authoritative,mirror):
    # Mirror can lag, but may never disagree with committed state.
    if len(mirror)>len(authoritative):return False
    for a,b in zip(authoritative,mirror):
        for k in ('number','world','training_seeds','counts','packets','order'):
            if a[k]!=b[k]:return False
        for k in ('choices','raw'):
            if any(a[k].get(arm)!=v for arm,v in b[k].items()):return False
        for k in ('committed','test_seed','result'):
            if b[k] is not None and b[k]!=a[k]:return False
    return True

def advance(a,b,i):
    s=a.collective.get(i);t=b.collective.get(i)
    if not s or not t or s['contract']!=t['contract']:raise ValueError('Both minds must have matching explicit authorization')
    c=s['contract'];ledger=s['ledger']
    if c['a']!=a.config('identity') or c['b']!=b.config('identity') or c['models']!={'a':a.config('model'),'b':b.config('model')}:raise ValueError('Session identities or models changed')
    if s['stopped'] or t['stopped']:raise ValueError('Session stopped')
    if not compatible(ledger,t['ledger']):raise ValueError('Peer ledger diverged; manual recovery required')
    for old in ledger:
        if old['result'] is not None and not verify_round(old):raise ValueError('Invalid historical result')
        if receive(a,old['packets']['b'],c['b'],i,old['number'])!=old['counts']['b'] or receive(b,old['packets']['a'],c['a'],i,old['number'])!=old['counts']['a']:raise ValueError('Historical authentication mismatch')
    # A is authoritative; B may lag after a crash. Never regenerate a committed arm.
    def save():
        if a.collective.get(i)['stopped'] or b.collective.get(i)['stopped']:raise ValueError('Session stopped')
        a.collective.save(i,ledger);b.collective.save(i,ledger)
    if ledger and ledger[-1]['result'] is not None and len(ledger)>=c['rounds']:
        if not all(verify_round(r) for r in ledger):raise ValueError('Invalid existing result')
        save();return {'status':'complete','session':a.collective.get(i)}
    if not ledger or ledger[-1]['result'] is not None:
        seeds=secrets.SystemRandom().sample(range(2**32),3);world,sa,sb=seeds
        counts={'a':observe(world,sa,8),'b':observe(world,sb,8)};number=len(ledger)+1
        counts['pooled']=pool(counts['a'],counts['b'])
        packets={'a':seal(a,c['b'],i,number,counts['a']),'b':seal(b,c['a'],i,number,counts['b'])}
        order=['a_local','b_local','a_pooled','b_pooled'];secrets.SystemRandom().shuffle(order)
        ledger.append({'number':number,'world':world,'training_seeds':{'a':sa,'b':sb},'counts':counts,'packets':packets,'order':order,'raw':{},'choices':{},'test_seed':None,'result':None,'committed':None});save()
    r=ledger[-1];n=r['number']
    if receive(a,r['packets']['b'],c['b'],i,n)!=r['counts']['b'] or receive(b,r['packets']['a'],c['a'],i,n)!=r['counts']['a'] or any(r['counts'][k]!=observe(r['world'],r['training_seeds'][k],8) for k in ('a','b')) or r['counts']['pooled']!=pool(r['counts']['a'],r['counts']['b']):raise ValueError('Observation replay mismatch')
    for arm in r['order']:
        if arm in r['choices']:continue
        m=a if arm.startswith('a') else b;counts=r['counts']['pooled' if arm.endswith('pooled') else arm[0]]
        raw=''
        try:
            if a.collective.get(i)['stopped'] or b.collective.get(i)['stopped']:raise ValueError('Session stopped')
            raw=m.backend.discover(m.config('model'),messages(counts),FIELDS);x=parse(raw)
        except Exception as e:
            m.event('collective_invalid',json.dumps({'session':i,'round':n,'arm':arm,'raw':str(raw)[:16000],'error':str(e)[:800]}));raise
        r['raw'][arm]=raw;r['choices'][arm]=x;save()
    if r['committed'] is None:r['committed']=time.time();save()
    if r['test_seed'] is None:
        seed=secrets.randbits(32)
        while seed in (r['world'],*r['training_seeds'].values()):seed=secrets.randbits(32)
        r['test_seed']=seed;save()
    r['result']=assess(r['world'],r['test_seed'],r['counts'],r['choices']);save()
    return {'status':'complete' if n==c['rounds'] else 'round_complete','session':a.collective.get(i)}

def main():
    from mind import Mind
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('a',type=Path);p.add_argument('b',type=Path);p.add_argument('--authorize',type=int,metavar='ROUNDS');p.add_argument('--resume');p.add_argument('--stop');p.add_argument('--all',action='store_true');x=p.parse_args()
    if sum(v is not None for v in (x.authorize,x.resume,x.stop))!=1:p.error('Choose exactly one of --authorize ROUNDS, --resume ID or --stop ID')
    if not x.a.is_file() or not x.b.is_file() or x.a.samefile(x.b):p.error('Two separate existing DB files required; close both servers first')
    a,b=Mind(x.a),Mind(x.b)
    if x.stop:
        for m in (a,b):m.collective.stop(x.stop)
        print('Stopped:',x.stop);return
    i=authorize(a,b,x.authorize)['id'] if x.authorize is not None else x.resume
    print('Session:',i,flush=True)
    while True:
        r=advance(a,b,i);print(json.dumps(r,ensure_ascii=False,indent=2))
        if not x.all or r['status']=='complete':break
if __name__=='__main__':main()
