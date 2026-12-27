from pathlib import Path
P=Path(__file__).resolve().parent
S=P/'Complete_Embedded_Source'
def edit(path,changes):
 s=path.read_text()
 for old,new in changes:
  assert s.count(old)==1,(path.name,old[:100],s.count(old));s=s.replace(old,new,1)
 path.write_text(s)
edit(P/'model_bridge.py',[
 ('BUILD=244','BUILD=245'),
 ("variants=[('plain-letter',False,None,768,.65),('plain-letter-thinking',True,None,1536,.65)]","variants=[('plain-letter',False,None,1024,.65),('plain-letter-retry',False,None,2048,.65)]"),
 ("variants=[('action-schema-thinking',True,schema,1536,.2),('action-json',False,'json',1024,.2)]","variants=[('action-schema-fast',False,schema,512,.2),('action-json-retry',False,'json',1280,.2)]"),
 ("'terrainPreparation'}","'terrainPreparation','materialCosts'}"),
 ("'total_duration')}","'total_duration','load_duration','eval_duration','prompt_eval_duration')}"),
 ("            for key in ('pastRecordedObservations','pastIntentionsAndLetters','recordedOutcomes'):\n                prompt[key]=list(prompt[key])\n                while len(dump(prompt).encode())>12000 and prompt[key]:prompt[key].pop()", "            # Full packet remains in the ledger. Limit redundant historical prose in routine decisions.\n            limits={'pastRecordedObservations':2,'pastIntentionsAndLetters':1,'recordedOutcomes':2} if kind=='action' else {'pastRecordedObservations':3,'pastIntentionsAndLetters':1,'recordedOutcomes':2}\n            for key in ('pastRecordedObservations','pastIntentionsAndLetters','recordedOutcomes'):\n                prompt[key]=list(prompt[key])[:limits[key]]\n                while len(dump(prompt).encode())>7000 and prompt[key]:prompt[key].pop()"),
 ("A skill of zero is not proof an action is impossible.'","A skill of zero is not proof an action is impossible. Blockers describe earlier observations; compare their tick and exact materialCosts against current inventory. A prior shortage may already have changed. Do not treat a hypothesis as a verified defect.'"),
 ("        def work():\n            try:","        def work():\n            started=time.monotonic()\n            try:"),
 (" | {r.get('traceId')}"," | {r.get('traceId')} | {time.monotonic()-started:.1f}s"),
 ("print(kind,'unavailable:',self.last_error,flush=True)","print(kind,'unavailable:',self.last_error,f'| {time.monotonic()-started:.1f}s',flush=True)"),
 ])
edit(P/'GenesisBrain.luau',[
 ("local lastKind,lastRelease=nil,-100","local lastKind,lastRelease=nil,-100\nlocal demand=setmetatable({},{__mode='k'})\nlocal lastServed=nil\nB.stats={requested=0,received=0,applied=0,discarded=0,failed=0}\nfunction B.fairTurn(p,now)\n -- Only consider recent demand. Never block the simulation or wait for an absent resident.\n for other,at in pairs(demand) do\n  if now-at>5 or not other.alive or other.isPlayer then demand[other]=nil end\n end\n demand[p]=now\n if p==lastServed then for other,at in pairs(demand) do if other~=p and now-at<=5 then return false end end end\n return true\nend"),
 ("os.clock()-lastRelease>=10","os.clock()-lastRelease>=2"),
 ("busy=true;lastKind=kind;return true end","busy=true;lastKind=kind;B.stats.activeKind=kind;B.stats.activeSince=os.clock();return true end"),
 ("busy=false;lastRelease=os.clock() end","busy=false;lastRelease=os.clock();B.stats.activeKind=nil;B.stats.activeSince=nil end"),
 ("for i=1,150 do\n  task.wait(2)","for i=1,300 do\n  task.wait(1)"),
 ("receipt(p,{kind='applied',proposal=proposal,action=action,tick=tick});return true","receipt(p,{kind='applied',proposal=proposal,action=action,tick=tick});B.stats.applied=B.stats.applied+1;return true"),
 ("and B.modelChoice(options,focus) then return focus,proposal end\n end\n if not B.available('action') or now<nextRequest or (row and now-row.started<60) then return nil end","and B.modelChoice(options,focus) then return focus,proposal end\n  B.stats.discarded=B.stats.discarded+1\n end\n if row and now-row.started<45 then return nil end"),
 ("if #candidates<2 then return nil end\n local payload=","if #candidates<2 then return nil end\n if not B.fairTurn(p,now) or not B.available('action') or now<nextRequest then return nil end\n local payload="),
 ("if not B.reserve('action') then return nil end;nextRequest=now+30","if not B.reserve('action') then return nil end;nextRequest=now+3;lastServed=p;demand[p]=nil;B.stats.requested=B.stats.requested+1"),
 ("then row.focus=result.focus;row.proposal=result.proposal;row.completed=os.clock() end\n  B.release()","then row.focus=result.focus;row.proposal=result.proposal;row.completed=os.clock();B.stats.received=B.stats.received+1 else B.stats.failed=B.stats.failed+1 end\n  B.release()"),
 ])
edit(P/'CreatorBoard.luau',[
 ("personal=setmetatable({},{__mode='k'}),status=","personal=setmetatable({},{__mode='k'}),letterSignals=setmetatable({},{__mode='k'}),status="),
 ("local inventory={};local invKeys={}","local costs={}\n if B.costProvider then for kind in pairs(projects) do local cost=B.costProvider(kind);if type(cost)=='table' then costs[kind]=clean(cost,1) end end end\n local inventory={};local invKeys={}"),
 ("ownInventory=inventory,knownPlaces=known","ownInventory=inventory,materialCosts=costs,knownPlaces=known"),
 ("function B.choose(s,people,now,available)","function B.letterSignal(p)\n -- A changed blocker or project state may justify a fresh opportunity; no preselected content.\n local spark=p.spark or {};local rows={}\n for k,v in pairs(spark.projects or {}) do if type(v)=='table' then rows[#rows+1]=tostring(k)..':'..tostring(v.status)..':'..tostring(v.detail or '') end end\n for k,v in pairs(spark.blockedCapabilities or {}) do if type(v)=='table' then rows[#rows+1]='block:'..tostring(k)..':'..tostring(v.reason) end end\n table.sort(rows);return table.concat(rows,'|')\nend\nfunction B.choose(s,people,now,available)"),
 ("if eligible(p) and (not available or available(p)) and now>=(s.personal[p] or 0) then return p end","if eligible(p) and (not available or available(p)) then\n   local recent=s.letterSignals[p]\n   if now>=(s.personal[p] or 0) or (recent and now-recent.at>=60 and recent.value~=B.letterSignal(p)) then return p end\n  end"),
 ("s.personal[p]=now+120;s.readyAt=now+20;","s.personal[p]=now+240;s.letterSignals[p]={at=now,value=B.letterSignal(p)};s.readyAt=now+45;"),
 ])
edit(S/'ServerStorage/HeelKawn/Person.luau',[( '{"missing_material","insufficient resources"}', '{"missing_material","missing accessible "},{"missing_material","insufficient resources"}')])
W=S/'ServerScriptService/HeelKawnWorld.luau'
edit(W,[
 ('HK244-village-deliberation','HK245-continuity-focus'),
 ('HKDiag.creatorLetters = HKDiag.creatorBoard.new()','HKDiag.creatorLetters = HKDiag.creatorBoard.new()\nHKDiag.creatorBoard.costProvider=function(kind) local def=Construction.getComponentType(kind);return def and def.cost end'),
 ('if not f then return true end\n local site=p.homeSite or p.shelterSite;', '''if not f then return true end
 -- Historical saves classified "Missing accessible wood" as unclassified.
 -- Re-evaluate the actual material deficit, without bypassing placement or payment.
 local missing=type(f.reason)=="string" and f.reason:match("^Missing accessible ([%a_]+)$")
 if missing then
  local def=Construction.getComponentType(kind);local cost=def and def.cost and def.cost[missing]
  if type(cost)=="number" and (p.inventory[missing] or 0)>=cost then
   state.blockedCapabilities[kind]=nil;local q=state.projects[kind];if q then q.reconsideration={tick=simTick,reason="Carried material now meets the recorded shortage"} end
   Survival.count("materialBlockerReopened");return true
  end
  f.code="missing_material"
 end
 local site=p.homeSite or p.shelterSite;'''),
 ('if not Survival.stallTravelKinds or not Survival.stallTravelKinds[kind] then return end','if not Survival.stallTravelKinds or not Survival.stallTravelKinds[kind] then return end'),
 ('if travelled then m.stallSince=nil;m.stallAttempted=nil;return false end\n if moving then m.stallAttempted=true end','if travelled then m.stallSince=nil;m.stallAttempted=nil;return false end\n if moving then m.stallAttempted=true end\n -- A queued computational search is not physical evidence of a failed journey.\n if p.navigationState=="budget_wait" and p.navigation and p.navigation.awaitingStanding then m.stallSince=nil;return false end'),
 (' Survival.recordWorkOutcome(p,t.type,false,"journey")\n local state=p:sparkState();state.lastStallRecovery=', ' Survival.noteJourneyFailure(p,"Sustained stationary journey")\n Survival.recordWorkOutcome(p,t.type,false,"journey")\n local state=p:sparkState();state.lastStallRecovery='),
 (' if deferred then t.navigationDeferredTick=simTick; Survival.count("undertakingComputationalTimeouts") end\n p.task=nil; Survival.finishTaskTransition(p,t); Survival.routeStop(p); return true',' if deferred then t.navigationDeferredTick=simTick; Survival.count("undertakingComputationalTimeouts")\n else Survival.noteJourneyFailure(p,"Undertaking deadline elapsed: "..kind) end\n p.task=nil; Survival.finishTaskTransition(p,t); Survival.routeStop(p); return true'),
 (' or simTick-(p.taskStart or simTick)>100 then\n  if t.foodReserve or t.supplyReserve or t.storageSurvey then Survival.deferReserveFood(p,t) end\n  p.task=nil; Survival.routeStop(p); return',' or simTick-(p.taskStart or simTick)>100 then\n  if t.foodReserve or t.supplyReserve or t.storageSurvey then Survival.deferReserveFood(p,t) end\n  if simTick-(p.taskStart or simTick)>100 and not Survival.standingDeferred(p,t) then Survival.noteJourneyFailure(p,"Storage undertaking deadline elapsed") end\n  p.task=nil; Survival.routeStop(p); return'),
 ('or simTick-(person.taskStart or simTick)>100 then person.task=nil; return end\n  if Survival.approachFacility(person,t,c) then','or simTick-(person.taskStart or simTick)>100 then\n   if simTick-(person.taskStart or simTick)>100 and not Survival.standingDeferred(person,t) then Survival.noteJourneyFailure(person,"Shared storage undertaking deadline elapsed") end\n   person.task=nil;return end\n  if Survival.approachFacility(person,t,c) then'),
 ('local ok=Survival.chestTransfer(person,c.id,t.direction,t.item,amount,t.row,"group")\n   if ok then local amount=math.abs((person.inventory[t.item] or 0)-before); Survival.cwCredit(person,g,m,"storage_"..t.direction.."_"..t.item,amount); Survival.cwEvent(person,g,"storageTransfer",{componentId=c.id,direction=t.direction,item=t.item,amount=amount}) end','local ok,why=Survival.chestTransfer(person,c.id,t.direction,t.item,amount,t.row,"group")\n   if ok then local amount=math.abs((person.inventory[t.item] or 0)-before); Survival.cwCredit(person,g,m,"storage_"..t.direction.."_"..t.item,amount); Survival.cwEvent(person,g,"storageTransfer",{componentId=c.id,direction=t.direction,item=t.item,amount=amount});if person.journeyFailures then person.journeyFailures.cwStorage=nil end\n   else Survival.noteJourneyFailure(person,"Shared storage refused: "..tostring(why)) end'),
 ('if ok then\n  Survival.abilityResolved(p,"chest"); p:sparkState().storageId=c.id;', 'if ok then\n  if p.journeyFailures then p.journeyFailures.personalStorage=nil end\n  Survival.abilityResolved(p,"chest"); p:sparkState().storageId=c.id;'),
 ('if t.foodReserve or t.supplyReserve or t.storageSurvey then Survival.deferReserveFood(p,t) else Survival.abilityBlocked(p,"chest",tostring(why)) end','if t.foodReserve or t.supplyReserve or t.storageSurvey then Survival.deferReserveFood(p,t) else Survival.abilityBlocked(p,"chest",tostring(why));Survival.noteJourneyFailure(p,"Storage transfer refused: "..tostring(why)) end'),
 ('if Survival.groupChest(group,chest) and chest.progress>=1 and not Survival.facilityDeferred(person,chest) and Survival.chestCapacityBelieved(person,chest.id) then person.lastCapacityPlan=simTick;','if Survival.groupChest(group,chest) and chest.progress>=1 and not Survival.facilityDeferred(person,chest) and Survival.chestCapacityBelieved(person,chest.id) and (not person.stallRetry or (person.stallRetry.cwStorage or 0)<=simTick) then person.lastCapacityPlan=simTick;'),
 ('if d.type~="roam" and person.stallRetry and (person.stallRetry[d.type] or 0)>simTick then d.weight=0 end','if person.stallRetry and (person.stallRetry[d.type] or 0)>simTick then d.weight=0 end'),
 (' local count=0;for _ in pairs(s.mounts) do count+=1 end',' local count=0;for _ in pairs(s.mounts) do count+=1 end'),
 (' Workspace:SetAttribute("HeelKawnStalledJourneyRecoveries",Survival.counts.stalledJourneyReconsidered or 0)',' Workspace:SetAttribute("HeelKawnStalledJourneyRecoveries",Survival.counts.stalledJourneyReconsidered or 0)\n Workspace:SetAttribute("HeelKawnRepeatedJourneyRecoveries",Survival.counts.repeatedJourneyReconsidered or 0)\n Workspace:SetAttribute("HeelKawnMaterialBlockersReopened",Survival.counts.materialBlockerReopened or 0)'),
 ('  Survival.committedSpeed=speed\n  if speed<=0 then','''  Survival.committedSpeed=speed
  if HKDiag.enabled and os.clock()-(HKDiag.lastPulse or -100)>=1 then
   HKDiag.lastPulse=os.clock()
   Workspace:SetAttribute("HeelKawnSchedulerPulse",HKDiag.lastPulse)
   Workspace:SetAttribute("HeelKawnEffectiveSpeed",speed)
   Workspace:SetAttribute("HeelKawnRequestedSpeed",Config.TIME_SPEED)
   Workspace:SetAttribute("HeelKawnRuntimeStatus",Survival.clockFault and "Fault - paused" or HKDiag.residentError and "Resident fault - paused" or speed<=0 and "Paused" or speed<Config.TIME_SPEED and "Safety or mode speed restriction" or "Running")
   local gs=HKDiag.genesis.stats
   Workspace:SetAttribute("HeelKawnModelWork",gs.activeKind and (gs.activeKind.." "..math.floor(os.clock()-(gs.activeSince or os.clock())).."s") or "Ready")
   Workspace:SetAttribute("HeelKawnModelProposals",gs.received);Workspace:SetAttribute("HeelKawnModelApplied",gs.applied);Workspace:SetAttribute("HeelKawnModelDiscarded",gs.discarded);Workspace:SetAttribute("HeelKawnModelFailures",gs.failed)
  end
  if speed<=0 then'''),
 ])
# Source-only diagnostic widget; no controls or authority changed.
edit(S/'StarterPlayer/StarterPlayerScripts/HeelKawnObserver.luau',[
 ('local speedVal = makeRow("Speed:")','''local speedVal = makeRow("Speed:")
local runtimeVal = makeRow("Simulation:")
local modelVal = makeRow("Qwen:")
local proposalVal = makeRow("Applied / received:")
if game:GetService("RunService"):IsStudio() then task.spawn(function()
 local w=game:GetService("Workspace");local previous,lastChange=nil,os.clock()
 while runtimeVal.Parent do
  local pulse=w:GetAttribute("HeelKawnSchedulerPulse");local status=w:GetAttribute("HeelKawnRuntimeStatus") or "Starting"
  if pulse~=previous then previous=pulse;lastChange=os.clock() end
  local startup=w:GetAttribute("HeelKawnStartup") or ""
  if startup:find("error",1,true) then status="Fault - paused" elseif pulse and os.clock()-lastChange>5 then status="No scheduler pulse" end
  runtimeVal.Text=status;modelVal.Text=w:GetAttribute("HeelKawnModelWork") or "Not connected"
  proposalVal.Text=tostring(w:GetAttribute("HeelKawnModelApplied") or 0).." / "..tostring(w:GetAttribute("HeelKawnModelProposals") or 0)
  task.wait(1)
 end
end) end'''),
 ])
edit(P/'launch_heelkawn.py', [('HeelKawn_244_Village_Deliberation.rbxlx','HeelKawn_245_Continuity_Focus.rbxlx'),('HeelKawn_244_HTTPS_PRIVATE.rbxlx','HeelKawn_245_HTTPS_PRIVATE.rbxlx')])
