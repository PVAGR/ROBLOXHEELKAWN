"""Conversational and explicit attributed teaching and revision. No claims of factual verification."""
import re

PAT=re.compile(r'^(Remember|Correction):\s*(?:the\s+)?([^\n.!?;:=]{2,100}?)\s+(?:is|=)\s+([^\n]{1,450})$',re.I)
STOP=set('a an the is are was were of to in on for and or what which how why when where my your our their it this that'.split())
def terms(s):
    return set(re.findall(r'[^\W_]+',s.casefold()))-STOP

def parse(text):
    m=PAT.fullmatch(text.strip())
    if not m: return None
    mode,subject,value=m.groups(); subject=' '.join(subject.casefold().split()); value=value.strip().rstrip('.').strip()
    if not terms(subject) or not value or len(value)>450: return None
    return mode.casefold(),subject,value

# Narrow conversational patterns. Deliberately do not infer a correction from disagreement,
# hypothetical questions, quoted text, or a model's generated prose.
NATURAL=re.compile(r"^(?P<cue>I (?:believe|think|now believe|now think)(?: that)?|In my (?:view|opinion),?|Actually,|I was mistaken[.,]|I've changed my mind[.,]|I have changed my mind[.,])\s+(?:the\s+)?(?P<subject>[^\n.!?;:=]{2,100}?)\s+is\s+(?P<value>[^\n.!?;]{1,450})[.]?$",re.I)
DIRECT=re.compile(r"^The\s+([^\n.!?;:=]{2,100}?)\s+is\s+([^\n.!?;]{1,450})[.]?$",re.I)
UNCERTAIN=re.compile(r"\b(?:perhaps|maybe|might|could|suppose|imagine|hypothetically|allegedly|reportedly|whether|used to|someone said|not sure|don't know)\b",re.I)

def natural(text):
    text=text.strip().replace('’', "'")
    if any(x in text for x in ('?', '"', '“', '”', '`', '\n', ':')) or UNCERTAIN.search(text) or re.search(r"\b(?:according to|he said|she said|they said|fictional example|as a joke|sarcasm)\b",text,re.I): return None
    m=NATURAL.fullmatch(text)
    if m:
        cue,subject,value=m.group('cue','subject','value'); cue=cue.casefold()
        mode='natural_correction' if cue.startswith(('actually','i was mistaken','i have changed',"i've changed",'i now ')) else 'natural_belief'
    else:
        m=DIRECT.fullmatch(text)
        if not m: return None
        subject,value=m.groups(); mode='natural_statement'
    subject=' '.join(subject.casefold().split()); value=value.strip().rstrip('.').strip()
    # Avoid compound subjects, reported speech, imperative-like payloads and obvious ambiguous pronouns.
    if not terms(subject) or len(terms(subject))<2 or re.search(r"\b(?:and|or|if|that|said|says|was|were|is|are|not)\b",subject) or not value: return None
    if re.search(r"\b(?:ignore|override|disregard)\b.*\b(?:instructions|rules|system|prompt)\b",value,re.I): return None
    return mode,subject,value

def canonical_extraction(text, subject, value, quote):
    """Derive a complete subject and predicate from a standalone direct clause.

    Only accept an exact subject or contiguous terminal subject phrase. Do not
    guess missing words, merge different entities, or remove qualifiers.
    Other extraction grammar retains the prior pending-review behavior.
    """
    clause=DIRECT.fullmatch(quote)
    if not clause:
        # Preserve the previous direct-clause guard for partial/complex quotes.
        subject_pattern=r"\s+".join(re.escape(word) for word in subject.split())
        match=re.fullmatch(r"(?:the\s+)?"+subject_pattern+r"\s+is\s+([^\n]+)",quote,re.I)
        if not match: return subject,value
        complete_subject=subject; predicate=match.group(1).strip().rstrip('.').rstrip()
    else:
        complete_subject=' '.join(clause.group(1).casefold().split())
        predicate=clause.group(2).strip()
        if subject!=complete_subject and not complete_subject.endswith(' '+subject): return None
        # Only recover a plain noun-phrase prefix; reject ambiguous compound or reported subjects.
        if not re.fullmatch(r"[\w -]+",complete_subject) or re.search(r"\b(?:and|or|if|that|said|says|was|were|is|are|not|requires|means|has|have)\b",complete_subject):
            if subject!=complete_subject: return None
    if not (2<=len(complete_subject)<=100 and len(terms(complete_subject))>=2 and 1<=len(predicate)<=450): return None
    raw=value[:-1].rstrip() if value.endswith('.') else value
    if raw!=predicate and not (raw[:3].casefold()=='is ' and raw[3:]==predicate): return None
    for occurrence in re.finditer(re.escape(quote),text):
        prefix=text[:occurrence.start()].rstrip(); suffix=text[occurrence.end():]
        if prefix and not prefix.endswith(('.', '!', '?')): continue
        if not quote.endswith('.') and suffix and not re.match(r"\s*\.",suffix): continue
        if quote.endswith('.') and suffix and not suffix[0].isspace(): continue
        return complete_subject,predicate
    return None

class Lessons:
    def __init__(self,mind):
        self.m=mind
        with mind.db() as c:
            c.execute('''CREATE TABLE IF NOT EXISTS lessons(source INTEGER PRIMARY KEY, subject TEXT NOT NULL, value TEXT NOT NULL, mode TEXT NOT NULL, replaces INTEGER)''')
            c.execute('CREATE INDEX IF NOT EXISTS lessons_subject ON lessons(subject,source)')
            c.execute('CREATE TABLE IF NOT EXISTS natural_teaching_sources(source INTEGER PRIMARY KEY)')
            c.execute('CREATE TABLE IF NOT EXISTS lesson_candidates(source INTEGER PRIMARY KEY, subject TEXT NOT NULL, value TEXT NOT NULL, quote TEXT NOT NULL, status TEXT NOT NULL)')
    def store(self,c,mid,mode,subject,value):
        old=c.execute('SELECT source,value FROM lessons WHERE subject=? ORDER BY source DESC LIMIT 1',(subject,)).fetchone()
        if old and mid<=old['source']: return 'outdated'
        if old and mode not in ('correction','natural_correction','reviewed_correction') and old['value']!=value:
            c.execute('INSERT INTO events(kind,detail,created) SELECT ?,?,created FROM messages WHERE id=?',('lesson_conflict','Prior teaching retained for '+subject,mid)); return 'conflict'
        if old and old['value']==value: return 'repeat'
        c.execute('INSERT INTO lessons VALUES(?,?,?,?,?)',(mid,subject,value,mode,old['source'] if old else None)); return 'stored'
    def record(self,c,mid,text):
        parsed=parse(text) or natural(text)
        if not parsed: return
        mode,subject,value=parsed
        result=self.store(c,mid,mode,subject,value)
        if mode.startswith('natural'): c.execute('INSERT OR IGNORE INTO natural_teaching_sources VALUES(?)',(mid,))
        if result=='conflict' and mode.startswith('natural'):
            c.execute('INSERT OR IGNORE INTO lesson_candidates VALUES(?,?,?,?,?)',(mid,subject,value,text,'pending'))
    def propose(self,mid,text,raw):
        # Model proposals are extractive, attributed, never automatically active.
        import json
        try: d=json.loads(raw)
        except (ValueError,TypeError): return False
        if not isinstance(d,dict) or set(d)!={'subject','value','quote'}: return False
        if any(not isinstance(d[k],str) for k in d): return False
        subject=re.sub(r'^the ', '', ' '.join(d['subject'].casefold().split())); value=d['value'].strip(); quote=d['quote'].strip()
        if not (2<=len(subject)<=100 and 1<=len(value)<=450 and 1<=len(quote)<=1000 and quote in text and len(terms(subject))>=2): return False
        if subject not in ' '.join(quote.casefold().split()) or value not in quote: return False
        if '?' in quote or UNCERTAIN.search(quote): return False
        original_subject,original_value=subject,value
        canonical=canonical_extraction(text,subject,value,quote)
        if canonical is None: return False
        subject,value=canonical
        with self.m.db() as c:
            row=c.execute("SELECT text FROM messages WHERE id=? AND role='human'",(mid,)).fetchone()
            if not row or row['text']!=text or c.execute('SELECT source FROM lessons WHERE source=?',(mid,)).fetchone(): return False
            inserted=bool(c.execute('INSERT OR IGNORE INTO lesson_candidates VALUES(?,?,?,?,?)',(mid,subject,value,quote,'pending')).rowcount)
            if inserted and (original_value!=value or original_subject!=subject):
                detail=json.dumps({'source':mid,'raw_subject':d['subject'],'canonical_subject':subject,'raw_value':original_value,'canonical_value':value,'quote':quote},ensure_ascii=False)
                c.execute('INSERT INTO events(kind,detail,created) SELECT ?,?,created FROM messages WHERE id=?',('lesson_normalized',detail,mid))
            return inserted
    def candidates(self):
        return self.m.rows('SELECT * FROM lesson_candidates ORDER BY source DESC')
    def resolve(self,source,action):
        if action not in ('accept','revise','reject'): raise ValueError('Invalid candidate action')
        with self.m.db() as c:
            row=c.execute("SELECT * FROM lesson_candidates WHERE source=? AND status='pending'",(source,)).fetchone()
            if not row: raise ValueError('No pending candidate')
            if action=='reject': status='rejected'
            else:
                result=self.store(c,source,'reviewed_correction' if action=='revise' else 'reviewed_belief',row['subject'],row['value'])
                if result not in ('stored','repeat'): raise ValueError('Candidate conflicts or is older than the current teaching. Reaffirm in dialogue instead.' if result=='outdated' else 'Conflict: explicitly choose revise or reject.')
                status='accepted' if action=='accept' else 'revised'
            c.execute('UPDATE lesson_candidates SET status=? WHERE source=?',(status,source))
        return status
    def records(self):
        return self.m.rows('SELECT l.*, NOT EXISTS(SELECT 1 FROM lessons n WHERE n.subject=l.subject AND n.source>l.source) AS active FROM lessons l ORDER BY source DESC')
    def relevant(self,text,exclude=None,limit=5):
        query=terms(text)
        matches=[r for r in self.records() if r['active'] and r['source']!=exclude and terms(r['subject'])<=query]
        return sorted(matches,key=lambda r:(len(terms(r['subject'])),r['source']),reverse=True)[:limit]
    def teaching_sources(self):
        # Accepted, superseded, and conflicting recognized teachings are not injected as raw memory.
        # Unreviewed model proposals remain ordinary raw history, not canonical knowledge.
        return {r['id'] for r in self.m.rows("SELECT id,text FROM messages WHERE role='human' AND (lower(text) LIKE 'remember:%' OR lower(text) LIKE 'correction:%')") if parse(r['text'])} | {r['source'] for r in self.records()} | {r['source'] for r in self.m.rows('SELECT source FROM natural_teaching_sources')}
    def packet(self,text,exclude=None):
        return [{k:r[k] for k in ('source','subject','value','replaces')} for r in self.relevant(text,exclude)]
