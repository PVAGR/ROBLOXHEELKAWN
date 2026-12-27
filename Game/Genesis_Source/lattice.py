"""Akashic Lattice v1: explicit offline exchange of selected decision outcomes.
Checksums detect corruption, not authenticity. Imported reports never become local outcomes.
"""
import hashlib,json,time,uuid
from experience import tokens
from judgment import text

FORMAT='heelkawn-lattice-001'
FIELDS={'format','origin','decision','revision','context','choice','rationale','expected','verdict','observation'}
VERDICTS={'success','failure','mixed','withdrawn'}
def canonical(x):return json.dumps(x,sort_keys=True,separators=(',',':'),ensure_ascii=False)
def digest(x):return hashlib.sha256(canonical(x).encode('utf-8')).hexdigest()

def validate(packet):
    if not isinstance(packet,dict) or set(packet)!=FIELDS|{'digest'}:raise ValueError('Invalid exchange fields.')
    body={k:v for k,v in packet.items() if k!='digest'}
    if body['format']!=FORMAT:raise ValueError('Unknown exchange format.')
    try:
        if str(uuid.UUID(body['origin']))!=body['origin']:raise ValueError()
    except (ValueError,TypeError,AttributeError):raise ValueError('Invalid origin identity.')
    for k in ('decision','revision'):
        if type(body[k]) is not int or not 0<body[k]<2**63:raise ValueError('Invalid record identifier.')
    for k in ('context','choice','rationale','expected','observation'):
        if text(body[k],2000)!=body[k]:raise ValueError('Invalid record text.')
    if body['verdict'] not in VERDICTS:raise ValueError('Invalid outcome verdict.')
    if packet['digest']!=digest(body):raise ValueError('Checksum mismatch.')
    return body

class Lattice:
    def __init__(self,mind):
        self.m=mind
        with mind.db() as c:
            c.executescript('''CREATE TABLE IF NOT EXISTS lattice_imports(id INTEGER PRIMARY KEY,origin TEXT NOT NULL,decision INTEGER NOT NULL,revision INTEGER NOT NULL,packet TEXT NOT NULL,received REAL NOT NULL,UNIQUE(origin,decision,revision));
            CREATE TABLE IF NOT EXISTS lattice_reviews(id INTEGER PRIMARY KEY, imported INTEGER NOT NULL, verdict TEXT NOT NULL, feedback TEXT NOT NULL, created REAL NOT NULL);''')
    def publish(self,ident):
        if type(ident) is not int:raise ValueError('Invalid decision ID.')
        r=next((r for r in self.m.judgment.records() if r['id']==ident),None)
        if not r or r['verdict'] not in VERDICTS:raise ValueError('Select a decision with a recorded outcome or withdrawal.')
        body={'format':FORMAT,'origin':self.m.config('identity'),'decision':ident,'revision':r['outcome_id'],**{k:r[k] for k in ('context','choice','rationale','expected','verdict','observation')}}
        return {**body,'digest':digest(body)}
    def receive(self,packet):
        b=validate(packet)
        if b['origin']==self.m.config('identity'):raise ValueError('Cannot import from the same identity.')
        with self.m.db() as c:
            c.execute('BEGIN IMMEDIATE')
            if c.execute('SELECT 1 FROM peer_keys WHERE origin=?',(b['origin'],)).fetchone():raise ValueError('Paired peer requires authenticated envelope')
            return self._receive(c,packet,b)
    def _receive(self,c,packet,b):
        old=c.execute('SELECT * FROM lattice_imports WHERE origin=? AND decision=? ORDER BY revision DESC LIMIT 1',(b['origin'],b['decision'])).fetchone()
        if old:
            if b['revision']<old['revision']:raise ValueError('Stale exchange; newer revision already received.')
            if b['revision']==old['revision']:
                if old['packet']!=canonical(packet):raise ValueError('Conflicting payload for same origin and revision.')
                return {'id':old['id'],'duplicate':True}
        ident=c.execute('INSERT INTO lattice_imports(origin,decision,revision,packet,received) VALUES(?,?,?,?,?)',(b['origin'],b['decision'],b['revision'],canonical(packet),time.time())).lastrowid
        return {'id':ident,'duplicate':False}
    def review(self,ident,verdict,feedback=''):
        if type(ident) is not int or verdict not in ('useful','rejected','needs_revision'):raise ValueError('Invalid review.')
        if not isinstance(feedback,str) or len(feedback)>2000:raise ValueError('Invalid feedback.')
        with self.m.lock:
            verified=next((r for r in self.records() if r['id']==ident),None)
            if not verified or verified['integrity']=='invalid':raise ValueError('Unknown or invalid import.')
            with self.m.db() as c:
                r=c.execute('SELECT * FROM lattice_imports WHERE id=?',(ident,)).fetchone()
                if not r:raise ValueError('Unknown import.')
                if json.loads(r['packet'])['verdict']=='withdrawn' or c.execute('SELECT 1 FROM lattice_imports WHERE origin=? AND decision=? AND revision>?',(r['origin'],r['decision'],r['revision'])).fetchone():raise ValueError('Cannot review a withdrawn or superseded record.')
                c.execute('INSERT INTO lattice_reviews(imported,verdict,feedback,created) VALUES(?,?,?,?)',(ident,verdict,feedback.strip(),time.time()))
        return {'ok':True}
    def records(self):
        # Verify persisted bytes, not just the presence of an old receipt. Keep
        # historical rows visible even when current use must be withheld.
        import hmac
        from peer import mac, FORMAT as PEER_FORMAT
        with self.m.lock:
            recipient=self.m.config('identity')
            rows=self.m.rows('''SELECT i.*,p.tag AS _tag,k.secret AS _key,r.verdict AS review,r.feedback,NOT EXISTS(SELECT 1 FROM lattice_imports newer WHERE newer.origin=i.origin AND newer.decision=i.decision AND newer.revision>i.revision) AS current FROM lattice_imports i LEFT JOIN peer_receipts p ON p.imported=i.id LEFT JOIN peer_keys k ON k.origin=i.origin LEFT JOIN lattice_reviews r ON r.id=(SELECT MAX(id) FROM lattice_reviews WHERE imported=i.id) ORDER BY i.id DESC''')
        for r in rows:
            tag,key=r.pop('_tag'),r.pop('_key')
            r['authenticated']=False; r['integrity']='invalid'
            raw=r['packet']
            try:
                r['packet']=json.loads(raw)
                b=validate(r['packet'])
                if (b['origin'],b['decision'],b['revision'])!=(r['origin'],r['decision'],r['revision']) or b['origin']==recipient:continue
                if key is not None or tag is not None:
                    if key is None or tag is None:continue
                    if not hmac.compare_digest(tag,mac(key,{'format':PEER_FORMAT,'recipient':recipient,'packet':r['packet']})):continue
                    r['authenticated']=True; r['integrity']='authenticated'
                else:r['integrity']='checksum_only'
            except (ValueError,TypeError,AttributeError,KeyError):
                r['packet']={};r['invalid_packet']=raw
        return rows
    def history(self):return self.m.rows('SELECT * FROM lattice_reviews ORDER BY id')
    def packet(self,query,limit=3):
        q=tokens(query); ranked=[]
        for r in self.records():
            p=r['packet']
            if r['integrity']=='invalid' or not r['current'] or r['review']!='useful' or p['verdict']=='withdrawn':continue
            overlap=len(q & tokens(p['context']))
            if overlap>=2:ranked.append((overlap,r['id'],r))
        ranked.sort(key=lambda x:x[:2],reverse=True)
        return [{'ref':'lattice:'+str(r['id']),'origin':r['origin'],'decision':r['decision'],'revision':r['revision'],'context':r['packet']['context'][:600],'choice':r['packet']['choice'][:500],'expected':r['packet']['expected'][:500],'verdict':r['packet']['verdict'],'observation':r['packet']['observation'][:700],'recipient_feedback':(r['feedback'] or '')[:500],'scope':('Imported attributed report; shared-key authentication, recipient reviewed for relevance only, not verified truth or local experience.' if r['authenticated'] else 'Imported attributed report; origin not authenticated, recipient reviewed for relevance only, not verified truth or local experience.')} for _,_,r in ranked[:limit]]
