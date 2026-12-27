"""Reference evidence journal. Distinct host event contracts, not automatic learning.
Trusted source events only. Never replay physical execution. Separate SQLite file.
"""
import json
from Review.HK250E.stage2_ledger import transaction, canonical, digest, scope, tick, ident, require
from project_reasoning import qmap

STAGES={'payment','geometry','access','use'}
OPS={'payment':'place','geometry':'construct','access':'approach','use':'use'}
KEYS={'proposal','option','scope','project','target','incarnation','operation','stage','expectedCost'}

def verify_payload(stage,p):
    if not isinstance(p,dict):return False
    try:
        if stage=='payment':
            if set(p)!={'cost','before','after','placed'} or p['placed'] is not True:return False
            cost,before,after=(qmap(p[k]) for k in ('cost','before','after'))
            return bool(cost) and all(n>0 for n in cost.values()) and set(before)==set(after) and set(cost)<=set(before) and all(before[k]-after[k]==cost.get(k,0) for k in before)
        if stage=='geometry':return set(p)=={'completed','revision'} and p['completed'] is True and tick(p['revision'])
        if stage=='access':return set(p)=={'reached','revision'} and p['reached'] is True and tick(p['revision'])
        if stage=='use':
            # Artifact output (e.g. a tool) is not a stack count. Require a new ID,
            # exact before/after artifact membership and measured input debit.
            if set(p)=={'success','artifact','beforeIds','afterIds','cost','before','after'}:
                before,after=p['beforeIds'],p['afterIds']; a=p['artifact']
                if p['success'] is not True or not ident(a) or not all(isinstance(v,list) and len(v)<=128 and all(ident(i) for i in v) and len(v)==len(set(v)) for v in (before,after)):return False
                if a in before or set(after)!=set(before)|{a}:return False
                return verify_payload('payment',{'placed':True,'cost':p['cost'],'before':p['before'],'after':p['after']})
            if set(p)!={'success','output','before','after'} or p['success'] is not True:return False
            out,before,after=(qmap(p[k]) for k in ('output','before','after'))
            return bool(out) and all(n>0 for n in out.values()) and set(before)==set(after) and set(out)<=set(before) and all(after[k]-before[k]==out.get(k,0) for k in before)
    except (ValueError,TypeError,KeyError):return False
    return False

class Journal:
    def __init__(self,path,exact_path):
        from pathlib import Path
        require(Path(path).resolve()!=Path(exact_path).resolve(),'separate database')
        self.path=path;self.exact=exact_path
        with transaction(path) as c:
            c.execute('CREATE TABLE IF NOT EXISTS binding(proposal TEXT NOT NULL, stage TEXT NOT NULL, packet TEXT NOT NULL, PRIMARY KEY(proposal,stage))')
            c.execute('CREATE TABLE IF NOT EXISTS evidence(id TEXT PRIMARY KEY, proposal TEXT NOT NULL, stage TEXT NOT NULL, packet TEXT NOT NULL, UNIQUE(proposal,stage))')
    def _exact(self,proposal):
        import sqlite3
        from pathlib import Path
        from contextlib import closing
        with closing(sqlite3.connect(Path(self.exact).resolve().as_uri()+'?mode=ro',uri=True)) as c:
            return c.execute('SELECT packet,state,entered,last_tick FROM proposals WHERE id=?',(proposal,)).fetchone()
    def bind(self,b):
        require(isinstance(b,dict) and set(b)==KEYS,'binding shape');scope(b['scope'])
        require(all(ident(b[k]) for k in ('proposal','option','project','target','incarnation')) and b['stage'] in STAGES and b['operation']==OPS[b['stage']],'binding fields')
        cost=qmap(b['expectedCost']);require((bool(cost) and all(n>0 for n in cost.values())) if b['stage']=='payment' else not cost,'expected debit')
        with transaction(self.path) as c:
            old=c.execute('SELECT packet FROM binding WHERE proposal=? AND stage=?',(b['proposal'],b['stage'])).fetchone()
            require(not old or old[0]==canonical(b),'binding conflict')
            if not old:
                r=self._exact(b['proposal']);require(r is not None,'proposal not registered');p=json.loads(r[0]);require(r[1] in ('generated','bound') and p['scope']==b['scope'] and p['chosen']==b['option'],'binding mismatch or too late')
                c.execute('INSERT INTO binding VALUES(?,?,?)',(b['proposal'],b['stage'],canonical(b)))
    def accept(self,e):
        require(isinstance(e,dict) and set(e)=={'id','binding','tick','result','payload'},'event envelope')
        require(ident(e['id']) and tick(e['tick']) and e['result'] in ('success','blocked','interrupted'),'event values')
        require(len(canonical(e))<=8192 and isinstance(e['binding'],dict) and set(e['binding'])==KEYS,'event size/binding')
        b=e['binding'];require(ident(b['proposal']) and isinstance(b['stage'],str) and b['stage'] in STAGES,'binding key');raw=canonical(e)
        with transaction(self.path) as c:
            duplicate=c.execute('SELECT packet FROM evidence WHERE id=?',(e['id'],)).fetchone()
            if duplicate:
                require(duplicate[0]==raw,'event conflict');return {'id':e['id'],'digest':digest(e),'committed':True}
            match=c.execute('SELECT packet FROM binding WHERE proposal=? AND stage=?',(b['proposal'],b['stage'])).fetchone();require(match and match[0]==canonical(b),'exact project/target binding mismatch')
            r=self._exact(b['proposal']);require(r and r[2] is not None and r[2]<=e['tick']<=r[3],'await committed entry/outcome')
            require(r[1] in ('completed','failed','interrupted','unknown'),'await terminal outcome')
            if e['result']=='success':
                require(r[1]=='completed' and verify_payload(b['stage'],e['payload']),'unverified success')
                if b['stage']=='payment':
                    require(e['payload']['cost']==b['expectedCost'],'cost mismatch')
                    # New component incarnation must not be paid twice across proposals.
                    for (prior,) in c.execute('SELECT packet FROM evidence'):
                        v=json.loads(prior);z=v['binding']
                        require(not(v['result']=='success' and z['stage']=='payment' and z['scope']['world']==b['scope']['world'] and z['scope']['run']==b['scope']['run'] and (z['target'],z['incarnation'])==(b['target'],b['incarnation'])),'duplicate component payment')
            else:require(e['payload']=={} and r[1]=={'blocked':'failed','interrupted':'interrupted'}[e['result']],'negative evidence/terminal mismatch')
            c.execute('INSERT INTO evidence VALUES(?,?,?,?)',(e['id'],b['proposal'],b['stage'],raw))
        return {'id':e['id'],'digest':digest(e),'committed':True}
    def summary(self,s,project,target,incarnation):
        scope(s);require(all(ident(x) for x in (project,target,incarnation)),'summary key')
        out={k:{'status':'unknown','refs':[]} for k in sorted(STAGES)}
        with transaction(self.path) as c:
            for (raw,) in c.execute('SELECT packet FROM evidence ORDER BY rowid'):
                e=json.loads(raw);b=e['binding']
                if (b['scope'],b['project'],b['target'],b['incarnation'])!=(s,project,target,incarnation):continue
                v=out[b['stage']];v['status']='observed_success' if e['result']=='success' else e['result'];v['refs'].append(e['id'])
        return out
