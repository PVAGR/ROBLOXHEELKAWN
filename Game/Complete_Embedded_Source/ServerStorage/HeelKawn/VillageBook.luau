-- Read-only spatial hints, public work, and firsthand evidence for a Studio observer.
-- No remote material access, claims of completion, or private model text.
local Book={}
local function label(s)
 local spaced=tostring(s or "waiting"):gsub("_"," "):gsub("(%l)(%u)","%1 %2")
 return spaced:sub(1,1):upper()..spaced:sub(2):lower()
end
local function mark(point,text)
 return {position=point,label=text}
end
local function nearest(list,value,origin,title)
 local d=480;local node
 for _,v in ipairs(list) do
  if v and v.Parent then
   local dist=(v.Position-origin).Magnitude
   if dist<d then
    local amount=v:FindFirstChild(value)
    if amount and amount.Value>0 then node=v;d=dist end
   end
  end
 end
 return node and mark(node.Position,title) or nil
end
local function readActor(p,root,observation)
 local q={name=p:fullName(),job=label(p.profession)..(p.model:GetAttribute("SecondCalling") and (" · "..p.model:GetAttribute("SecondCalling")) or ""),task=label(p.task and p.task.type or "between tasks"),pos=root.Position,id=p.identityKey or p.name}
 if observation then
  local g=p.spark and p.spark.genesis
  local app=g and g.lastApplication
  local outcome=g and g.lastOutcome
  local r=p.lastBenchUndertaking
  q.adjustment=app and ("Tick "..app.tick.."   •   "..tostring(app.weather).."   •   "..tostring(app.summary)) or nil
  q.last=outcome and (label(outcome.action).."   •   "..(outcome.success==true and "succeeded" or outcome.success==false and "unsuccessful" or "unresolved").." at tick "..outcome.tick) or nil
  q.bench=r and r.ended and (label(r.phase).." at tick "..r.ended) or nil
  q.decisions=g and g.decisions or 0
  local choice=g and g.lastDecision
  local observed=p.observedDecision
  if observed and (not choice or observed.tick>choice.tick or (observed.tick==choice.tick and observed.selected~=choice.action)) then
   local reason=tostring(observed.reason or "local plan"):gsub("^[^:]+: ",""):sub(1,54)
   q.choice=label(observed.selected).." at tick "..observed.tick.."   /   "..reason
  elseif choice then
   q.choice=label(choice.action).." from "..(choice.alternatives or 0).." options at tick "..choice.tick
  end
  q.route=p.navigationState and label(p.navigationState) or nil
 end
 return q
end
function Book.view(p,people,tick,trees,stones,bushes,S,C,town)
 local root=p.model and p.model.PrimaryPart
 if not root then return end
 local observer=p.observerMode==true
 local pos=root.Position
 local book={type="villageBook",tick=tick,observer=observer,people={},places={},living=0}
 local spots=book.places
 if town and town.beasts then
  local nearestKind={}
  for _,r in ipairs(town.beasts.data.list) do
   local v=Vector3.new(r.x,r.y+1,r.z)
   local distance=(v-pos).Magnitude
   local mine=r.owner==p.identityKey
   local engaged=r.friend and r.friend~=p.identityKey and (r.untilTime or 0)>town.beasts.clock
   if mine or (not r.owner and not engaged and distance<=480) then
    local rank=mine and -2 or (r.friend==p.identityKey and (r.untilTime or 0)>town.beasts.clock and -1 or distance)
    if not nearestKind[r.kind] or rank<nearestKind[r.kind] then
     nearestKind[r.kind]=rank
     spots[r.kind]=mark(v,r.name)
     spots[r.kind].mine=mine;spots[r.kind].waiting=r.stay
     spots[r.kind].trust=r.friend==p.identityKey and r.trust or 0
     if spots[r.kind].trust>0 then spots[r.kind].feedWindow=math.max(0,math.ceil((r.untilTime or 0)-town.beasts.clock)) end
     if mine and r.kind=="goat" then spots.goat.wait=math.max(0,math.ceil((r.nextBrush or 0)-town.beasts.clock)) end
    end
   end
  end
  local nearTown,limit=nil,480
  for j=1,3 do
   local d=(town.centers[j]-pos).Magnitude
   if d<limit then nearTown=j;limit=d end
  end
  if nearTown then
   local c,q=town.bench(nearTown);local h=town.state.works[nearTown]
   book.district=town.title(nearTown);book.spares=h.spares or 0
   if c then spots.guild=mark(c.position,book.district.." workshop");book.uses=q.uses or 0 end
   local job=h.compact
   if not job or job.expires<tick or job.completed>0 then job=h.directive end
   if job and job.action and job.expires>=tick and job.completed<1 then book.order=job.motion end
  end
 end
 spots.wood=nearest(trees,"Wood",pos,"Timber")
 spots.stone=nearest(stones,"Stone",pos,"Loose stone")
 spots.berries=nearest(bushes,"Berries",pos,"Ripe berries")
 local supplies,node=S.sharedFoodSource(p)
 if supplies and node then
  spots.store=mark(node.Position,"Stockpile")
  if (node.Position-pos).Magnitude<=45 or observer then book.stock={wood=supplies.wood,stone=supplies.stone,food=supplies.food} end
 end
 for _,v in ipairs(people) do
  local base=v.model and v.model.PrimaryPart
  if v.alive and base and v~=p then
   book.living=book.living+1
   if (not v.isPlayer) and (observer or (base.Position-pos).Magnitude<=60) then
    local actor=readActor(v,base,observer)
    if town and town.beasts and town.beasts.riding[v] then actor.mount=town.beasts.riding[v].row.name end
    if v.task and v.task.type=="restoreBench" then actor.task="Rebuilding the workshop bench" end
    if v.task and v.task.type=="tameHorse" then actor.task="Visiting the horses" end
    if v.task and v.task.type=="guildOrder" then actor.task="Making a repair kit" end
    if v.councilDuty then actor.task=v.councilSeated and "At the council table" or "On council duty" end
    book.people[#book.people+1]=actor
   end
  end
 end
 table.sort(book.people,function(a,b)
  if a.name==b.name then return tostring(a.id)<tostring(b.id) end
  return a.name<b.name
 end)
 while #book.people>60 do table.remove(book.people) end
 local best,dist
 for _,bench in ipairs(C.getByType("workbench")) do
  if bench.progress>=1 and C.getOverheadCover(bench.position,bench.position.Y+4) then
   local d=(pos-bench.position).Magnitude
   if not dist or d<dist then best=bench;dist=d end
  end
 end
 local detail="Press B to order a covered bench"
 if best then
  spots.workshop=mark(best.position,"Covered workbench")
  detail=string.format("Nearest covered bench   •   %d studs",math.floor(dist+.5))
 end
 book.workshop=detail
 book.outputs=S.counts.physicalBenchOutputObserved or 0
 book.components=C.count()
 book.meals=S.counts.preparedMealsEaten or 0
 local j=p.firstJourney or {}
 local f=j.firstPiece
 if f then
  local piece=f.id and C.getComponent(f.id)
  if piece and (piece.position-Vector3.new(f.x,f.y,f.z)).Magnitude<.25 then
   spots.home=mark(piece.position,"First build")
  end
 end
 book.chapter={lantern=j.lantern,shared=j.shared,tool=j.tool,bench=j.bench,placed=j.placed,pieces=j.pieces or 0}
 return book
end
return Book
