"""Replay-verified observations from the existing Truman garden, not model-supplied data.
The adapter supports versioned garden rules and bounded season replay. No live state writes.
"""
import json
from fractions import Fraction
from truman import Garden, SeasonalGarden, SEASON_VERSION, VERSION, MAX_TURNS, fingerprint

SCOPE = ('Controller replay of recorded fictional garden-v1 actions and observations. '
         'Exact within this simulation only; not physical-world evidence. '
         'The deterministic split is not an independent unseen benchmark.')
SEASON_SCOPE = ('Controller replay of recorded fictional seasonal garden actions and observations. Exact within this simulation only; not physical-world evidence. The deterministic split is not an independent unseen benchmark.')
TARGETS = ('energy', 'carried_water', 'harvested', 'growth', 'moisture')
ACTIONS = ('wait','go_garden','go_well','go_shelter','collect_water','water_crop','harvest','rest')
PLACES = ('garden','well','shelter')


def observed(obs, key):
    return obs['garden'].get(key) if key in ('growth','moisture') and obs['garden'] else obs.get(key)


def replay(m, through, *, minimum=8):
    if type(through) is not int or not minimum <= through < 2**31:
        raise ValueError('Invalid world history endpoint')
    episode=(through-1)//MAX_TURNS;start=episode*MAX_TURNS;count=through-start
    if count<minimum:raise ValueError('Insufficient committed turns per season')
    identity=m.config('identity')
    records=m.rows("SELECT * FROM truman_turns WHERE identity=? AND status='executed' AND turn>=? AND turn<? ORDER BY turn",(identity,start,through))
    if len(records)!=count:raise ValueError('Incomplete or duplicated world history')
    if episode==0:
        env=Garden();state=env.initial()
    else:
        env=SeasonalGarden(episode)
        rows=m.rows('SELECT * FROM truman_seasons WHERE identity=? AND episode=?',(identity,episode))
        if len(rows)!=1:raise ValueError('Missing season continuity record')
        season=rows[0]
        try:
            prev=json.loads(season['previous_state']);state=json.loads(season['initial_state'])
            if prev.get('episode',0)!=episode-1 or state!=env.carry(prev):raise ValueError('Invalid season inheritance')
            prior=m.rows("SELECT id,outcome,version FROM truman_turns WHERE identity=? AND turn=? AND status='executed'",(identity,start-1))
            if len(prior)!=1 or prior[0]['id']!=season['previous_turn_id'] or prior[0]['version']!=(VERSION if episode==1 else SEASON_VERSION) or json.loads(prior[0]['outcome'])['after_sha256']!=fingerprint(prev):raise ValueError('Previous season receipt mismatch')
        except (KeyError,TypeError,AttributeError,ValueError) as exc:raise ValueError('Invalid season continuity: '+str(exc)) from exc
    evidence=[]
    for i, row in enumerate(records):
        try:
            obs = json.loads(row['observation']); decision = json.loads(row['decision']); outcome = json.loads(row['outcome'])
            if row['turn'] != start+i or row['version'] != env.version or obs != env.observe(state):
                raise ValueError('Observation mismatch')
            result = env.transition(state, decision['action']); nxt = result['state']
            expected = {'effects':result['effects'],'next_observation':env.observe(nxt),'before_sha256':fingerprint(state),'after_sha256':fingerprint(nxt)}
            if outcome != expected: raise ValueError('Outcome mismatch')
            evidence.append({'ref':'truman:'+str(row['id']),'turn':i,'before':obs,'action':decision['action'],'after':outcome['next_observation'],'outcome':outcome})
            state = nxt
        except (KeyError,TypeError,ValueError) as exc:
            raise ValueError('World replay failed at turn '+str(i)+': '+str(exc)) from exc
    return evidence


def dataset(records,target):
    if target not in TARGETS: raise ValueError('Unknown observed world target')
    rows=[]
    for r in records:
        before,after=r['before'],r['after']; prior=observed(before,target); actual=observed(after,target)
        # No hidden crop state when away from the garden.
        if type(prior) is not int or type(actual) is not int:continue
        rows.append({'inputs':{'before':prior,'turn':r['turn'],'rain':int(before['weather']=='rain'),'action':ACTIONS.index(r['action']),'place':PLACES.index(before['place'])},'observed':actual,'ref':r['ref']})
    return rows


def source_digest(m,records):
    return fingerprint({'identity':m.config('identity'),'version':SEASON_VERSION if records and 'episode' in records[0]['before'] else VERSION,'records':records})


def catalog(m):
    w=m.truman._world()
    if not w or w['version'] not in (VERSION,SEASON_VERSION):return None
    try:
        state=json.loads(w['state']);start=state.get('episode',0)*MAX_TURNS;through=start+state['turn']
        if state['turn']<8 and start:through=start
        records=replay(m,through)
        if through==start+state['turn'] and state['turn'] and fingerprint(state)!=records[-1]['outcome']['after_sha256']:return None
    except (ValueError,TypeError,KeyError):return None
    targets={}
    for target in TARGETS:
        rows=dataset(records,target)
        if len(rows)>=8 and len({r['observed'] for r in rows})>=2:targets[target]=len(rows)
    if not targets:return None
    return {**({'episode':(through-1)//MAX_TURNS,'season':records[0]['before']['season'],'season_observations':len(records)} if through>MAX_TURNS else {}),'ref':'world_history:'+str(through),'through':through,'source_sha256':source_digest(m,records),'targets':targets,'inputs':['before','turn','rain','action','place'],'action_codes':dict(zip(ACTIONS,range(len(ACTIONS)))),'place_codes':dict(zip(PLACES,range(len(PLACES)))),'scope':SEASON_SCOPE if through>MAX_TURNS else SCOPE}


def prepare(m,plan):
    """Bind only a controller-selected prefix and its digest; never trust supplied rows."""
    spec=json.loads(plan['variables'])
    if not isinstance(spec,dict) or spec.get('kind')!='world_history':return plan
    if 'source_sha256' in spec:raise ValueError('Model may not supply a world history digest')
    info=catalog(m)
    if not info or spec.get('through')!=info['through'] or spec.get('target') not in info['targets'] or info['ref'] not in plan['source_refs']:
        raise ValueError('Cite the offered verified world history and an available target')
    spec['source_sha256']=info['source_sha256']
    return {**plan,'variables':json.dumps(spec,sort_keys=True)}


def evaluate(m,plan,spec,pursuit):
    from autonomous_lab import expression
    from laboratory_capabilities import split
    if m is None:raise ValueError('World history requires the originating local mind')
    records=replay(m,spec['through'])
    if source_digest(m,records)!=spec['source_sha256']:raise ValueError('World history changed after planning')
    target=spec['target']
    if plan['environment']!=target:raise ValueError('Environment must name the observed target')
    rows=dataset(records,target)
    if len(rows)<8:raise ValueError('Insufficient visible observations')
    pred=expression(plan['prediction'],{'before','turn','rain','action','place'})
    for r in rows:
        v=pred(r['inputs'])
        if type(v) is not int:raise ValueError('Integer world prediction required')
        r.update(predicted=v,match=v==r['observed'])
    result=split(rows,'world_history',pursuit)
    if spec['through']>MAX_TURNS:result['scope']=SEASON_SCOPE
    result.update(source_sha256=spec['source_sha256'],through=spec['through'],target=target,source_refs=[r['ref'] for r in rows],mean_absolute_error_exact=str(Fraction(sum(abs(r['predicted']-r['observed']) for r in rows),len(rows))))
    return result


def valid_record(m,record):
    """Other lab types keep legacy behavior; replay-backed results must still match source."""
    try:
        spec=json.loads(record['plan']['variables'])
        if not isinstance(spec,dict) or spec.get('kind')!='world_history':return True
        result=evaluate(m,record['plan'],spec,spec.get('pursuit'))
        return record.get('result') is None or result==record['result']
    except (ValueError,TypeError,KeyError,ArithmeticError,SyntaxError):return False
