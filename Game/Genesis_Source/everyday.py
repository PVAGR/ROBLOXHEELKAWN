"""Bounded ordinary-dialogue review. No model-generated code is executed.
Arithmetic checks verify written equations, not the natural-language model.
Static Python checks detect syntax and explicit placeholders, not correctness.
"""
import ast,json,re,os
from fractions import Fraction
from exact_math import calculate
from compact_review import review
from affine_checks import comparisons

SCOPE='One bounded localized same-model review; exact numeric equation checks and Python static checks only. Interpretation and program behavior are not independently verified.'

def enabled(backend,local):
    return os.environ.get('HEELKAWN_EVERYDAY_REVIEW','1')!='0' and (backend is local or getattr(backend,'everyday_review',False))

def mode(question,has_sources=False):
    q=question.casefold()
    if re.search(r'\b(?:return|answer|quote)\s+(?:exactly|only|just)\b',q) or re.match(r'^\w+:',q):return None
    if re.search(r'\b(?:python|function|software|code|debug|sqlite|programming|dictionary|batch)\b',q):return 'software'
    if re.search(r'\b(?:profit|budget|supplier|delivery|cost|margin|price|revenue|discount|calculate|inventory)\b',q) and (re.search(r'\d',q) or re.search(r'\b(?:revise|changed|recalculate)\b',q)):return 'quantitative'
    if has_sources and re.search(r'\b(?:explain|connect|compare|describe|duties|interpret|apply|distinguish|summari[sz]e)\b',q):return 'source'
    if re.search(r'\b(?:hypothesis|counterexample|experimental|scientific|evidence could|diagnosis|pilot|responsibilities)\b',q):return 'critical'
    return None

def equations(text):
    # Only math-delimited or entire plain numeric equations, never arbitrary code.
    parts=re.split(r'```[\s\S]*?```',text)
    spans=[]
    for part in parts:
        spans.extend(re.findall(r'\$\$([\s\S]*?)\$\$|(?<!\$)\$([^$\n]+)\$(?!\$)|\\\(([\s\S]*?)\\\)|\\\[([\s\S]*?)\\\]',part))
        # Handle a numeric expression ending in '=' inside inline math followed by a bold numeric result.
        for m in re.finditer(r'(?<!\$)\$([^$\n]+?=)\s*\$\s*\*\*([+-]?[\d,]+(?:\.\d+)?)\b',part):spans.append((m.group(1)+m.group(2),))
        for line in part.splitlines():
            if re.fullmatch(r'[\d.,+*/()=\-\s]+',line.strip()) and '=' in line:spans.append((line,))
    checks=[];seen=set()
    for tup in spans:
        s=next((x for x in tup if x),'').strip()
        s=s.replace('\\times','*').replace('\\cdot','*').replace('\\div','/').replace('×','*').replace('−','-')
        s=re.sub(r'(?<=\d),(?=\d{3}(?:\D|$))','',s)
        s=re.sub(r'\\(?:mathbf|textbf)\{([\d.,+\- ]+)\}',r'\1',s)
        s=re.sub(r'(\d+(?:\.\d+)?)\\?%',r'(\1/100)',s)
        # Only accept full numeric expressions on both sides; skip symbolic, inequalities, units, prose.
        if s in seen or '=' not in s or len(s)>256:continue
        seen.add(s);terms=[x.strip() for x in s.split('=')]
        if len(terms)>6 or len(terms)<2:continue
        try:vals=[Fraction(calculate(t)['exact']) for t in terms]
        except (ValueError,ArithmeticError):continue
        checks.append({'equation':s,'exact_values':[str(v) for v in vals],'correct':len(set(vals))==1})
        if len(checks)>=24:break
    return checks

def code_checks(text):
    out=[]
    for block in re.findall(r'```(?:python|py)\s*\n([\s\S]*?)```',text,re.I)[:6]:
        if len(block)>16000:continue
        try:
            tree=ast.parse(block);issues=[]
            for n in ast.walk(tree):
                if isinstance(n,ast.Pass):issues.append('pass statement at line '+str(n.lineno)+'; inspect whether intentional or unfinished')
                elif isinstance(n,ast.Expr) and isinstance(n.value,ast.Constant) and n.value.value is Ellipsis:issues.append('ellipsis placeholder at line '+str(n.lineno))
            out.append({'syntax_valid':True,'issues':issues,'scope':'Static parse only; no code execution.'})
        except (SyntaxError,ValueError) as e:out.append({'syntax_valid':False,'issues':[str(e)[:240]],'scope':'Static parse only; no code execution.'})
    return out

def audit(text):return {'equations':equations(text),'python':code_checks(text),'affine_comparisons':comparisons(text)}
def defects(a):return any(not x['correct'] for x in a['equations']) or any(not x['syntax_valid'] or x['issues'] for x in a['python'])

def improve(backend,model,question,draft,context,category,sources=()):
    first=audit(draft)
    try:
        r=review(backend,model,question,draft,context,category,first,sources);final=r['answer'];second=audit(final)
        # Do not accept a patch that removes the evidence for a known failing check,
        # loses all auditable code, or introduces new detected defects.
        if (defects(second) and not defects(first)) or (first['python'] and not second['python']) or (first['equations'] and not second['equations']):
            return draft,{'status':'revision_rejected','category':category,'draft':draft,'draft_audit':first,'review':r,'final_audit':first,'candidate_audit':second,'scope':SCOPE}
        if defects(second):
            final+='\n\n[Review warning: a written arithmetic equality or Python placeholder/syntax issue remains; verify before relying on this answer.]'
        return final,{'status':'reviewed' if r['edits'] else 'draft_retained','category':category,'draft':draft,'draft_audit':first,'review':r,'final_audit':second,'scope':SCOPE}
    except Exception as e:
        warning='\n\n[Review unavailable; written calculation/code checks detected a potential issue.]' if defects(first) else ''
        return draft+warning,{'status':'review_unavailable','category':category,'draft':draft,'draft_audit':first,'error':str(e)[:400],'attempts':getattr(e,'attempts',[]),'scope':SCOPE}
