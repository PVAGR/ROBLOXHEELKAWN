"""Deterministic social and budget tests with a controlled roster."""
from pathlib import Path
import sys
import model_bridge as b
sys.path.insert(0,'Merge_FirstLight/Tests')
from portable import H,adapt,run
for x in ('Hold','Truce','Trade','Work','Alliance','Raid'):
 r=b.parse_report('ADVICE coordination\nVOTE '+x+'\nDear Creator, this is synthetic test evidence.')
 b.validate_response('letter',r)
 assert r['civicPreference']==x and r['text'].startswith('Dear')
try:b.validate_response('letter',dict(r,civicPreference='spawn'))
except ValueError:pass
else:raise AssertionError
print('PASS six scoped preferences and invalid response rejection',flush=True)
run(Path('Merge_FirstLight/Tests/engine.lua').read_text()+'\nlocal R=(function()\n'+adapt((H/'RiverCouncil.luau').read_text())+'\nend)()\n'+r"""
local people={}
local function newp(name)
 local p={alive=true,name=name,identityKey=name,needs={hunger=.8,warmth=.5},personality="Brave"}
 table.insert(people,p);return p
end
newp('First');newp('Second')
local noop=function()end
R.init({world=workspace,letters={rows={}},people=people,tick=0,branches={},center=V(0,60,0),pool={wood=1,stone=7,food=4},ground=function(x,z)return V(x,60,z)end,clear=function()return true end,found=function(i,k)return newp(i..'p'..k)end,record=noop,refresh=noop,open=noop,marker=function()return new('Part',workspace)end})
local e=R.state.edges[1]
local a,b=R.towns[1].pool,R.towns[2].pool
R.resolve(e,1)
assert(e.status=='Trading' and a.wood==2 and a.stone==6 and a.wood+b.wood==7 and a.stone+b.stone==9)
R.resolve(e,2)
assert(e.status=='Working together' and R.state.projects[2].wood==1 and a.wood==1)
R.resolve(e,3);R.resolve(e,4)
assert(e.status=='Allied')
print('PASS stock-conserving trade, paid joint work and bilateral alliance')
e.trust=0
for _,p in ipairs(R.census(1)) do p.needs.hunger=.1 end
a.food=0;b.food=5
R.resolve(e,5)
assert(e.status=='Hostile' and b.food==4 and a.food==1)
R.resolve(e,6);assert(e.status=='Truce');R.resolve(e,7);assert(e.cool==0)
a.food=0;R.state.projects[2].lit=true
R.resolve(e,8);assert(e.status=='Hostile' and b.food==4 and a.food==0)
print('PASS majority raid, food transfer, truce and beacon defence')
e.cool=0;e.trust=0
for _,p in ipairs(R.census(1))do
 p.needs.hunger=.9
 table.insert(R.letters.rows,{authorId=p.identityKey,village='founding',civicPreference='Hold',model='qwen3.5:9b',observedTick=9,evidence={councilNotice={}}})
end
a.food=3
R.resolve(e,11);assert(e.status=='Guarded' and e.left:find('[Q]',1,true))
R.resolve(e,500);assert(not e.left:find('[Q]',1,true))
for i=1,50 do R.resolve(e,501+i) end
assert(#R.state.news[1]==24)
print('PASS Qwen preference fixture, expiry and bounded village histories')
""")
