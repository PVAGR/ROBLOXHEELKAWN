"""Replay the actual cached loader into a Lua recorder. Verify every row
including fractional occupancy and preserve sentinels. No Roblox renderer."""
from pathlib import Path
import tempfile,sys,json,base64,time,struct,hashlib
from portable import adapt,run,ROOT,H,geo
sys.path.insert(0,str(ROOT/'Build'))
from bake import PREFIX,MOCK,decompress
src=ROOT/'Terrain'
info=json.loads((src/'stats.json').read_text())
code=PREFIX+'local G=(function()\n'+geo()+'\nend)()\nlocal strips=(function()\n'+adapt((H/'TerrainStrips.luau').read_text())+'\nend)()\n'+MOCK
test=r'''
local folder={}
function folder:FindFirstChild(n)
 local f=assert(io.open(dir..n,'rb'));local raw=f:read('*a');f:close()
 return {Value=raw}
end
local bytes=assert(io.open(dir..'replay','wb'))
function terrain:WriteVoxels(...)
 local s=encode(...);bytes:write(string.pack('<I4',#s),s)
end
local rev=7
function terrain:GetAttribute(k)if k=='HeelKawnTerrainRev' then return rev elseif k=='HeelKawnSeed' then return 4401 end end
local corrupt=false
local simulation={
 Base64Decode=function(_,v)return v end,
 DecompressBuffer=function(_,v)
  if corrupt then error('missing decoder') end
  return decoded[v]
 end
}
game={GetService=function(_,n)assert(n=='EncodingService');return simulation end}
Enum.CompressionAlgorithm={Zstd=0}
buffer={fromstring=function(s)return s end,len=string.len,readi16=function(s,k)return (string.unpack('<i2',s,k+1))end,readu8=function(s,k)return s:byte(k+1)end,readf64=function(s,k)return (string.unpack('<d',s,k+1))end}
G.init(4401,{worldSize=1200})
local last=0
local function record(n,max)assert(n>last and n<=max);last=n end
rev=11;assert(strips.apply(G,terrain,folder,record)==nil);rev=7
corrupt=true;assert(strips.apply(G,terrain,folder,record)==nil);corrupt=false
G.init(4402,{worldSize=1200});assert(strips.apply(G,terrain,folder,record)==nil)
assert(calls==0)
G.init(4401,{worldSize=1200})
local result=strips.apply(G,terrain,folder,record)
assert(result and result.landPercent==17 and result.peakHeight==400 and last==1845)
assert(calls==1845 and voxels==92641824 and peak==135168 and terrain.WaterWaveSize==.18)
bytes:close()
'''
with tempfile.TemporaryDirectory() as temp:
 pre='local dir='+json.dumps(temp+'/')+';local decoded={}\n'
 for name,count,n,length,sha in info['pages']:
  b=(src/(name+'.txt')).read_bytes();assert hashlib.sha256(b).hexdigest()==sha
  d=decompress(base64.b64decode(b,validate=True),n)
  (Path(temp)/name).write_bytes(b);(Path(temp)/(name+'.raw')).write_bytes(d)
  pre+='do local f=assert(io.open(dir.."'+name+'.raw","rb")); decoded[folder:FindFirstChild("'+name+'").Value]=f:read("*a");f:close() end\n'
 # libzstd was invoked by Python. Expose decoded payload to the test stand-in.
 init,tail=test.split('local bytes=',1)
 t=time.time()
 run(code+'\nlocal dir='+json.dumps(temp+'/')+'\n'+init+pre+'local bytes='+tail)
 h=hashlib.sha256((Path(temp)/'replay').read_bytes()).hexdigest()
 print('Full replay incl. record and comparison adapter, seconds',round(time.time()-t,2))
 print('Expected',info['stream_sha256'],'\nActual  ',h)
 assert h==info['stream_sha256']
 print('PASS 1,845 strips / 92,641,824 voxel slots / 135,168 maximum. Source ordering, bounds, materials, occupancy and preserve markers match. Wrong seed, revision and unavailable decoder fall back before any write.')
