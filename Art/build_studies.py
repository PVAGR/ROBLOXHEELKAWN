"""Blender 4.5. Run on an empty file. Requires numpy. Outputs go under v01."""
import bpy,random,math,json,sys
from pathlib import Path
from math import sin,cos,pi,exp,sqrt
from mathutils import Vector as V
import numpy as np
out=Path(__file__).resolve().parent/'v01'
out.mkdir(exist_ok=True)
tau=pi*2
pal={'Bark':'684334','Root':'47312b','Ridge':'b78354','Fern':'387158','Glass':'62b99d','Moss':'96ba68','Iris':'9583ce','Seed':'e6b05a','Stone':'414758','Slate':'58677b','Clay':'9c6447','Calcite':'dbc599','Lichen':'74824c','Skin':'98684e','Ear':'713d34','Lid':'634434','Brow':'33272a','Pupil':'150f1b','Amber':'f1af4a','Linen':'355659','Copper':'c7864a','Salt':'d4eee5','Hair':'473536','Wax':'e4bd85','Leather':'613b30','Proxy':'555555'}
def rgb(h):return [int(h[i:i+2],16)/255 for i in (0,2,4)]
def material(name):
 if name in mats:return mats[name]
 m=bpy.data.materials.new(name)
 m.use_nodes=True
 bs=m.node_tree.nodes.get('Principled BSDF')
 base=rgb(pal[name])
 m.diffuse_color=(*[a**2.2 for a in base],1)
 bs.inputs['Roughness'].default_value=.32 if name in ['Copper','Amber','Pupil','Salt'] else .76
 if name=='Copper':bs.inputs['Metallic'].default_value=.6
 N=256
 y,x=np.mgrid[0:N,0:N]*tau/N
 grain=np.random.default_rng(47+len(name)).normal(0,.023,(N,N))
 if name in ['Bark','Root','Ridge','Hair']:
  z=x*13+sin(1)*np.sin(y*2+2*np.sin(x))+1.3*np.sin(3*x+y)
  grain+=.11*np.sin(z)+.044*np.sin(3*z)-.22*np.maximum(0,np.cos(z))**9
 elif name in ['Stone','Slate','Clay','Calcite']:
  z=y*8+np.sin(2*x+y)+.5*np.cos(5*x)
  grain+=.09*np.sin(z)+.12*np.maximum(0,np.cos(z*3))**10
 elif name in ['Moss','Glass','Fern','Iris']:
  grain+=.08*np.sin(17*y-6*np.abs(x-pi))+.26*np.exp(-60*(x-pi)**2)+.09*np.cos(x)
 elif name=='Linen':grain+=.06*(np.sin(65*x)*np.sin(65*y))
 else:grain+=.035*np.sin(3*y+np.cos(6*x))+.025*np.cos(x*3)
 pixels=np.ones((N,N,4),np.float32)
 pixels[:,:,:3]=np.clip(np.array(base)[None,None,:]*(1+grain[:,:,None]),0,1)
 im=bpy.data.images.new(name+'_Albedo',N,N,alpha=False)
 im.pixels.foreach_set(pixels.ravel())
 im.filepath_raw=str(out/(name+'.png'));im.file_format='PNG';im.save();im.pack()
 tex=m.node_tree.nodes.new('ShaderNodeTexImage');tex.location=(-480,300);tex.image=im
 m.node_tree.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
 mats[name]=m
 return m
def point(a,r,z=0):return V((r*cos(a),r*sin(a),z))
def mesh(label,mat,rings,wrap=True,cap=True,smooth=True):
 n=len(rings[0]);f=[];uv=[]
 for i in range(len(rings)-1):
  for j in range(n if wrap else n-1):
   b=(j+1)%n
   f.append((i*n+j,i*n+b,(i+1)*n+b,(i+1)*n+j))
   uv.extend([(u/(n if wrap else n-1),v/(len(rings)-1))for u,v in ((j,i),(j+1,i),(j+1,i+1),(j,i+1))])
 if wrap and cap:
  for i,ix in [(0,list(reversed(range(n)))),(len(rings)-1,list(range(n)))]:
   f.append(tuple(i*n+j for j in ix));uv.extend([(.5+.46*cos(tau*j/n),.5+.46*sin(tau*j/n))for j in ix])
 key=(label,mat,smooth)
 vs,fs,us=parts.setdefault(key,([],[],[]))
 k=len(vs);vs.extend([tuple(p)for ring in rings for p in ring])
 fs.extend([tuple(k+j for j in face)for face in f]);us.extend(uv)
def tube(label,m,points,width,n=7,smooth=True):
 ps=list(map(V,points));rings=[];u=None;n=max(4,n//2) if low else n
 for i,p in enumerate(ps):
  d=(ps[min(i+1,len(ps)-1)]-ps[max(i-1,0)]).normalized()
  u=d.orthogonal().normalized() if u is None else (u-u.dot(d)*d).normalized()
  b=d.cross(u)
  rings.append([p+width[i]*(u*cos(tau*j/n)+b*sin(tau*j/n))for j in range(n)])
 mesh(label,m,rings,smooth=smooth)
def orb(label,m,c,r,warp=None,n=16,k=10):
 n,k=(max(6,n//2),max(4,k//2)) if low else (n,k)
 def spot(a,b):
  x,y,z=cos(a)*cos(b),sin(a)*cos(b),sin(b)
  p=V(c)+V((x*r[0],y*r[1],z*r[2]))
  return warp(p,x,y,z) if warp else p
 mesh(label,m,[[spot(tau*j/n,pi*(i/k-.5)*.993) for j in range(n)]for i in range(k+1)])
def tree():
 global proxy
 proxy=[((0,0,0),(.06,0,2.8),.41),((.06,0,2.8),(-.35,.03,5.45),.28)]
 trunk=[(.1,0,-.18),(.05,0,.42),(.25,.1,1.35),(.06,0,2.8),(-.46,.05,4),(-.35,.03,5.45),(.25,0,6.45),(.32,.12,7.54)]
 tube('Leaning bole','Bark',trunk,[.93,.72,.48,.43,.38,.3,.21,.09],13)
 for j in range(9):
  a=tau*j/9
  tube('Fluted buttress','Root' if j%3==0 else 'Bark',[point(a+.2,.23,2.1+.8*sin(j)),point(a,.58,.82),point(a-.25,1.2,.28),point(a-.3,1.85+.47*cos(j),-.04),point(a,2.4,-.15)],[.13,.32,.24,.14,.025])
 if not low:
  for j in range(8):
   tube('Cambium seam','Ridge' if j%3==1 else 'Root',[V(p)+point(j*tau/8+i*.23,r) for i,(p,r) in enumerate(zip(trunk,[.92,.71,.47,.42,.37,.29,.2,.08]))],[.06,.058,.055,.042,.038,.029,.022,.007],4)
 for b in range(12):
  a=b*2.39996
  p=V(trunk[4+b//3]);length=(3.75-b*.19)*(.86+.19*cos(b*9))
  elbow=p+point(a-.18,length*.46,.64);tip=p+point(a,length,1.13+.3*sin(b))
  tube('Crown arms','Bark',[p,elbow,tip],[.24-b*.011,.132,.036])
  for k in [-1,0,1]:
   end=tip+point(a+k*1.6,.92,.28+.32*cos(k+b))
   tube('Fan rachis','Root',[elbow,tip,end],[.065,.05,.012],5)
   count=6 if low else 13
   for j in range(count):
    phi=a+(j/(count-1)-.5)*4.5
    base=end.lerp(tip,(j%3)*.14)
    L=.75+.64*(.5+.5*cos(j*8+b))
    side=point(phi+pi/2,.19 if not low else .37)
    rows=[]
    for f,w in ([(0,.08),(.45,1),(1,.035)] if low else [(0,.06),(.25,.8),(.56,1),(.82,.55),(1,.025)]):
     c=base+point(phi,L*f,L*(.43*sin(f*pi)-.36*f+.14*cos(j)*f))
     rows.append([c+side*w,c+V((0,0,.09*w)),c-side*w])
    mesh('Folded leaves',['Fern','Glass','Moss','Fern','Glass'][(j+b+k)%5],rows,False,False,False)
   if k==0 or (k==1 and not low):
    drop=1.12+.38*sin(b*14+k)
    mid=end+point(a,.08,-drop)
    tube('Pendant racemes','Ridge',[end,mid],[.017,.009],4)
    for l in range(3 if low else 6):
     pos=mid+point(l*2.4,.052,l*.1)
     orb('Bell calyx','Iris' if l%3 else 'Seed',pos,(.094,.09,.156),n=7,k=4)
def stone():
 global proxy
 proxy=[((-2.52,0,-.1),(-2.3,0,3.4),.83),((2.33,0,-.1),(2.34,0,3.5),.8),((-2.3,0,3.98),(2.4,0,3.95),.7)]
 for j in range(7 if low else 13):
  f=j/(6 if low else 12)
  r=1.84+f*1.54
  rings=[]
  for i in range(11 if low else 23):
   a=pi*i/(10 if low else 22)
   p=V((r*cos(a)+.3*sin(2*a),.18*cos(3*a)+.8*f-.4,(r+1.35)*sin(a)-.26+.18*sin(4*a+f)))
   d=V((cos(a),0,sin(a)))
   rings.append([p+d*(w+.06*sin(i*5+j*11))+V((0,y*(.89+.15*cos(i*2+j)),0)) for w,y in [(-.13,-.58),(-.05,-.91),(.105,-.81),(.158,-.36),(.14,.67),(-.052,.92),(-.124,.65)]])
  mesh('Wave-cut ribs',['Slate','Stone','Slate','Clay','Stone','Calcite','Slate'][j%7],rings,smooth=False)
 for j in range(7 if low else 23):
  a=j*2.4
  pos=point(a,.68+.27*sin(a*3),.08)+V(((-2.54 if j%2 else 2.65),0,0))
  orb('Tide rubble','Stone' if j%3 else 'Slate',pos,(.29+.2*sin(j),.47,.36),n=7,k=4)
 if not low:
  for j in range(32):
   a=.46+(j*2.39%2.18)
   pos=V((3.36*cos(a)+.3*sin(2*a),.4+.18*cos(3*a)+.49*sin(j*3.5),4.71*sin(a)-.23+.18*sin(4*a+1)))
   orb('Crust colonies','Lichen',pos,(.16,.21,.1),n=7,k=4)
def portrait():
 global proxy
 proxy=[((0,0,.14),(0,0,1.85),.54)]
 def face(p,x,y,z):
  f=max(0,-y)**3
  p.y-=f*(.19*exp(-((z+.6)*5)**2)+.14*exp(-((z-.26)*8)**2)-.09*exp(-((z-.055)*10)**2))
  p.y-=.098*exp(-((abs(x)-.51)*4.6)**2-((z+.18)*5.7)**2)*max(0,-y)
  p.x*=1-.18*max(0,-z)
  return p
 orb('Face planes','Skin',(0,0,1.62),(.688,.593,.819),face,48,32)
 tube('Neck','Skin',[(0,.06,.22),(0,.04,.89),(0,.1,1.38)],[.49,.379,.46],18)
 for j,(w,z,col) in enumerate([(1.25,.04,'Leather'),(1.27,.11,'Linen'),(1.16,.23,'Linen'),(1.04,.37,'Leather'),(.91,.52,'Linen'),(.745,.63,'Linen'),(.62,.72,'Copper')]):
  points=[]
  for r,dz in [(1,-.04),(1,.016),(.96,.079),(.78,.226)]:
   points.append([V((w*r*cos(a),(.32+.32*w)*r*sin(a),z+dz+.12*sin(a+.29*j)))for a in [tau*t/28 for t in range(28)]])
  mesh('Wrapped mantle',col,points)
 for s in [-1,1]:
  def ear(p,x,y,z):
   outer=max(0,s*x)
   p.z+=outer*.36+.09*outer**2
   p.y+=.14*outer
   return p
  orb('Shell ear','Skin',(s*.68,-.014,1.57),(.486,.129,.246),ear,20,12)
  orb('Ear hollow','Ear',(s*.735,-.096,1.569),(.346,.061,.173),ear,16,10)
  tube('Auricle fold','Skin',[(s*.68,-.175,1.47),(s*.82,-.164,1.66),(s*1.04,-.048,1.896)],[.052,.049,.009])
  orb('Orbital fold','Lid',(s*.258,-.464,1.653),(.216,.119,.15))
  orb('Eye','Wax',(s*.248,-.513,1.66),(.16,.099,.094))
  orb('Iris','Amber',(s*.226,-.605,1.665),(.073,.017,.08))
  orb('Pupil','Pupil',(s*.216,-.619,1.667),(.039,.011,.056))
  orb('Glint','Salt',(s*.216-.018,-.629,1.698),(.013,.008,.014),n=7,k=5)
  tube('Lids','Skin',[(s*.093,-.591,1.66),(s*.19,-.608,1.733),(s*.303,-.592,1.73),(s*.425,-.525,1.677)],[.022,.034,.035,.022])
  tube('Brows','Brow',[(s*.07,-.671,1.797),(s*.197,-.684,1.817),(s*.359,-.568,1.88),(s*.51,-.39,1.845)],[.055,.079,.056,.015],8)
  orb('Nose alae','Skin',(s*.121,-.649,1.466),(.097,.125,.082))
  orb('Nares','Ear',(s*.106,-.757,1.438),(.046,.029,.025))
  for j in range(3):
   x=s*(.38+j*.083)
   tube('Temple braids','Hair',[(s*.27,-.26,2.292),(x,-.363+j*.082,2.057),(x*1.26,-.256+j*.05,1.82),(x*1.24,-.17+j*.08,1.34-.09*j),(x*1.18,-.26+j*.07,1-.08*j)],[.155,.135,.105,.093,.044],8)
   orb('Braid clasp','Copper',(x*1.24,-.17+j*.08,1.34-.09*j),(.101,.1,.062),n=10,k=4)
  tube('Gorget rim','Copper',[(s*.59,-.12,.66),(s*.622,-.413,.586),(s*.49,-.532,.53),(0,-.691,.39)],[.027,.036,.035,.029])
 tube('Bridge','Skin',[(0,-.723,1.398),(0,-.736,1.49),(0,-.657,1.591),(0,-.6,1.84)],[.063,.156,.093,.064],12)
 tube('Mouth','Ear',[(-.249,-.537,1.241),(-.134,-.631,1.252),(0,-.667,1.241),(.13,-.633,1.25),(.25,-.535,1.266)],[.009,.021,.023,.017,.008])
 tube('Lower lip','Skin',[(-.183,-.596,1.211),(0,-.644,1.193),(.183,-.6,1.218)],[.012,.046,.012])
 orb('Hair cap','Hair',(0,.142,1.913),(.703,.579,.609),n=30,k=18)
 for j in range(9 if low else 17):
  k=j/(8 if low else 16)-.5
  x=k*1.2
  tube('Swept locks','Hair' if j%3 else 'Brow',[(x,-.38+x*x*.65,2.053-.3*x*x),(x-.035,-.434+.47*x*x,2.262-.51*x*x+.03*cos(j*1.37)),(x-.11,.025,2.513-.66*x*x+.025*cos(j*1.37)),(x-.12,.424,2.41-.64*x*x),(x-.12,.53,2.07-.7*x*x)],[.028,.099,.098,.088,.025],8)
 orb('Clasp','Copper',(0,-.707,.41),(.19,.066,.198),n=12,k=6)
 tube('Salt crystal','Salt',[(0,-.76,.202),(0,-.81,.38),(0,-.76,.535)],[.014,.113,.057],6,False)
 for j in range(4):
  orb('Left ear beads','Copper' if j!=3 else 'Salt',(-.762,-.109,1.41-.092*j),(.057,.055,.076),n=9,k=5)
def emit(group,hidden):
 items=[]
 for (label,mat,sm),(vs,fs,uv) in parts.items():
  data=bpy.data.meshes.new(label);data.from_pydata(vs,[],fs);data.update()
  if data.validate(verbose=False):raise ValueError(label)
  lay=data.uv_layers.new(name='GrainUV')
  lay.data.foreach_set('uv',np.asarray(uv,np.float32).ravel())
  for p in data.polygons:p.use_smooth=sm
  ob=bpy.data.objects.new(label+' • '+mat,data);group.objects.link(ob)
  ob.data.materials.append(material(mat))
  ob.hide_render=hidden;ob.hide_set(hidden)
  items.append(ob)
 return items
def export(items,stem):
 bpy.ops.object.select_all(action='DESELECT')
 for ob in items:ob.hide_set(False);ob.select_set(True)
 bpy.context.view_layer.objects.active=items[0]
 assert 'FINISHED' in bpy.ops.export_scene.fbx(filepath=str(out/(stem+'.fbx')),use_selection=True,axis_forward='-Z',axis_up='Y',bake_anim=False,path_mode='COPY',embed_textures=True,add_leaf_bones=False)
 assert 'FINISHED' in bpy.ops.export_scene.gltf(filepath=str(out/(stem+'.glb')),export_format='GLB',use_selection=True,export_yup=True)
def aim(ob,loc,focus):
 ob.location=loc;ob.rotation_euler=(V(focus)-V(loc)).to_track_quat('-Z','Y').to_euler()
for name,fn,height,scale,view in [('01_Tidebell',tree,4.56,12.2,(.38,-1,.22)),('02_Foldshore',stone,2.19,8.65,(.46,-1,.23)),('03_Saltworker',portrait,1.32,3.24,(.34,-1,.1))]:
 if len(sys.argv)>1 and sys.argv[-1].startswith('only') and name[:2]!=sys.argv[-1][-2:]:continue
 bpy.ops.wm.read_factory_settings(use_empty=True)
 scene=bpy.context.scene;scene.unit_settings.system='METRIC'
 scene.render.engine='CYCLES';scene.cycles.samples=10;scene.cycles.use_denoising=True
 scene.render.resolution_x=880;scene.render.resolution_y=920;scene.render.resolution_percentage=100
 scene.render.threads_mode='FIXED';scene.render.threads=5
 scene.world=bpy.data.worlds.new('Dusk');scene.world.color=(.051,.073,.087)
 scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast'
 mats={};meta={}
 for idx,kind in enumerate(['LOD0','LOD1','Collision']):
  parts={};low=idx==1
  if idx!=2:fn()
  else:
   for i,(a,b,r) in enumerate(proxy):tube('Proxy%02d'%i,'Proxy',[a,b],[r,r],8,False)
  group=bpy.data.collections.new(kind);scene.collection.children.link(group)
  items=emit(group,idx>0)
  coords=np.array([list(v.co)for ob in items for v in ob.data.vertices])
  meta[kind]={'triangles':sum(sum(len(p.vertices)-2 for p in ob.data.polygons) for ob in items),'bounds_m':np.round([coords.min(0),coords.max(0)],4).tolist(),'layers':[o.name for o in items]}
  export(items,name+'_'+kind)
  for o in items:o.hide_set(idx>0);o.select_set(False)
  group.hide_render=idx>0;group.hide_viewport=idx>0
 meta['status']='Review only. No approval or publication.';meta['materials']=list(mats)
 (out/(name+'.json')).write_text(json.dumps(meta,indent=2),encoding='utf8')
 focus=(0,0,height)
 for k,loc,pow,col in [('High sun',(-.55,-.64,1),26,(1,.812,.62)),('Ambient',(.8,-.65,.28),10,(.58,.79,1)),('Veil rim',(.19,.54,.52),27,(1,.89,.66))]:
  d=bpy.data.lights.new(k,'AREA');d.energy=pow*scale**2;d.color=col;d.shape='DISK';d.size=.58*scale
  ob=bpy.data.objects.new(k,d);scene.collection.objects.link(ob);aim(ob,V(focus)+V(loc)*scale,focus)
 cam=bpy.data.cameras.new('Three-quarter');cam.type='ORTHO';cam.ortho_scale=scale
 scene.camera=bpy.data.objects.new('Review',cam);scene.collection.objects.link(scene.camera)
 aim(scene.camera,V(focus)+V(view)*scale*1.75,focus)
 for area in bpy.context.screen.areas:
  if area.type=='VIEW_3D':
   area.spaces.active.region_3d.view_location=focus
   area.spaces.active.region_3d.view_distance=scale*1.14
   area.spaces.active.shading.color_type='MATERIAL'
 scene.render.filepath=str(out/(name+'.png'))
 bpy.context.preferences.filepaths.save_version=0
 bpy.ops.wm.save_as_mainfile(filepath=str(out/(name+'.blend')))
 bpy.ops.render.render(write_still=True)
