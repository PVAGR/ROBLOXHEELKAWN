from pathlib import Path
P=Path(__file__).resolve().parent;R=P/'Complete_Embedded_Source';W=R/'ServerScriptService/HeelKawnWorld.luau';B=R/'ServerStorage/HeelKawn/CreatorBoard.luau';S=R/'ServerStorage/HeelKawn/Person.luau'
s=W.read_text()
assert s.count('function Survival.drop(person,item,amount,row)')==1
s=s.replace('function Survival.drop(person,item,amount,row)','''-- Measure exact tool membership on both sides of a committed pile transfer.
-- Pile IDs are monotonic within a run; no global custody/uniqueness claim.
function Survival.pileToolCounts(person,r)
 if type(r.item)~="string" or r.item:sub(1,5)~="tool:" or type(r.artifact)~="table" or type(r.artifact.id)~="string" or r.artifact.id=="" or r.artifact.type~=r.item:sub(6) or (r.amount~=0 and r.amount~=1) then return nil end
 local n=0
 for _,t in ipairs(person.inventory.tools or {}) do
  if t.id==r.artifact.id then if t.type~=r.artifact.type then return nil end;n=n+1 end
 end
 if n+r.amount~=1 then return nil end
 return n,r.amount
end
function Survival.capturePileTool(person,r)
 if not person.alive or not person.model or type(person.identityKey)~="string" or person.identityKey=="" or not Survival.stockQuantity(r.id) or r.id<1 then return nil end
 local carried,stored=Survival.pileToolCounts(person,r)
 if carried==nil then return nil end
 return {actor=person.identityKey,body=person.model,bodyEpoch=person.bodyEpoch or 0,controlEpoch=person.controlEpoch or 0,pile=r.id,record=r,artifact=r.artifact.id,item=r.item,carried=carried,stored=stored}
end
function Survival.recordPileTool(person,r,b,direction,amount)
 if not b or not person.alive or b.actor~=person.identityKey or b.body~=person.model or b.bodyEpoch~=(person.bodyEpoch or 0) or b.controlEpoch~=(person.controlEpoch or 0) or b.record~=r or b.pile~=r.id or b.item~=r.item or b.artifact~=(r.artifact and r.artifact.id) or amount~=1 then return end
 if direction~="drop" and direction~="pickup" then return end
 local carried,stored=Survival.pileToolCounts(person,r)
 local delta=direction=="drop" and -1 or 1
 if carried==nil or carried-b.carried~=delta or stored-b.stored~=-delta then return end
 person:sparkEvent(simTick,"physicalPileToolObserved",{pile=r.id,item=r.item,artifact=b.artifact,direction=direction,amount=1,carriedBefore=b.carried,carriedAfter=carried,pileBefore=b.stored,pileAfter=stored,bodyEpoch=b.bodyEpoch,controlEpoch=b.controlEpoch})
 Survival.count("physicalPileToolObserved")
end
function Survival.drop(person,item,amount,row)''')
old=' Survival.takePayload(person,p,index); r.amount+=p.amount; r.visualDirty=true'
assert s.count(old)==1
s=s.replace(old,''' local measured,before=pcall(Survival.capturePileTool,person,r)
 if not measured then before=nil;Survival.count("physicalMeasurementErrors") end
 Survival.takePayload(person,p,index); r.amount+=p.amount; r.visualDirty=true
 if before and not pcall(Survival.recordPileTool,person,r,before,"drop",p.amount) then Survival.count("physicalMeasurementErrors") end''')
old='  local n=Survival.acceptPayload(person,r); if n<1 then return false,"Inventory full or fueled torch already carried" end'
assert s.count(old)==1
s=s.replace(old,'''  local measured,before=pcall(Survival.capturePileTool,person,r)
  if not measured then before=nil;Survival.count("physicalMeasurementErrors") end
'''+old)
old='  if r.amount==0 then table.remove(Survival.piles,i) end\n  local rendered=pcall(function()'
assert s.count(old)==1
s=s.replace(old,'''  if r.amount==0 then table.remove(Survival.piles,i) end
  if before and not pcall(Survival.recordPileTool,person,r,before,"pickup",n) then Survival.count("physicalMeasurementErrors") end
  local rendered=pcall(function()''')
W.write_text(s)
s=B.read_text().replace('or r.kind=="physicalCookingObserved" then','or r.kind=="physicalCookingObserved" or r.kind=="physicalPileToolObserved" then').replace("or r.kind=='physicalCookingObserved') then","or r.kind=='physicalCookingObserved' or r.kind=='physicalPileToolObserved') then")
# Retain one compatible older counterpart, if present. Keep total and chronological order fixed.
old=' local events=spark.events or {};local first=math.max(1,#events-5);local older={}\n for i=first-1,1,-1 do'
assert s.count(old)==1
s=s.replace(old,''' local events=spark.events or {};local first=math.max(1,#events-5);local older={}
 local pairIndex
 for j=#events,first,-1 do
  local r=events[j];local d=type(r)=="table" and r.data
  if r and r.kind=="physicalMiningObserved" and type(d)=="table" and (d.mode=="hand" or d.mode=="tool") and d.nodeIncarnation and r.hostRun and r.hostBranch then
   for i=first-1,1,-1 do
    local q=events[i];local a=type(q)=="table" and q.data
    if q and q.kind=="physicalMiningObserved" and type(a)=="table" and ((d.mode=="hand" and a.mode=="tool") or (d.mode=="tool" and a.mode=="hand")) and a.nodeIncarnation==d.nodeIncarnation and a.multiplier==d.multiplier and a.pack==d.pack and a.bodyEpoch==d.bodyEpoch and a.controlEpoch==d.controlEpoch and q.hostRun==r.hostRun and q.hostBranch==r.hostBranch then pairIndex=i;break end
   end
   if pairIndex then break end
  end
 end
 if pairIndex then older[1]=pairIndex end
 for i=first-1,1,-1 do''')
s=s.replace("local r=events[i];if type(r)=='table' and (r.kind=='projectMaterialReceipt'", "local r=events[i];if i~=pairIndex and type(r)=='table' and (r.kind=='projectMaterialReceipt'")
s=s.replace(' for i=#older,1,-1 do local r=events[older[i]]',' table.sort(older,function(a,b)return a>b end)\n for i=#older,1,-1 do local r=events[older[i]]')
# Guard malformed event values, not just absent values.
s=s.replace('if r and r.kind=="physicalMiningObserved"','if type(r)=="table" and r.kind=="physicalMiningObserved"').replace('if q and q.kind=="physicalMiningObserved"','if type(q)=="table" and q.kind=="physicalMiningObserved"')
B.write_text(s)
s=S.read_text().replace("or kind=='physicalCookingObserved') then","or kind=='physicalCookingObserved' or kind=='physicalPileToolObserved') then");S.write_text(s)
for dst,src in [('host_candidate/HeelKawnWorld.luau',W),('host_candidate/CreatorBoard.luau',B),('CreatorBoard.luau',B)]: (P/dst).write_bytes(src.read_bytes())
p=P/'project_reasoning.py';s=p.read_text();s+='''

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
        if not name(d.get('artifact')) or not name(d.get('item')) or not d['item'].startswith('tool:') or d['direction'] not in ('drop','pickup'):continue
        delta=-1 if d['direction']=='drop' else 1
        if d['carriedBefore']+d['pileBefore']!=1 or d['carriedAfter']+d['pileAfter']!=1 or d['carriedAfter']-d['carriedBefore']!=delta or d['pileAfter']-d['pileBefore']!=-delta:continue
        row={k:d[k] for k in ('pile','item','artifact','direction','amount','carriedBefore','carriedAfter','pileBefore','pileAfter','bodyEpoch','controlEpoch')}
        row.update(tick=at,hostRun=scope[0],hostBranch=scope[1],scopeStatus=scope[2],basis='paired actor and pile membership; not continuous custody or current possession')
        key=(scope[0],scope[1],d['pile'],d['direction'])
        groups.setdefault(key,{})[json.dumps(row,sort_keys=True)]=row
    out=[next(iter(g.values())) for g in groups.values() if len(g)==1]
    return sorted(out,key=lambda r:r['tick'],reverse=True)[:limit]
''';s=s.replace("or d['direction'] not in ('drop','pickup')","or d.get('direction') not in ('drop','pickup')");p.write_text(s)
p=P/'model_bridge.py';s=p.read_text().replace('measured_storage, comparable_mining\n','measured_storage, comparable_mining, measured_pile_tools\n').replace("        storage=measured_storage(p)","        piles=measured_pile_tools(p)\n        if piles:ctx['derivedEvidence']['measuredPileTools']=piles\n        storage=measured_storage(p)").replace("        if len(dump(ctx).encode())>32000:ctx['derivedEvidence'].pop('comparableMining',None)","        if len(dump(ctx).encode())>32000:ctx['derivedEvidence'].pop('comparableMining',None)\n        if len(dump(ctx).encode())>32000:ctx['derivedEvidence'].pop('measuredPileTools',None)").replace("'measuredStorage','comparableMining'):","'measuredStorage','comparableMining','measuredPileTools'):");p.write_text(s)
