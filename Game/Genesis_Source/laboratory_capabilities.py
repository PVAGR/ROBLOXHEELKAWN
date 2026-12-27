"""Declarative experiments; no Python code execution or external side effects."""
import ast,json,itertools,keyword
from fractions import Fraction

SCOPES={
 'finite':'Exact finite model-designed simulation, not external observations.',
 'transition':'One-step predictions on actual simulated states. Fictional rules only, not real-world physics.',
 'world_history':__import__('world_history').SCOPE,
 'table':'Exact calculations on supplied, unverified data. No independent observation or causal proof.'}

def configuration(plan):
    spec=json.loads(plan['variables'])
    if not isinstance(spec,dict):raise ValueError('Variables must be an object')
    if not isinstance(spec.get('kind'),str):return 'finite',spec,None
    kind=spec['kind']
    if kind not in SCOPES or kind=='finite':raise ValueError('Unsupported structured capability')
    keys={'kind','initial','steps'} if kind=='transition' else {'kind','through','target','source_sha256'} if kind=='world_history' else {'kind','rows','target'}
    if not keys<=spec.keys() or set(spec)-keys-{'pursuit'}:raise ValueError('Invalid capability fields')
    pursuit=spec.get('pursuit')
    if pursuit is not None and (type(pursuit) is not int or not 0<pursuit<2**63):raise ValueError('Invalid pursuit')
    return kind,spec,pursuit

def name(k):return isinstance(k,str) and k.isascii() and k.isidentifier() and not keyword.iskeyword(k) and len(k)<=16

def split(rows,kind,pursuit=None):
    from autonomous_lab import digest
    if len({r['observed'] for r in rows})<2:raise ValueError('Varying outcomes required')
    # Preserve complete trace; deterministic subset for legacy transfer. Not independent holdout.
    rows=sorted(rows,key=lambda r:digest(r['inputs'])); n=max(2,len(rows)//4)
    return {'scope':SCOPES[kind],'capability':kind,'pursuit':pursuit,'total':len(rows),'correct':sum(r['match'] for r in rows),'counterexamples':sum(not r['match'] for r in rows),'training':rows[n:],'holdout':rows[:n]}

def evaluate_structured(plan,m=None):
    from autonomous_lab import expression,checked
    kind,spec,pursuit=configuration(plan)
    if kind=='finite':raise ValueError('Not structured')
    if kind=='world_history':
        from world_history import evaluate
        return evaluate(m,plan,spec,pursuit)
    rows=[]
    if kind=='transition':
        initial=spec['initial'];steps=spec['steps']
        if not isinstance(initial,list) or not 1<=len(initial)<=32 or any(type(x) is not int or abs(x)>100 for x in initial) or len(set(initial))!=len(initial):raise ValueError('Invalid initial states')
        if type(steps) is not int or not 8<=steps<=256 or len(initial)*steps>8192:raise ValueError('Invalid step budget')
        env=expression(plan['environment'],{'state','step'});pred=expression(plan['prediction'],{'state','step'})
        if ast.dump(ast.parse(plan['environment'],mode='eval'))==ast.dump(ast.parse(plan['prediction'],mode='eval')):raise ValueError('Distinct rules required')
        for start in initial:
            state=start
            for t in range(steps):
                case={'state':state,'step':t};actual=env(case);guess=pred(case)
                if type(actual) is not int or type(guess) is not int:raise ValueError('Integer state required')
                rows.append({'inputs':case,'initial':start,'observed':actual,'predicted':guess,'match':actual==guess});state=actual
    else:
        data=spec['rows'];target=spec['target']
        if not isinstance(data,list) or not 8<=len(data)<=128 or not isinstance(data[0],dict):raise ValueError('8 to 128 observations required')
        cols=set(data[0])
        if not 2<=len(cols)<=5 or not all(name(k) for k in cols) or not isinstance(target,str) or target not in cols:raise ValueError('Invalid columns')
        if plan['environment']!=target:raise ValueError('Environment must name the observed column')
        pred=expression(plan['prediction'],cols-{target})
        for row in data:
            if not isinstance(row,dict) or set(row)!=cols or any(type(v) is not int or abs(v)>1000000 for v in row.values()):raise ValueError('Invalid observation')
            case={k:v for k,v in row.items() if k!=target};guess=pred(case);actual=row[target]
            if type(guess) is not int:raise ValueError('Integer prediction required')
            rows.append({'inputs':case,'observed':actual,'predicted':guess,'match':guess==actual})
    result=split(rows,kind,pursuit)
    errors=[abs(x['predicted']-x['observed']) for x in rows]
    result['mean_absolute_error_exact']=str(Fraction(sum(errors),len(errors)))
    result['mean_observed_exact']=str(Fraction(sum(x['observed'] for x in rows),len(rows)))
    return result

def signature(plan):
    from autonomous_lab import digest
    kind,spec,_=configuration(plan)
    spec=dict(spec);spec.pop('pursuit',None)
    if kind=='finite':spec={k:sorted(v) for k,v in spec.items()}
    elif kind=='transition':spec['initial']=sorted(spec['initial'])
    elif kind=='table':spec['rows']=sorted(spec['rows'],key=digest)
    return digest([spec,ast.dump(ast.parse(plan['environment'],mode='eval')),ast.dump(ast.parse(plan['prediction'],mode='eval'))])
