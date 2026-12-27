-- Board sites are derived from completed geometry, never an elapsed-time spawn.
function HKDiag.boardCandidates()
 local candidates,seen={},{}
 local function add(v,c,kind,side,order)
  if c and c.progress>=1 and c.incarnation and not seen[tostring(v)..':'..c.id] then
   seen[tostring(v)..':'..c.id]=true;candidates[#candidates+1]={village=tostring(v),id=c.id,incarnation=c.incarnation,kind=kind,side=side,order=order or c.createdAtTick or 0}
  end
 end
 local function site(v,s)
  if not s or HKDiag.creatorLetters.mounts[tostring(v)] or type(s.x)~='number' or type(s.z)~='number' or type(s.hx)~='number' or type(s.hz)~='number' then return end
  local key=tostring(v)..':'..s.x..':'..s.z..':'..s.hx..':'..s.hz..':'..tostring(s.wallScale)
  if seen[key] then return end;seen[key]=true
  local ok,ev=pcall(ConstructionMind.evaluateSite,s)
  if not ok then return end
  -- A completed enclosed building, not a single wall, foundation, or roof.
  if not ConstructionMind.isUsable(ev) or ev.coverage<.95 or ev.floor<.95 or ev.walls<.95 or (ev.doorCount or 0)<1 then return end
  local rows=Construction.getNearXZ(s.x,s.z,s.hx+s.hz+2);local latest=0
  for _,c in ipairs(rows) do if c.progress>=1 and math.abs(c.position.X-s.x)<=s.hx+.6 and math.abs(c.position.Z-s.z)<=s.hz+.6 then latest=math.max(latest,c.createdAtTick or 0) end end
  for _,c in ipairs(rows) do
   if c.progress>=1 and (c.type=='full_wall' or c.type=='grand_wall' or c.type=='tall_wall' or c.type=='wooden_wall') and math.abs(c.position.X-s.x)<=s.hx+.6 and math.abs(c.position.Z-s.z)<=s.hz+.6 then
    local theta=math.rad(c.rotationY or 0);local dx,dz=c.position.X-s.x,c.position.Z-s.z;local normal=dx*math.sin(theta)+dz*math.cos(theta)
    if math.abs(normal)>=math.abs(math.sin(theta))*s.hx+math.abs(math.cos(theta))*s.hz-.65 then add(v,c,'wall',normal>=0 and 1 or -1,latest) end
   end
  end
 end
 -- Restore the saved placement only on its original, still completed component.
 for v,r in pairs(HKDiag.creatorLetters.mountRefs) do
  local c=Construction.getComponent(r.id)
  if c and c.incarnation==r.incarnation and r.kind then add(v,c,r.kind,r.side,0) end
 end
 for _,p in ipairs(people) do if p.alive then local v=HKDiag.creatorBoard.village(p);site(v,p.homeSite);site(v,p.shelterSite) end end
 for _,g in ipairs(Survival.commonwealth and Survival.commonwealth.groups or {}) do if g.project then site(g.settlement or 'founding',g.project.site) end end
 if not HKDiag.creatorLetters.mounts.founding then
  -- The supply shed is a completed constructed facility, not initial scenery.
  for _,c in ipairs(Construction.getByType('stockpile_shed')) do add('founding',c,'stockpile_shed',1) end
  local q=Survival.workshop
  if q then local _,_,status=Survival.workshopState(q);if status=='complete' then
   local newest=0;local walls={};for i=1,#q.rows do local c=Survival.workshopRecord(q,i);if c then newest=math.max(newest,c.createdAtTick or 0);if c.type=='full_wall' or c.type=='grand_wall' then walls[#walls+1]=c end end end
   for _,c in ipairs(walls) do add('founding',c,'wall',-1,newest) end
  end end
 end
 -- Manually built single-bay rooms may not have a resident's shelter plan.
 -- The same geometry validator is used; no completion inferred from a floor alone.
 local floors={};for _,kind in ipairs({'wide_floor','wide_foundation','wide_stone_foundation','grand_floor','grand_foundation','grand_stone_foundation'}) do
  for _,c in ipairs(Construction.getByType(kind)) do if c.progress>=1 then
   local v=tostring(c.payment and c.payment.settlement or 'founding')
   if not HKDiag.creatorLetters.mounts[v] then floors[#floors+1]={c=c,v=v} end
  end end
 end
 table.sort(floors,function(a,b)return a.c.id<b.c.id end)
 if #floors>0 then
  local start=HKDiag.creatorLetters.floorScan or 0
  for i=1,math.min(16,#floors) do
   local row=floors[(start+i-1)%#floors+1];local c=row.c;local grid=c.type:sub(1,6)=='grand_' and 16 or 8
   local s={x=c.position.X,z=c.position.Z,hx=grid/2,hz=grid/2,grid=grid,neededArea=grid*grid}
   site(row.v,s);if grid==8 then local tall=table.clone(s);tall.wallScale='tall';site(row.v,tall) end
  end
  HKDiag.creatorLetters.floorScan=(start+math.min(16,#floors))%#floors
 end
 return candidates
end
function HKDiag.boardStep()
 local b,s=HKDiag.creatorBoard,HKDiag.creatorLetters
 if not b.enabled() then return end
 -- Reconcile first so destroyed host parts cannot keep a village writing.
 b.mountPlan(s,{},Construction,function()end)
 local revision=Construction.geometryRevision()
 if s.scanRevision~=revision or simTick%100==0 or not s.scanned then
  b.mountPlan(s,HKDiag.boardCandidates(),Construction,function(host,c)
   return b.mountVisual(host,c,function(player,v)
    if b.enabled() and player==Players:GetPlayers()[1] and b.mountLive(s,v,Construction) then civDataEvent:FireClient(player,{type='creatorBoardOpen',village=v}) end
   end)
  end)
  s.scanRevision=revision;s.scanned=true
 end
 local count=0;for _ in pairs(s.mounts) do count+=1 end
 Workspace:SetAttribute('HeelKawnCreatorBoardCount',count)
 Workspace:SetAttribute('HeelKawnCreatorBoardFoundingReady',b.mountLive(s,'founding',Construction))
 if count==0 then s.status='Waiting for the first completed village building';return end
 if s.status=='Waiting for the first completed village building' then s.status='Mounted; awaiting local intelligence' end
 local available=function(p) return b.mountLive(s,b.village(p),Construction) end
 b.step(s,people,simTick,HKDiag.genesis,currentWeather,available)
end
