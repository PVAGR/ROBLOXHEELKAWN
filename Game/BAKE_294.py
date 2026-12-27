"""Offline column cache for the expanded chart. Run in Game with Lua 5.4 and libzstd."""
import sys,json,struct,tempfile,hashlib,base64
from pathlib import Path
sys.path[:0]=['Merge_FirstLight/Tests','Merge_FirstLight/Build']
from portable import run,geo
from bake import PREFIX,compress
code=PREFIX.replace('local print=noop','')+'local G=(function()\n'+geo()+'\nend)()\n'+r'''
G.init(4401,{worldSize=2400})
local f=assert(io.open(outfile,"wb"))
local count=0
for _,r in ipairs(G.getGenerationRegions()) do
 for x=r.x0,r.x1-1,192 do for z=r.z0,r.z1-1,192 do
  local nx,nz=math.min(48,(r.x1-x)//4),math.min(48,(r.z1-z)//4)
  local rows={};local lo,hi=999,-999
  for i=1,nx do for j=1,nz do
   local a,b=x+4*i-2,z+4*j-2
   local h=G.heightAt(a,b);local m=1
   if h>25 then
    local c=G.climateAt(a,b)
    if h>155 or c=='winter' and h>45 then m=5
    elseif h>98 then m=4
    elseif h<42 or c=='desert' then m=2
    elseif c=='dreaming' then m=6
    elseif G.riverProximity(a,b)>.5 then m=7
    elseif c=='jungle' then m=3 end
   end
   local y=math.floor(h*64+.5);lo=math.min(lo,y);hi=math.max(hi,y)
   rows[#rows+1]=string.pack('<i2B',y,m)
  end end
  if hi>24*64 or lo<24*64 then
   f:write(string.pack('<i2i2BBi2i2',x,z,nx,nz,lo,hi),table.concat(rows));count=count+1
  end
 end end
 print('region',r.x0,r.z0,count)
end
f:close()
'''
if __name__=='__main__':
 out=Path('WideTerrain');out.mkdir(exist_ok=True)
 with tempfile.TemporaryDirectory() as td:
  path=Path(td)/'cols';run("local outfile="+json.dumps(str(path))+"\n"+code)
  raw=path.read_bytes()
 i=0;batch=b'';pages=[];cols=0
 def flush():
  if not batch:return
  data=base64.b64encode(compress(batch));name='Wide%04d'%(len(pages)+1)
  assert len(data)<160000
  (out/(name+'.txt')).write_bytes(data)
  pages.append([name,len(batch),len(data),hashlib.sha256(data).hexdigest()])
 while i<len(raw):
  x,z,nx,nz,lo,hi=struct.unpack_from('<hhBBhh',raw,i)
  l=10+3*nx*nz
  if len(batch)+l>112000:flush();batch=b''
  batch+=raw[i:i+l];i+=l;cols+=nx*nz
 flush();assert i==len(raw)
 (out/'index.json').write_text(json.dumps(dict(columns=cols,pages=pages,sha=hashlib.sha256(raw).hexdigest()),indent=1))
 print('PASS baked',len(pages),cols,len(raw))
