-- Public memories refer to stable identities. Physical tools remain in the estate
-- until the existing transfer operation has accepted that exact artifact.
local K={}
local t,l,api,state
local v,cf,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local skills={Farmer="foraging",Miner="tooling",Woodcutter="woodcutting",Trader="trading",Builder="building"}
local practice={chop="Woodcutter",mine="Miner",forage="Farmer",gardenTend="Farmer",deliver="Trader",construct="Builder",workshopBuild="Builder",guildOrder="Builder",benchCraft="Miner"}
local function root(p)return p and p.alive and p.model and p.model.PrimaryPart end
local function station(i)return t.state.works[i] end
local function job(i,kind,at,tick)return {type="villageDuty",duty=kind,target=at,deadline=tick+155,home=i} end
local function stone(r,old)
 local m=old or t.part(t.root,"Grave_"..r.name,cf(r.position.x,r.position.y-2.2,r.position.z),v(1.7,1.62,.64),t.slate,Enum.Material.Slate)
 m.CanQuery=false;m.CanTouch=false
 t.part(m,"Crown",m.CFrame*cf(0,.85,0),v(1.9,.22,.8),t.wood)
 local g=Instance.new("BillboardGui");g.Size=UDim2.fromOffset(205,44);g.StudsOffset=v(0,1.84,0);g.MaxDistance=24;g.Adornee=m;g.Parent=m
 local name=Instance.new("TextLabel");name.Size=UDim2.fromScale(1,1);name.BackgroundTransparency=1;name.Font=Enum.Font.Garamond
 name.TextSize=18;name.TextStrokeTransparency=.4;name.TextColor3=rgb(237,215,166);name.Text=r.name.."\n"..(r.profession or "Remembered");name.Parent=g
 for j=-1,1 do t.part(m,"Heather",m.CFrame*cf(j*.5,-.4,.53),v(.29,.56,.27),rgb(156,111+j*16,152),Enum.Material.Grass) end
end
function K.init(town,life,bridge,s,tick)
 t,l,api,state=town,life,bridge,s
 state.heirlooms=state.heirlooms or {}
 for _,r in pairs(api.graves()) do stone(r) end
end
function K.death(p,r,original,tick)
 if not r then return end
 stone(r,original)
 local i=t.index(p);local h=station(i)
 h.loss="We lost "..l.name(p).." recently.";h.lossAt=tick
 local line=l.name(p).." died. The family laid a stone where they fell."
 for j,tool in ipairs(r.inventory.tools or {}) do
  if tool.id then
   local q=state.heirlooms[tool.id] or {title=l.name(p).."'s "..tool.type,first=p.identityKey,passed=0}
   state.heirlooms[tool.id]=q;q.at=r.key
   if j==1 then line=line.." "..q.title.." lies with the estate." end
  end
 end
 l.note(i,line)
end
function K.inherited(p,item,tick)
 if not item.artifact then return end
 local q=state.heirlooms[item.artifact.id]
 if not q then return end
 q.passed=q.passed+1;q.at=p.identityKey
 local h=station(t.index(p))
 h.inherited=l.name(p).." took up "..q.title.." at the grave. It has passed through "..(q.passed+1).." hands."
 l.note(t.index(p),h.inherited);p:addMemory(tick,h.inherited)
end
function K.visit(p,i,tick)
 local f=p.familyLife
 if not f or p.isChild or tick<(f.graveReturn or 0) then return end
 f.visited=f.visited or {}
 for _,id in ipairs(f.parents or {}) do
  local r=api.graves()[id]
  if r and (not f.visited[id] or (#(r.inventory.tools or {})>0 and p:slotsUsed()<p:slotCapacity())) then
   local q=job(i,"remember",v(r.position.x,r.position.y,r.position.z),tick)
   q.estate=id;f.graveReturn=tick+210;return q
  end
 end
end
local function school(p,i,tick)
 if not p.isChild or not root(p) or (p.ageYears or 0)<3 or not p.familyLife then return end
 local f=p.familyLife
 if tick<(f.lessonAt or 0) then return end
 local tutor,role,best
 for _,adult in ipairs(t.R.census(i)) do
  local skill=skills[adult.profession]
  if root(adult) and skill and ((f.lessons or {})[adult.profession] or 0)<6 and not adult.isChild and not adult.councilDuty and api.visible(p,adult,19) then
   local value=(adult.skills[skill] or 0)+1-((f.lessons or {})[adult.profession] or 0)*4
   for _,id in ipairs(f.parents or {}) do if id==adult.identityKey then value=value+12 end end
   if f.mentor==adult.identityKey then value=value+8 end
   if not best or value>best then best,tutor,role=value,adult,adult.profession end
  end
 end
 if not tutor then return end
 if (f.lessons and f.lessons[role] or 0)>=6 then return end
 f.lessonAt=tick+210;f.mentor=tutor.identityKey;f.guide=l.name(tutor)
 f.lessons=f.lessons or {};local n=(f.lessons[role] or 0)+1;f.lessons[role]=n
 local extra=l.guild.teacher(i,tutor,tick)
 p:gainSkill(skills[role],2+extra)
 f.instructors=f.instructors or {};f.instructors[role]=l.name(tutor)
 if n==1 or n==4 then
  local h=station(i)
  h.taught=l.name(tutor).." showed "..l.name(p).." how to work as a "..role:lower().."."
  p:addMemory(tick,h.taught);l.note(i,h.taught)
 end
end
function K.grown(p,tick)
 local f=p.familyLife
 if not f or not f.lessons or f.graduated or p.isChild then return end
 local best,score
 for role,n in pairs(f.lessons) do
  local merit=n+(p.skills[skills[role]] or 0)*.25
  if n>=3 and (not score or merit>score) then best,score=role,merit end
 end
 if best then
  p.profession=best;f.graduated=true
  f.practice=f.practice or {};f.practice[best]=math.max(f.practice[best] or 0,4)
  p.model:SetAttribute("HeelKawnLifeStage",nil)
  local news=l.name(p).." took up the "..best:lower().."'s trade after studying with "..(f.instructors and f.instructors[best] or f.guide or "a neighbour").."."
  l.note(t.index(p),news);p:addMemory(tick,news)
 end
end
local function elect(i,tick)
 local h=station(i)
 local voters={}
 for _,p in ipairs(t.R.census(i)) do
  if p.alive and not p.isChild and (not p.soul or p.soul.adult) then voters[#voters+1]=p end
 end
 if #voters==0 then return end
 local votes={}
 for _,voter in ipairs(voters) do
  local nominee,highest
  for _,candidate in ipairs(voters) do
   local role=candidate.profession or candidate.soul and candidate.soul.role
   local trait=type(candidate.personality)=="table" and candidate.personality.community
   local score=type(trait)=="number" and trait or .5
   if voter~=candidate then score=score+.6 end
   if candidate.identityKey==h.leader then score=score+(h.confidence or 0) end
   if candidate.clanRole=="leader" then score=score+.65 end
   if role and voter.profession==role then score=score+.45 end
   if (role=="Farmer" and h.policy=="Fields") or (role=="Builder" and h.policy=="Homes") or (role=="Miner" and h.policy=="Works") then score=score+.7 end
   if not highest or score>highest then highest,nominee=score,candidate end
  end
  votes[nominee]=(votes[nominee] or 0)+1
 end
 local winner
 for _,p in ipairs(voters) do if votes[p] and (not winner or votes[p]>votes[winner]) then winner=p end end
 if h.leader~=winner.identityKey then
  h.leader=winner.identityKey;h.speaker=l.name(winner);h.confidence=0
  l.note(i,h.speaker.." was chosen to hold the village seal by "..votes[winner].." of "..#voters.." votes.")
 end
 h.election=tick+1800
end
local function awakening(p,i,tick)
 local g=p.heritage;local h=station(i);local body=root(p)
 if not g or not g.awake or not body or p.isChild then return end
 if g.recordedGift~=g.awake then
  g.recordedGift=g.awake
  h.awakening=l.name(p).." awakened "..g.awake.." through work in several trades."
  l.note(i,h.awakening);p:addMemory(tick,h.awakening)
 end
 if g.awake=="Moonwell" and h.well and h.well.stage==3 and (h.well.water or 0)<7 and (g.drawAt or 0)<tick
  and (body.Position-l.site(i,"well")).Magnitude<13 and p.needs.energy>.66 then
  local extra=(g.strength or 0)>=3 and 4 or 2
  h.well.water=math.min(16,h.well.water+extra);p.needs.energy=p.needs.energy-.04
  g.drawAt=tick+430
  l.note(i,l.name(p).." drew water from a deep seam to keep the beds growing.")
 end
end
function K.publish(i,j)
 local a,b=station(i),station(j)
 if a.discovery and not b.discovery and not b.pattern and j<4 then
  b.pattern=t.title(i);l.note(j,"The keepers received a sketch of "..t.title(i).."'s counterweight. It still needs a trial here.")
 end
end
function K.enterprise(p,i,tick,experiment,pressOnly)
 local h=station(i);local r=h.mill
 if not experiment and r and r.stage==3 and (p.inventory.berries or 0)>=5 and tick>=(r.next or 0) and t.R.towns[i].pool.food<58 then
  r.next=tick+90
  return job(i,"press",l.site(i,"mill")+v(0,3,6),tick)
 end
 if pressOnly then return end
 if ((h.research or 0)>=2 or h.pattern) and not h.discovery and tick>=(h.experiment or 0) and (p.inventory.wood or 0)>=2 and (p.inventory.stone or 0)>=1 then
  local c=t.bench(i)
  if c then
   local q=job(i,"experiment",c.position,tick)
   q.componentId=c.id;q.componentIncarnation=c.incarnation;h.experiment=tick+220
   return q
  end
 end
end
function K.arrive(p,q,tick)
 local i=q.home;local h=station(i)
 if q.duty=="remember" then
  local r=api.graves()[q.estate];if not r then return end
  if api.estateContact(p,r) then
   p.familyLife.visited[q.estate]=true
   p:addMemory(tick,"Stopped to remember "..r.name..".");l.note(i,l.name(p).." visited "..r.name.."'s grave.")
   api.claim(p,r)
  end
 elseif q.duty=="press" then
  local pool=t.R.towns[i].pool;local r=h.mill
  if not r or r.stage~=3 or pool.food>57 or (p.inventory.berries or 0)<3 then return end
  local n=h.discovery and 3 or 2
  p.inventory.berries=p.inventory.berries-3;pool.food=pool.food+n;r.used=(r.used or 0)+1
  if h.business and r.used%4==0 and h.business.dividend<24 then pool.food=pool.food-1;h.business.dividend=h.business.dividend+1 end
  t.steward.advance(i,"press",tick,p.identityKey)
  l.note(i,l.name(p).." pressed three berries into "..n.." portions at the mill.")
 elseif q.duty=="experiment" then
  local c=t.bench(i);if not c or c.incarnation~=q.componentIncarnation or h.discovery or (p.inventory.wood or 0)<2 or (p.inventory.stone or 0)<1 then return end
  p.inventory.wood=p.inventory.wood-2;p.inventory.stone=p.inventory.stone-1
  local trials=(h.trialsMade or 0)+1;h.trialsMade=trials
  l.guild.record(i,p,"Inventor",tick)
  t.steward.advance(i,"experiment",tick,p.identityKey)
  local skill=(p.skills.tooling or 0)+(p.skills.building or 0)
  local forge=p.heritage and p.heritage.awake=="Sunforge" and p.needs.energy>.63
  local finding=(h.pattern and 2 or 0)+(forge and 2 or 0)+math.min(skill*.2,1.8)
  if forge then p.needs.energy=p.needs.energy-.05 end
  if trials+finding>=3 then
   h.discovery=l.name(p)..(forge and " heated the fittings with Sunforge and" or "").." fitted a stone counterweight to the press. The mill now recovers an extra portion."
   l.note(i,h.discovery);p:gainSkill("tooling",2)
  else l.note(i,l.name(p).." tried a heavier press frame. It buckled under the weight.") end
 end
end
function K.cycle(i,tick,season,year)
 local h=station(i)
 if not h.leader or tick>=(h.election or 0) or (h.confidence or 0)<=-2 then elect(i,tick);if (h.confidence or 0)<=-2 then h.confidence=0 end end
 if h.lossAt and tick-h.lossAt>1800 then h.loss=nil end
 if i==4 then return end
 local residents=t.R.census(i)
 for _,p in ipairs(residents) do
  school(p,i,tick)
  awakening(p,i,tick)
  if not p.isChild and root(p) then K.grown(p,tick) end
 end
end
function K.page(i,lines)
 local h=station(i)
 for _,k in ipairs({"inherited","taught","lastMeal","discovery","lastGuard","awakening","outpostNote","birth"}) do if h[k] then table.insert(lines,h[k]) end end
end
return K
