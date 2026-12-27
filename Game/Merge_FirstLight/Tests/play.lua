workspace:SetAttribute("HeelKawnGenesisModel",false)
workspace:SetAttribute("HeelKawnCreatorBoardDisabled",true)
require(game.ServerScriptService.HeelKawnDuplication)
require(game.ServerScriptService.HeelKawnWorld)
local errorMessage=workspace:GetAttribute('HeelKawnStartupError')
assert(errorMessage=='',errorMessage)
assert(worldFixture and workspace:GetAttribute('HeelKawnActionsReady'))
print('PASS server startup',#worldFixture.people,#worldFixture.trees,#worldFixture.stones,#worldFixture.bushes)
assert(worldFixture.save.storageAudit().opens==0 and workspace:GetAttribute('HeelKawnGenesisModel')==false)
local pl=new('Player',game.Players,'TestPlayer')
pl.UserId=123;pl.DisplayName='Player';pl.Mouse=new('Mouse');pl.Mouse.Hit=frame(0,60,1)
local pg=new('PlayerGui',pl)
local body=new('Model',workspace,'TestPlayer')
local root=new('Part',body,'HumanoidRootPart');root.Position=V(2,63,1)
body.PrimaryPart=root;new('Part',body,'Head').Position=V(2,64.5,1);new('Humanoid',body)
game.Players.LocalPlayer=pl;pl.Character=body;game.Players.PlayerAdded:Fire(pl)
assert(pl:GetAttribute('HeelKawnPlayerStartup')=='Avatar ready',pl:GetAttribute('HeelKawnPlayerStartup'))
print('PASS player registered')
local player=worldFixture.players[pl]
local function snapshot()
 local rows={}
 for _,p in ipairs(worldFixture.people)do
  if not p.isPlayer and p.observedDecision then
   rows[#rows+1]=p.name.." / "..p.observedDecision.selected.." / "..p.observedDecision.reason
  end
 end
 table.sort(rows)
 for _,r in ipairs(rows)do print('Early decision',r) end
end
local remote=game.ReplicatedStorage.HeelKawnPlayerAction
local function book()
 packets.villageBook=nil
 remote:FireServer('villageBook')
 local b=assert(packets.villageBook,'missing book')
 assert(b.living>=8 and b.places.store and b.stock and b.places.wood and b.places.stone and b.places.berries)
 return b
end
print('PASS field book',book().workshop)
pump(17)
snapshot()
print('PASS heartbeat',workspace:GetAttribute('HeelKawnStartup'),workspace:GetAttribute('HeelKawnCompletedTick'))
local scripts=game.StarterPlayer.StarterPlayerScripts
for _,k in ipairs({'FirstLight','HeelKawnPlayerUI','HeelKawnInterface','HeelKawnOnboarding','FieldBook','Chronicle','CreatorBoardUI','HeelKawnAmbience','HeelKawnChatUI','HeelKawnDreamVeil','HeelKawnDuplicateUI','HeelKawnLabels','HeelKawnObserver'})do
 launch(require,scripts[k]);print('UI',k)
end
pump(30)
local hud=pg.HeelKawnPlayerUI
assert(hud:GetAttribute('HUDReady') and hud:GetAttribute('PlayerStateReady') and not pg.FirstLight)
print('PASS HUD, state, splash dismissed')
local function click(where,pattern)
 for _,v in ipairs(where:GetDescendants())do
  if v.ClassName=='TextButton' and v.Visible and v.Text:find(pattern,1,true) then v.Activated:Fire();return end
 end
 error('no visible button '..pattern)
end
local function key(k,shift)
 pressed=shift and Enum.KeyCode.LeftShift or nil
 local event={KeyCode=Enum.KeyCode[k],UserInputType=Enum.UserInputType.Keyboard}
 game.UserInputService.InputBegan:Fire(event,false)
 game.UserInputService.InputEnded:Fire(event,false)
 pressed=nil
end
local function panel(k)
 local active=hud:GetAttribute('ActivePanel')
 assert(active==k,('wanted %s got %s'):format(k,tostring(active)))
end
local function target(k)
 local t=hud:GetAttribute('GuideTarget')
 assert(t==k,('wanted bearing %s got %s'):format(k,tostring(t)))
end
panel('Guide')
click(pg.HeelKawnOnboarding,'Begin tutorial')
panel('')
body.Humanoid.MoveDirection=V(1);pump(6)
for i=1,12 do body:PivotTo(frame(root.Position+V(1)));pump(2) end
body.Humanoid.MoveDirection=V()
target('wood')
print('PASS movement through tutorial')
local function place(node)
 local p=node.Position
 body:PivotTo(frame(V(p.X+(node.Name=="Stockpile" and 1 or 2.5),63,p.Z)))
 pl.Mouse.Target=node;pl.Mouse.Hit=frame(p)
 fakeHit={Instance=node,Position=p,Distance=3,Material=Enum.Material.Wood,Normal=V(1)}
end
local function action(nodes,kind,shift)
 local node
 if kind then for _,v in ipairs(nodes)do if v.Parent and v[kind].Value>0 then node=v;break end end else node=nodes end
 assert(node);place(node)
 packets.actionResult=nil;key('E',shift);pump(12);fakeHit=nil
 local a=packets.actionResult
 print('STEP',kind or node.Name,a and a.message or 'no result')
 assert(a and a.success)
 pump(11)
end
local w=worldFixture
action(w.trees,'Wood');target('store')
local before,stock=player.inventory.wood,w.stock.wood
action(w.pile,nil,true)
assert(w.stock.wood==stock+1 and player.inventory.wood==before-1)
target('stone')
for _=1,3 do if player.inventory.stone>=2 then break end;action(w.stones,'Stone') end
assert(player.inventory.stone>=2)
target('')
key('C');panel('Craft')
for i=1,10 do
 local n=player.inventory.stone
 click(hud.ExperimentBench,'Stone tool |')
 pump(12);assert(pl:GetAttribute("HeelKawnCraftSteps")>0 and hud.ExperimentBench.CraftProgress.Visible);pump(74);assert(pl:GetAttribute("HeelKawnCraftSteps")==0 and not hud.ExperimentBench.CraftProgress.Visible)
 local a=assert(packets.actionResult);print('STEP','craft',a.message)
 if player.firstJourney.tool then assert(player.inventory.stone==n-2 and #player.inventory.tools>0);break end
 assert(player.inventory.stone==n)
end
assert(player.firstJourney.tool)
key('X');panel('');key('I');panel('Inventory');key('X');panel('')
target('berries')
action(w.bushes,'Berries')
key('B');panel('Build')
local beforeKit=player.inventory.wood
click(hud.BuildPalette,'Craft Step block')
pump(90);print('STEP','prepare component',packets.actionResult.message)
assert(player.inventory.kit_wooden_step==1 and player.inventory.wood==beforeKit-2)
key('X');panel('');key('I');panel('Inventory')
click(hud.PersonalPack,'Wooden step block');key('X');panel('')
body:PivotTo(frame(44,63,28));pl.Mouse.Target=workspace.Terrain;pl.Mouse.Hit=frame(50,60,28)
hud.SurvivalHotbar.AbsolutePosition=V(300,620);hud.SurvivalHotbar.AbsoluteSize=V(636,58)
local total=w.construction.count()
local input={UserInputType=Enum.UserInputType.MouseButton1,KeyCode=Enum.KeyCode.Unknown}
pump(6)
game.UserInputService.InputBegan:Fire(input,false);game.UserInputService.InputEnded:Fire(input,false)
pump(19)
print('STEP','place component',packets.actionResult.message)
assert(player.inventory.kit_wooden_step==0 and w.construction.count()==total+1)
print('PASS step kit placement and consumption')
local postBuild=w.construction.count()
local inventoryBefore=player.inventory.wood
remote:FireServer('playerAction','worldTool','build',V(52,60,32),'wooden_step',0)
pump(18)
assert(w.construction.count()==postBuild and player.inventory.wood==inventoryBefore and not packets.actionResult.success)
print('PASS second placement rejected without a kit')
local previous=w.stock.wood;local carried=player.inventory.wood
remote:FireServer('playerAction','interact',w.pile.Position,'shareWood')
pump(18)
assert(not packets.actionResult.success and w.stock.wood==previous and player.inventory.wood==carried)
print('PASS out-of-range stock interaction rejected')
key('N');panel('FieldBook')
pump(20);click(pg.HKFieldBook,'Residents');assert(player.tutorialSeen)
print('PASS first journey, inventory, build, resident list')
key('X');panel('');key('F');pump(25)
assert(player.observerMode)
key('N');pump(40);panel('FieldBook')
assert(packets.villageBook.observer and #packets.villageBook.people>=8)
local observed=0
for _,person in ipairs(packets.villageBook.people) do if person.choice then observed=observed+1 end end
assert(observed>0,'missing individual decision evidence')
print('PASS observed resident choices',observed)
local types={};local n=0;for _,p in ipairs(packets.villageBook.people)do if not types[p.task]then types[p.task]=true;n=n+1 end end;print('Distinct resident tasks in this fixture',n)
key('X');key('F');pump(20);assert(not player.observerMode)
print('PASS observer mode and return to play')

key('M');panel('Journal');key('X');key('K');panel('Trade');key('X')
key('O');panel('Settings');key('X');key('H');panel('Guide');key('X')
key('N');panel('FieldBook');pump(39);assert(not packets.villageBook.observer)
for _,person in ipairs(packets.villageBook.people) do assert(not person.choice and not person.last and not person.adjustment)end
click(pg.HKFieldBook,'Places');click(pg.HKFieldBook,'Timber');click(pg.HKFieldBook,'Show direction')
pump(3);panel('');assert(pg.HKFieldBook.Bearing.Visible)
print('PASS journal, trade, settings, help, direct field book and compass')
print('PASS simulation completed through tick sample',workspace:GetAttribute('HeelKawnCompletedTick'))
-- Continue the server clock with stationary, unanimated NPC fixtures to exercise
-- recurring jobs. This is not evidence of travel, actual productivity or FPS.
local sample=workspace:GetAttribute('HeelKawnCompletedTick')
assert(sample>=50)
pump(880)
assert(workspace:GetAttribute('HeelKawnCompletedTick')>=150)
assert(workspace:GetAttribute('HeelKawnStartup')=='Running' and not Survival.clockFault)
assert(worldFixture.save.storageAudit().opens==0)
assert(workspace:GetAttribute('HeelKawnLocalChoices')>0 and not HKDiag.genesis.enabled())
assert(workspace:GetAttribute('HeelKawnCloseStepErrors')==0)
print('PASS extended scheduler through sample',workspace:GetAttribute('HeelKawnCompletedTick'),'store opens',worldFixture.save.storageAudit().opens)
