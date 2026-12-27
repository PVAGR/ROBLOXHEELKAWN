"""Measure the actual immutable chart and projected runtime palette; no Roblox execution."""
from pathlib import Path
import json,struct,base64,sys,hashlib,collections,re
import numpy as np
root=Path(__file__).resolve().parent
sys.path[:0]=[str(root/'Merge_FirstLight/Build'),str(root/'Merge_FirstLight/Tests')]
from bake import decompress
idx=json.loads((root/'WideTerrain/index.json').read_text());sel=[];before=collections.Counter();after=collections.Counter();total=changed=0;minmax=[99999,-99999,99999,-99999]
for i,(name,n,b,digest) in enumerate(idx['pages'],1):
 data=(root/'WideTerrain'/(name+'.txt')).read_bytes();assert hashlib.sha256(data).hexdigest()==digest
 raw=decompress(base64.b64decode(data),n);off=0;hit=False
 while off<len(raw):
  x,z,w,d,lo,hi=struct.unpack_from('<hhBBhh',raw,off);off+=10
  a=np.frombuffer(raw,dtype=np.dtype([('h','<i2'),('m','u1')]),count=w*d,offset=off).reshape(w,d);off+=3*w*d
  h=a['h'].astype(float)/64;m=a['m'];X=x+4*np.arange(w)[:,None]+2;Z=z+4*np.arange(d)[None,:]+2
  mask=(X**2+(Z+8620)**2<=(1840*1.18)**2)&(h>40)
  if not mask.any():continue
  hit=True;total+=int(mask.sum());before.update(map(int,m[mask]))
  dx=np.abs(h[np.minimum(np.arange(w)+1,w-1)]-h[np.maximum(np.arange(w)-1,0)])/np.where((np.arange(w)>0)&(np.arange(w)<w-1),8,4)[:,None]
  dz=np.abs(h[:,np.minimum(np.arange(d)+1,d-1)]-h[:,np.maximum(np.arange(d)-1,0)])/np.where((np.arange(d)>0)&(np.arange(d)<d-1),8,4)[None,:]
  meadow=.5+.25*np.sin(X*.017+np.sin(Z*.009))+.25*np.cos(Z*.013+X*.004)
  new=np.where(h-40<2.5,2,np.where(h-40>130,8,np.where(np.maximum(dx,dz)>.85,np.where(meadow>.36,8,4),np.where(meadow>.48,3,1))))
  after.update(map(int,new[mask]));changed+=int((mask&(m!=new)).sum())
  xx,zz=np.where(mask);minmax=[min(minmax[0],x+4*int(xx.min())+2),max(minmax[1],x+4*int(xx.max())+2),min(minmax[2],z+4*int(zz.min())+2),max(minmax[3],z+4*int(zz.max())+2)]
 if hit:sel.append(i)
 assert off==len(raw)
source=(root/'Complete_Embedded_Source/ServerStorage/HeelKawn/TerrainStrips.luau').read_text();assert sel==list(map(int,re.search(r'local selected=\{([0-9,]+)\}',source).group(1).split(',')))
assert sum(before.values())==sum(after.values())==total and (after[1]+after[3])/total>.8 and after[5]==0
print(json.dumps(dict(selected_pages=sel,land_columns=total,changed_columns=changed,old_counts=before,projected_counts=after,bounds=minmax,material_codes={'1':'Grass','2':'Sand','3':'LeafyGrass','4':'Rock','5':'Snow','6':'Ground','7':'Mud','8':'Limestone'}),indent=2))
