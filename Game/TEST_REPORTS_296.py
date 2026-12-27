"""Reproduce the reported supply and routing cases without injecting outcomes into the game."""
from test276 import W,PRE
from lua_test_harness import extract,run
from model_bridge import report_current_project_context
import sys
sys.path[:0]=['Merge_FirstLight/Tests','Merge_FirstLight/Build']
from portable import geo
from bake import PREFIX
run(PRE+"""
cost.wood=5;a.type='wide_floor'
for _,n in ipairs({3,5,6}) do
 p.inventory.wood=n
 Survival.observeShelterStep(p,t,q,a,cost,'fetching_materials')
 local out=assert(Survival.currentShelterStep(p,simTick))
 assert(out.site.x==2 and out.site.y==4 and out.site.z==6)
 assert(out.funded==(n>=5) and out.deficit.wood==math.max(0,5-n))
end
p.needs={hunger=.9,energy=.8}
p.freeFor=function()return 6 end
local tree={}
nearestTree=function()return tree end
Survival.resourceDeferred=function()return false end
for _,r in ipairs({{'furnish','bed',3,1},{'construct','shelter',5,3},{'furnish','workbench',4,0}}) do
 p.inventory.wood=r[4]
 Survival.noteSupplyDetour(p,{type=r[1],kind=r[2]},{wood=r[3]})
 local nextTask=assert(Survival.localHarvest(p))
 assert(nextTask.resourceTarget==tree and nextTask.type=='chop' and not Survival.localHarvest(p))
 assert(p.inventory.wood==r[4])
 Survival.noteSupplyDetour(p,{type=r[1],kind=r[2]},{wood=r[3]})
 p.inventory.wood=r[3];assert(not Survival.localHarvest(p))
end
print('PASS wide_floor 3/5, 5/5 and 6/5, site coordinates, bed and bench supply detours, no free timber')
""")
for n in [3,5,6]:
 p={'observation':{'projects':{'shelter':{'status':'blocked','detail':'Missing material for planned component'}},'materialCosts':{'shelter':{'wood':5}},'ownInventory':{'wood':n}}}
 obs=report_current_project_context(p)['observation']
 assert obs['remainingFromCarriedOnly']['shelter']['wood']==max(0,5-n)
 assert ('detail' in obs['projects']['shelter'])==(n<5)
print('PASS prompt separates present deficits from historical material trouble')
snippet=extract(W,'  if not path and standingGoal and why=="Supported route expansion limit"','  if why=="Computational route pending"')
run("""
local function point(x)return setmetatable({x=x},{__sub=function(a,b)return {Magnitude=math.abs(a.x-b.x)}end})end
local pos,target=point(0),point(10)
local radius=2
local standingGoal,planarDistance=true,10
local Survival={count=function()end}
local Construction={}
local function trial(x)
 local n={};local path,why=nil,"Supported route expansion limit"
 Construction.navigationSupportedHorizon=function()return {point(x)} end
"""+snippet+"""
 return path,why,n
end
local path,why,n=trial(6)
assert(path and not why and n.supportedPath)
assert(not trial(-4) and not trial(0))
print("PASS a checked segment must reduce distance after a search limit")
""")
run(PREFIX.replace('local print=noop','CFrame={}')+'local G=(function()\n'+geo()+'\nend)()\n'+"""
G.init(4401,{worldSize=2400})
for _,site in ipairs({{-460,-650},{570,-690}}) do
 for k=0,24 do
  local rad=k==0 and 0 or 32+(k%3)*11;local a=k*2.399963
  local x=site[1]+rad*math.cos(a);local z=site[2]+rad*math.sin(a)
  assert(G.heightAt(x,z)>43 and not G.isWater(x,z))
 end
end
local min=10000
for z=654,879,2 do
 for x=-28,44,2 do min=math.min(min,G.heightAt(x,z)) end
end
print("Lowest overhead terrain",min)
assert(min>34)
for z=514,672,2 do
 for _,x in ipairs({-72,88}) do assert(G.heightAt(x,z)>50) end
end
for x=-90,106,2 do assert(G.heightAt(x,654)>48) end
print('PASS two dry town centers, 48 dry resource sites and continuous overhead terrain on both descents and connecting route')
""")
