"""Voluntary complementary work agreements derived from committed Commons history.
Skill disclosures are addressed claims, checked against current assessments only.
No payment, ownership transfer, new world rules, or invented contributions.
"""
from functools import lru_cache
from copy import deepcopy

PREFIX='labor/v1 '
METRICS=('collect_water','harvest','water_crop')
SCOPE='Complementary committed work after explicit consent; no payment or causal superiority implied. Skill disclosures are checked against current assessments, not historical credentials.'
DEADLINE=20

def _ref(s):
    return int(s) if s.isascii() and s.isdigit() and 0<len(s)<=15 else None

def derive(history,turn):
    agreements={}; notices={}
    for x in history:
        actor=x['actor'];rid=x['id'];t=x['observation']['turn'];action=x['decision']['action'];public=x['receipt']['public']
        for p in agreements.values():
            if p['status'] in ('offered','active') and t>=p['deadline']:p['status']='expired'
        if action.startswith('say:'):
            peer=action[4:];msg=public.get('message','')
            if not msg.startswith(PREFIX):continue
            cmd=msg[len(PREFIX):].split()
            if len(cmd)==3 and cmd[0]=='offer' and cmd[1] in METRICS and cmd[2] in METRICS and cmd[1]!=cmd[2]:
                if any(p['status'] in ('offered','active') and ({actor,peer}&set(p['roles'])) for p in agreements.values()):continue
                agreements[rid]={'id':rid,'roles':{actor:cmd[1],peer:cmd[2]},'proposer':actor,'recipient':peer,'deadline':t+DEADLINE,'status':'offered','acceptance':None,'contributions':{actor:None,peer:None}}
            elif len(cmd)==2 and cmd[0] in ('accept','decline','leave'):
                p=agreements.get(_ref(cmd[1]))
                if not p or set(p['roles'])!={actor,peer}:continue
                if p['status']=='offered' and actor==p['recipient'] and cmd[0] in ('accept','decline'):
                    p['status']='active' if cmd[0]=='accept' else 'declined';p['acceptance']=rid if cmd[0]=='accept' else None
                elif p['status'] in ('offered','active') and cmd[0]=='leave':p['status']='withdrawn'
            elif len(cmd)==3 and cmd[0]=='skill' and cmd[1] in METRICS and _ref(cmd[2]) is not None:
                notices[actor,peer,cmd[1]]={'id':rid,'actor':actor,'recipient':peer,'metric':cmd[1],'assessment':_ref(cmd[2])}
            elif len(cmd)==2 and cmd[0]=='unshare' and cmd[1] in METRICS:
                notices.pop((actor,peer,cmd[1]),None)
        elif action in METRICS:
            for p in agreements.values():
                if p['status']=='active' and p['roles'].get(actor)==action and p['contributions'][actor] is None:
                    p['contributions'][actor]=rid
                    if all(v is not None for v in p['contributions'].values()):p['status']='completed';p['completion']=rid
    for p in agreements.values():
        if p['status'] in ('offered','active') and turn>=p['deadline']:p['status']='expired'
    return {'agreements':list(agreements.values()),'notices':list(notices.values()),'scope':SCOPE}

def context(history,turn,actor,assessments,model,fp):
    d=derive(history,turn); notices=[]
    for n in d['notices']:
        if n['recipient']!=actor:continue
        verified=bool(fp and any(r.get('id')==n['assessment'] and r.get('actor')==n['actor'] and r.get('metric')==n['metric'] and r.get('chosen') and r.get('status')=='complete' and r.get('result',{}).get('verdict')=='qualified' and r.get('model')==model and r.get('model_fp')==fp for r in assessments))
        notices.append({**n,'currently_verified':verified})
    own=[p for p in d['agreements'] if actor in p['roles']][-8:]
    return {'agreements':own,'received_skill_notices':notices[-8:],'allocation_studies':allocation_studies(own),'scope':SCOPE}


@lru_cache(maxsize=3)
def compare_allocations(condition):
    """Exact reachability for a six-turn horizon, no model calls.
    Compare prescribed role allocations, not learned skill or general superiority.
    Both arms have the same alternating turns, permitted movement/rest and resources.
    Solo arm requires A to do both metrics; B waits. Split assigns B the harvest.
    """
    from civilization import initial,observe,transition
    from truman import dump
    if condition not in ('ready','depleted','dry_well'):raise ValueError('Unknown condition')
    start=initial(['a','b']);start.update(well=1 if condition=='ready' else 0,growth=3 if condition!='depleted' else 0,moisture=2 if condition=='ready' else 0)
    start['people']['a']['place']='well'
    def search(split):
        frontier={(dump(start),0):(start,0,[])}; reached=0; earliest=None
        for step in range(6):
            nxt={}
            for s,mask,trace in frontier.values():
                actor=s['order'][s['turn']%2]
                allowed={'wait','rest','go_well','go_shelter','go_garden','eat','water_crop'}
                if actor=='a':allowed.add('collect_water');allowed.update([] if split else ['harvest'])
                elif split:allowed.add('harvest')
                else:allowed={'wait'}
                for a in observe(s,actor)['available_actions']:
                    if a not in allowed:continue
                    n,_=transition(s,actor,{'action':a,'goal':'Allocation experiment','message':''})
                    hit=mask| (1 if a=='collect_water' else 2 if a=='harvest' else 0)
                    nxt.setdefault((dump(n),hit),(n,hit,trace+[{'actor':actor,'action':a}]))
            frontier=nxt;reached+=len(frontier)
            if earliest is None and any(v[1]==3 for v in frontier.values()):earliest=step+1
        best=max(frontier.values(),key=lambda v:((v[1]&1)+bool(v[1]&2),sum(p['energy'] for p in v[0]['people'].values())))
        return {'tasks_completed':int(bool(best[1]&1))+int(bool(best[1]&2)),'both_possible':best[1]==3,'earliest_both':earliest,'example':best[2],'states_examined':reached}
    return {'condition':condition,'turn_budget':6,'solo':search(False),'split':search(True),'scope':'Exact finite reachability under two prescribed allocations, not a model-performance test; solo peer idles; no social actions or cost of negotiation included; not an assessment of qualifications.'}


def allocation_studies(agreements):
    """Publish the fixed controller study only after a matching lived agreement completes."""
    if not any(p['status']=='completed' and set(p['roles'].values())=={'collect_water','harvest'} for p in agreements):return []
    return [deepcopy(compare_allocations(c)) for c in ('ready','depleted','dry_well')]
