"""Exact rational arithmetic. Explicit numerical expressions only, no eval or code execution."""
import ast,re
from fractions import Fraction
ALLOWED=re.compile(r'[0-9.eE+*/()\-\s]+')
MAX_BITS=4096

def calculate(expression):
    if not isinstance(expression,str) or not 1<=len(expression)<=256 or not ALLOWED.fullmatch(expression):raise ValueError('Use a numeric expression with +, -, *, /, ** and parentheses (maximum 256 characters).')
    expression=expression.strip()
    try:tree=ast.parse(expression,mode='eval')
    except (SyntaxError,ValueError) as e:raise ValueError('Invalid numerical expression') from e
    if sum(1 for _ in ast.walk(tree))>100:raise ValueError('Expression too complex')
    def bounded(v):
        if max(v.numerator.bit_length(),v.denominator.bit_length())>MAX_BITS:raise ValueError('Exact result too large')
        return v
    def run(n):
        if isinstance(n,ast.Constant) and type(n.value) in (int,float):
            src=ast.get_source_segment(expression,n)
            # Parse source spelling, not floating-point representation.
            if not src or not re.fullmatch(r'(?:\d+(?:\.\d*)?|\.\d+)(?:[eE][+-]?\d+)?',src):raise ValueError('Invalid number')
            exp=re.search(r'[eE]([+-]?\d+)$',src)
            if exp and abs(int(exp[1]))>1000:raise ValueError('Exponent too large')
            return bounded(Fraction(src))
        if isinstance(n,ast.UnaryOp) and type(n.op) in (ast.UAdd,ast.USub):
            x=run(n.operand);return x if isinstance(n.op,ast.UAdd) else -x
        if isinstance(n,ast.BinOp) and type(n.op) in (ast.Add,ast.Sub,ast.Mult,ast.Div,ast.Pow):
            a,b=run(n.left),run(n.right)
            if isinstance(n.op,ast.Pow):
                if b.denominator!=1 or abs(b)>100 or max(a.numerator.bit_length(),a.denominator.bit_length())*abs(b)>MAX_BITS:raise ValueError('Power outside exact calculator bounds')
                v=a**int(b)
            elif isinstance(n.op,ast.Add):v=a+b
            elif isinstance(n.op,ast.Sub):v=a-b
            elif isinstance(n.op,ast.Mult):v=a*b
            else:v=a/b
            return bounded(v)
        raise ValueError('Only basic rational arithmetic is supported')
    try:v=run(tree.body)
    except (ZeroDivisionError,OverflowError) as e:raise ValueError('Undefined or excessively large calculation') from e
    return {'expression':expression,'exact':str(v),'numerator':str(v.numerator),'denominator':str(v.denominator),'scope':'Exact rational calculation of the supplied expression; no verification that a real-world expression was chosen correctly.'}

def explicit(text):
    if text.casefold().startswith('calculate:'):return calculate(text.split(':',1)[1].strip())
