local passed=0
local function test(name,fn)
 local ok,why=xpcall(fn,debug.traceback)
 assert(ok,name..'  '..tostring(why));passed=passed+1;print('PASS',name)
end
local bench={type='workbench',id=45,position=V(10,63),incarnation='actual-1',progress=1}
local lookup={getComponent=function(id)if id==bench.id then return bench end end,validIncarnation=function(v)return type(v)=='string' end}
local function actor()
 local p={spark={},inventory={wood=1,stone=0,fiber=1},identityKey='founder:01',controlEpoch=2,bodyEpoch=8,model={PrimaryPart={Position=V(0,63)}},alive=true}
 function p:sparkState()return self.spark end
 function p:hasTool()return false end
 function p:knowsTechnique()return false end
 function p:fullName()return 'Test Founder' end
 return p
end
local function remember(p)
 Memory.plan(p,{returnBenchId=45,returnBenchIncarnation='actual-1',productionKind='tool',productionCost={wood=1,stone=2,fiber=1}},10)
end
local opts={helpAutonomous=function(p)return p.alive and not p.isPlayer end,facilityDeferred=function()return false end,productionCapacity=function()return true end,productionMaterial=function()return {type='mine'}end}
local fit={hunger=.92,energy=.85,warmth=.8}
local function revisit(p,t)return Memory.followUp(p,{curiosity=.8,industriousness=.9},t,lookup,opts,p.needs or fit)end
test('Sightings stay with the observer, expire and keep only four distinct benches',function()
 local p=actor();local q=actor()
 for i=1,5 do Memory.see(p,{type='workbench',id=40+i,progress=1,incarnation='actual-1'},9)end
 Memory.see(p,bench,10);assert(#p.spark.benchSightings==4 and not q.spark.benchSightings)
 local n=0;local function inc(c)assert(c==bench);n=n+1 end
 Memory.recall(p,1209,lookup,inc);Memory.recall(p,1211,lookup,inc);assert(n==1)
 bench.incarnation='replacement';Memory.recall(p,11,lookup,inc);assert(n==1);bench.incarnation='actual-1'
end)
test('No return without material gain. Partial gain offers more gathering',function()
 local p=actor();remember(p);assert(not revisit(p,11));p.inventory.stone=1
 local d=revisit(p,12);assert(d.type=='mine' and d.benchFollowUp and d.returnBenchId==45 and not p.task)
 assert(not revisit(p,13))
end)
test('Ready return is an elective offer at original cost. No item or stock mutation',function()
 local p=actor();remember(p);p.inventory.stone=2
 local d=revisit(p,25)
 assert(d.type=='benchCraft' and d.componentIncarnation==bench.incarnation and d.componentId==45 and d.productionCost.wood==1 and d.productionCost.fiber==1 and d.productionCost.stone==2)
 assert(not p.task and not p.inventory.tools and p.inventory.stone==2 and p.inventory.wood==1 and p.inventory.fiber==1)
end)
test('Return rejected after body, identity, control, bench, progress, distance or time changes',function()
 for _,change in ipairs({function(p)p.identityKey='new'end,function(p)p.bodyEpoch=99 end,function(p)p.controlEpoch=17 end,function(p)p.model.PrimaryPart.Position=V(320,63)end,function()bench.incarnation='new'end,function()bench.progress=.8 end})do
  local p=actor();remember(p);p.inventory.stone=2;change(p)
  assert(not revisit(p,26));bench.incarnation='actual-1';bench.progress=1
 end
 local p=actor();remember(p);p.inventory.stone=2;assert(not revisit(p,161) and not revisit(p,9))
end)
test('Hunger, energy, warmth, child, direct control and existing contracts outrank bench return',function()
 for _,change in ipairs({function(p)p.isPlayer=true end,function(p)p.isChild=true end,function(p)p.spark.artisan={order={status='accepted'}} end,function(p)p.needs={hunger=0}end,function(p)p.needs={hunger=1,energy=.1}end,function(p)p.needs={hunger=1,energy=1,warmth=.1}end})do
  local p=actor();remember(p);p.inventory.stone=2;change(p);assert(not revisit(p,26))
 end
end)
test('Seed and generic timber requests share a weight without duplicating the same trip',function()
 local rows={};local tree={}
 Survival.timberOption(rows,{type='chop',seedGather=true,resourceTarget=tree,weight=.66})
 Survival.timberOption(rows,{type='chop',resourceTarget=tree,weight=.85})
 Survival.timberOption(rows,{type='chop',weight=.5,quarryTimber=true});assert(rows[1].quarryTimber and rows[1].seedGather)
 assert(#rows==1 and rows[1].weight==.85 and rows[1].resourceTarget==tree)
 Survival.timberOption(rows,{type='chop',resourceTarget={},weight=.7});assert(#rows==2)
end)
local function exercise()
 local p=actor()
 local root=new('Part',workspace);root.Position=V(0,63)
 p.model.PrimaryPart=root;p.humanoid=new('Humanoid',workspace);p.humanoid.WalkSpeed=12
 p.task={type='construct'};p.authorityRoot=root;p.authorityMode='server';p.physicsAuthorityReady=true
 local dest=root.Position+V(1.1);p.navigation={path={dest},index=1}
 local rs={PreSimulation=signal('step')};local K={}
 local counts={};local ctrl={count=function(s)counts[s]=(counts[s] or 0)+1 end,bodyRadius=function()return 1.1 end}
 K.navigationStandingAdvance=function(_,goal)return goal end;K.navigationAdvance=K.navigationStandingAdvance
 Approach.start(K,ctrl,rs)
 return p,ctrl,K,rs.PreSimulation,dest,counts
end
test('Short approach walks toward target and stops after measured progress, without moving the root directly',function()
 local p,s,c,e,d,k=exercise();local h=p.humanoid;local root=p.authorityRoot
 assert(s.closeStep(p,d,12));e:Fire(.016)
 assert(root.Position==V(0,63) and h.WalkSpeed<=3.5 and h.MoveDirection.X>.99 and k.closeStepStarted==1)
 root.Position=V(.8,63);e:Fire(.016)
 assert(h.MoveDirection==Vector3.zero and h.WalkSpeed==12 and not p.moveTarget and k.closeStepEnded==1)
end)
test('Obstacle, water gap, pause, path replacement, frame overrun and manual transfer cancel short commands',function()
 for _,change in ipairs({function(p,s,c)c.navigationAdvance=noop end,function(p,s,c)c.navigationStandingAdvance=noop end,function(p,s)p.humanoid.FloorMaterial=Enum.Material.Air end,function(p,s)s.clockFault=true end,function(p,s)s.committedSpeed=0 end,function(p)p.navigation.path={} end,function(p)p.isPlayer=true end,function(p)p.task={}end,function(p)p.moveTarget=nil end,function()return .2 end})do
  local p,s,c,e,d=exercise()
  assert(s.closeStep(p,d,12));e:Fire(.02);local dt=change(p,s,c);e:Fire(dt or .02);assert(p.humanoid.MoveDirection.Magnitude==0)
 end
end)
test('Far, vertical, airborne, replaced body and direct player never gain short-step authority',function()
 local p,s,c,e,d=exercise()
 assert(not s.closeStep(p,d+V(8),12) and not s.closeStep(p,d+V(0,.5),12))
 p.isPlayer=true;assert(not s.closeStep(p,d,12));p.isPlayer=false;p.physicsAuthorityReady=false;assert(not s.closeStep(p,d,12))
 p.physicsAuthorityReady=true;assert(s.closeStep(p,d,12));p.bodyEpoch=99;p.humanoid=new('Humanoid',workspace);p.humanoid.WalkSpeed=14
 e:Fire(.02);assert(p.humanoid.WalkSpeed==14 and p.humanoid.MoveDirection==Vector3.zero)
end)
Survival.stockQuantity=function(v)return type(v)=='number' and v>=0 and v%1==0 end
test('Sharing one wood conserves all quantities and preserves berries and stone',function()
 local inv={wood=8,stone=9,berries=6};local pool={wood=59,stone=4,food=0}
 local a,b,d=Survival.commitDelivery({inventory=inv},pool,60,6,{wood=7,stone=9})
 assert(a==1 and b==0 and d==0 and inv.wood==7 and inv.stone==9 and inv.berries==6 and pool.wood==60 and pool.stone==4 and pool.food==0)
 a=Survival.commitDelivery({inventory=inv},pool,60,6,{wood=6,stone=9});assert(a==0 and inv.wood==7)
end)
test('Shortage, full stock and invalid reserves never mint or take a unit',function()
 local p={inventory={wood=0,stone=1,berries=1}};local stock={wood=10,stone=2,food=8}
 assert(not Survival.commitDelivery(p,stock,60,1,{wood=-1,stone=1}))
 local a=Survival.commitDelivery(p,stock,60,1,{wood=0,stone=1});assert(a==0 and stock.wood==10 and p.inventory.wood==0)
end)
test('Guide requires a real two-stone balance or a completed tool',function()
 assert(#P.STEPS==9 and not P.milestone(P.STEPS[4],{stone=10,carriedStone=1}))
 assert(P.milestone(P.STEPS[4],{stone=10,carriedStone=2}) and P.milestone(P.STEPS[4],{tool=12}))
 assert(not P.milestone(P.STEPS[5],{stone=10,carriedStone=2}) and not P.milestone(P.STEPS[5],{tool=false}))
 local p={isPlayer=true,observerMode=true};simTick=56;Survival.journeyStep(p,'wood');assert(not p.firstJourney)
 p.observerMode=false;Survival.journeyStep(p,'wood');simTick=60;Survival.journeyStep(p,'wood');assert(p.firstJourney.wood==56)
end)
test('Book omits depleted and distant nodes, respects private evidence and never grants resources',function()
 local p=actor();local q=actor();q.identityKey='test2';q.observedDecision={tick=8,selected='chop',reason='forestry: plant seeds'}
 local function node(x,n)local a=new('Part',workspace);a.Position=V(x,63);new('NumberValue',a,'Wood').Value=n;return a end
 local tree=node(34,4);local stock=node(85,0)
 local S={counts={},sharedFoodSource=function()return {wood=30,stone=1,food=1},stock end}
 local function read()return Book.view(p,{p,q},10,{node(5,0),tree,node(610,9)},{},{},S,{count=function()return 3 end}) end
 local a=read()
 assert(a.living==1 and #a.people==1 and not a.people[1].choice and not a.stock and a.places.wood.position==tree.Position)
 p.observerMode=true;a=read();assert(a.people[1].choice:find('plant seeds') and a.stock.wood==30 and tree.Wood.Value==4)
 tree.Wood.Value=0;assert(not read().places.wood)
end)
test('Workshop opening requires all six actual records. Use counts stay separate from component counts',function()
 local p=actor();local S={counts={},workshop={x=10,y=60,z=20},sharedFoodSource=noop}
 S.workshopSteps=function()return {[6]={kind='workbench'}}end
 local records={};for i=1,6 do records[i]={progress=1,position=V(i,63)}end
 S.workshopState=function()if records[6].progress<1 then return 6,records[6],'building' end end
 S.workshopRecord=function(_,i)return records[i]end
 local function read()return Book.view(p,{p},20,{},{},{},S,{count=function()return 6 end,getComponentType=noop}) end
 records[6].progress=.75;assert(read().workshop:find('75%%'))
 records[6].progress=1;assert(read().workshop:find('0 verified uses'))
 S.counts.dedicatedWorkshopUses=2;assert(read().workshop:find('2 verified uses'))
 records[2]=nil;assert(not read().workshop:find('Open'))
end)
test('Field book and tutorial fit the available viewport at supported desktop scales',function()
 for _,size in ipairs({{800,540},{1024,576},{1280,720},{1366,768},{1920,1080},{2560,1440}})do
  for _,expanded in ipairs({true,false})do
   for _,dim in ipairs({{724,448},{620,456},{454,538},{528,440},{490,432},{620,664}})do
    local l=P.layout(size[1],size[2],false,{},13,expanded);local scale=P.fit(l,dim[1],dim[2],1)
    assert(dim[1]*scale<=l.modalWidth+.01 and dim[2]*scale<=l.modalHeight+.01)
   end
  end
 end
end)
print('Boundary groups passed',passed)
