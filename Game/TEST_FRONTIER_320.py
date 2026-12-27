"""Execute adapted Frontier functions with plain Lua fixtures; not native movement or rendering."""
import unittest,sys,os
from pathlib import Path
ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT/'Merge_FirstLight/Tests'))
from portable import adapt
from lua_test_harness import run
SRC=Path(os.environ.get('HK_FRONTIER_SOURCE',str(ROOT/'Complete_Embedded_Source/ServerStorage/HeelKawn/Frontier.luau')))
PRE='''
script={Parent={VeilCraft={}}};require=function()return {}end
local mt={};local function vec(x,y,z)return setmetatable({X=x,Y=y,Z=z},mt)end
mt.__add=function(a,b)return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
mt.__sub=function(a,b)return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
mt.__index=function(a,k)if k=='Magnitude' then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) end end
Vector3={new=vec};CFrame={new=function()end,Angles=function()end};Color3={fromRGB=function()end};Enum={Material={}}
math.clamp=function(x,a,b)return math.max(a,math.min(b,x))end
local F=(function()\n'''
POST='''\nend)()
local function up(f,name,value)
 for i=1,100 do local n,v=debug.getupvalue(f,i);if not n then break end;if n==name then if value~=nil then debug.setupvalue(f,i,value) end;return v end end
 error('missing '..name)
end
local family=up(F.step,'family');local newborn=up(F.step,'newborn');local identify=up(newborn,'identify');local village=up(newborn,'village')
local h={folk={},levels={3,3,3,3,0},food=20,stock=20,began=0,recent={},progress=0,goods=0,health=100,grafts=0}
up(village,'s',{h});local town={life={note=function()end},R={ground=function(x,z)return vec(x,400,z)end}}
local choose=up(F.step,'choose')
local record=up(F.step,'record');up(record,'t',town)
for j=1,4 do local n=newborn(5,0);n.x=0;n.y=0;n.z=0;n.activity='Resting';n.hunger=95;n.rest=95 end
'''
class Frontier(unittest.TestCase):
 def case(self,code):run(PRE+adapt(SRC.read_text())+POST+code)
 def test_stable_genes_and_parentage(self):self.case('''
 local a,b=h.folk[1],h.folk[2];a.genes={stature=10,pigment=10,aptitude=10,temper=10};b.genes={stature=90,pigment=90,aptitude=90,temper=90};a.affinity=500;b.affinity=500;a.trained=20
 local n=newborn(5,1000,{a,b});assert(n.id=='frontier:5:5' and n.generation==1 and n.parents[1]==a.id and n.parents[2]==b.id)
 for _,x in pairs(n.genes) do assert(x>=43 and x<=57) end
 assert(n.affinity==0 and n.trained==0 and next(n.knowledge)==nil and n.young)
 local old=n.genes;identify(5,5,n);assert(n.genes==old and n.id=='frontier:5:5')
 ''')
 def test_capacity_and_relatedness(self):self.case('''
 assert(family(h,1000));local a,b=h.folk[1],h.folk[2];local n=newborn(5,1000,{a,b});assert(not family(h,3000))
 h.levels[5]=3;h.food=8;assert(not family(h,3000));h.food=20
 for _,x in ipairs(h.folk) do x.young=true end
 a.young=nil;n.young=nil;n.rest=100;n.hunger=100;assert(not family(h,3000))
 b.young=nil;a.young=true;assert(not family(h,3000));h.folk[3].young=nil;assert(family(h,3000))
 ''')
 def test_personal_paid_practice(self):self.case('''
 local action=up(F.step,'action');local study=up(action,'study');local n=h.folk[1];n.focus=100;n.genes.aptitude=80
 local a={i=5,n=n};study(a,h,n,1000);assert(h.stock==19 and h.goods==0 and next(n.knowledge)==nil)
 n.focus=100;study(a,h,n,1100);assert(h.stock==18 and h.goods==1 and n.knowledge['Heat-tempered alloy'].effort==6)
 local b=h.folk[2];b.focus=100;b.genes.aptitude=80;study({i=5,n=b},h,b,1200);assert(h.goods==1 and next(b.knowledge)==nil)
 h.stock=0;study({i=5,n=b},h,b,1300);assert(b.trained==1 and h.goods==1)
 ''')
 def test_annex_only_when_crowded_and_site_valid(self):self.case('''
 local a={i=5,n=h.folk[1],j=1};local n=a.n;n.genes.aptitude=90
 choose(a,1000,'Shelter');assert(n.target~=5)
 newborn(5,1000,{h.folk[1],h.folk[2]});n.goal=nil;choose(a,1100,'Shelter');assert(n.activity=='Building' and n.target==5)
 h.builder=nil;n.goal=nil;town.R.ground=function(x,z) return nil end;choose(a,1200,'Shelter');assert(n.target~=5)
 ''')
 def test_fact_identity_and_housing(self):self.case('''
 local f=F.facts(5);assert(f.housingCapacity==5 and #f.residents==4 and #f.projects==5)
 assert(f.residents[1].id=='frontier:5:1' and f.residents[1].generation==0)
 ''')
if __name__=='__main__':unittest.main(verbosity=2)
