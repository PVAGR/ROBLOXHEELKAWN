-- The Three Fires. Durable state has only values. All bodies and gates are rebound on load.
local R={}
local v,cf,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local floor,abs=math.floor,math.abs
local colors={rgb(29,116,113),rgb(170,74,45),rgb(62,94,154)}
local oak,gold,linen,roof=rgb(84,53,40),rgb(253,188,86),rgb(237,212,168),rgb(58,66,72)
local resources={"wood","stone","food"}
local function part(root,name,pos,size,color,mat)
 local p=Instance.new("Part")
 p.Name=name;p.Size=size;p.CFrame=pos;p.Color=color;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.Material=mat or Enum.Material.WoodPlanks;p.Parent=root
 return p
end
local function title(p,s)
 local g=Instance.new("BillboardGui");g.Size=UDim2.fromOffset(195,44);g.StudsOffset=v(0,4,0);g.MaxDistance=90;g.Parent=p
 local t=Instance.new("TextLabel");t.Size=UDim2.fromScale(1,1);t.BackgroundTransparency=1;t.TextColor3=linen;t.TextStrokeTransparency=.15
 t.Text=s;t.TextSize=16;t.Font=Enum.Font.Garamond;t.Parent=g
 return t
end
local function mount(i,t)
 local tint=colors[i];local pos=t.center
 local root=Instance.new("Model");root.Name=t.name.." • council";root.Parent=R.world;t.root=root
 if i~=1 then
  t.branch.marker.Transparency=1;t.branch.marker.CanQuery=false
  local chest=part(root,"Storage",cf(pos+v(0,1,0)),v(5,2.1,3),oak)
  part(root,"Painted lid",cf(pos+v(0,2.12,0)),v(5.2,.25,3.2),tint)
  for _,a in ipairs({-1,1}) do part(root,"Strap",cf(pos+v(a*1.6,1,0)),v(.22,2.4,3.32),gold) end
  t.cargo={}
  for _,piece in ipairs(root:GetChildren()) do
   if piece:IsA("BasePart") then piece.Parent=nil;t.cargo[#t.cargo+1]=piece end
  end
  chest.CanQuery=true
  t.branch.structures.Storage=chest
 end
 local plaque=Instance.new("Model");plaque.Name="Public records";plaque.Parent=root;t.plaque=plaque
 local base=R.ground(pos.X+10,pos.Z-5) or pos+v(10,0,-5)
 local b=cf(base)*CFrame.Angles(0,-.72,0)
 for _,a in ipairs({-1,1}) do
  part(plaque,"Upright",b*cf(3.35*a,3,0),v(.4,7.4,.4),oak)
  part(plaque,"Seal",b*cf(3.35*a,6.66,0),v(.54,.55,.54),gold)
 end
 local board=part(plaque,"CreatorBoard",b*cf(0,4,0),v(6.5,3.6,.32),oak);board.CanQuery=true;board:SetAttribute("CreatorBoardVillage",t.id)
 part(plaque,"Crest",b*cf(0,6,0),v(7.7,.48,1.8),tint)
 for j=-1,1 do
  part(plaque,"Dispatch",b*cf(2*j,4.1,-.18)*CFrame.Angles(0,0,.09*j),v(1.6,2.24,.08),linen)
  part(plaque,"Wax",b*cf(2*j,4.99,-.26),v(.24,.24,.1),tint)
 end
 t.board=board;t.sign=title(board,t.name.."\nCreator’s Board")
 local click=Instance.new("ClickDetector");click.MaxActivationDistance=42;click.Parent=board
 click.MouseClick:Connect(function(pl) R.open(pl,i) end)
 t.tower={}
 for n=1,4 do
  local piece=part(root,"Beacon",b*cf(-5.1,n*1.55,0),v(.7,1.65,.7),oak);piece.Transparency=1;t.tower[n]=piece
 end
 t.fire=part(root,"Signal fire",b*cf(-5.1,7.6,0),v(1.44,2,1.44),gold,Enum.Material.Neon)
 t.fire.Shape=Enum.PartType.Ball
end
local function render(i)
 local t=R.towns[i];local q=R.state.projects[i]
 for n,x in ipairs(t.tower) do x.Transparency=n<=q.wood+q.stone and 0 or 1 end
 t.fire.Transparency=q.lit and 0 or 1
 t.sign.Text=t.name..(q.lit and "\nThe watch is lit" or "\nCreator’s Board  ·  "..(q.wood+q.stone).."/4")
end
local function log(i,tick,text)
 local rows=R.state.news[i]
 table.insert(rows,1,{tick=tick,text=text})
 if #rows>24 then table.remove(rows) end
end
function R.active(id)
 if id=="varkesh" and R.hall and R.hall.board and R.hall.board.Parent then return 4 end
 for i,t in ipairs(R.towns or {}) do if id==t.id and t.board and t.board.Parent then return i end end
end
function R.census(i)
 if i==4 and R.hall then return R.hall.people end
 local a={}
 for _,p in ipairs(R.people) do
  if p.alive and not p.isPlayer and tostring(p.settlementId or "founding")==R.towns[i].id then a[#a+1]=p end
 end
 return a
end
local function choice(p,i,tick)
 local rows=R.letters and R.letters.rows or {}
 for k=#rows,1,-1 do
  local r=rows[k]
  if r.authorId==p.identityKey and r.village==R.towns[i].id and r.civicPreference and r.model=="qwen3.5:9b" and r.evidence and r.evidence.councilNotice and r.observedTick<=tick and tick-r.observedTick<=360 then return r.civicPreference end
 end
end
local function vote(i,other,edge,tick)
 local here,there=R.towns[i].pool,R.towns[other].pool
 local people=R.census(i)
 local ballots={};local scores={Raid=0,Trade=0,Work=0,Alliance=0,Hold=0,Truce=0}
 for _,p in ipairs(people) do
  if not p.isChild then
   local hunger=p.needs.hunger or 1
   local urgent=here.food==0 and (hunger<.55 or #people>2)
   local bold=p.personality=="Ambitious" or p.personality=="Cunning" or p.personality=="Brave"
   local stance="Trade"
   local policy=choice(p,i,tick)
   if edge.cool>0 then stance="Truce";policy=nil
   elseif policy and scores[policy] and (policy~="Raid" or (urgent and there.food>1 and edge.trust<2)) and (policy~="Alliance" or edge.trust>0) then stance=policy
   elseif hunger<.25 and here.food==0 and there.food>1 and edge.trust>=2 then stance="Hold"
   elseif edge.trust<0 and (not bold or there.food<=0) then stance="Truce"
   elseif (urgent and there.food>1 and (bold or hunger<.23) and edge.trust<2) or (edge.trust<0 and bold) then stance="Raid"
   elseif edge.trust>=3 then stance="Alliance"
   elseif edge.trust>=1 and not urgent then stance="Work"
   elseif here.wood+here.stone+here.food==0 then stance="Hold" end
   scores[stance]=scores[stance]+1
   ballots[#ballots+1]=p.name.." · "..stance..(policy==stance and " [Q]" or "")
  end
 end
 local result="Hold"
 for _,key in ipairs({"Truce","Trade","Work","Alliance","Raid"}) do if scores[key]>scores[result] then result=key end end
 if result=="Raid" and scores.Raid*2<=#ballots then result="Hold" end
 return result,table.concat(ballots,"   /   ")
end
local function contribute(i,item,tick)
 local q=R.state.projects[i]
 if q[item]>=2 then return false end
 q[item]=q[item]+1
 if q.wood+q.stone==4 then
  q.lit=true;log(i,tick,"Beacon lit. The watch can turn back a raid.")
  R.record(R.towns[i].name.." lit its river beacon.")
 end
 render(i)
 return true
end
local function aid(i,j,tick)
 local a=R.towns[i].pool
 for _,k in ipairs({"wood","stone"}) do
  if a[k]>1 and contribute(j,k,tick) then a[k]=a[k]-1;return R.towns[i].name.." sent 1 "..k.." for "..R.towns[j].name.."’s beacon." end
 end
end
local function offer(i,j)
 local a,b=R.towns[i].pool,R.towns[j].pool
 local best,delta=nil,0
 for _,k in ipairs(resources) do
  local d=a[k]-b[k]
  if d>delta and a[k]>1 then best,delta=k,d end
 end
 return best
end
local function resolve(e,tick)
 local i,j=e.a,e.b
 local a,b=R.towns[i],R.towns[j]
 local x,one=vote(i,j,e,tick);local y,two=vote(j,i,e,tick)
 e.left,e.right=one,two
 local result=""
 if one=="" or two=="" then e.status="Quiet";result="Waiting for adult representatives."
 elseif x=="Raid" or y=="Raid" then
  local src,dst=x=="Raid" and i or j,x=="Raid" and j or i
  local s,d=R.towns[src],R.towns[dst]
  e.trust=-2;e.cool=2;e.status="Hostile"
  result=s.name.." attacked "..d.name..". "
  local defended=R.state.projects[dst].lit
  for _,ally in ipairs(R.state.edges) do
   if ally~=e and ally.status=="Allied" and (ally.a==dst or ally.b==dst) then defended=true end
  end
  if defended then result=result.."The watch held. No losses."
  elseif d.pool.food==0 then result=result.."No food to seize."
  else
   d.pool.food=d.pool.food-1;s.pool.food=s.pool.food+1;result=result.."Raiders took 1 food.";if R.hit then R.hit(dst,tick) end
  end
 elseif x=="Truce" or y=="Truce" then
  e.cool=math.max(0,e.cool-1);e.trust=math.max(0,e.trust-1);e.status="Truce";result="The two councils suspended raids."
 elseif x=="Hold" or y=="Hold" then e.trust=math.max(-1,e.trust-1);e.status="Guarded";result="A council withheld its stores."
 elseif x=="Alliance" and y=="Alliance" or x=="Work" and y=="Work" then
  local allied=x=="Alliance";e.status=allied and "Allied" or "Working together"
  local helped=aid(i,j,tick) or aid(j,i,tick)
  if not helped and allied then
   local from,to=a,b;if b.pool.food>a.pool.food then from,to=b,a end
   if from.pool.food>to.pool.food+1 then from.pool.food=from.pool.food-1;to.pool.food=to.pool.food+1;helped=from.name.." sent 1 food to "..to.name.."." end
  end
  e.trust=math.min(5,e.trust+1)
  result=helped or (allied and "Allies renewed mutual defence." or "Both councils agreed to share the watch.")
 else
  local k,m=offer(i,j),offer(j,i)
  if R.state.districts and R.state.districts.packs then
   R.state.districts.works[i].tradeAccord=true;R.state.districts.works[j].tradeAccord=true
   e.status="Open roads";result="The keepers asked the packers to compare surpluses. Goods change hands at delivery."
  elseif k and m and k~=m then
   a.pool[k]=a.pool[k]-1;b.pool[k]=b.pool[k]+1;b.pool[m]=b.pool[m]-1;a.pool[m]=a.pool[m]+1
   e.status="Trading";result=a.name.." gave 1 "..k.." for 1 "..m.." from "..b.name.."."
   e.trust=e.trust+1
  else
   e.status="Negotiating";result="No matching surplus. Both stores kept their goods."
   if x=="Trade" and y=="Trade" then e.trust=math.min(1,e.trust+1) end
  end
 end
 e.last=tick;e.story=result
 log(i,tick,b.name.."  /  "..e.status.."  ·  "..result)
 log(j,tick,a.name.."  /  "..e.status.."  ·  "..result)
 R.refresh()
end
-- These reaches follow seed 4401. The simulation tick is the sole animation clock.
R.routes={{412,188,244,272,"Neris","Water dragon"},{-268,-344,-376,-236,"Orun","Leviathan"},{-272,472,-68,676,"Talar","Leviathan"},{-152,468,-292,608,"Sira","Water dragon"}}
for _,route in ipairs(R.routes) do for j=1,4 do route[j]=route[j]*2 end end
function R.head(i,tick)
 local a=R.routes[i];local f=.5+.4*math.cos(tick*.025+i*3)
 return v(a[1]+(a[3]-a[1])*f,40,a[2]+(a[4]-a[2])*f)
end
function R.step(tick)
 local s=R.state
 workspace:SetAttribute("RiverTick",tick)
 if tick>=s.next then
  resolve(s.edges[s.turn],tick)
  s.turn=s.turn%3+1;s.next=tick+54
 end
end
function R.init(c)
 R.letters=c.letters;R.towns={};R.world=c.world;R.people=c.people;R.record=c.record;R.refresh=c.refresh;R.open=c.open;R.ground=c.ground;R.clear=c.clear
 local scale=math.sqrt(3);local large=c.rangeProfile==371
 local site=function(x,z) if large then return x*scale,z*scale end;return x,z end
 local s=c.saved or {v=1,turn=1,next=c.tick+24,news={{},{},{}},projects={},surveys={},edges={},ids={}}
 if not c.saved then s.groveSeed=c.groveSeed end
 R.state=s
 assert(s.v==1 and type(s.ids)=="table","Unknown river council snapshot")
 R.towns[1]={id="founding",name="The Fork",pool=c.pool,center=c.center}
 for i,d in ipairs({{"Emberfell",-1150,-720,6,2,4},{"Lapis Ford",1630,-720,2,6,4}}) do
  local dx,dz=site(d[2],d[3]);d[2],d[3]=dx,dz
  local index=i+1
  local branch=c.branches[s.ids[i] or i]
  if branch and not s.districts then
   -- Move the two civic centers once. Leave all built property and player poses intact.
   local site=assert(c.ground(d[2],d[3]),"No ground for the council")
   branch.position=site
   if branch.marker then branch.marker.Position=site+v(0,6,0) end
   for j,p in ipairs(branch.members) do
    if not p.isPlayer and p.model then
     local pos=c.ground(site.X+(j%5-2)*5,site.Z+6+math.floor(j/5)*5) or site
     p.model:PivotTo(cf(pos+v(0,3,0)))
     if not p.constructWorkId and p.shelterSite and not p.homeSite and not c.clear(v(p.shelterSite.x,0,p.shelterSite.z),8) then
      -- Keep reservations over built work in place.
     elseif not p.constructWorkId and not p.homeSite then p.shelterSite=nil end
    end
   end
  end
  if not branch then
   assert(not c.saved,"Missing saved council settlement")
   local site=assert(c.ground(d[2],d[3]),"Settlement ground unavailable")
   for _,o in ipairs({{0,0},{20,0},{0,20},{-20,0},{0,-20},{-24,24},{24,24}}) do
    local g=c.ground(d[2]+o[1],d[3]+o[2])
    if g and c.clear(g,9) then site=g;break end
   end
   -- Within the surveyed reach choose a dry, open camp near resources.
   -- Once founded, the branch position itself is authoritative on reload.
   if s.groveSeed and c.resources then
    local best=-math.huge
    local rng=Random.new(s.groveSeed+index*73)
    for n=1,18 do
     local x,z=d[2]+rng:NextNumber(-42,42),d[3]+rng:NextNumber(-32,24)
     local g=c.ground(x,z)
     if g and c.clear(g,25) then
      local score=0
      for _,offset in ipairs({{0,-42},{-20,-42},{20,-42},{0,-62},{0,20}}) do
       local hit=c.ground(x+offset[1],z+offset[2])
       if not hit or math.abs(hit.Y-g.Y)>2 then score=-math.huge;break end
      end
      for _,nodes in ipairs(c.resources) do
       local nearest=180
       for _,node in ipairs(nodes) do
        if node.Parent and math.abs(node.Position.X-x)<180 then
         local delta=node.Position-g
         local dist=math.sqrt(delta.X^2+delta.Z^2)
         if dist<13 or delta.X^2+(delta.Z+42)^2<23^2 then score=-math.huge;break end
         nearest=math.min(nearest,dist)
        end
       end
       score-=nearest
      end
      if score>best then best=score;site=g end
     end
    end
   end
   branch={name=d[1],id=#c.branches+1,position=site,marker=c.marker(site,1),members={},structures={},buildings={},stockpile={wood=0,stone=0,food=0},stage=0,tierIndex=1,growthCounter=0}
   table.insert(c.branches,branch)
   for k=1,3 do
    local p=c.found(i,k,c.ground(site.X+5*k-10,site.Z+4) or site)
    p.settlementId=branch.id;table.insert(branch.members,p)
   end
  end
  s.ids[i]=branch.id
  R.towns[index]={id=tostring(branch.id),name=branch.name,center=branch.position,pool=branch.stockpile,branch=branch}
 end
 s.wideSettlements=true
 for i,t in ipairs(R.towns) do
  if not c.saved then
   t.pool.wood=0;t.pool.stone=0;t.pool.food=0
   s.projects[i]={wood=0,stone=0,lit=false}
   s.edges[i]={a=i,b=i%3+1,trust=0,cool=0,status="Independent",left="",right="",story="Awaiting the first vote."}
   log(i,c.tick,"The council opened a watch fund. Two wood and two stone will light this beacon.")
  end
  mount(i,t);render(i)
 end
 workspace:SetAttribute("RiverTick",c.tick)
end
function R.bulletin(p,tick)
 local i=R.active(tostring(p.settlementId or "founding"));if not i then return end
 local row=R.state.news[i][1];local q=R.state.projects[i]
 return {village=R.towns[i].name,at=row.tick,notice=row.text,watchWood=q.wood,watchStone=q.stone}
end
function R.handle(pl,p,cmd,i,tick,letters,paused,award)
 if type(i)~="number" or not R.towns[i] then return end
 local root=p.model and p.model.PrimaryPart
 if not root then return end
 local s,t=R.state,R.towns[i]
 local id=tostring(pl.UserId)
 local seen=s.surveys[id] or {}
 local msg=""
 if cmd=="wood" or cmd=="stone" or cmd=="survey" then
  if paused or p.observerMode or not p.alive or root.Anchored then msg="Return to live play first."
  elseif cmd=="survey" then
   msg="Get within 48 studs of a creature’s head."
   for n,a in ipairs(R.routes) do
    if (R.head(n,tick)-root.Position).Magnitude<=48 then
     if seen[n] then msg=a[5].." is already in your field notes."
     elseif award(p) then
      seen[n]=tick;s.surveys[id]=seen;msg=a[5].." recorded. Earned one Origins preview."
      log(i,tick,"A scout reported "..a[5]..", a "..a[6]..", on the river.")
     else msg="Spend an Origins preview first. You already have five." end
     break
    end
   end
  elseif (root.Position-t.center).Magnitude>21 then msg="Reach "..t.name.."’s store first."
  elseif (p.inventory[cmd] or 0)<1 then msg="Gather one "..cmd.." first."
  elseif contribute(i,cmd,tick) then
   p.inventory[cmd]=p.inventory[cmd]-1;msg="Added one "..cmd.." to "..t.name.."’s watch."
   log(i,tick,msg)
  else msg="This watch already has its "..cmd.."." end
 end
 local completed=true
 for _,q in ipairs(s.projects) do if not q.lit then completed=false end end
 for n=1,#R.routes do if not seen[n] then completed=false end end
 if completed and not seen.warden and not paused and not p.observerMode then
  seen.warden=tick;msg="River Warden earned. The three councils recorded your survey."
  for j=1,3 do log(j,tick,"All beacons burn. The River Warden charted four great creatures.") end
  R.record("The three settlements recognised their first river survey.")
 end
 if seen.warden and p.model and p.model:GetAttribute("RiverWarden")~=true then p.model:SetAttribute("RiverWarden",true) end
 local sample={warden=seen.warden~=nil,type="riverCouncil",selected=i,msg=msg,tick=tick,towns={},edges=s.edges,next=s.next,turn=s.turn,news=s.news[i],routes={},seen={},status=letters.status}
 for n,path in ipairs(R.routes) do sample.routes[n]=path;sample.seen[n]=seen[n] or 0 end
 for j,b in ipairs(R.towns) do
  local members=R.census(j);local hungry,cold,blocked,mail=0,0,0,0
  local evidence=""
  for _,person in ipairs(members) do
   if person.needs.hunger<.3 then hungry=hungry+1 end
   if person.needs.warmth<.3 then cold=cold+1 end
   for kind,r in pairs((person.spark or {}).blockedCapabilities or {}) do
    if type(r)=="table" and (r.retryTick or 0)>tick then
     blocked=blocked+1
     evidence=person.name.." • "..tostring(kind).." / "..tostring(r.reason or r.code or "waiting"):sub(1,95)
     break
    end
   end
  end
  for _,letter in ipairs(letters.rows) do if (letter.village or "founding")==b.id then mail=mail+1 end end
  local q=s.projects[j]
  sample.towns[j]={name=b.name,id=b.id,center=b.center,count=#members,hungry=hungry,cold=cold,blocked=blocked,evidence=evidence,wood=b.pool.wood,stone=b.pool.stone,food=b.pool.food,mail=mail,watch=q}
 end
 return sample
end
R.resolve=resolve
return R
