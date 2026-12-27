"""Review-only Stage 2 candidate. No network listener, model, or legacy DB access.
Trusted host supplies scope, exact offered option tokens, executor events and measurements.
ACK means committed storage, not permission to execute. Use a new dedicated database.
"""
import contextlib, hashlib, json, math, sqlite3

SCHEMA='heelkawn.receipt/1'
TERMINALS={'completed','failed','interrupted','unknown','rejected'}
SCOPE=('world','run','actor','body','control')

def canonical(x):
    return json.dumps(x,sort_keys=True,separators=(',',':'),ensure_ascii=True,allow_nan=False)
def digest(x): return hashlib.sha256(canonical(x).encode()).hexdigest()
def require(x,msg):
    if not x: raise ValueError(msg)
def ident(x): return isinstance(x,str) and 0<len(x)<=160 and bool(x.strip())
def tick(x): return type(x) is int and 0<=x<10**12
def number(x): return type(x) in (int,float) and math.isfinite(x) and abs(x)<=10**12
def scope(s):
    require(isinstance(s,dict) and set(s)==set(SCOPE),'scope fields')
    require(all(ident(s[k]) for k in SCOPE[:3]) and all(tick(s[k]) for k in SCOPE[3:]),'scope values')
def prediction(p):
    if p is None: return
    require(isinstance(p,dict) and set(p)=={'metric','target','unit','op','value','through'},'prediction fields')
    require(all(ident(p[k]) for k in ('metric','target','unit')) and p['op'] in ('eq','ge','le') and number(p['value']) and tick(p['through']),'prediction values')
def grade(p,m,entered,end,status):
    if p is None or entered is None or status not in ('completed','failed') or not isinstance(m,dict): return 'indeterminate'
    if set(m)!={'metric','target','unit','value','tick'} or not number(m['value']) or not tick(m['tick']): return 'indeterminate'
    if any(m[k]!=p[k] for k in ('metric','target','unit')) or not entered<=m['tick']<=min(end,p['through']): return 'indeterminate'
    v,w=m['value'],p['value']; return 'supported' if {'eq':v==w,'ge':v>=w,'le':v<=w}[p['op']] else 'contradicted'

@contextlib.contextmanager
def transaction(path):
    c=sqlite3.connect(path,timeout=10); c.row_factory=sqlite3.Row
    try:
        c.execute('PRAGMA synchronous=FULL'); c.execute('BEGIN IMMEDIATE'); yield c; c.commit()
    except BaseException: c.rollback(); raise
    finally: c.close()

class Ledger:
    def __init__(self,path):
        self.path=path
        with transaction(path) as c:
            c.execute('CREATE TABLE IF NOT EXISTS proposals(id TEXT PRIMARY KEY, packet TEXT NOT NULL, state TEXT NOT NULL, seq INTEGER NOT NULL, last_tick INTEGER NOT NULL, entered INTEGER, grade TEXT)')
            c.execute('CREATE TABLE IF NOT EXISTS events(event_id TEXT PRIMARY KEY, proposal TEXT NOT NULL, seq INTEGER NOT NULL, packet TEXT NOT NULL, UNIQUE(proposal,seq))')
    def register(self,p):
        require(isinstance(p,dict) and set(p)=={'schema','proposal','scope','observed','expires','offered','chosen','prediction'},'proposal fields')
        require(p['schema']==SCHEMA and ident(p['proposal']),'proposal id'); scope(p['scope'])
        require(tick(p['observed']) and tick(p['expires']) and p['observed']<=p['expires'],'proposal ticks')
        o=p['offered']; require(isinstance(o,list) and 1<=len(o)<=40 and all(ident(x) for x in o) and len(set(o))==len(o) and p['chosen'] in o,'exact option')
        prediction(p['prediction']); require(p['prediction'] is None or p['prediction']['through']>=p['observed'],'prediction window')
        raw=canonical(p)
        with transaction(self.path) as c:
            r=c.execute('SELECT packet FROM proposals WHERE id=?',(p['proposal'],)).fetchone()
            if r: require(r['packet']==raw,'proposal conflict')
            else: c.execute('INSERT INTO proposals VALUES(?,?,\'generated\',0,?,NULL,NULL)',(p['proposal'],raw,p['observed']))
        return {'proposal':p['proposal'],'digest':digest(p),'committed':True}
    def accept(self,e):
        require(isinstance(e,dict) and set(e)=={'schema','event','proposal','scope','option','seq','tick','kind','reason','measurement'},'event fields')
        require(e['schema']==SCHEMA and all(ident(e[k]) for k in ('event','proposal','option','kind','reason')) and tick(e['seq']) and e['seq']>0 and tick(e['tick']),'event values'); scope(e['scope'])
        require(e['measurement'] is None or (isinstance(e['measurement'],dict) and len(canonical(e['measurement']))<=2048),'measurement bounds')
        raw=canonical(e); require(len(raw)<=8192,'event bounds')
        with transaction(self.path) as c:
            duplicate=c.execute('SELECT packet FROM events WHERE event_id=?',(e['event'],)).fetchone()
            if duplicate: require(duplicate['packet']==raw,'event id conflict')
            else:
                r=c.execute('SELECT * FROM proposals WHERE id=?',(e['proposal'],)).fetchone(); require(r is not None,'unknown proposal; retry after registration')
                p=json.loads(r['packet']); require(e['scope']==p['scope'] and e['option']==p['chosen'],'scope or exact option mismatch')
                require(e['seq']==r['seq']+1,'sequence gap or conflict; retry missing predecessor')
                require(e['tick']>=r['last_tick'],'tick regression'); state=r['state']; k=e['kind']; ent=r['entered']; g=None
                require(state not in TERMINALS,'already terminal')
                if k=='bound': require(state=='generated' and e['tick']<=p['expires'],'invalid or expired binding')
                elif k=='entered': require(state=='bound' and e['tick']<=p['expires'],'invalid or expired entry'); ent=e['tick']
                elif k in ('completed','failed'): require(state=='entered','no executor entry')
                elif k=='rejected': require(state=='generated','rejection after binding')
                elif k not in ('unknown','interrupted'): raise ValueError('invalid transition')
                require(k in TERMINALS or e['measurement'] is None,'nonterminal measurement')
                if k in TERMINALS: g=grade(p['prediction'],e['measurement'],ent,e['tick'],k)
                c.execute('INSERT INTO events VALUES(?,?,?,?)',(e['event'],e['proposal'],e['seq'],raw))
                c.execute('UPDATE proposals SET state=?,seq=?,last_tick=?,entered=?,grade=? WHERE id=?',(k,e['seq'],e['tick'],ent,g,e['proposal']))
        return {'event':e['event'],'digest':digest(e),'committed':True}
    def state(self,p):
        with transaction(self.path) as c:
            r=c.execute('SELECT state,seq,last_tick,entered,grade FROM proposals WHERE id=?',(p,)).fetchone(); return dict(r) if r else None

class Outbox:
    """Reference disk-backed sender only; Studio must supply its own durable storage.
    No claim that host execution and enqueue are atomic. Never replay physical actions.
    """
    def __init__(self,path):
        self.path=path
        with transaction(path) as c: c.execute('CREATE TABLE IF NOT EXISTS outbox(id TEXT PRIMARY KEY,packet TEXT NOT NULL,acked INTEGER NOT NULL DEFAULT 0)')
    def enqueue(self,e):
        with transaction(self.path) as c:
            r=c.execute('SELECT packet FROM outbox WHERE id=?',(e['event'],)).fetchone(); raw=canonical(e)
            if r: require(r['packet']==raw,'outbox conflict')
            else: c.execute('INSERT INTO outbox(id,packet) VALUES(?,?)',(e['event'],raw))
    def pending(self):
        with transaction(self.path) as c: return [json.loads(r['packet']) for r in c.execute('SELECT packet FROM outbox WHERE acked=0 ORDER BY rowid')]
    def ack(self,a):
        with transaction(self.path) as c:
            r=c.execute('SELECT packet FROM outbox WHERE id=?',(a['event'],)).fetchone(); require(r and a.get('committed') is True and a.get('digest')==digest(json.loads(r['packet'])),'invalid ACK'); c.execute('UPDATE outbox SET acked=1 WHERE id=?',(a['event'],))
