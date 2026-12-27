-- Mandates influence feasible work. Only completed actions earn credit.
local S={}
local Art=require(script.Parent.VillageArt)
local t,units,parts
local lamps={}
local function setLamp(light,hour)
 local p=light.Parent
 if not p then lamps[light]=nil;return end
 local night=hour<6.4 or hour>=18.25
 if lamps[light]==night then return end
 lamps[light]=night
 light.Enabled=night
 p.Material=night and Enum.Material.Neon or Enum.Material.SmoothPlastic
 p.Color=night and Color3.fromRGB(216,154,83) or Color3.fromRGB(165,120,68)
end
function S.lamp(l)
 setLamp(l,workspace:GetAttribute("HeelKawnVisualClock") or 12)
end
local rgb,cf,v=Color3.fromRGB,CFrame.new,Vector3.new
local priorities={press="Works",inspectBench="Works",depot="Works",experiment="Works",supplies="Works",well="Works",mill="Works",packTrade="Works",restoreBench="Works",sown="Fields",reaped="Fields",bundle="Works",guildOrder="Works",workshopBuild="Works",garden_bed="Fields",gardenTend="Fields",tendGarden="Fields",plantTerrace="Fields",House="Homes",shelter="Homes",raiseHome="Homes",settleHome="Homes",bed="Homes",chest="Homes",hearth="Works",construct="Homes",Workshop="Works",workbench="Works",quarrySalt="Works",tradeSalt="Works",openSchool="Works",benchCraft="Works",repairTool="Works",repair="Repairs",mine="Works",chop="Works"}
for k in pairs(require(script.Parent.Guilds).jobs) do priorities[k]="Works" end
local function active(a,tick)
 return a and (a.at or 0)<=tick and tick<=(a.expires or -1) and (not a.action or (a.completed or 0)<1)
end
local function order(i,tick)
 local h=t.state.works[i]
 if active(h.compact,tick) then return h.compact end
 if active(h.directive,tick) then return h.directive end
end
function S.job(i,tick,action)
 local h=t.state.works[i]
 if active(h.compact,tick) and h.compact.action==action then return h.compact end
 if active(h.directive,tick) and h.directive.action==action then return h.directive end
end
function S.advance(i,what,tick,who,partner,trace)
 if not t then return end
 if (what=="bundle" or what=="benchCraft") and i<4 then
  local h=t.state.works[i];h.research=math.min(5,(h.research or 0)+1)
 end
 if t.life and t.state.villageLife and who and i<=4 then
  local why=({House="finished a furnished home",Workshop="opened a shared workshop",garden_bed="made a new growing bed",reaped="brought in three berries",sown="sowed a berry bed",repair="repaired a damaged structure",bundle="made a repair kit",raiseHome="completed a family chamber",openSchool="opened a school",plantTerrace="cut a new terrace",tendGarden="returned with food from the terraces",tradeSalt="brought home provisions in exchange for salt"})[what]
  if why then
   for _,resident in ipairs(t.R.census(i)) do
    if resident.identityKey==who then
     local orderNow=S.job(i,tick,what)
     local intent=orderNow and (" for "..(orderNow.source==5 and "the High Council" or "the village council")) or ""
     t.life.note(i,t.life.name(resident).." "..why..intent..".");break
    end
   end
  end
 end
 if t.mind then t.mind.advance(t,i,priorities[what],tick,who,what,partner,trace) end
 local function credit(a)
  if active(a,tick) and (not trace or a.trace==trace) and tick>(a.at or 0) and a.kind==priorities[what] and (not a.action or a.action==what and (not a.partner or a.partner==partner) and a.home==i and (not a.forResident or a.forResident==who)) then
   a.completed=(a.completed or 0)+1;a.last=tick;a.activity=what;a.by=who
   return true
  end
 end
 local h=t.state.works[i]
 credit(h.directive)
 if credit(h.compact) then
  local high=t.state.works[5].directive
  if high and high.trace==h.compact.trace then credit(high) end
 end
end
local stockActions={chop="wood",mine="stone",forage="food"}
function S.bias(p,choices,tick,season,policy)
 if not t or not p or p.isPlayer then return end
 local i=p.soul and 4 or t.index(p)
 local a=order(i,tick)
 local plan=t.life and t.life.supplyPlan and t.life.supplyPlan(i,tick)
 local food,residents
 if policy and (season=="Autumn" or season=="Winter") then local pool=i<4 and t.R.towns[i].pool or t.D.state;food=pool.food or 0;residents=#t.R.census(i) end
 for _,o in ipairs(choices) do
  local kind=o.intentKind or o.kind or o.type
  -- Influence only choices that the resident can already execute.
  if plan and (o.weight or 0)>0 then
   local key=stockActions[o.type]
   if key and plan[key.."Gap"]>0 and (key=="food" or not plan.carried or (plan.carrier and plan.carrier==p.identityKey)) then
    local assigned=plan[o.type]
    o.weight*=1+1/(1+assigned)
   elseif o.type=="deliver" and p.inventory then
    if (not plan.carried and ((plan.woodGap>0 and (p.inventory.wood or 0)>0) or (plan.stoneGap>0 and (p.inventory.stone or 0)>0)))
     or (plan.foodGap>0 and (p.inventory.berries or 0)>0) then o.weight*=1.8 end
   end
  end
  local family=priorities[kind] or priorities[o.type]
  if family and (o.weight or 0)>0 then
   local boost=1
   if family=="Homes" and not p.homeSite and not p.soul then boost=1.75 end
   if family=="Fields" and not o.gardenMode then boost=p.profession=="Farmer" and 2.35 or 1.6 end
   if a and not o.gardenMode then
    if a.action==o.type or (a.action=="Workshop" and o.type=="workshopBuild") or (a.action=="bundle" and o.type=="guildOrder") then boost*=3.2
    elseif a.kind==family and (not a.action or family=="Fields" or family=="Homes") then boost*=2.6 end
   end
   if food~=nil then boost*=policy.seasonWeight(season,family,food,residents) end
   o.weight*=boost
  end
 end
end
-- R6 clothing follows the actual limbs, including seated and mounted poses.
local dyes={
 {rgb(42,83,68),rgb(143,94,49),rgb(189,153,83),rgb(50,56,48)},
 {rgb(125,47,37),rgb(57,60,68),rgb(194,130,70),rgb(51,43,42)},
 {rgb(37,66,105),rgb(64,111,132),rgb(202,202,177),rgb(36,48,65)}
}
local function dress(p)
 if not p.alive or p.isPlayer or p.soul or not p.model then return end
 local body=p.model;local tor=body:FindFirstChild("Torso")
 if not tor then return end
 local i=t.index(p);local d=dyes[i];if not d then return end
 local tag=t.key(i).."/"..tostring(p.profession).."/"..tostring(p.isChild).."/"..tostring(p.isElder)
 local old=body:FindFirstChild("House colours")
 if old then if old:GetAttribute("Tailoring")==tag then return end;old:Destroy() end
 local wear=t.makeModel(body,"House colours");wear:SetAttribute("Tailoring",tag)
 local f=tor.Size.Y*.5
 local cloth,steel,hide=Enum.Material.Fabric,Enum.Material.Metal,Enum.Material.SmoothPlastic
 local function fit(b,n,x,y,z,a,h,w,c,m,roll)
  local part=t.part(wear,n,b.CFrame*cf(x*f,y*f,z*f)*CFrame.Angles(0,0,roll or 0),v(a*f,h*f,w*f),c,m)
  part.Massless=true;part.CastShadow=false
  local weld=Instance.new("WeldConstraint");weld.Part0=b;weld.Part1=part;weld.Parent=part;part.Anchored=false
 end
 Art.hair(p,fit,d,i)
 tor.Color=d[1]
 local heavy=i==2 or p.profession=="Guard" or p.profession=="Miner"
 for _,side in ipairs({"Left","Right"}) do
  local leg=body:FindFirstChild(side.." Leg");if leg then leg.Color=d[4] end
  local arm=body:FindFirstChild(side.." Arm")
  if arm then
   fit(arm,"Shoulder",0,.61,0,1.08,heavy and .82 or .74,1.09,heavy and d[2] or d[1],heavy and steel or cloth)
   fit(arm,"Cuff",0,-.43,0,1.04,.36,1.05,d[2],i==3 and cloth or hide)
   fit(arm,"Braid",0,.27,0,1.09,.08,1.10,d[3],steel)
  end
 end
 fit(tor,"Belt",0,-.58,0,2.04,.27,1.07,d[4],hide)
 fit(tor,"Buckle",0,-.57,-.57,.34,.25,.08,d[3],steel)
 fit(tor,"Mantle",0,.13,.57,1.9,i==3 and 2.34 or 1.75,.12,d[2],cloth)
 if i==2 then
  for j=0,2 do fit(tor,"Lamellar",0,.68-j*.37,-.54,1.66,.32,.095,d[2],steel) end
 elseif i==3 then
  fit(tor,"Sash",0,.23,-.55,.41,2.03,.08,d[2],cloth,-.93)
  fit(tor,"Collar",0,.8,0,2.1,.29,1.14,d[3],cloth)
 else
  fit(tor,"Crossbelt",.06,.22,-.54,.26,2.04,.1,d[2],hide,.93)
  fit(tor,"Cowl",0,.78,0,2.08,.4,1.18,d[1],cloth)
 end
 fit(tor,"Clasp",-.49,.61,-.62,.25,.25,.07,d[3],steel,.785)
end
local function damage(key)
 return t.state.losses and t.state.losses[key]
end
local function attach(u,obj)
 if obj:IsA("BasePart") then parts[obj]=u;obj.CanQuery=true end
end
local function bind(u,obj)
 table.insert(u.objects,{obj,obj.Parent})
 attach(u,obj)
 for _,o in ipairs(obj:GetDescendants()) do attach(u,o) end
end
local function show(u,on)
 for _,pair in ipairs(u.objects) do
  if on then pair[1].Parent=pair[2] else pair[1].Parent=nil end
 end
 if u.hall then t.halls[u.site].ruined=not on
 elseif u.lot then t.D.counts[u.lot.kind]=nil end
end
local function register(key,i,hp)
 local u={key=key,site=i,hp=hp,objects={}}
 units[key]=u;return u
end
local function resume(u)
 local r=damage(u.key);if r and r.hp==0 then show(u,false) end
end
local function registerBuildings()
 for i,h in ipairs(t.halls) do
  local key="hall"..i
  if h.stage==4 and not units[key] then
   local u=register(key,i,12);u.hall=true
   bind(u,h.model);if h.plaque then bind(u,h.plaque) end;resume(u)
  end
 end
 local d=t.D
 if not d or not d.lots or not d.state.ward then return end
 for _,q in ipairs(d.state.ward.lots) do
  local key="vault"..q.index
  if q.stage==3 and d.lots[q.index] and not units[key] then
   local u=register(key,4,7);u.lot=q
   for _,o in ipairs(d.lots[q.index]:GetChildren()) do
    if o.Name~="Crosscut" and o.Name~="Processional road" and o.Name~="Plinth" and o.Name~="Threshold" and o.Name~="Marker" then bind(u,o) end
   end
   resume(u)
  end
 end
end
local function harm(u,hits,tick)
 if u.hall and t.state.journey and t.state.journey.site==u.site then return "The hall is in session." end
 t.state.losses=t.state.losses or {}
 local r=damage(u.key) or {hp=u.hp}
 r.hp=math.max(0,r.hp-hits);r.at=tick;t.state.losses[u.key]=r
 if r.hp==0 then show(u,false);return "Destroyed. Local builders will seek materials to rebuild." end
 return "Integrity   "..r.hp.." / "..u.hp
end
-- Only owned, wearable structures in the worker's home district may draw on its shelf.
function S.shelf(p,position)
 if not t or not t.state or not t.index or not p or p.soul or p.isPlayer or p.isChild or not p.alive then return end
 local i=t.index(p)
 if i and i<=3 and t.centers and t.centers[i] and (position-t.centers[i]).Magnitude<160 then return t.state.works[i],i end
end
function S.maintain(p,c,tick,trace)
 local stock,i=S.shelf(p,c.position)
 local result=t.C.repairComponent(p,c.id,tick,stock,i)
 if result.success and i then
  if result.fromShelf then
   stock.lastKit.worker=t.life.name(p)
   t.showKits(i)
   t.life.note(i,stock.lastKit.worker.." used a workshop kit on "..c.type:gsub("_"," ").." #"..c.id..".")
  end
  S.advance(i,"repair",tick,p.identityKey,nil,trace)
 end
 return result
end
local function mend(u,p,tick)
 local r=damage(u.key)
 if not r then return "Already sound." end
 local n=math.ceil((u.hp-r.hp)/3)
 if p.soul then
  if t.D.state.salt<n then return "The ward needs salt stone." end
  t.D.state.salt-=n
 else
  local site=u.site==5 and t.index(p) or u.site
  local stock=t.state.works[site]
  local use=math.min(n,stock.spares or 0)
  local need=n-use
  if (p.inventory.wood or 0)<need then return "Need "..need.." wood to finish this repair." end
  p.inventory.wood=(p.inventory.wood or 0)-need
  if use>0 then
   stock.spares=stock.spares-use;stock.usedKits=(stock.usedKits or 0)+use
   stock.lastKit={kind=tostring(u.key),worker=t.life.name(p),by=p.identityKey,before=r.hp,after=u.hp,left=stock.spares,tick=tick,used=use}
   if t.showKits then t.showKits(site) end
  end
 end
 if r.hp==0 then show(u,true) end
 t.state.losses[u.key]=nil
 S.advance(u.site==5 and (p.soul and 4 or t.index(p)) or u.site,"repair",tick,p.identityKey)
 return "Repaired."
end
function S.damageSite(i)
 for key,r in pairs(t.state.losses or {}) do
  local u=units[key]
  if u and u.site==i then
   if u.hall then return key,t.halls[i].pos+v(0,3,12) end
   local part=u.objects[1] and u.objects[1][1]
   if part and part:IsA("BasePart") then
    local g=t.R.ground(part.Position.X,part.Position.Z)
    if g then return key,g+v(0,3,0) end
   end
  end
 end
end
function S.restoreAt(p,key,tick)
 local u=units[key]
 if u and damage(key) and u.site==t.index(p) then mend(u,p,tick) end
end
function S.strike(p,obj,repair,tick)
 if not p or not p.model or not p.model.PrimaryPart or typeof(obj)~="Instance" or not obj:IsA("BasePart") or not obj:IsDescendantOf(workspace) then return "Aim at a structure." end
 local pos=obj.CFrame:PointToObjectSpace(p.model.PrimaryPart.Position)
 local h=obj.Size*.5
 if (pos-v(math.clamp(pos.X,-h.X,h.X),math.clamp(pos.Y,-h.Y,h.Y),math.clamp(pos.Z,-h.Z,h.Z))).Magnitude>15 then return "Move within 15 studs." end
 local k=obj:GetAttribute("VillageWork")
 if k and t.life then return t.life.damage(p,k,repair,tick) end
 local u=parts[obj]
 if u then
  if repair then return mend(u,p,tick) end
  return harm(u,1,tick)
 end
 local a=obj
 while a and a~=workspace do
  local id=a:GetAttribute("ComponentId")
  if id and t.C.visualForPlan(id)==a then
   local c=t.C.getComponent(id)
   if not c then break end
   local r
   if repair then r=t.C.repairComponent(p,id,tick)
   else r=t.C.applyDamage(id,math.ceil(t.C.getComponentType(c.type).durability*.25)) end
   if not r.success then return r.reason or "This structure is protected." end
   if repair then return "Repaired "..c.type end
   if not t.C.getComponent(id) then return "Destroyed "..c.type end
   return c.type.."   /   "..math.ceil(t.C.getComponent(id).durability).." durability"
  end
  a=a.Parent
 end
 return "Aim at a building, garden, fixture or village detail."
end
-- A delegate sees their own settlement register, never the private bags of other residents.
function S.brief(p,tick,full)
 local i=p.soul and 4 or t.index(p)
 local h=t.state.works[i]
 local a=order(i,tick) or h.directive
 if not full and not a and not h.fieldRecovery and not h.workRecovery then return end
 local out={community=t.title(i),at=tick}
 if a then
  out.decision=a.kind;out.untilTick=a.expires;out.active=active(a,tick);out.finishedSteps=a.completed;out.job=a.action and a.motion or nil
  out.latestStep=a.activity;out.from=t.title(a.source)
  out.lastTest=a.motion
 end
 if h.fieldRecovery then
  local r=h.fieldRecovery;out.fieldInvestigation={trace=r.trace,active=tick<=r.ends,causes=table.clone(r.causes or {}),productive=r.productive or 0,seedsAcquired=r.seedsAcquired or 0}
 end
 if h.workRecovery then
  out.workInvestigation={}
  for kind,r in pairs(h.workRecovery) do
   out.workInvestigation[kind]={trace=r.trace,active=tick<=r.ends,causes=table.clone(r.causes or {}),productive=r.productive or 0,lastAttempt=r.attempts and r.attempts[#r.attempts]}
  end
 end
 if not full then return out end
 if h.feedback then
  local r=h.feedback
  out.review={kind=r.kind,met=r.met,action=r.action,object=r.object,where=r.where,count=r.count,target=r.target,ends=r.ends}
 end
 out.residents=#t.R.census(i)
 out.homes=0;out.farms=0;out.workshops=0;out.damage=0
 local held=t.homesHeld and t.homesHeld(t.R.census(i)) or 0
 for name in pairs(t.state.losses or {}) do
  if units[name] and units[name].site==i then out.damage+=1 end
 end
 if i==4 then
  local d=t.D.state;out.sharedFood=d.food;out.saltStone=d.salt;out.housing=t.D.housing();out.schools=0
  for _,q in ipairs(d.ward.lots) do
   if q.stage==3 and not t.D.ruin(q.index) then
    if q.kind=="raiseHome" then out.homes+=1 elseif q.kind=="plantTerrace" then out.farms+=1 elseif q.kind=="openSchool" then out.schools+=1 end
   end
  end
 else
  local town=t.R.towns[i];out.sharedFood=town.pool.food
  out.spares=h.spares or 0;out.timber=town.pool.wood or 0;out.stone=town.pool.stone or 0;out.planted=0;out.ripe=0
  if t.hasHome then
   out.unhoused=0
   for _,person in ipairs(t.R.census(i)) do
    if not person.isChild and not t.hasHome(person) then
     out.unhoused+=1
     if not person.isPlayer and person.fullName and out.unhoused==1 then
      local n=person:fullName()
      out.needsIdentity=person.identityKey
      out.needsName=n:match("^HeelKawnian%d+%s+(.+)$") or n:match("^Wanderer%d+%s+(.+)$")
     else out.needsName=nil;out.needsIdentity=nil end
    end
   end
  end
  out.sownSinceUpgrade=h.sown or 0;out.harvestsSinceUpgrade=h.reaped or 0
  for _,q in ipairs(t.state.buildings) do
   if q.town==i and t.C.getComponent(q.roof) then
    -- Lodges and storage shelters are not residences.
    if q.kind=="Workshop" then out.workshops+=1 elseif q.kind=="House" then out.homes+=1 end
   end
  end
  if out.workshops>0 and t.bench then out.workingBench=t.bench(i)~=nil end
  for _,c in ipairs(t.C.getAllComponents()) do
   if c.progress==1 and (c.position-town.center).Magnitude<160 and c.durability and c.durability<t.C.getComponentType(c.type).durability*(c.materialTier=="stone" and 2 or 1) then
    for _,owner in ipairs(t.R.census(i)) do
     if owner.alive and not owner.isPlayer and not owner.isChild and t.C.personalPlacement(owner,c) then out.damage+=1;break end
    end
   end
   if c.type=="garden_bed" and c.progress==1 and (c.position-town.center).Magnitude<160 then
    out.farms+=1
    local state=t.cropState and t.cropState(c.id)
    if state then out.planted+=1;if state=="ripe" then out.ripe+=1 end end
   end
  end
 end
 -- A household that built its own home is housed, not only one in a township house.
 out.homes=math.max(out.homes,held)
 if t.life and t.state.villageLife then t.life.public(i,out,tick) end
 return out
end
function S.crop(p,tick,action,c)
 local i=t.index(p)
 if c and t.centers then
  local found
  for j=1,3 do if (t.centers[j]-c.position).Magnitude<160 then found=j;break end end
  if not found then return end
  i=found
 end
 local h=t.state.works[i];h[action]=(h[action] or 0)+1
 S.advance(i,action,tick,p.identityKey)
end
function S.init(town,tick)
 t=town;parts={};units={};t.R.brief=S.brief
 t.R.hit=function(i,at)
  local u=units["hall"..i]
  if u and not t.halls[i].ruined then harm(u,3,at) end
 end
 t.D.steward=S
 t.D.ruin=function(n)local r=damage("vault"..n);return r and r.hp==0 end
 local decors={Standard=true,Planter=true,Bloom=true,Hedge=true,["Hitching rail"]=true,["Hitching post"]=true,["Hall walk"]=true}
 for _,o in ipairs(t.root:GetChildren()) do
  if o:IsA("BasePart") and (decors[o.Name] or (not o.CanCollide and o.Name~="Reliquary" and o.Name~="Gold" and o.Name~="Crystal")) then
   local i,dist=1,150
   for k=1,3 do local d=(o.Position-t.centers[k]).Magnitude;if d<dist then i=k;dist=d end end
   if dist<150 then
    local key=string.format("%s %.2f %.2f %.2f",o.Name,o.Position.X,o.Position.Y,o.Position.Z)
    if not units[key] then local u=register(key,i,2);bind(u,o);resume(u) end
   end
  end
 end
 registerBuildings()
 for _,p in ipairs(t.R.people) do dress(p) end
end
function S.step(tick)
 if t.mind and tick%6==0 then t.mind.review(t,tick) end
 if tick%6==0 then
  registerBuildings()
  local hour=workspace:GetAttribute("HeelKawnVisualClock") or 12
  for light in pairs(lamps) do setLamp(light,hour) end
 end
 if tick%30~=0 then return end
 -- Reclaim empty parcels. Remaining foundations still block reuse through Construction.
 for j=#t.state.buildings,1,-1 do
  local q=t.state.buildings[j]
  if not t.C.getComponent(q.roof) and not t.C.hasComponentsNearXZ(q.x,q.z,math.max(q.w,q.h)+1) then table.remove(t.state.buildings,j) end
 end
 for _,p in ipairs(t.R.people) do dress(p) end
 -- Surface maintenance is paid at verified work contact by Survival.maintenanceStep.
 for key,r in pairs(t.state.losses or {}) do
  local u=units[key]
  if u then
   local i=u.site==5 and 1+math.floor(tick/30)%4 or u.site
   local a=order(i,tick)
   if tick-r.at>=(a and a.kind=="Repairs" and 45 or 180) then
    for _,p in ipairs(t.R.census(i)) do
     if (p.soul or u.site==5) and p.alive and not p.isChild and not p.councilDuty and not (p.soul and p.soul.trip) and p.needs.energy>.3 and p.needs.hunger>.35 and mend(u,p,tick)=="Repaired." then
      p.needs.energy-=.01;return
     end
    end
   end
  end
 end
end
return S
