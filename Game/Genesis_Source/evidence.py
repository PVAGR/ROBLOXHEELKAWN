"""Bridge from reproducible local experiments to language and investigation.
Only developer-defined synthetic allocation evidence is supported. No execution
of generated code, physical experiments, or inference of real-world efficacy.
"""
import re
import scheduling
from experiments import VERSION, POLICIES, cases, fit, evaluate, score

RESOURCE={'water','rainwater','resource','resources','supply','reserve','reservoir','tank','tanks','food','rations'}
DECISION={'allocation','allocate','allocating','distribution','distribute','ration','rationing','demand','scarcity','shortage','shortfall','household','households','competition','compete','priority','prioritize','conservation','mulch','drought','fair','fairness','essential'}

def relevant(text):
    tokens=set(re.findall(r'[a-z]+',text.lower()))
    return bool(tokens & RESOURCE and tokens & DECISION)

def reconstruct(record):
    """Recompute rather than trusting passed=true or model prose. Fixed domain and bounded seeds."""
    try:
        seed=record['seed']; selected=record['selected']
        if record.get('version')!=VERSION or record.get('passed') is not True or type(seed) is not int or not 0<=seed<2**31 or selected not in POLICIES:
            return None
        training=cases(seed,24); heldout=cases(seed+2**31,16)
        chosen,training_scores=fit(training)
        if chosen!=selected or record['training_cases']!=training or record['heldout_cases']!=heldout or record['training_scores']!=training_scores:
            return None
        rows={p:[evaluate(c,p) for c in heldout] for p in POLICIES}
        scores={p:list(score(v)) for p,v in rows.items()}
        baseline='conservation_first'; a=scores[selected]; b=scores[baseline]
        if record['baseline']!=baseline or record['baseline_score']!=b or record['selected_score']!=a or record['heldout_all_policy_scores']!=scores or record['baseline_results']!=rows[baseline] or record['selected_results']!=rows[selected] or not (a[0]==0 and a<b):
            return None
        i=max(range(len(heldout)),key=lambda i:rows[baseline][i]['avoidable_shortfall'])
        return {'experiment_id':record['id'],'version':VERSION,'scope':'Synthetic allocation only; no empirical water savings, fairness, or real-world outcomes established.',
                'objective':'Minimize avoidable essential shortfall first, then maximize weighted optional allocation.',
                'selected':selected,'baseline_policy':baseline,'heldout_count':16,'scores':scores,
                'aggregate_totals':{p:{'total_avoidable_shortfall':v[0],'total_weighted_optional_allocation':-v[1]} for p,v in scores.items()},
                'counterexample':{'scope':'ONE case only; not aggregate totals.','case_index':i,'baseline_policy':baseline,'selected_policy':selected,'case':heldout[i], 'baseline':rows[baseline][i], 'selected':rows[selected][i]},
                'provenance':'Recomputed from recorded seed; training selection frozen before holdout.'}
    except (KeyError,TypeError,ValueError,IndexError):
        return None

class Evidence:
    def __init__(self,mind):
        self.m=mind
        with mind.db() as c:
            c.execute('CREATE TABLE IF NOT EXISTS evidence_use(id INTEGER PRIMARY KEY, context TEXT NOT NULL, target INTEGER NOT NULL, experiment INTEGER NOT NULL, packet TEXT NOT NULL)')
    def for_text(self,text):
        allocation_match=relevant(text); scheduling_match=scheduling.relevant(text)
        # A mixed-domain question cannot safely select a single experiment.
        if allocation_match==scheduling_match: return None
        version=VERSION if allocation_match else scheduling.VERSION
        restore=reconstruct if allocation_match else scheduling.reconstruct
        # Bound retrieval to the latest 20 experiments. Do not use incompatible or failed records.
        import json
        for row in self.m.rows('SELECT id,report FROM experiments WHERE version=? ORDER BY id DESC LIMIT 20',(version,)):
            try:
                record=json.loads(row['report']); record['id']=row['id']
            except (TypeError,ValueError): continue
            packet=restore(record)
            if packet: return packet
        return None
    def record(self,context,target,packet):
        import json
        if packet:
            with self.m.db() as c:
                c.execute('INSERT INTO evidence_use(context,target,experiment,packet) VALUES(?,?,?,?)',(context,target,packet['experiment_id'],json.dumps(packet,sort_keys=True)))
    def history(self):
        return self.m.rows('SELECT * FROM evidence_use ORDER BY id')
    def state(self):
        return self.m.rows('SELECT id,context,target,experiment FROM evidence_use ORDER BY id DESC LIMIT 20')

INSTRUCTION=('The controller supplied reproducible synthetic experiment evidence. Use it when relevant; cite its experiment ID. '
             'Aggregate totals sum ALL held-out cases; the counterexample covers ONE case only. Never substitute one for the other. '
             'Scores are [avoidable essential shortfall, negative weighted optional allocation]; lower is better, first coordinate takes precedence. '
             'Weighted optional allocation is a score, not liters or water saved. Zero avoidable shortage can coexist with unavoidable shortage. '
             'Zero avoidable shortfall is NOT zero total unmet essential demand. '
             'Do not generalize to real-world effects, call a different proposal tested, or treat the chosen objective as universal morality. '
             'The counterexample is a synthetic case, not observed history. The baseline_policy and selected_policy fields name the actual policies; do not relabel them. If new assumptions are needed, label them.')

SCHEDULING_INSTRUCTION=('This is reproducible synthetic single-machine scheduling evidence only. Lower total weighted tardiness is better. The FIFO, earliest_deadline, selected and exact_optimum totals are separate measurements across the same held-out cases. The selected policy is a weighted priority formula, not necessarily optimal. Do not interpret cost as time saved, real-world efficiency or allocation evidence. Cite experiment ID and distinguish hypotheses from tested results.')

def instruction_for(packet):
    return SCHEDULING_INSTRUCTION if packet.get('version')==scheduling.VERSION else INSTRUCTION


def exact_query(text):
    """Deliberately narrow scope: exact pair request, not unrestricted semantic parsing."""
    t=' '.join(text.lower().split())
    if len(t)>800 or not re.search(r'baseline\s*=\s*number\s*;\s*selected\s*=\s*number',t): return None
    if scheduling.relevant(t) and not relevant(t):
        if all(x in t for x in ('synthetic','fifo','selected','weighted tardiness')) and re.search(r'held[ -]out',t) and re.search(r'\b(total|aggregate|sum)\b',t) and not re.search(r'\b(not|except|instead|training|fresh|percentage|average|single|counterexample|optimum|earliest)\b',t.replace('not estimates','')):
            return 'schedule_aggregate'
        return None
    if not all(x in t for x in ('synthetic','allocation','conservation_first','selected','avoidable','shortfall')): return None
    if re.search(r'\b(not|except|instead|unmet|bonus|optional|training|fresh|percentage|average|hypothetical)\b',t.replace('not estimates','')): return None
    aggregate=bool(re.search(r'\b(total|aggregate|sum)\b',t) and re.search(r'held[ -]out',t))
    single=bool(re.search(r'\b(counterexample|single case|one case)\b',t))
    if aggregate==single: return None
    return 'aggregate' if aggregate else 'single_case'


def scoped_packet(packet,scope):
    if not packet or not scope: return packet
    # Do not expose the competing numeric scope in exact retrieval requests.
    if scope=='schedule_aggregate':
        if packet.get('version')!=scheduling.VERSION: raise ValueError('Wrong evidence domain')
        return dict(packet,metric_scope='TOTAL weighted tardiness across held-out scheduling cases.')
    common={k:packet[k] for k in ('experiment_id','version','scope','objective','selected','baseline_policy','provenance')}
    if scope=='aggregate':
        return dict(common,metric_scope='TOTAL across all held-out cases; no individual case values supplied.',heldout_count=packet['heldout_count'],scores=packet['scores'],aggregate_totals=packet['aggregate_totals'])
    return dict(common,metric_scope='ONE synthetic counterexample only; no aggregate scores supplied.',counterexample=packet['counterexample'])


def expected_pair(packet,scope):
    if scope=='schedule_aggregate': return [packet['totals']['fifo'],packet['totals']['selected']]
    if scope=='aggregate': return [packet['scores']['conservation_first'][0],packet['scores'][packet['selected']][0]]
    if scope=='single_case': return [packet['counterexample'][k]['avoidable_shortfall'] for k in ('baseline','selected')]
    raise ValueError('Unsupported scope')


def check_pair(raw,packet,scope):
    expected=expected_pair(packet,scope)
    match=re.fullmatch(r'\s*baseline\s*=\s*(\d+)\s*;\s*selected\s*=\s*(\d+)\s*',raw,re.I)
    actual=list(map(int,match.groups())) if match else None
    return {'scope':scope,'experiment_id':packet['experiment_id'],'expected':expected,'actual':actual,'raw':raw,'model_matched':actual==expected}


def format_pair(pair): return 'baseline=%d; selected=%d'%tuple(pair)


def investigation_view(packet):
    """Presentation-only projection; keep raw experiment evidence in audit log.
    Avoid giving the language model a signed optimization coordinate and its
    positive equivalent simultaneously. Compute resource bounds directly.
    """
    if not packet or packet.get('version') != VERSION: return packet
    import copy
    result=copy.deepcopy(packet)
    result.pop('scores',None)
    case=result.get('counterexample')
    if case:
        supply=case['case']['supply']
        essential=sum(h['essential'] for h in case['case']['households'])
        case['computed_bounds']={'supply':supply,'total_essential_demand':essential,
            'minimum_possible_unmet_essential':max(0,essential-supply),
            'maximum_possible_optional_units_if_essential_first':max(0,supply-essential)}
    return result
