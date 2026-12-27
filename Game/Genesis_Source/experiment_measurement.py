"""Independent bounded measurement of realized outcomes, not a general prose grader."""
import json

FIELDS=('minimum_unmet','a_actual_unmet','a_avoidable','a_optional_units',
        'b_actual_unmet','b_avoidable','b_optional_units')
DEFINITIONS=('Actual unmet essential = sum(max(0, essential[i] - allocation[i])) across households. '
             'The theoretical minimum = max(0, sum(essential) - supply); it is not the measured outcome. '
             'Avoidable shortfall = actual unmet minus theoretical minimum. '
             'Actual optional units = sum(max(0, allocation[i] - essential[i])). '
             'Measure each policy using its own allocation, not the common theoretical bound. '
             'A baseline must be the named algorithm, not a random surrogate. '
             'Do not claim the illustrative test has been run in the real world.')

def measure(case, allocation):
    supply=case['supply']; homes=case['households']
    if type(supply) is not int or supply<0 or not homes or len(homes)!=len(allocation): raise ValueError('Invalid case shape')
    if any(type(h[k]) is not int or h[k]<0 for h in homes for k in ('essential','optional')): raise ValueError('Invalid demand')
    if any(type(a) is not int or not 0<=a<=h['essential']+h['optional'] for h,a in zip(homes,allocation)) or sum(allocation)>supply: raise ValueError('Infeasible allocation')
    lower=max(0,sum(h['essential'] for h in homes)-supply)
    unmet=sum(max(0,h['essential']-a) for h,a in zip(homes,allocation))
    return {'minimum_unmet':lower,'actual_unmet':unmet,'avoidable':unmet-lower,
            'optional_units':sum(max(0,a-h['essential']) for h,a in zip(homes,allocation))}

def expected(inp):
    a=measure(inp['case'],inp['allocation_a']); b=measure(inp['case'],inp['allocation_b'])
    return {'minimum_unmet':a['minimum_unmet'],**{'a_'+k:a[k] for k in ('actual_unmet','avoidable','optional_units')},**{'b_'+k:b[k] for k in ('actual_unmet','avoidable','optional_units')}}

def probe(packet):
    # Small fresh synthetic contrast derived from run-specific supply; no actual village data.
    n=packet['counterexample']['case']['supply']%5
    offset=n%3
    return {'case':{'supply':12+n,'households':[{'essential':7+n,'optional':5},{'essential':8+n,'optional':5}]},
            'allocation_a':[9+n+offset,3-offset],'allocation_b':[5+n,7]}

def grade(raw,inp):
    exp=expected(inp)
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
    return {'status':'mismatch' if mismatch else 'matched','input':inp,'expected':exp,'actual':actual,'mismatched_fields':mismatch,'raw':raw,
            'scope':'Synthetic measurement checkpoint only; proposed experimental design and prose remain unverified.'}

def read_model(backend,model,inp):
    instruction=('Calculate from the supplied case, without assuming either allocation is ideal. First add essential demands and subtract supply; clamp at zero. '
                 'For each household separately, subtract its A allocation from essential demand and clamp at zero, then do the same for B. '
                 'Add the clamped differences for each policy. Optional units are the sum of positive allocation minus essential differences, separately per policy. '
                 'Avoidable shortage is each policy actual unmet minus the common minimum. Check that actual unmet is at least minimum and that optional units are zero for any allocation entirely below essential demands. '
                 'Return exactly one JSON object of integers: '+', '.join(FIELDS)+'. No prose.')
    messages=[{'role':'system','content':instruction},{'role':'user','content':json.dumps(inp)}]
    try:
        reader=getattr(backend,'read_allocation',None)
        raw=reader(model,messages,FIELDS) if reader else backend.chat(model,messages)
        return grade(raw,inp)
    except Exception as e:
        result=grade('',inp); result.update(status='error',error=str(e)[:500]); return result
