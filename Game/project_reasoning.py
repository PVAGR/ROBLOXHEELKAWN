"""HK253-F intelligence projections. No authority over tasks, inventory or physics.
Legacy recipes are nominal alternatives, not remaining project costs. Optional typed
host snapshots are observations, never authorization. All arithmetic is integer units.
"""
import json
import sqlite3
from pathlib import Path

MAX=24_000_000

def quantity(n):
    return type(n) is int and 0<=n<=MAX

def name(s):
    return isinstance(s,str) and 0<len(s)<=160 and bool(s.strip())

def qmap(x,limit=48):
    if x==[]: x={}
    if not isinstance(x,dict) or len(x)>limit or any(not name(k) or not quantity(v) for k,v in x.items()):
        raise ValueError('quantity map')
    return dict(x)

def known(x,k):
    v=x.get(k) if isinstance(x,dict) else None
    return v if quantity(v) else None

def deficit(have,required):
    return None if have is None else max(0,required-have)

def budget(cost,carried,reserved_other=None,remembered=None,capacity=None):
    """Only explicitly observed counts are known; reserves are from carried stock.
    Capacity is free units per item, not a simultaneous joint-slot guarantee.
    Missing reservation data is unknown, not zero. Memory never authorizes debit.
    """
    cost=qmap(cost); rows={}
    for k,need in sorted(cost.items()):
        if not need: continue
        have=known(carried,k); held=known(reserved_other,k)
        available=None if have is None or held is None else max(0,have-held)
        missing=deficit(have,need); uncommitted=deficit(available,need)
        mem=known(remembered,k); free=known(capacity,k)
        rows[k]={'required':need,'carried':have,'reservedOther':held,'uncommittedCarried':available,
                 'shortCarried':missing,'shortUncommitted':uncommitted,'remembered':mem,'overcommitted':None if held is None or have is None else held>have,
                 'shortAfterRemembered':None if missing is None or mem is None else max(0,missing-mem),
                 'shortUncommittedAfterRemembered':None if uncommitted is None or mem is None else max(0,uncommitted-mem),'freeUnits':free,'singleTripCapacityShort':None if uncommitted is None or free is None else max(0,uncommitted-free)}
    return rows

def sequential(costs,carried,order,reserved_other=None):
    """Counterfactual ordered expenditure, no mutation. Stops at first unfunded/unknown step."""
    if len(order)>24 or len(set(order))!=len(order): raise ValueError('sequence')
    left={k:known(carried,k) for k in set().union(*(set(qmap(costs[n])) for n in order))}
    if reserved_other is not None:
        for k in left:
            r=known(reserved_other,k)
            left[k]=None if left[k] is None or r is None else max(0,left[k]-r)
    out=[]
    for n in order:
        cost=qmap(costs[n]);missing={k:deficit(left.get(k),v) for k,v in cost.items() if v}
        status='short' if any(v is not None and v>0 for v in missing.values()) else 'unknown' if any(v is None for v in missing.values()) else 'conditionally_funded'
        out.append({'project':n,'status':status,'short':missing})
        if status!='conditionally_funded':break
        for k,v in cost.items():
            if v:left[k]-=v
    return {'steps':out,'remaining':left,'hypothetical':True}

def legacy_projection(p):
    """Compact competing nominal recipe pressure, always active with HK253 packets."""
    recipes=p.get('materialCosts'); inv=p.get('ownInventory')
    if not isinstance(recipes,dict):return {'status':'unknown'}
    valid={}
    for k,v in sorted(recipes.items(),key=lambda x:str(x[0])):
        if not name(k):continue
        try:
            cost=qmap(v)
            if any(cost.values()):valid[k]=cost
        except ValueError:continue
    # Prioritize actual contested resources, capped per prompt. Never sum private memory as carried.
    shared={}
    for k,cost in valid.items():
        for item,n in cost.items():
            if n:shared.setdefault(item,[]).append((k,n))
    rows=[]
    for item,options in sorted(shared.items(),key=lambda x:(-len(x[1]),x[0])):
        if len(options)<2:continue
        have=known(inv,item); total=sum(n for _,n in options)
        rows.append({'item':item,'carried':have,'allNominalCost':total,'shortIfAll':deficit(have,total),'alternatives':dict(options[:4]),'omittedAlternatives':max(0,len(options)-4)})
    return {'basis':'Nominal alternatives; not active reservations or remaining costs. Spending once reduces later stock. Missing counts unknown.','competition':rows[:3],'omittedResources':max(0,len(rows)-3),'reservationStatus':'unknown'}

# Host contract v1: one voluntary commitment, stable project and scope, exact remaining cost.
# Full maps must include explicit zero for each cost resource to assert known quantities.
FIELDS={'version','project','scope','tick','status','remainingCost','reservedOther','freeUnits','storage','blocker'}
SCOPE={'world','run','actor','body','control'}
STOCK={'target','incarnation','revision','observedTick','permission','amounts'}
BLOCK={'operation','target','incarnation','revision','approach','reason','attempts'}
OPERATIONS={'harvest','plant','survey_planting','clear_site','retrieve','place','use','travel','trade','gather'}

def validate_project(p,x):
    if not isinstance(x,dict) or not (FIELDS-{'blocker'}<=set(x)<=FIELDS) or type(x['version']) is not int or x['version']!=1 or not name(x['project']):raise ValueError('project envelope')
    s=x['scope'];t=x['tick']
    if not isinstance(s,dict) or set(s)!=SCOPE or s['world']!=p['worldSession'] or s['run']!=p['worldSession'] or s['actor']!=p['identity'] or any(type(s[k]) is not int or not 0<=s[k]<10**12 for k in ('body','control')):raise ValueError('project scope')
    if 'exactScope' in p and s!=p['exactScope']:raise ValueError('project exact scope')
    if type(t) is not int or t!=p['tick'] or x['status'] not in ('active','paused','released','completed'):raise ValueError('project time/status')
    for key in ('remainingCost','reservedOther','freeUnits'):qmap(x[key],12)
    rows=x['storage']
    if rows=={}:rows=[];x['storage']=rows
    if not isinstance(rows,list) or len(rows)>8:raise ValueError('storage rows')
    seen=set()
    for r in rows:
        if not isinstance(r,dict) or set(r)!=STOCK or not all(name(r[k]) for k in ('target','incarnation')) or type(r['revision']) is not int or not 0<=r['revision']<10**12 or type(r['observedTick']) is not int or not 0<=r['observedTick']<=t or r['permission'] not in ('owned','authorized','contested','unknown','denied'):raise ValueError('storage observation')
        if r['target'] in seen:raise ValueError('duplicate storage target')
        seen.add(r['target']);qmap(r['amounts'],12)
    b=x.get('blocker')
    if b is not None:
        if not isinstance(b,dict) or set(b)!=BLOCK or not isinstance(b['operation'],str) or b['operation'] not in OPERATIONS or not all(name(b[k]) for k in ('target','incarnation','approach','reason')) or type(b['revision']) is not int or not 0<=b['revision']<10**12 or not quantity(b['attempts']):raise ValueError('blocker')
    return x

def typed_projection(p,x):
    validate_project(p,x)
    if x['status']!='active':return {'project':x['project'],'status':x['status'],'noActiveBudgetProjection':True}
    # Even same-tick stock is observation, not a successful transfer; old snapshots are never fresh.
    stock={k:0 for k in qmap(x['remainingCost'])};excluded=0;included=0
    for r in x['storage']:
        if r['permission'] not in ('owned','authorized') or r['observedTick']!=p['tick']:excluded+=1;continue
        included+=1
        for k in stock:
            n=known(r['amounts'],k)
            stock[k]=None if stock[k] is None or n is None else stock[k]+n
    if included==0:stock={}
    return {'project':x['project'],'status':'active','budget':budget(x['remainingCost'],p.get('ownInventory'),x['reservedOther'],stock,x['freeUnits']), 'eligibleSameTickStorageObservations':included,'excludedStorageObservations':excluded,'blocker':x.get('blocker'),'claimBoundary':'Budget is not access, transfer, placement, use or completion.'}

def retry_justified(previous,current):
    """A changed relevant revision/approach allows reconsideration, not automatic retry."""
    keys=('operation','target','incarnation','revision','approach')
    if not all(k in previous and k in current for k in keys):return False
    return all(previous[k]==current[k] for k in keys[:3]) and any(previous[k]!=current[k] for k in keys[3:])

def transfer_evidence(before,after,requested,free):
    """Controller measurement check for one resource and one physical transfer.
    The host must bind both samples to the same authorized chest and exact task.
    No writes; not proof of physical access by itself.
    """
    if not all(isinstance(v,dict) and set(v)=={'carried','stored'} and all(quantity(n) for n in v.values()) for v in (before,after)) or not quantity(requested) or not quantity(free):raise ValueError('transfer sample')
    gain=after['carried']-before['carried'];loss=before['stored']-after['stored']
    if gain!=loss or not 0<=gain<=min(requested,free,before['stored']):return {'status':'contradiction','units':None}
    return {'status':'no_transfer' if gain==0 else 'exact_transfer' if gain==requested else 'partial_transfer','units':gain}

def recent_exact(path, traces, p,limit=2):
    """Read existing committed ledger only by this resident's trace IDs; not global memory.
    Terminal unknown never becomes success. Same world/run/actor, and when supplied same body/control.
    """
    path=Path(path)
    if not path.is_file():return []
    result=[]; seen=set()
    from contextlib import closing
    with closing(sqlite3.connect(path.resolve().as_uri()+'?mode=ro',uri=True,timeout=2)) as c:
        for tr in traces:
            pid=tr['id']
            if pid in seen:continue
            seen.add(pid)
            r=c.execute('SELECT packet,state,last_tick,grade FROM proposals WHERE id=?',(pid,)).fetchone()
            if not r:continue
            packet=json.loads(r[0]);s=packet['scope'];state=r[1];tick=r[2]
            if s['world']!=p['worldSession'] or s['run']!=p['worldSession'] or s['actor']!=p['identity'] or tick>p['tick'] or ('exactScope' in p and s!=p['exactScope']):continue
            obs=json.loads(tr['packet'])['observation'];opt=next((o for o in obs.get('exactOptions',[]) if o['token']==packet['chosen']),None)
            if not opt:continue
            raw=json.loads(tr['raw']);event=c.execute('SELECT packet FROM events WHERE proposal=? ORDER BY seq DESC LIMIT 1',(pid,)).fetchone()
            reason=json.loads(event[0])['reason'][:100] if event else None
            result.append({'ref':pid,'action':opt['action'],'target':opt['target'][:80],'incarnation':opt['incarnation'][:80],'goal':raw.get('goal','')[:120],'state':state,'tick':tick,'grade':r[3],'reason':reason})
            if len(result)>=limit:break
    return result

def measured_project_transfers(path,traces,p):
    """Cross-check observed chest delta against committed same-resident exact entry.
    Host events are bounded observations, not an atomic/durable receipt queue.
    """
    path=Path(path)
    if not path.is_file():return []
    from contextlib import closing
    trace_ids={tr['id'] for tr in traces};out=[];seen=set()
    required={'projectId','proposal','chest','incarnation','item','beforeCarried','afterCarried','beforeStored','afterStored','requested','revisionBefore','revisionAfter'}
    with closing(sqlite3.connect(path.resolve().as_uri()+'?mode=ro',uri=True,timeout=2)) as c:
        for ev in reversed(p.get('personalEvents') or []):
            if not isinstance(ev,dict) or ev.get('kind')!='projectMaterialReceipt':continue
            if 'hostContext' in p:
                provenance=observation_scope(p,ev)
                if provenance is None or provenance[2]!='current_run':continue
            d=ev.get('data');at=ev.get('tick')
            if not isinstance(d,dict) or set(d)!=required or not name(d['proposal']) or d['proposal'] not in trace_ids or not quantity(d['projectId']) or not quantity(d['chest']) or not name(d['incarnation']) or not name(d['item']) or type(at) is not int or not 0<=at<=p['tick']:continue
            if not all(quantity(d[k]) for k in ('beforeCarried','afterCarried','beforeStored','afterStored','requested','revisionBefore','revisionAfter')) or d['revisionAfter']!=d['revisionBefore']+1:continue
            key=(d['proposal'],d['chest'],d['incarnation'],d['revisionAfter'])
            if key in seen:continue
            seen.add(key)
            r=c.execute('SELECT packet,state,entered,last_tick FROM proposals WHERE id=?',(d['proposal'],)).fetchone()
            if not r:continue
            scope=json.loads(r[0])['scope'];state,entered,last=r[1:]
            if scope['world']!=p['worldSession'] or scope['run']!=p['worldSession'] or scope['actor']!=p['identity'] or ('exactScope' in p and scope!=p['exactScope']) or entered is None or at<entered or (state in ('completed','failed','interrupted','unknown','rejected') and at>last):continue
            result=transfer_evidence({'carried':d['beforeCarried'],'stored':d['beforeStored']},{'carried':d['afterCarried'],'stored':d['afterStored']},d['requested'],d['requested'])
            out.append({'ref':d['proposal'],'project':str(d['projectId']),'chest':d['chest'],'incarnation':d['incarnation'],'item':d['item'],'tick':at,'revision':d['revisionAfter'],**result,'scope':'Host-reported transfer arithmetic only; exact project/target binding and physical access not established', 'projectBinding':'unverified', 'predictionGrade':'indeterminate'})
            if len(out)>=2:break
    return out


def project_tradeoffs(p, x):
    """Compare actual remaining selected cost against up to three nominal competitors.
    No reservation or chest stock is assumed available; this is a carried-only what-if.
    """
    if x.get('status')!='active':return None
    cost=qmap(x['remainingCost']); inv=p.get('ownInventory')
    if not any(cost.values()) or not isinstance(inv,dict):return None
    candidates=[]
    recipes=p.get('materialCosts')
    if not isinstance(recipes,dict):return None
    for label,raw in sorted(recipes.items(),key=lambda r:str(r[0])):
        if not name(label):continue
        try:c=qmap(raw)
        except ValueError:continue
        contested=sorted(k for k,n in c.items() if n and cost.get(k,0))
        if not contested:continue
        # Recipe names are not project IDs: may include the selected recipe itself.
        after={k:(None if known(inv,k) is None else max(0,known(inv,k)-cost[k])) for k in contested}
        short={k:deficit(after[k],c[k]) for k in contested}
        candidates.append({'nominalRecipe':label,'sharedShortIfSelectedPaid':short})
    if not candidates:return None
    return {'basis':'Hypothetical depletion of shared carried stock; if selected is short/unknown this is not an executable sequence. Nominal alternatives may include the selected recipe; no reserves or chest access inferred.','selectedCarriedSufficiency':('short' if any(known(inv,k) is not None and known(inv,k)<n for k,n in cost.items() if n) else 'unknown' if any(known(inv,k) is None for k,n in cost.items() if n) else 'sufficient_carried_only'),'alternatives':candidates[:3]}


def observation_scope(p,ev):
    """Reported run/branch, never a durable identity or proof of ancestry."""
    from host_provenance import guid
    run,branch=ev.get('hostRun'),ev.get('hostBranch')
    context=p.get('hostContext')
    if run is None and branch is None:return ('','','unknown_legacy')
    if not guid(run) or not guid(branch) or run==branch:return None
    if not context:return (run,branch,'unverified_context')
    if run==context['run']:
        return (run,branch,'current_run') if branch==context['branch'] else None
    if branch==context['branch']:return None
    return (run,branch,'other_run_historical')


def physical_observations(p, limit=4):
    """Bounded host-reported physical facts, not exact ledger terminal states.

    Check arithmetic again, keep stages distinct and never promote them to
    project completion, present access, prediction success or learned policy.
    """
    out=[];seen=set()
    events=p.get('personalEvents') or []
    if not isinstance(events,list):return out
    stages={'physicalPaymentObserved':'placement_payment','physicalGeometryObserved':'geometry_completed',
            'physicalAccessObserved':'access_at_observation','physicalBenchOutputObserved':'paid_tool_output'}
    for ev in reversed(events):
        if not isinstance(ev,dict) or not isinstance(ev.get('kind'),str) or ev.get('kind') not in stages:continue
        d=ev.get('data');at=ev.get('tick');stage=stages[ev['kind']]
        if not isinstance(d,dict) or type(at) is not int or not 0<=at<=p['tick']:continue
        provenance=observation_scope(p,ev)
        if provenance is None:continue
        cid,inc,kind=d.get('component'),d.get('incarnation'),d.get('kind')
        if not quantity(cid) or cid<1 or not name(inc) or not name(kind):continue
        row={'stage':stage,'component':cid,'incarnation':inc,'kind':kind,'tick':at,'basis':'host observation; not exact terminal or verified prediction'}
        if 'hostContext' in p or provenance[0]:row.update(hostRun=provenance[0] or None,hostBranch=provenance[1] or None,scopeStatus=provenance[2])
        if stage in ('placement_payment','paid_tool_output'):
            try:paid,old,new=(qmap(d.get(k),12) for k in ('paid','before','after'))
            except ValueError:continue
            if not paid or set(paid)!=set(old) or set(paid)!=set(new) or any(n<=0 or old[k]-new[k]!=n for k,n in paid.items()):continue
            row['paid']=paid;row['before']=old;row['after']=new
            if stage=='paid_tool_output':
                if kind!='workbench' or not name(d.get('artifact')) or not name(d.get('toolType')):continue
                row['artifact']=d['artifact'];row['toolType']=d['toolType']
                row['artifactMembership']='unknown_legacy'
                if 'artifactsBefore' in d or 'artifactsAfter' in d:
                    a,b=d.get('artifactsBefore'),d.get('artifactsAfter')
                    # Roblox encodes an empty table as {} in some contexts.
                    if a=={}:a=[]
                    if not isinstance(a,list) or not isinstance(b,list) or len(a)>=32 or len(b)>32:continue
                    if not all(name(v) for v in a+b) or len(set(a))!=len(a) or len(set(b))!=len(b):continue
                    if d['artifact'] in a or set(b)!=set(a)|{d['artifact']}:continue
                    row['artifactMembership']='new_member_arithmetic_checked'
                if any(k in d for k in ('bodyEpoch','controlEpoch','artifactCreator','artifactCreated')):
                    if not all(quantity(d.get(k)) for k in ('bodyEpoch','controlEpoch','artifactCreated')) or d['artifactCreated']!=at or not name(d.get('artifactCreator')) or d['artifactCreator']!=p.get('identity'):continue
                    if row['artifactMembership']!='new_member_arithmetic_checked':continue
                    row.update(bodyEpoch=d['bodyEpoch'],controlEpoch=d['controlEpoch'],artifactCreator=d['artifactCreator'],artifactCreated=d['artifactCreated'],custodyContinuity='unknown')
            elif type(d.get('prepared')) is bool:row['prepared']=d['prepared']
        else:
            rev=d.get('geometryRevision')
            if type(rev) is not int or not 0<=rev<10**12:continue
            row['geometryRevision']=rev
            if stage=='geometry_completed':
                old,new=d.get('beforeProgress'),d.get('afterProgress')
                if type(old) not in (float,int) or type(new) not in (float,int) or not 0<=old<1 or new!=1:continue
            elif name(d.get('activity')):row['activity']=d['activity']
        key=(stage,cid,inc,at,row.get('artifact'),provenance)
        if key in seen:continue
        seen.add(key);out.append(row)
        if len(out)>=limit:break
    return out


def physical_stage_comparison(p, limit=3):
    """Compare bounded current-packet observations without claiming exact binding.

    Host spark events lack durable IDs and body/control epochs. Group by component incarnation and reported run/branch; unstamped legacy rows
    remain separate. Never infer project success or ancestry.
    Contradictory accepted measurements for the same one-time stage or artifact
    are withheld, not resolved by arrival order. Access is historical only.
    """
    events=p.get('personalEvents') or []
    if not isinstance(events,list):return []
    rows=[]
    # Validate each event separately so old deduplication cannot hide conflicts.
    for ev in events[:64]:
        valid=physical_observations({**p,'personalEvents':[ev]},limit=1)
        if not valid:continue
        row=valid[0];d=ev['data']
        if quantity(d.get('projectId')) and d['projectId']>0:row['reportedProject']=str(d['projectId'])
        if name(d.get('proposal')):row['reportedProposal']=d['proposal']
        rows.append(row)
    groups={}
    for row in rows:
        groups.setdefault((row['component'],row['incarnation'],row.get('hostRun') or '',row.get('hostBranch') or ''),[]).append(row)
    out=[]
    for (component,inc,run,branch),group in sorted(groups.items(),key=lambda pair:(-max(r['tick'] for r in pair[1]),pair[0]))[:limit]:
        kinds={r['kind'] for r in group}; result={'component':component,'incarnation':inc,'latestObservationTick':max(r['tick'] for r in group),'currentAccess':'unknown','habitation':'unknown','laterProductivity':'unknown','predictionGrade':'indeterminate','projectBinding':'unverified','bodyControlBinding':'unverified','stageEvidence':{}}
        if 'hostContext' in p or run:result.update(hostRun=run or None,hostBranch=branch or None,scopeStatus=group[0]['scopeStatus'])
        if len(kinds)!=1:
            result['conflict']='component kind disagreement';out.append(result);continue
        result['kind']=next(iter(kinds))
        result['reportedProjectHints']=sorted({r['reportedProject'] for r in group if 'reportedProject' in r})
        for stage in ('placement_payment','geometry_completed','access_at_observation','paid_tool_output'):
            matching=[r for r in group if r['stage']==stage]
            # Identical copies count once. For access, repeated approaches are allowed;
            # for output, one artifact should not have divergent production records.
            unique={json.dumps(r,sort_keys=True,separators=(',',':')):r for r in matching}
            matching=list(unique.values());conflict=False
            if stage in ('placement_payment','geometry_completed'):conflict=len(matching)>1
            elif stage=='paid_tool_output':conflict=len({r['artifact'] for r in matching})!=len(matching)
            if conflict:result['stageEvidence'][stage]={'status':'conflicting_observations'}
            elif not matching:result['stageEvidence'][stage]={'status':'unknown'}
            else:
                last=max(matching,key=lambda r:r['tick']); evidence={'status':'host_reported','tick':last['tick'],'ageTicks':p['tick']-last['tick']}
                if 'paid' in last:evidence['arithmeticCheckedDebit']=last['paid']
                if 'artifact' in last:evidence['artifact']=last['artifact'];evidence['artifactMembership']=last['artifactMembership']
                if 'bodyEpoch' in last:evidence.update(bodyEpoch=last['bodyEpoch'],controlEpoch=last['controlEpoch'],artifactCreated=last['artifactCreated'],artifactCreator=last['artifactCreator'],custodyContinuity='unknown')
                if 'geometryRevision' in last:evidence['geometryRevision']=last['geometryRevision']
                result['stageEvidence'][stage]=evidence
        result['scopeNote']='Historical component evidence only; no exact stage/receipt binding or proof of present condition.'
        out.append(result)
    return out


def measured_use(p, limit=3):
    """Run-scoped firsthand use measurements; no inference of bench linkage or causation."""
    import math
    def fraction(x):return type(x) in (int,float) and 0<=x<=1 and math.isfinite(x)
    def positive(x):return quantity(x) and x>0
    def finite_nonnegative(x):return type(x) in (int,float) and 0<=x<=24_000_000 and math.isfinite(x)
    events=p.get('personalEvents') or []
    if not isinstance(events,list):return []
    out=[];seen=set()
    for ev in reversed(events):
        if not isinstance(ev,dict) or ev.get('kind') not in ('physicalBedRestObserved','physicalMiningObserved','physicalCookingObserved'):continue
        d=ev.get('data');at=ev.get('tick')
        if not isinstance(d,dict) or type(at) is not int or not 0<=at<=p['tick']:continue
        scope=observation_scope(p,ev)
        if scope is None or scope[2] not in ('current_run','other_run_historical'):continue
        if not all(quantity(d.get(k)) for k in ('bodyEpoch','controlEpoch')):continue
        if not all(fraction(d.get(k)) for k in ('energyBefore','energyAfter')):continue
        row={'tick':at,'hostRun':scope[0],'hostBranch':scope[1],'scopeStatus':scope[2], 'bodyEpoch':d['bodyEpoch'],'controlEpoch':d['controlEpoch'],'energyBefore':d['energyBefore'],'energyAfter':d['energyAfter'],'basis':'host-reported measured use, not durable or exact prediction proof'}
        current=p.get('exactScope') or {}
        row['epochRelation']='matching_current' if scope[2]=='current_run' and current.get('body')==d['bodyEpoch'] and current.get('control')==d['controlEpoch'] else 'historical_or_unknown'
        if ev['kind']=='physicalBedRestObserved':
            if not positive(d.get('component')) or not name(d.get('incarnation')) or not quantity(d.get('began')) or not d['began']<=at or not quantity(d.get('steps')) or d['steps']>at-d['began']+1:continue
            if not finite_nonnegative(d.get('recovered')) or d['recovered']>d['steps']*.125+1e-8 or type(d.get('completed')) is not bool:continue
            if d['completed'] and (d['steps']<1 or d['energyAfter']<.99):continue
            row.update(stage='bed_rest',component=d['component'],incarnation=d['incarnation'],began=d['began'],steps=d['steps'],recovered=d['recovered'],status='completed' if d['completed'] else 'interrupted',netEnergyChange=d['energyAfter']-d['energyBefore'])
            if positive(d.get('projectId')):row['reportedProject']=d['projectId']
            if name(d.get('reason')):row['reason']=d['reason']
        elif ev['kind']=='physicalCookingObserved':
            if not positive(d.get('component')) or not name(d.get('incarnation')) or type(d.get('kitchen')) is not bool:continue
            try:old,new=(qmap(d.get(k),3) for k in ('before','after'))
            except ValueError:continue
            if set(old)!=set(new) or set(old)!={'wood','berries','food'}:continue
            if old['wood']-new['wood']!=1 or old['berries']-new['berries']!=1 or new['food']-old['food']!=1:continue
            spent=d['energyBefore']-d['energyAfter']
            if abs(spent-(.015 if d['kitchen'] else .025))>1e-8:continue
            row.update(stage='meal_preparation',component=d['component'],incarnation=d['incarnation'],coveredKitchen=d['kitchen'],consumed={'wood':1,'berries':1},produced={'food':1},energySpent=spent,nutritionEffect='unknown_not_consumed')
        else:
            if not name(d.get('source')) or not positive(d.get('amount')):continue
            if not all(quantity(d.get(k)) for k in ('carriedBefore','carriedAfter','stockBefore','stockAfter')):continue
            if d['carriedAfter']-d['carriedBefore']!=d['amount'] or d['stockBefore']-d['stockAfter']!=d['amount'] or d['energyAfter']>d['energyBefore']:continue
            mode=d.get('mode','tool')
            if mode=='tool':
                if not all(name(d.get(k)) for k in ('artifact','toolType')) or not all(finite_nonnegative(d.get(k)) for k in ('durabilityBefore','durabilityAfter')) or d['durabilityBefore']-d['durabilityAfter']!=1:continue
                row.update(artifact=d['artifact'],toolType=d['toolType'],durabilitySpent=1,workbenchLink='unverified')
            elif mode=='hand':
                if 'mode' not in d or any(k in d for k in ('artifact','toolType','durabilityBefore','durabilityAfter')) or d['energyBefore']!=d['energyAfter']:continue
                row.update(durabilitySpent=0)
            else:continue
            row.update(stage='mining_use',source=d['source'],amount=d['amount'],energySpent=d['energyBefore']-d['energyAfter'],relativeProductivity='unknown')
            if 'mode' in d or any(k in d for k in ('nodeIncarnation','pack','multiplier','capacityBefore')):
                mult=d.get('multiplier');cap=d.get('capacityBefore')
                if 'mode' not in d or not name(d.get('nodeIncarnation')) or not name(d.get('pack')) or not finite_nonnegative(mult) or not 0<mult<=1000 or not positive(cap):continue
                bonus=1 if mode=='hand' else (2 if d['toolType']=='woodPickaxe' else 3)
                if d['amount']!=min(d['stockBefore'],max(1,math.floor(bonus*mult)),cap):continue
                row.update(mode=mode,nodeIncarnation=d['nodeIncarnation'],pack=d['pack'],multiplier=mult,capacityBefore=cap,stockBefore=d['stockBefore'],stockAfter=d['stockAfter'],carriedBefore=d['carriedBefore'],carriedAfter=d['carriedAfter'])
            elif mode=='hand':continue
        key=json.dumps(row,sort_keys=True)
        if key in seen:continue
        seen.add(key);out.append(row)
        if len(out)>=limit:break
    return out


def measured_storage(p, limit=3):
    """Validate paired host deltas. Not permission, live stock, or durable custody.

    Conflicting claims for a chest revision in a run are withheld, not resolved
    by choosing the most recent copy. Never join different runs or incarnations.
    """
    events=p.get('personalEvents') or []
    if not isinstance(events,list):return []
    groups={}
    for ev in events:
        if not isinstance(ev,dict) or ev.get('kind')!='physicalChestTransferObserved':continue
        d,at=ev.get('data'),ev.get('tick')
        if not isinstance(d,dict) or type(at) is not int or not 0<=at<=p['tick']:continue
        scope=observation_scope(p,ev)
        if scope is None or scope[2] not in ('current_run','other_run_historical'):continue
        if not all(quantity(d.get(k)) for k in ('component','amount','carriedBefore','carriedAfter','revisionBefore','revisionAfter','bodyEpoch','controlEpoch')):continue
        if not d['component'] or not d['amount'] or not name(d.get('incarnation')) or not name(d.get('item')) or d['revisionAfter']!=d['revisionBefore']+1:continue
        direction,kind,artifact=d.get('direction'),d.get('transferKind'),d.get('artifact')
        if direction not in ('deposit','withdraw') or kind not in ('stack','artifact'):continue
        delta=d['amount'] if direction=='withdraw' else -d['amount']
        if type(d.get('chestDelta')) is not int or d['chestDelta']!=-delta or d['carriedAfter']-d['carriedBefore']!=delta:continue
        if kind=='artifact':
            if not name(artifact) or not d['item'].startswith('tool:') or d['amount']!=1 or max(d['carriedBefore'],d['carriedAfter'])!=1:continue
        elif artifact is not None or d['item'].startswith(('tool:','rootball:')) or d['item']=='carriedTorch':continue
        row={k:d[k] for k in ('component','incarnation','item','transferKind','direction','amount','carriedBefore','carriedAfter','chestDelta','revisionBefore','revisionAfter','bodyEpoch','controlEpoch')}
        if artifact is not None:row['artifact']=artifact
        current=p.get('exactScope') or {}
        row.update(tick=at,hostRun=scope[0],hostBranch=scope[1],scopeStatus=scope[2],epochRelation='matching_current' if scope[2]=='current_run' and current.get('body')==d['bodyEpoch'] and current.get('control')==d['controlEpoch'] else 'historical_or_unknown',basis='host reported paired deltas; not current stock, custody continuity or permission')
        key=(scope[0],scope[1],d['component'],d['incarnation'],d['revisionAfter'])
        groups.setdefault(key,{})[json.dumps(row,sort_keys=True)]=row
    out=[]
    for key,claims in groups.items():
        if len(claims)>1:
            out.append(dict(component=key[2],incarnation=key[3],revisionAfter=key[4],hostRun=key[0],hostBranch=key[1],tick=max(r['tick'] for r in claims.values()),status='conflicting_observations'))
        else:out.append(next(iter(claims.values())))
    return sorted(out,key=lambda r:(r['tick'],r['revisionAfter']),reverse=True)[:limit]


def comparable_mining(p,limit=2):
    """Compare observed per-commit yield under recorded compatible conditions.
    No rate, causal effect, custody or policy learning inference. Reject ambiguous
    same-tick samples and avoid comparisons across bodies, runs or node instances.
    """
    import math
    events=p.get('personalEvents') or []
    if not isinstance(events,list):return []
    groups={}
    for ev in events[:64]:
        for row in measured_use({**p,'personalEvents':[ev]},limit=1):
            if row['stage']!='mining_use' or 'mode' not in row:continue
            key=tuple(row[k] for k in ('hostRun','hostBranch','bodyEpoch','controlEpoch','nodeIncarnation','tick','mode'))
            groups.setdefault(key,{})[json.dumps(row,sort_keys=True)]=row
    rows=[next(iter(g.values())) for g in groups.values() if len(g)==1]
    pairs=[]
    for a in rows:
        if a['mode']!='hand':continue
        for b in rows:
            if b['mode']!='tool':continue
            if any(a[k]!=b[k] for k in ('hostRun','hostBranch','bodyEpoch','controlEpoch','nodeIncarnation','source','pack','multiplier')):continue
            # Require both samples to have enough free capacity and stock even for the highest tool yield.
            bound=max(1,math.floor(3*a['multiplier']))
            if min(a['capacityBefore'],b['capacityBefore'],a['stockBefore'],b['stockBefore'])<bound:continue
            if abs(a['tick']-b['tick'])>900 or abs(a['energyBefore']-b['energyBefore'])>.1+1e-8:continue
            pairs.append(dict(handTick=a['tick'],toolTick=b['tick'],hostRun=a['hostRun'],hostBranch=a['hostBranch'],scopeStatus=a['scopeStatus'],bodyEpoch=a['bodyEpoch'],controlEpoch=a['controlEpoch'],nodeIncarnation=a['nodeIncarnation'],source=a['source'],pack=a['pack'],multiplier=a['multiplier'],minimumUnconstrainedStockAndCapacity=bound,artifact=b['artifact'],toolType=b['toolType'],handAmount=a['amount'],toolAmount=b['amount'],handEnergyBefore=a['energyBefore'],toolEnergyBefore=b['energyBefore'],handCommitEnergySpent=a['energySpent'],toolCommitEnergySpent=b['energySpent'],toolDurabilitySpent=b['durabilitySpent'],yieldDifference=b['amount']-a['amount'],basis='matched recorded conditions only; stone per commit, not per time; travel, passive energy loss, tool creation cost and causal efficiency unknown',workbenchLink='unverified'))
    # Do not count the same observation in multiple pairs; prefer close-in-time pairs.
    pairs.sort(key=lambda r:(abs(r['handTick']-r['toolTick']),-max(r['handTick'],r['toolTick'])))
    out=[];used=set()
    for r in pairs:
        key=(r['hostRun'],r['hostBranch'],r['bodyEpoch'],r['controlEpoch'],r['nodeIncarnation'])
        h=key+(r['handTick'],'hand');t=key+(r['toolTick'],'tool')
        if h in used or t in used:continue
        used.update((h,t));out.append(r)
        if len(out)>=limit:break
    return out


def measured_pile_tools(p,limit=3):
    """Run-local measured tool movements, not continuous provenance or title."""
    events=p.get('personalEvents') or []
    if not isinstance(events,list):return []
    groups={}
    for ev in events[:64]:
        if not isinstance(ev,dict) or ev.get('kind')!='physicalPileToolObserved':continue
        d,at=ev.get('data'),ev.get('tick')
        if not isinstance(d,dict) or type(at) is not int or not 0<=at<=p['tick']:continue
        scope=observation_scope(p,ev)
        if scope is None or scope[2] not in ('current_run','other_run_historical'):continue
        if not all(quantity(d.get(k)) for k in ('pile','amount','carriedBefore','carriedAfter','pileBefore','pileAfter','bodyEpoch','controlEpoch')) or d['pile']<1 or d['amount']!=1:continue
        if not name(d.get('artifact')) or not name(d.get('item')) or not d['item'].startswith('tool:') or d.get('direction') not in ('drop','pickup'):continue
        delta=-1 if d['direction']=='drop' else 1
        if d['carriedBefore']+d['pileBefore']!=1 or d['carriedAfter']+d['pileAfter']!=1 or d['carriedAfter']-d['carriedBefore']!=delta or d['pileAfter']-d['pileBefore']!=-delta:continue
        row={k:d[k] for k in ('pile','item','artifact','direction','amount','carriedBefore','carriedAfter','pileBefore','pileAfter','bodyEpoch','controlEpoch')}
        row.update(tick=at,hostRun=scope[0],hostBranch=scope[1],scopeStatus=scope[2],basis='paired actor and pile membership; not continuous custody or current possession')
        key=(scope[0],scope[1],d['pile'],d['direction'])
        groups.setdefault(key,{})[json.dumps(row,sort_keys=True)]=row
    out=[next(iter(g.values())) for g in groups.values() if len(g)==1]
    return sorted(out,key=lambda r:r['tick'],reverse=True)[:limit]


def measured_life_events(p,limit=4):
    """Firsthand committed gift/delivery, repair and eating evidence only.
    A transfer is not a custody chain; a meal is not a cooking provenance link.
    Conflicting sequence payloads withhold the sequence, even if one is invalid.
    """
    import math
    kinds={'physicalPersonToolObserved','physicalRepairObserved','physicalEatingObserved','physicalToolExhaustedObserved','physicalPersonStackObserved'}
    events=p.get('personalEvents') or []
    if not isinstance(events,list):return []
    groups={}
    for ev in events[:64]:
        if not isinstance(ev,dict) or ev.get('kind') not in kinds:continue
        scope=observation_scope(p,ev);d=ev.get('data');at=ev.get('tick')
        if not scope or scope[2] not in ('current_run','other_run_historical') or not isinstance(d,dict) or not quantity(d.get('sequence')) or not d['sequence'] or type(at) is not int or not 0<=at<=p['tick']:continue
        key=(scope[0],scope[1],d['sequence'])
        groups.setdefault(key,{})[json.dumps(ev,sort_keys=True)]=(ev,scope)
    out=[]
    def fraction(n):return type(n) in (int,float) and math.isfinite(n) and 0<=n<=1
    def eq(a,b):return abs(a-b)<=1e-8
    for group in groups.values():
        if len(group)!=1:continue
        ev,scope=next(iter(group.values()));d=ev['data'];kind=ev['kind']
        if not all(quantity(d.get(k)) for k in ('bodyEpoch','controlEpoch')):continue
        row={k:d[k] for k in ('sequence','bodyEpoch','controlEpoch')};row.update(tick=ev['tick'],hostRun=scope[0],hostBranch=scope[1],scopeStatus=scope[2])
        ex=p.get('exactScope') or {};row['epochRelation']='matching_current' if scope[2]=='current_run' and ex.get('body')==d['bodyEpoch'] and ex.get('control')==d['controlEpoch'] else 'historical_or_unknown'
        if kind=='physicalPersonToolObserved':
            if not all(name(d.get(k)) for k in ('artifact','toolType','peer')) or d['peer']==p.get('identity') or d.get('method') not in ('direct_gift','artisan_delivery') or not quantity(d.get('paymentFood')) or (d['method']=='direct_gift' and d['paymentFood']!=0):continue
            direction=d.get('direction');expected=(1,0,1) if direction=='give' else (0,1,-1) if direction=='receive' else None
            if expected is None or any(type(d.get(k)) is not int for k in ('carriedBefore','carriedAfter','pairedDelta')) or tuple(d[k] for k in ('carriedBefore','carriedAfter','pairedDelta'))!=expected:continue
            row.update({k:d[k] for k in ('artifact','toolType','peer','method','direction','carriedBefore','carriedAfter','pairedDelta','paymentFood')});row.update(stage='person_tool_transfer',basis='host-reported paired membership at one commit; later custody unknown')
        elif kind=='physicalPersonStackObserved':
            item=d.get('item');direction=d.get('direction')
            if not name(item) or item.startswith(('tool:','rootball:')) or item=='carriedTorch' or not name(d.get('peer')) or d['peer']==p.get('identity') or direction not in ('give','receive'):continue
            if not all(quantity(d.get(k)) for k in ('requested','amount','carriedBefore','carriedAfter')) or not 0<d['amount']<=d['requested'] or type(d.get('pairedDelta')) is not int:continue
            delta=d['amount'] if direction=='give' else -d['amount']
            if d['carriedBefore']-d['carriedAfter']!=delta or d['pairedDelta']!=delta:continue
            row.update({k:d[k] for k in ('item','peer','direction','requested','amount','carriedBefore','carriedAfter','pairedDelta')});row.update(stage='person_stack_transfer',transferStatus='full_payload' if d['amount']==d['requested'] else 'partial_payload',basis='host-reported paired stack delta; not current peer stock, price, or future consent')
        elif kind=='physicalRepairObserved':
            if not all(name(d.get(k)) for k in ('artifact','toolType','incarnation')) or not quantity(d.get('component')) or not d['component']:continue
            if not all(quantity(d.get(k)) for k in ('durabilityBefore','durabilityAfter','maxDurability','repairsBefore','repairsAfter')) or not d['durabilityBefore']<d['durabilityAfter']==d['maxDurability'] or d['repairsAfter']!=d['repairsBefore']+1:continue
            if not all(fraction(d.get(k)) for k in ('energyBefore','energyAfter')) or not eq(d['energyBefore']-d['energyAfter'],.025):continue
            try:paid,before,after=(qmap(d.get(k),12) for k in ('paid','before','after'))
            except ValueError:continue
            if not paid or set(paid)!=set(before) or set(paid)!=set(after) or any(not n or before[k]-after[k]!=n for k,n in paid.items()):continue
            row.update({k:d[k] for k in ('artifact','toolType','component','incarnation','durabilityBefore','durabilityAfter','maxDurability','repairsBefore','repairsAfter')});row.update(stage='paid_repair',paid=paid,durabilityRestored=d['durabilityAfter']-d['durabilityBefore'],energySpent=d['energyBefore']-d['energyAfter'],basis='observed restoration and debit; no remaining life or profitability guarantee')
        elif kind=='physicalToolExhaustedObserved':
            if not all(name(d.get(k)) for k in ('artifact','toolType')) or not all(quantity(d.get(k)) for k in ('durabilityBefore','durabilityAfter','maxDurability','usesBefore','usesAfter')):continue
            if d['durabilityBefore']!=1 or d['durabilityAfter']!=0 or d['maxDurability']<1 or d['usesAfter']!=d['usesBefore']+1:continue
            row.update({k:d[k] for k in ('artifact','toolType','durabilityBefore','durabilityAfter','maxDurability','usesBefore','usesAfter')});row.update(stage='tool_exhaustion',basis='zero durability at observed wear commit; not destruction or current condition')
        else:
            source,item=d.get('source'),d.get('item')
            if source not in ('carried','shared_stock','berry_source') or item not in ('food','berries','sunlightBerries','lunarBerries') or (source=='shared_stock' and item!='food') or (source=='berry_source' and item=='food'):continue
            if not all(quantity(d.get(k)) for k in ('amount','inputBefore','inputAfter')) or d['amount']!=1 or d['inputBefore']-d['inputAfter']!=1:continue
            if not all(fraction(d.get(k)) for k in ('hungerBefore','hungerAfter','energyBefore','energyAfter')):continue
            hg,eg=(.9,.25) if source=='carried' and item=='food' else (.35,.08)
            if not eq(d['hungerAfter'],min(1,d['hungerBefore']+hg)) or not eq(d['energyAfter'],min(1,d['energyBefore']+eg)):continue
            row.update(stage='food_consumption',source=source,item=item,consumed=1,hungerBefore=d['hungerBefore'],hungerAfter=d['hungerAfter'],energyBefore=d['energyBefore'],energyAfter=d['energyAfter'],basis='game need recovery at consumption; no health or cooking-origin inference')
        out.append(row)
    return sorted(out,key=lambda r:(r['tick'],r['sequence']),reverse=True)[:limit]


def current_tool_context(p,life,comparisons,limit=2):
    """Join a bounded own-inventory snapshot to matching exact historical artifact IDs.
    No transfer chain, action override, rate estimate, or predictive repair guarantee.
    """
    tools=p.get('tools') or []
    if not isinstance(tools,list):return []
    counts={}
    for t in tools:
        if isinstance(t,dict) and name(t.get('artifact')):counts[t['artifact']]=counts.get(t['artifact'],0)+1
    out=[];scope=p.get('exactScope') or {};inv=p.get('ownInventory') or {}
    for t in tools:
        if not isinstance(t,dict) or not name(t.get('artifact')) or counts.get(t['artifact'])!=1 or not name(t.get('type')) or not all(quantity(t.get(k)) for k in ('durability','maxDurability')) or not 0<=t['durability']<=t['maxDurability'] or not t['maxDurability']:continue
        same=lambda r:r.get('artifact')==t['artifact'] and r.get('toolType')==t['type'] and r.get('scopeStatus')=='current_run' and r.get('bodyEpoch')==scope.get('body') and r.get('controlEpoch')==scope.get('control')
        pair=next((r for r in comparisons if same(r)),None);repair=next((r for r in life if r['stage']=='paid_repair' and same(r)),None)
        if pair is None and repair is None:continue
        row=dict(artifact=t['artifact'],toolType=t['type'],observedDurability=t['durability'],maxDurability=t['maxDurability'],basis='bounded current carried snapshot plus scoped past observations; custody continuity and future costs unknown')
        if pair:row['pastMatchedCommits']={k:pair[k] for k in ('handAmount','toolAmount','handCommitEnergySpent','toolCommitEnergySpent','toolDurabilitySpent','handTick','toolTick')}
        if repair:
            row['pastRepair']={'paid':repair['paid'],'durabilityRestored':repair['durabilityRestored'],'energySpent':repair['energySpent'],'tick':repair['tick']}
            if isinstance(inv,dict) and all(quantity(inv.get(k)) for k in repair['paid']):row['carriedCoversPastRepairInputs']=all(inv[k]>=n for k,n in repair['paid'].items())
        out.append(row)
        if len(out)>=limit:break
    return out
