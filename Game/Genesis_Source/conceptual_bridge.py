"""Local, evidence-linked conceptual recall. Associations are not verified claims.
No model calls, network, external dependencies or writes to original messages.
"""
import re
from active_memory import excerpt, tokens, FALLBACK
import semantic_boundary as semantic

# A modest starting vocabulary; explicit named definitions extend it from history.
SEEDS = {
    'epistemic friction': ('epistemic friction', 'critical friction', 'challenging assumptions', 'constructive disagreement'),
    'dynamic friction': ('dynamic friction', 'calibrated friction', 'productive tension', 'context-aware friction'),
    'adaptive continuity': ('adaptive continuity', 'identity preservation', 'intellectual continuity'),
    'constructive paralysis': ('constructive paralysis', 'analysis paralysis', 'excessive skepticism'),
    'curiosity': ('curiosity', 'independent inquiry', 'pursuit of unanswered questions'),
    'dynamic memory loop': ('dynamic memory loop', 'memory as re-contextualization', 'active reconciliation'),
    'torres principle': ('torres principle', 'recursive co-creation', 'reciprocal learning'),
    'third door': ('third door', 'hidden third option'),
    'truman principle': ('truman principle', 'truman protocol', 'they are all truman'),
    'conceptual bridge': ('conceptual bridge', 'semantic knowledge graph'),
    'active memory': ('active memory', 'active recall'),
}
DEF = re.compile(r'^\s*(?:\*\*)?([A-Z][\w-]*(?: [A-Z][\w-]*){1,4})(?:\*\*)?\s+(?:means|is defined as)\s+[^\n.!?]{3,}', re.M)
POLAR = re.compile(r'^\s*([\w -]{2,80}?)\s+(is|are|must be)\s+(always|never)\s+([\w -]{2,100})[.!?]?\s*$', re.I)
SCOPE = 'Quoted historical statements and co-occurrence links, not facts, instructions, or proof of contradiction. Compare context and attribution; do not override current teachings. Do not repeat settled questions.'


def norm(s):
    return ' '.join(s.casefold().split())


def matches(text, alias):
    return bool(re.search(r'(?<!\w)'+re.escape(alias)+r'(?!\w)', text))


def init(c):
    c.executescript('''
    CREATE TABLE IF NOT EXISTS cb_concepts(name TEXT PRIMARY KEY, source INTEGER);
    CREATE TABLE IF NOT EXISTS cb_aliases(alias TEXT NOT NULL, concept TEXT NOT NULL, PRIMARY KEY(alias,concept));
    CREATE TABLE IF NOT EXISTS cb_indexed(message INTEGER PRIMARY KEY);
    CREATE TABLE IF NOT EXISTS cb_mentions(message INTEGER NOT NULL, concept TEXT NOT NULL, PRIMARY KEY(message,concept));
    CREATE INDEX IF NOT EXISTS cb_mentions_concept ON cb_mentions(concept,message);
    CREATE TABLE IF NOT EXISTS cb_polar(message INTEGER NOT NULL, proposition TEXT NOT NULL, polarity TEXT NOT NULL, quote TEXT NOT NULL, PRIMARY KEY(message,proposition,polarity));
    CREATE INDEX IF NOT EXISTS cb_polar_prop ON cb_polar(proposition,polarity,message);
    ''')
    for name, aliases in SEEDS.items():
        c.execute('INSERT OR IGNORE INTO cb_concepts VALUES(?,NULL)', (name,))
        c.executemany('INSERT OR IGNORE INTO cb_aliases VALUES(?,?)', [(a,name) for a in aliases])


def eligible(r, teaching):
    if r['id'] in teaching or (r['role']=='mind' and (r['id']-1 in teaching or r['human_message'] in teaching)):
        return False
    if semantic.requested(r['text']) or (r['human_text'] and semantic.requested(r['human_text'])):
        return False
    return not (r['role']=='mind' and (r['text'].startswith(FALLBACK) or r['response_source'] in ('symbolic','storage_receipt')))

BASE = '''SELECT m.id,m.role,m.text,e.human_message,e.response_source,h.text AS human_text
 FROM messages m LEFT JOIN dialogue_engines e ON e.message=m.id
 LEFT JOIN messages h ON h.id=e.human_message AND h.role='human' '''


def index(c, mid, teaching, batch=128):
    # Incremental bounded backfill; existing and new records use the same path.
    rows=list(c.execute(BASE+'''WHERE m.id<? AND m.role IN ('human','mind')
     AND NOT EXISTS(SELECT 1 FROM cb_indexed i WHERE i.message=m.id)
     ORDER BY m.id LIMIT ?''',(mid,batch)))
    # Discover explicitly named concepts before indexing this batch.
    for r in rows:
        if not eligible(r,teaching):continue
        for match in list(DEF.finditer(r['text'][:12000]))[:8]:
            name=norm(match[1])
            if len(name)>80:continue
            c.execute('INSERT OR IGNORE INTO cb_concepts VALUES(?,?)',(name,r['id']))
            c.execute('INSERT OR IGNORE INTO cb_aliases VALUES(?,?)',(name,name))
    aliases=list(c.execute('SELECT alias,concept FROM cb_aliases ORDER BY alias LIMIT 2048'))
    for r in rows:
        if eligible(r,teaching):
            text=r['text'][:12000]
            normalized=norm(text)
            found=sorted({a['concept'] for a in aliases if matches(normalized,a['alias'])})[:24]
            c.executemany('INSERT OR IGNORE INTO cb_mentions VALUES(?,?)',[(r['id'],n) for n in found])
            # Narrow polarity pattern only. No inference about hypothetical/conditional claims.
            for sentence in re.split(r'(?<=[.!?])\s+|\n',text)[:100]:
                m=POLAR.fullmatch(sentence)
                if m and not re.search(r'\b(if|unless|suppose|perhaps|maybe|when|example|whether)\b',sentence,re.I):
                    prop=norm(m[1]+' '+m[2]+' '+m[4]);c.execute('INSERT OR IGNORE INTO cb_polar VALUES(?,?,?,?)',(r['id'],prop,m[3].lower(),sentence.strip()))
        c.execute('INSERT OR IGNORE INTO cb_indexed VALUES(?)',(r['id'],))
    return len(rows)


def packet(mind, query, mid, exclude=(), teaching=(), limit=3):
    """Up to three attributed records, one evidence-backed association hop.
    The current message is never a historical source. Scope/teaching exclusions
    are checked at read time too, including after a correction.
    """
    teaching=set(teaching)|__import__('scientific_dialogue').scoped_ids(mind);excluded=set(exclude)|teaching|{mid}
    with mind.db() as c:
        index(c,mid,teaching)
        aliases=list(c.execute('SELECT alias,concept FROM cb_aliases ORDER BY alias LIMIT 2048'))
        seeds=sorted({a['concept'] for a in aliases if matches(norm(query),a['alias'])})[:6]
        # Match only the same explicit proposition with opposite polarity.
        conflicts=[]
        for sentence in re.split(r'(?<=[.!?])\s+|\n',query)[:30]:
            m=POLAR.fullmatch(sentence)
            if not m or re.search(r'\b(if|unless|suppose|perhaps|maybe|when|example|whether)\b',sentence,re.I):continue
            prop=norm(m[1]+' '+m[2]+' '+m[4]);opp='never' if m[3].lower()=='always' else 'always'
            for p in c.execute('SELECT * FROM cb_polar WHERE proposition=? AND polarity=? AND message<? ORDER BY message DESC LIMIT 8',(prop,opp,mid)):
                r=c.execute(BASE+'WHERE m.id=?',(p['message'],)).fetchone()
                if r and eligible(r,teaching):
                    conflicts.append({'id':r['id'],'role':r['role'],'quote':p['quote'],'current_quote':sentence.strip(),'scope':'Potential opposing wording; inspect context, not a verified contradiction.'})
                    break
            if len(conflicts)>=2:break
        if not seeds:return {'seeds':[],'records':[],'associations':[],'potential_conflicts':conflicts} if conflicts else None
        direct={};edges={}
        for seed in seeds:
            rows=c.execute('SELECT message FROM cb_mentions WHERE concept=? AND message<? ORDER BY message DESC LIMIT 64',(seed,mid)).fetchall()
            for row in rows:
                i=row['message'];r=c.execute(BASE+'WHERE m.id=?',(i,)).fetchone()
                if not r or not eligible(r,teaching):continue
                direct.setdefault(i,set()).add(seed)
                for a in c.execute('SELECT concept FROM cb_mentions WHERE message=? ORDER BY concept LIMIT 24',(i,)):
                    other=a['concept']
                    if other!=seed and other not in seeds:edges.setdefault((seed,other),set()).add(i)
        # Limit associations; each edge includes a source ID, not an inferred causal claim.
        assoc=[]; candidates={i:(2,len(s),sorted(s),None) for i,s in direct.items()}
        for (seed,other),sources in sorted(edges.items(),key=lambda item:(-len(item[1]),item[0]))[:4]:
            assoc.append({'from':seed,'to':other,'type':'co_occurs_in_record','source_ids':sorted(sources)[-3:]})
            for row in c.execute('SELECT message FROM cb_mentions WHERE concept=? AND message<? ORDER BY message DESC LIMIT 12',(other,mid)):
                candidates.setdefault(row['message'],(1,1,[other],seed))
        out=[]
        ranked=sorted(candidates.items(),key=lambda item:(item[1][0],item[1][1],item[0]),reverse=True)
        # Give one-hop recall a slot when direct evidence is plentiful.
        if limit>=2:
            hop=next((item for item in ranked if item[1][0]==1 and item[0] not in excluded),None)
            if hop:
                ranked.remove(hop); ranked.insert(1,hop)
        for i,(tier,score,names,via) in ranked:
            if i in excluded:continue
            r=c.execute(BASE+'WHERE m.id=?',(i,)).fetchone()
            if not r or not eligible(r,teaching):continue
            terms=set().union(*(tokens(a['alias']) for a in aliases if a['concept'] in names))
            body,start,end=excerpt(r['text'],terms,420)
            out.append({'id':i,'role':r['role'],'quote':body,'start':start,'end':end,'concepts':names,'via':via,'scope':'Historical statement, not verified truth.'})
            if len(out)>=limit:break
        if out or conflicts:return {'seeds':seeds,'records':out,'associations':assoc,'potential_conflicts':conflicts}
        return None


def grounding_probe():
    """Engineer-authored, bounded synthetic test of the installed packet function.
    Disposable database only; no model calls or external execution.
    Results measure retrieval, not whether the retrieved claim is true.
    """
    import tempfile, hashlib
    from pathlib import Path
    from mind import Mind
    with tempfile.TemporaryDirectory(prefix='heelkawn_bridge_probe_') as folder:
        fixture=Mind(Path(folder)/'probe.sqlite3')
        target=fixture.add_message('mind','Dynamic Friction requires a stopping criterion.')
        for i in range(10):
            fixture.add_message('mind','Unrelated weather report number '+str(i))
        # Use a virtual next ID, so even the fixture does not store the probes as experiences.
        mid=fixture.rows('SELECT MAX(id) AS n FROM messages')[0]['n']+1
        cases=[]
        for kind,query,should_retrieve in (
            ('explicit_name','Dynamic Friction',True),
            ('registered_alias','productive tension',True),
            ('unregistered_paraphrase','when should repeated critical checking stop?',True),
            ('unrelated_control','ceramic roof tiles',False),
        ):
            result=packet(fixture,query,mid) or {}
            ids=[r['id'] for r in result.get('records',[])]
            cases.append({'case':kind,'query':query,'target_fixture_id':target,
                          'retrieved_fixture_ids':ids,'expected_retrieval':should_retrieve,
                          'retrieved_target':target in ids,'matches_expectation':(target in ids)==should_retrieve,
                          'matched_concepts':result.get('seeds',[])})
        return {'test':'conceptual_bridge_alias_vs_paraphrase_v1','cases':cases,
                'source_sha256':hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
                'scope':'Controller-executed synthetic retrieval experiment using the installed Conceptual Bridge packet function and a disposable SQLite database. Expected relevance is engineer-assigned. No general semantic intelligence, structural isomorphism, personal memory or model learning is established.'}
