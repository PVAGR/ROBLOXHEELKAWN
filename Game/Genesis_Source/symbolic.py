"""Leibniz-inspired finite symbolic calculus. Explicit mapping, exhaustive checks.
No eval, arbitrary code, or assertion of truth outside supplied premises.
"""
import itertools,json,re

OPS={'NOT','AND','OR','XOR'}
NAME=re.compile(r'[A-Za-z][A-Za-z0-9_]{0,23}')

def compile_formula(text,names):
    if not isinstance(text,str) or len(text)>256:raise ValueError('Formula must be at most 256 characters')
    tokens=re.findall(r'[A-Za-z][A-Za-z0-9_]*|[01]|[()]|[^\s]',text);pos=0
    def atom():
        nonlocal pos
        if pos>=len(tokens):raise ValueError('Missing operand')
        t=tokens[pos];pos+=1
        if t=='NOT':return ('NOT',atom())
        if t=='(':
            node=expr(0)
            if pos>=len(tokens) or tokens[pos]!=')':raise ValueError('Missing closing parenthesis')
            pos+=1;return node
        if t in names or t in ('0','1'):return ('value',t)
        raise ValueError('Unknown symbol: '+t)
    precedence={'OR':1,'XOR':2,'AND':3}
    def expr(minimum):
        nonlocal pos
        left=atom()
        while pos<len(tokens) and tokens[pos] in precedence and precedence[tokens[pos]]>=minimum:
            op=tokens[pos];pos+=1;left=(op,left,expr(precedence[op]+1))
        return left
    node=expr(0)
    if pos!=len(tokens):raise ValueError('Unexpected token')
    def evaluate(n,env):
        if n[0]=='value':return int(n[1]) if n[1] in ('0','1') else env[n[1]]
        if n[0]=='NOT':return 1-evaluate(n[1],env)
        a,b=evaluate(n[1],env),evaluate(n[2],env)
        return {'AND':a&b,'OR':a|b,'XOR':a^b}[n[0]]
    return lambda env:evaluate(node,env)

def solve(spec):
    if not isinstance(spec,dict) or set(spec)-{'symbols','observations','candidates'}:raise ValueError('Use symbols, observations, optional candidates')
    symbols=spec.get('symbols');obs=spec.get('observations');candidates=spec.get('candidates',[])
    if not isinstance(symbols,dict) or not 1<=len(symbols)<=4 or any(not NAME.fullmatch(k) or k in OPS or not isinstance(v,str) or not v.strip() or len(v)>120 for k,v in symbols.items()):raise ValueError('Use 1-4 distinct named symbols with descriptions')
    names=list(symbols);cases=[''.join(map(str,b)) for b in itertools.product((0,1),repeat=len(names))]
    if not isinstance(obs,list) or not 1<=len(obs)<=32:raise ValueError('Use 1-32 observed rows')
    known={};conflicts=[]
    for row in obs:
        if not isinstance(row,dict) or set(row)!={'input','output'} or row['input'] not in cases or type(row['output']) is not int or row['output'] not in (0,1):raise ValueError('Invalid observed row')
        x,y=row['input'],row['output']
        if x in known and known[x]!=y:conflicts.append(x)
        known[x]=y
    if not isinstance(candidates,list) or len(candidates)>32 or any(not isinstance(f,str) for f in candidates):raise ValueError('Invalid candidates')
    checks=[]
    for f in dict.fromkeys(candidates):
        fn=compile_formula(f,names);pred={x:fn(dict(zip(names,map(int,x)))) for x in cases}
        checks.append({'formula':f,'predictions':pred,'mismatches':[x for x,y in known.items() if pred[x]!=y]})
    compatible=[c for c in checks if not c['mismatches']] if not conflicts else []
    # Complete table: enumerate conjunctions of literals that cover only true rows.
    # Find an exact minimum literal-count DNF by finite dynamic programming.
    formula=None
    if not conflicts and len(known)==len(cases):
        true={x for x,y in known.items() if y}; false=set(cases)-true
        if not true:formula='0'
        elif not false:formula='1'
        else:
            terms=[]
            for pattern in itertools.product((-1,0,1),repeat=len(names)):
                covered=frozenset(x for x in cases if all(p==-1 or p==int(b) for p,b in zip(pattern,x)))
                if covered and not covered&false:
                    parts=[('NOT ' if p==0 else '')+n for n,p in zip(names,pattern) if p!=-1]
                    terms.append((covered,' AND '.join(parts),len(parts)))
            dp={frozenset():(0,())}
            for covered,term,cost in terms:
                for old,(score,chosen) in list(dp.items()):
                    new=old|covered; val=(score+cost,chosen+(term,))
                    if new not in dp or (val[0],len(val[1]),val[1])<(dp[new][0],len(dp[new][1]),dp[new][1]):dp[new]=val
            chosen=dp[frozenset(true)][1];formula=' OR '.join('('+t+')' if len(chosen)>1 and ' AND ' in t else t for t in chosen)
    # Distinguish genuinely different candidate truth tables, not syntactic synonyms.
    unobserved=[x for x in cases if x not in known]
    vectors={tuple(c['predictions'][x] for x in cases) for c in compatible}
    probes=[]
    if len(vectors)>1:
        for x in unobserved:
            one=sum(v[cases.index(x)] for v in vectors);zero=len(vectors)-one
            if zero and one:probes.append({'input':x,'candidates_if_0':zero,'candidates_if_1':one,'worst_case_remaining':max(zero,one)})
    probes.sort(key=lambda p:(p['worst_case_remaining'],p['input']))
    return {'probe_plan':{'distinct_compatible_truth_tables':len(vectors),'ranked_discriminating_inputs':probes,'scope':'Ranked by minimax remaining distinct candidate truth tables; assumes supplied candidate family and stable noiseless observations, not probability or empirical truth.'},'symbols':symbols,'observations':obs,'conflicts':sorted(set(conflicts)),'candidate_checks':checks,'compatible':[c['formula'] for c in compatible],'complete_table_formula':formula,'unknown_rows':[x for x in cases if x not in known],'scope':'Exact finite Boolean calculation over supplied mapping and observations; not empirical or semantic verification.'}

def explicit(text):
    if not text.lower().startswith('symbolic:'):return None
    def unique(pairs):
        d={}
        for k,v in pairs:
            if k in d:raise ValueError('Duplicate JSON field: '+k)
            d[k]=v
        return d
    return solve(json.loads(text.split(':',1)[1],object_pairs_hook=unique))

# Narrow ordinary-language adapters for the documented observation grammar.
# No model-written observations or conclusions are used as inputs.
GATE_ROW=re.compile(r'\b(no token|token)(?: and | but |,\s*)(no sash|sash)\s*=\s*(closed|open)\b',re.I)
GATE_BOTH=re.compile(r'\bboth the copper token and the blue sash\b[^.!?]{0,100}\bgate remained (closed|open)\b',re.I)
GATE_CAND=['T','S','T AND S','T OR S','T XOR S']
MACHINE=re.compile(r'a machine activates when neither switch is enabled or when only switch ([AB]) is enabled, but never when switch ([AB]) is enabled',re.I)

def natural(mind,text,mid,pilot):
    match=MACHINE.search(text)
    if match and match.group(1).upper()!=match.group(2).upper() and re.search(r'Boolean rule',text,re.I):
        inhibitory=match.group(2).upper();spec={'symbols':{'A':'switch A enabled','B':'switch B enabled'},'observations':[{'input':x,'output':int(x['AB'.index(inhibitory)]=='0')} for x in ('00','01','10','11')],'candidates':['NOT A','NOT B','NOT A AND B','NOT B AND A','A XOR B']}
        return solve(spec),[{'message':mid,'quote':match.group(0)}]
    # Gate mapping is accepted only from a full named scenario, or a specific follow-up
    # in the same pilot. Never retrieve a different pilot's fictional law implicitly.
    initial='copper token and a blue sash' in text.lower() and len(GATE_ROW.findall(text))>=3 and 'token only, sash only, both required, either sufficient, or exactly one required' in text.lower()
    follow=pilot is not None and (GATE_BOTH.search(text) or re.search(r'audit your last response against all four recorded observations',text,re.I))
    if not initial and not follow:return None
    history=[]
    if follow and not initial:
        history=mind.rows('SELECT h.id,h.text FROM pilot_turns p JOIN dialogue_engines e ON e.message=p.response JOIN messages h ON h.id=e.human_message WHERE p.session=? AND h.id<? ORDER BY h.id',(pilot,mid))
        starts=[i for i,r in enumerate(history) if 'copper token and a blue sash' in r['text'].lower() and len(GATE_ROW.findall(r['text']))>=3 and 'token only, sash only, both required, either sufficient, or exactly one required' in r['text'].lower()]
        if not starts:return None
        if not GATE_BOTH.search(text) and not (history and (GATE_BOTH.search(history[-1]['text']) or re.search(r'audit your last response against all four recorded observations',history[-1]['text'],re.I))):return None
        history=history[starts[-1]:]
    history.append({'id':mid,'text':text});rows=[];sources=[]
    for r in history:
        for q in GATE_ROW.finditer(r['text']):
            t,s,y=[z.lower() for z in q.groups()];rows.append({'input':str(int(t=='token'))+str(int(s=='sash')),'output':int(y=='open')});sources.append({'message':r['id'],'quote':q.group(0)})
        q=GATE_BOTH.search(r['text'])
        if q:rows.append({'input':'11','output':int(q.group(1).lower()=='open')});sources.append({'message':r['id'],'quote':q.group(0)})
    if not rows:return None
    return solve({'symbols':{'T':'copper token present','S':'blue sash present'},'observations':rows,'candidates':GATE_CAND}),sources

def render(r,sources):
    lines=['[Controller symbolic calculation; independently evaluated under the supplied fictional premises.]','Symbols: '+ '; '.join(k+' = '+v for k,v in r['symbols'].items())]
    if sources:lines+=['Source observations:']+['- Human record #'+str(x['message'])+': '+x['quote'] for x in sources]
    if r['conflicts']:return '\n'.join(lines+['Conflicting observations for '+', '.join(r['conflicts'])+'. No stable rule can be established; reconcile the inputs.'])
    known={r['input']:r['output'] for r in r['observations']}
    names=list(r['symbols']);cases=[''.join(map(str,b)) for b in itertools.product((0,1),repeat=len(names))]
    lines+=['','| Input ('+', '.join(names)+') | Observed | '+' | '.join(c['formula'] for c in r['candidate_checks'])+' |' if r['candidate_checks'] else '| Input | Observed |', '|---|'+'---|'*(1+len(r['candidate_checks']))]
    for x in cases:
        lines+=['| '+x+' | '+str(known.get(x,'unknown'))+' | '+''.join(str(c['predictions'][x])+(' (mismatch)' if x in c['mismatches'] else '')+' | ' for c in r['candidate_checks'])]
    lines+=['','Candidate checks:']+['- '+c['formula']+(': matches every observed row' if not c['mismatches'] else ': fails '+', '.join(c['mismatches'])) for c in r['candidate_checks']]
    lines+=['Compatible supplied candidates: '+(', '.join(r['compatible']) or 'none')+'.']
    if r['complete_table_formula'] is not None:lines+=['Exact minimum-literal disjunctive rule for the complete table: '+r['complete_table_formula']+'.']
    plan=r['probe_plan']
    if plan['ranked_discriminating_inputs']:
        best=plan['ranked_discriminating_inputs'][0];lines+=['Next discriminating observation: '+best['input']+' (if 0: '+str(best['candidates_if_0'])+' compatible truth tables; if 1: '+str(best['candidates_if_1'])+'). Conditional on the supplied candidate family.']
    for x in r['unknown_rows']:
        values={c['predictions'][x] for c in r['candidate_checks'] if c['formula'] in r['compatible']}
        lines+=['Unobserved '+x+': '+(str(next(iter(values)))+' conditional on the supplied candidate set; unrestricted alternatives remain possible' if len(values)==1 else 'undetermined')+'.']
    lines+=['This verifies the finite calculation, not real-world mechanisms, general reasoning, or the truth of the premises.']
    return '\n'.join(lines)
