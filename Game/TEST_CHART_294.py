from BAKE_294 import *
from bake import decompress
from portable import H,adapt
out=Path('WideTerrain')
idx=json.loads((out/'index.json').read_text())
with tempfile.TemporaryDirectory() as td:
 files={};sha=hashlib.sha256()
 for name,rawlen,encodedlen,digest in idx['pages']:
  data=(out/(name+'.txt')).read_bytes()
  assert len(data)==encodedlen and hashlib.sha256(data).hexdigest()==digest
  raw=decompress(base64.b64decode(data),rawlen)
  sha.update(raw)
  (Path(td)/name).write_bytes(raw)
 assert sha.hexdigest()==idx['sha']
 run(PREFIX.replace('local print=noop','')+'local G=(function()\n'+geo()+'\nend)()\n'+
     'local foldername='+json.dumps(td+'/')+'\n'+r"""
G.init(4401,{worldSize=2400})
assert(G.getWorldSize()==2400 and G.getDreamRegion().z==-8620 and G.getDreamRegion().radius==1840)
local mountains=G.getCelestialMountains();assert(mountains[1].x==6700 and mountains[2].x==-6700 and mountains[1].radius==1300)
assert(G.heightAt(6700,0)==400 and G.heightAt(-6700,0)==400 and G.dreamAt(0,-8620))
print('PASS mainland 2400, islands +/-6700, Dreamland -8620')
CFrame={new=function(...)return {...}end}
local service={}
function service:DecompressBuffer(b)return b end
function service:Base64Decode()return self.raw end
game={GetService=function()return service end}
Enum.CompressionAlgorithm={Zstd=1}
buffer={fromstring=function(x)return x end,len=string.len,readi16=function(b,k)return (string.unpack('<i2',b,k+1)) end,readu8=function(b,k)return b:byte(k+1)end}
local folder={}
function folder:FindFirstChild(k)
 local file=assert(io.open(foldername..k,'rb'));service.raw=file:read('*a');file:close()
 local b=assert(io.open('WideTerrain/'..k..'.txt','rb'));local data=b:read('*a');b:close()
 return {Value=data}
end
local t={};local calls,bulk,vox,cols,probes=0,0,0,0,0
function t:Clear()end
function t:FillBlock(cf,s,m)assert(s.X>0 and s.Y>0 and s.Z>0 and s.X*s.Y*s.Z/64<=4194304);bulk=bulk+1 end
function t:WriteVoxels(region,res,mat,occ)
 local a,b=region.a,region.b
 assert(res==4 and (b.X-a.X)==#mat*4 and (b.Y-a.Y)==#mat[1]*4 and (b.Z-a.Z)==#mat[1][1]*4)
 calls=calls+1
 for x,line in ipairs(mat)do
  for y,row in ipairs(line)do
   local weights=occ[x][y]
   for z=1,#mat[1][1] do
    assert(row[z] and weights[z]>=0 and weights[z]<=1)
    if row[z]==Enum.Material.Water then assert(a.Y+4*y<=40) end
   end
   vox=vox+#row
  end
 end
 cols=cols+#mat*#mat[1][1]
 for _,j in ipairs({1,#mat[1][1]})do
  local actual=a.Y
  for y=1,#mat[1]do
   local m=mat[1][y][j]
   if m~=Enum.Material.Water and m~=Enum.Material.Air then actual=a.Y+4*(y-1)+4*occ[1][y][j] end
  end
  assert(math.abs(actual-G.heightAt(a.X+2,a.Z+4*j-2))<=.008)
  probes=probes+1
 end
end
"""+"\nlocal M=(function()\n"+adapt((H/'TerrainStrips.luau').read_text())+"\nend)()\n"+"""
local result=M.apply(G,t,folder,function(a,b)assert(a<=b)end)
assert(cols==8387352 and calls==3677)
print('PASS 229 pages,',calls,'writes,',bulk,'fills,',vox,'voxel values,',probes,'surface comparisons')
for z=484,548,4 do for x=-40,56,4 do assert(G.heightAt(x,z)>53)end end
print('PASS rock cover above the cave homes')
""")
