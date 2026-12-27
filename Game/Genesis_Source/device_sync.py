"""Offline three-way teaching reconciliation. All inputs are read-only; output is a new database."""
import argparse, hashlib, json, os, sqlite3, tempfile, time
from contextlib import closing
from pathlib import Path
from migrate import migrate

FORMAT='heelkawn-device-sync-001'
SCOPE='Same-identity offline teaching reconciliation only; separate source databases retain all other histories. Not full bidirectional database merge.'

def canonical(v):return json.dumps(v,ensure_ascii=False,sort_keys=True,separators=(',',':'),allow_nan=False)
def digest(v):return hashlib.sha256(canonical(v).encode('utf-8')).hexdigest()
def read(path):
    p=Path(path).resolve()
    if not p.is_file():raise FileNotFoundError(p)
    with closing(sqlite3.connect(p.as_uri()+'?mode=ro',uri=True)) as c:
        c.row_factory=sqlite3.Row;c.execute('PRAGMA trusted_schema=OFF');c.execute('BEGIN')
        if c.execute('PRAGMA integrity_check').fetchone()[0]!='ok':raise ValueError('Invalid database')
        config=dict(c.execute("SELECT key,value FROM config WHERE key IN ('identity','born')"))
        if set(config)!={'identity','born'}:raise ValueError('Missing identity or birth')
        rows=[dict(r) for r in c.execute('SELECT l.*,m.role,m.text,m.created FROM lessons l LEFT JOIN messages m ON m.id=l.source ORDER BY l.source')]
        chains={}
        for r in rows:
            if r['role']!='human' or not isinstance(r['text'],str):raise ValueError('Invalid teaching provenance')
            chain=chains.setdefault(r['subject'],[])
            if r['replaces']!=(chain[-1]['source'] if chain else None):raise ValueError('Invalid teaching chain')
            chain.append(r)
        return {'identity':config['identity'],'born':config['born'],'chains':chains}

def signature(chain):
    return [{k:r[k] for k in ('subject','value','mode','text','created')} for r in chain]

def plan(base,target,incoming):
    b,t,i=map(read,(base,target,incoming))
    if len({(v['identity'],v['born']) for v in (b,t,i)})!=1:raise ValueError('Different identity or birth; use peer exchange instead')
    entries={}
    for subject in sorted(set(b['chains'])|set(t['chains'])|set(i['chains'])):
        bc,tc,ic=(v['chains'].get(subject,[]) for v in (b,t,i)); bs,ts,ins=map(signature,(bc,tc,ic))
        if ts[:len(bs)]!=bs or ins[:len(bs)]!=bs:raise ValueError('Baseline is not a shared teaching ancestor: '+subject)
        if ins==bs or ins==ts:continue
        # An already imported incoming suffix is not appended again.
        suffix=ins[len(bs):]
        if suffix and len(ts)>=len(suffix) and ts[-len(suffix):]==suffix:continue
        # An incoming extension of target history can be applied without conflict.
        if ins[:len(ts)]==ts:status='incoming_only'; start=len(ts)
        elif ts[:len(ins)]==ins:continue
        else:status='conflict';start=len(bs)
        entries[subject]={'status':status,'base':bc,'target':tc,'incoming':ic,'incoming_start':start}
    body={'format':FORMAT,'identity':b['identity'],'born':b['born'],'fingerprints':{k:digest(v) for k,v in zip(('base','target','incoming'),(b,t,i))},'entries':entries,'scope':SCOPE}
    return {**body,'plan_digest':digest(body)}

def ensure(c):
    c.execute('''CREATE TABLE IF NOT EXISTS device_sync_runs(id INTEGER PRIMARY KEY, created REAL NOT NULL, plan_digest TEXT NOT NULL, plan TEXT NOT NULL, resolutions TEXT NOT NULL)''')
    c.execute('''CREATE TABLE IF NOT EXISTS device_sync_sources(message INTEGER PRIMARY KEY, run INTEGER NOT NULL, original_source INTEGER NOT NULL, original_record TEXT NOT NULL)''')

def reconcile(base,target,incoming,output,reviewed,resolutions,authorize=False):
    if authorize is not True:raise ValueError('Explicit authorization required')
    dest=Path(output).resolve()
    if dest.exists():raise FileExistsError(dest)
    if len({Path(p).resolve() for p in (base,target,incoming)})!=3:raise ValueError('Use three separate snapshot files')
    dest.parent.mkdir(parents=True,exist_ok=True)
    # Read consistent SQLite backups, never copy an active WAL as a plain file.
    with tempfile.TemporaryDirectory(prefix='.heelkawn-sync-',dir=dest.parent) as d:
        paths=[Path(d)/n for n in ('base.db','target.db','incoming.db')]
        for p,q in zip((base,target,incoming),paths):migrate(p,q)
        p=plan(*paths)
        if reviewed!=p:raise ValueError('Plan changed; inspect a fresh plan before authorizing')
        conflicts={k for k,v in p['entries'].items() if v['status']=='conflict'}
        if not isinstance(resolutions,dict) or set(resolutions)!=conflicts or any(v not in ('target','incoming') for v in resolutions.values()):raise ValueError('Resolve every conflict explicitly: target or incoming')
        with closing(sqlite3.connect(paths[1])) as c:
            c.execute('BEGIN IMMEDIATE');ensure(c)
            run=c.execute('INSERT INTO device_sync_runs(created,plan_digest,plan,resolutions) VALUES(?,?,?,?)',(time.time(),p['plan_digest'],canonical(p),canonical(resolutions))).lastrowid
            count=0
            for subject,e in p['entries'].items():
                if e['status']=='conflict' and resolutions[subject]=='target':continue
                prev=e['target'][-1]['source'] if e['target'] else None
                for r in e['incoming'][e['incoming_start']:]:
                    mid=c.execute('INSERT INTO messages(role,text,created,inquiry) VALUES(?,?,?,NULL)',('human',r['text'],r['created'])).lastrowid
                    # Retain the original wording, mode and evidence; local ID is remapped.
                    c.execute('INSERT INTO lessons(source,subject,value,mode,replaces) VALUES(?,?,?,?,?)',(mid,subject,r['value'],r['mode'],prev))
                    c.execute('INSERT INTO device_sync_sources VALUES(?,?,?,?)',(mid,run,r['source'],canonical(r)))
                    prev=mid;count+=1
            c.execute('INSERT INTO events(kind,detail,created) VALUES(?,?,?)',('device_sync',canonical({'run':run,'plan_digest':p['plan_digest'],'imported':count,'scope':SCOPE}),time.time()))
            if c.execute('PRAGMA integrity_check').fetchone()[0]!='ok':raise ValueError('Output integrity failed')
            c.commit()
        # Validate resulting chain and identity before publishing. No overwrite even on race.
        result=read(paths[1])
        if result['identity']!=p['identity'] or result['born']!=p['born']:raise ValueError('Identity mismatch')
        os.link(paths[1],dest)
    return {'output':str(dest),'identity':p['identity'],'imported':count,'conflicts':len(conflicts),'plan_digest':p['plan_digest'],'scope':SCOPE}

def history(m,limit=None):
    with m.db() as c:ensure(c)
    return {'runs':m.rows('SELECT * FROM device_sync_runs ORDER BY id DESC'+(' LIMIT ?' if limit else ''),(limit,) if limit else ()), 'sources':m.rows('SELECT * FROM device_sync_sources ORDER BY message DESC'+(' LIMIT ?' if limit else ''),(limit*20,) if limit else ()), 'scope':SCOPE}

def main():
    a=argparse.ArgumentParser(description=SCOPE);sub=a.add_subparsers(dest='command',required=True)
    snap=sub.add_parser('snapshot');snap.add_argument('source');snap.add_argument('output')
    for name in ('plan','apply'):
        q=sub.add_parser(name);q.add_argument('base');q.add_argument('target');q.add_argument('incoming');q.add_argument('review')
        if name=='apply':q.add_argument('output');q.add_argument('resolutions');q.add_argument('--authorize',action='store_true')
    x=a.parse_args()
    if x.command=='snapshot':
        migrate(x.source,x.output)
    elif x.command=='plan':
        review=plan(x.base,x.target,x.incoming)
        with open(x.review,'x',encoding='utf-8') as f:json.dump(review,f,indent=2,ensure_ascii=False)
        print('Inspect plan and prepare conflict resolutions JSON. No database changed.')
    else:
        print(json.dumps(reconcile(x.base,x.target,x.incoming,x.output,json.loads(Path(x.review).read_text(encoding='utf-8')),json.loads(Path(x.resolutions).read_text(encoding='utf-8')),x.authorize),indent=2))
if __name__=='__main__':main()
