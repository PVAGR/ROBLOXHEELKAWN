"""Explicit same-identity branch preservation and selected outcome reconciliation.
All inputs are immutable snapshots. Archived data never enters model context automatically.
"""
import argparse, hashlib, json, os, sqlite3, tempfile, time
from contextlib import closing
from pathlib import Path
from migrate import migrate
import device_sync as teaching

SCOPE = 'Full incoming SQLite snapshot preserved for recovery; selected new outcome chains and teachings activated. Shared decision revisions, other divergent histories and private transcripts remain archived, not automatically merged.'
MAX_ARCHIVE = 128 * 1024 * 1024

def sha(b): return hashlib.sha256(b).hexdigest()
def quoted(s): return '"'+s.replace('"','""')+'"'
def connect(p):
    c=sqlite3.connect(Path(p).resolve().as_uri()+'?mode=ro',uri=True);c.row_factory=sqlite3.Row
    c.execute('PRAGMA trusted_schema=OFF');c.execute('BEGIN');return c

def ensure(c):
    c.execute('CREATE TABLE IF NOT EXISTS history_branches(digest TEXT PRIMARY KEY, created REAL NOT NULL, identity TEXT NOT NULL, fingerprint TEXT NOT NULL UNIQUE, snapshot BLOB NOT NULL, inventory TEXT NOT NULL)')
    c.execute('CREATE TABLE IF NOT EXISTS history_decision_sources(decision INTEGER PRIMARY KEY, branch TEXT NOT NULL, original_decision INTEGER NOT NULL, source_key TEXT NOT NULL UNIQUE, original_record TEXT NOT NULL)')

def inspect(p):
    with closing(connect(p)) as c:
        if c.execute('PRAGMA integrity_check').fetchall()[0][0]!='ok': raise ValueError('Corrupt database')
        h=hashlib.sha256(); inventory={}
        for table,sql in c.execute("SELECT name,sql FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name"):
            h.update(teaching.canonical([table,sql]).encode()+b'\n');n=0
            for row in c.execute('SELECT * FROM '+quoted(table)+' ORDER BY rowid'):
                h.update(teaching.canonical([{'blob_sha256':sha(v),'bytes':len(v)} if isinstance(v,bytes) else v for v in row]).encode()+b'\n');n+=1
            inventory[table]=n
        messages={r['id']:dict(r) for r in c.execute('SELECT * FROM messages')}
        decisions={}
        for d in c.execute('SELECT * FROM gut_decisions ORDER BY id'):
            d=dict(d); sid=d['source_message'];source=messages.get(sid)
            if sid is not None and (source is None or source['role']!='mind'):raise ValueError('Missing decision source')
            outcomes=[dict(x) for x in c.execute('SELECT * FROM gut_outcomes WHERE decision=? ORDER BY id',(d['id'],))]
            if any(x['verdict'] not in ('success','failure','mixed','withdrawn') for x in outcomes):raise ValueError('Invalid outcome')
            key=teaching.digest({'decision':{k:v for k,v in d.items() if k not in ('id','source_message')},'source':source})
            decisions[d['id']]={'decision':d,'source':source,'outcomes':outcomes,'key':key}
        imported=set(); imported_ids=set(); archived=set()
        if 'history_decision_sources' in inventory:
            origins=list(c.execute('SELECT decision,source_key FROM history_decision_sources'));imported={r[1] for r in origins};imported_ids={r[0] for r in origins}
        if 'history_branches' in inventory:archived={r[0] for r in c.execute('SELECT fingerprint FROM history_branches')}
        return {'fingerprint':h.hexdigest(),'inventory':inventory,'messages':messages,'decisions':decisions,'imported':imported,'imported_ids':imported_ids,'archived':archived}

def plan(base,target,incoming):
    tplan=teaching.plan(base,target,incoming);b,t,i=map(inspect,(base,target,incoming))
    for v in (t,i):
        if any(v['messages'].get(k)!=x for k,x in b['messages'].items()):raise ValueError('Not a shared transcript ancestor')
        for k,x in b['decisions'].items():
            y=v['decisions'].get(k)
            if not y or y['decision']!=x['decision'] or y['source']!=x['source'] or y['outcomes'][:len(x['outcomes'])]!=x['outcomes']:raise ValueError('Not a shared decision ancestor')
    known={x['key'] for x in t['decisions'].values()}|t['imported']; eligible={}; archived_revisions=[]; already_known=[]
    for k,x in i['decisions'].items():
        if k in b['decisions']:
            if x!=b['decisions'][k]:archived_revisions.append(k)
        elif k in i['imported_ids'] or x['key'] in known:
            already_known.append(k)
        else:
            eligible[str(k)]=x
    body={'format':'heelkawn-history-sync-001','teaching':tplan,'fingerprints':{k:v['fingerprint'] for k,v in zip(('base','target','incoming'),(b,t,i))},'incoming_inventory':i['inventory'],'eligible_decisions':eligible,'archived_shared_revisions':archived_revisions,'archive_only_known_or_previously_imported':already_known,'already_archived':i['fingerprint'] in t['archived'],'scope':SCOPE}
    return {**body,'digest':teaching.digest(body)}

def reconcile(base,target,incoming,output,reviewed,resolutions,selected,authorize=False):
    if authorize is not True:raise ValueError('Explicit authorization required; archive includes all private incoming data and keys')
    dest=Path(output).resolve()
    if dest.exists():raise FileExistsError(dest)
    if len({Path(p).resolve() for p in (base,target,incoming)})!=3:raise ValueError('Three separate snapshots required')
    dest.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(prefix='.heelkawn-history-',dir=dest.parent) as d:
        paths=[Path(d)/n for n in ('base.db','target.db','incoming.db')]
        for p,q in zip((base,target,incoming),paths):migrate(p,q)
        p=plan(*paths)
        if p!=reviewed:raise ValueError('Stale full-history plan; review again')
        if not isinstance(selected,list) or any(type(x) is not str for x in selected) or len(set(selected))!=len(selected) or not set(selected)<=set(p['eligible_decisions']):raise ValueError('Select only eligible new decision IDs')
        if paths[2].stat().st_size>MAX_ARCHIVE:raise ValueError('Incoming snapshot exceeds 128 MiB; retain separately')
        blob=paths[2].read_bytes();checksum=sha(blob);out=Path(d)/'merged.db'
        teaching.reconcile(*paths,out,p['teaching'],resolutions,True)
        with closing(sqlite3.connect(out)) as c:
            c.execute('BEGIN IMMEDIATE');ensure(c)
            old=c.execute('SELECT digest,snapshot FROM history_branches WHERE fingerprint=?',(p['fingerprints']['incoming'],)).fetchone()
            if old:
                checksum=old[0]
                if sha(old[1])!=checksum:raise ValueError('Stored archive corrupted')
            else:c.execute('INSERT INTO history_branches VALUES(?,?,?,?,?,?)',(checksum,time.time(),p['teaching']['identity'],p['fingerprints']['incoming'],blob,teaching.canonical(p['incoming_inventory'])))
            for k in selected:
                x=p['eligible_decisions'][k];r=x['decision']
                # Preserve original linked response in archived record; never fabricate an active dialogue origin.
                ident=c.execute('INSERT INTO gut_decisions(created,context,choice,rationale,expected,source_message) VALUES(?,?,?,?,?,NULL)',tuple(r[a] for a in ('created','context','choice','rationale','expected'))).lastrowid
                for o in x['outcomes']:c.execute('INSERT INTO gut_outcomes(decision,created,verdict,observation) VALUES(?,?,?,?)',(ident,o['created'],o['verdict'],o['observation']))
                c.execute('INSERT INTO history_decision_sources VALUES(?,?,?,?,?)',(ident,checksum,r['id'],x['key'],teaching.canonical(x)))
            c.execute('INSERT INTO events(kind,detail,created) VALUES(?,?,?)',('history_sync',teaching.canonical({'archive':checksum,'selected':selected,'scope':SCOPE}),time.time()))
            if c.execute('PRAGMA integrity_check').fetchone()[0]!='ok':raise ValueError('Output integrity failed')
            c.commit()
        os.link(out,dest)
    return {'archive':checksum,'imported_decisions':len(selected),'output':str(dest),'scope':SCOPE}

def inventory(m):
    with m.db() as c:ensure(c)
    return {'branches':m.rows('SELECT digest,created,identity,fingerprint,inventory,length(snapshot) AS bytes FROM history_branches ORDER BY created'), 'decision_sources':m.rows('SELECT decision,branch,original_decision,source_key FROM history_decision_sources ORDER BY decision'),'scope':SCOPE}

def recover(database,checksum,output,authorize=False):
    if authorize is not True:raise ValueError('Explicit recovery authorization required')
    dest=Path(output).resolve()
    if dest.exists():raise FileExistsError(dest)
    with closing(connect(database)) as c:
        r=c.execute('SELECT snapshot,fingerprint,identity FROM history_branches WHERE digest=?',(checksum,)).fetchone()
        if not r or sha(r[0])!=checksum:raise ValueError('Missing or corrupt archive')
        dest.parent.mkdir(parents=True,exist_ok=True)
        with tempfile.TemporaryDirectory(prefix='.heelkawn-recover-',dir=dest.parent) as d:
            p=Path(d)/'snapshot.db';p.write_bytes(r[0])
            if inspect(p)['fingerprint']!=r[1] or teaching.read(p)['identity']!=r[2]:raise ValueError('Archive content mismatch')
            os.link(p,dest)
    return str(dest)

def main():
    a=argparse.ArgumentParser(description=SCOPE);s=a.add_subparsers(dest='command',required=True)
    for n in ('plan','apply'):
        p=s.add_parser(n)
        for arg in ('base','target','incoming','review'):p.add_argument(arg)
        if n=='apply':
            for arg in ('output','resolutions','selected'):p.add_argument(arg)
            p.add_argument('--authorize',action='store_true')
    p=s.add_parser('recover');p.add_argument('database');p.add_argument('digest');p.add_argument('output');p.add_argument('--authorize',action='store_true')
    x=a.parse_args();load=lambda p:json.loads(Path(p).read_text(encoding='utf-8'))
    if x.command=='plan':
        with open(x.review,'x',encoding='utf-8') as f:json.dump(plan(x.base,x.target,x.incoming),f,indent=2,ensure_ascii=False)
    elif x.command=='apply':print(json.dumps(reconcile(x.base,x.target,x.incoming,x.output,load(x.review),load(x.resolutions),load(x.selected),x.authorize),indent=2))
    else:print(recover(x.database,x.digest,x.output,x.authorize))
if __name__=='__main__':main()
