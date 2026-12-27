# HK255 inventory authority candidate inventory

Static candidate scan of all embedded Luau source: direct inventory and common local aliases on assignment or mutating table operations. Not exhaustive: aliases, dynamic writes, rollback and multiline constructs require manual review. Reads and false positives remain.

## ServerScriptService/HeelKawnWorld.luau

```text
2598 | LandWorks.excavate | person.inventory[resource]=before; LandWorks.write(x,y,z,material,occ); return false,"Inventory transaction failed; cell restored"
2655 | LandWorks.backfill | person.inventory[cell.resource]-=1; person.needs.energy=math.max(0,person.needs.energy-0.008); person.lastVoxelWork=simTick
2762 | LandWorks.plant | person.inventory.treeSeeds-=1; person.needs.energy=math.max(0,person.needs.energy-Config.TREE_PLANT_ENERGY)
2940 | LandWorks.plantBerry | local spawned=pcall(LandWorks.spawnBerry,r); if not spawned then if r.part then r.part:Destroy() end; return false,"Planting failed; seed retained" end; LandWorks.nextCrop+=1; person.inventory.berrySeeds-=1; person.needs.energy=math.max(0,person.needs.energy-Config.BERRY_PLANT_ENERGY)
3297 | Survival.herbHarvest | local inv=p.inventory; local before=inv.tyarohan or 0; local seedBefore=inv.tyarohanSeeds or 0
3300 | Survival.herbHarvest | if p:addItem("tyarohan",1)~=1 then inv.tyarohan=before; return false,"Inventory full" end
3301 | Survival.herbHarvest | if r.yield==1 and p:addItem("tyarohanSeeds",1)~=1 then inv.tyarohan=before; inv.tyarohanSeeds=seedBefore; return false,"Need room for Tyarohan seed; harvest retained" end
3312 | Survival.herbPlant | p.inventory.tyarohanSeeds-=1; Survival.count("tyarohanSown"); return true,"Tyarohan seed planted"
3343 | Survival.herbDesires | local inv=p.inventory; local belief=(Person.Reason.state(p).species or {}).tyarohan
3466 | Survival.mealDesires | local inv=p.inventory
3484 | Survival.herbDose | p.inventory.tyarohanRemedy-=1; state.tyarohanDose={untilTick=simTick+120,remaining=6,consumed=simTick,restTicks=0}; Survival.count("tyarohanDoses")
3505 | Survival.craftStack | local inv=person.inventory; local before={}
3506 | Survival.craftStack | for k,n in pairs(cost) do if (inv[k] or 0)<n then return false,"Need "..n.." "..k end; before[k]=inv[k] or 0 end
3508 | Survival.craftStack | for k,n in pairs(cost) do inv[k]-=n end
3511 | Survival.craftStack | for k,n in pairs(before) do inv[k]=n end; Survival.count("craftRollbacks"); return false,"Inventory full or output failed; materials retained"
3661 | Survival.toolStudyObserve | table.insert(state.samples,{tool=key,revision=Survival.toolStudyRevision(tool),site=site,tick=simTick,mult=mult,pack=p.inventory.packKind or "none",amount=amount,energy=energy,wear=1,remaining=tool.durability,max=tool.maxDurability})
3760 | Survival.commitNodeMine | if accepted~=amount or p.inventory.stone~=before+amount then p.inventory.stone=before; return 0 end
3770 | Survival.craftFieldTool | local inv=person.inventory; inv.tools=inv.tools or {}
3786 | Survival.craftFieldTool | local before={}; for k,n in pairs(spec.cost) do before[k]=inv[k]; inv[k]-=n end
3788 | Survival.craftFieldTool | if not index and person:slotsUsed()>=person:slotCapacity() then for k,n in pairs(before) do inv[k]=n end; Survival.count("craftRollbacks"); return false,"Inventory full; repair or store worn tools; materials retained" end
3792 | Survival.craftFieldTool | if index then inv.tools[index]=record else table.insert(inv.tools,record) end
3817 | Survival.repair | local inv=person.inventory; local tool
3822 | Survival.repair | for k,n in pairs(cost) do inv[k]-=n end
3855 | Survival.processAnimalMaterial | p.inventory.basicPack-=1; p.inventory.backpack=true; p.inventory.packKind="basic"
3876 | Survival.animalMaterialOption | local inv=p.inventory; local policy=HKDiag.wildlifeMaterials; local recipe
3935 | Survival.craft | local inv=person.inventory
3942 | Survival.craft | inv[item]-=1; inv.backpack=true; inv.packKind=recipe=="minerPack" and "miner" or (recipe=="farmerPack" and "farmer" or "basic")
3949 | Survival.craft | inv[item]-=1; inv.backpack=true; inv.packKind=item=="minerPack" and "miner" or (item=="farmerPack" and "farmer" or "basic")
3950 | Survival.craft | if oldPack then inv[previous]=(inv[previous] or 0)+1 end
3952 | Survival.craft | if oldPack then inv[previous]-=1 end; inv[item]+=1; inv.packKind=oldKind; inv.backpack=oldPack
3960 | Survival.craft | if inv.torchEquipped and (inv.torchFuel or 0)>0 then inv.torchEquipped=false; Survival.count("torchStowed"); return true,"Torch stowed" end
3963 | Survival.craft | inv.torch-=1; inv.torchFuel=2700
3964 | Survival.craft | if person:slotsUsed()>person:slotCapacity() then inv.torch+=1; inv.torchFuel=0; return false,"Need a free slot for the lit torch" end
3966 | Survival.craft | inv.torchEquipped=true; Survival.count("torchEquipped"); return true,Survival.night() and "Torch lit" or "Torch equipped; lights at dusk"
4028 | Survival.illumination | local inv=person.inventory
4061 | Survival.lightDesires | local pos=root.Position; local inv=person.inventory; local night=Survival.night(); local dark=night and Survival.illumination(person)<.5
4112 | Survival.lightPlacement | local inv=person.inventory
4122 | Survival.lightPlacement | if (inv[kit] or 0)>0 then cost={[kit]=1}
4143 | Survival.place | for k,n in pairs(cost) do person.inventory[k]-=n end
4158 | Survival.refuel | person.inventory.wood-=1; r.fuel=r.kind=="brazier" and 216000 or 3600; r.light.Enabled=Survival.lightActive(r); r.flame.Enabled=r.light.Enabled; r.part:SetAttribute("FuelTicks",r.fuel)
4618 | Survival.experiment | local inv=person.inventory
4660 | Survival.experiment | local paidBefore={}; for _,item in ipairs({"wood","stone","fiber"}) do paidBefore[item]=inv[item] or 0; inv[item]=paidBefore[item]-ingredients[item] end
4662 | Survival.experiment | for _,item in ipairs({"wood","stone","fiber"}) do inv[item]+=ingredients[item] end
4667 | Survival.experiment | table.insert(inv.tools,tool)
4716 | Survival.childExperimentChoice | local inv=p.inventory
4869 | Survival.ornamentReady | local reserve=Survival.adultExperimentReserve(p); local inv=p.inventory
5916 | Survival.rainBuild | p.inventory.wood-=wood; p.inventory.fiber-=fiber; Survival.rainCatchments[c.id]=r
5955 | Survival.rainWater | if carried then p.inventory.water-=1 else r.stored-=1; Construction.setRainCatchment(c.id,r.capacity,r.stored) end
6065 | Survival.amendGarden | person.inventory.fiber=stock-2; soil.organic=.24; soil.last=simTick
6131 | Survival.tendGarden | if person:addItem("berries",amount)~=amount then person.inventory.berries=before; return false,"Harvest retained; inventory changed" end
6143 | Survival.tendGarden | person.inventory.berrySeeds-=1; local private=Survival.gardenPrivateKey(c); Survival.gardens[c.id]={planted=simTick,owner=person.name,growth=0,lastGrowth=simTick,tenure=delegated and "delegated" or (private and "private" or "open"),stewardKey=delegated and Survival.agricultureKey(person) or private,
6327 | Survival.finishCraftJobs | if civDataEvent then civDataEvent:FireClient(player,{type="actionResult",action="gear",success=ok,message=msg,inventory=q.person.inventory,inventoryUsed=q.person:slotsUsed(),inventoryCapacity=q.person:slotCapacity()}) end
6348 | update | local inv=p.inventory; local root=p.alive and p.model and p.model.PrimaryPart
6363 | update | inv.torchFuel-=1; Survival.count("nightCarriedFuel")
6364 | update | if inv.torchFuel<=0 then inv.torchEquipped=false; active=false; Survival.count("handTorchesExpired") end
6405 | update | if civDataEvent then civDataEvent:FireClient(q.player,{type="actionResult",action=q.materialOrderCancel and "materialOrderCancel" or (q.materialTrade and "materialTrade" or (q.wildlife and "wildlife" or (q.stockWithdrawal and "withdrawStock" or (q.target and "interact" or "gear")))),success=ok,messa
6487 | Survival.payload | local inv=person.inventory
6504 | Survival.takePayload | local inv=person.inventory
6505 | Survival.takePayload | if p.item:sub(1,9)=="rootball:" then table.remove(inv.rootballs,index)
6506 | Survival.takePayload | elseif p.item:sub(1,5)=="tool:" then table.remove(inv.tools,index)
6507 | Survival.takePayload | elseif p.item=="carriedTorch" then inv.torchFuel=0; inv.torchEquipped=false
6508 | Survival.takePayload | else inv[p.item]-=p.amount end
6511 | Survival.acceptPayload | local inv=person.inventory
6514 | Survival.acceptPayload | inv.rootballs=inv.rootballs or {}
6516 | Survival.acceptPayload | table.insert(inv.rootballs,table.clone(p.rootball)); return 1
6523 | Survival.acceptPayload | inv.tools=inv.tools or {}; table.insert(inv.tools,t); if not pcall(Survival.artifactReceived,person,t,nil) then Survival.count("artifactHistoryFailures") end; return 1
6526 | Survival.acceptPayload | inv.torchFuel=p.fuel; inv.torchEquipped=false; return 1
6551 | Survival.salvageInventory | local staged=setmetatable({inventory=table.clone(p.inventory)},{__index=p})
6582 | Survival.removeOwned | if staged then for k in pairs(recovery) do p.inventory[k]=staged[k] end end
6634 | LandWorks.uprootBerry | person.inventory.rootballs=person.inventory.rootballs or {}; table.insert(person.inventory.rootballs,rootball)
7385 | LandWorks.processRequests | if civDataEvent then civDataEvent:FireClient(q.player,{type="actionResult",success=ok,message=msg,action="worldTool",inventory=q.person.inventory,inventoryUsed=q.person:slotsUsed(),inventoryCapacity=q.person:slotCapacity()}) end
7590 | playerCraft | person.inventory.stone -= 2
7591 | playerCraft | if person:slotsUsed()>=person:slotCapacity() then person.inventory.stone+=2; return false,"Inventory full" end
7593 | playerCraft | table.insert(person.inventory.tools,tool)
7669 | Survival.supplyDeliveryReserve | local inv=p.inventory; local r=Survival.deliveryReserve(p)
7675 | Survival.deliveryAvailable | local inv=p.inventory or {}; local r=emergency and {wood=0,stone=0} or Survival.deliveryReserve(p)
7679 | Survival.commitDelivery | local inv=person and person.inventory
7690 | Survival.commitDelivery | inv.wood-=w; inv.stone-=s; inv.berries-=b
7697 | Survival.collectProjectMaterials | local inv=person.inventory
7698 | Survival.collectProjectMaterials | local projected=setmetatable({inventory=table.clone(inv)},{__index=person})
7711 | Survival.collectProjectMaterials | for _,k in ipairs(keys) do local n=amounts[k]; if n>0 then inv[k]+=n; pool[k]-=n end end
7767 | playerEat | local inv=person.inventory
7774 | playerEat | inv[item]-=1
7813 | Survival.commitClanContribution | local inv=person and person.inventory
7820 | Survival.commitClanContribution | for k,n in pairs(amounts) do inv[k]-=n; pool[k]+=n end
8013 | playerRequestResource | target.inventory[resourceType] = target.inventory[resourceType] - amount
8014 | playerRequestResource | person.inventory[resourceType] = (person.inventory[resourceType] or 0) + amount
8355 | Survival.marketTerms | local inv=person and person.inventory
8359 | Survival.marketTerms | local projected=setmetatable({inventory=table.clone(inv)},{__index=person})
8360 | Survival.marketTerms | projected.inventory[giveType]-=rate
8367 | Survival.commitMarketTrade | person.inventory[giveType]-=rate; pool[giveType]+=rate
8368 | Survival.commitMarketTrade | pool[getType]-=1; person.inventory[getType]+=1
8374 | Survival.stockMarketOption | local inv=person.inventory
8517 | Survival.waterCrop | local before=r.readyTick; r.readyTick=math.max(simTick+1,r.readyTick-40); if r.trial then r.trial.waterAdvance=r.trial.waterAdvance+before-r.readyTick end; r.wateredTick=simTick; person.inventory.water-=1; Survival.count("cropsWatered"); return true,"Watered red berry bush"
8534 | Survival.drawRain | if not got or amount~=1 or (person.inventory.water or 0)~=before+1 then person.inventory.water=before; return false,"Could not carry water" end
8537 | Survival.drawRain | if not done then person.inventory.water=before; return false,"Could not draw water; inventory unchanged" end
12118 | Survival.cargoCommunalTerms | local inv=a.inventory; local q=Survival.stockQuantity
12119 | Survival.cargoCommunalTerms | if inv==pool or Survival.cargoSurplus(a,t.item)<2 or not q(inv[t.payment]) or inv[t.payment]>=3 or not q(pool[t.item]) or pool[t.item]+2>Config.TRADE_STOCKPILE_DEFICIT or pool[t.item]+2>(Config.STOCKPILE_BASE_CAP or 60) or not q(pool[t.payment]) or pool[t.payment]-1<Config.CARAVAN_MIN_SURPLUS then r
12121 | Survival.cargoCommunalTerms | return setmetatable({inventory=projected},{__index=a}):freeFor(t.payment)>=1
12164 | Survival.cargoBuyerWilling | local inv=b.inventory; local item=o.task.item
12184 | Survival.cargoResponseCommit | local inv=a.inventory; local payment=task.payment
12185 | Survival.cargoResponseCommit | inv[item]-=2; pool[item]+=2; pool[payment]-=1; inv[payment]+=1
12199 | Survival.cargoResponseCommit | local ac=setmetatable({inventory=ap},{__index=a}); local bc=setmetatable({inventory=bp},{__index=b})
12230 | doCaravan | if t.amount~=2 or Survival.cargoSurplus(p,t.item)<2 or (t.communal and (t.payment~=(t.item=="wood" and "stone" or "wood") or not Survival.stockQuantity(p.inventory[t.payment]) or p.inventory[t.payment]>=3)) or (not t.communal and (not Survival.stockQuantity(p.inventory.food) or p.inventory.food>=3))
12242 | doCaravan | p.inventory[t.item]-=amount; pool[t.item]+=amount; p.task=nil
12373 | Survival.custodyResponseCommit | p.inventory.delegatedCargo={item="wood",amount=2,originId=o.id,destId=o.destId,homeX=h.X,homeY=h.Y,homeZ=h.Z,destX=d.X,destY=d.Y,destZ=d.Z,tick=simTick,authorizedBy=Survival.personKey(s),exchange=o.exchange}
12379 | Survival.custodyResponseCommit | o.pool.wood+=2; o.pool.stone-=1; p.inventory.delegatedCargo=payment
12382 | Survival.custodyResponseCommit | o.pool.wood+=2; p.inventory.delegatedCargo=nil
12435 | stop | pool[r.item]+=r.amount; p.inventory.delegatedCargo=nil; stop()
12460 | Survival.custodyDropValid | return Survival.custodyRecord({inventory={delegatedCargo=r}})~=nil and Survival.custodyTarget(r,true)~=nil and Survival.custodyTarget(r,false)~=nil
12470 | Survival.custodyDeathPrepare | p.inventory.delegatedCargo=nil
12474 | Survival.custodyDeathRollback | if d and d.original then p.inventory.delegatedCargo=d.original; d.original=nil end
12530 | Survival.custodyRecoveryCommit | p.inventory.delegatedCargo=d.cargo; table.remove(Survival.custodyDrops,i); p.task=nil; p.custodyRetry=simTick
12587 | Survival.custodyHandoverCommit | r.returning=true; p.inventory.delegatedCargo=nil; s.inventory.delegatedCargo=r
12784 | doCraft | person.inventory.stone -= 2
12785 | doCraft | if person:slotsUsed()>=person:slotCapacity() then person.inventory.stone+=2; person.task=nil; return end
12787 | doCraft | table.insert(person.inventory.tools,tool)
12818 | doDeliver | local inv=person.inventory
13116 | constructionFunds | local inv = actor and actor.inventory
13159 | Survival.withdrawSharedStock | local inv=p.inventory
13164 | Survival.withdrawSharedStock | pool[key]-=n; inv[item]+=n
14723 | Survival.packPlan | local inv=person.inventory
14949 | Survival.artisanTransfer | local buyer=setmetatable({inventory=buy},{__index=requester}); local seller=setmetatable({inventory=sell},{__index=provider})
14952 | Survival.artisanTransfer | requester.inventory.food=buy.food; provider.inventory.food=sell.food
14953 | Survival.artisanTransfer | table.remove(provider.inventory.tools,index); table.insert(requester.inventory.tools,p.artifact)
15136 | Survival.artisanStockPlan | local a=p:artisanState(); local inv=p.inventory
15173 | Survival.commissionFiberCapacity | return setmetatable({inventory=projected},{__index=p}):freeFor("fiber")>=1
15220 | Survival.artisanPlan | local a=p:artisanState(); local inv=p.inventory; local order=a.order
15521 | Survival.cwRole | local inv=p.inventory; local sk=p.skills or {}; local a=p.spark and p.spark.artisan
15842 | Survival.cwSupply | p.inventory[item]-=amount; pool[resource]=(pool[resource] or 0)+amount
16297 | Survival.cwStepInfo | out.carried[k]=math.min(n,b.inventory[k] or 0); out.available[k]=math.min(math.max(0,n-out.carried[k]),pool[k] or 0); out.outstanding[k]=math.max(0,n-out.carried[k]); out.unfunded[k]=math.max(0,out.outstanding[k]-out.available[k])
16334 | Survival.cwDirect | p.inventory[t.item]-=got; step.directDelivered[t.item]=(step.directDelivered[t.item] or 0)+got
17470 | Survival.livelihoodOption | if (p.inventory[k] or 0)>keep and (pool[Survival.supplyStockKey(k)] or 0)<Survival.stockCapacityFor(p) then options[#options+1]={type="deliver",supplyItem=k,supplySettlement=id,livelihood=true,weight=weight} end
17573 | Survival.productionCapacity | local slots=p:slotsUsed(); local inv=p.inventory
17695 | Survival.specialistPackChoice | local inv=p.inventory
17790 | Survival.productionOptions | local options={}; local inv=p.inventory; local s=p:sparkState(); local energy=p.needs.energy; local hunger=p.needs.hunger
17881 | Survival.exchangeStacks | if setmetatable({inventory=ai},{__index=a}):freeFor(take)<m or setmetatable({inventory=bi},{__index=b}):freeFor(give)<n then return false end
17896 | Survival.manualMaterialCanPay | return setmetatable({inventory=copy},{__index=p}):freeFor(take)>=m
18117 | Survival.localBarterWants | local inv=p.inventory; local q=Survival.stockQuantity
18139 | Survival.localBarterWants | return setmetatable({inventory=projected},{__index=p}):freeFor(take)>=m
18170 | Survival.leatherSupplyInputs | local inv=table.clone(p.inventory)
18171 | Survival.leatherSupplyInputs | inv.rawhide=delta.rawhide;inv.wood=delta.wood;inv.leather=delta.leather
18173 | Survival.leatherSupplyInputs | inv.leather-=1
18174 | Survival.leatherSupplyInputs | return setmetatable({inventory=inv},{__index=p}):freeFor("stone")>=2
18466 | pickTask | local inv=person.inventory
18525 | pickTask | local inv=person.inventory
18639 | pickTask | local inv=person.inventory
18893 | pickTask | local pool=Survival.believedSupply(person); local cap=Survival.stockCapacityFor(person); local inv=person.inventory
18919 | pickTask | local d=desires[i]; local inv=person.inventory
20403 | Survival.considerDomesticGift | helper.inventory.food=helper.inventory.food-1
20404 | Survival.considerDomesticGift | recipient.inventory.food=recipient.inventory.food+1
20437 | Survival.considerMealOffer | if offer.communal then offer.pool.food=offer.pool.food-1 else helper.inventory[item]=helper.inventory[item]-1 end
20954 | Survival.maintenanceDonationStep | p.inventory[r.item]-=got
21074 | Survival.prefabSupplyReady | if setmetatable({inventory=projected},{__index=p}):freeFor(o.give)<pay then return nil end
21214 | Survival.dressedStoneCost | local inv=p.inventory;local have=inv.dressedStone or 0;local raw=inv.stone or 0
21228 | Survival.dressedStoneSupplyCost | local inv=p.inventory;local have,raw=inv.dressedStone or 0,inv.stone or 0
21235 | Survival.dressedStoneSupplyCost | if setmetatable({inventory=projected},{__index=p}):freeFor(o.give)<pay then return nil end
21314 | Survival.furnishingDesires | local inv=person.inventory
21883 | executeTask | local inv=person.inventory; local item=t.item or ((inv.berrySeeds or 0)>10 and "berrySeeds" or ((inv.treeSeeds or 0)>0 and "treeSeeds" or ((inv.berrySeeds or 0)>0 and "berrySeeds" or ((inv.fiber or 0)>0 and "fiber" or "earth"))))
22570 | used | child.lineage='born'; child.inventory={wood=0,berries=0,stone=0,food=0,tools={}}; child.craftKnowledge={}
22642 | Survival.familyDeath | local row={personality=p.personality,knowledge=known,life=events,lifeOmitted=math.max(0,#(p.life or {})-#events)+(f.historyOmitted or 0),key=key,name=p:fullName(),birthTick=p.birthTick,deathTick=simTick,age=p.ageYears,profession=p.profession or 'Untrained',parents=table.clone(f.parents),children=hei
22643 | Survival.familyDeath | Survival.familyGraves[key]=row; p.inventory={wood=0,stone=0,food=0,berries=0,tools={}}; p.inventoryQuarantine=nil
22666 | Survival.familyClaim | if i then table.remove(r.inventory.tools,i); for _,t in ipairs(p.inventory.tools) do if t.id==item.artifact.id then t.lastTransfer={from=r.key,to=p.identityKey,fromIdentity=r.key,toIdentity=p.identityKey,tick=simTick,method='inheritance'}; t.recipientUsed=false; break end end
22667 | Survival.familyClaim | else r.inventory[item.item]-=n end
22694 | ids | ids(r.parents); ids(r.children); assert(#r.parents==0 or #r.parents==2,'invalid estate parent count'); assert(type(r.inventory)=='table' and not r.inventory.delegatedCargo and not Survival.inventoryRuntimeFault({inventory=r.inventory}),'invalid estate inventory')
22743 | validTool | if type(inventory)~="table" then reject("inventory",inventory,"invalid inventory container"); inventory={} end
22767 | validTool | if safe.valid and Survival.custodyRecord({inventory={delegatedCargo=v}}) and Survival.custodyTarget(v,true) and Survival.custodyTarget(v,false) then clean[k]=safe.value else reject(k,v,"invalid delegated custody") end
22781 | Survival.inventoryRuntimeFault | local inv=p.inventory
22946 | sound | row.inventory=person.inventory -- frozen by canonical projection; preserves new portable payload fields
22950 | sound | row.inventory=clean; row.inventoryQuarantine=evidence
22970 | deserializePerson | if HKDiag.canonicalRestore then person.inventory=data.inventory or {wood=0,berries=0,stone=0,food=0,tools={}} else Survival.restorePersonalInventory(person,data) end
24145 | Survival.geometryObservation | local inv = actor and actor.inventory
24155 | Survival.geometryObservation | if own > 0 then inv[resource] -= own end
24938 | processTick | for _,p in ipairs(people) do if p.alive then initial.people[Survival.personKey(p)]={needs=p.needs,inventory=p.inventory,traits=p.traits,knowledge=p.craftKnowledge} end end
25990 | flag | table.insert(rows, { observerMode = p.observerMode, needs = p.needs, inventory = p.inventory, skills = p.skills, task = p.task and p.task.type, position = model and model.PrimaryPart and model.PrimaryPart.Position })
26059 | HKDiag.quickReport | local inv = p.inventory or {}
26078 | HKDiag.quickReport | table.insert(persons, { name = p.name, task = taskName, profession=p.profession, goal=p.furnishGoal, waterSurvey=p.waterSurvey, packKind=inv.packKind, home=p.homeSite and {x=p.homeSite.x,z=p.homeSite.z}, energy=p.needs.energy, wood = inv.wood, stone = inv.stone, treeSeeds = inv.treeSeeds, berrySeeds
27115 | HKDiag.settlementReport | local row={motion=motion and {stationaryTicks=motion.stationary,travelTicks=motion.travelTicks,stationaryTravelTicks=motion.stalledTravelTicks,journeyStationary=motion.journeyStationary or 0,routeWaitTicks=motion.routeWaitTicks or 0},decision=HKDiag.latest and HKDiag.latest[p.name] and {tick=HKDiag.
27130 | encode | if #text>85000 then for _,r in ipairs(report.people) do r.inventory=nil; r.evaluation=nil; r.project=nil; r.route=nil; r.resourceApproach=nil end; report.omissions.actorExpanded=true; text=encode() end
27213 | tail | table.insert(base.people,{commonwealth=group and {id=group.id,role=member.role,project=group.project.status} or nil,id=Survival.personKey(p),profession=p.profession,player=p.isPlayer,position=root and root.Position,needs=p.needs,stress=p.stress,stressCauses=p.stressCauses,inventory=p.inventory,skill
27218 | tail | for _,p in ipairs(people) do if p.alive then projection.people[Survival.personKey(p)]={inventory=p.inventory,needs=p.needs,skills=p.skills,knowledge=p.craftKnowledge,projects=p.spark and p.spark.projects,beliefs=p.spark and p.spark.reasoning} end end
27228 | tail | base.playerState={}; for pl,p in pairs(playerPeople) do table.insert(base.playerState,{mode=p.observerMode and "observer" or "player",inventory=p.inventory,needs=p.needs,task=p.task and p.task.type,clientReady=pl:GetAttribute("HeelKawnClientReady")==true,joinPhase=pl:GetAttribute("HeelKawnPlayerStar
27316 | HKDiag.priorityPages | local state=p.spark or {}; local q=state.projects or {}; local inv=p.inventory or {}; local t=p.task or {}; local motion=p.motionSample
27630 | HKDiag.physicalReportPages | inventory = person.inventory,
28202 | personSummary | if s.wood then p.inventory.wood = s.wood end
28203 | personSummary | if s.stone then p.inventory.stone = s.stone end
28204 | personSummary | if s.fiber then p.inventory.fiber = s.fiber end
28206 | personSummary | if s.clearTools then p.inventory.tools = {} end
28207 | personSummary | if s.fillTools then for _ = 1, s.fillTools do table.insert(p.inventory.tools, { type = "stone", durability = 100 }) end end
```

## ServerStorage/HeelKawn/Construction.luau

```text
1872 | Construction.placeComponent | if prepared then actor.inventory["kit_"..typeName]-=1; paid=true; materials={personal={["kit_"..typeName]=1},communal={},settlement=actor.settlementId or "founding"}
1893 | Construction.decorateChest | local r=components[id]; local inv=actor and actor.inventory
1908 | available | inv.wood=inv.wood-1; inv.fiber=inv.fiber-1
1938 | carriedRefined | actor.inventory.dressedStone=actor.inventory.dressedStone-cost.dressedStone
```

## ServerStorage/HeelKawn/CreatorBoard.luau

```text
67 | B.snapshot | local inventory={};local invKeys={};for k,v in pairs(p.inventory or {}) do if type(k)=='string' and #k<=64 and scalar(v)~=nil then invKeys[#invKeys+1]=k end end;table.sort(invKeys);for i=1,math.min(48,#invKeys) do local k=invKeys[i];inventory[k]=scalar(p.inventory[k]) end
```

## ServerStorage/HeelKawn/Person.luau

```text
23 | Person.new | self.inventory = { wood = 0, berries = 0, stone = 0, food = 0, tools = {} }
466 | Person:addItem | self.inventory[item]=(self.inventory[item] or 0)+accepted
780 | R.materialSignature | local q=R.supply(p,id); local inv=p.inventory or {}; local fields={}
1822 | F.complete | local p=copy(newborn); local allowed={name=true,birthTick=true,ageYears=true,ageTicks=true,origin=true,alive=true,isChild=true,surname=true,displayName=true,appearance=true,position=true,health=true,maxHealth=true,needs=true,inventory=true,skills=true,craftKnowledge=true,relationships=true,childrenN
1824 | F.complete | p.inventory={wood=0,berries=0,stone=0,food=0,tools={},rootballs={}}; p.skills=Person.new(p.name,tick).skills; p.craftKnowledge={}; p.relationships={}; p.childrenNames={}; p.memories={}; p.life={}; p.parentIds=copy(r.parentIds); p.childIds={}; p.lineage='known'; p.parents={t.records[r.parentIds[1]].p
1989 | Care.commitNPCFeed | used[selected]=true; parent.inventory[selected.item]=selected.qty-1; child.needs.hunger=nextHunger; parent.task=nil
```

## ServerStorage/HeelKawn/WildlifeActivity.luau

```text
83 | A.creditFood | inventory.food=before; return false
```

## ServerStorage/HeelKawn/WildlifeMaterials.luau

```text
29 | rollback | local function rollback() inv.food=food; inv.rawhide=hide; return false,0 end
```

## StarterPlayer/StarterPlayerScripts/CreatorBoardUI.luau

```text
191 | evidenceSummary | local inv=e.ownInventory or {};local stored=e.storedInventory or {};local needs=e.needs or {}
```

## StarterPlayer/StarterPlayerScripts/HeelKawnPlayerUI.luau

```text
2497 | updateProgression | local inv = data.inventory
2793 | refresh | local inv={}; local used,capacity=0,6; local lit=1; local selected=1; local assigned={"hands","empty","empty","empty","empty","empty","empty","empty"}; local angle=0; local armed=nil; local observing=false; local result=""; local lastAction=0
2960 | possessions.observeInventory | local old,new,oldCounts,newCounts={},{},{},{}; for _,t in ipairs(inv.tools or {}) do oldCounts[t.type]=(oldCounts[t.type] or 0)+1 end; for _,t in ipairs(nextInv.tools or {}) do newCounts[t.type]=(newCounts[t.type] or 0)+1 end; for k,n in pairs(newCounts) do if n>(oldCounts[k] or 0) then table.insert
3008 | refreshPack | if (inv.torchFuel or 0)>0 then table.insert(rows,{"carriedTorch",(possessions.torchBurning and "Lit torch" or (inv.torchEquipped and "Equipped torch (unlit)" or "Stowed torch")).."\nFuel "..inv.torchFuel,1}) end
3531 | cycleSlot | observing=data.mode=="observer"; if not observing then possessions.commerce.renderOrder(data.materialOrder) end; possessions.torchBurning=data.torchBurning==true; possessions.observeInventory(data.inventory); inv=data.inventory; capacity=data.inventoryCapacity or 6; used=data.inventoryUsed or 0; lit
3564 | cycleSlot | if data.inventory then possessions.observeInventory(data.inventory); inv=data.inventory; used=data.inventoryUsed or used; capacity=data.inventoryCapacity or capacity;
```
