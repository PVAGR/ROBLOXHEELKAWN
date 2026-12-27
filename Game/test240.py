import unittest, json,hashlib,re
from pathlib import Path
from lxml import etree as E
from lua_test_harness import run,extract
P=Path(__file__).resolve().parent
S=P/'Complete_Embedded_Source'
U=(S/'StarterPlayer/StarterPlayerScripts/HeelKawnPlayerUI.luau').read_text()
I=(S/'StarterPlayer/StarterPlayerScripts/HeelKawnInterface.luau').read_text()
W=(S/'ServerScriptService/HeelKawnWorld.luau').read_text()
C=(S/'ServerStorage/HeelKawn/CreatorBoard.luau').read_text()
BOARD='table.clone=function(t)local q={};for k,v in pairs(t)do q[k]=v end;return q end\nlocal B=(function()\n'+C+'\nend)()\n'
MOCK='''local records,hosts={},{};local construction={getComponent=function(id)return records[id] end,creatorBoardHost=function(id)return hosts[id] end};local created=0
local function rec(id,progress)records[id]={id=id,progress=progress,incarnation='inc'..id};hosts[id]={Parent={}} end
local function candidate(id,v,order)return {id=id,village=v,incarnation='inc'..id,order=order or id,kind='wall',side=-1} end
local function create(host,a)created=created+1;return {Parent=host,Destroy=function(self)self.Parent=nil end}end
local function person(id,v)return {identityKey=id,settlementId=v,alive=true,model={},spark={},fullName=function()return id end}end
'''
def adapt(s):return re.sub(r'\b([A-Za-z_]\w*(?:\.\w+)*)\s*(\+=|-=|\*=|/=|\.\.=)\s*',lambda m:m[1]+' = '+m[1]+' '+m[2][:-1]+' ',s)
class Board(unittest.TestCase):
 def test_no_board_before_real_completion(self):run(BOARD+MOCK+'''local s=B.new();rec(1,.9);B.mountPlan(s,{candidate(1,'founding')},construction,create);assert(not next(s.mounts) and created==0);records[1].progress=1;B.mountPlan(s,{candidate(1,'founding')},construction,create);assert(B.mountLive(s,'founding',construction) and created==1)''')
 def test_one_board_per_village_and_no_replacement(self):run(BOARD+MOCK+'''local s=B.new();rec(1,1);rec(2,1);rec(3,1);B.mountPlan(s,{candidate(2,'founding'),candidate(1,'founding'),candidate(3,'branch')},construction,create);assert(created==2 and s.mounts.founding.id==1 and s.mounts.branch.id==3);B.mountPlan(s,{candidate(2,'founding',0),candidate(3,'branch')},construction,create);assert(created==2 and s.mounts.founding.id==1)''')
 def test_distinct_villages_cannot_mount_same_host(self):run(BOARD+MOCK+'''local s=B.new();rec(1,1);B.mountPlan(s,{candidate(1,'founding'),candidate(1,'branch')},construction,create);assert(created==1)''')
 def test_destroyed_host_replacement(self):run(BOARD+MOCK+'''local s=B.new();rec(1,1);rec(2,1);B.mountPlan(s,{candidate(1,'founding')},construction,create);local part=s.mounts.founding.part;records[1]=nil;B.mountPlan(s,{candidate(2,'founding')},construction,create);assert(not part.Parent and s.mounts.founding.id==2 and created==2)''')
 def test_save_restore_original_host(self):run(BOARD+MOCK+'''local s=B.new();rec(1,1);rec(2,1);B.mountPlan(s,{candidate(2,'founding')},construction,create);local saved=B.export(s);assert(saved and saved.mountRefs.founding.kind=='wall' and saved.mountRefs.founding.side==-1);local t=B.new();assert(B.restore(t,saved));B.mountPlan(t,{candidate(1,'founding'),candidate(2,'founding')},construction,create);assert(t.mounts.founding.id==2);saved.mountRefs.founding.side=3;assert(not B.restore(B.new(),saved))''')
 def test_letters_village_partition_and_old_archive(self):run(BOARD+MOCK+'''local s=B.new();local a=person('a');local b=person('b','branch');for i=1,19 do local p=i%2==0 and a or b;local r=B.begin(s,p,i,i);assert(B.finish(s,r,{write=true,model='qwen',text='actual text'},i,true))end;local page=B.page(s,nil,'branch');assert(page.total==10 and #page.rows==8 and page.nextBefore);local second=B.page(s,page.nextBefore,'branch');assert(#second.rows==2 and not second.nextBefore);for _,r in ipairs(page.rows)do assert(r.village=='branch')end;s.rows[2].village=nil;assert(B.page(s,nil,'founding').total==9);assert(B.restore(B.new(),B.export(s)))''')
 def test_silent_or_stale_migrant(self):run(BOARD+MOCK+'''local s=B.new();local a=person('a');local r=B.begin(s,a,1,1);assert(B.finish(s,r,{write=false,model='qwen',text=''},2,true));assert(#s.rows==0 and s.silence==1);r=B.begin(s,a,3,3);a.settlementId='branch';assert(not B.finish(s,r,{write=true,model='qwen',text='not delivered'},4,true));assert(#s.rows==0 and s.discarded==1)''')
 def test_only_eligible_board_village_selected(self):run(BOARD+MOCK+'''local s=B.new();local a=person('a');local b=person('b','branch');assert(not B.choose(s,{a,b},1,function()return false end));assert(B.choose(s,{a,b},2,function(p)return B.village(p)=='branch' end)==b)''')
 def test_async_board_removal_discards_letter(self):run(BOARD+MOCK+'''local s=B.new();local a=person('a');local enabled=true;local cb;task={spawn=function(f)cb=f end};B.enabled=function()return true end;local brain={available=function()return true end,reserve=function()return true end,release=function()end,session=function()return 'test' end,receipts=function()return {}end,request=function()return {write=true,model='qwen',text='actual'}end};B.step(s,{a},10,brain,'clear',function()return enabled end);assert(s.pending and #s.rows==0);enabled=false;cb();assert(s.discarded==1 and #s.rows==0)''')
 def test_world_candidates_real_geometry_gate(self):
  f=extract(W,'function HKDiag.boardCandidates()','function HKDiag.boardStep()')
  run(BOARD+'''local HKDiag={creatorBoard=B,creatorLetters=B.new()};local people={{alive=true,homeSite={x=0,z=0,hx=4,hz=4},identityKey='a'}};local Survival={commonwealth={groups={}}};local ev={};local ConstructionMind={evaluateSite=function()return ev end,isUsable=function(e)return e.usable end};local wall={id=1,incarnation='inc1',progress=1,type='full_wall',position={X=0,Z=-3.75},rotationY=0,createdAtTick=2};local Construction={getNearXZ=function()return {wall}end,getByType=function()return {}end,getComponent=function()return nil end};\n'''+f+'''assert(#HKDiag.boardCandidates()==0);ev={usable=true,coverage=1,floor=1,walls=.5,doorCount=1};assert(#HKDiag.boardCandidates()==0);ev.walls=1;ev.doorCount=0;assert(#HKDiag.boardCandidates()==0);ev.doorCount=1;local rows=HKDiag.boardCandidates();assert(#rows==1 and rows[1].side==-1 and rows[1].village=='founding');wall.progress=.5;assert(#HKDiag.boardCandidates()==0)''')
 def test_physical_click_and_authorization(self):
  self.assertIn("part:SetAttribute('CreatorBoardVillage',a.village)",C);self.assertIn('detector.MouseClick:Connect',C);self.assertIn('part.CanCollide=false',C);self.assertIn('b.enabled() and player==Players:GetPlayers()[1]',W);self.assertIn('if not game:GetService("RunService"):IsStudio() or #Players:GetPlayers()~=1',W);self.assertIn('data.placed=live',W)
class UI(unittest.TestCase):
 def test_actual_inventory_toggle_both_modes(self):
  f=extract(U,' local function togglePack()','\n local function toggleBuilder()') if False else re.search(r' local function togglePack\(\).*',U).group(0)
  run('''local observing=true;local pack={Visible=false};local builder={Visible=false};local craft={Visible=false};local selected=1;local possessions={commerce={close=function()end},closeChest=function()end};local function refreshPack()end;local function selectSlot()end;\n'''+f+'''\ntogglePack();assert(pack.Visible);togglePack();assert(not pack.Visible);observing=false;togglePack();assert(pack.Visible)''')
 def test_actual_inventory_key_and_debounce(self):
  f=extract(U,' local lastPackKey=-10',' CAS:BindActionAtPriority("HeelKawnPack"')
  run('''local now=10;os.clock=function()return now end;local observing=true;local UserInputService={GetFocusedTextBox=function()return nil end};local opened=0;local function togglePack()opened=opened+1 end;local function hideTip()end\n'''+f+'''\ninventoryKey();inventoryKey();assert(opened==1);now=11;inventoryKey();assert(opened==2);UserInputService.GetFocusedTextBox=function()return {}end;now=12;inventoryKey();assert(opened==2)''')
 def test_no_periodic_observer_inventory_close(self):
  s=extract(U,'  if data.type=="playerState" and data.inventory then','  elseif data.type=="modeChange" then');self.assertNotIn('pack.Visible=false',s);self.assertIn('possessions.dropButton.Visible=not observing',s);self.assertNotIn('command=="Inventory" or command=="Craft"',U);self.assertIn('if command=="Inventory" then togglePack()',U)
 def test_no_observer_mutation(self):
  f=extract(U,' local function act(action,...)',' local function gear(recipe)');run('''local observing=true;local sent=0;local playerActionEvent={FireServer=function()sent=sent+1 end}\n'''+f+'''\nact('dropResource','wood');act('repair','x');act('sprint',true);assert(sent==0);act('sprint',false);assert(sent==1);observing=false;act('gear','stone');assert(sent==2)''')
 def test_default_deck_and_fallback(self):
  self.assertIn('local expanded=true',I);self.assertIn('gui:SetAttribute("NavigationReady",true)',I);self.assertIn('HeelKawnEmergencyNavigation',U);self.assertIn('fallback.Enabled=not (shell and shell:GetAttribute("NavigationReady"))',U);self.assertIn('header.Active=false',I)
 def test_ui_syntax_portable(self):
  for n in ['HeelKawnPlayerUI','HeelKawnInterface','CreatorBoardUI']:
   run(adapt((S/'StarterPlayer/StarterPlayerScripts'/(n+'.luau')).read_text()),False)
  run(C,False);run(adapt(extract(W,'function HKDiag.boardCandidates()','function HKDiag.schedulerFault(err)')),False)
 def test_manifest_and_preservation(self):
  m=json.loads((P/'MANIFEST_240.json').read_text());self.assertEqual(m['unchanged_existing'],40);self.assertEqual(len(m['changed_existing']),6);self.assertEqual(hashlib.sha256((P/'HeelKawn_240_Village_Board.rbxlx').read_bytes()).hexdigest(),m['candidate_sha256']);self.assertEqual(len(E.parse(str(P/'HeelKawn_240_Village_Board.rbxlx')).xpath('//Item/Properties/ProtectedString[@name="Source"]')),46)
  for k,h in m['source_sha256'].items():self.assertEqual(hashlib.sha256((S/(k+'.luau')).read_bytes()).hexdigest(),h)
if __name__=='__main__':unittest.main(verbosity=2)
