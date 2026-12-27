"""HK326 isolated source checks. Run with Python 3.10+ and the Luau CLI."""
import os, subprocess, tempfile, unittest
from pathlib import Path
import model_bridge

ROOT=Path(__file__).resolve().parent/'Complete_Embedded_Source'
def source(name):
    return next(ROOT.rglob(name+'.luau')).read_text(encoding='utf8')

def extract(name,a,b):
    text=source(name)
    i=text.index(a)
    return text[i:text.index(b,i)]

def luau(body):
    with tempfile.TemporaryDirectory() as folder:
        p=Path(folder)/'check.luau'
        p.write_text(body,encoding='utf8')
        result=subprocess.run([os.environ.get('LUAU','luau'),str(p)],capture_output=True,text=True,timeout=20)
        if result.returncode: raise AssertionError(result.stdout+result.stderr)

def decisions():
    return """
local B={session=function()return 'one' end,stats={}}
local advisory={}
local function finite(x)return type(x)=='number' and x==x and math.abs(x)<math.huge end
local p={identityKey="resident",alive=true,bodyEpoch=0,controlEpoch=0,model={},needs={hunger=.9,energy=.7,warmth=.9}}
""" + extract('GenesisBrain','local Exact=(function()', 'local function queueExact') + extract('GenesisBrain','local function signature(p)','local function validId') + extract('GenesisBrain','function B.pendingReview','function B.advice')

class Decisions(unittest.TestCase):
    def test_stable_undertakings_keep_live_identity(self):
        luau(decisions()+"""
local opts={{type='repairTool',weight=2,toolKind='axe'},{type='benchCraft',weight=1,recipe='pack'}}
rankOffers(p,exactEligible(opts),5)
table.insert(opts,{type='mine',weight=50})
local rows=exactEligible(opts)
rankOffers(p,rows,25)
local reg,offers=exactOffer(opts,p,25,rows)
assert(#offers==2 and offers[1].action=='repairTool')
local token=offers[1].token
assert(Exact.resolve(reg,token,exactScope(p),30,rows).choice==opts[1])
opts[1].toolKind='hoe'
assert(not Exact.resolve(reg,token,exactScope(p),30,exactEligible(opts)))
opts[1].toolKind='axe'
table.insert(opts,table.clone(opts[1]))
assert(not Exact.resolve(reg,token,exactScope(p),30,exactEligible(opts)))
p.controlEpoch=1
assert(not Exact.resolve(reg,token,exactScope(p),30,rows))
rankOffers(p,rows,40)
assert(not rows[1].stable)
""")
    def test_weather_and_needs(self):
        luau(decisions()+"""
local row={focus='benchCraft',identity=p.identityKey,body=p.model,epoch=0,bodyEpoch=0,tick=20,started=os.clock(),completed=os.clock(),needs=table.clone(p.needs),signature=signature(p),weather='clear',registry={options={o1={action='benchCraft'}}},token='o1'}
advisory[p]=row
assert(B.pendingReview(p,40,'rain'))
assert(not B.pendingReview(p,40,'storm'))
row.registry.options.o1.action='forage'
assert(not B.pendingReview(p,40,'rain'))
p.needs.hunger=.1
assert(not B.pendingReview(p,40,'clear'))
p.needs.hunger=.9
assert(not B.pendingReview(p,2421,'clear'))
p.model={}
assert(not B.pendingReview(p,40,'clear'))
""")
    def test_supply_plan(self):
        luau("""
local L,S={},{}
local pool={food=1,wood=0,stone=0}
local h={labor=4}
local function store(i)return pool end
local function district(i)return h end
local t={life=L,index=function()return 1 end,R={census=function()return {{alive=true,task={type='mine'}},{alive=true},{alive=false}} end}}
""" + extract('VillageLife','local function workCost','\nend\n',) + '\nend\n' + extract('VillageLife','local function built','\nend\n') + '\nend\n' + extract('VillageLife','local function live(a,tick)','function L.signed') + """
local function order()return nil end
local priorities={}
""" + extract('Stewardship','local stockActions=', '-- R6 clothing') + """
local plan=L.supplyPlan(1,10)
assert(plan.job=='hall' and plan.stoneGap==1 and plan.woodGap==0 and plan.foodGap==1 and plan.mine==1)
local choices={{type='mine',weight=1},{type='chop',weight=1},{type='forage',weight=0},{type='deliver',weight=1}}
S.bias({inventory={stone=1}},choices,10,'Spring')
assert(choices[1].weight==1.5 and choices[2].weight==1 and choices[3].weight==0 and choices[4].weight>1)
assert(pool.stone==0)
h.labor=24;h.directive={action='mill',expires=25}
pool.wood=1;pool.stone=9
plan=L.supplyPlan(1,12)
assert(plan.woodGap==2 and plan.stoneGap==0)
assert(L.supplyPlan(1,30).woodGap==0 and L.supplyPlan(4,30)==nil)
""")
    def test_keeper_display(self):
        plan=dict(foodGoal=4,job='mill',woodGap=2,stoneGap=0)
        record=model_bridge.keeper_record(dict(wood=1,stone=9,food=2,supplyPlan=plan),47)
        self.assertIn('tick 47',record)
        self.assertIn('wood 1',record)
        self.assertIn('mill gap 2 wood, 0 stone',record)
        self.assertEqual(model_bridge.keeper_record(dict(reportFor='prior',wood=2),30),'')
        self.assertEqual(model_bridge.keeper_record({},30),'')

class Persistence(unittest.TestCase):
    def test_checkpoint_yields_only_after_copy(self):
        luau("local WorldSave={}\n"+extract('WorldSave','local function computeChecksum','local function prepareSave')+
              extract('WorldSave',' local V={}; WorldSave.Continuity=V',' -- Backend contract:')+"""
local world={simTick=8,time={day=1},people={{name='A',needs={food=.81}}},sparse={[4]='four',x=false}}
local n=0
local env=V.localEnvelope(world,12,function()
 world.people[1].needs.food=.2
 world.simTick=9
 return function() n+=1 end
end)
local restored=V.decode(env.wire)
assert(n>0 and restored.people[1].needs.food==.81 and restored.simTick==8)
assert(restored.sparse[4]=='four' and restored.sparse.x==false)
assert(env.checksum==computeChecksum(env))
assert(unpackRaw(env).simTick==8)
assert(not pcall(V.localEnvelope,{simTick=5},0))
""")

class Presentation(unittest.TestCase):
    def test_visibility(self):
        luau(extract('HeelKawnPresentation','local axes=','local faded=')+"""
local function v(x,y,z)return {X=x,Y=y,Z=z} end
local box={CFrame={PointToObjectSpace=function(_,p)return p end,VectorToObjectSpace=function(_,p)return p end},
 Size=setmetatable({},{__mul=function()return v(1,1,1)end})}
assert(intersects(box,v(0,0,0),v(0,0,-2)))
assert(intersects(box,v(-4,0,0),v(8,0,0)))
assert(not intersects(box,v(-4,0,0),v(1,0,0)))
assert(not intersects(box,v(2,0,0),v(0,0,2)))
assert(not intersects(box,v(0,0,4),v(0,0,5)))
""")
    def test_mesh_failure_reveals_source_parts(self):
        luau(extract('HeelKawnPresentation','local function restore(part)','local function paint')+"""
local function part(orig,mesh)
 return {Transparency=mesh and 0 or 1,GetAttribute=function(_,k)
  if k=='HKBeforeVisual' then return orig elseif k=='HKBeforeShadow' then return true elseif k=='HKMeshVisual' then return mesh end
 end,IsA=function()return true end}
end
local parent,leaf,mesh=part(0,false),part(.3,false),part(nil,true)
mesh.Parent=parent;mesh.Name='HKTrunkMesh'
function parent:GetChildren()return {leaf,mesh}end
fallback(mesh)
assert(parent.Transparency==0 and leaf.Transparency==.3 and mesh.Transparency==1 and leaf.CastShadow)
""")
if __name__=='__main__':unittest.main()
