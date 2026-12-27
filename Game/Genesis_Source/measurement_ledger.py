"""Inspectable deterministic calculator, separate from model predictions.
Only finite synthetic allocations; no arbitrary code execution or external effects.
"""
import json
import experiment_measurement as m

FIELDS=('preferred_policy','avoidable_reduction','minimum_unmet','preferred_optional_units')

def calculate(inp):
    totals=m.expected(inp)  # validates both allocation vectors before producing a ledger
    case=inp['case']; homes=case['households']
    rows=[]
    for i,(h,a,b) in enumerate(zip(homes,inp['allocation_a'],inp['allocation_b']),1):
        e=h['essential']; row={'household':i,'essential':e,'optional_cap':h['optional']}
        for key,x in (('a',a),('b',b)):
            row[key]={'allocation':x,'essential_served':min(e,x),'unmet':max(0,e-x),'optional_units':max(0,x-e)}
        rows.append(row)
    return {'version':'allocation-ledger-v1','input':inp,'rows':rows,'supply':case['supply'],
            'total_essential':sum(h['essential'] for h in homes),'totals':totals,
            'unused_a':case['supply']-sum(inp['allocation_a']), 'unused_b':case['supply']-sum(inp['allocation_b']),
            'scope':'Computed synthetic outcomes, not a model inference, observed physical water use, or fairness score.'}

def comparison(ledger):
    t=ledger['totals']; a=t['a_avoidable']; b=t['b_avoidable']
    if a==b: raise ValueError('Comparison requires a unique lower avoidable shortage')
    winner=1 if a<b else 2
    return {'preferred_policy':winner,'avoidable_reduction':abs(a-b),'minimum_unmet':t['minimum_unmet'],
            'preferred_optional_units':t['a_optional_units' if winner==1 else 'b_optional_units']}

def grade(raw,ledger):
    exp=comparison(ledger)
    def unique(pairs):
        out={}
        for k,v in pairs:
            if k in out: raise ValueError('Duplicate field')
            out[k]=v
        return out
    try: actual=json.loads(raw,object_pairs_hook=unique)
    except (ValueError,TypeError): actual=None
    shape=isinstance(actual,dict) and set(actual)==set(FIELDS) and all(type(v) is int for v in actual.values())
    mismatch=[k for k in FIELDS if not shape or actual[k]!=exp[k]]
    return {'status':'matched' if not mismatch else 'mismatch','expected':exp,'actual':actual,'raw':raw,'mismatched_fields':mismatch,
            'scope':'Tool-assisted interpretation of independently computed quantities; not unaided arithmetic or general reasoning.'}

def read_model(backend,model,ledger):
    system=('Use the supplied independently computed synthetic allocation ledger. The only objective is lower avoidable shortage. '
            'Return preferred_policy (1 for A, 2 for B), avoidable_reduction (worse minus better), minimum_unmet (common theoretical bound), '
            'preferred_optional_units (actual optional units of preferred policy). Return exactly these four integer fields in JSON. '
            'Do not equate a theoretical minimum with a realized shortage. Do not infer fairness from these numbers.')
    messages=[{'role':'system','content':system},{'role':'user','content':json.dumps(ledger)}]
    try:
        reader=getattr(backend,'read_allocation',None)
        raw=reader(model,messages,FIELDS) if reader else backend.chat(model,messages)
        return grade(raw,ledger)
    except Exception as e:
        result=grade('',ledger); result.update(status='error',error=str(e)[:500]); return result
