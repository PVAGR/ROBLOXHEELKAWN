from pathlib import Path
R=Path(__file__).parent/'Complete_Embedded_Source'
W=R/'ServerScriptService/HeelKawnWorld.luau'
def replace(s,a,b):
 assert s.count(a)==1,a[:150];return s.replace(a,b,1)
s=W.read_text();s=replace(s,'version = "HK259L-personal-experience"','version = "HK260-transfer-evidence"')
marker='function Survival.give(person,target,item,amount,row)'
helpers='''-- Ordinary stack gifts: local paired conservation evidence, not remote access or a trade price.
function Survival.capturePersonStack(a,b,payload)
 if a==b or a.inventory==b.inventory or type(payload)~="table" or payload.artifact or payload.rootball or payload.fuel or payload.durability then return nil end
 local item=payload.item
 if type(item)~="string" or not Survival.dropLimits or not Survival.dropLimits[item] or not Survival.stockQuantity(payload.amount) or payload.amount<1 then return nil end
 local x,y=Survival.experienceScope(a),Survival.experienceScope(b)
 if not x or not y or x.actor==y.actor then return nil end
 local av,bv=a.inventory[item] or 0,b.inventory[item] or 0
 if not Survival.stockQuantity(av) or not Survival.stockQuantity(bv) or av<payload.amount then return nil end
 return {a=x,b=y,item=item,requested=payload.amount,av=av,bv=bv,ai=a.inventory,bi=b.inventory}
end
function Survival.recordPersonStack(a,b,s,amount)
 if not s or not Survival.stockQuantity(amount) or amount<1 or amount>s.requested or a.inventory~=s.ai or b.inventory~=s.bi or not Survival.experienceScopeMatches(a,s.a) or not Survival.experienceScopeMatches(b,s.b) then return end
 local av,bv=a.inventory[s.item] or 0,b.inventory[s.item] or 0
 if not Survival.stockQuantity(av) or not Survival.stockQuantity(bv) or s.av-av~=amount or bv-s.bv~=amount then return end
 local sequence=Survival.experienceSequence()
 for _,row in ipairs({{actor=a,scope=s.a,peer=s.b.actor,direction="give",before=s.av,after=av,pairedDelta=amount},{actor=b,scope=s.b,peer=s.a.actor,direction="receive",before=s.bv,after=bv,pairedDelta=-amount}}) do
  local ok=pcall(function() row.actor:sparkEvent(simTick,"physicalPersonStackObserved",{sequence=sequence,item=s.item,peer=row.peer,direction=row.direction,requested=s.requested,amount=amount,carriedBefore=row.before,carriedAfter=row.after,pairedDelta=row.pairedDelta,bodyEpoch=row.scope.bodyEpoch,controlEpoch=row.scope.controlEpoch}) end)
  if ok then Survival.count("physicalPersonStackObserved") else Survival.count("physicalMeasurementErrors") end
 end
end
'''
s=replace(s,marker,helpers+marker)
s=replace(s,' local n=Survival.acceptPayload(recipient,p); if n<1 then return false,"Recipient has no space; item retained" end',' local stackMeasured,stackBefore=pcall(Survival.capturePersonStack,person,recipient,p)\n if not stackMeasured then stackBefore=nil;Survival.count("physicalMeasurementErrors") end\n local n=Survival.acceptPayload(recipient,p); if n<1 then return false,"Recipient has no space; item retained" end')
s=replace(s,' if before and not pcall(Survival.recordPersonTool,person,recipient,before,n) then Survival.count("physicalMeasurementErrors") end',' if before and not pcall(Survival.recordPersonTool,person,recipient,before,n) then Survival.count("physicalMeasurementErrors") end\n if stackBefore and not pcall(Survival.recordPersonStack,person,recipient,stackBefore,n) then Survival.count("physicalMeasurementErrors") end')
W.write_text(s)
for f in ('Person','CreatorBoard'):
 p=R/f'ServerStorage/HeelKawn/{f}.luau';s=p.read_text();s=s.replace("or kind=='physicalPersonToolObserved'", "or kind=='physicalPersonToolObserved' or kind=='physicalPersonStackObserved'") if f=='Person' else s.replace('or r.kind=="physicalPersonToolObserved"','or r.kind=="physicalPersonToolObserved" or r.kind=="physicalPersonStackObserved"').replace("or r.kind=='physicalPersonToolObserved'","or r.kind=='physicalPersonToolObserved' or r.kind=='physicalPersonStackObserved'")
 assert 'physicalPersonStackObserved' in s;p.write_text(s)
P=Path(__file__).parent
p=P/'project_reasoning.py';s=p.read_text();s=replace(s,"'physicalToolExhaustedObserved'}","'physicalToolExhaustedObserved','physicalPersonStackObserved'}")
marker="        elif kind=='physicalRepairObserved':"
code='''        elif kind=='physicalPersonStackObserved':
            item=d.get('item');direction=d.get('direction')
            if not name(item) or item.startswith(('tool:','rootball:')) or item=='carriedTorch' or not name(d.get('peer')) or d['peer']==p.get('identity') or direction not in ('give','receive'):continue
            if not all(quantity(d.get(k)) for k in ('requested','amount','carriedBefore','carriedAfter')) or not 0<d['amount']<=d['requested'] or type(d.get('pairedDelta')) is not int:continue
            delta=d['amount'] if direction=='give' else -d['amount']
            if d['carriedBefore']-d['carriedAfter']!=delta or d['pairedDelta']!=delta:continue
            row.update({k:d[k] for k in ('item','peer','direction','requested','amount','carriedBefore','carriedAfter','pairedDelta')});row.update(stage='person_stack_transfer',transferStatus='full_payload' if d['amount']==d['requested'] else 'partial_payload',basis='host-reported paired stack delta; not current peer stock, price, or future consent')
'''
s=replace(s,marker,code+marker);p.write_text(s)
p=P/'model_bridge.py';s=p.read_text();s=replace(s,'BUILD=25901','BUILD=260');s=replace(s,'Choose freely; survival needs may take precedence.','A measured stack gift is a historical transfer, not a price, current peer stock, or future consent. Choose freely; survival needs may take precedence.');p.write_text(s)
p=P/'launch_heelkawn.py';s=p.read_text().replace('HeelKawn_259L_Personal_Experience.rbxlx','HeelKawn_260_Transfer_Evidence.rbxlx').replace('HeelKawn_259_HTTPS_PRIVATE.rbxlx','HeelKawn_260_HTTPS_PRIVATE.rbxlx');p.write_text(s)
p=P/'test254.py';p.write_text(p.read_text().replace('HK259L-personal-experience','HK260-transfer-evidence'))
# Maintain duplicate source mirrors only where they matched the incoming source layout.
for target,source in [('CreatorBoard.luau','ServerStorage/HeelKawn/CreatorBoard.luau'),('host_candidate/CreatorBoard.luau','ServerStorage/HeelKawn/CreatorBoard.luau'),('host_candidate/HeelKawnWorld.luau','ServerScriptService/HeelKawnWorld.luau')]:
 (P/target).write_bytes((R/source).read_bytes())
