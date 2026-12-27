"""Local, append-only, user-authored writings. No external publication or model-authored promotion."""
import hashlib,json,re,time
from inheritance import terms
SCOPE='Creator-provided personal writing; private local archive; claims not independently verified.'
def digest(title,body):return hashlib.sha256(json.dumps([title,body],ensure_ascii=False,separators=(',',':')).encode('utf-8')).hexdigest()
class CreatorWritings:
    def __init__(self,mind):
        self.m=mind
        with mind.db() as c:c.executescript('''CREATE TABLE IF NOT EXISTS creator_writings(id INTEGER PRIMARY KEY, root INTEGER, replaces INTEGER, title TEXT NOT NULL, body TEXT NOT NULL, sha256 TEXT NOT NULL, created REAL NOT NULL); CREATE INDEX IF NOT EXISTS creator_writings_root ON creator_writings(root,id);''')
    def records(self):
        return self.m.rows('SELECT * FROM creator_writings ORDER BY id DESC')
    def current(self):
        return self.m.rows('SELECT w.* FROM creator_writings w JOIN (SELECT root,MAX(id) AS current_id FROM creator_writings GROUP BY root) c ON w.id=c.current_id ORDER BY w.id DESC')
    def save(self,title,body,replaces=None):
        if not isinstance(title,str) or not title.strip() or len(title)>200 or not isinstance(body,str) or not body.strip() or len(body)>30000:raise ValueError('Use a title of 1-200 characters and a writing of 1-30000 characters')
        if replaces is not None and type(replaces) is not int:raise ValueError('Invalid revision ID')
        h=digest(title,body)
        with self.m.db() as c:
            root=None
            if replaces is not None:
                old=c.execute('SELECT * FROM creator_writings WHERE id=?',(replaces,)).fetchone()
                if old is None or c.execute('SELECT MAX(id) FROM creator_writings WHERE root=?',(old['root'],)).fetchone()[0]!=replaces:raise ValueError('Revision is stale or missing; reload current writing')
                if old['sha256']==h:return dict(old)
                root=old['root']
            i=c.execute('INSERT INTO creator_writings(root,replaces,title,body,sha256,created) VALUES(?,?,?,?,?,?)',(root,replaces,title,body,h,time.time())).lastrowid
            if root is None:c.execute('UPDATE creator_writings SET root=? WHERE id=?',(i,i))
            return dict(c.execute('SELECT * FROM creator_writings WHERE id=?',(i,)).fetchone())
    def packet(self,query):
        # Explicit request or specific full title; do not inject all personal writings automatically.
        low=query.casefold(); explicit=bool(re.search(r'\b(?:my (?:writing|writings|personal records)|creator[’\']?s (?:writing|writings|records))\b',low)) or low.startswith('inheritance:')
        q=set(terms(query));out=[]
        for r in self.current():
            if digest(r['title'],r['body'])!=r['sha256']:continue
            title=r['title'].casefold().strip();named=len(terms(title))>=2 and bool(re.search(r'(?<!\w)'+re.escape(title)+r'(?!\w)',low))
            if not explicit and not named:continue
            match=len(q&set(terms(r['title']+' '+r['body'])))
            if match or named:
                # Prefer a source paragraph with actual query overlap, not an invented summary.
                paras=[p for p in re.split(r'\n\s*\n',r['body']) if p.strip()]
                offset=max(range(len(paras)),key=lambda i:(len(q&set(terms(paras[i]))),-i)) if paras else 0
                text=paras[offset] if paras else r['body']
                out.append((int(named),match,r['id'],{'ref':'creator-writing:'+str(r['id']),'root':r['root'],'replaces':r['replaces'],'title':r['title'],'sha256':r['sha256'],'paragraph':offset+1,'text':text[:1000],'excerpt':len(text)>1000,'scope':SCOPE}))
        return [x[3] for x in sorted(out,reverse=True)[:2]]
