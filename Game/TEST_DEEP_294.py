from pathlib import Path
import sys
sys.path.insert(0,'Merge_FirstLight/Tests')
from portable import H,adapt,run
def module(n):return '(function()\n'+adapt((H/(n+'.luau')).read_text())+'\nend)()\n'
run(Path('Merge_FirstLight/Tests/engine.lua').read_text()+'\nlocal D='+module('DeepRoad')+'local genes='+module('Inheritance')+r"""
local pool={food=7,stone=0}
local project={lit=false}
local council={towns={{name='A',pool=pool},{name='B'},{name='C'}},state={projects={project},edges={},news={{}}},record=function()end,refresh=function()end}
D.excavate();D.init(workspace,{heightAt=function()return 52 end},council,nil,0)
local s=D.state
for k=1,60 do D.step(k) end
assert(s.fruit==0 and s.carried==4 and s.mode=='Returning')
for k=61,240 do D.step(k) end
assert(s.mode=='Returning' and pool.food==6 and s.carried==1)
project.lit=true;s.z=11;s.mode='Raiding';s.carried=0
D.step(241);assert(pool.food==6 and s.carried==0)
s.z=11;s.mode='Raiding';s.trust=2
D.step(242);assert(pool.food==5 and pool.stone==1 and s.carried==1)
assert(D.caveFloor(8,512,31)==28 and not D.caveFloor(8,512,66))
local actor={heritage={genes={},worked={},builds=0,practice=0,credits=2}}
for n=1,4 do
 actor.ancestry=n;local boosts=0
 for _,k in ipairs({'hunting','woodcutting','farming','foraging','trading','building','tooling'}) do
  local amount=genes.train(actor,k,10)
  if amount==12 then boosts=boosts+1 else assert(amount==10) end
 end
 assert(boosts==2)
end
print('PASS foraging and return cargo, raid debit, defense, truce conversion, interior floor and equal two-skill bonuses')
""")
