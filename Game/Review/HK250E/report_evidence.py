"""Advisory evidence projections, not semantic verification of free prose."""
import math

def count(x): return type(x) in (int,float) and math.isfinite(x) and x>=0

def affordability(observation,recipe):
    inventory=observation.get('ownInventory'); recipes=observation.get('materialCosts')
    if not isinstance(inventory,dict) or not isinstance(recipes,dict): return {'status':'unknown'}
    costs=recipes.get(recipe)
    if not isinstance(costs,dict) or not costs or any(not count(v) for v in costs.values()): return {'status':'unknown'}
    rows={k:{'required':v,'carried':inventory.get(k)} for k,v in costs.items() if v>0}
    if any(count(r['carried']) and r['carried']<r['required'] for r in rows.values()): status='insufficient_carried'
    elif all(count(r['carried']) for r in rows.values()): status='sufficient_carried_only'
    else: status='unknown'
    return {'status':status,'observedTick':observation.get('tick'),'materials':rows,'note':'Carried resources only; does not establish access, permission, placement or completion.'}

def classify_report(raw,disposition,refs,prior_refs=()):
    if not isinstance(raw,str) or not raw.strip() or disposition not in ('routine','no_new_insight','new_issue','changed_evidence','hypothesis'): raise ValueError('report envelope')
    if not isinstance(refs,list) or not all(isinstance(x,str) and x for x in refs): raise ValueError('refs')
    # Model disposition and references are unverified; no truth promotion or automatic board publish.
    return {'original':raw,'modelDisposition':disposition,'references':list(refs),'reviewCandidate':disposition in ('new_issue','changed_evidence','hypothesis') and bool(set(refs)-set(prior_refs)),'verified':False}

def peer_statements(rows):
    # Preserve contradictions, never synthesize consensus.
    return [{'actor':r['actor'],'ref':r['ref'],'text':r['text']} for r in rows]

def need_evidence(observation,key):
    needs=observation.get('needs')
    value=needs.get(key) if isinstance(needs,dict) else None
    if key not in ('hunger','energy','warmth') or not count(value) or value>1: return {'status':'unknown'}
    return {'status':'observed','metric':{'hunger':'food fullness','energy':'restedness','warmth':'warmth'}[key],'fraction':value,'tick':observation.get('tick'),'meaning':'0 depleted; 1 satisfied'}

def comparable_observations(a,b):
    """Only explicit typed evidence can support same-target comparison.
    Legacy event or place names alone do not establish site identity or capability.
    """
    fields=('operation','target','targetIncarnation','metric','unit')
    return all(k in a and k in b and a[k] is not None and a[k]==b[k] for k in fields)
