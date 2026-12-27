"""Bounded evidence reading for synthetic allocation; not a prose verifier."""
import json
from experiments import VERSION

FIELDS=('case_minimum_unmet','case_selected_avoidable','case_optional_supply_ceiling',
        'case_selected_weighted_optional','aggregate_selected_weighted_optional',
        'aggregate_baseline_weighted_optional','hypothetical_minimum_unmet',
        'hypothetical_minimum_avoidable','hypothetical_optional_supply_ceiling')
DEFINITIONS=('Unmet essential is all unmet essential demand. Minimum possible unmet is max(0, demand - supply). '
             'Avoidable shortfall is unmet minus that minimum, never below zero. Its minimum is zero even in scarcity. '
             'The optional supply ceiling under essential-first is max(0, supply - essential demand); actual optional units may be lower. '
             'Weighted optional scores are not water units. A single case and aggregate across all held-out cases are separate. '
             'A hypothetical changed supply is not a measured case.')

def reading_input(packet):
    if packet['version']!=VERSION: raise ValueError('Allocation evidence required')
    c=packet['counterexample']; case=c['case']; demand=sum(h['essential'] for h in case['households']); supply=case['supply']
    return {'experiment_id':packet['experiment_id'],
            'single_case':{'supply':supply,'essential_demand':demand,'selected_unmet':c['selected']['unmet_essential'],
                           'selected_weighted_optional':c['selected']['conservation_bonus']},
            'aggregate':{'case_count':packet['heldout_count'],
                         'selected_weighted_optional':packet['aggregate_totals'][packet['selected']]['total_weighted_optional_allocation'],
                         'baseline_weighted_optional':packet['aggregate_totals'][packet['baseline_policy']]['total_weighted_optional_allocation']},
            'hypothetical_scarcity':{'supply':max(0,demand-7),'essential_demand':demand}}

def expected(inp):
    c=inp['single_case']; a=inp['aggregate']; h=inp['hypothetical_scarcity']; lower=max(0,c['essential_demand']-c['supply'])
    return dict(zip(FIELDS,(lower,max(0,c['selected_unmet']-lower),max(0,c['supply']-c['essential_demand']),
        c['selected_weighted_optional'],a['selected_weighted_optional'],a['baseline_weighted_optional'],
        max(0,h['essential_demand']-h['supply']),0,max(0,h['supply']-h['essential_demand']))))

def grade(raw,inp):
    exp=expected(inp)
    def no_duplicates(pairs):
        out={}
        for k,v in pairs:
            if k in out: raise ValueError('Duplicate field')
            out[k]=v
        return out
    try: actual=json.loads(raw,object_pairs_hook=no_duplicates)
    except (ValueError,TypeError): actual=None
    shape=isinstance(actual,dict) and set(actual)==set(FIELDS) and all(type(v) is int for v in actual.values())
    mismatch=[k for k in FIELDS if not shape or actual[k]!=exp[k]]
    return {'status':'matched' if not mismatch else 'mismatch','input':inp,'expected':exp,'actual':actual,
            'mismatched_fields':mismatch,'raw':raw,'scope':'Structured evidence reading only; prose and novelty remain unverified.'}

def read_model(backend,model,inp):
    instruction=('Read these synthetic allocation data. '+DEFINITIONS+' Return exactly one JSON object with integer fields: '+', '.join(FIELDS)+'. Calculate each from the matching scope. For hypothetical_minimum_avoidable, report the theoretical minimum under ideal routing. No prose.')
    messages=[{'role':'system','content':instruction},{'role':'user','content':json.dumps(inp)}]
    try:
        reader=getattr(backend,'read_allocation',None)
        raw=reader(model,messages,FIELDS) if reader else backend.chat(model,messages)
        return grade(raw,inp)
    except Exception as e:
        result=grade('',inp); result.update(status='error',error=str(e)[:500]); return result
