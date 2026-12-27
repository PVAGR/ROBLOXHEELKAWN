"""Exact narrow affine comparisons; not prose verification."""
import ast,re
from fractions import Fraction

def linear(node,v,source):
    if isinstance(node,ast.Name) and node.id==v:return Fraction(1),Fraction(0)
    if isinstance(node,ast.Constant) and type(node.value) in (int,float):return Fraction(0),Fraction(ast.get_source_segment(source,node))
    if isinstance(node,ast.UnaryOp) and isinstance(node.op,(ast.UAdd,ast.USub)):
        a,b=linear(node.operand,v,source);return (-a,-b) if isinstance(node.op,ast.USub) else (a,b)
    if isinstance(node,ast.BinOp):
        a,b=linear(node.left,v,source);c,d=linear(node.right,v,source)
        if isinstance(node.op,ast.Add):return a+c,b+d
        if isinstance(node.op,ast.Sub):return a-c,b-d
        if isinstance(node.op,ast.Mult) and not(a and c):return a*d+b*c,b*d
        if isinstance(node.op,ast.Div) and not c and d:return a/d,b/d
    raise ValueError('Not affine')

def comparisons(text):
    out=[];seen=set()
    for part in re.split(r'```[\s\S]*?```',text):
        for m in re.finditer(r'\$\$([\s\S]*?)\$\$|(?<!\$)\$([^$\n]+)\$(?!\$)|\\\(([\s\S]*?)\\\)|\\\[([\s\S]*?)\\\]',part):
            s=next((v for v in m.groups() if v),'').strip().replace('\\times','*').replace('\\cdot','*').replace('×','*').replace('−','-')
            s=re.sub(r'(?<=\d),(?=\d{3}(?:\D|$))','',s)
            s=re.sub(r'(?<=\d)\s*(?=[A-Za-z])','*',s)
            if len(s)>160 or s.count('=')!=1 or s in seen or not re.fullmatch(r'[A-Za-z0-9.()+*/=\-\s]+',s):continue
            seen.add(s)
            try:
                sides=[v.strip() for v in s.split('=')];trees=[ast.parse(v,mode='eval') for v in sides];nodes=[n for t in trees for n in ast.walk(t)];names={n.id for n in nodes if isinstance(n,ast.Name)}
                if len(names)!=1 or len(nodes)>80:continue
                var=next(iter(names));(a,b),(c,d)=[linear(t.body,var,side) for t,side in zip(trees,sides)]
                if a==c:continue
                x=(d-b)/(a-c)
                if any(abs(z.numerator).bit_length()>512 or z.denominator.bit_length()>512 for z in (a,b,c,d,x)):continue
                out.append({'equation':s,'variable':var,'equality_at':str(x),'below_threshold_lower':'left' if a>c else 'right','above_threshold_lower':'right' if a>c else 'left','scope':'Exact comparison of written affine expressions; side labels and applicability are not verified.'})
            except (ValueError,SyntaxError,ArithmeticError,OverflowError,RecursionError):continue
            if len(out)>=6:return out
    return out
