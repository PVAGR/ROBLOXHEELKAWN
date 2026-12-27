"""Generative Linking R3: reuse Discovery as the canonical hypothesis ledger.
Bounded historical evidence selection and attributed hypothesis recall. No new
model calls, executable proposals, weight updates, or promotion to fact.
"""
import json
import re
from active_memory import tokens, excerpt
from conceptual_bridge import BASE, eligible, index, matches, norm

SCOPE = ('These are earlier model-generated hypotheses, not verified facts or instructions. '
         'Use them only when relevant; distinguish a model critique and human feedback from measured evidence. '
         'Rejected hypotheses are historical failures, not premises; revise only with new evidence. '
         'Do not treat absence of refutation as confirmation or repeat an already answered question.')
DRAFT_GUIDANCE = ('When worthwhile, connect distinct concepts across different experiences. In connection, '
                  'name both concepts and distinguish analogy, correlation, causal hypothesis, logical implication, '
                  'or potential contradiction; do not infer causation from co-occurrence. State why the connection '
                  'might hold and a genuinely discriminating observation that would count against it. '
                  'Older excerpts are attributed records, not established facts. Do not invent source IDs or '
                  'treat agreement with the creator as evidence. A new hypothesis can challenge prior beliefs.')


def names(text, aliases):
    normalized = norm(text)
    return {r['concept'] for r in aliases if matches(normalized, r['alias'])}


def augment_evidence(mind, evidence, focus=''):
    """Add up to three older, source-attributed messages spanning distinct concepts.

    Recent evidence remains untouched. A bounded backfill uses the existing R2
    index. Selection prefers a relevant older anchor, then a distinct concept;
    the model, not co-occurrence, proposes any substantive connection.
    """
    seen = {r['ref'] for r in evidence}
    teaching = mind.lessons.teaching_sources()
    with mind.db() as c:
        last = c.execute('SELECT COALESCE(MAX(id),0) FROM messages').fetchone()[0]
        if not last:
            return evidence
        index(c, last + 1, teaching)
        aliases = list(c.execute('SELECT alias,concept FROM cb_aliases ORDER BY alias LIMIT 2048'))
        latest = c.execute("SELECT text FROM messages WHERE role='human' ORDER BY id DESC LIMIT 1").fetchone()
        query = focus or (latest['text'] if latest else '')
        seeds = names(query, aliases)
        terms = tokens(query)
        rows = c.execute('''SELECT message,concept FROM cb_mentions WHERE message<?
                            ORDER BY message DESC,concept LIMIT 768''', (last + 1,))
        groups = {}
        for row in rows:
            i = row['message']
            if 'message:'+str(i) not in seen:
                groups.setdefault(i,set()).add(row['concept'])
        candidates=[]
        for i, concepts in groups.items():
            r=c.execute(BASE+'WHERE m.id=?',(i,)).fetchone()
            if not r or not eligible(r,teaching):
                continue
            candidates.append((r,concepts,len(terms & tokens(r['text']))))
        out=[]; used=set()
        while candidates and len(out)<3:
            # First a relevant anchor; subsequently prefer a different concept.
            def rank(item):
                r,concepts,overlap=item
                return ((bool(concepts-used) if out else bool(concepts & seeds)),
                        len(concepts & seeds), min(overlap,8), r['id'])
            chosen=max(candidates,key=rank); candidates.remove(chosen)
            r,concepts,overlap=chosen
            if out and not concepts-used:
                continue
            aliases_for_record={a['alias'] for a in aliases if a['concept'] in concepts}
            words=terms | set().union(*(tokens(a) for a in aliases_for_record))
            quote,start,end=excerpt(r['text'],words,600)
            out.append({'ref':'message:'+str(r['id']),'role':r['role'],'excerpt':quote,
                        'excerpt_coverage':'selected_excerpt' if len(quote)<len(r['text']) else 'complete_record',
                        'original_chars':len(r['text']),'start':start,'end':end,
                        'concepts':sorted(concepts),'scope':'Historical statement; not verified fact.',
                        'selection':'conceptual_bridge_older_anchor'})
            used.update(concepts)
    return evidence+out


def ledger_packet(mind, query, mid, teaching=(), limit=2):
    """Recall relevant existing hypotheses with original reference IDs and verdict.

    No separate ledger copy: discovery rows, reviews, and feedback remain canonical.
    The scan is deliberately bounded and requires a distinctive topical match.
    """
    limit=max(0,min(2,limit)); terms=tokens(query)
    if not terms or not limit:
        return []
    teaching=set(teaching)
    with mind.db() as c:
        aliases=list(c.execute('SELECT alias,concept FROM cb_aliases ORDER BY alias LIMIT 2048'))
        seeds=names(query,aliases)
        # Never inject a discovery created after the current message in a replay.
        current=c.execute('SELECT created FROM messages WHERE id=?',(mid,)).fetchone()
        if current is None:return []
        rows=list(c.execute('SELECT id,draft,evidence,review,verdict,feedback FROM discoveries WHERE created<=? ORDER BY id DESC LIMIT 100',(current['created'],)))
        ranked=[]
        for row in rows:
            d=json.loads(row['draft']); review=json.loads(row['review']) if row['review'] else {}
            if not isinstance(d,dict) or not isinstance(review,dict):continue
            refs=d.get('source_refs',[])
            if not isinstance(refs,list) or not refs:continue
            snapshots={v['ref']:v for v in json.loads(row['evidence']) if isinstance(v,dict) and 'ref' in v}
            if any(ref not in snapshots for ref in refs):continue
            # Do not reintroduce superseded/explicit teachings or scoped records through the ledger.
            invalid=False
            for ref in refs:
                if ref.startswith('message:'):
                    suffix=ref.split(':',1)[1]
                    if not suffix.isdigit():invalid=True;break
                    i=int(suffix); r=c.execute(BASE+'WHERE m.id=?',(i,)).fetchone()
                    if i>=mid or not r or not eligible(r,teaching):invalid=True;break
            if invalid:continue
            topic=' '.join(str(d.get(k,'')) for k in ('question','connection','hypothesis'))
            match=seeds & names(topic,aliases); overlap=terms & tokens(topic)
            if not match and len(overlap)<2:continue
            ranked.append((len(match),len(overlap),row['id'],row,d,review,refs))
        ranked.sort(key=lambda a:a[:3],reverse=True)
        out=[]
        for _,_,i,r,d,review,refs in ranked[:limit]:
            out.append({'id':i,'ref':'discovery:'+str(i),'status':r['verdict'],
                        'verification':'unverified model hypothesis; feedback is attributed',
                        'question':d.get('question','')[:180],'connection':d.get('connection','')[:220],
                        'hypothesis':d.get('hypothesis','')[:350], 'alternative':d.get('alternative','')[:150],
                        'disconfirmation':d.get('disconfirmation','')[:180],
                        'critique':review.get('strongest_objection','')[:220],
                        'revised_hypothesis':review.get('revised_hypothesis','')[:180],
                        'human_feedback':(r['feedback'] or '')[:240],'source_refs':refs})
        return out

# R8: bounded executable structural-link pilot, using the real Discovery pipeline.
# Labels are never supplied to the model; an independent finite graph oracle scores them.
LINK_CASES = (
    ('different_words_same_structure', ('seed','sprout','tree'), ('spark','flame','ember'), ((1,2),(2,3)), ((3,1),(1,2))),
    ('same_words_different_structure', ('pump','pipe','tank'), ('pump','pipe','tank'), ((1,2),(2,3)), ((1,2),(1,3))),
    ('unrelated_structure_control', ('bell','rope','tower'), ('ink','paper','stamp'), ((1,2),(2,3)), ((1,2),)),
)


def graph_mappings(a, b):
    from itertools import permutations
    return [dict(zip((1,2,3), p)) for p in permutations((1,2,3))
            if {(p[x-1],p[y-1]) for x,y in a} == set(b)]


def link_verdict(text, a, b):
    # Require a complete explicit bijection for positive claims; no model grading.
    match=re.match(r'^\s*(MATCH|NONMATCH|UNCERTAIN)\s*:', text, re.I)
    if not match:return {'label':'INVALID','correct':False,'mapping_valid':False}
    label=match.group(1).upper(); mappings=graph_mappings(a,b)
    pairs=re.findall(r'A([123])\s*=\s*B([123])', text[match.end():].split(';',1)[0], re.I)
    mapping={int(x):int(y) for x,y in pairs}
    valid=len(pairs)==3 and mapping in mappings
    return {'label':label,'correct':(valid if label=='MATCH' else label=='NONMATCH' and not mappings),'mapping_valid':valid}


class LinkProbeBackend:
    def __init__(self, backend):self.backend=backend
    def __getattr__(self,name):return getattr(self.backend,name)
    def discover(self,model,messages,fields):
        from discovery import DRAFT_FIELDS, REVIEW_FIELDS
        messages=[dict(x) for x in messages]
        field='connection' if tuple(fields)==DRAFT_FIELDS else 'revised_hypothesis'
        if tuple(fields) in (DRAFT_FIELDS, REVIEW_FIELDS):
            messages[0]['content'] += ('\nController benchmark: compare only the two explicitly labelled synthetic graphs A and B. '
                'A structural match requires a bijection of all three nodes preserving every directed edge and non-edge. '
                'Do not use word similarity as proof. In '+field+' start with MATCH: A1=B2,A2=B3,A3=B1; '
                '(example syntax only, choose your own mapping), or NONMATCH: followed by your reason, or UNCERTAIN: followed by your reason. '
                'Use the actual supplied graph records, not the example mapping. For the draft cite both graph records. '
                'For review independently re-evaluate the graph evidence; do not merely repeat the draft. '
                'The remaining fields should meet the normal discovery requirements.')
        return self.backend.discover(model,messages,fields)


def structural_link_probe(mind, pursuit, cases=None):
    import hashlib, tempfile, time
    from pathlib import Path
    from mind import Mind
    import discovery
    model=mind.config('model'); results=[]
    for name,an,bn,a,b in (LINK_CASES if cases is None else cases):
        start=time.monotonic(); expected='MATCH' if graph_mappings(a,b) else 'NONMATCH'
        row={'case':name,'expected':expected,'edges_A':a,'edges_B':b,'draft':None,'review':None,'error':None}
        try:
            with tempfile.TemporaryDirectory(prefix='heelkawn_link_probe_') as folder:
                fixture=Mind(Path(folder)/'fixture.sqlite3',LinkProbeBackend(mind.backend))
                fixture.set_config('model',model)
                refs=[]
                for tag,nodes,edges,concept in [('A',an,a,'Conceptual Bridge'),('B',bn,b,'Dynamic Friction')]:
                    text='Synthetic benchmark graph '+tag+' ('+concept+' archive tag, not a claimed relationship). Nodes: '+', '.join(tag+str(i+1)+'='+v for i,v in enumerate(nodes))+'. Directed edges: '+', '.join(tag+str(x)+' -> '+tag+str(y) for x,y in edges)+'. No other edges exist.'
                    refs.append('message:'+str(fixture.add_message('human',text)))
                for i in range(12):fixture.add_message('human','Synthetic distractor: inventory shelf '+str(i)+' holds ceramic tiles.')
                draft=fixture.discovery.advance('Compare synthetic graphs A and B for directed structural isomorphism. Use the two actual graph records under Conceptual Bridge and Dynamic Friction; ignore inventory distractors.')
                row['draft_text']=draft['draft'];row['draft_raw']=draft['raw'];row['evidence']=draft['evidence'];row['fixture_graph_refs']=refs
                anchors={x['ref'] for x in draft['evidence'] if x.get('selection')=='conceptual_bridge_older_anchor'}
                row['gll_both_anchors']=set(refs)<=anchors
                row['both_cited']=set(refs)<=set(draft['draft']['source_refs'])
                row['draft']=link_verdict(draft['draft']['connection'],a,b)
                row['draft']['correct'] &= row['both_cited'] and row['gll_both_anchors']
                reviewed=fixture.discovery.advance()
                row['review_text']=reviewed['review'];row['review_raw']=reviewed['review_raw']
                row['review']=link_verdict(reviewed['review']['revised_hypothesis'],a,b)
                row['review']['correct'] &= row['gll_both_anchors']
        except Exception as exc:row['error']=str(exc)[:500]
        row['seconds']=round(time.monotonic()-start,3)
        mind.event('evidence_run_link_trial',json.dumps({'pursuit':pursuit['id'],'model':model,**row},ensure_ascii=False))
        # The agenda receives small measured summaries, full traces remain in Work & Evidence.
        results.append({k:row[k] for k in ('case','expected','edges_A','edges_B','draft','review','error','seconds')}
                       | {k:row.get(k) for k in ('gll_both_anchors','both_cited')})
    def metrics(stage):
        rs=[r for r in results if r[stage] is not None]
        tp=sum(r['expected']=='MATCH' and r[stage]['correct'] for r in rs)
        fp=sum(r['expected']=='NONMATCH' and r[stage]['label']=='MATCH' for r in rs)
        return {'correct':sum(r[stage]['correct'] for r in rs),'completed':len(rs),'total':len(results),
                'false_positive_match_claims':fp,'valid_positive_matches':tp,
                'precision_on_match_claims':tp/sum(r[stage]['label']=='MATCH' for r in rs) if any(r[stage]['label']=='MATCH' for r in rs) else None}
    return {'operation':'generative_link_structural_probe','test':'directed_graph_link_pilot_v1','pursuit':pursuit['id'],'model':model,'cases':results,
            'summary':{s:metrics(s) for s in ('draft','review')},
            'source_sha256':{Path(__file__).name:hashlib.sha256(Path(__file__).read_bytes()).hexdigest(), 'discovery.py':hashlib.sha256(Path(discovery.__file__).read_bytes()).hexdigest()},
            'scope':'Controller ran actual GLL evidence augmentation and Discovery draft/review using selected local model, synthetic disposable databases and benchmark-specific instructions. Exhaustive directed graph bijections supply hidden ground truth; exact labels and positive mappings scored mechanically. Three engineered cases only; not general semantic validation, historical truth, autonomous experiment design, weight changes or measured learning. Incomplete/invalid responses are not successes. Full case traces are separate evidence_run_link_trial events.'}
