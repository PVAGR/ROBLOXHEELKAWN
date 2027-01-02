from pathlib import Path
import json, math
import numpy as np
import trimesh as t
from trimesh.visual.material import PBRMaterial
from trimesh.visual.texture import TextureVisuals
OUT=Path(__file__).parent
PALETTE={'oak':(122,75,43,255),'oak_light':(153,99,55,255),'oak_dark':(83,49,32,255),'iron':(58,66,68,255),'bronze':(168,113,45,255),'gold':(218,162,68,255),'glass':(255,184,72,255),'teal':(38,96,98,255)}
def paint(m,mat):
    c=PALETTE[mat]; m.visual=TextureVisuals(uv=np.zeros((len(m.vertices),2)),material=PBRMaterial(name=mat,baseColorFactor=np.array(c)/255.,metallicFactor=.65 if mat in ('iron','bronze','gold') else 0.,roughnessFactor=.42 if mat in ('iron','bronze','gold') else .8,emissiveFactor=[.65,.23,.025] if mat=='glass' else [0,0,0])); return m
def box(size,loc,mat,bevel=.025):
    x,y,z=np.array(size)/2; b=min(bevel,x*.35,y*.35,z*.35)
    pts=[]
    for sx in (-1,1):
      for sy in (-1,1):
       for sz in (-1,1):
        pts.extend([(sx*(x-b),sy*y,sz*z),(sx*x,sy*(y-b),sz*z),(sx*x,sy*y,sz*(z-b))])
    m=t.convex.convex_hull(pts); m.apply_translation(loc); return paint(m,mat)
def cyl(r,h,loc,mat,sections=12):
    m=t.creation.cylinder(radius=r,height=h,sections=sections); m.apply_translation(loc); return paint(m,mat)
def beam(a,b,w,mat):
    a,b=np.array(a),np.array(b); d=b-a; m=box((w,w,np.linalg.norm(d)),(0,0,0),mat,min(w*.12,.02)); m.apply_transform(t.geometry.align_vectors([0,0,1],d)); m.apply_translation((a+b)/2); return m
def add(s,name,m): s.add_geometry(m,node_name=name,geom_name=name)
def crate():
 s=t.Scene(); add(s,'body',box((1.12,.92,.90),(0,0,.47),'oak_dark'))
 for i in range(5):
  x=-.448+i*.224
  for y in [-.477,.477]: add(s,f'plank_{i}_{y}',box((.216,.045,.84),(x,y,.47),'oak' if i%2 else 'oak_light',.012))
  add(s,f'top_{i}',box((.216,.93,.055),(x,0,.947),'oak_light' if i%2 else 'oak',.012))
 for i in range(4):
  y=-.345+i*.23
  for x in [-.577,.577]: add(s,f'side_{i}_{x}',box((.045,.22,.84),(x,y,.47),'oak' if i%2 else 'oak_light',.012))
 for z in [.09,.85]:
  for y in [-.50,.50]: add(s,f'rail_{z}_{y}',box((1.24,.10,.12),(0,y,z),'oak_dark'))
  for x in [-.60,.60]: add(s,f'siderail_{z}_{x}',box((.10,1.05,.12),(x,0,z),'oak_dark'))
 for y in [-.56,.56]: add(s,f'brace_{y}',beam((-.51,y,.16),(.51,y,.78),.11,'oak_light'))
 for x in [-.66,.66]: add(s,f'sidebrace_{x}',beam((x,-.43,.16),(x,.43,.78),.11,'oak_light'))
 return s
def barrel():
 s=t.Scene(); n=12; zs=[.04,.15,.55,.95,1.06]; rs=[.38,.44,.50,.44,.38]
 for i in range(n):
  a=2*math.pi*i/n+.009; b=2*math.pi*(i+1)/n-.009; v=[]
  for z,r in zip(zs,rs): v.extend([(r*math.cos(a),r*math.sin(a),z),(r*math.cos(b),r*math.sin(b),z)])
  f=[]
  for j in range(4): f.extend([(2*j,2*j+1,2*j+3),(2*j,2*j+3,2*j+2)])
  inner=[((r-.035)*math.cos(ang),(r-.035)*math.sin(ang),z) for z,r in zip(zs,rs) for ang in (a,b)]
  v+=inner; f += [(c+10,b+10,a+10) for a,b,c in list(f)]
  for j in range(4):
   for k in (0,1):
    q=2*j+k; f.extend([(q,q+2,q+12),(q,q+12,q+10)])
  for q in (0,8): f.extend([(q,q+1,q+11),(q,q+11,q+10)])
  m=t.Trimesh(vertices=v,faces=f,process=True); m.fix_normals(); add(s,f'stave_{i:02}',paint(m,'oak_light' if i%3==0 else 'oak'))
 add(s,'lid',cyl(.379,.055,(0,0,1.035),'oak_dark')); add(s,'bottom',cyl(.379,.055,(0,0,.04),'oak_dark'))
 for i,z in enumerate([.18,.88]):
  r=.452; vs=[]
  for zz,rr in [(z-.045,r),(z+.045,r),(z-.045,r-.035),(z+.045,r-.035)]: vs.extend([(rr*math.cos(2*math.pi*j/n),rr*math.sin(2*math.pi*j/n),zz) for j in range(n)])
  fs=[]
  for j in range(n):
   k=(j+1)%n
   for a,b in [(0,1),(1,3),(3,2),(2,0)]: fs.extend([(a*n+j,a*n+k,b*n+k),(a*n+j,b*n+k,b*n+j)])
  m=t.Trimesh(vertices=vs,faces=fs,process=True); m.fix_normals(); add(s,f'iron_hoop_{i}',paint(m,'iron'))
  for j in range(0,n,3):
   a=2*math.pi*j/n; add(s,f'rivet_{i}_{j}',box((.04,.04,.045),(r*math.cos(a),r*math.sin(a),z),'bronze',.009))
 return s
def chest():
 s=t.Scene(); add(s,'body',box((1.32,.76,.56),(0,0,.31),'oak_dark'))
 for i in range(4):
  z=.13+i*.135
  for y in [-.394,.394]: add(s,f'plank_{i}_{y}',box((1.29,.035,.126),(0,y,z),'oak_light' if i%2 else 'oak',.012))
 for i in range(4):
  z=.13+i*.135
  for x in [-.674,.674]: add(s,f'end_{i}_{x}',box((.035,.74,.126),(x,0,z),'oak',.012))
 # arched lid: cross-section in y,z, along x
 ys=np.linspace(-.39,.39,9); zz=.59+.24*np.sqrt(np.maximum(0,1-(ys/.40)**2)); v=[(x,y,z) for x in [-.68,.68] for y,z in zip(ys,zz)]+[(-.68,-.39,.59),(-.68,.39,.59),(.68,-.39,.59),(.68,.39,.59)]
 m=t.convex.convex_hull(v); add(s,'arched_lid',paint(m,'oak_light'))
 for x in [-.49,.49]:
  for i in range(len(ys)-1): add(s,f'lid_band_{x}_{i}',beam((x,ys[i],zz[i]+.015),(x,ys[i+1],zz[i+1]+.015),.075,'iron'))
  for y in [-.421,.421]: add(s,f'body_band_{x}_{y}',box((.09,.04,.53),(x,y,.32),'iron',.012))
 for z in [.10,.55]:
  for y in [-.42,.42]: add(s,f'edge_{z}_{y}',box((1.39,.065,.075),(0,y,z),'oak_dark'))
 add(s,'lock_plate',box((.20,.06,.23),(0,-.46,.53),'bronze')); add(s,'keyhole',box((.045,.018,.075),(0,-.5,.53),'iron',.008))
 for x in [-.48,.48]: add(s,f'hinge_{x}',box((.14,.07,.12),(x,.45,.59),'bronze'))
 return s
def lantern():
 s=t.Scene(); add(s,'base',box((.42,.42,.09),(0,0,.07),'iron')); add(s,'base_trim',box((.39,.39,.045),(0,0,.13),'bronze'))
 add(s,'amber_glass',box((.29,.29,.43),(0,0,.37),'glass',.025))
 for x in [-.18,.18]:
  for y in [-.18,.18]: add(s,f'corner_{x}_{y}',box((.055,.055,.52),(x,y,.37),'iron',.008))
 for z in [.18,.57]:
  for y in [-.18,.18]: add(s,f'rail_{z}_{y}',box((.37,.045,.045),(0,y,z),'bronze',.008))
  for x in [-.18,.18]: add(s,f'rail_side_{z}_{x}',box((.045,.37,.045),(x,0,z),'bronze',.008))
 v=[(x,y,.64) for x in [-.23,.23] for y in [-.23,.23]]+[(x,y,.79) for x in [-.075,.075] for y in [-.075,.075]]
 add(s,'roof',paint(t.convex.convex_hull(v),'teal')); add(s,'cap',cyl(.065,.06,(0,0,.82),'bronze',8))
 for i in range(12):
  a=2*math.pi*i/12; b=2*math.pi*(i+1)/12
  add(s,f'loop_{i}',beam((.09*math.cos(a),0,.94+.09*math.sin(a)),(.09*math.cos(b),0,.94+.09*math.sin(b)),.025,'iron'))
 return s
assets={'HK_TradeCrate':crate(),'HK_OakBarrel':barrel(),'HK_TravelChest':chest(),'HK_AmberLantern':lantern()}
metadata=[]; rot=t.transformations.rotation_matrix(-math.pi/2,[1,0,0]); combined=t.Scene()
for i,(name,s) in enumerate(assets.items()):
 bounds=s.bounds; triangles=sum(len(m.faces) for m in s.geometry.values()); meshes=len(s.geometry)
 for n in s.graph.nodes_geometry:
  transform,g=s.graph[n]; m=s.geometry[g].copy(); m.apply_transform(transform); m.apply_translation((i*1.8,0,0)); add(combined,name+'_'+n,m)
 s.apply_transform(rot); p=OUT/(name+'.glb'); p.write_bytes(s.export(file_type='glb')); loaded=t.load(p,force='scene'); assert sum(len(m.faces) for m in loaded.geometry.values())==triangles
 metadata.append({'asset':name,'file':p.name,'dimensions_m':(bounds[1]-bounds[0]).round(3).tolist(),'triangles':triangles,'editable_meshes':meshes,'pivot':'ground center (lantern bottom center)','collision':'simple box or cylinder; lantern noncolliding when hung','status':'prototype; native import and creator approval pending'})
combined.apply_transform(rot); (OUT/'HK_Props_01_Display.glb').write_bytes(combined.export(file_type='glb'))
(OUT/'asset_manifest.json').write_text(json.dumps({'units':'meters; Roblox scale must be calibrated against current avatar','coordinate_system':'glTF Y up','assets':metadata},indent=2))
print(json.dumps(metadata,indent=2))
