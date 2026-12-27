"""Build the optional seeded terrain strip cache, never opening a Roblox save.
Run from the release with Python 3.11+, liblua5.4 and libzstd on Linux.
"""
from pathlib import Path
import sys, time,hashlib,base64,ctypes as C,ctypes.util,struct,json,tempfile
root=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(root/'Tests'))
from portable import run,geo
MATS='Air Basalt Grass Ground Ice LeafyGrass Limestone Mud Rock Sand Sandstone Slate Snow Water'.split()
PREFIX='''
math.clamp=function(x,a,b)return math.min(b,math.max(x,a))end
math.atan2=math.atan
table.create=function(n,v)local t={} if v~=nil then for i=1,n do t[i]=v end end;return t end
task={wait=function()end}
Enum={Material=__ENUM__};Color3={fromRGB=function(...)return {...}end}
Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z}end}
Region3={new=function(a,b)return {a=a,b=b}end}
local function noop()end
local print=noop
'''.replace('__ENUM__','{'+','.join(f'{v}={i}' for i,v in enumerate(MATS,1))+'}')
MOCK='''
local terrain={};local calls,voxels,reads,peak=0,0,0,0
function terrain:ReadVoxels(r,res)
 reads=reads+1
 local t={};local row=table.create((r.b.Z-r.a.Z)/4,0)
 for i=1,(r.b.X-r.a.X)/4 do t[i]=table.create((r.b.Y-r.a.Y)/4,row) end
 return t,t -- 0 means copy this existing cell at Play time
end
local function encode(r,res,m,o)
 assert(res==4)
 local nx,ny,nz=(r.b.X-r.a.X)/4,(r.b.Y-r.a.Y)/4,(r.b.Z-r.a.Z)/4
 assert(nx<=16 and ny<=132 and nz<=64 and #m==nx)
 local out={string.pack('<i2i2i2BBB',r.a.X,r.a.Y,r.a.Z,nx,ny,nz)}
 local preserved=0
 local char=string.char
 for i=1,nx do
  assert(#m[i]==ny)
  for j=1,ny do
   local a,b=m[i][j],o[i][j]
   assert(#a==nz and #b==nz)
   local k=1
   while k<=nz do
    local material,amount=a[k],b[k];local l=k+1
    while l<=nz and a[l]==material and b[l]==amount do l=l+1 end
    if material==0 then preserved=1 end
    assert(material>=0 and material<=14 and amount>=0 and amount<=1)
    if amount==0 then out[#out+1]=char(l-k,material)
    elseif amount==1 then out[#out+1]=char(l-k,material+16)
    else out[#out+1]=char(l-k,material+32)..string.pack('<d',amount) end
    k=l
   end
  end
 end
 calls=calls+1;voxels=voxels+nx*ny*nz;peak=math.max(peak,nx*ny*nz)
 out[1]=out[1]..char(preserved)
 return table.concat(out)
end
'''
CAPTURE='''
local file=assert(io.open(__OUT__,'wb'))
function terrain:WriteVoxels(...)
 local s=encode(...);file:write(string.pack('<I4',#s),s)
end
G.init(4401,{worldSize=1200})
local probes={}
for _,r in ipairs(G.getUpgradeRegions(7)) do
 for i=0,4 do
  local x,z=math.floor(r.x0+(r.x1-r.x0)*(.1+i*.2)),math.floor(r.z0+(r.z1-r.z0)*(.48+i*.035))
  probes[#probes+1]='['..x..','..z..','..string.format('%.16g',G.heightAt(x,z))..']'
 end
end
local s=G.generateTerrain(terrain,false,G.getUpgradeRegions(7))
file:close()
file=assert(io.open(__INFO__,'w'))
file:write(string.format('{"seed":4401,"size":1200,"from":7,"to":12,"calls":%d,"voxels":%d,"max":%d,"reads":%d,"columns":%d,"landPercent":%d,"peakHeight":%.16g,"probes":[%s]}',calls,voxels,peak,reads,s.columns,s.landPercent,s.peakHeight,table.concat(probes,',')))
file:close()
'''
z=C.CDLL(C.util.find_library('zstd'))
for f,t in [('ZSTD_compress',[C.c_void_p,C.c_size_t,C.c_void_p,C.c_size_t,C.c_int]),('ZSTD_decompress',[C.c_void_p,C.c_size_t,C.c_void_p,C.c_size_t]),('ZSTD_compressBound',[C.c_size_t])]:
 fn=getattr(z,f);fn.argtypes=t;fn.restype=C.c_size_t
def compress(d):
 buf=C.create_string_buffer(z.ZSTD_compressBound(len(d)))
 n=z.ZSTD_compress(buf,len(buf),d,len(d),8);assert n<=len(buf)
 c=buf.raw[:n];assert decompress(c,len(d))==d;return c
def decompress(c,n):
 raw=C.create_string_buffer(n);assert z.ZSTD_decompress(raw,n,c,len(c))==n;return raw.raw
def blocks(data):
 i=0
 while i<len(data):
  n=struct.unpack_from('<I',data,i)[0];i+=4
  yield data[i:i+n]
  i+=n
 assert i==len(data)
def bake(out):
 out.mkdir(parents=True,exist_ok=True)
 with tempfile.TemporaryDirectory() as tmp:
  f=Path(tmp)/'raw';i=Path(tmp)/'stats'
  t=time.time()
  code=PREFIX+'local G=(function()\n'+geo()+'\nend)()\n'+MOCK+CAPTURE.replace('__OUT__',json.dumps(str(f))).replace('__INFO__',json.dumps(str(i)))
  run(code)
  info=json.loads(i.read_text());print(f'Full generator captured in {time.time()-t:.1f}s',f.stat().st_size,info,flush=True)
  data=f.read_bytes()
  if len(sys.argv)>2:Path(sys.argv[2]).write_bytes(data)
  pages=[];raw=bytearray();count=0
  def flush():
   nonlocal raw,count
   if not count:return
   b64=base64.b64encode(compress(bytes(raw)))
   p=f'Slice{len(pages)+1:04d}';assert len(b64)<=160000
   (out/(p+'.txt')).write_bytes(b64)
   pages.append([p,count,len(raw),len(b64),hashlib.sha256(b64).hexdigest()])
   raw=bytearray();count=0
  for d in blocks(data):
   if len(raw)+len(d)>111000 or count>=16:flush()
   raw+=d;count+=1
  flush()
  info.update(pages=pages,materials=MATS,stream_sha256=hashlib.sha256(data).hexdigest())
  print('Validated zstd pages',len(pages),'bytes',sum(p[3] for p in pages),info['stream_sha256'])
  (out/'stats.json').write_text(json.dumps(info,indent=1))
if __name__=='__main__':bake(Path(sys.argv[1]) if len(sys.argv)>1 else root/'Terrain')
