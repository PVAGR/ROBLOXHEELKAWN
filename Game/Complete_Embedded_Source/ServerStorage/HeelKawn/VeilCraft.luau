-- Local silhouettes for the peoples beyond the charter towns.
local Art={}
local v,cf,rot,rgb=Vector3.new,CFrame.new,CFrame.Angles,Color3.fromRGB
local M=Enum.Material
local chalk=rgb(239,221,182);local silver=rgb(196,221,231);local dark=rgb(38,42,57)
local amber=rgb(245,173,71);local brass=rgb(167,114,57)
Art.hues={rgb(86,182,151),rgb(215,104,67),rgb(87,143,210),rgb(180,115,212),amber,rgb(89,210,209),rgb(123,180,90),rgb(186,154,244)}
local function part(root,n,at,size,c,mat,shape,alpha)
 local p=Instance.new("Part")
 p.Name=n;p.Size=size;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false
 p.CFrame=at;p.Color=c;p.Material=mat or M.SmoothPlastic;p.Transparency=alpha or 0
 if shape then p.Shape=shape end
 p.Parent=root
 return p
end
Art.part=part
local function model(root,name)
 local m=Instance.new("Model");m.Name=name;m.ModelStreamingMode=Enum.ModelStreamingMode.Atomic;m.Parent=root
 return m
end
Art.model=model
function Art.sign(p,text,y)
 local b=Instance.new("BillboardGui");b.Name="Name";b.MaxDistance=63;b.Size=UDim2.fromOffset(222,39);b.StudsOffset=v(0,y,0);b.Parent=p
 local x=Instance.new("TextLabel");x.Size=UDim2.fromScale(1,1);x.BackgroundTransparency=1;x.TextColor3=chalk;x.TextStrokeTransparency=.3
 x.TextSize=18;x.Font=Enum.Font.Garamond;x.Text=text;x.Parent=b
 return x
end
function Art.person(root,i,name,num,watch,genes)
 local m=model(root,name)
 local hue=Art.hues[i];local metal=watch and chalk or i==5 and brass or silver
 local skin=watch and rgb(171,145,122) or ({rgb(219,150,62),rgb(149,207,211),rgb(124,86,54),rgb(195,174,231)})[i-4]
 local coat=dark:Lerp(hue,.2+.08*(num%4))
 if not watch and genes then
  local tone=genes.pigment/100
  skin=skin:Lerp(tone<.5 and rgb(72,53,65) or chalk,math.abs(tone-.5)*.48)
  coat=coat:Lerp(hue,genes.temper/400)
 end
 local function p(n,x,y,z,w,h,d,c,mtr,a,b,curl,shape,opacity)
  return part(m,n,cf(x,y,z)*rot(a or 0,b or 0,curl or 0),v(w,h,d),c,mtr,shape,opacity or (i==8 and not watch and .17 or 0))
 end
 local tall=watch and 1.39 or i==5 and 1.19 or i==6 and .98 or 1.05
 if not watch and genes then tall=tall*(.90+genes.stature/500) end
 local torso=p("Tunic",0,0,0,1.66,1.84,.94,coat,M.Fabric)
 m.PrimaryPart=torso
 local a={m=m,torso=torso,wings={},legs={},arms={},scale=tall}
 m:SetAttribute("Keeper",watch==true);m:SetAttribute("People",i)
 a.tag=Art.sign(torso,name,3.54*tall)
 p("Face",0,1.48,-.07,1.22,1.15,1.04,skin,i==7 and not watch and M.Wood or M.SmoothPlastic)
 p("Collar",0,.82,.02,1.79,.31,1.03,hue,M.Fabric)
 p("Baldric",-.08,0,-.51,.24,2.03,.1,metal,M.Metal,0,0,-.67)
 p("Girdle",0,-.67,0,1.81,.28,1,metal,M.Metal)
 p("Gem",0,.46,-.67,.29,.29,.12,hue,M.Neon,0,0,.78)
 p("Hair",0,1.99,.06,1.34,.36,1.18,i==5 and not watch and rgb(172,76,35) or i==7 and not watch and rgb(45,88,54) or silver,M.Fabric)
 for _,s in ipairs({-1,1}) do
  p("Eye",s*.28,1.55,-.62,.21,.11,.088,watch and chalk or i==8 and silver or hue,M.Neon)
  a.legs[s]=p("Stride",s*.42,-1.74,0,.64,1.82,.73,coat,M.Fabric)
  a.arms[s]=p("Sleeve",s*1.04,-.02,0,.46,1.74,.65,skin,i==7 and not watch and M.Wood or M.SmoothPlastic)
  if watch then
   if i==1 then p("Antler",s*.75,2.52,0,.17,1.42,.22,hue,M.Wood,0,0,-s*.41)
   elseif i==2 then p("Ember fin",s*.54,2.4,0,.39,1.39,.51,brass,M.Metal,.54,0,-s*.24)
   elseif i==3 then p("Heron plume",s*.71,2.21,.38,.29,1.83,.37,silver,M.Fabric,.73,0,-s*.42)
   elseif i==4 then p("Salt shard",s*.65,2.15,0,.51,1.5,.48,hue,M.Glass,.23,.28,-s*.54)
   elseif i==5 then p("Sun ray",s*.91,2.35,-.03,.15,1.93,.18,amber,M.Metal,0,0,-s*.91)
   elseif i==6 then p("Coral ear",s*.88,1.62,.17,.38,1.45,1,hue,M.Glass,0,0,-s*.56)
   elseif i==7 then p("Bud",s*.71,2.36,.03,.91,1.67,.38,hue,M.Grass,0,0,-s*.61,Enum.PartType.Ball)
   else p("Moon horn",s*.72,2.59,0,.24,1.79,.24,silver,M.Metal,0,0,s*.24) end
   p("Mantle",s*.85,.65,0,.93,.45,1.18,metal,M.Metal,0,0,-s*.12)
   p("Streamers",s*.5,-1.29,.55,.85,2.77,.13,hue,M.Fabric,.21,0,s*.1)
   for j=0,6 do
    local x,y=s*(1.44+j*.54),.56+j*.35
    local q=p("Pinion",x,y,.81,.78,3.22-j*.207,.26,j%3==0 and hue:Lerp(chalk,.53) or chalk,M.Fabric,0,0,-s*(.32+j*.088),nil,.09)
    a.wings[#a.wings+1]={q,s,q.CFrame}
   end
  elseif i==5 then
   p("Copper lock",s*.64,1.51,.22,.26,1.48,.68,brass,M.Metal,-.11,0,s*.16)
   for j=0,2 do p("Sun fillet",s*(.13+.24*j),2.23+j*.1,0,.095,.53+j*.31,.13,amber,M.Metal,0,0,-s*(j+.5)*.18) end
   p("Vein",s*.59,.07,-.506,.066,.98,.06,amber,M.Neon,0,0,-s*.27)
   p("Pauldron",s*.97,.72,0,.83,.5,1.05,brass,M.Metal)
  elseif i==6 then
   p("Gill fan",s*.81,1.42,.08,.59,.76,.13,hue,M.Glass,0,0,-s*.55)
   for j=1,3 do p("Pearl",s*(.18+j*.125),1.32-j*.054,-.62,.065,.08,.095,silver,M.Neon) end
   p("Webbed palm",s*1.04,-.97,-.04,.63,.48,.19,hue,M.Glass,0,0,s*.39)
   p("Fin",s*.44,-2.47,.38,.78,.17,1.73,hue,M.Glass,-.2,0,s*.12)
  elseif i==7 then
   p("Heartwood",s*.43,.1,-.49,.48,1.42,.27,skin,M.Wood,0,0,-s*.2)
   p("Branch",s*.7,2.31,.12,.23,1.39,.22,skin,M.Wood,0,0,-s*.45)
   for j=0,3 do
    p("Leaf",s*(.83+j*.13),2.67+math.sin(j)*.37,.24*j-.24,.92,.52,.74,hue:Lerp(dark,.16*j),M.Grass,0,j,s*.46,Enum.PartType.Ball)
   end
   a.flower=p("Hereditary bloom",s*1.03,.83,0,.65,.58,.76,({chalk,amber,rgb(187,98,127)})[num%3+1],M.Fabric,0,0,0,Enum.PartType.Ball)
  else
   p("Moonsilk",s*.52,.43,.63,.72,3.46,.23,silver,M.Fabric,.22,0,s*.12,nil,.37)
   for j=1,3 do p("Crescent",s*(.41+j*.21),2.08+j*.17,0,.16,.57,.12,silver,M.Metal,0,0,-s*(1.3-j*.3)) end
   p("Veil",s*.66,1.12,.32,.17,1.88,.83,hue,M.Glass,.1,0,s*.13,nil,.48)
  end
 end
 if watch then
  for j=1,12 do local theta=j*math.pi/6
   p("Aureole",1.18*math.cos(theta),1.7+1.18*math.sin(theta),.81,.56,.085,.085,j%3==0 and hue or chalk,M.Neon,0,0,theta+math.pi/2)
  end
 end
 m:ScaleTo(tall)
 return a
end
function Art.pose(a,pos,heading,step,fly)
 local b=cf(pos)*rot(0,heading,0)
 a.m:PivotTo(b)
 local scale=a.scale
 for _,d in ipairs({-1,1}) do
  a.legs[d].CFrame=b*cf(d*.42*scale,-.81*scale,0)*rot(d*.53*step+(fly and .28 or 0),0,0)*cf(0,-.93*scale,0)
  a.arms[d].CFrame=b*cf(d*1.04*scale,.78*scale,0)*rot(-d*.49*step,0,d*(fly and .76 or .06))*cf(0,-.8*scale,0)
 end
 for _,f in ipairs(a.wings) do
  local ori=f[3]
  f[1].CFrame=b*rot(0,f[2]*(.45+.32*step),f[2]*step*.24)*cf(ori.Position*scale)*(ori-ori.Position)
 end
end
function Art.beast(root,pos)
 local m=model(root,"Glassback ray")
 local skin=rgb(54,114,136)
 m.PrimaryPart=part(m,"Body",cf(pos),v(3,1.23,5),skin,M.SmoothPlastic,Enum.PartType.Ball)
 for _,s in ipairs({-1,1}) do
  part(m,"Wing",cf(pos)*cf(s*2.09,.09,0)*rot(0,.27*s,.13*s),v(3.9,.28,3.57),skin,M.Slate,Enum.PartType.Ball)
  part(m,"Eye",cf(pos+v(s*.55,.45,-1.47)),v(.36,.35,.44),Art.hues[6],M.Neon,Enum.PartType.Ball)
 end
 part(m,"Spine",cf(pos+v(0,0,4)),v(.17,.17,5),silver,M.Metal)
 return m
end
function Art.build(root,i,slot,name,g,stage)
 local m=model(root,name);local b=cf(g)*rot(0,-(slot-1)*math.pi/2,0)
 local stone=({rgb(197,142,85),rgb(79,137,145),rgb(96,69,42),rgb(163,156,193)})[i-4]
 local mat=({M.Sandstone,M.Limestone,M.Wood,M.Marble})[i-4]
 local function p(n,x,y,z,w,h,d,color,mt,a,ang,tilt,shape)
  return part(m,n,b*cf(x,y,z)*rot(a or 0,ang or 0,tilt or 0),v(w,h,d),color or stone,mt or mat,shape)
 end
 local hue=Art.hues[i]
 local bed=p("Plinth",0,.5,0,16,1,15)
 bed.CanCollide=true;bed.CanQuery=true
 if stage>=2 then
  for _,x in ipairs({-6.5,6.5}) do for _,z in ipairs({-6,6}) do
   p("Pier",x,5,z,1.43,10,1.39)
   p("Capital",x,9.5,z,2.04,.7,2.04,hue,M.Metal)
   if i==6 or i==7 then
    for k=1,4 do p(i==6 and "Branching coral" or "Crown",x+1.81*math.cos(k),9+.79*k,z+math.sin(k)*2,3.56,2.81,3.58,hue:Lerp(stone,k*.15),i==7 and M.Grass or M.Slate,0,k,0,Enum.PartType.Ball) end
   end
  end end
  for j=-1,1 do p("Rear screen",j*4,4,-6,3.8,7.5,.42,stone:Lerp(dark,.28)) end
  p("Beam",0,9.98,6,15.6,1,1)
 end
 if stage==3 then
  if i==5 then
   for n=1,5 do p("Solar terrace",0,10.12+n*.8,0,19-n*2,.84,18-n*2,n==5 and brass or stone) end
   p("Sun lens",0,15,0,3.4,3.4,3.4,amber,M.Glass,0,0,0,Enum.PartType.Ball)
  elseif i==6 then
   for n=1,6 do p("Nacre vault",0,10+n*.76,0,19-n*2,1.27,19-n*2,hue:Lerp(silver,n*.1),M.Glass,0,0,0,Enum.PartType.Ball) end
  elseif i==7 then
   for _,s in ipairs({-1,1}) do p("Bough",s*3.9,12.71,0,10,.74,18,hue,M.Grass,0,0,-s*.55) end
  else
   for n=-5,5 do
    p("Vault",n*1.53,13.15-.095*n*n,0,2.1,.97,18,hue:Lerp(dark,.25+.03*math.abs(n)),M.Slate,0,0,-n*.118)
   end
   for _,s in ipairs({-1,1}) do p("Spire",s*6.51,12,6,.69,5,.68,silver,M.Metal) end
  end
  for n=-1,1 do
   if slot==1 or slot==5 then p("Sleeping mat",n*3,1.3,-3,2.51,.62,5,hue,M.Fabric)
   elseif slot==2 then p("Cultivation trough",n*3,1.71,-3,2.45,1.47,5,stone);p("Plant",n*3,3,-3,2,2.4,2,hue,M.Grass,0,0,.6,Enum.PartType.Ball)
   elseif slot==3 then p("Instrument",n*3,2.8,-3,1.7,3.51,1.7,hue,M.Metal,0,n,.3)
   else p("Archive",n*3,3.5,-4,2.8,5,1.5,brass,M.WoodPlanks) end
  end
  Art.sign(p("Crest",0,8.14,6.58,2,2,.28,hue,M.Metal,0,0,.78),name,2.7)
 end
 return m
end
return Art
