-- Server-only. The ledger is plain checkpoint data. No trade payload comes from a client.
local Trade={}
-- The existing credit field stores whole Taur. Do not reset or rescale old saves.
function Trade.coins(amount)
 return tostring(amount).." Taur"
end
local V,F,rgb=Vector3.new,CFrame.new,Color3.fromRGB
local goods={Timber="wood",Stone="stone",Berries="berries",Fiber="fiber"}
local supply={"wood","stone","berries","fiber"}
local function account(state,key)
 local a=state.accounts[key]
 if not a then a={credit=0,stored=0};state.accounts[key]=a end
 return a
end
local function lot(state,tick)
 local item=state.lot
 if not item or tick>=state.expires or state.stock[item]<2 then return nil end
 return item,math.max(2,4-math.floor((tick-state.opened)/12))
end
local function plans(name,state,tick)
 local stack=goods[name]
 if stack then
  return "Sell 1 "..stack.." for "..Trade.coins(1),"Buy 1 "..stack.." for "..Trade.coins(1),state.stock[stack].." available"
 elseif name=="Auction House" then
  local item,price=lot(state,tick)
  if item then return "Take 2 "..item.." for "..Trade.coins(price),nil,"Price drops every 12 ticks" end
  return "Check next lot",nil,"Awaiting surplus"
 elseif name=="Sleeping Lodge" then return "Rest for 1 wood",nil,"Recover energy"
 elseif name=="Smithy" then return "Repair most worn tool",nil,"Uses its normal repair materials"
 elseif name=="Woodworking" then return "Order or collect pickaxe","Cancel to locker","3 wood / "..#(state.bench or {}).." waiting"
 elseif name=="Cookhouse" then return "Eat for 2 berries",nil,"Meals: "..state.stock.food.." / Cooking: "..#(state.kitchen or {})
 elseif name=="Healing Sanctuary" then return "Treat for 1 fiber + 1 berry",nil,"Wounds and warmth"
 elseif name=="Storage Shelter" then return "Store 1 wood","Withdraw 1 wood","Personal storage"
 else return "Buy meal for "..Trade.coins(2),nil,state.stock.food.." meals available" end
end
local function take(p,key,n)
 if (p.inventory[key] or 0)<n then return false end
 p.inventory[key]-=n;return true
end
local function purchase(p,a,stock,item,n,cost)
 if not item or stock[item]<n then return false,"Awaiting deliveries" end
 if a.credit<cost then return false,"Sell supplies at the stalls for Taur" end
 if p:freeFor(item)<n then return false,"Pack full" end
 p.inventory[item]=(p.inventory[item] or 0)+n
 stock[item]-=n;a.credit-=cost
 return true,"Bought "..n.." "..item.." for "..Trade.coins(cost)
end
local function repair(p,api)
 local tool,limit,cost
 for _,v in ipairs(p.inventory.tools or {}) do
  local max,materials=api.repairSpec(v.type)
  if max and materials and v.durability and v.durability<(v.maxDurability or max) and (not tool or v.durability<tool.durability) then
   tool,limit,cost=v,v.maxDurability or max,materials
  end
 end
 if not tool then return false,"No worn field tool" end
 for item,n in pairs(cost) do if (p.inventory[item] or 0)<n then return false,"Repair needs "..n.." "..item end end
 p:ensureArtifact(tool,limit)
 for item,n in pairs(cost) do p.inventory[item]-=n end
 tool.durability=limit;tool.repairs=(tool.repairs or 0)+1
 tool.lastRepair={actor="Root Sanctuary Smithy",tick=api.tick(),materials=table.clone(cost)}
 return true,"Repaired "..tool.type
end
-- Queues hold only save-safe data. Materials leave circulation at acceptance.
-- A finished tool stays on the owner's ticket until a successful pickup.
local function woodworking(state,p,key,a,cancel,api)
 state.bench=state.bench or {}
 local q=state.bench
 if cancel then
  if not a.pickaxe then return false,"No pending order" end
  if a.stored>27 then return false,"Make room for 3 wood in storage" end
  for i,job in ipairs(q) do
   if job.owner==key then table.remove(q,i);break end
  end
  a.pickaxe=nil;a.stored+=3
  return true,"Cancelled. 3 wood returned to your locker"
 end
 if a.pickaxe=="ready" then
  -- The original craft routine checks pack capacity, knowledge and tool ownership.
  local before=p.inventory.wood or 0
  p.inventory.wood=before+3
  local ok,line=api.craft(p)
  p.inventory.wood=before
  if not ok then return false,line end
  a.pickaxe=nil
  return true,"Collected wooden pickaxe"
 end
 if a.pickaxe then return false,"Still working. Check your Taur log" end
 if #q>=8 then return false,"Bench queue full" end
 if p:fieldTool("Pickaxe","woodPickaxe") then return false,"Already carrying a working pickaxe" end
 if not take(p,"wood",3) then return false,"Bring 3 wood" end
 a.pickaxe="queued"
 table.insert(q,{owner=key,left=6})
 return true,"Reserved 3 wood. Return here to collect"
end
local function transact(state,p,key,name,secondary,api)
 local stock=state.stock
 local a=account(state,key)
 local item=goods[name]
 if item then
  if secondary then
   if state.lot==item and stock[item]<=2 then return false,"Final pair reserved for auction" end
   return purchase(p,a,stock,item,1,1)
  end
  if stock[item]>=40 then return false,"Store full" end
  if not take(p,item,1) then return false,"Bring 1 "..item end
  stock[item]+=1;a.credit+=1
  return true,"Sold 1 "..item.." for "..Trade.coins(1)
 elseif name=="Merchant Stall" then
  return purchase(p,a,stock,"food",1,2)
 elseif name=="Auction House" then
  local lotItem,cost=lot(state,api.tick())
  if not lotItem then return false,"No surplus lot" end
  local ok,line=purchase(p,a,stock,lotItem,2,cost)
  if ok then state.lot=nil;state.expires=api.tick()+12 end
  return ok,line
 elseif name=="Woodworking" then return woodworking(state,p,key,a,secondary,api)
 elseif name=="Smithy" then return repair(p,api)
 elseif name=="Storage Shelter" then
  if secondary then
   if a.stored==0 then return false,"Your locker is empty" end
   if p:addItem("wood",1)~=1 then return false,"Pack full" end
   a.stored-=1
  else
   if a.stored>=30 then return false,"Locker full" end
   if not take(p,"wood",1) then return false,"Bring wood" end
   a.stored+=1
  end
  return true,"Locker holds "..a.stored.." wood"
 elseif name=="Sleeping Lodge" then
  if p.needs.energy>=.98 then return false,"Already rested" end
  if not take(p,"wood",1) then return false,"Bring 1 wood for the fire" end
  p.needs.energy=math.min(1,p.needs.energy+.45)
  return true,"Rested by the fire"
 elseif name=="Cookhouse" then
  if p.needs.hunger>=.98 then return false,"Already full" end
  if not take(p,"berries",2) then return false,"Bring 2 berries" end
  p.needs.hunger=math.min(1,p.needs.hunger+.55)
  return true,"Ate a hot meal"
 elseif name=="Healing Sanctuary" then
  local hum=p.model:FindFirstChildOfClass("Humanoid")
  if not hum or hum.Health<=0 then return false,"Cannot treat" end
  if hum.Health>=hum.MaxHealth and p.needs.warmth>=.98 then return false,"No treatment needed" end
  if (p.inventory.berries or 0)<1 or not take(p,"fiber",1) then return false,"Bring 1 fiber and 1 berry" end
  p.inventory.berries-=1;hum.Health=math.min(hum.MaxHealth,hum.Health+25)
  p.needs.warmth=math.min(1,p.needs.warmth+.45)
  return true,"Treated and warmed"
 end
 return false,"Closed"
end
-- Receipts are private. Snapshot the actual inventory changes, including
-- ingredients consumed by tool and treatment services that charge no coins.
local tracked={"wood","stone","berries","fiber","food"}
-- Count only assets in sanctuary custody. Kitchen and tool tickets hold
-- inputs until completion. Locker transfers never count as stall sales.
local function countAssets(state)
 local totals=table.clone(state.stock)
 totals.Taur=0
 totals.berries+=2*#(state.kitchen or {})
 local players,residents,lockers,orders=0,0,0,0
 for key,a in pairs(state.accounts) do
  totals.Taur+=a.credit
  if string.sub(key,1,9)=="resident:" then residents+=a.credit else players+=a.credit end
  lockers+=a.stored
  if a.pickaxe then orders+=1 end
 end
 totals.wood+=lockers+orders*3
 return totals,players,residents,lockers,orders
end
local function books(state,tick)
 if not state.books then
  local opening=countAssets(state)
  state.books={since=tick,opening=opening,expected=table.clone(opening),issued=0,spent=0,
   sales=0,purchases=0,tools=0,meals=0,discrepancies=0}
 end
 return state.books
end
function Trade.audit(state,tick)
 local b=books(state,tick)
 local actual,players,residents,lockers,orders=countAssets(state)
 local errors={}
 for _,k in ipairs({"Taur","wood","stone","berries","fiber","food"}) do
  local delta=actual[k]-b.expected[k]
  if delta~=0 then table.insert(errors,k.." "..string.format("%+d",delta)) end
 end
 local mismatch=table.concat(errors,", ")
 if mismatch~="" and mismatch~=b.mismatch then
  b.discrepancies+=1
  b.lastFault={tick=tick,change=mismatch}
 end
 b.mismatch=mismatch
 b.last={tick=tick,actual=actual,players=players,residents=residents,lockerWood=lockers,orders=orders}
 return b
end
function Trade.act(state,p,key,name,secondary,api)
 local b=books(state,api.tick())
 local a=account(state,key)
 local balance,stored=a.credit,a.stored
 local before={}
 for _,item in ipairs(tracked) do before[item]=p.inventory[item] or 0 end
 local lotItem,lotPrice
 if name=="Auction House" then lotItem,lotPrice=lot(state,api.tick()) end
 local ok,line=transact(state,p,key,name,secondary,api)
 if not ok then return false,line end
 local deltaCoins=0
 if goods[name] then
  deltaCoins=secondary and -1 or 1
  b.expected[goods[name]]+=deltaCoins
 elseif name=="Merchant Stall" then
  deltaCoins=-2;b.expected.food-=1
 elseif name=="Auction House" then
  deltaCoins=-lotPrice;b.expected[lotItem]-=2
 elseif name=="Storage Shelter" then
  b.expected.wood+=secondary and -1 or 1
 elseif name=="Woodworking" and a.pickaxe=="queued" then
  b.expected.wood+=3
 end
 b.expected.Taur+=deltaCoins
 if deltaCoins>0 then b.issued+=deltaCoins;b.sales+=1 end
 if deltaCoins<0 then b.spent-=deltaCoins;b.purchases+=1 end
 local changes={}
 if name=="Woodworking" and a.pickaxe==nil and not secondary then
  b.tools+=1;b.expected.wood-=3
 end
 for _,item in ipairs(tracked) do
  local delta=(p.inventory[item] or 0)-before[item]
  if delta~=0 then table.insert(changes,string.format("%+d %s",delta,item)) end
 end
 if a.stored~=stored then table.insert(changes,string.format("%+d stored",a.stored-stored)) end
 a.receipts=a.receipts or {}
 table.insert(a.receipts,1,{tick=api.tick(),place=name,summary=line,goods=table.concat(changes,", "),delta=a.credit-balance,balance=a.credit})
 if #a.receipts>20 then table.remove(a.receipts) end
 return true,line
end
function Trade.wallet(state,key,details,tick,p,staff)
 local a=state and state.accounts[key]
 local status
 if a and a.pickaxe then
  status="Woodworking / Ready to collect"
  for i,job in ipairs(state.bench or {}) do
   if job.owner==key then status="Woodworking / Position "..i.." / "..job.left.." work steps left";break end
  end
 end
 local balance=a and a.credit or 0
 local view={type="sanctuaryWallet",order=status,balance=balance,stored=a and a.stored or 0,
  receipts=details and a and a.receipts or nil}
 if not details or not tick or not state then return view end
 local stock=state.stock
 local lines={"ROOT SANCTUARY    /    Prices at tick "..tick}
 local merchant=staff and staff["Merchant Stall"]
 if merchant==false then
  table.insert(lines,"Merchant off duty. Check back when the stall opens.")
 elseif stock.food==0 then
  local missing=math.max(0,2+(state.lot=="berries" and 2 or 0)-stock.berries)
  table.insert(lines,"Meals sold out. "..(staff and staff.Cookhouse==false and "The cook is off duty." or #(state.kitchen or {})>0 and "A batch is cooking." or missing>0 and ("The kitchen needs "..missing.." more berries.") or "Ingredients ready."))
 elseif balance<2 then
  table.insert(lines,"Sell "..(2-balance).." more unit(s) to afford a meal.")
 elseif p and p:freeFor("food")<1 then
  table.insert(lines,"Free pack space before buying a meal.")
 else
  table.insert(lines,"You can afford a meal. Buy at the Merchant Stall and eat from your pack.")
 end
 table.insert(lines,"Merchant Stall   /   2 Taur per packed meal   /   "..stock.food.." ready")
 table.insert(lines,"Cookhouse   /   Eat immediately for 2 berries")
 table.insert(lines,"\nCOUNTERS    /    Sell or buy one unit for 1 Taur")
 for _,name in ipairs({"Timber","Stone","Berries","Fiber"}) do
  local item=goods[name]
  local available=math.max(0,stock[item]-(state.lot==item and 2 or 0))
  local note=staff and staff[name]==false and "off duty" or (available.." for sale"..(stock[item]>=40 and " / store full" or ""))
  table.insert(lines,name.."   /   "..note..(p and ("   /   carrying "..(p.inventory[item] or 0)) or ""))
 end
 local item,cost=lot(state,tick)
 if item then table.insert(lines,"Auction   /   2 "..item.." for "..cost.." Taur") end
 local expected=balance
 local earned,spent=0,0
 for _,r in ipairs(view.receipts or {}) do
  if r.balance~=expected or type(r.delta)~="number" or expected-r.delta<0 then view.mismatch=true;break end
  expected-=r.delta
  earned+=math.max(0,r.delta);spent+=math.max(0,-r.delta)
 end
 table.insert(lines,"\nRECENT RECEIPTS   /   "..#(view.receipts or {}).." of up to 20")
 if view.mismatch then table.insert(lines,"Balance mismatch. Review the receipts below.")
 elseif view.receipts and #view.receipts>0 then
  table.insert(lines,string.format("Opening %d   +   earned %d   -   spent %d   =   %d Taur",expected,earned,spent,balance))
 else table.insert(lines,"No transactions recorded yet.") end
 view.market=table.concat(lines,"\n")
 return view
end
function Trade.new()
 return {stock={wood=0,stone=0,fiber=0,berries=0,food=0},accounts={},expires=0,cooked=0,trades=0}
end
function Trade.plan(state,tick,staff)
 if state.productionTick==tick then return end
 local b=books(state,tick)
 state.productionTick=tick
 local stock=state.stock
 state.kitchen=state.kitchen or {}
 local kitchen=state.kitchen
 if not staff or staff.Cookhouse then
  if #kitchen>0 then
   kitchen[1]-=1
   if kitchen[1]<=0 then
    table.remove(kitchen,1)
    stock.food+=1;state.cooked+=1
    b.expected.berries-=2;b.expected.food+=1;b.meals+=1
   end
  end
  local held=state.lot=="berries" and 2 or 0
  if stock.berries>=held+2 and #kitchen<3 and stock.food+#kitchen<6 then
   stock.berries-=2
   table.insert(kitchen,4)
  end
 end
 local work=state.bench and state.bench[1]
 if work and (not staff or staff.Woodworking) then
  work.left-=1
  if work.left<=0 then
   state.accounts[work.owner].pickaxe="ready"
   table.remove(state.bench,1)
  end
 end
 if tick>=state.expires then
  local best
  for _,item in ipairs(supply) do
   if stock[item]>=3 and (not best or stock[item]>stock[best]) then best=item end
  end
  state.lot=best;state.opened=tick;state.expires=tick+(best and 36 or 4)
 elseif state.lot and stock[state.lot]<2 then state.lot=nil;state.expires=tick+4 end
end
local function keeper(hub,d,i)
 local m=Instance.new("Model");m.Name=d.name.." attendant";m.ModelStreamingMode=Enum.ModelStreamingMode.Atomic
 local brass=rgb(211,146,66)
 local shade=({rgb(65,118,103),rgb(107,83,138),rgb(160,72,47),rgb(50,96,131)})[1+i%4]
 local function shape(name,x,y,z,w,h,depth,col,mat)
  local p=Instance.new("Part");p.Name=name;p.Anchored=true;p.CanTouch=false;p.CanCollide=false;p.CanQuery=false
  p.Size=V(w,h,depth);p.CFrame=d.frame*F(x,y,z);p.Color=col;p.Material=mat or Enum.Material.Metal;p.Parent=m
  return p
 end
 for _,side in ipairs({-1,1}) do
  shape("Boot",side*.53,.55,0,.72,1.1,.85,brass)
  shape("Joint",side*1.12,2.1,0,.46,1.45,.55,brass)
  shape("Hand",side*1.12,1.43,-.23,.55,.55,.84,shade)
 end
 shape("Coat",0,2,0,1.82,2.1,1.14,shade,Enum.Material.Wood)
 shape("Sash",0,1.38,0,1.93,.24,1.23,brass)
 local head=shape("Mask",0,3.9,0,1.75,1.6,1.42,rgb(67,43,34),Enum.Material.Wood)
 for _,side in ipairs({-1,1}) do
  shape("Eye",side*.38,4,-.73,.24,.34,.12,rgb(255,216,121),Enum.Material.Neon)
 end
 shape("Cap",0,4.89,0,1.92,.48,1.62,shade)
 shape("Brim",0,4.65,0,2.48,.16,2.04,brass)
 -- Merchandise appears only for units in the ledger. Keep the display fixed
 -- to the counter when the attendant turns to a customer.
 if goods[d.name] then
  d.display={}
  local palette={Timber=rgb(141,88,45),Stone=rgb(112,121,132),Fiber=rgb(185,149,76),Berries=rgb(181,44,57)}
  for unit=1,5 do
   local piece=shape("Stock sample",2.12*(unit-3),4.12,-3,1.08,.87,.93,palette[d.name],Enum.Material.SmoothPlastic)
   if d.name=="Berries" then piece.Shape=Enum.PartType.Ball
   elseif d.name=="Stone" then piece.Material=Enum.Material.Slate
   elseif d.name=="Timber" then piece.Material=Enum.Material.Wood;piece.Shape=Enum.PartType.Cylinder;piece.Size=V(1.5,.75,.75)
   else piece.Material=Enum.Material.Fabric end
   piece.Transparency=1;piece.Parent=hub;d.display[unit]=piece
  end
 end
 local g=Instance.new("BillboardGui");g.Size=UDim2.fromOffset(230,48);g.StudsOffsetWorldSpace=V(0,3,0);g.MaxDistance=44;g.Parent=head
 local l=Instance.new("TextLabel");l.Size=UDim2.fromScale(1,1);l.BackgroundColor3=rgb(27,36,33);l.BackgroundTransparency=.18
 l.Font=Enum.Font.Garamond;l.TextColor3=rgb(255,229,176);l.TextSize=17;l.TextWrapped=true;l.Parent=g
 m.WorldPivot=d.frame;m.Parent=hub
 m:SetAttribute("Role","Sanctuary attendant")
 m:SetAttribute("IndependentResident",false)
 d.body=m;d.head=head;d.label=l;d.prompts={};d.index=i
end
local function needsBerries(state)
 local held=state.lot=="berries" and 2 or 0
 return state.stock.food+#(state.kitchen or {})<2 and state.stock.berries<held+2
end

function Trade.seekBerries(state,p,a,keep)
 return needsBerries(state) and (not a or a.credit<8) and p.needs.hunger>=.65
  and (p.inventory.berries or 0)<=(keep.berries or 0)+2 and p:freeFor("berries")>0
end

function Trade.interest(state,api,p,d,a,keep)
  local coins=a and a.credit or 0
  local inv=p.inventory
  if d.name=="Merchant Stall" then
   if coins>=2 and state.stock.food>0 and p.needs.hunger<.75
    and (inv.food or 0)==0 and (inv.berries or 0)<2 and p:freeFor("food")>=1 then
    return 3+(1-p.needs.hunger)*3
   end
  else
   local item=goods[d.name]
   local plan=p.spark and p.spark.productionAim
   if item and plan and not plan.finished and plan.expires>api.tick() then
    local need=plan.cost[item] or 0
    local have=inv[item] or 0
    local spendable=coins-(p.needs.hunger<.65 and 2 or 0)
    local reserved=state.lot==item and 2 or 0
    if need>have and spendable>=1 and state.stock[item]>reserved and p:freeFor(item)>=1 then
     return 2.5+math.min(2,need-have),plan.started
    end
    if need>=have then return nil end
   end
   local reserve=keep[item] or 0
   if item=="berries" then
    local held=state.lot=="berries" and 2 or 0
    local short=needsBerries(state)
    -- Offer only surplus. Keep two raw meals plus any promised ingredients.
    if short and p.needs.hunger>=.65 and coins<8 and (inv.berries or 0)>reserve+2 then
     return 4+(state.stock.berries>held and 1 or 0)
    end
    reserve=math.max(10,reserve+2)
   end
   if item and coins<8 and state.stock[item]<6 and (inv[item] or 0)>reserve then
    return (6-state.stock[item])*.45+(coins<2 and 1 or 0)
   end
  end
 end

function Trade.open(hub,stations,saved,api)
 local state=saved or Trade.new()
 local cooldown={}
 -- Observation only. Keep this out of the saved ledger and all NPC decisions.
 local trail,staffNow={},{}
 local seen=setmetatable({},{__mode="k"})
 local function note(line)
  table.insert(trail,1,"t"..api.tick().."   "..line)
  if #trail>12 then table.remove(trail) end
 end
 local function recall(p)
  local memory=seen[p]
  if not memory or memory.owner~=p.identityKey or memory.body~=p.model or memory.control~=p.controlEpoch then
   memory={owner=p.identityKey,body=p.model,control=p.controlEpoch};seen[p]=memory
  end
  return memory
 end
 local function report(p,event,count)
  if p.isPlayer then return end
  local memory=recall(p)
  if event=="harvest" then
   memory.harvest={tick=api.tick(),count=count}
  elseif event=="ate" and memory and memory.purchase then
   note(p:fullName().." ate prepared food after buying at t"..memory.purchase.." / fullness "..math.round(p.needs.hunger*100).."%")
   memory.purchase=nil
  end
 end
 local function overview()
  local held=state.lot=="berries" and 2 or 0
  local ready=state.stock.food
  local queue=#(state.kitchen or {})
  local need=math.max(0,2+held-state.stock.berries)
  local status
  if ready>0 then status=staffNow["Merchant Stall"] and "Meals available for 2 Taur" or "Meals ready / merchant off duty"
  elseif not staffNow.Cookhouse then status="Cooking paused / cook off duty"
  elseif queue>0 then status="Cooking / "..state.kitchen[1].." work steps left"
  elseif need>0 then status="Kitchen needs "..need.." more berries"..(held>0 and " / auction holds two" or "")
  else status="Ingredients ready" end
  return {status=status,stock=string.format("%d berries in store     /     %d cooking     /     %d meals ready",state.stock.berries,queue,ready),rows=table.clone(trail)}
 end
 local function refresh(d,tick)
  local first,second,note=plans(d.name,state,tick)
  if d.display then
   for i,p in ipairs(d.display) do p.Transparency=i<=state.stock[goods[d.name]] and 0 or 1 end
  end
  for j,prompt in ipairs(d.prompts) do prompt.ActionText=j==1 and first or second end
  if os.clock()>(d.untilTime or 0) then d.label.Text=d.name.."\n"..note end
 end
 for i,d in ipairs(stations) do
  keeper(hub,d,i)
  local _,second=plans(d.name,state,api.tick())
  for j=1,second and 2 or 1 do
   local prompt=Instance.new("ProximityPrompt")
   prompt.Name="Service"..j;prompt.ObjectText=d.name;prompt.MaxActivationDistance=10;prompt.RequiresLineOfSight=false
   prompt.KeyboardKeyCode=j==1 and Enum.KeyCode.P or Enum.KeyCode.L
   prompt.GamepadKeyCode=j==1 and Enum.KeyCode.ButtonX or Enum.KeyCode.ButtonY
   prompt.UIOffset=Vector2.new(0,second and (j==1 and -32 or 34) or 0)
   prompt.HoldDuration=.42;prompt.Parent=d.head;d.prompts[j]=prompt
   local held={}
   if d.kind=="auction" then
    prompt.PromptButtonHoldBegan:Connect(function(player)
     held[player.UserId]=state.lot and state.opened or nil
    end)
   end
   prompt.Triggered:Connect(function(player)
    if not prompt.Enabled or d.body:GetAttribute("OffDuty") then return end
    if d.kind=="auction" and state.lot and held[player.UserId]~=state.opened then return end
    held[player.UserId]=nil
    local p=api.person(player)
    local root=p and p.model and p.model.PrimaryPart
    local human=p and p.model and p.model:FindFirstChildOfClass("Humanoid")
    local now=os.clock()
    if not root or not human or human.Health<=0 or (root.Position-d.head.Position).Magnitude>10.5 or now<(cooldown[player.UserId] or 0) then return end
    local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude;ray.FilterDescendantsInstances={p.model,d.body};ray.RespectCanCollide=true
    if workspace:Raycast(root.Position+V(0,1,0),d.head.Position-root.Position-V(0,1,0),ray) then return end
    cooldown[player.UserId]=now+.7
    local key=tostring(player.UserId)
    local ok,line=Trade.act(state,p,key,d.name,j==2,api)
    if ok then state.trades+=1;api.record(p,d.name,line) end
    d.label.Text=ok and "Order completed" or "Ask at the counter";d.untilTime=now+3
    if api.feedback then api.feedback(player,line,Trade.wallet(state,key,true,api.tick(),p,staffNow)) end
    d.body:SetAttribute("Activity",ok and "Serving" or "Advising")
    for _,other in ipairs(stations) do refresh(other,api.tick()) end
   end)
  end
  refresh(d,api.tick())
 end
 local function step(tick)
  if tick%2~=0 or not hub.Parent then return end
  local staff={}
  for _,d in ipairs(stations) do
   staff[d.name]=d.body.Parent==hub and d.head.Parent==d.body and d.body:GetAttribute("OffDuty")~=true
  end
  staffNow=staff
  local before=state.cooked
  Trade.plan(state,tick,staff)
  if state.cooked>before then note("Cookhouse finished a meal / "..state.stock.food.." ready") end
  local players=game:GetService("Players"):GetPlayers()
  for _,d in ipairs(stations) do
   for _,prompt in ipairs(d.prompts) do prompt.Enabled=staff[d.name] end
   if not staff[d.name] then continue end
   local nearest,range=nil,18
   for _,player in ipairs(players) do
    local root=player.Character and player.Character.PrimaryPart
    if root then
     local dist=(root.Position-d.head.Position).Magnitude
     if dist<range then nearest=root;range=dist end
    end
   end
   local busy=os.clock()<(d.untilTime or 0)
   local job=goods[d.name] and state.stock[goods[d.name]]==0 and "Seeking supplies" or "Tending counter"
   if d.name=="Cookhouse" and #state.kitchen>0 then job="Preparing meal"
   elseif d.name=="Woodworking" and state.bench and #state.bench>0 then job="Shaping pickaxe"
   elseif d.name=="Auction House" and state.lot then job="Calling bids" end
   if not busy then d.body:SetAttribute("Activity",nearest and "Greeting" or job) end
   local pose=d.frame
   if nearest then
    local target=V(nearest.Position.X,pose.Y,nearest.Position.Z)
    if (target-pose.Position).Magnitude>.5 then pose=CFrame.lookAt(pose.Position,target) end
   else
    pose*=F(math.sin(tick*.18+d.index)*.65,0,0)*CFrame.Angles(0,.32*math.cos(tick*.23+d.index),0)
   end
   d.body:PivotTo(pose)
   refresh(d,tick)
  end
  hub:SetAttribute("CompletedTrades",state.trades)
  hub:SetAttribute("MealsPrepared",state.cooked)
  if tick%20==0 or not state.books.last then
   local b=Trade.audit(state,tick)
   hub:SetAttribute("TaurIssued",b.issued)
   hub:SetAttribute("TaurSpent",b.spent)
   hub:SetAttribute("ResidentTaur",b.last.residents)
   hub:SetAttribute("PlayerTaur",b.last.players)
   hub:SetAttribute("LockerWood",b.last.lockerWood)
   hub:SetAttribute("PickaxeOrders",b.last.orders)
   hub:SetAttribute("AuditDifference",b.mismatch)
   hub:SetAttribute("AuditIncidents",b.discrepancies)
  end
 end
 -- Residents consider only counters they can see. An offer is neither a
 -- reservation nor payment. Re-evaluate it after walking to the counter.
 local counters={}
 for _,d in ipairs(stations) do counters[d.name]=d end
 local function eligible(p)
  return api.available and api.available(p) and not p.isPlayer and not p.isChild
   and type(p.identityKey)=="string" and p.identityKey~=""
   and p.inventory.delegatedCargo==nil and p.needs.energy>.32 and p.needs.warmth>.35
 end
 local function visible(p,d,limit)
  if not d or d.body:GetAttribute("OffDuty") or not d.head.Parent or d.body.Parent~=hub then return false end
  local pos=p.model.PrimaryPart.Position
  if (pos-d.head.Position).Magnitude>limit then return false end
  local ray=RaycastParams.new()
  ray.FilterType=Enum.RaycastFilterType.Exclude
  ray.FilterDescendantsInstances={p.model,d.body}
  ray.RespectCanCollide=true
  local eye=pos+V(0,1,0)
  return not workspace:Raycast(eye,d.head.Position-eye,ray)
 end
 local function offers(p,options)
  if not eligible(p) then return end
  local tick=api.tick()
  local a=state.accounts["resident:"..p.identityKey]
  if a and tick<(a.nextVisit or 0) then return end
  local keep
  for _,d in ipairs(stations) do
   local key=d.name=="Merchant Stall" and "merchant" or d.name=="Berries" and "berries"
   local sight=(goods[d.name] or key) and visible(p,d,64)
   local memory=seen[p]
   if sight and key then
    memory=recall(p)
    memory[key]={at=tick,pos=(d.frame*F(0,3,-6.8)).Position}
   end
   local recalled=key and memory and memory[key]
   if recalled and memory.owner==p.identityKey and memory.body==p.model and memory.control==p.controlEpoch
    and not sight and tick-recalled.at<=3600 and tick>=(memory.retry or 0)
    and (p.model.PrimaryPart.Position-recalled.pos).Magnitude<128 then
    -- A remembered counter is a reason to visit, never proof of today's price or stock.
    keep=keep or api.keep(p)
    local hunger=key=="merchant" and a and a.credit>=2 and p.needs.hunger<.75 and (p.inventory.food or 0)==0 and (p.inventory.berries or 0)<2 and p:freeFor("food")>0
    local surplus=key=="berries" and (p.inventory.berries or 0)>(keep.berries or 0)+2 and p.needs.hunger>=.65 and (not a or a.credit<8)
    if hunger or surplus then
     table.insert(options,{type="sanctuaryTrade",weight=hunger and 2.8 or 1.1,counter=d.name,customer=p.identityKey,offered=tick,target=recalled.pos})
    end
   end
   if sight then
    keep=keep or api.keep(p)
    local weight,order=Trade.interest(state,api,p,d,a,keep)
    if not weight and d.name=="Berries" and Trade.seekBerries(state,p,a,keep) then
     -- Only raise an existing forage choice after seeing the staffed counter.
     for _,choice in ipairs(options) do
      if choice.type=="forage" and not choice.supplyBush and not choice.fieldSeedTrace then
       choice.weight=math.max(choice.weight,1.4)
       break
      end
     end
    end
    if weight then
     table.insert(options,{type="sanctuaryTrade",weight=weight,counter=d.name,customer=p.identityKey,buyForAim=order,
      offered=tick,target=(d.frame*F(0,3,-6.8)).Position})
    end
   end
  end
 end
 local function visit(p,t,move)
  local d=counters[t.counter]
  local tick=api.tick()
  if not eligible(p) or not d or p.identityKey~=t.customer or not t.offered then return true end
  local function stop(reason)
   if t.counter=="Merchant Stall" or t.counter=="Berries" then
    if seen[p] then seen[p].retry=tick+90 end
    note(p:fullName().." / "..t.counter.." / "..reason)
   end
   return true
  end
  if tick-t.offered>80 then return stop("visit timed out") end
  if d.body:GetAttribute("OffDuty") then return stop("keeper off duty") end
  local key="resident:"..p.identityKey
  local a=state.accounts[key]
  if a and (tick<(a.nextVisit or 0) or t.offered<=(a.lastVisit or -1)) then return true end
  if not visible(p,d,10.5) then
   if not move(p,(d.frame*F(0,3,-6.8)).Position,2) then return false end
   if not visible(p,d,10.5) then return stop("out of reach or blocked sight") end
  end
  local weight,order=Trade.interest(state,api,p,d,a,api.keep(p))
  -- An expired purchase cannot silently turn into a sale on arrival.
  if not weight or order~=t.buyForAim then
   if d.name=="Merchant Stall" and state.stock.food==0 then return stop("no meals left") end
   return stop("needs or supply changed")
  end
  local ok,line=Trade.act(state,p,key,d.name,order~=nil,api)
  if ok then
   a=state.accounts[key]
   a.lastVisit=tick;a.nextVisit=tick+24
   if order and api.supplied then api.supplied(p,goods[d.name]) end
   state.trades+=1
   d.body:SetAttribute("Activity","Serving")
   d.untilTime=os.clock()+3
   d.label.Text=d.name.."\n"..line
   refresh(d,tick)
   api.record(p,d.name,line)
   local mem=recall(p)
   if d.name=="Merchant Stall" then
    if mem then mem.purchase=tick end
    note(p:fullName().." bought a meal / -2 Taur / balance "..a.credit)
   elseif d.name=="Berries" and not order then
    local harvest=mem and mem.harvest
    note(p:fullName().." sold 1 berry / +1 Taur / store "..state.stock.berries..(harvest and " / last harvest "..harvest.count.." at t"..harvest.tick or ""))
   end
  else return stop(line) end
  return true
 end
 return {state=state,step=step,offers=offers,visit=visit,report=report,overview=overview,wallet=function(player,details)
  return Trade.wallet(state,tostring(player.UserId),details,api.tick(),details and api.person(player),staffNow)
 end}
end
return Trade
