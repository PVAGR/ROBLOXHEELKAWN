-- Hearth | private server genome. The next draw is determined by this world's saved seed and personal draw cursor.
local D={}
local names={"Common","Uncommon","Rare","Epic","Legendary","Mythical","Divine","Primordial"}
local weights={6000,2500,1000,350,110,32,7,1}
local slots={"Body","Mind","Heart","Gift"}
local styles={{"Oak","Reed"},{"Cartographer","Artisan"},{"Steward","Keeper"},{"Sunforge","Moonwell"}}
local roles={{"woodcutting","foraging"},{"building","tooling"},{"trading","farming"},{"building","farming"}}
local odds={}
for i,w in ipairs(weights) do odds[i]=names[i].." "..tostring(w/100).."%" end
local function nextInt(g,n)
 g.cursor=(g.cursor*48271)%2147483647
 return 1+math.floor(g.cursor*n/2147483647)
end
local function allele(g,i)
 local roll=nextInt(g,10000)
 for rank,w in ipairs(weights) do
  roll=roll-w
  if roll<=0 then return {rank=rank,style=nextInt(g,#styles[i])} end
 end
 error("Incomplete rarity table")
end
local function draw(g,i)
 local a=allele(g,i)
 return {a=a,b=allele(g,i)}
end
function D.ensure(p)
 if not p.heritage then
  local id=game:GetService("HttpService"):GenerateGUID(false)
  local seed=1
  for k=1,#id do seed=(seed*131+string.byte(id,k))%2147483646 end
  local g={version=1,cursor=seed+1,genes={},practice=0,credits=2,serial=0,worked={},builds=0}
  for i=1,4 do g.genes[i]=draw(g,i) end
  p.heritage=g
 end
 return p.heritage
end
function D.birth(child,left,right)
 local g=D.ensure(child)
 local a,b=D.ensure(left),D.ensure(right)
 g.line={left.name,right.name};g.mutations=0
 for i=1,4 do
  local function inherit(from)
   if nextInt(g,100)==1 then g.mutations=g.mutations+1;return allele(g,i) end
   local key=nextInt(g,2)==1 and "a" or "b"
   return table.clone(from.genes[i][key])
  end
  local l,r=inherit(a),inherit(b)
  if nextInt(g,2)==1 then l,r=r,l end
  g.genes[i]={a=l,b=r}
 end
end
local gifts={{building=true,tooling=true},{trading=true,building=true},{farming=true,foraging=true},{hunting=true,woodcutting=true}}
function D.train(p,skill,n)
 local g=p.heritage
 if not g or n<=0 then return n end
 local mult=(gifts[p.ancestry] and gifts[p.ancestry][skill]) and 120 or 100
 for i,pair in ipairs(g.genes) do
  local v=pair.a
  if roles[i][v.style]==skill and (i~=4 or g.builds>=3) then mult=mult+4+2*v.rank end
 end
 if skill=="building" then g.builds=math.min(3,g.builds+1) end
 -- A cycle requires real building and two distinct supporting disciplines.
 if skill=="building" or skill=="tooling" or skill=="woodcutting" or skill=="foraging" or skill=="farming" then
  if not g.worked[skill] then g.worked[skill]=true;g.practice=g.practice+1 end
  if g.worked.building and g.practice>=3 then
   g.cycles=(g.cycles or 0)+1
   local gift=g.genes[4].a
   -- Expressing a talent takes a complete course of practice, even after a redraw.
   if not g.awake and g.cycles>=(gift.rank>=3 and 1 or 2) and g.builds>=2 then
    g.awake=styles[4][gift.style]
    g.strength=gift.rank
   end
   g.credits=math.min(5,g.credits+1);g.worked={};g.practice=0
  end
 end
 return n*mult/100
end
function D.choose(p,cmd,index,serial)
 local g=D.ensure(p)
 if serial~=g.serial then return false,"Refresh your lineage first." end
 if cmd=="draw" then
  if g.pending or g.credits<1 or type(index)~="number" or index%1~=0 or index<0 or index>4 then return false,"Resolve your preview or earn another chance." end
  local preview={}
  for i=1,4 do preview[i]=(index==0 or index==i) and draw(g,i) or {a=table.clone(g.genes[i].a),b=table.clone(g.genes[i].b)} end
  g.pending=preview;g.credits=g.credits-1
 elseif g.pending and (cmd=="keep" or cmd=="accept") then
  if cmd=="accept" then
   local old,new=g.genes[4].a,g.pending[4].a
   if old.style~=new.style or old.rank~=new.rank then g.awake=nil;g.strength=nil;g.cycles=0;g.worked={};g.practice=0 end
   g.genes=g.pending
  end
  g.pending=nil
 else return false,"No matching preview." end
 g.serial=g.serial+1
 return true
end
function D.view(p)
 local g=D.ensure(p)
 local function rows(set)
  if not set then return nil end
  local t={}
  for i,pair in ipairs(set) do
   local v=pair.a
   t[i]=styles[i][v.style].."  /  "..names[v.rank].."\n+"..(4+2*v.rank).."% "..roles[i][v.style].." practice"..(i==4 and (g.awake and set==g.genes and " · awakened" or " · training") or "")
  end
  return t
 end
 local worked={}
 for _,k in ipairs({"building","woodcutting","foraging","tooling","farming"}) do if g.worked[k] then table.insert(worked,k) end end
 return {type="hearth",serial=g.serial,current=rows(g.genes),preview=rows(g.pending),credits=g.credits,odds=table.concat(odds,"   "),work=table.concat(worked,", "),builds=g.builds}
end
return D
