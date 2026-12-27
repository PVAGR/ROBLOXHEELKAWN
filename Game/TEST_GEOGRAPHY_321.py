"""Run actual adapted geography and excavation functions, with mocked terrain/parts."""
import os,sys,unittest
from pathlib import Path
ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT/'Merge_FirstLight/Tests'))
from portable import adapt,run
H=Path(os.environ.get('HK_GEOGRAPHY_SOURCE',str(ROOT/'Complete_Embedded_Source/ServerStorage/HeelKawn')))
PRE='''
local mt={};local function vec(x,y,z)return setmetatable({X=x,Y=y,Z=z},mt)end
mt.__add=function(a,b)return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end
mt.__sub=function(a,b)return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end
mt.__div=function(a,b)return vec(a.X/b,a.Y/b,a.Z/b)end
mt.__mul=function(a,b)return vec(a.X*b,a.Y*b,a.Z*b)end
mt.__index=function(a,k)if k=='Magnitude' then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z) elseif k=='Unit' then return a/a.Magnitude end end
local cm={};local function cf(x,y,z)if type(x)=='table' then return setmetatable({p=x},cm) end;return setmetatable({p=vec(x or 0,y or 0,z or 0)},cm)end
cm.__mul=function(a,b)return cf(a.p+b.p)end
Vector3={new=vec};CFrame={new=cf,Angles=function()return cf(0,0,0)end,lookAt=function(a,b)return cf(a)end}
Color3={fromRGB=function(...)return {...}end};Enum={Material=setmetatable({},{__index=function(_,k)return k end}),PartType={Ball='Ball'}}
local writes,parts={},{};local waits=0
workspace={Terrain={FillBlock=function(self,pose,size,mat)writes[#writes+1]={pose=pose.p,size=size,mat=mat}end}}
task={wait=function()waits=waits+1 end};Instance={new=function()return {}end}
local art={part=function(root,name,pose,size,col,mat)local p={name=name,pose=pose.p,size=size,mat=mat};parts[#parts+1]=p;return p end,sign=function()end}
local works={next=function()return nil end,init=function()end,step=function()end,status=function()return '' end}
script={Parent={Underworks='works',VeilCraft='art'}};require=function(n)return n=='works' and works or art end
local function up(f,name,value)
 for i=1,100 do local n,v=debug.getupvalue(f,i);if not n then break end;if n==name then if value~=nil then debug.setupvalue(f,i,value) end;return v end end
 error('missing '..name)
end
'''
def mod(name):return '(function()\n'+adapt((H/(name+'.luau')).read_text())+'\nend)()\n'
class Geography(unittest.TestCase):
 def range(self,body):run(PRE+'local G='+mod('GreatRange')+body)
 def deep(self,body):run(PRE+'local X='+mod('Kharadum')+body)
 def test_profile(self):self.range('''assert(G.profile(nil,false));assert(not G.profile(nil,nil));assert(not G.profile({},true));assert(G.profile({rangeProfile=321},true));assert(not G.profile({rangeProfile=315},true))''')
 def test_new_mountains_and_sacred_regions(self):self.range('''local old=G.height(-1530,880,42);assert(old==42);G.setExpanded(true);assert(G.height(-1530,880,42)>150);assert(G.height(6700,0,390)==390);assert(G.height(0,-8620,90)==90);G.setExpanded(false);assert(G.height(-1530,880,42)==old)''')
 def test_sea_geometry_matches_height(self):self.range('''G.setExpanded(true);local x,z=5148,-6700;assert(G.height(x,z,24)==20);assert(G.height(x+30,z,24)==-40);assert(G.height(x+80,z,24)==-12);assert(G.height(x+100,z,24)==24);G.raise();local n=0;for _,q in ipairs(writes)do if q.mat=='Water' and q.pose.Z<-2400 and q.size.X==192 then n=n+1;assert(q.pose.Y+q.size.Y/2==40 and q.pose.Y-q.size.Y/2==-12)end end;assert(n==12);G.setExpanded(false);writes={};G.raise();for _,q in ipairs(writes)do assert(not(q.mat=='Water' and q.pose.Z<-2400 and q.size.X==192))end''')
 def test_foundation_chunk_volume(self):self.range('''G.raise();local n,vol=0,0;for _,q in ipairs(writes)do if q.mat=='Basalt' and q.pose.Y< -112 then n=n+1;assert(q.size.X==128 and q.size.Y==80 and q.size.Z==160);vol=vol+q.size.X*q.size.Y*q.size.Z;assert(q.pose.X-q.size.X/2>=-1210 and q.pose.X+q.size.X/2<=326 and q.pose.Z-q.size.Z/2>=394 and q.pose.Z+q.size.Z/2<=1034)end end;assert(n==96 and vol==3*512*160*640)''')
 def test_excavation_cap_and_actual_floor(self):self.deep('''local u={cuts=20};up(X.floor,'u',u);assert(X.maxCuts()==40);assert(not X.safeDepth(-1052,654,-225));u.cuts=40;assert(X.floor(-1052,654,-225)==-228);assert(X.safeDepth(-1052,654,-225));assert(not X.safeDepth(-1052,654,-240));assert(not X.safeDepth(-1052,900,-225));assert(X.safeDepth(-1052,700,-225));assert(not X.safeDepth(-1029,700,-225));assert(not X.safeDepth(-1070,700,-225));assert(not X.safeDepth(-1076,654,-225))''')
 def test_room_physical_geometry(self):self.deep('''local cut=up(X.init,'cut');local room=up(cut,'room');room(24);local wet,dry=0,0;for _,q in ipairs(writes)do if q.mat=='Water' then wet=wet+1;assert(math.abs(q.pose.X-(-668))==23 and q.size.X==22)end end;for _,q in ipairs(parts)do if q.name=='Deep promenade' then dry=dry+1;assert(q.pose.X==-668 and q.size.X==18 and q.pose.Y+q.size.Y/2==-132 and q.size.Z==124)end end;assert(wet==2 and dry==1);writes={};parts={};room(28);local fungi=0;for _,q in ipairs(parts)do if q.name=='Deep canopy' then fungi=fungi+1 end end;assert(fungi==16);for _,q in ipairs(writes)do assert(q.mat~='Water')end''')
 def test_continuing_excavation(self):self.deep('''local u={cuts=20,after=0,ore=0,artifacts=0};local d={state={food=20,salt=0},charter={state={works={[4]={labor=24}}},veil={advice=function()end}}};up(X.offer,'u',u);up(X.offer,'d',d);local r={adult=true,next=0,home=1};local p={index=1,soul=r,needs={hunger=1,energy=1}};assert(X.offer(p,100,vec(8,12,654)));assert(r.dig.work=='Excavating' and r.dig.level==20);local last=r.dig.path[#r.dig.path];assert(last.x==-572 and last.y==-108 and last.z==654);u.owner=nil;u.cuts=40;r.dig=nil;assert(not X.offer(p,100,vec(8,12,654)))''')
 def test_contact_before_new_cut(self):self.deep('''local u={cuts=20,after=0,ore=0,artifacts=0,records={},orders={}};local d={state={food=20,salt=0,folk={}},charter={state={works={[4]={labor=24}}},veil={advice=function()end},life={note=function()end}}};up(X.offer,'u',u);up(X.offer,'d',d);local r={adult=true,next=0,home=1,gifts={0,0,0,0,0,0,0},legacy={0,0,0,0,0,0,0},parents={}};local p={index=1,name='Miner',soul=r,needs={hunger=1,energy=1},model={PrimaryPart={Position=vec(8,12,654)}}};assert(X.offer(p,100,vec(8,12,654)));local q=r.dig;q.index=#q.path;q.x=-572;q.y=-108;q.z=654;q.wait=10;X.walk(p,101);assert(u.cuts==20 and #writes==0);p.model.PrimaryPart.Position=vec(-572,-108,654);X.walk(p,102);assert(u.cuts==21 and #writes==1 and q.dir==-1 and q.load>=1 and u.ore==0)''')
 def test_rebuild_only_earned_segments(self):self.deep('''local u={cuts=24,after=0,ore=0,artifacts=0,records={},orders={}};X.init({state={under=u,folk={}},root={}});local cuts,rooms=0,0;for _,p in ipairs(parts)do if p.name=='Downcast' then cuts=cuts+1 elseif p.name=='Deep promenade' then rooms=rooms+1 end end;assert(cuts==24 and rooms==1 and waits==6 and u.cuts==24);assert(not X.safeDepth(-1052,654,-225));local ok=pcall(X.init,{state={under={cuts=41},folk={}},root={}});assert(not ok)''')
 def test_source_wiring(self):
  w=(H.parent.parent/'ServerScriptService/HeelKawnWorld.luau').read_text();self.assertLess(w.index('.setExpanded(HKDiag.rangeProfile,HKDiag.rangeLayout)'),w.index('WorldGeo.init(Config.WORLD_SEED'));self.assertIn('snapshot.rangeProfile=HKDiag.rangeLayout',w);self.assertIn('not HKDiag.deep.safeDepth(root.Position.X,root.Position.Z,root.Position.Y)',w)
if __name__=='__main__':unittest.main(verbosity=2)
