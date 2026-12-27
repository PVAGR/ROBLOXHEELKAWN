from pathlib import Path
P=Path(__file__).resolve().parent
p=P/'project_reasoning.py';s=p.read_text()
s=s.replace("row['artifactMembership']='new_member_arithmetic_checked' ","""row['artifactMembership']='new_member_arithmetic_checked'
                if any(k in d for k in ('bodyEpoch','controlEpoch','artifactCreator','artifactCreated')):
                    if not all(quantity(d.get(k)) for k in ('bodyEpoch','controlEpoch','artifactCreated')) or d['artifactCreated']!=at or not name(d.get('artifactCreator')) or d['artifactCreator']!=p.get('identity'):continue
                    if row['artifactMembership']!='new_member_arithmetic_checked':continue
                    row.update(bodyEpoch=d['bodyEpoch'],controlEpoch=d['controlEpoch'],artifactCreator=d['artifactCreator'],artifactCreated=d['artifactCreated'],custodyContinuity='unknown')""")
s=s.replace("if 'geometryRevision' in last:evidence['geometryRevision']=last['geometryRevision']","""if 'bodyEpoch' in last:evidence.update(bodyEpoch=last['bodyEpoch'],controlEpoch=last['controlEpoch'],artifactCreated=last['artifactCreated'],artifactCreator=last['artifactCreator'],custodyContinuity='unknown')
                if 'geometryRevision' in last:evidence['geometryRevision']=last['geometryRevision']""")
s=s.replace("('physicalBedRestObserved','physicalMiningObserved'):continue","('physicalBedRestObserved','physicalMiningObserved','physicalCookingObserved'):continue")
a=s.index('        else:\n            if not all(name(d.get(k)) for k in (\'artifact\',\'toolType\',\'source\'))',s.index('def measured_use'))
b=s.index('        key=json.dumps(row,sort_keys=True)',a)
s=s[:a]+'''        elif ev['kind']=='physicalCookingObserved':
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
'''+s[b:]
s+='''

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
'''
p.write_text(s)
p=P/'model_bridge.py';s=p.read_text().replace('measured_use, measured_storage\n','measured_use, measured_storage, comparable_mining\n').replace('BUILD=25801','BUILD=25900')
s=s.replace("        storage=measured_storage(p)","        comparisons=comparable_mining(p)\n        if comparisons:ctx['derivedEvidence']['comparableMining']=comparisons\n        storage=measured_storage(p)")
s=s.replace("        if len(dump(ctx).encode())>32000:ctx['derivedEvidence'].pop('measuredStorage',None)","        if len(dump(ctx).encode())>32000:ctx['derivedEvidence'].pop('measuredStorage',None)\n        if len(dump(ctx).encode())>32000:ctx['derivedEvidence'].pop('comparableMining',None)")
s=s.replace("'physicalConstruction','measuredUse'):","'physicalConstruction','measuredUse','measuredStorage','comparableMining'):")
# Extend instruction without changing the existing wire format or model.
pos=s.index('\n',s.index('PURPOSE='));s=s[:pos]+"\nPURPOSE += ' ComparableMining is per-commit evidence under matching recorded conditions, not a controlled causal experiment or rate per time. Hand mining commit energy does not include travel or passive needs. Meal preparation does not prove consumption or nutrition. Paid tool output epochs and creator identity do not establish continuous custody.'"+s[pos:]
p.write_text(s)
# Change exact static version and signature tests only; preserve behavioral assertions.
p=P/'test254.py';p.write_text(p.read_text().replace('HK258K-measured-storage','HK259-comparable-experience'))
p=P/'test258.py';p.write_text(p.read_text().replace('pcall(Survival.recordMiningMeasurement,p,node,tool,amount,before,stock,energy,durability)', 'pcall(Survival.recordMiningMeasurement,p,node,tool,amount,before,stock,energy,durability,capacity,mult)'))
