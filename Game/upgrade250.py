from pathlib import Path
P=Path(__file__).resolve().parent
R=P/'Complete_Embedded_Source'
W=R/'ServerScriptService/HeelKawnWorld.luau'; C=R/'ServerStorage/HeelKawn/Construction.luau'; U=R/'StarterPlayer/StarterPlayerScripts/CreatorBoardUI.luau'
def replace(p,a,b):
 s=p.read_text();assert s.count(a)==1,(p,a[:100],s.count(a));p.write_text(s.replace(a,b))
# Read-only audit, using actual authoritative records and actual narrow-phase test.
replace(C,'function Construction.getAllComponents()', '''-- HK250: on-demand audit only. Does not repair, remove, debit or alter records.
function Construction.floorIntegrityAudit()
 local rows={};local out={floorCount=0,missingIndex=0,overlapPairs=0,pairs={},indexExamples={},limit=24}
 for id,r in pairs(components) do if isFloor(r.type) then rows[#rows+1]=r end end
 table.sort(rows,function(a,b)return a.id<b.id end);out.floorCount=#rows
 for i,a in ipairs(rows) do
  local ab=aabb(a);local indexed=localRecords(ab,0)
  if indexed[a.id]~=a then out.missingIndex=out.missingIndex+1;if #out.indexExamples<out.limit then out.indexExamples[#out.indexExamples+1]=a.id end end
  for j=i+1,#rows do
   local b=rows[j];local bb=aabb(b)
   if boxesOverlap(ab,bb,OVERLAP_TOLERANCE) then
    out.overlapPairs=out.overlapPairs+1
    if #out.pairs<out.limit then out.pairs[#out.pairs+1]={a=a.id,b=b.id,aType=a.type,bType=b.type,aProgress=a.progress,bProgress=b.progress,dx=math.abs(a.position.X-b.position.X),dy=math.abs(a.position.Y-b.position.Y),dz=math.abs(a.position.Z-b.position.Z),indexedTogether=indexed[b.id]==b} end
   end
  end
 end
 out.omittedPairs=out.overlapPairs-#out.pairs;out.omittedIndex=out.missingIndex-#out.indexExamples
 return out
end
function Construction.getAllComponents()''')
# Compact shadow summary included in regular report, not large ledger. Separate read-only evidence probe.
replace(W,'version = "HK248-stage1-shadow"','version = "HK250-evidence-integration"')
replace(W,'function HKDiag.settlementReport()','''function HKDiag.integrationEvidence250()
 local s=HKDiag.genesis.shadowReport(false)
 local out={schema="heelkawn.integration.evidence/1",build=HKDiag.version,tick=simTick,seed=WorldGeo.getSeed(),shadow={enabled=s.enabled,retained=s.retained,capacity=s.capacity,errors=s.errors,counts=s.counts,latencySamples=s.latencySamples,requestRoundTripP50=s.requestRoundTripP50,requestRoundTripP95=s.requestRoundTripP95,activeCount=#s.active,callMs=s.callMs},actors={},floorAudit=Construction.floorIntegrityAudit(),save=WorldSave.getSaveInfo()}
 for _,p in ipairs(people) do if p.alive then
  local t=p.task;local m=p.motionSample;local q=p.spark and p.spark.projects and p.spark.projects.shelter
  local motion=m and m.task==t and {stationary=m.stationary,travel=m.travelTicks,stationaryTravel=m.stalledTravelTicks,wait=m.routeWaitTicks} or nil
  out.actors[#out.actors+1]={id=p.identityKey or p.name,controlled=p.isPlayer and not p.observerMode or false,task=t and t.type or "none",taskAge=t and simTick-(p.taskStart or simTick) or 0,navigation=p.navigationState,blocker=p.navigation and p.navigation.blocker,motion=motion,construction=q and {status=q.status,detail=q.detail,failures=q.failures},needs={hunger=p.needs.hunger,energy=p.needs.energy,warmth=p.needs.warmth}}
 end end
 return out
end
if HKDiag.enabled then
 pcall(function()
  local export=Instance.new("BindableFunction");export.Name="HeelKawnIntegrationEvidence250";export.OnInvoke=HKDiag.integrationEvidence250;export.Parent=ServerStorage
 end)
end
function HKDiag.settlementReport()''')
replace(W,' report.supplyYard={site=HKDiag.supplyYard',''' -- Compact, bounded evidence accompanies the usual report; no separate shadow command needed for counts.
 if HKDiag.enabled then
  local ok,e=pcall(HKDiag.integrationEvidence250)
  if ok then report.integration={schema=e.schema,shadow=e.shadow,floorAudit={floorCount=e.floorAudit.floorCount,overlapPairs=e.floorAudit.overlapPairs,missingIndex=e.floorAudit.missingIndex},note="Detailed pairs and actor motion: HeelKawnIntegrationEvidence250"}
  else report.integration={error=tostring(e):sub(1,240)} end
 end
 report.supplyYard={site=HKDiag.supplyYard''')
# Reader shows exact material counts and need interpretation, preserves raw evidence.
replace(U,"'HK249-compact-reader'","'HK250-evidence-reader'")
replace(U,'local function show(r)', '''local function evidenceSummary(e)
 if type(e)~='table' then return 'Recorded facts unavailable.' end
 local lines={'RECORDED FACTS (at observation tick; not live)'}
 local inv=e.ownInventory or {};local needs=e.needs or {}
 local function qty(v) return type(v)=='number' and tostring(v) or 'not recorded' end
 local function pct(v) return type(v)=='number' and tostring(math.floor(v*100+.5))..'%' or 'not recorded' end
 lines[#lines+1]='Food fullness '..pct(needs.hunger)..' | Energy '..pct(needs.energy)..' | Warmth '..pct(needs.warmth)
 lines[#lines+1]='Wood '..qty(inv.wood)..' | Stone '..qty(inv.stone)..' | Fiber '..qty(inv.fiber)..' | Food '..qty(inv.food)..' | Berries '..qty(inv.berries)
 local costs=e.materialCosts or {};local kinds={};for k in pairs(costs) do kinds[#kinds+1]=k end;table.sort(kinds)
 for _,k in ipairs(kinds) do
  local cost=costs[k];local parts={};local keys={};for resource in pairs(cost) do keys[#keys+1]=resource end;table.sort(keys)
  for _,resource in ipairs(keys) do parts[#parts+1]=resource..' '..qty(inv[resource])..' / '..qty(cost[resource]) end
  if #parts>0 then lines[#lines+1]=k..': '..table.concat(parts,', ') end
 end
 lines[#lines+1]='Carried inventory / recipe cost only; shared supplies, kits, site and access are separate.'
 local m=e.movement or {};if m.state or m.blocker then lines[#lines+1]='Movement: '..tostring(m.state or 'not recorded')..(m.blocker and (' — '..m.blocker) or '') end
 return table.concat(lines,'\\n')
end
local function show(r)''')
replace(U,"if showEvidence then local ok,evidence=pcall(function() return game:GetService('HttpService'):JSONEncode(r.evidence) end);body.Text=body.Text..'\\n\\n--- Recorded input (not part of the letter) ---", "if showEvidence then local ok,evidence=pcall(function() return game:GetService('HttpService'):JSONEncode(r.evidence) end);body.Text=body.Text..'\\n\\n'..evidenceSummary(r.evidence)..'\\n\\n--- Recorded input (not part of the letter) ---")
replace(U,"Latest report; earlier evidence in All reports.","Model advice — not verified. Earlier reports in All reports.")
replace(U,"math.max(52,c.TextSize*3+8)","math.max(46,c.TextSize*2+12)")
replace(U,"w=math.min(760,v.X*.64);h=math.min(520,v.Y*.64)","w=math.min(720,v.X*.60);h=math.min(480,v.Y*.60)")
(P/'CreatorBoardUI.luau').write_text(U.read_text())
