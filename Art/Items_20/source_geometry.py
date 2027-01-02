import math,json, pathlib, zipfile
import numpy as np
import trimesh as t
from trimesh.visual.material import PBRMaterial
from trimesh.visual.texture import TextureVisuals
from collections import defaultdict
ROOT=pathlib.Path(__file__).resolve().parent
P={'oak':'#88502e','wood':'#bd8250','dark':'#503527','iron':'#46515a','steel':'#9baeb5','gold':'#d8a14c','teal':'#277b79','cloth':'#b5a18a','leather':'#81503d','cream':'#e8d5a6','stone':'#777d7d','leaf':'#6e9c53','red':'#a9473d','amber':'#f6b944','blue':'#76c5e3','violet':'#8d75c6','white':'#e3e9e7','ink':'#29383e','copper':'#b96943','coal':'#30343a','moss':'#416d48'}
M={}; all_items=[]; parts=[]
for k,h in P.items():
    rgba=[int(h[i:i+2],16) for i in (1,3,5)]+[255]
    M[k]=PBRMaterial(name=k,baseColorFactor=rgba,metallicFactor=.65 if k in ('iron','steel','gold','copper') else .0,roughnessFactor=.48 if k in ('iron','steel','gold','copper') else .83)
def add(m,c,at=(0,0,0)):
    m.apply_translation(at);parts.append((m,c));return m
def box(s,at,c,rot=0):
    m=t.creation.box(s)
    if rot:m.apply_transform(t.transformations.rotation_matrix(rot,[0,0,1]))
    return add(m,c,at)
def cyl(r,h,at,c,n=12,axis=(0,0,1)):
    m=t.creation.cylinder(r,h,sections=n);m.apply_transform(t.geometry.align_vectors([0,0,1],axis));return add(m,c,at)
def ball(s,at,c,sub=1):
    m=t.creation.icosphere(subdivisions=sub);m.apply_scale(s);return add(m,c,at)
def rod(a,b,r,c,n=8):
    a,b=np.array(a),np.array(b);return cyl(r,np.linalg.norm(b-a),(a+b)/2,c,n,b-a)
def ring(r,w,at,c,axis=(0,0,1),n=24):
    m=t.creation.torus(major_radius=r,minor_radius=w,major_sections=n,minor_sections=6);m.apply_transform(t.geometry.align_vectors([0,0,1],axis));return add(m,c,at)
def gem(r,h,at,c,n=6):
    vs=[[0,0,-h*.5],[0,0,h*.5]]+[[r*math.cos(i*2*math.pi/n),r*math.sin(i*2*math.pi/n),0] for i in range(n)];fs=[]
    for i in range(n):fs.extend([[0,2+(i+1)%n,2+i],[1,2+i,2+(i+1)%n]])
    return add(t.Trimesh(vs,fs,process=False),c,at)
def cone(r,h,at,c,n=8):return add(t.creation.cone(r,h,sections=n),c,at)
def slab(poly,depth,at,c):
    # convex polygon in XZ, extruded along Y
    n=len(poly);v=[[x,-depth/2,z] for x,z in poly]+[[x,depth/2,z] for x,z in poly];f=[]
    for i in range(1,n-1):f.extend([[0,i,i+1],[n,n+i+1,n+i]])
    for i in range(n):j=(i+1)%n;f.extend([[i,n+i,n+j],[i,n+j,j]])
    m=t.Trimesh(v,f,process=True);m.fix_normals();return add(m,c,at)
def finish(id,name,group,purpose):
    global parts
    low=min(m.bounds[0,2] for m,c in parts)
    for m,c in parts:m.apply_translation([0,0,-low])
    by=defaultdict(list)
    for m,c in parts:by[c].append(m)
    scene=t.Scene();meshes=[]
    for c,ms in by.items():
        m=t.util.concatenate(ms);m.visual=TextureVisuals(material=M[c]);meshes.append((m.copy(),c));m.apply_transform(t.transformations.rotation_matrix(-math.pi/2,[1,0,0]));scene.add_geometry(m,geom_name=id+'_'+c,node_name=id+'_'+c)
    path=ROOT/'models'/f'{id}.glb';path.write_bytes(scene.export(file_type='glb'))
    check=t.load(path,force='scene'); assert len(check.geometry)==len(by) and np.isfinite(check.bounds).all()
    assert sum(len(m.faces) for m in check.geometry.values())==sum(len(m.faces) for m,c in meshes)
    all_items.append(dict(id=id,name=name,group=group,purpose=purpose,triangles=sum(len(m.faces) for m,c in meshes),mesh_groups=len(by),size_model_units=np.round(np.ptp(np.array([m.bounds for m,c in meshes]).reshape(-1,3),axis=0),3).tolist(),meshes=meshes));parts=[]
# 01 waterskin
ball((.38,.22,.49),(0,0,.48),'leather',2);cyl(.105,.25,(0,0,.99),'dark');cyl(.13,.09,(0,0,1.13),'wood');ring(.19,.035,(0,-.01,.78),'gold');rod((-.28,0,.73),(-.49,0,.42),.045,'cloth');rod((-.49,0,.42),(-.31,0,.13),.045,'cloth');finish('01_waterskin','Wayfarer Waterskin','Survival','Carry water; capacity and drinking require existing inventory rules.')
# 02 bedroll
cyl(.29,1.16,(0,0,.30),'cloth',16,(1,0,0));cyl(.23,.035,(-.59,0,.30),'teal',16,(1,0,0));cyl(.23,.035,(.59,0,.30),'teal',16,(1,0,0))
for x in (-.36,.36):ring(.30,.04,(x,0,.30),'leather',(1,0,0));box((.12,.05,.12),(x,-.31,.30),'gold')
for x in (-.59,.59):ring(.16,.022,(x,0,.30),'dark',(1,0,0))
finish('02_bedroll','Traveler Bedroll','Survival','Portable resting equipment; no automatic recovery.')
# 03 seed satchel
ball((.40,.24,.42),(0,0,.40),'cloth',2);box((.57,.07,.23),(0,-.22,.57),'teal');rod((-.25,0,.72),(.25,0,.72),.055,'leather');cyl(.055,.06,(0,-.28,.52),'gold',10,(0,1,0));
for x,z in [(-.15,.42),(.13,.34),(.0,.24)]:ball((.06,.035,.10),(x,-.25,z),'leaf')
finish('03_seed_satchel','Seedkeeper Satchel','Survival','Organize seeds by species and retain legitimate inventory quantities.')
# 04 mortar
cyl(.36,.12,(0,0,.06),'stone');cyl(.43,.18,(0,0,.21),'stone');ring(.34,.10,(0,0,.35),'stone');rod((-.15,0,.26),(.31,.12,.78),.10,'wood');ball((.13,.13,.13),(.31,.12,.78),'dark');
for x,y in [(.09,.06),(-.12,-.08),(.13,-.10)]:ball((.08,.045,.035),(x,y,.32),'leaf')
finish('04_mortar','Herbalist Mortar','Survival','Prepare medicinal herbs through learned recipes; no unearned healing.')
# 05 fishing creel
cyl(.31,.58,(0,0,.29),'wood',12);cyl(.36,.09,(0,0,.61),'dark');
for z in (.1,.23,.36,.49):ring(.31,.026,(0,0,z),'cloth',n=16)
for i in range(12):a=i*math.tau/12;rod((.31*math.cos(a),.31*math.sin(a),.06),(.31*math.cos(a),.31*math.sin(a),.56),.022,'dark')
ring(.23,.035,(0,0,.66),'leather',(0,1,0));finish('05_creel','Riverfolk Fishing Creel','Survival','Carry caught fish, subject to fishing and spoilage mechanics.')
# 06 axe
rod((0,0,.04),(.08,0,1.32),.075,'oak');slab([(-.12,1.00),(.42,.91),(.59,1.17),(.46,1.44),(-.12,1.32)],.16,(0,0,0),'steel');box((.19,.22,.22),(.07,0,1.19),'iron')
for z in (.99,1.07,1.15):ring(.09,.025,(.06,0,z),'leather')
finish('06_axe','Ironwood Hatchet','Craft','Chop timber through existing tool durability and resource authority.')
# 07 pickaxe
rod((0,0,.04),(0,0,1.43),.075,'oak');slab([(-.73,1.19),(-.45,1.47),(0,1.55),(0,1.39),(-.40,1.34)],.13,(0,0,0),'steel');slab([(0,1.55),(.48,1.44),(.73,1.18),(.43,1.34),(0,1.39)],.13,(0,0,0),'steel');box((.23,.21,.22),(0,0,1.42),'iron');
for z in (.14,.23,.32):ring(.08,.02,(0,0,z),'leather')
finish('07_pickaxe','Miner Pick','Craft','Mining tool; resource extraction remains authoritative.')
# 08 loom
for x in (-.65,.65):
    box((.15,.22,1.35),(x,0,.68),'oak');box((.35,.82,.13),(x,0,.07),'dark')
for z in (.30,1.25):rod((-.65,0,z),(.65,0,z),.08,'wood')
for x in np.linspace(-.5,.5,11):rod((x,-.02,.32),(x,-.02,1.23),.012,'cream')
box((1.03,.05,.43),(0,-.045,.57),'teal');rod((-.57,-.10,.79),(.57,-.10,.79),.055,'gold');finish('08_loom','Weaver Frame','Craft','Textile production station with recipes and material inputs.')
# 09 wheel
for x in (-.43,.43):
    for y in (-.37,.37):box((.14,.14,.64),(x,y,.32),'oak')
box((1.12,.95,.13),(0,0,.64),'wood');cyl(.39,.12,(0,0,.76),'stone',20);cyl(.22,.11,(0,0,.87),'copper',16);ring(.16,.055,(0,0,.98),'copper');ring(.12,.04,(0,0,1.09),'copper');finish('09_potter_wheel','Potter Wheel','Craft','Make pottery from clay with learned recipes.')
# 10 forge
box((1.4,1.0,.16),(0,0,.08),'stone');
for x in (-.57,.57):box((.20,.84,.65),(x,0,.48),'stone')
box((1.38,.95,.13),(0,0,.78),'dark');box((.93,.64,.06),(0,0,.88),'coal')
for x,y in [(-.28,-.12),(.1,.14),(.28,-.17),(-.02,-.18)]:ball((.12,.11,.10),(x,y,.94),'amber')
for x in (-.54,.54):box((.13,.13,.73),(x,.35,1.18),'iron')
slab([(-.69,1.48),(.69,1.48),(.33,1.85),(-.33,1.85)],.60,(0,.24,0),'iron');box((.31,.31,.35),(0,.24,1.98),'iron');finish('10_forge','Hearthsmith Forge','Craft','Heat and work metal using fuel and legitimate materials.')
# 11 scales
cyl(.33,.10,(0,0,.05),'dark');cyl(.11,.95,(0,0,.57),'gold');rod((-.65,0,.94),(.65,0,.94),.045,'gold');ball((.10,.10,.10),(0,0,1.04),'gold')
for x in (-.59,.59):
    for a in (0,math.tau/3,2*math.tau/3):rod((x,0,.94),(x+.22*math.cos(a),.22*math.sin(a),.36),.012,'iron')
    cyl(.24,.055,(x,0,.33),'gold',16);ring(.22,.022,(x,0,.36),'gold')
finish('11_balance','Merchant Balance','Civilization','Compare goods and support trade; no automatic price or transaction.')
# 12 treaty
box((.68,.045,.91),(0,0,.49),'cream');
for z in (.07,.91):cyl(.08,.85,(0,0,z),'wood',12,(1,0,0))
for z in (.73,.64,.55,.46,.37):box((.40,.012,.022),(-.02,-.03,z),'ink')
cyl(.10,.035,(.17,-.06,.20),'red',16,(0,1,0));rod((.17,-.07,.19),(.23,-.07,.06),.022,'red');finish('12_treaty','Accord Scroll','Civilization','Represent authored treaties, signatures and delivery evidence.')
# 13 compass
cyl(.40,.14,(0,0,.07),'gold',24);cyl(.34,.035,(0,0,.15),'ink',24);ring(.35,.028,(0,0,.17),'gold');
for i in range(8):a=i*math.tau/8;rod((.27*math.cos(a),.27*math.sin(a),.18),(.31*math.cos(a),.31*math.sin(a),.18),.013,'cream')
slab([(-.06,0),(.06,0),(0,.26)],.025,(0,0,.19),'red').apply_transform(t.transformations.rotation_matrix(-math.pi/2,[1,0,0],point=[0,0,.19]));rod((0,0,.19),(0,-.24,.19),.027,'steel');finish('13_compass','Frontier Compass','Civilization','Navigation reference; does not reveal unknown regions.')
# 14 journal
box((.74,.55,.10),(0,0,.06),'dark');box((.70,.51,.16),(0,0,.18),'cream');box((.74,.55,.07),(0,0,.30),'teal');box((.10,.56,.32),(-.34,0,.17),'leather');
for x in (-.18,.18):box((.05,.57,.02),(x,0,.35),'gold')
for y in (-.15,.15):box((.26,.025,.012),(0,y,.345),'gold')
finish('14_journal','Living Chronicle Journal','Civilization','Read and author grounded observations with existing memory systems.')
# 15 signet
cyl(.22,.12,(0,0,.06),'gold');cyl(.13,.16,(0,0,.18),'dark');ball((.21,.21,.28),(0,0,.47),'oak',2);ring(.17,.026,(0,0,.74),'gold');cyl(.15,.06,(0,0,.78),'teal',10);rod((0,-.09,.82),(0,.09,.82),.02,'gold');rod((0,.01,.82),(-.07,.07,.82),.02,'gold');rod((0,.01,.82),(.07,.07,.82),.02,'gold');finish('15_signet','Council Signet','Civilization','Mark authorized records; does not itself confer political authority.')
# 16 solar
cyl(.30,.10,(0,0,.05),'gold',12);gem(.28,.73,(0,0,.49),'amber',8);ring(.34,.035,(0,0,.46),'gold',(0,1,0));
for i in range(8):a=i*math.tau/8;rod((.34*math.cos(a),0,.46+.34*math.sin(a)),(.44*math.cos(a),0,.46+.44*math.sin(a)),.027,'gold')
finish('16_solar','Suryael Sunshard','Mythic','Proposed solar relic; powers require creator approval.')
# 17 lunar
cyl(.27,.09,(0,0,.045),'steel');ball((.28,.28,.38),(0,0,.45),'blue',2);cyl(.12,.18,(0,0,.83),'steel');cyl(.18,.07,(0,0,.94),'gold');ring(.30,.025,(0,0,.43),'steel',(0,1,0));
for a in np.linspace(-1.1,1.1,7):ball((.035,.035,.035),(.30*math.cos(a),-.04,.43+.30*math.sin(a)),'white')
finish('17_lunar','Chandrael Moon Vessel','Mythic','Proposed lunar vessel; no automatic mana or healing effects.')
# 18 feather
rod((-.17,0,.03),(.18,0,1.30),.032,'gold');
for i in range(9):z=.22+i*.105;x=-.17+(z-.03)*.35/1.27;w=.25*(1-i/12);slab([(x,z),(x-w,z+.18),(x-w*.65,z+.25),(x+.02,z+.12)],.035,(0,0,0),'white');slab([(x,z),(x+w,z+.18),(x+w*.65,z+.25),(x+.02,z+.12)],.035,(0,0,0),'cream')
finish('18_feather','Amarith Witness Feather','Mythic','Proposed celestial keepsake; no proof of rank or access.')
# 19 wayfinder
cyl(.26,.12,(0,0,.06),'dark');rod((0,0,.10),(0,0,.36),.09,'gold');ring(.34,.045,(0,0,.69),'gold',(0,1,0));ring(.26,.025,(0,0,.69),'steel',(1,0,0));gem(.13,.46,(0,0,.69),'violet',6);ball((.055,.055,.055),(0,0,1.06),'blue');finish('19_wayfinder','Veil Wayfinder','Mythic','Proposed navigation artifact; never bypass the Veil or realm access.')
# 20 prism
cyl(.31,.11,(0,0,.055),'dark',6);cyl(.24,.10,(0,0,.15),'gold',6);gem(.24,.75,(0,0,.58),'blue',6)
for i in range(3):a=i*math.tau/3;rod((.25*math.cos(a),.25*math.sin(a),.19),(.32*math.cos(a),.32*math.sin(a),.53),.035,'gold');ball((.045,.045,.045),(.32*math.cos(a),.32*math.sin(a),.53),'gold')
finish('20_prism','Echo Memory Prism','Mythic','Proposed physical interface for evidence-linked memories, not invented knowledge.')
# combined scene in Y-up
combined=t.Scene()
for i,item in enumerate(all_items):
    for m,c in item['meshes']:
        m=m.copy();m.visual=TextureVisuals(material=M[c]);m.apply_translation([(i%5)*2.8,(i//5)*3.0,0]);m.apply_transform(t.transformations.rotation_matrix(-math.pi/2,[1,0,0]));combined.add_geometry(m,geom_name=item['id']+'_'+c)
(ROOT/'Collection.glb').write_bytes(combined.export(file_type='glb'))
# actual model contact sheet
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.collections import PolyCollection
fig,axes=plt.subplots(4,5,figsize=(15,12),facecolor='#182326');view=np.array([4.,-6.,3.8]);view/=np.linalg.norm(view);right=np.cross([0,0,1],view);right/=np.linalg.norm(right);up=np.cross(view,right)
for ax,item in zip(axes.flat,all_items):
    ax.set_facecolor('#263437');faces=[];colors=[];depth=[];pts=[]
    for m,c in item['meshes']:
        tri=m.triangles;xy=np.stack([tri@right,tri@up],axis=-1);faces.extend(xy);pts.extend(xy.reshape(-1,2));depth.extend(tri.mean(axis=1)@view)
        rgb=np.array([int(P[c][j:j+2],16)/255 for j in (1,3,5)]);light=np.array([-.5,-.7,1.]);light/=np.linalg.norm(light);shade=.52+.48*np.clip(m.face_normals@light,0,1);colors.extend(np.clip(shade[:,None]*rgb,0,1))
    order=np.argsort(depth);ax.add_collection(PolyCollection(np.array(faces)[order],facecolors=np.array(colors)[order],edgecolors='none'));p=np.array(pts);mid=(p.min(0)+p.max(0))/2;span=max(np.ptp(p,axis=0))*.65;ax.set_xlim(mid[0]-span,mid[0]+span);ax.set_ylim(mid[1]-span,mid[1]+span);ax.set_aspect('equal');ax.set_xticks([]);ax.set_yticks([])
    for s in ax.spines.values():s.set_visible(False)
    ax.set_title(item['id'][:2]+'  '+item['name'],color='#f4e7cb',fontsize=11,pad=8)
fig.suptitle('HEELKAWN  /  20 ITEM PROTOTYPES',color='#f4e7cb',fontsize=24,y=.98);fig.subplots_adjust(left=.035,right=.965,top=.93,bottom=.035,wspace=.10,hspace=.22);fig.savefig(ROOT/'Preview.png',dpi=150,facecolor=fig.get_facecolor());plt.close(fig)
meta=[{k:v for k,v in i.items() if k!='meshes'} for i in all_items];
for item in meta:
    i=int(item['id'][:2]);item['suggested_studs_per_model_unit']=3.0 if i in (8,9,10) else 2.0 if i in (2,6,7,11,16,17,19,20) else 1.5
(ROOT/'asset_manifest.json').write_text(json.dumps(meta,indent=2));print('items',len(meta),'triangles',sum(i['triangles'] for i in meta),'max',max(i['triangles'] for i in meta))
