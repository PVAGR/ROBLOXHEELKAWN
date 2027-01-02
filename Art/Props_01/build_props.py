"""Rebuilds HeelKawn Props Batch 01 as Roblox parts. Source units: metres, Z up, front -Y."""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
S=1/0.28                                  # studs per metre
C={'oak':(122,75,43),'oak_light':(153,99,55),'oak_dark':(83,49,32),'iron':(58,66,68),'bronze':(168,113,45),'glass':(255,184,72),'teal':(38,96,98)}
MAT={'smooth':272,'wood':512,'metal':1088,'glow':288}
M={'iron':'metal','bronze':'metal','glass':'glow','teal':'metal'}
conv=lambda v:(-v[0],v[2],v[1])           # source -> Roblox axes (a proper rotation)
sub=lambda a,b:[i-j for i,j in zip(a,b)]
def unit(a):
    n=math.sqrt(sum(i*i for i in a)); return [i/n for i in a]
cross=lambda a,b:[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]]
def part(name,size,pos,axes,col,shape='box'):
    """size and axes are the part's local X,Y,Z; pos and axes are in source space."""
    cols=[conv(a) for a in axes]
    return dict(name=name,size=[s*S for s in size],pos=[p*S for p in conv(pos)],color=C[col],mat=M.get(col,'wood'),shape=shape,
                R=[[cols[j][i] for j in range(3)] for i in range(3)])
def box(n,size,loc,col):                  # size is source (x,y,z)
    return part(n,(size[0],size[2],size[1]),loc,((-1,0,0),(0,0,1),(0,1,0)),col)
def beam(n,a,b,w,col,depth=None,side=(0,1,0)):
    d=unit(sub(b,a)); x=unit(cross(d,side) if abs(sum(i*j for i,j in zip(d,side)))<.99 else cross(d,(1,0,0)))
    z=cross(x,d); mid=[(i+j)/2 for i,j in zip(a,b)]
    return part(n,(w,math.dist(a,b),depth or w),mid,(x,d,z),col)
def cyl(n,r,h,loc,col):
    return part(n,(h,2*r,2*r),loc,((0,0,1),(1,0,0),(0,1,0)),col,'cyl')
def crate():
    p=[box('body',(1.12,.92,.90),(0,0,.47),'oak_dark')]
    for i in range(5):
        x=-.448+i*.224
        for y in (-.477,.477): p.append(box('plank',(.216,.045,.84),(x,y,.47),'oak' if i%2 else 'oak_light'))
        p.append(box('top',(.216,.93,.055),(x,0,.947),'oak_light' if i%2 else 'oak'))
    for i in range(4):
        for x in (-.577,.577): p.append(box('side',(.045,.22,.84),(x,-.345+i*.23,.47),'oak' if i%2 else 'oak_light'))
    for z in (.09,.85):
        for y in (-.5,.5): p.append(box('rail',(1.24,.10,.12),(0,y,z),'oak_dark'))
        for x in (-.6,.6): p.append(box('siderail',(.10,1.05,.12),(x,0,z),'oak_dark'))
    for y in (-.56,.56): p.append(beam('brace',(-.51,y,.16),(.51,y,.78),.11,'oak_light'))
    for x in (-.66,.66): p.append(beam('sidebrace',(x,-.43,.16),(x,.43,.78),.11,'oak_light',side=(1,0,0)))
    return p
def barrel():
    p=[]; n=12; prof=list(zip([.38,.44,.50,.44,.38],[.04,.15,.55,.95,1.06]))
    for i in range(n):
        a=2*math.pi*(i+.5)/n; u=(math.cos(a),math.sin(a),0)
        for (r0,z0),(r1,z1) in zip(prof,prof[1:]):
            q0=((r0-.0175)*u[0],(r0-.0175)*u[1],z0); q1=((r1-.0175)*u[0],(r1-.0175)*u[1],z1)
            w=2*((r0+r1)/2)*math.sin(math.pi/n)-.006
            p.append(beam('stave',q0,q1,w,'oak_light' if i%3==0 else 'oak',depth=.035,side=u))
    p+=[cyl('lid',.39,.055,(0,0,1.035),'oak_dark'),cyl('bottom',.379,.055,(0,0,.04),'oak_dark')]
    for z in (.18,.88):
        r=.455
        for j in range(n):
            a=2*math.pi*(j+.5)/n
            p.append(part('iron_hoop',(2*r*math.sin(math.pi/n)+.012,.09,.035),((r-.016)*math.cos(a),(r-.016)*math.sin(a),z),
                ((-math.sin(a),math.cos(a),0),(0,0,1),(math.cos(a),math.sin(a),0)),'iron'))
        for j in range(0,n,3):
            a=2*math.pi*(j+.5)/n; p.append(box('rivet',(.04,.04,.045),(r*math.cos(a),r*math.sin(a),z),'bronze'))
    return p
def chest():
    p=[box('body',(1.32,.76,.56),(0,0,.31),'oak_dark')]
    for i in range(4):
        z=.13+i*.135
        for y in (-.394,.394): p.append(box('plank',(1.29,.035,.126),(0,y,z),'oak_light' if i%2 else 'oak'))
        for x in (-.674,.674): p.append(box('end',(.035,.74,.126),(x,0,z),'oak'))
    ys=[-.39+i*.0975 for i in range(9)]; zz=[.59+.24*math.sqrt(max(0,1-(y/.40)**2)) for y in ys]
    for i in range(8):
        a,b=ys[i],ys[i+1]
        p.append(beam('lid_slat',(0,a,zz[i]-.018),(0,b,zz[i+1]-.018),1.36,'oak_light',depth=.04,side=(0,0,1)) if False else
                 part('lid_slat',(1.36,math.dist((a,zz[i]),(b,zz[i+1]))+.008,.04),(0,(a+b)/2,(zz[i]+zz[i+1])/2-.018),
                      ((1,0,0),unit((0,b-a,zz[i+1]-zz[i])),unit((0,-(zz[i+1]-zz[i]),b-a))),'oak_light'))
        top=min(zz[i],zz[i+1])-.02
        for x in (-.66,.66): p.append(box('lid_end',(.04,.098,top-.575),(x,(a+b)/2,(top+.575)/2),'oak'))
        for x in (-.49,.49): p.append(beam('lid_band',(x,a,zz[i]+.015),(x,b,zz[i+1]+.015),.075,'iron',depth=.03,side=(1,0,0)))
    p.append(box('lid_floor',(1.36,.78,.03),(0,0,.59),'oak_dark'))
    for x in (-.49,.49):
        for y in (-.421,.421): p.append(box('body_band',(.09,.04,.53),(x,y,.32),'iron'))
    for z in (.10,.55):
        for y in (-.42,.42): p.append(box('edge',(1.39,.065,.075),(0,y,z),'oak_dark'))
    p+=[box('lock_plate',(.20,.06,.23),(0,-.46,.53),'bronze'),box('keyhole',(.045,.018,.075),(0,-.5,.53),'iron')]
    for x in (-.48,.48): p.append(box('hinge',(.14,.07,.12),(x,.45,.59),'bronze'))
    return p
def lantern():
    p=[box('base',(.42,.42,.09),(0,0,.07),'iron'),box('base_trim',(.39,.39,.045),(0,0,.13),'bronze'),box('amber_glass',(.29,.29,.43),(0,0,.37),'glass')]
    for x in (-.18,.18):
        for y in (-.18,.18): p.append(box('corner',(.055,.055,.52),(x,y,.37),'iron'))
    for z in (.18,.57):
        for y in (-.18,.18): p.append(box('rail',(.37,.045,.045),(0,y,z),'bronze'))
        for x in (-.18,.18): p.append(box('rail_side',(.045,.37,.045),(x,0,z),'bronze'))
    for i in range(5): p.append(box('roof',(.46-i*.0775,)*2+(.03,),(0,0,.655+i*.03),'teal'))
    p.append(cyl('cap',.065,.06,(0,0,.82),'bronze'))
    for i in range(12):
        a,b=2*math.pi*i/12,2*math.pi*(i+1)/12
        p.append(beam('loop',(.09*math.cos(a),0,.94+.09*math.sin(a)),(.09*math.cos(b),0,.94+.09*math.sin(b)),.025,'iron'))
    return p
ASSETS=[('HK_TradeCrate',crate),('HK_OakBarrel',barrel),('HK_TravelChest',chest),('HK_AmberLantern',lantern)]
models={n:f() for n,f in ASSETS}
here=Path(__file__).parent
# Reuse the XML writer and preview renderer from the first asset batch.
base=(here.parent/'Assets_HK047'/'build_assets.py').read_text()
def grab(a,b): return base[base.index(a):base.index(b)]
exec(grab('def rot(','def P('))
SHAPE={'ball':0,'box':1,'cyl':2}
exec(grab('def faces(p):','here=Path(__file__).parent'))
def xml():
    n=[0]
    def nid(): n[0]+=1; return f'RBX{n[0]:032X}'
    v=lambda k,t:f'<Vector3 name="{k}"><X>{t[0]:.4f}</X><Y>{t[1]:.4f}</Y><Z>{t[2]:.4f}</Z></Vector3>'
    out=['<roblox version="4">',f'<Item class="Folder" referent="{nid()}"><Properties><string name="Name">HeelKawnProps01</string></Properties>']
    for i,(name,_) in enumerate(ASSETS):
        out.append(f'<Item class="Model" referent="{nid()}"><Properties><string name="Name">{name}</string></Properties>')
        for p in models[name]:
            x,y,z=p['pos'][0]+(i-1.5)*6.5,p['pos'][1],p['pos'][2]
            R=''.join(f'<R{a}{b}>{p["R"][a][b]:.6f}</R{a}{b}>' for a in range(3) for b in range(3))
            r,g,b=p['color']; solid=p['name'] in ('body','stave','amber_glass') and name!='HK_AmberLantern'
            out.append(f'<Item class="Part" referent="{nid()}"><Properties><string name="Name">{p["name"]}</string><bool name="Anchored">true</bool>'
              f'<bool name="CanCollide">{str(solid).lower()}</bool>{v("size",p["size"])}<CoordinateFrame name="CFrame"><X>{x:.4f}</X><Y>{y:.4f}</Y><Z>{z:.4f}</Z>{R}</CoordinateFrame>'
              f'<Color3uint8 name="Color3uint8">{0xFF000000|r<<16|g<<8|b}</Color3uint8><token name="Material">{MAT[p["mat"]]}</token>'
              f'<token name="shape">{SHAPE[p["shape"]]}</token><token name="TopSurface">0</token><token name="BottomSurface">0</token></Properties>')
            if p['name']=='amber_glass':
                out.append(f'<Item class="PointLight" referent="{nid()}"><Properties><string name="Name">Glow</string><float name="Brightness">1.5</float><float name="Range">16</float>'
                  '<Color3 name="Color"><R>1</R><G>0.72</G><B>0.28</B></Color3><bool name="Shadows">true</bool></Properties></Item>')
            out.append('</Item>')
        out.append('</Item>')
    return '\n'.join(out+['</Item></roblox>'])
(here/'HeelKawn_Props_01.rbxmx').write_text(xml(),encoding='utf-8')
sheet=Image.new('RGB',(1200,1000),(38,42,50))
for i,(n,_) in enumerate(ASSETS): sheet.paste(render(n,600,500),((i%2)*600,(i//2)*500))
sheet.save(here/'preview.png')
print({n:len(m) for n,m in models.items()})
