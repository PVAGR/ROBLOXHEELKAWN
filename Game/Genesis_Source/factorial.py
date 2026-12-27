"""Bounded 2x2 survival analysis of supplied observations; no causal proof."""
from fractions import Fraction
import re

def compute(rows,n):
    if type(n) is not int or not 1<=n<=100000:raise ValueError('Invalid group size')
    if len(rows)!=4 or any(len(r)!=3 or any(type(v) is not int for v in r) or not 0<=r[2]<=n for r in rows):raise ValueError('Four valid groups required')
    w=sorted({r[0] for r in rows});s=sorted({r[1] for r in rows})
    if len(w)!=2 or len(s)!=2 or len({(a,b) for a,b,c in rows})!=4:raise ValueError('Complete 2x2 design required')
    counts={(a,b):c for a,b,c in rows}
    pp=lambda f: str(f.numerator) if f.denominator==1 else f'{float(f):.4f}'.rstrip('0').rstrip('.')
    values=[{'water':a,'sun':b,'survived':counts[a,b],'total':n,'percent':pp(Fraction(100*counts[a,b],n))} for b in reversed(s) for a in w]
    effects=[{'sun':b,'percentage_points':pp(Fraction(100*(counts[w[1],b]-counts[w[0],b]),n))} for b in reversed(s)]
    interaction=Fraction(100*(counts[w[1],s[0]]-counts[w[0],s[0]]-counts[w[1],s[1]]+counts[w[0],s[1]]),n)
    return {'groups':values,'extra_water_effects':effects,'interaction_low_minus_high_pp':pp(interaction),'scope':'Descriptive differences on the additive survival scale. Sample variability applies to all groups; no population significance or physiological mechanism established.'}

def natural(text):
    # A deliberately narrow adapter for a complete explicit 2x2 survival dataset.
    # Never reuses counts from earlier assistant replies or guesses absent rows.
    if not re.search(r'\b(?:survival percentage|percentage points)\b',text,re.I):return None
    n=re.search(r'four (?:randomly assigned )?groups of (\d+) seedlings',text,re.I)
    if not n:return None
    pattern=r'\b(one|two|\d+) cups? and (\d+|two|six) hours(?: of sun(?:light)?)?,\s*(\d+) survived\b'
    words={'one':1,'two':2,'six':6};number=lambda x:words[x.lower()] if x.lower() in words else int(x)
    found=list(re.finditer(pattern,text,re.I))
    if len(found)!=4:return None
    return compute([(number(m[1]),number(m[2]),int(m[3])) for m in found],int(n[1])),[m.group(0) for m in found]

def render(result):
    lines=['[Controller descriptive calculation from the supplied counts; no model inference.]','| Water (cups) | Sun (hours) | Survived | Survival |','|---|---|---|---|']
    lines += [f"| {r['water']} | {r['sun']} | {r['survived']}/{r['total']} | {r['percent']}% |" for r in result['groups']]
    for r in result['extra_water_effects']:lines.append(f"Extra water at {r['sun']} hours: {r['percentage_points']} percentage points.")
    lines.append('Difference in water effects (low minus high sunlight): '+result['interaction_low_minus_high_pp']+' percentage points.')
    lines.append('Unequal observed contrasts support an interaction on the additive scale; the observed difference alone does not establish a population interaction. '+result['scope'] if result['interaction_low_minus_high_pp']!='0' else 'No additive interaction is observed in these sample proportions. '+result['scope'])
    return '\n'.join(lines)
