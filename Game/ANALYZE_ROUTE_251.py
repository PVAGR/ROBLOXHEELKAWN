"""Read native HK251_ROUTE_SUMMARY output, no model or world writes."""
import json,sys
from pathlib import Path

def rate(n,d): return n/d if isinstance(n,(float,int)) and isinstance(d,(float,int)) and d>0 else None

def parse(path):
    rows=[]
    for line in Path(path).read_text(encoding='utf-8-sig',errors='replace').splitlines():
        if 'HK251_ROUTE_SUMMARY ' in line:
            raw=line.split('HK251_ROUTE_SUMMARY ',1)[1]; x,_=json.JSONDecoder().raw_decode(raw)
            if x.get('schema')=='heelkawn.route.evidence/1': rows.append(x)
    if not rows: raise ValueError('No route evidence summaries found')
    return rows

def summarize(x):
    m=x.get('motion') or {};g=x.get('geometry') or {};s=x.get('stats') or {};a=x.get('admitted');c=x.get('cancelled');u=x.get('consumed');active=x.get('active')
    return {'build':x.get('build'),'seed':x.get('seed'),'tick':x.get('tick'),'enabled':x.get('enabled'),'admitted':a,'cancelled':c,'consumed':u,'active':active,'accounting_balanced':a==c+u+active if all(type(y)==int for y in (a,c,u,active)) else None,'cancellations_per_admission':rate(c,a),'geometry_invalidations_per_admission':rate(s.get('invalidated'),a),'outside_sample_fraction_of_geometry_invalidations':rate(g.get('outsideSample'),s.get('invalidated')),'unknown_geometry_fraction':rate(g.get('unknown'),s.get('invalidated')),'command_samples_without_displacement_fraction':rate(m.get('commandedWithoutSampledDisplacement'),m.get('commanded')),'computation_wait_fraction':rate(m.get('computationWait'),m.get('samples')),'retry_wait_fraction':rate(m.get('retryWait'),m.get('samples')),'construction_phases':x.get('constructionPhases'),'note':'Sampled evidence only; not actual continuous motion, causal proof or permission to reuse routes. Compare matched runs; missing denominators remain null.'}
if __name__=='__main__':
    if len(sys.argv)<2: raise SystemExit('Usage: python ANALYZE_ROUTE_251.py <studio-output.txt> [more files]')
    print(json.dumps([summarize(x) for p in sys.argv[1:] for x in parse(p)],indent=2))
