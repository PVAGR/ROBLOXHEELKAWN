"""Opt-in creator evaluation. Reviews are attributed judgments, not verified facts."""
import hashlib,json,time,threading
from contextlib import contextmanager

SCOPE='Creator pilot: subjective ratings and recorded model behavior, not proof of novelty, consciousness or general superiority.'
DIMENSIONS=('useful','novel','grounded','constructive')
VALUES=('yes','no','unsure')
MAX_TURNS=50

def evidence_text(text,limit):
    # A bounded excerpt is not evidence of a truncated original generation.
    return {'text':text[:limit], 'coverage':'prefix_excerpt' if len(text)>limit else 'complete_record',
            'original_chars':len(text),'included_chars':min(len(text),limit),
            'original_sha256':hashlib.sha256(text.encode('utf-8')).hexdigest()}


class Pilot:
    def __init__(self,m):
        self.m=m
        self.lifecycle=threading.Lock()
        with m.db() as c:
            c.executescript('''CREATE TABLE IF NOT EXISTS pilot_sessions(id INTEGER PRIMARY KEY,created REAL NOT NULL,goal TEXT NOT NULL,closed REAL);
            CREATE TABLE IF NOT EXISTS pilot_turns(response INTEGER PRIMARY KEY,session INTEGER NOT NULL);
            CREATE TABLE IF NOT EXISTS pilot_reviews(id INTEGER PRIMARY KEY,session INTEGER NOT NULL,response INTEGER NOT NULL,created REAL NOT NULL,ratings TEXT NOT NULL,note TEXT NOT NULL);
            CREATE TABLE IF NOT EXISTS pilot_proposals(proposal INTEGER PRIMARY KEY,session INTEGER NOT NULL);
            CREATE TABLE IF NOT EXISTS pilot_assessments(id INTEGER PRIMARY KEY,session INTEGER NOT NULL,created REAL NOT NULL,verdict TEXT NOT NULL,examples TEXT NOT NULL,note TEXT NOT NULL);
            CREATE TABLE IF NOT EXISTS pilot_longitudinal(id INTEGER PRIMARY KEY,created REAL NOT NULL,verdict TEXT NOT NULL,examples TEXT NOT NULL,note TEXT NOT NULL);''')
    def start(self,goal):
        if not isinstance(goal,str) or not 1<=len(goal.strip())<=500:raise ValueError('Enter a pilot goal of 1-500 characters.')
        with self.m.db() as c:
            ident=c.execute('INSERT INTO pilot_sessions(created,goal) VALUES(?,?)',(time.time(),goal.strip())).lastrowid
        return self.get(ident)
    def _session(self,c,ident):
        if type(ident) is not int or ident<1:raise ValueError('Invalid pilot ID')
        r=c.execute('SELECT * FROM pilot_sessions WHERE id=?',(ident,)).fetchone()
        if not r:raise ValueError('Unknown pilot session')
        return r
    def ensure_open(self,c,ident):
        r=self._session(c,ident)
        if r['closed'] is not None:raise ValueError('Pilot session is closed')
        if c.execute('SELECT COUNT(*) FROM pilot_turns WHERE session=?',(ident,)).fetchone()[0]>=MAX_TURNS:raise ValueError('Pilot turn limit reached; start another session')
    def link(self,c,ident,response):
        self.ensure_open(c,ident)
        c.execute('INSERT INTO pilot_turns VALUES(?,?)',(response,ident))
    @contextmanager
    def turn_guard(self,ident):
        if ident is None:
            yield
        else:
            with self.lifecycle:yield
    def close(self,ident):
        # No global inference lock: only a concurrent pilot turn may prevent closure.
        if not self.lifecycle.acquire(blocking=False):raise ValueError('A pilot reply is in progress. Reopen the session after it finishes; no closure was recorded.')
        try:
            with self.m.db() as c:
                self._session(c,ident)
                c.execute('UPDATE pilot_sessions SET closed=? WHERE id=? AND closed IS NULL',(time.time(),ident))
            return self.get(ident)
        finally:self.lifecycle.release()
    def summaries(self,limit=50):
        return self.m.rows('SELECT id,goal,created,closed FROM pilot_sessions ORDER BY id DESC LIMIT ?',(limit,))
    def recall_packet(self,ident,text,limit=10500):
        # Explicit cross-session recall only. Whole human inputs, attributed reply excerpts.
        import re
        from mind import words
        if not re.search(r'(?i)\b(?:previous|earlier|last)\b.{0,45}\b(?:session|conversation)\b',text):return []
        w=words(text)-set('previous earlier last personal session conversation remember recall recover details observations conclusions mistakes actually explicitly response concise information inference'.split())
        rows=self.m.rows('''SELECT p.session,p.response,e.human_message,e.response_source,h.text AS prompt,a.text AS reply FROM pilot_turns p JOIN dialogue_engines e ON e.message=p.response JOIN messages h ON h.id=e.human_message JOIN messages a ON a.id=p.response WHERE p.session<>? AND p.session IN (SELECT id FROM pilot_sessions WHERE closed IS NOT NULL) ORDER BY p.response DESC''',(ident,))
        ranked=sorted(rows,key=lambda r:(len(w&words(r['prompt'])),r['response']),reverse=True);out=[]
        for r in ranked:
            if len(out)>=8:break
            if w and not w&words(r['prompt']):continue
            entry={**{k:r[k] for k in ('session','response','human_message','response_source')},'prompt':r['prompt'],'reply':evidence_text(r['reply'],850)}
            size=len(json.dumps(entry,ensure_ascii=False))
            if size<=limit:out.append(entry);limit-=size
        return sorted(out,key=lambda r:r['response'])
    def review(self,ident,response,ratings,note=''):
        if not isinstance(ratings,dict) or set(ratings)!=set(DIMENSIONS) or any(v not in VALUES for v in ratings.values()) or not isinstance(note,str) or len(note)>2000:raise ValueError('Invalid pilot ratings or note')
        if type(response) is not int:raise ValueError('Invalid response ID')
        with self.m.db() as c:
            self._session(c,ident)
            if not c.execute('SELECT 1 FROM pilot_turns WHERE session=? AND response=?',(ident,response)).fetchone():raise ValueError('Response does not belong to this pilot')
            c.execute('INSERT INTO pilot_reviews(session,response,created,ratings,note) VALUES(?,?,?,?,?)',(ident,response,time.time(),json.dumps(ratings,sort_keys=True),note.strip()))
        return self.get(ident)
    def get(self,ident):
        with self.m.db() as c:
            r=dict(self._session(c,ident))
            r['turns']=[dict(x) for x in c.execute('''SELECT p.response,e.human_message,e.model,e.response_source,h.text AS prompt,a.text AS reply FROM pilot_turns p JOIN dialogue_engines e ON e.message=p.response JOIN messages h ON h.id=e.human_message JOIN messages a ON a.id=p.response WHERE p.session=? ORDER BY p.response''',(ident,))]
            r['reviews']=[dict(x) for x in c.execute('SELECT * FROM pilot_reviews WHERE session=? ORDER BY id',(ident,))]
            r['assessments']=[dict(x) for x in c.execute('SELECT * FROM pilot_assessments WHERE session=? ORDER BY id',(ident,))]
            r['proposals']=[x[0] for x in c.execute('SELECT proposal FROM pilot_proposals WHERE session=? ORDER BY proposal',(ident,))]
        for review in r['reviews']:review['ratings']=json.loads(review['ratings'])
        for assessment in r['assessments']:assessment['examples']=json.loads(assessment['examples'])
        r['scope']=SCOPE
        return r
    def records(self,limit=None):
        ids=self.m.rows('SELECT id FROM pilot_sessions ORDER BY id DESC'+(' LIMIT ?' if limit is not None else ''),(limit,) if limit is not None else ())
        return [self.get(x['id']) for x in ids]
    def evidence(self,ident):
        r=self.get(ident);turns={t['response']:t for t in r['turns']};latest={x['response']:x for x in r['reviews']}
        items=[]
        for review in list(latest.values())[-6:]:
            t=turns[review['response']]
            items.append({'ref':'pilot_review:'+str(review['id']),'ratings':review['ratings'],'note':review['note'],'prompt':evidence_text(t['prompt'],800),'reply':evidence_text(t['reply'],1400),'response_source':t['response_source'],'model':t['model'],'scope':SCOPE})
            # Include the actual ending of a clipped reply, not an invented reconstruction.
            if len(t['reply'])>1400:
                start=max(1400,len(t['reply'])-400)
                items[-1]['reply_ending']={'text':t['reply'][start:],'start_char':start,'end_char':len(t['reply']),'omitted_middle_chars':start-1400,'scope':'Actual stored ending; prefix plus ending may omit middle. No generation finish metadata.'}
        return items
    def propose(self,ident):
        r=self.get(ident);evidence=self.evidence(ident)
        if not evidence:raise ValueError('Review at least one response before requesting a proposal')
        return self.m.evolution.generate('Improve the actual conversation experience using the selected pilot reviews. Do not treat reviewer ratings as objective proof. Distinguish user novelty from global novelty. A prefix_excerpt is a deliberate evidence boundary, not a generation failure. Do not infer omitted content, token limits or completeness from an excerpt. If reply_ending is present, inspect the actual ending before diagnosing a cutoff. A difference between prompt and reply hashes is normal and proves nothing about generation. Address the actual review note; request full evidence if necessary.',evidence_override=evidence,pilot_session=ident)
    def assess(self,ident,verdict,examples,note):
        """Explicit local creator attestation; never sets overall release approval."""
        if verdict not in ('accepted','needs_work','not_ready') or not isinstance(note,str) or not 10<=len(note.strip())<=4000:
            raise ValueError('Choose a verdict and explain your own assessment (10-4000 characters).')
        if not isinstance(examples,list) or not 1<=len(examples)<=10 or any(type(x) is not int for x in examples) or len(set(examples))!=len(examples):
            raise ValueError('Select 1-10 distinct response IDs from this session.')
        with self.m.db() as c:
            self._session(c,ident)
            rows=c.execute('SELECT p.response,e.response_source FROM pilot_turns p JOIN dialogue_engines e ON p.response=e.message WHERE p.session=?',(ident,)).fetchall()
            if not set(examples)<={r['response'] for r in rows}:raise ValueError('Example is outside this session')
            if verdict=='accepted':
                if len(examples)<2 or not set(examples)<={r['response'] for r in rows if r['response_source']=='model'}:raise ValueError('Acceptance requires at least two actual model responses.')
                for x in examples:
                    review=c.execute('SELECT ratings FROM pilot_reviews WHERE session=? AND response=? ORDER BY id DESC LIMIT 1',(ident,x)).fetchone()
                    if not review:raise ValueError('Review every selected example before acceptance.')
                ratings=[json.loads(c.execute('SELECT ratings FROM pilot_reviews WHERE session=? AND response=? ORDER BY id DESC LIMIT 1',(ident,x)).fetchone()[0]) for x in examples]
                if not any(r['useful']=='yes' and r['novel']=='yes' and r['grounded']=='yes' for r in ratings):raise ValueError('Acceptance requires a reviewed useful, novel-to-you, grounded example.')
            c.execute('INSERT INTO pilot_assessments(session,created,verdict,examples,note) VALUES(?,?,?,?,?)',(ident,time.time(),verdict,json.dumps(examples),note.strip()))
        return self.get(ident)

    def export(self,ident):
        r=self.get(ident);ids=set(r['proposals'])
        return {'format':'heelkawn-creator-pilot-001','identity':self.m.config('identity'),'session':r,'proposals':[p for p in self.m.evolution.records() if p['id'] in ids],'scope':SCOPE+' Selected session only; review its contents before sharing. Replies can recall earlier private knowledge.'}

    def full_evidence(self,ident,review_id):
        """Explicit single-review, complete stored text; reject instead of clipping."""
        r=self.get(ident);latest={x['response']:x for x in r['reviews']}
        if type(review_id) is not int:raise ValueError('Invalid review ID')
        review=next((x for x in latest.values() if x['id']==review_id),None)
        if review is None:raise ValueError('Select a current review in this session')
        t=next(x for x in r['turns'] if x['response']==review['response'])
        if len(t['prompt'].encode())+len(t['reply'].encode())+len(review['note'].encode())>9000:
            raise ValueError('Full evidence exceeds the 9000-byte input budget. Review a shorter turn; no silent clipping.')
        return {'ref':'pilot_review:'+str(review_id),'ratings':review['ratings'],'note':review['note'],
                'prompt':evidence_text(t['prompt'],len(t['prompt'])),'reply':evidence_text(t['reply'],len(t['reply'])),
                'response_source':t['response_source'],'model':t['model'],
                'coverage_statement':'Both stored records are supplied in full. No generation finish metadata is available. Hashes identify stored text, not generation success.', 'scope':SCOPE}
    def propose_full(self,ident,review_id):
        ev=self.full_evidence(ident,review_id)
        return self.m.evolution.generate('Address this specific reviewer note using the complete stored conversation. Do not diagnose a token cutoff from stored text or hashes. No generation finish metadata is provided. Distinguish a possible flaw from a verified observation.',evidence_override=[ev],pilot_session=ident)
    def longitudinal(self):
        rows=self.m.rows('SELECT * FROM pilot_longitudinal ORDER BY id')
        for row in rows:
            row['examples']=json.loads(row['examples']);row['current']=True
            for ex in row['examples']:
                r=self.get(ex['session']);latest={x['response']:x['id'] for x in r['reviews']}
                if latest.get(ex['response'])!=ex['review']:row['current']=False
        return rows
    def assess_longitudinal(self,review_ids,verdict,note):
        if verdict not in ('accepted','needs_work','not_ready') or not isinstance(note,str) or not 10<=len(note.strip())<=4000:
            raise ValueError('Choose a verdict and explain the sustained interaction in 10-4000 characters.')
        if not isinstance(review_ids,list) or not 2<=len(review_ids)<=10 or any(type(x) is not int for x in review_ids) or len(set(review_ids))!=len(review_ids):
            raise ValueError('Select 2-10 distinct current review IDs from at least two closed sessions.')
        with self.m.db() as c:
            examples=[]
            for ident in review_ids:
                r=c.execute('SELECT r.*,s.closed,e.response_source,e.model FROM pilot_reviews r JOIN pilot_sessions s ON s.id=r.session JOIN dialogue_engines e ON e.message=r.response WHERE r.id=?',(ident,)).fetchone()
                if not r or r['closed'] is None or c.execute('SELECT MAX(id) FROM pilot_reviews WHERE session=? AND response=?',(r['session'],r['response'])).fetchone()[0]!=ident:
                    raise ValueError('Use current reviews from closed sessions only.')
                examples.append({'session':r['session'],'response':r['response'],'review':ident,'ratings':json.loads(r['ratings']),'note':r['note'],'model':r['model'],'response_source':r['response_source']})
            if len({x['session'] for x in examples})<2:raise ValueError('At least two distinct sessions required.')
            if verdict=='accepted' and (any(x['response_source']!='model' for x in examples) or not any(all(x['ratings'][k]=='yes' for k in ('useful','novel','grounded')) for x in examples) or not all(any(x['ratings']['useful']=='yes' and x['ratings']['grounded']=='yes' for x in examples if x['session']==sid) for sid in {x['session'] for x in examples})):
                raise ValueError('Acceptance requires actual model responses, one useful grounded example per session, and at least one novel-to-you example.')
            c.execute('INSERT INTO pilot_longitudinal(created,verdict,examples,note) VALUES(?,?,?,?)',(time.time(),verdict,json.dumps(examples,ensure_ascii=False),note.strip()))
        return self.longitudinal()
