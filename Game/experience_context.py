"""Bounded, resident-private experiential recall and loss-aware prompt packing.
No new action, reward, inference service, or physical authority. All evidence
remains host-reported; only identical observations are deduplicated.
"""
from copy import deepcopy
import json,re
from Genesis_Source.truman import dump,fingerprint
from project_reasoning import observation_scope

PROMPT_BYTES=16000
HISTORY_FIELDS=('pastRecordedObservations','pastIntentionsAndLetters','recordedOutcomes')
EVENT_FAMILY={
 'physicalPaymentObserved':'construction','physicalGeometryObserved':'construction','physicalAccessObserved':'construction','physicalBenchOutputObserved':'tools',
 'physicalBedRestObserved':'rest','hearthWarmthObserved':'rest','hearthRestObserved':'rest','hearthFuelObserved':'rest','buildDeadlineObserved':'construction','quarryObservation':'mining','physicalMiningObserved':'mining','physicalChestTransferObserved':'storage','projectMaterialReceipt':'storage',
 'physicalCookingObserved':'food','physicalEatingObserved':'food','physicalPileToolObserved':'tools','physicalPersonToolObserved':'tools','physicalRepairObserved':'tools','physicalToolExhaustedObserved':'tools','physicalPersonStackObserved':'economy'}
FIELD_FAMILY={'physicalStageComparison':'construction','physicalConstruction':'construction','activeProject':'construction','projectTransfers':'storage','measuredStorage':'storage','measuredUse':'mining','comparableMining':'mining','measuredPileTools':'tools','measuredLifeEvents':'economy','currentToolContext':'tools','competingBudgets':'construction'}
WORDS={'construction':('construct','build','furnish','workbench','bed','chest','garden','roof','wall','floor','project','supply'), 'storage':('storage','chest','withdraw','deposit','retrieve','supply','material'), 'mining':('mine','mining','stone','ore','pickaxe','quarry','excavate','shovel'), 'tools':('tool','repair','pickaxe','axe','bench','commission','craft'), 'rest':('rest','sleep','bed','energy','warmth','hearth'), 'food':('eat','food','cook','meal','forage','hunger','berry'), 'economy':('give','trade','deliver','gift','exchange','commission','material','supply')}

def relevance(p):
    offers=p.get('exactOptions') or p.get('candidates') or []
    # Only offered actions, current undertaking and current needs; not arbitrary prior prose.
    bits=[str(p.get('activity',''))]
    for o in offers:
        if isinstance(o,dict):bits.extend(str(o.get(k,'')) for k in ('action','target','detail'))
    project=p.get('projectEvidence') or {}
    if isinstance(project,dict):bits.append(str(project.get('kind','')))
    s=' '.join(bits).lower(); scores={k:sum(w in s for w in words) for k,words in WORDS.items()}
    needs=p.get('needs') or {}
    if isinstance(needs,dict):
        for k,f in [('hunger','food'),('energy','rest'),('warmth','rest')]:
            v=needs.get(k)
            if type(v) in (float,int) and v<.55:scores[f]+=3
    return scores

def recall(p,rows,limit=24):
    """Select same-run measurements from prior resident trace observations, not replies.
    Preserve current events and source trace IDs. No copy across resident/run/branch.
    Conflicting rows are not deduped by event identity; exact copies only.
    """
    current=list(p.get('personalEvents') or [])
    if not p.get('hostContext') or not isinstance(p.get('personalEvents',[]),list):return p,[]
    seen={fingerprint(e) for e in current}; scores=relevance(p); candidates=[]
    scope=p.get('exactScope') or {}; tools={t.get('artifact') for t in (p.get('tools') or []) if isinstance(t,dict) and isinstance(t.get('artifact'),str)}
    for row in rows[:48]:
        try:o=json.loads(row['packet'])['observation']
        except (TypeError,ValueError,KeyError):continue
        if o.get('identity')!=p['identity'] or o.get('worldSession')!=p['worldSession'] or o.get('hostContext')!=p['hostContext'] or type(o.get('tick')) is not int or o['tick']>p['tick']:continue
        for e in o.get('personalEvents') or []:
            if not isinstance(e,dict) or e.get('kind') not in EVENT_FAMILY or not isinstance(e.get('data'),dict) or type(e.get('tick')) is not int or not max(0,p['tick']-2400)<=e['tick']<=o['tick']:continue
            prov=observation_scope(p,e)
            if not prov or prov[2]!='current_run':continue
            d=e['data']
            if ('bodyEpoch' in d or 'controlEpoch' in d) and (d.get('bodyEpoch')!=scope.get('body') or d.get('controlEpoch')!=scope.get('control')):continue
            pin=fingerprint(e)
            if pin in seen:continue
            seen.add(pin)
            score=scores.get(EVENT_FAMILY[e['kind']],0)+(5 if isinstance(d.get('artifact'),str) and d['artifact'] in tools else 0)
            candidates.append((score,e['tick'],pin,e,row['id']))
    picked=sorted(candidates,key=lambda r:r[:3],reverse=True)[:limit]
    if not picked:return p,[]
    combined=sorted(current+[r[3] for r in picked],key=lambda e:e.get('tick',-1) if isinstance(e,dict) and type(e.get('tick')) is int else -1)
    return {**p,'personalEvents':combined},[{'sourceTrace':r[4],'eventDigest':r[2],'kind':r[3]['kind'],'tick':r[1]} for r in picked]

def size(x):return len(dump(x).encode())

def pack(ctx,p,kind,budget=PROMPT_BYTES):
    """Loss-aware packing; mandatory current facts and exact offers never edited.
    Whole rows/sections only. Historical prose can never evict current choices.
    Original trace is independent of this copy. Omitted evidence is not negative evidence.
    """
    prompt=deepcopy(ctx)
    prompt['observation']={k:deepcopy(v) for k,v in p.items() if k not in ('worldSession','actionReceipts','previousLetter','hostContext')}
    prompt.pop('recalledPhysicalSources',None)
    prompt['pastIntentionsAndLetters']=[r for r in prompt['pastIntentionsAndLetters'] if r['kind']=='action'][:1]
    for key,limit in [('pastRecordedObservations',2 if kind=='action' else 3),('recordedOutcomes',2)]:prompt[key]=prompt[key][:limit]
    for key in HISTORY_FIELDS:
        while size(prompt)>7000 and prompt[key]:prompt[key].pop()
    if size(prompt)<=budget:return prompt
    original=prompt['derivedEvidence']; obs=prompt['observation']; scores=relevance(p)
    # Raw historical observations may include contradictory unvalidated reports. If
    # space is tight, validated projections take priority; never modify current inventory.
    omitted=[]
    for key in HISTORY_FIELDS:prompt[key]=[]
    for k in ('personalEvents','knownPlaces','lastDecision','lastOutcome','lastReview'):
        if k in obs:omitted.append('observation.'+k);obs.pop(k)
    essential={'affordability','needs','forestrySemantics','hostContinuityNote','activeProject','exactHistoryUnavailable','currentShelterStep'}
    prompt['derivedEvidence']={k:v for k,v in original.items() if k in essential}
    for k in ('traits','skills','movement','terrainPreparation','currentBlockers','projects'):
        if size(prompt)<=budget-500:break
        # Keep blockers/project plans before trimming less useful individual descriptors.
        if k in obs:omitted.append('observation.'+k);obs.pop(k)
    if size(prompt)>budget-500 and 'activeProject' in prompt['derivedEvidence']:
        a=prompt['derivedEvidence']['activeProject']
        if isinstance(a,dict) and 'tradeoffs' in a:a.pop('tradeoffs');omitted.append('derivedEvidence.activeProject.tradeoffs')
    if size(prompt)>budget-500 and 'affordability' in prompt['derivedEvidence']:
        # Raw materialCosts and ownInventory remain intact; the model can compare them.
        prompt['derivedEvidence'].pop('affordability');omitted.append('derivedEvidence.affordability')
    # Stage comparison includes explicit conflict flags; preserve it before raw construction.
    def score(k):
        if k=='physicalStageComparison':return 100
        if k=='exactHistory':return 25
        if k=='settlementExperiences':return 30+max(scores['mining'],scores['rest'],scores['construction'])
        if k=='measuredLifeEvents':return 12+max(scores['economy'],scores['food'],scores['tools'])
        if k=='measuredUse':return 12+max(scores['rest'],scores['food'],scores['mining'])
        return 10+scores.get(FIELD_FAMILY.get(k,''),0)
    for k in sorted((k for k in original if k not in essential),key=lambda k:(-score(k),k)):
        if k=='physicalConstruction' and 'physicalStageComparison' in original and 'physicalStageComparison' not in prompt['derivedEvidence']:
            omitted.append('derivedEvidence.'+k);continue
        prompt['derivedEvidence'][k]=original[k]
        if size(prompt)>budget-500:
            prompt['derivedEvidence'].pop(k);omitted.append('derivedEvidence.'+k)
    prompt['contextSelection']={'omittedCount':len(omitted),'omitted':omitted,'note':'Bounded context; omitted evidence is unknown, not absent in the world. Full current observation is retained in the local trace.'}
    if size(prompt)>budget:raise ValueError('Mandatory current facts/exact offers exceed model input budget; no option removed or altered')
    return prompt


def settlement_experiences(p, limit=6):
    """Compact typed evidence for quarry, hearth and construction deadlines.

    A current-run historical measurement is not a live inventory reading, and a
    deadline is not a diagnosis. Refuse malformed and conflicting event identities.
    """
    import math
    from project_reasoning import quantity, name
    def fraction(v):return type(v) in (int,float) and math.isfinite(v) and 0<=v<=1
    out={}; conflicts=set(); scores=relevance(p)
    events=p.get('personalEvents') or []
    if not isinstance(events,list):return []
    for e in events:
        if not isinstance(e,dict) or not isinstance(e.get('data'),dict):continue
        at=e.get('tick');kind=e.get('kind');d=e['data'];scope=observation_scope(p,e)
        if not isinstance(kind,str) or not scope or scope[2]!='current_run' or type(at) is not int or not 0<=at<=p['tick']:continue
        row={'kind':kind,'tick':at,'scope':'same-run historical observation, not current state'}
        family='rest';target=None
        if kind=='quarryObservation':
            family='mining';target=d.get('cell','deferred')
            if 'reason' in d and isinstance(d['reason'],str) and 0<len(d['reason'])<=240 and not any(k in d for k in ('amount','carriedAfter','carriedBefore')):
                row.update(status='deferred',reason=d['reason'])
            elif (d.get('resource') in ('stone','earth') and type(d.get('amount')) is int and d['amount']==1 and name(d.get('cell')) and name(d.get('tool')) and quantity(d.get('carriedBefore')) and quantity(d.get('carriedAfter')) and d['carriedAfter']-d['carriedBefore']==1):
                if 'artifact' in d and not name(d['artifact']):continue
                if not all(quantity(d.get(k)) for k in ('bodyEpoch','controlEpoch')):continue
                s=p.get('exactScope') or {}
                if s and (d['bodyEpoch']!=s.get('body') or d['controlEpoch']!=s.get('control')):continue
                row.update(status='measured_gain',**{k:d[k] for k in ('resource','amount','cell','tool','carriedBefore','carriedAfter','artifact') if k in d})
            else:continue
        elif kind in ('hearthFuelObserved','hearthWarmthObserved','hearthRestObserved'):
            if not quantity(d.get('componentId')) or d['componentId']==0 or not name(d.get('incarnation')):continue
            target=(d['componentId'],d['incarnation']);row.update(componentId=target[0],incarnation=target[1])
            if kind=='hearthFuelObserved' and type(d.get('woodConsumed')) is int and d['woodConsumed']==1 and type(d.get('burnUntil')) is int and d['burnUntil']==at+240:
                if 'woodBefore' in d or 'woodAfter' in d:
                    if not quantity(d.get('woodBefore')) or not quantity(d.get('woodAfter')) or d['woodBefore']-d['woodAfter']!=1:continue
                    row.update(woodBefore=d['woodBefore'],woodAfter=d['woodAfter'],woodConsumed=1,burnUntil=d['burnUntil'],status='measured_fuel_debit')
                else:row.update(woodConsumed=1,burnUntil=d['burnUntil'],status='reported_paid_fuel')
            elif kind=='hearthWarmthObserved' and fraction(d.get('warmthBefore')) and fraction(d.get('warmthAfter')) and d['warmthAfter']>d['warmthBefore'] and abs(d['warmthAfter']-min(1,d['warmthBefore']+.07))<1e-6:
                row.update(warmthBefore=d['warmthBefore'],warmthAfter=d['warmthAfter'],status='measured_warmth_sample')
            elif kind=='hearthRestObserved' and fraction(d.get('warmth')):row.update(warmth=d['warmth'],status='reported_arrival')
            else:continue
        elif kind=='buildDeadlineObserved':
            family='construction';target=d.get('project')
            if not name(target) or d.get('action') not in ('construct','furnish') or not all(quantity(d.get(k)) for k in ('age','phaseAge','routeWait','stationary')) or not name(d.get('reason')):continue
            row.update(status='deadline_only',**{k:d[k] for k in ('action','project','age','phaseAge','routeWait','stationary','reason')})
        else:continue
        key=(kind,at,str(target));old=out.get(key)
        if old and old[1]!=row:conflicts.add(key)
        else:out[key]=(scores.get(family,0),row)
    return [row for _,row in sorted((v for k,v in out.items() if k not in conflicts),key=lambda r:(r[0],r[1]['tick']),reverse=True)[:limit]]
