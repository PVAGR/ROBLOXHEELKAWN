-- Private Creator correspondence. No task, reward, world action or scripted text.
local B={}
local LIMIT=128
local function validVillage(v) return type(v)=='string' and #v>0 and #v<=160 end
local function text(v,n)
 if type(v)~='string' then return nil end
 if #v>n then return nil end
 if utf8.len(v)==nil then return nil end
 return v
end
local function number(v)
 return type(v)=='number' and v==v and math.abs(v)<1e12 and v or nil
end
local function scalar(v)
 if type(v)=='boolean' then return v end
 return number(v) or text(v,240)
end
-- Limit and detach personal observations; never read settlement-global knowledge.
local function clean(v,depth)
 if type(v)~='table' then return scalar(v) end
 if depth<=0 then return nil end
 local out,n={},0
 for k,x in pairs(v) do
  if type(k)=='string' and #k<=64 then
   local value=clean(x,depth-1)
   if value~=nil then out[k]=value;n=n+1;if n>=12 then break end end
  end
 end
 return out
end
local function eligible(p)
 return p and p.alive==true and not p.isPlayer and type(p.identityKey)=='string' and #p.identityKey>0 and #p.identityKey<=160 and p.model~=nil
end
function B.new()
 return {mounts={},mountRefs={},rows={},nextId=1,evicted=0,attempts=0,silence=0,errors=0,discarded=0,cursor=0,readyAt=0,personal=setmetatable({},{__mode='k'}),status='Awaiting local intelligence'}
end
function B.snapshot(p,tick,rows)
 local spark=p.spark or {};local brain=spark.genesis or {};local e={}
 for i=math.max(1,#(spark.events or {})-5),#(spark.events or {}) do
  local r=spark.events[i];if type(r)=='table' then e[#e+1]={tick=number(r.tick),kind=text(r.kind,100),data=clean(r.data,2)} end
 end
 local known={};for _,r in pairs(spark.places or {}) do
  if type(r)=='table' and number(r.tick) then known[#known+1]={tick=r.tick,resource=text(r.resource,80),name=text(r.name,100),amount=number(r.amount),visits=number(r.visits),x=number(r.x),y=number(r.y),z=number(r.z)} end
 end
 table.sort(known,function(a,b)return a.tick>b.tick end);while #known>6 do table.remove(known) end
 local previous
 for i=#rows,1,-1 do if rows[i].authorId==p.identityKey then previous={tick=rows[i].observedTick,text=rows[i].text};break end end
 local projects={};for k,v in pairs(spark.projects or {}) do if type(k)=='string' and #k<=64 and type(v)=='table' then projects[k]={status=text(v.status,80),reason=text(v.reason,240),blocker=text(v.blocker,240)} end end
 return {identity=p.identityKey,name=text(p:fullName(),160) or p.identityKey,tick=tick,needs=clean(p.needs,1),traits=clean(p.traits,1),skills=clean(p.skills,1),activity=p.task and text(p.task.type,80),ownInventory=clean(p.inventory,1),knownPlaces=known,projects=clean(projects,2),personalEvents=e,lastDecision=clean(brain.lastDecision,1),lastOutcome=clean(brain.lastOutcome,1),lastReview=clean(brain.lastReview,1),previousLetter=previous}
end
function B.choose(s,people,now,available)
 if s.pending or now<s.readyAt or #people==0 then return nil end
 for i=1,#people do
  s.cursor=s.cursor%#people+1;local p=people[s.cursor]
  if eligible(p) and (not available or available(p)) and now>=(s.personal[p] or 0) then return p end
 end
 return nil
end
function B.begin(s,p,tick,now)
 if s.pending or not eligible(p) then return nil end
 local snapshot=B.snapshot(p,tick,s.rows)
 local r={person=p,village=B.village(p),identity=p.identityKey,body=p.model,epoch=p.controlEpoch or 0,bodyEpoch=p.bodyEpoch or 0,snapshot=snapshot}
 s.pending=r;s.attempts=s.attempts+1;s.personal[p]=now+120;s.readyAt=now+20;s.status='Local model considering whether to write'
 return r
end
function B.finish(s,r,result,now,enabled)
 if s.pending~=r then return false end
 s.pending=nil;s.readyAt=math.max(s.readyAt,now+5)
 local p=r.person
 if not enabled or not eligible(p) or B.village(p)~=r.village or p.identityKey~=r.identity or p.model~=r.body or (p.controlEpoch or 0)~=r.epoch or (p.bodyEpoch or 0)~=r.bodyEpoch then
  s.discarded=s.discarded+1;s.status='Stale response discarded';return false
 end
 if type(result)~='table' or type(result.write)~='boolean' or not text(result.model,100) or result.model=='' or not text(result.text,1600) or (result.write and not result.text:match('%S')) or (not result.write and result.text~='') then
  s.errors=s.errors+1;s.readyAt=math.max(s.readyAt,now+30);s.status='Local model unavailable or invalid response; no letter created';return false
 end
 if not result.write then s.silence=s.silence+1;s.status='Available; individual chose silence';return true end
 -- Keep the exact model output and detached input for inspection. No factual endorsement.
 local row={id=s.nextId,village=r.village,authorId=r.identity,author=r.snapshot.name,observedTick=r.snapshot.tick,text=result.text,model=result.model,evidence=r.snapshot,traceId=text(result.traceId,32),contextDigest=text(result.contextDigest,64)}
 s.nextId=s.nextId+1;s.rows[#s.rows+1]=row
 if #s.rows>LIMIT then table.remove(s.rows,1);s.evicted=s.evicted+1 end
 s.status='Available; letter received';return true
end
function B.export(s)
 if #s.rows==0 and s.evicted==0 and next(s.mountRefs)==nil then return nil end
 return {version=1,nextId=s.nextId,evicted=s.evicted,rows=table.clone(s.rows),mountRefs=table.clone(s.mountRefs)}
end
function B.restore(s,data)
 if data==nil then return true end
 if type(data)~='table' or data.version~=1 or type(data.rows)~='table' or #data.rows>LIMIT or not number(data.nextId) or data.nextId%1~=0 or data.nextId<1 or not number(data.evicted) or data.evicted%1~=0 or data.evicted<0 then return false end
 local prev=0;local rows={}
 for _,r in ipairs(data.rows) do
  if type(r)~='table' or not number(r.id) or r.id%1~=0 or r.id<=prev or r.id>=data.nextId or not text(r.authorId,160) or not text(r.author,160) or not text(r.text,1600) or not r.text:match('%S') or not text(r.model,100) or not number(r.observedTick) or type(r.evidence)~='table' or r.evidence.identity~=r.authorId or r.evidence.tick~=r.observedTick then return false end
  rows[#rows+1]=r;prev=r.id
 end
 if data.nextId~=(#rows>0 and prev+1 or 1) or data.evicted+#rows~=data.nextId-1 then return false end
 local refs={};if data.mountRefs~=nil then
  if type(data.mountRefs)~='table' then return false end
  local n=0;for v,r in pairs(data.mountRefs) do n=n+1;if n>128 or not validVillage(v) or type(r)~='table' or not number(r.id) or r.id<1 or r.id%1~=0 or not text(r.incarnation,160) or (r.kind~=nil and r.kind~='wall' and r.kind~='post' and r.kind~='stockpile_shed') or (r.side~=nil and r.side~=1 and r.side~=-1) then return false end;refs[v]={id=r.id,incarnation=r.incarnation,kind=r.kind,side=r.side} end
 end
 s.mountRefs=refs;s.rows=rows;s.nextId=data.nextId;s.evicted=data.evicted;return true
end
function B.page(s,before,village)
 local rows={};local total=0;local more=false
 for i=#s.rows,1,-1 do local r=s.rows[i];if not village or (r.village or 'founding')==village then total=total+1;if not before or r.id<before then if #rows<8 then rows[#rows+1]=r else more=true end end end end
 return {rows=rows,nextBefore=more and rows[#rows].id or nil,total=total,evicted=s.evicted,attempts=s.attempts,silence=s.silence,errors=s.errors,discarded=s.discarded,status=s.status}
end
function B.enabled()
 return game:GetService('RunService'):IsStudio() and #game:GetService('Players'):GetPlayers()==1 and game:GetService('Workspace'):GetAttribute('HeelKawnCreatorBoardDisabled')~=true
end
function B.step(s,people,tick,brain,weather,available)
 if not B.enabled() then s.status='Disabled';return end
 if not brain.available('letter') then return end
 local now=os.clock();local p=B.choose(s,people,now,available);if not p then return end
 local r=B.begin(s,p,tick,now);if not r then return end
 r.snapshot.worldSession=brain.session();r.snapshot.actionReceipts=brain.receipts(p);r.snapshot.weather=weather
 if not brain.reserve('letter') then B.finish(s,r,nil,now,B.enabled());return end
 task.spawn(function()
  local ok,result=pcall(brain.request,'letter',r.snapshot)
  brain.release()
  B.finish(s,r,ok and result or nil,os.clock(),B.enabled() and (not available or available(p)))
 end)
end
-- A single physical correspondence fixture per actual settlement. No jobs,
-- resources, or fabricated resident actions. Mounts only follow completed buildings.
function B.village(p) return tostring(p.settlementId or 'founding') end
function B.mountLive(s,v,construction)
 local m=s.mounts[v]
 if not m or not m.part or not m.part.Parent then return false end
 local c=construction.getComponent(m.id)
 return c~=nil and c.progress>=1 and c.incarnation==m.incarnation and construction.creatorBoardHost(c.id)==m.part.Parent
end
function B.mountPlan(s,candidates,construction,create)
 -- The first accepted host wins. Later houses never replace a valid board.
 for v,m in pairs(s.mounts) do
  if not B.mountLive(s,v,construction) then if m.part then m.part:Destroy() end;s.mounts[v]=nil end
 end
 table.sort(candidates,function(a,b)
  local ar=s.mountRefs[a.village];local br=s.mountRefs[b.village]
  local ap=ar and ar.id==a.id and ar.incarnation==a.incarnation and 0 or 1
  local bp=br and br.id==b.id and br.incarnation==b.incarnation and 0 or 1
  if ap~=bp then return ap<bp end
  if a.order~=b.order then return a.order<b.order end
  if a.id~=b.id then return a.id<b.id end
  return a.village<b.village
 end)
 local occupied={};for _,m in pairs(s.mounts) do occupied[m.id]=true end
 for _,a in ipairs(candidates) do
  if validVillage(a.village) and not s.mounts[a.village] and not occupied[a.id] then
   local c=construction.getComponent(a.id);local host=construction.creatorBoardHost(a.id)
   if c and c.progress>=1 and c.incarnation==a.incarnation and host and host.Parent then
    local part=create(host,a)
    if part and part.Parent==host then
     s.mounts[a.village]={id=a.id,incarnation=a.incarnation,part=part};s.mountRefs[a.village]={id=a.id,incarnation=a.incarnation,kind=a.kind,side=a.side or 1};occupied[a.id]=true
    end
   end
  end
 end
end
function B.mountVisual(host,a,onClick)
 local old=host:FindFirstChild('HeelKawnCreatorBoardFixture')
 if old then old:Destroy() end
 local part=Instance.new('Part');part.Name='HeelKawnCreatorBoardFixture';part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=true;part.Material=Enum.Material.WoodPlanks;part.Color=Color3.fromRGB(105,73,42)
 local shed=a.kind=='stockpile_shed';local post=a.kind=='post';local width=math.min(5.2,host.Size.X*.78);if shed or post then width=4.2 end
 part.Size=Vector3.new(width,2.55,.18)
 local y=math.clamp(3.1-host.Size.Y/2,-host.Size.Y/2+1.3,math.max(-host.Size.Y/2+1.3,host.Size.Y/2-1.3))
 local side=a.side or 1
 if shed then part.CFrame=host.CFrame*CFrame.new(host.Size.X/2+.16,2.25,0)*CFrame.Angles(0,-math.pi/2,0)
 else part.CFrame=host.CFrame*CFrame.new(0,y,side*(host.Size.Z/2+.13))*CFrame.Angles(0,side==1 and math.pi or 0,0) end
 part:SetAttribute('CreatorBoardVillage',a.village);part:SetAttribute('CreatorBoardHost',a.id)
 local surface=Instance.new('SurfaceGui');surface.Name='Inscription';surface.Face=Enum.NormalId.Front;surface.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;surface.PixelsPerStud=65;surface.LightInfluence=.15;surface.Parent=part
 local background=Instance.new('Frame');background.Size=UDim2.fromScale(1,1);background.BackgroundColor3=Color3.fromRGB(68,45,27);background.BorderSizePixel=0;background.Parent=surface
 local inset=Instance.new('Frame');inset.Position=UDim2.fromScale(.04,.07);inset.Size=UDim2.fromScale(.92,.86);inset.BackgroundColor3=Color3.fromRGB(185,149,96);inset.BorderSizePixel=0;inset.Parent=background
 local label=Instance.new('TextLabel');label.Size=UDim2.fromScale(1,.68);label.BackgroundTransparency=1;label.Font=Enum.Font.Garamond;label.TextColor3=Color3.fromRGB(55,36,21);label.TextScaled=true;label.TextWrapped=true;label.Text="CREATOR'S\nBOARD";label.Parent=inset
 local hint=Instance.new('TextLabel');hint.Position=UDim2.fromScale(0,.7);hint.Size=UDim2.fromScale(1,.22);hint.BackgroundTransparency=1;hint.Text='Read correspondence';hint.Font=Enum.Font.GothamMedium;hint.TextScaled=true;hint.TextColor3=Color3.fromRGB(55,36,21);hint.Parent=inset
 local detector=Instance.new('ClickDetector');detector.MaxActivationDistance=160;detector.Parent=part;detector.MouseClick:Connect(function(player)onClick(player,a.village)end)
 local offset=host.CFrame:ToObjectSpace(part.CFrame)
 local connection=host:GetPropertyChangedSignal('CFrame'):Connect(function() if part.Parent==host then part.CFrame=host.CFrame*offset end end)
 part.Destroying:Connect(function() connection:Disconnect() end)
 part.Parent=host;return part
end

return B
