"""Recompute a completed public trial from the revealed seed and stored decisions."""
import argparse,json
from pathlib import Path
from black_box import world,commitment,law,result,parse,BUDGET

def verify(r):
    if r['stage']!='complete' or not r['result']:raise ValueError('No completed trial to verify')
    seed=int(r['result']['seed']);rule,pool,test=world(seed)
    if commitment(seed)!=r['commitment'] or pool!=r['pool'] or test!=r['test']:raise ValueError('World commitment mismatch')
    observations=r['observations'];fields=tuple('case_'+x for x in test)
    if len(observations)!=BUDGET or len({o['input'] for o in observations})!=BUDGET:raise ValueError('Invalid probe count')
    def committed(key,fields,allowed):
        logs=r['attempts'][key]
        if not 1<=len(logs)<=3 or logs[-1]['error'] or any(not x['error'] for x in logs[:-1]):raise ValueError('Invalid attempt history')
        return parse(logs[-1]['raw'],fields,allowed)
    if set(r['attempts'])!={'baseline','final',*(f'probe_{i+1}' for i in range(BUDGET))}:raise ValueError('Unexpected attempt history')
    for stage in ('baseline','final'):
        if committed(stage,fields,['0','1'])!=r[stage]:raise ValueError('Prediction mismatch')
    remaining=list(pool)
    for i,o in enumerate(observations):
        x=committed(f'probe_{i+1}',('probe',),remaining)['probe'];remaining.remove(x)
        if o!={'input':x,'output':law(rule,x)}:raise ValueError('Observation mismatch')
    expected=result({**r,'rule':rule,'seed':seed})
    if expected!=r['result']:raise ValueError('Score mismatch')
    return expected
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('trial',type=Path);a=p.parse_args();print(json.dumps(verify(json.loads(a.trial.read_text(encoding='utf-8'))),indent=2))
