-- Independent founding households. Only plain numbers, strings and tables enter the save.
local F={}
local Art=require(script.Parent.VeilCraft)
local v,cf,rot,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local M=Enum.Material
local anchors={v(6768,400,25),v(-4300,-38,-920),v(680,52,1700),v(190,84,-8550)}
local villages={"Azhurani  ·  Orassun","Namarû  ·  Nacre Reach","Ishkavren  ·  Rootsong","Elythari  ·  Amarith"}
local households={{"Suren","Ashael","Yarith","Nava","Rami"},{"Ilu","Samar","Kelo","Neru","Uri"},{"Tamar","Mirren","Ossa","Veya","Ari"},{"Lior","Seva","Auren","Ithea","Miren"}}
local plans={{"Ochre house","Dawn garden","Heliostat forge","Temple of the meridian"},{"Shell haven","Kelp beds","Tide nursery","Reef exchange"},{"Bough house","Seed terraces","Apothecary","Grafting hall"},{"Veil shelter","Moon garden","Dream archive","House of questions"}}
-- Additional shelters are paid for only when the existing household is crowded.
for _,row in ipairs(plans) do row[5]=row[1].." annex" end
local maxFolk=8
local roots={{"Sur","Ash","Yar","Nav","Ram"},{"Il","Sam","Kel","Ner","Ur"},{"Tam","Mir","Oss","Vey","Ar"},{"Li","Sev","Aur","Ith","Mer"}}
local ends={{"an","eth","ir","aya","un"},{"u","ara","el","esh","ai"},{"ar","en","a","ith","ora"},{"or","iel","ae","is","eth"}}
local yieldNames={"sun brass","pearl glass","healing resin","dream folios"}
local forage={"dates","kelp","seed cones","moonfruit"}
local material={"ochre","coral","living wood","veilstone"}
local discoveries={"Heat-tempered alloy","Current weaving","Bark grafts","Lucid return"}
local t,s,world,people,groves,images
local function village(i)return s[i-4] end
function F.center(i)return anchors[i-4] end
function F.name(i)return villages[i-4] end
local function at(i,x,z)
 local a=anchors[i-4]
 if i==6 then return v(x,-37,z) end
 return t.R.ground(x,z) or v(x,a.Y,z)
end
local function site(i,j,rad)
 local a=anchors[i-4];local r=(j-1)*math.pi/2
 if j==5 then r=math.pi/4;rad=rad+42 end
 return at(i,a.X+rad*math.sin(r),a.Z-rad*math.cos(r))
end
local function pos(p)return v(p.x,p.y,p.z) end
local function coords(p,b)p.x=b.X;p.y=b.Y;p.z=b.Z end
local function record(i,line)
 local h=village(i)
 if h.recent[1]==line then return end
 table.insert(h.recent,1,line)
 if #h.recent>6 then table.remove(h.recent) end
 t.life.note(5,villages[i-4].."   ·   "..line)
end
local function rebuild(i,j)
 local g=groves[i]
 if g.buildings[j] then g.buildings[j]:Destroy() end
 local h=village(i)
 if h.levels[j]>0 then g.buildings[j]=Art.build(g.root,i,j,plans[i-4][j],site(i,j,27),h.levels[j]) end
end
local function plant(i,j)
 local g,h=groves[i],village(i)
 local b=h.nodes[j]
 local x=pos(b)
 local m=Art.model(g.root,(j%2==0 and material or forage)[i-4])
 local c=Art.hues[i];local p=Art.part
 if i==7 then
  p(m,"Heartwood",cf(x+v(0,4,0)),v(2,8,2),rgb(78,54,38),M.Wood)
  for k=1,5 do p(m,"Canopy",cf(x+v(3*math.sin(k*1.25),8+k%3,3*math.cos(k*1.25))),v(6,7,6),c:Lerp(rgb(34,66,55),.13*k),M.Grass,Enum.PartType.Ball) end
 elseif i==6 then
  for k=-2,2 do
   p(m,"Staghorn",cf(x+v(k*.96,2,0))*rot(.13*k,k*.7,-k*.33),v(.83,4.5,1),k%2==0 and rgb(184,94,92) or c,M.Limestone)
  end
 elseif j%2==0 then
  for k=-1,1 do p(m,"Outcrop",cf(x+v(k*1.17,1,0))*rot(.24,k,-k*.41),v(1.58,5-math.abs(k)*1.7,1.88),c:Lerp(rgb(68,60,57),.36),M.Slate) end
 else
  p(m,"Stem",cf(x+v(0,2,0)),v(.68,4,.68),rgb(109,78,45),M.Wood)
  for k=0,4 do p(m,"Frond",cf(x+v(0,4,0))*rot(0,k*1.25,.3)*cf(1.8,0,0),v(5,.45,1.22),c:Lerp(rgb(40,113,72),.56),M.Grass,Enum.PartType.Ball) end
 end
 g.tips[j]=p(m,"Ripe",cf(x+v(0,2,1.22)),v(1.3,1.55,1.3),c,M.Neon,Enum.PartType.Ball)
 g.tips[j].Transparency=b.stock>0 and .25 or 1
end
-- Plain persisted genes; acquired skills and current energy are never inherited.
local function profile(i,j,parents,tick)
 local seed=(i*97+j*53+(tick or 0)*7)%997
 local out={}
 for k,key in ipairs({"stature","pigment","aptitude","temper"}) do
  local value=(seed+k*137)%101
  if parents then
   local a,b=parents[1].genes,parents[2].genes
   value=math.clamp(math.floor((a[key]+b[key])/2)+value%15-7,0,100)
  end
  out[key]=value
 end
 return out
end
local function identify(i,j,n)
 n.id=n.id or ("frontier:"..i..":"..j)
 n.genes=n.genes or profile(i,j,nil,n.born or 0)
 n.parents=n.parents or {}
 n.knowledge=n.knowledge or {}
 n.practice=n.practice or {}
 n.lessons=n.lessons or 0
 n.generation=n.generation or (n.lineage and 1 or 0)
end
local function resumeResident(n,tick)
 -- A model request or lesson reservation cannot survive a new execution run.
 -- Keep physical cargo, completed knowledge, practice, family and other goals.
 local work=n.modelWork or n.modelIntent
 if work then
  n.lastModelOutcome={id=work.id,choice=work.choice,run=work.run,tick=tick,stage="interrupted by restoration",unknown=true}
 end
 n.modelIntent=nil;n.modelWork=nil;n.lessonHost=nil
 if n.activity=="Learning" or n.activity=="Teaching" then
  n.goal=nil;n.target=nil;n.arrived=nil;n.walking=false;n.activity="Considering next undertaking"
 end
 n.lessonUntil=nil;n.lessonTeacher=nil
end
local function capacity(h)
 return (h.levels[1]==3 and 5 or 0)+(h.levels[5]==3 and 3 or 0)
end
local function relatives(a,b)
 if a.id==b.id then return true end
 for _,id in ipairs(a.parents) do
  if id==b.id then return true end
  for _,other in ipairs(b.parents) do if id==other then return true end end
 end
 for _,id in ipairs(b.parents) do if id==a.id then return true end end
 return false
end
local function family(h,tick)
 if #h.folk>=math.min(maxFolk,capacity(h)) or h.food<9 or tick<(h.nextBirth or h.began+900) then return end
 local eligible={}
 for _,n in ipairs(h.folk) do
  if not n.young and (not n.lineage or #n.parents==2) and n.hunger>=65 and n.rest>=55 and tick-(n.lastChild or n.born)>=900 and not n.cargo and not n.lessonHost and (not n.goal or n.activity=="Resting") then
   eligible[#eligible+1]=n
  end
 end
 -- Local family preference varies by inherited temperament and recent wellbeing.
 table.sort(eligible,function(a,b)
  local x=a.genes.temper+a.hunger+a.rest;local y=b.genes.temper+b.hunger+b.rest
  if x==y then return a.id<b.id end
  return x>y
 end)
 for j,a in ipairs(eligible) do for k=j+1,#eligible do
  local b=eligible[k]
  if not relatives(a,b) and (pos(a)-pos(b)).Magnitude<=12 then return {a,b} end
 end end
end
local function newborn(i,tick,parents)
 local h=village(i);local j=#h.folk+1
 local name=households[i-4][j]
 if not name then
  local u=i-4;local seed=(tick+j*17)%25
  name=roots[u][seed%5+1]..ends[u][math.floor(seed/5)+1]
  for _,other in ipairs(h.folk) do if other.name==name then name=name.." "..j;break end end
 end
 local n={name=name,hunger=95,rest=96,focus=62,affinity=0,trained=0,born=tick,trait=(i+j*7)%3+1,activity="Looking for food",heading=j,turn=0}
 identify(i,j,n)
 if parents then
  local a,b=parents[1],parents[2]
  n.lineage=a.name.." and "..b.name
  n.parents={a.id,b.id};n.generation=math.max(a.generation,b.generation)+1
  n.genes=profile(i,j,parents,tick)
  n.trait=(math.floor((a.trait+b.trait)/2)+(n.genes.pigment%3))%3+1
  a.lastChild=tick;b.lastChild=tick
  n.young=true
 end
 if parents then coords(n,pos(parents[1])) else coords(n,anchors[i-4]+v(5*math.sin(j*1.38),0,5*math.cos(j*1.38))) end
 table.insert(h.folk,n);return n
end
local function bind(i,j,n)
 local a=Art.person(groves[i].root,i,n.name,n.trait,false,n.genes)
 if n.graft and a.flower then a.flower.Color=({rgb(218,194,124),rgb(159,97,178),rgb(249,130,97)})[n.graft] end
 a.m:SetAttribute("FrontierIdentity",n.id);a.m:SetAttribute("Generation",n.generation)
 a.n=n;a.j=j;a.i=i
 if n.young then a.scale*=.72;a.m:ScaleTo(a.scale) end
 people[i][j]=a
end
local function draw(a,clock)
 local n=a.n
 local swim=a.i==6 and n.y<35 and 4+math.sin(clock*1.5+a.j)*.78 or 0
 local x=pos(n)+v(0,2.64*a.scale+swim,0)
 Art.pose(a,x,n.heading,n.walking and math.sin((n.steps or 0)*.93) or 0,false)
 if a.i==5 then
  local strength=math.clamp(n.affinity/160,0,1)*n.focus/100
  if a.light~=math.floor(strength*10) then
   a.light=math.floor(strength*10)
   for _,p in ipairs(a.m:GetChildren()) do
    if p.Name=="Vein" or p.Name=="Sun fillet" then p.Color=rgb(132,70,37):Lerp(rgb(255,208,91),strength) end
   end
  end
 elseif a.i==8 and n.activity=="Dreamwalking" then
  if not a.echo then
   a.echo=Art.person(images,8,n.name.."  ·  projection",n.trait,false)
   for _,part in ipairs(a.echo.m:GetChildren()) do if part:IsA("BasePart") then part.Transparency=.61 end end
  end
  local x1=t.centers[(a.j-1)%4+1]
  Art.pose(a.echo,x1+v(math.sin(clock)*6,9+math.sin(clock*1.4),math.cos(clock)*6),clock,0,false)
 elseif a.echo then a.echo.m:Destroy();a.echo=nil end
end
function F.init(town,root,reg,tick)
 t,world,s,people,groves=town,root,reg,{},{ }
 images=Art.model(world,"Visions from Amarith");images.ModelStreamingMode=Enum.ModelStreamingMode.Default
 for i=5,8 do
  local u=i-4;local c=anchors[u];anchors[u]=at(i,c.X,c.Z)
  local region=Instance.new("Folder");region.Name=villages[u];region.Parent=root
  groves[i]={root=region,buildings={},tips={}};people[i]={}
  if not s[u] then
   s[u]={folk={},nodes={},levels={0,0,0,0},food=0,stock=0,recent={},progress=0,goods=0,trust=0,health=100,grafts=0,explored=0,began=tick}
   for j=1,4 do newborn(i,tick) end
   for j=1,12 do
    local q={stock=5,regrow=0};local r=j*math.pi/6+.18
    local a=anchors[u]
    coords(q,at(i,a.X+44*math.cos(r),a.Z+44*math.sin(r)))
    table.insert(s[u].nodes,q)
   end
  end
  for j=1,12 do plant(i,j) end
  local h=s[u];h.levels[5]=h.levels[5] or 0
  for j,n in ipairs(h.folk) do identify(i,j,n);resumeResident(n,tick) end
  -- Older saves recorded names only; recover only an unambiguous recorded pair.
  for _,n in ipairs(h.folk) do
   if n.lineage and #n.parents==0 then
    for _,a in ipairs(h.folk) do for _,b in ipairs(h.folk) do
     if a~=b and n.lineage==a.name.." and "..b.name then n.parents={a.id,b.id} end
    end end
   end
  end
  for j=1,5 do rebuild(i,j) end
  for j,n in ipairs(h.folk) do bind(i,j,n);draw(people[i][j],0) end
  if i==6 then groves[i].ray=Art.beast(region,anchors[u]+v(10,9,0)) end
 end
end
local function location(i,j)
 local a=people[i][j];return a and a.torso.Position or anchors[i-4]
end
function F.focus(i,tick)
 return location(i,1+math.floor(tick/240)%#people[i])
end
function F.loss(where)
 if not s or (where-anchors[3]).Magnitude>210 then return end
 local h=village(7);h.health=math.max(0,h.health-9)
end
local function setGoal(n,kind,goal,target)
 n.activity=kind;n.goal={x=goal.X,y=goal.Y,z=goal.Z};n.target=target;n.arrived=nil;n.walking=false
end
local function gather(a,tick,food)
 local h=village(a.i);local n=a.n;local d=math.huge;local found
 for j,r in ipairs(h.nodes) do
  if r.stock>0 and food==(j%2==1) and (not r.held or r.held==a.j or tick>(r.untilTick or 0)) then
   local cost=(pos(r)-pos(n)).Magnitude+(5-r.stock)*2
   if cost<d then d=cost;found=j end
  end
 end
 if not found then return false end
 local r=h.nodes[found];r.held=a.j;r.untilTick=tick+63
 setGoal(n,food and "Foraging" or "Gathering",pos(r),found);return true
end
local function annexSite(i)
 local g=site(i,5,27)
 if i==6 then return true end -- existing aquatic building plane
 for _,offset in ipairs({v(-8,0,-8),v(8,0,-8),v(-8,0,8),v(8,0,8)}) do
  local q=t.R.ground(g.X+offset.X,g.Z+offset.Z)
  if not q or math.abs(q.Y-g.Y)>3 then return false end
 end
 return true
end
local function readyAdult(n)
 return not n.young and not n.cargo and n.hunger>=64 and n.rest>=50 and not n.lessonHost
end
local function teacherReady(a,b,technique)
 local n,m=a.n,b
 return n~=m and readyAdult(n) and readyAdult(m) and not n.knowledge[technique]
  and m.knowledge[technique] and (m.practice[technique] or 0)>=6
  and (not m.goal or m.activity=="Resting") and (pos(n)-pos(m)).Magnitude<=70
end
local function lessonOffer(a,teacherId)
 local h=village(a.i);local technique=discoveries[a.i-4]
 for j,m in ipairs(h.folk) do
  if (not teacherId or m.id==teacherId) and teacherReady(a,m,technique) then return j,m end
 end
end
local function beginLesson(a,tick,teacherId)
 local j,m=lessonOffer(a,teacherId);if not m then return false end
 local n=a.n
 m.lessonHost={student=n.id,untilTick=tick+100};m.goal=nil;m.target=nil;m.arrived=nil;m.walking=false;m.activity="Teaching"
 setGoal(n,"Learning",pos(m),j);n.lessonUntil=tick+100;n.lessonTeacher=m.id
 return true
end
local function finishLesson(a,tick)
 local n=a.n;local h=village(a.i);local m=h.folk[n.target];local technique=discoveries[a.i-4]
 if not m or m.id~=n.lessonTeacher or not m.lessonHost or m.lessonHost.student~=n.id then return false end
 local valid=n.arrived and tick-n.arrived>=18 and tick<=(n.lessonUntil or 0) and tick<=m.lessonHost.untilTick and not n.young and not m.young
  and n.hunger>=45 and m.hunger>=45 and n.rest>=25 and m.rest>=25 and not n.knowledge[technique]
  and m.knowledge[technique] and (m.practice[technique] or 0)>=6 and (pos(n)-pos(m)).Magnitude<=2
 m.lessonHost=nil
 if not valid then return false end
 n.knowledge[technique]={tick=tick,method="instruction",teacher=m.id,sourceTick=m.knowledge[technique].tick}
 n.lessons=(n.lessons or 0)+1;h.lessons=(h.lessons or 0)+1
 n.rest=math.max(0,n.rest-8);m.rest=math.max(0,m.rest-8)
 record(a.i,n.name.." learned "..technique.." from "..m.name.." through direct instruction; practice still required.")
 return true
end
local function studyReady(a,tick)
 local n=a.n;local h=village(a.i);local technique=discoveries[a.i-4]
 return readyAdult(n) and h.levels[3]==3 and h.stock>0 and tick>=(h.trial or 0)
  and (a.i~=5 or n.focus>=36) and (a.i~=8 or n.rest>65)
  and ((n.practice[technique] or 0)<6 or h.goods<6)
end
local function nodeAvailable(a,tick,food)
 for _,r in ipairs(village(a.i).nodes) do
  if r.stock>0 and food==(_%2==1) and (not r.held or r.held==a.j or tick>(r.untilTick or 0)) then return true end
 end
 return false
end
local function offers(a,tick)
 local n=a.n;local h=village(a.i);local out={}
 if not readyAdult(n) or h.food<4 then return out end
 if studyReady(a,tick) then out[#out+1]="practice" end
 for _,m in ipairs(h.folk) do if teacherReady(a,m,discoveries[a.i-4]) then out[#out+1]="learn:"..m.id end end
 if h.stock<12 and nodeAvailable(a,tick,false) then out[#out+1]="gather_stock" end
 if h.food<13 and nodeAvailable(a,tick,true) then out[#out+1]="gather_food" end
 if #out>0 then out[#out+1]="defer" end
 return out
end
local function modelChoice(a,tick)
 local n=a.n;local m=n.modelIntent;n.modelIntent=nil
 if not m then return false end
 local found=false;for _,key in ipairs(offers(a,tick)) do if key==m.choice then found=true end end
 if not found or tick>m.expires or tick<m.at or m.choice=="defer" then
  n.lastModelOutcome={id=m.id,choice=m.choice,run=m.run,tick=tick,stage=m.choice=="defer" and "deferred" or "not dispatched",completed=false};return false
 end
 local ok=false
 if m.choice=="practice" then setGoal(n,a.i==8 and "Through the archive" or "Experimenting",site(a.i,3,18));ok=true
 elseif m.choice=="gather_stock" then ok=gather(a,tick,false)
 elseif m.choice=="gather_food" then ok=gather(a,tick,true)
 elseif m.choice:sub(1,6)=="learn:" then ok=beginLesson(a,tick,m.choice:sub(7)) end
 if ok then
  n.modelWork={id=m.id,choice=m.choice,started=tick,run=m.run};n.modelSelections=(n.modelSelections or 0)+1
 end
 return ok
end
local function choose(a,tick,priority)
 local i,n,j=a.i,a.n,a.j;local h=village(i)
 local c=anchors[i-4];local central=c+v(math.cos(j*2)*4,0,math.sin(j*2)*4)
 if n.cargo then setGoal(n,"Delivering",central);return end
 if n.hunger<64 and h.food>0 then setGoal(n,"Eating",central);return end
 if n.rest<35 or n.young then
  local home=j>5 and h.levels[5]==3 and 5 or 1
  setGoal(n,"Resting",h.levels[home]==3 and site(i,home,20) or central);return
 end
 if i==7 and (h.health<60 or priority=="Restore" and h.health<90) then setGoal(n,"Restoring",pos(h.nodes[(j*3)%12+1]));return end
 if h.food<4 or priority=="Food" and h.food<9 then
  if h.levels[2]==3 and tick>=(h.ripe or 0) then setGoal(n,"Picking",site(i,2,18));return end
  if gather(a,tick,true) then return end
 end
 if modelChoice(a,tick) then return end
 if beginLesson(a,tick) then return end
 local best,score
 for k=1,5 do
  local tier=h.levels[k]
  local needed=k<5 or (#h.folk>=5 and annexSite(i))
  if needed and tier<3 and (k<=2 or h.levels[1]+h.levels[2]>=5) and (not h.builder or tick>h.untilTick) then
   local w=(k==1 and 9 or k==2 and (h.food<5 and 10 or 5) or k==3 and 4 or k==5 and 7 or 3)+tier*3
   if k==3 then w+=n.genes.aptitude/50 end
   if priority=="Shelter" and (k==1 or k==5) or priority=="Study" and k==3 or priority=="Food" and k==2 then w+=6 end
   if not score or w>score then best,score=k,w end
  end
 end
 if best and h.stock>=2 then
  h.builder=j;h.untilTick=tick+75;setGoal(n,"Building",site(i,best,18),best);return
 end
 if i==6 and h.levels[3]>=2 and h.trust<3 and h.food>3 and j%2==1 then
  setGoal(n,"Taming",c+v(12,0,4));return
 end
 if h.stock<5 or h.stock<12 and (n.genes.aptitude>=50 or priority=="Works") then
  if gather(a,tick,false) then return end
 end
 if studyReady(a,tick) then
  setGoal(n,i==8 and "Through the archive" or "Experimenting",site(i,3,18));return
 end
 if h.levels[4]==3 and (h.goods>0 or priority=="Journey") and tick>=(h.travel or 0) then
  if i==6 then
   setGoal(n,"Surfacing",c+v(54,71,0))
  else setGoal(n,"Surveying",at(i,c.X+55*math.cos(n.turn),c.Z+55*math.sin(n.turn))) end
  return
 end
 if h.food<13 and gather(a,tick,true) then return end
 setGoal(n,"Resting",central)
end
local function study(a,h,n,tick)
 local i=a.i
 if h.stock<1 or i==5 and n.focus<25 or tick<(h.trial or 0) then return false end
 local technique=discoveries[i-4]
 if (n.practice[technique] or 0)>=6 and h.goods>=6 then return false end
 h.stock-=1;h.trial=tick+75;n.trained+=1
 local effort=1+(n.focus>70 and 1 or 0)+(n.genes.aptitude>=75 and 1 or 0)
 n.practice[technique]=(n.practice[technique] or 0)+effort
 h.progress+=effort
 if i==5 then n.focus-=20
 elseif i==7 then h.grafts+=1;h.health=math.min(100,h.health+7);n.graft=(n.graft or n.trait)%3+1
  if a.flower then a.flower.Color=({rgb(218,194,124),rgb(159,97,178),rgb(249,130,97)})[n.graft] end
 end
 if n.practice[technique]>=6 and not n.knowledge[technique] then
  n.knowledge[technique]={tick=tick,method="paid practice",effort=n.practice[technique]}
  h.found=h.found or technique
  record(i,n.name.." established "..technique.." through personal practice at "..plans[i-4][3]..".")
 end
 if (n.practice[technique] or 0)>=6 then
  if n.knowledge[technique] then n.knowledge[technique].practicedAt=tick end
  h.goods+=i==5 and n.affinity>80 and 2 or 1
 end
 return true
end
local function action(a,tick)
 local n=a.n;local i=a.i;local h=village(i);local k=n.activity
 local j=n.target;local completed=false
 if k=="Foraging" or k=="Gathering" then
  local r=h.nodes[j]
  if r.stock>0 and r.held==a.j then
   r.held=nil;r.stock-=1;r.regrow=tick+110
   if r.stock==0 then groves[i].tips[j].Transparency=1 end
   n.cargo=k=="Foraging" and "food" or "stock";n.load=k=="Foraging" and 2 or 1
   if i==7 and n.cargo=="stock" then h.health=math.max(0,h.health-3) end
   if i==6 and h.trust>=3 then n.load+=1 end
   completed=true
  end
 elseif k=="Delivering" and n.cargo then h[n.cargo]+=n.load;n.cargo=nil;n.load=nil
 elseif k=="Eating" and h.food>0 then h.food-=1;n.hunger=math.min(100,n.hunger+54)
 elseif k=="Resting" then n.rest=math.min(100,n.rest+(h.levels[1]==3 and 59 or 29))
 elseif k=="Restoring" then h.health=math.min(100,h.health+8);n.rest=math.min(100,n.rest+15)
 elseif k=="Taming" and h.food>2 and h.trust<3 then
  if (groves[i].ray.PrimaryPart.Position-a.torso.Position).Magnitude<13 then
   h.food-=1;h.trust+=1
   if h.trust==3 then h.rider=a.j;record(i,n.name.." persuaded the glassback ray to carry loads from the reef.") end
  end
 elseif k=="Picking" and tick>=(h.ripe or 0) then
  h.food+=i==6 and 6 or 4;h.ripe=tick+136;record(i,n.name.." picked "..forage[i-4].." for the communal store.")
 elseif k=="Building" and h.builder==a.j and h.stock>=2 and h.levels[j]<3 and (j~=5 or annexSite(i)) then
  h.stock-=2;h.levels[j]+=1;h.builder=nil
  rebuild(i,j)
  record(i,n.name..({" laid a foundation for "," framed "," completed "})[h.levels[j]]..plans[i-4][j].." with "..material[i-4]..".")
 elseif k=="Learning" then completed=finishLesson(a,tick)
 elseif k=="Through the archive" and h.stock>0 then
  n.rest=math.max(0,n.rest-28);setGoal(n,"Dreamwalking",pos(n));return
 elseif k=="Experimenting" or k=="Dreamwalking" then
  if k=="Dreamwalking" then
   local place=t.state.works[(a.j-1)%4+1]
   n.vision=place.account or place.progress or "The village is still finding its way."
   if n.hunger<45 or n.rest<18 then record(i,n.name.." woke too weak to keep the dream.")
   else completed=study(a,h,n,tick)==true end
  else completed=study(a,h,n,tick)==true end
 elseif k=="Surfacing" then
  setGoal(n,"Surveying",v(anchors[2].X+62,44,anchors[2].Z));return
 elseif k=="Surveying" and tick>=(h.travel or 0) then
  h.travel=tick+390;h.explored+=1
  if h.goods>0 and h.found and not h.shipment then
   h.goods-=1;h.dispatch=(h.dispatch or 0)+1
   local item=({"alloy","glass","resin","folios"})[i-4]
   local delay=math.ceil((anchors[i-4]-t.centers[4]).Magnitude/7)
   h.shipment={item=item,arrives=tick+delay,by=n.name,delay=delay}
   record(i,n.name.." sent "..yieldNames[i-4].." to the Hall of Salt.")
  end
 end
 if n.modelWork then
  n.lastModelOutcome={id=n.modelWork.id,choice=n.modelWork.choice,run=n.modelWork.run,tick=tick,completed=completed,stage=k};n.modelWork=nil
 end
 n.goal=nil;n.walking=false;n.target=nil;n.arrived=nil;n.turn+=1
end
local function expireIntent(n,tick)
 if n.modelIntent and tick>n.modelIntent.expires then
  local m=n.modelIntent;n.lastModelOutcome={id=m.id,choice=m.choice,run=m.run,tick=tick,stage="expired before dispatch",completed=false};n.modelIntent=nil
 end
end
function F.step(tick,advice)
 if tick%3~=0 then return end
 local hour=workspace:GetAttribute("HeelKawnVisualClock") or 12
 for i=5,8 do
  local h=village(i);local priority=advice(i,tick)
  if h.shipment and tick>=h.shipment.arrives then
   local imports=t.D.state.under.imports
   local item=h.shipment.item
   if h.shipment.back then
    h.treaties=(h.treaties or 0)+1
    if i==5 then h.stock=h.stock+3
    elseif i==6 then h.food=h.food+2
    elseif i==7 then h.health=math.min(100,h.health+10)
    else h.progress=h.progress+1 end
    record(i,"The Varkesh sent "..h.shipment.back.." in return for "..yieldNames[i-4]..".")
    h.shipment=nil
   else
    imports[item]=(imports[item] or 0)+1
    record(i,h.shipment.by.."'s gift reached the Hall of Salt.")
    local vault=t.D.state.under
    if vault.ore>=7 and vault.rail then
     vault.ore=vault.ore-1
     h.shipment.back=({"a sample of forge ore","a mineral filter for the kelp beds","a jar of fungal loam","a resonance tablet"})[i-4]
     h.shipment.arrives=tick+h.shipment.delay
    else h.shipment=nil end
   end
  end
  for j,r in ipairs(h.nodes) do
   if r.stock<5 and tick>=r.regrow then
    r.regrow=tick+(i==7 and h.health<46 and 350 or 140);r.stock+=1;groves[i].tips[j].Transparency=.25
   end
  end
  for j,a in ipairs(people[i]) do
   local n=a.n
   n.hunger=math.max(0,n.hunger-.29);n.rest=math.clamp(n.rest-(n.activity=="Dreamwalking" and .77 or .21),0,100)
   if n.young and tick-n.born>900 then n.young=nil;a.scale/=.72;a.m:ScaleTo(a.scale);record(i,n.name.." came of age.") end
   if i==6 and n.y>=37 and not n.goal then setGoal(n,"Diving",anchors[2]+v(48,9,0)) end
   if i==5 then
    local sun=hour>6 and hour<18
    n.affinity=math.min(500,n.affinity+(sun and .58 or 0));n.focus=math.clamp(n.focus+(sun and 1 or -.53),9,100)
   elseif i==6 then n.focus=math.clamp(n.focus+(n.y<37 and 1 or -4),10,100);if n.focus<43 then n.rest=math.max(0,n.rest-.95) end
   elseif i==7 then n.focus=h.health;n.rest=math.min(100,n.rest+(h.health>70 and .18 or 0))
   else n.focus=math.min(100,n.rest+5) end
   expireIntent(n,tick)
   if n.lessonHost and (tick>n.lessonHost.untilTick or n.hunger<45 or n.rest<25) then n.lessonHost=nil end
   if n.activity=="Learning" and tick>(n.lessonUntil or 0) then
    if n.modelWork then n.lastModelOutcome={id=n.modelWork.id,choice=n.modelWork.choice,run=n.modelWork.run,tick=tick,completed=false,stage="lesson timeout"};n.modelWork=nil end
    n.goal=nil;n.arrived=nil;n.target=nil
   end
   if n.lessonHost then n.activity="Teaching"
   elseif not n.goal then
    choose(a,tick,priority and priority.priority)
    if priority and n.activity then
     local seen={Food={Foraging=true,Picking=true},Shelter={Building=n.target==1 or n.target==5},Study={Experimenting=true,["Through the archive"]=true,Building=n.target==3},Journey={Surveying=true,Surfacing=true},Restore={Restoring=true}}
     if seen[priority.priority] and seen[priority.priority][n.activity] then
      h.observed={tick=tick,id=priority.traceId,text=n.name.." chose "..n.activity:lower().." after the review."}
     end
    end
   elseif n.arrived and tick-n.arrived>=(n.activity=="Dreamwalking" and 56 or i==6 and n.activity=="Surveying" and 39 or n.activity=="Resting" and 32 or n.activity=="Learning" and 18 or n.activity=="Building" and 16 or 7) then
    if (pos(n)-pos(n.goal)).Magnitude<1.3 then action(a,tick) else n.arrived=nil end
   end
   if a.last~=n.activity then a.tag.Text=n.name.."   ·   "..n.activity;a.last=n.activity end
  end
  if #h.folk<maxFolk and h.levels[1]==3 and (i~=7 or h.health>69 and h.grafts>0) then
   local parents=family(h,tick)
   if parents then
    local n=newborn(i,tick,parents)
    h.food-=3;h.nextBirth=tick+900;bind(i,#h.folk,n);record(i,n.name.." was born to "..n.lineage..".")
   end
  end
 end
end
function F.move(dt,tick,clock)
 for i=5,8 do
  local h=village(i)
  for _,a in ipairs(people[i]) do
   local n=a.n;local old=n.walking;n.walking=false
   if n.goal and not n.arrived then
    local goal=pos(n.goal);local d=goal-pos(n)
    local length=d.Magnitude
    if length<.5 then n.arrived=tick
    else
     local speed=(i==6 and ((n.practice[discoveries[2]] or 0)>=6 and 18 or 12) or 10)*(.68+n.focus*.0032)*(n.hunger<18 and .64 or 1)
     local ds=math.min(length,dt*speed)
     local nextp=pos(n)+d.Unit*ds
     if i==7 then
      local ground=at(i,nextp.X,nextp.Z)
      -- A steep lip must not strand an actor directly over the final point.
      if math.abs(goal.X-nextp.X)+math.abs(goal.Z-nextp.Z)>1 then nextp=ground end
     end
     if i==7 and math.abs(goal.X-nextp.X)+math.abs(goal.Z-nextp.Z)<.52 then nextp=goal end
     coords(n,nextp);n.heading=math.atan2(-d.X,-d.Z);n.steps=(n.steps or 0)+ds;n.walking=true
    end
   end
   if old or n.walking or i==6 or i==8 or i==5 and math.floor(clock*10)%9==0 then draw(a,clock) end
  end
  if i==6 then
   local ray=groves[i].ray
   local goal=(h.rider and location(i,h.rider) or anchors[2]+v(12,4,4))+v(math.cos(clock)*4,4,math.sin(clock)*4)
   local from=ray.PrimaryPart.Position;local d=goal-from
   if d.Magnitude>.1 then ray:PivotTo(CFrame.lookAt(from+ d.Unit*math.min(d.Magnitude,dt*18),goal+d.Unit)) end
  end
 end
end
-- Individual model choices share the existing single inference gate. The offer is
-- read-only; the next local decision must revalidate it before committing work.
function F.modelPacket(i,tick,run)
 local h=village(i)
 for offset=0,#h.folk-1 do
  local j=((h.modelCursor or 0)+offset)%#h.folk+1;local a=people[i][j];local n=a.n
  local choices=offers(a,tick)
  if #choices>=2 and not n.modelIntent and not n.modelWork and n.activity~="Learning" and n.activity~="Dreamwalking" then
   h.modelCursor=j
   return {site=i,identity=n.id,name=n.name,tick=tick,worldSession=run,options=choices,facts={food=h.food,stock=h.stock,goods=h.goods,hunger=n.hunger,rest=n.rest,focus=n.focus,technique=discoveries[i-4],practice=n.practice[discoveries[i-4]] or 0,known=n.knowledge[discoveries[i-4]]~=nil,lastOutcome=n.lastModelOutcome,temper=n.genes.temper,aptitude=n.genes.aptitude}}
  end
 end
end
function F.acceptModel(p,r,tick,run)
 if type(r)~="table" or r.unavailable or r.model~="qwen3.5:9b" or r.run~=run or p.worldSession~=run or r.actor~=p.identity or r.observed~=p.tick or tick<p.tick or tick-p.tick>360 or type(r.traceId)~="string" or #r.traceId~=32 or not r.traceId:match("^[0-9a-f]+$") or type(r.fingerprint)~="string" or #r.fingerprint<16 then return false end
 local found=false;for _,key in ipairs(p.options) do if key==r.choice then found=true end end
 if not found then return false end
 for _,n in ipairs(village(p.site).folk) do
  if n.id==p.identity and not n.modelIntent and not n.modelWork and (n.modelReceiptRun~=run or p.tick>(n.modelReceiptTick or -1)) then
   n.modelReceiptRun=run;n.modelReceiptTick=p.tick
   n.modelIntent={id=r.traceId,choice=r.choice,at=p.tick,expires=p.tick+360,run=run};return true
  end
 end
 return false
end
function F.facts(i)
 local h=village(i)
 local peopleNow={}
 local residents={}
 for _,p in ipairs(h.folk) do
  peopleNow[#peopleNow+1]=p.name.."   ·   "..p.activity
  local known={};for key in pairs(p.knowledge) do known[#known+1]=key end;table.sort(known)
  residents[#residents+1]={id=p.id,name=p.name,generation=p.generation,parents=p.parents,known=known,activity=p.activity,lessons=p.lessons or 0,modelSelections=p.modelSelections or 0,lastModelOutcome=p.lastModelOutcome}
 end
 local projects={}
 for j,level in ipairs(h.levels) do projects[j]=plans[i-4][j].."   "..level.."/3" end
 return {place=F.name(i),food=h.food,supplies=h.stock,people=peopleNow,projects=projects,discovered=h.found,residents=residents,housingCapacity=capacity(h),lessons=h.lessons or 0,latest=h.recent[1],forestHealth=i==7 and h.health or nil}
end
function F.observed(i,id)
 local o=village(i).observed
 return o and o.id==id and o.text or nil
end
function F.describe(i)
 local h=village(i);local f=F.facts(i);local u=i-4
 local more=({"Lifetime sunlight  ·  "..math.floor(h.folk[1].affinity).."     Heat  "..math.floor(h.folk[1].focus).."%","Underwater gardens   ·   Ray trust  "..h.trust.."/3","Grove health  "..h.health.."%   ·   Grafts  "..h.grafts,"Dream archive   ·   "..(h.folk[1].vision or "No recorded vision")})[u]
 local trained=0;local generations=0;local modelSelections=0
 for _,n in ipairs(h.folk) do if next(n.knowledge) then trained+=1 end;generations=math.max(generations,n.generation);modelSelections+=n.modelSelections or 0 end
 return "Residents "..#h.folk.." / "..capacity(h).." shelter places   ·   Generation "..generations.."   ·   Known techniques "..trained.."   ·   Lessons "..(h.lessons or 0).."   ·   Model undertakings "..modelSelections.."\n".."Food  "..h.food.."    "..material[u].."  "..h.stock.."    "..yieldNames[u].."  "..h.goods.."   ·   Exchanges  "..(h.treaties or 0).."\n"..more.."\n"..table.concat(f.projects,"    ·    ").."\n"..table.concat(f.people,"     ").."\n"..table.concat(h.recent,"\n",1,math.min(#h.recent,3))
end
return F
