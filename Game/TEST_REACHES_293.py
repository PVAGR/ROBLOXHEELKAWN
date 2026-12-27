from pathlib import Path
import sys
sys.path[:0]=['Merge_FirstLight/Tests','Merge_FirstLight/Build']
from portable import run,geo,H,adapt
from bake import PREFIX
run(PREFIX.replace('local print=noop','CFrame={}')+'local G=(function()\n'+geo()+'\nend)()\nlocal R=(function()\n'+adapt((H/'RiverCouncil.luau').read_text())+'\nend)()\n'+"""
G.init(4401,{worldSize=2400})
for i,a in ipairs(R.routes)do
 local bad=0;local worst=0;local min=1
 for n=0,400 do
  local f=.1+.8*n/400
  local x,z=a[1]+(a[3]-a[1])*f,a[2]+(a[4]-a[2])*f
  local h=G.heightAt(x,z)
  if not G.isWater(x,z) or G.riverProximity(x,z)<.5 then bad=bad+1 end
  worst=math.max(worst,h);min=math.min(min,G.riverProximity(x,z))
 end
 print(a[5],'dry samples',bad,'max floor',worst,'min river',min)
 assert(bad==0)
end
""")
