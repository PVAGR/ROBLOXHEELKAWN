"""HK332: route searches survive far-off door changes; near or unjournaled ones still cancel."""
from pathlib import Path
src=(Path(__file__).parent/'Complete_Embedded_Source/ServerStorage/HeelKawn/Construction.luau').read_text()
i=src.index('function Construction.standingMotionUnchanged');j=src.index('function Construction.observeStandingFootprint',i)
import sys,ctypes,ctypes.util
sys.path.insert(0,str(Path(__file__).parent/'Merge_FirstLight/Tests'))
from portable import run
run('''local Construction={revisionEvidenceEnabled=true}
local lane={}
function Construction.standingSearchBounds() return {minX=-48,maxX=48,minZ=-48,maxZ=48} end
function Construction.revisionEvidenceBetween(_,old,new) local r,m={},0;for s=old+1,new do if lane[s] then r[#r+1]=lane[s] else m=m+1 end end;return r,m end
'''+src[i:j]+'''
lane[1]={box={minX=900,maxX=905,minZ=0,maxZ=2}};assert(Construction.standingMotionUnchanged({},"doors",0,1),"far door keeps search")
lane[2]={box={minX=40,maxX=60,minZ=0,maxZ=2}};assert(not Construction.standingMotionUnchanged({},"doors",0,2),"near door cancels")
assert(not Construction.standingMotionUnchanged({},"doors",0,3),"missing journal cancels")
lane[3]={};assert(not Construction.standingMotionUnchanged({},"collider",2,3),"no box cancels")
Construction.revisionEvidenceEnabled=false;assert(not Construction.standingMotionUnchanged({},"doors",0,1))
print("PASS route searches: far keep, near/unknown cancel")''')
