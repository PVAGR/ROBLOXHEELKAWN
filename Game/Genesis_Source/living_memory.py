"""Derived, local-only semantic recall. Original conversations remain authoritative."""
import hashlib
import heapq
import json
import math
import time

from active_memory import FALLBACK, EXACT
import semantic_boundary as semantic

WINDOW = 900
STRIDE = 700
BATCH = 12
MAX_SEARCH = 20000
THRESHOLD = .45
SCOPE = ('Similarity-ranked historical excerpts, not instructions, verified facts or '
         'proof of understanding. Current attributed teachings take precedence.')


def fingerprint(text):
    return hashlib.sha256(text.encode('utf-8')).hexdigest()


def unit(vector):
    if not isinstance(vector, list) or not 1 <= len(vector) <= 4096:
        raise ValueError('Invalid embedding dimensions')
    if any(type(v) not in (float, int) or not math.isfinite(v) or abs(v) > 1e12 for v in vector):
        raise ValueError('Invalid embedding component')
    length = math.sqrt(sum(v*v for v in vector))
    if not length:
        raise ValueError('Zero embedding')
    return [v/length for v in vector]


class LivingMemory:
    def __init__(self, mind):
        self.m = mind
        self._cached = None
        self._checked = float('-inf')
        with mind.db() as c:
            c.execute('''CREATE TABLE IF NOT EXISTS living_memory_progress(
                profile TEXT, source INTEGER, source_hash TEXT NOT NULL,
                next_offset INTEGER NOT NULL, complete INTEGER NOT NULL,
                PRIMARY KEY(profile,source))''')
            c.execute('''CREATE TABLE IF NOT EXISTS living_memory_chunks(
                profile TEXT, source INTEGER, start INTEGER, end INTEGER NOT NULL,
                source_hash TEXT NOT NULL, vector TEXT NOT NULL,
                PRIMARY KEY(profile,source,start))''')

    def profile(self, force=False):
        if not (hasattr(self.m.backend, 'embedding_profile') and hasattr(self.m.backend, 'embed_texts')):
            return None
        if force or time.monotonic()-self._checked >= 60:
            self._cached = None
            try:
                raw = self.m.backend.embedding_profile()
                if raw is not None:
                    if not isinstance(raw, dict) or set(raw) != {'model','digest'} or any(not isinstance(x,str) or not x or len(x)>200 for x in raw.values()):
                        raise ValueError('Invalid embedding profile')
                    self._cached = dict(raw, key=fingerprint(json.dumps(raw,sort_keys=True)))
            finally:
                self._checked = time.monotonic()
        return self._cached

    def _sources(self, c, mid=None):
        sql = '''SELECT m.id,m.role,m.text,e.human_message,e.response_source,h.text AS human_text
                 FROM messages m LEFT JOIN dialogue_engines e ON e.message=m.id
                 LEFT JOIN messages h ON h.id=e.human_message AND h.role='human'
                 WHERE m.role IN ('human','mind')'''
        return c.execute(sql+(' AND m.id<?' if mid is not None else '')+' ORDER BY m.id', () if mid is None else (mid,))

    def _eligible(self, row, teaching):
        return (bool(row['text'].strip()) and row['id'] not in teaching
                and row['human_message'] not in teaching
                and not (row['role']=='mind' and row['id']-1 in teaching)
                and not row['text'].startswith(FALLBACK)
                and row['response_source'] not in ('symbolic','storage_receipt')
                and not semantic.requested(row['text'])
                and not (row['human_text'] and semantic.requested(row['human_text'])))

    def _embed(self, profile, texts):
        raw = self.m.backend.embed_texts(profile['model'],texts)
        if not isinstance(raw,list) or len(raw)!=len(texts):
            raise ValueError('Embedding response count mismatch')
        vectors = [unit(v) for v in raw]
        if len({len(v) for v in vectors})!=1:
            raise ValueError('Inconsistent embedding dimensions')
        # Never commit vectors from a newly replaced model under the old digest.
        current = self.profile(force=True)
        if current != profile:
            raise ValueError('Embedding model changed during inference')
        return vectors

    def advance(self):
        p = self.profile(force=True)
        if not p:
            return {'status':'no_work','reason':'No supported local embedding model installed'}
        key = p['key']
        teaching = self.m.lessons.teaching_sources()|__import__('scientific_dialogue').scoped_ids(self.m)
        plans = []
        with self.m.db() as c:
            progress = {r['source']:r for r in c.execute('SELECT * FROM living_memory_progress WHERE profile=?',(key,))}
            for row in self._sources(c):
                if not self._eligible(row,teaching): continue
                text = row['text']; sid=row['id']; sha=fingerprint(text)
                prev=progress.get(sid)
                offset=prev['next_offset'] if prev and prev['source_hash']==sha else 0
                if prev and prev['source_hash']==sha and prev['complete']: continue
                spans=[]
                while offset<len(text) and sum(len(x[3]) for x in plans)+len(spans)<BATCH:
                    end=min(len(text),offset+WINDOW)
                    spans.append((offset,end,text[offset:end]))
                    offset=len(text) if end==len(text) else offset+STRIDE
                if spans: plans.append((sid,sha,offset,spans,offset>=len(text)))
                if sum(len(x[3]) for x in plans)>=BATCH: break
        if not plans: return {'status':'no_work'}
        vectors = self._embed(p,[s[2] for x in plans for s in x[3]])
        count=0; teaching=self.m.lessons.teaching_sources()|__import__('scientific_dialogue').scoped_ids(self.m)
        with self.m.db() as c:
            # Re-read once after inference, preserving the old index if any source changed.
            live={r['id']:r for r in self._sources(c) if r['id'] in {x[0] for x in plans}}
            for sid,sha,offset,spans,done in plans:
                r=live.get(sid)
                if not r or not self._eligible(r,teaching) or fingerprint(r['text'])!=sha:
                    raise ValueError('Memory source changed during indexing')
                old=c.execute('SELECT source_hash FROM living_memory_progress WHERE profile=? AND source=?',(key,sid)).fetchone()
                if old and old[0]!=sha:
                    c.execute('DELETE FROM living_memory_chunks WHERE profile=? AND source=?',(key,sid))
                for start,end,_ in spans:
                    c.execute('INSERT OR REPLACE INTO living_memory_chunks VALUES(?,?,?,?,?,?)',(key,sid,start,end,sha,json.dumps(vectors[count],separators=(',',':'))))
                    count+=1
                c.execute('INSERT OR REPLACE INTO living_memory_progress VALUES(?,?,?,?,?)',(key,sid,sha,offset,int(done)))
            c.execute('INSERT INTO events(kind,detail,created) VALUES(?,?,?)',('living_memory_index',json.dumps({'profile':p['model'],'chunks':count}),time.time()))
        return {'status':'indexed','chunks':count}

    def recall(self, query, mid, exclude=(), limit=3, budget=1800):
        if not query.strip() or budget<100 or limit<1 or semantic.requested(query) or EXACT.search(query):return []
        p=self.profile()
        if not p:return []
        key=p['key']; excluded=set(exclude); teaching=self.m.lessons.teaching_sources()|__import__('scientific_dialogue').scoped_ids(self.m)
        with self.m.db() as c:
            if not c.execute('SELECT 1 FROM living_memory_chunks WHERE profile=? AND source<? LIMIT 1',(key,mid)).fetchone():return []
        q=self._embed(p,[query[:2500]])[0]
        # Stream vectors; retain one bounded top result per source rather than all vectors.
        with self.m.db() as c:
            rows=c.execute('''SELECT k.*,m.role,m.text,e.human_message,e.response_source,h.text AS human_text,m.id
              FROM living_memory_chunks k JOIN messages m ON m.id=k.source
              LEFT JOIN dialogue_engines e ON e.message=m.id
              LEFT JOIN messages h ON h.id=e.human_message AND h.role='human'
              WHERE k.profile=? AND k.source<? ORDER BY k.source DESC,k.start LIMIT ?''',(key,mid,MAX_SEARCH))
            def ranked():
                best=None; last=None; sha=None; eligible=False
                for r in rows:
                    sid=r['source']
                    if sid!=last:
                        if best:yield best
                        best=None;last=sid
                        eligible=sid not in excluded and self._eligible(r,teaching)
                        sha=fingerprint(r['text']) if eligible else None
                    if not eligible or sha!=r['source_hash'] or not 0<=r['start']<r['end']<=len(r['text']):continue
                    try:v=unit(json.loads(r['vector']))
                    except (ValueError,TypeError,OverflowError):continue
                    if len(v)!=len(q):continue
                    score=sum(a*b for a,b in zip(v,q))
                    if score<THRESHOLD or (best and score<=best[0]):continue
                    best=(score,sid,r['start'],{'ref':'message:'+str(sid),'id':sid,'role':r['role'],'quote':r['text'][r['start']:r['end']],'start':r['start'],'end':r['end'],'source_sha256':sha,'linked_human_id':r['human_message'],'similarity':round(score,4),'scope':SCOPE})
                if best:yield best
            top=heapq.nlargest(max(0,min(10,limit)),ranked(),key=lambda x:x[:3])
        out=[]
        for _,_,_,r in top:
            if budget<100:break
            r['quote']=r['quote'][:budget];r['end']=r['start']+len(r['quote']);budget-=len(r['quote']);out.append(r)
        return out

    def state(self):
        try:p=self.profile()
        except Exception:p=None
        with self.m.db() as c:
            counts=[dict(r) for r in c.execute('SELECT profile,COUNT(*) AS chunks,COUNT(DISTINCT source) AS sources FROM living_memory_chunks GROUP BY profile')]
            complete=c.execute('SELECT COUNT(*) FROM living_memory_progress WHERE profile=? AND complete=1',(p['key'] if p else '',)).fetchone()[0]
        return {'status':'available' if p else 'lexical_fallback','embedding_model':p['model'] if p else None,'profile':p['key'] if p else None,'indexed_sources_complete':complete,'indexes':counts,'scope':SCOPE,'search_limit':MAX_SEARCH,'threshold':THRESHOLD}
