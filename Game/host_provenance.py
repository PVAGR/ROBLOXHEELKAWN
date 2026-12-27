"""HK257J: host-reported lineage, never physical mutation durability or authentication."""
import json, re, sqlite3
from pathlib import Path

BASE={'schema','world','branch','run','origin','snapshotStorage','mutationJournal'}
PARENT={'parentBranch','parentRun','restoredTick'}
SCHEMA='heelkawn.host-context/1'

def guid(v):
    return isinstance(v,str) and re.fullmatch('[0-9a-f]{32}',v) is not None

def tick(v):
    return type(v) is int and 0<=v<10**12

def validate_host(p):
    if 'hostContext' not in p: return None
    c=p['hostContext']; origin=c.get('origin') if isinstance(c,dict) else None
    extra=PARENT if origin=='fork' else {'restoredTick'} if origin=='legacy_restore' else set()
    if not isinstance(c,dict) or set(c)!=BASE|extra or c['schema']!=SCHEMA or origin not in ('fresh','legacy_restore','fork'):
        raise ValueError('host context envelope')
    if not all(guid(c[k]) for k in ('world','branch','run')) or len({c[k] for k in ('world','branch','run')})!=3 or c['run']!=p['worldSession']:
        raise ValueError('host context identity')
    if c['snapshotStorage'] not in ('unavailable','available_not_verified') or c['mutationJournal']!='unavailable':
        raise ValueError('unsupported host persistence claim')
    if origin!='fresh' and (not tick(c['restoredTick']) or c['restoredTick']>p['tick']):
        raise ValueError('host restore tick')
    if origin=='fork' and (not all(guid(c[k]) for k in ('parentBranch','parentRun')) or len({c[k] for k in ('world','branch','run','parentBranch','parentRun')})!=5):
        raise ValueError('host parent identity')
    return c

def bind_run(root,p):
    """Atomic consistency fence across residents. Not a credential or ownership proof.
    No adoption of legacy memories or replay of physical events.
    """
    c=validate_host(p)
    run=p['worldSession']
    if not guid(run):raise ValueError('invalid run')
    value=json.dumps(c,sort_keys=True,separators=(',',':'))
    root=Path(root);root.mkdir(parents=True,exist_ok=True)
    db=sqlite3.connect(root/'Host_Run_Provenance_257J.sqlite3',timeout=10)
    try:
        with db:
            db.execute('CREATE TABLE IF NOT EXISTS host_runs(run TEXT PRIMARY KEY,context TEXT NOT NULL)')
            db.execute('BEGIN IMMEDIATE')
            old=db.execute('SELECT context FROM host_runs WHERE run=?',(run,)).fetchone()
            if old is None:
                db.execute('INSERT INTO host_runs VALUES(?,?)',(run,value))
            elif old[0]!=value:raise ValueError('host run context changed; use a fresh run')
    finally:db.close()
    return c
