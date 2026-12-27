"""Opt-in reference only. No game mutation, model calls, HTTP or existing DB migration.
Run registration and event emission MUST be restricted to the authoritative host.
"""
import json
from pathlib import Path
from Review.HK250E.stage2_ledger import canonical, digest, transaction, scope, tick, ident, require
from Review.HK254G.lifecycle import STAGES, verify_payload
from project_reasoning import qmap

SCHEMA='heelkawn.physical-evidence/2'
FIELDS={'schema','scope','seq','tick','kind','attempt','binding','result','payload'}
BINDING={'project','target','incarnation','stage','expectedCost'}

def envelope(e):
    require(isinstance(e,dict) and set(e)==FIELDS and e['schema']==SCHEMA,'envelope')
    scope(e['scope']); require(e['scope']['world']!=e['scope']['run'],'separate world/run IDs'); require(tick(e['seq']) and e['seq']>0 and tick(e['tick']),'sequence/tick')
    require(e['kind'] in ('scope','intent','outcome'),'kind')
    if e['kind']=='scope':
        require(all(e[k] is None for k in ('attempt','binding','result','payload')),'scope event fields')
    else:
        b=e['binding']; require(ident(e['attempt']) and isinstance(b,dict) and set(b)==BINDING,'attempt/binding')
        require(all(ident(b[k]) for k in ('project','target','incarnation')) and b['stage'] in STAGES,'binding values')
        cost=qmap(b['expectedCost']); require(isinstance(b['expectedCost'],dict) and (bool(cost) and all(n>0 for n in cost.values()) if b['stage']=='payment' else not cost),'expected cost')
        if e['kind']=='intent': require(e['result'] is None and e['payload'] is None,'intent fields')
        else:
            require(e['result'] in ('success','blocked','interrupted','unknown'),'outcome result')
            require(verify_payload(b['stage'],e['payload']) if e['result']=='success' else e['payload']=={},'outcome measurement')
            if e['result']=='success' and b['stage']=='payment': require(e['payload']['cost']==cost,'payment differs from bound intent')
    raw=canonical(e);require(len(raw.encode())<=8192,'event bounds');return raw

def ack(e):
    return {'world':e['scope']['world'],'run':e['scope']['run'],'seq':e['seq'],'digest':digest(e),'committed':True}

class Receiver:
    def __init__(self,path):
        self.path=Path(path)
        with transaction(self.path) as c:
            c.execute('CREATE TABLE IF NOT EXISTS streams(world TEXT,run TEXT,last_seq INTEGER NOT NULL,last_tick INTEGER NOT NULL,closed INTEGER NOT NULL DEFAULT 0,PRIMARY KEY(world,run))')
            c.execute('CREATE TABLE IF NOT EXISTS events(world TEXT,run TEXT,seq INTEGER,packet TEXT NOT NULL,PRIMARY KEY(world,run,seq))')
            c.execute('CREATE TABLE IF NOT EXISTS actors(world TEXT,run TEXT,actor TEXT,scope TEXT NOT NULL,PRIMARY KEY(world,run,actor))')
            c.execute('CREATE TABLE IF NOT EXISTS attempts(world TEXT,run TEXT,id TEXT,scope TEXT NOT NULL,binding TEXT NOT NULL,state TEXT NOT NULL,first_seq INTEGER NOT NULL,last_seq INTEGER NOT NULL,PRIMARY KEY(world,run,id))')
            c.execute('CREATE TABLE IF NOT EXISTS payments(world TEXT,target TEXT,incarnation TEXT,run TEXT,seq INTEGER,PRIMARY KEY(world,target,incarnation))')
    def register_run(self,world,run):
        """Trusted host lifecycle only; never call from model or unauthenticated packet."""
        require(ident(world) and ident(run) and world!=run,'run identifiers')
        with transaction(self.path) as c:
            row=c.execute('SELECT closed FROM streams WHERE world=? AND run=?',(world,run)).fetchone()
            if row: require(not row['closed'],'run closed')
            else:
                require(not c.execute('SELECT 1 FROM streams WHERE world=? AND closed=0',(world,)).fetchone(),'world already has active run')
                c.execute('INSERT INTO streams VALUES(?,?,0,0,0)',(world,run))
    def close_run(self,world,run):
        """Retire only after reconciliation. Undelivered events after retirement remain unknown."""
        with transaction(self.path) as c:
            require(c.execute('UPDATE streams SET closed=1 WHERE world=? AND run=?',(world,run)).rowcount==1,'unknown run')
            c.execute("UPDATE attempts SET state='unknown' WHERE world=? AND run=? AND state='pending'",(world,run))
    def accept(self,e):
        raw=envelope(e);s=e['scope'];w,r,a=(s[k] for k in ('world','run','actor')); key=(w,r);seq=e['seq'];ss=canonical(s)
        with transaction(self.path) as c:
            prior=c.execute('SELECT packet FROM events WHERE world=? AND run=? AND seq=?',(*key,seq)).fetchone()
            if prior:
                require(prior['packet']==raw,'conflicting event reuse')
                return ack(e)
            stream=c.execute('SELECT * FROM streams WHERE world=? AND run=?',key).fetchone()
            require(stream and not stream['closed'],'unregistered/closed run')
            require(seq==stream['last_seq']+1,'sequence gap')
            require(e['tick']>=stream['last_tick'],'tick regression')
            prev=c.execute('SELECT scope FROM actors WHERE world=? AND run=? AND actor=?',(*key,a)).fetchone()
            if e['kind']=='scope':
                if prev:
                    old=json.loads(prev['scope'])
                    require(s['body']>=old['body'] and s['control']>=old['control'] and s!=old,'nonadvancing scope')
                    # Absence of a terminal physical measurement is not an observed interruption.
                    c.execute("UPDATE attempts SET state='unknown' WHERE world=? AND run=? AND scope=? AND state='pending'",(*key,prev['scope']))
                c.execute('INSERT INTO actors VALUES(?,?,?,?) ON CONFLICT(world,run,actor) DO UPDATE SET scope=excluded.scope',(*key,a,ss))
            else:
                require(prev and prev['scope']==ss,'stale/unregistered actor scope')
                aid=e['attempt'];b=e['binding'];bs=canonical(b)
                row=c.execute('SELECT * FROM attempts WHERE world=? AND run=? AND id=?',(*key,aid)).fetchone()
                if e['kind']=='intent':
                    require(row is None,'attempt reuse')
                    c.execute('INSERT INTO attempts VALUES(?,?,?,?,?,?,?,?)',(*key,aid,ss,bs,'pending',seq,seq))
                else:
                    require(row and row['state']=='pending' and row['scope']==ss and row['binding']==bs,'no matching pending intent')
                    if b['stage']=='payment' and e['result']=='success':
                        require(not c.execute('SELECT 1 FROM payments WHERE world=? AND target=? AND incarnation=?',(w,b['target'],b['incarnation'])).fetchone(),'duplicate observed component payment')
                        c.execute('INSERT INTO payments VALUES(?,?,?,?,?)',(w,b['target'],b['incarnation'],r,seq))
                    c.execute('UPDATE attempts SET state=?,last_seq=? WHERE world=? AND run=? AND id=?',(e['result'],seq,*key,aid))
            c.execute('INSERT INTO events VALUES(?,?,?,?)',(*key,seq,raw))
            c.execute('UPDATE streams SET last_seq=?,last_tick=? WHERE world=? AND run=?',(seq,e['tick'],*key))
        return ack(e)
    def summary(self,s,project,target,incarnation):
        scope(s); require(all(ident(i) for i in (project,target,incarnation)),'summary binding')
        out={k:[] for k in sorted(STAGES)}
        with transaction(self.path) as c:
            for row in c.execute('SELECT * FROM attempts WHERE world=? AND run=? AND scope=? ORDER BY first_seq',(s['world'],s['run'],canonical(s))):
                b=json.loads(row['binding'])
                if (b['project'],b['target'],b['incarnation'])==(project,target,incarnation):
                    out[b['stage']].append({'attempt':row['id'],'status':'unknown' if row['state']=='pending' else row['state'],'intentSeq':row['first_seq'],'lastSeq':row['last_seq']})
        return out

class Sender:
    """Durable transport-only reference. Host must persist intent BEFORE physical work.
    Retrying pending packets never calls executor. No claim of atomicity with Roblox.
    """
    def __init__(self,path,world,run):
        require(ident(world) and ident(run) and world!=run,'sender scope');self.path=Path(path);self.key=(world,run)
        with transaction(self.path) as c:
            c.execute('CREATE TABLE IF NOT EXISTS sender(world TEXT,run TEXT,last_seq INTEGER,last_tick INTEGER,PRIMARY KEY(world,run))')
            c.execute('CREATE TABLE IF NOT EXISTS outgoing(world TEXT,run TEXT,seq INTEGER,packet TEXT,acked INTEGER DEFAULT 0,PRIMARY KEY(world,run,seq))')
            c.execute('INSERT OR IGNORE INTO sender VALUES(?,?,0,0)',self.key)
    def append(self,s,at,kind,attempt=None,binding=None,result=None,payload=None):
        scope(s);require((s['world'],s['run'])==self.key,'sender scope mismatch')
        with transaction(self.path) as c:
            row=c.execute('SELECT last_seq,last_tick FROM sender WHERE world=? AND run=?',self.key).fetchone()
            require(tick(at) and at>=row['last_tick'],'sender tick regression')
            e=dict(schema=SCHEMA,scope=s,seq=row['last_seq']+1,tick=at,kind=kind,attempt=attempt,binding=binding,result=result,payload=payload)
            raw=envelope(e)
            c.execute('INSERT INTO outgoing VALUES(?,?,?,?,0)',(*self.key,e['seq'],raw))
            c.execute('UPDATE sender SET last_seq=?,last_tick=? WHERE world=? AND run=?',(e['seq'],at,*self.key))
        return json.loads(raw)
    def pending(self,limit=20):
        require(type(limit) is int and 1<=limit<=20,'batch limit')
        with transaction(self.path) as c:
            return [json.loads(x['packet']) for x in c.execute('SELECT packet FROM outgoing WHERE world=? AND run=? AND acked=0 ORDER BY seq LIMIT ?',(*self.key,limit))]
    def acknowledge(self,a):
        require(isinstance(a,dict) and set(a)=={'world','run','seq','digest','committed'} and (a['world'],a['run'])==self.key and tick(a['seq']) and a['committed'] is True,'ack scope/shape')
        with transaction(self.path) as c:
            row=c.execute('SELECT packet FROM outgoing WHERE world=? AND run=? AND seq=?',(*self.key,a['seq'])).fetchone()
            require(row and ack(json.loads(row['packet']))==a,'ack digest')
            c.execute('UPDATE outgoing SET acked=1 WHERE world=? AND run=? AND seq=?',(*self.key,a['seq']))
