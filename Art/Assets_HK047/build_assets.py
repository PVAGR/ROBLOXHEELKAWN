"""Builds HeelKawn_Assets.rbxmx (drag into Studio) and preview.png. Original part-based designs."""
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
MAT={'smooth':272,'wood':512,'slate':800,'metal':1088,'cloth':1312,'glow':288,'marble':784,'grass':1280}
SHAPE={'ball':0,'box':1,'cyl':2}
def rot(rx=0,ry=0,rz=0):
    a,b,c=map(math.radians,(rx,ry,rz))
    X=[[1,0,0],[0,math.cos(a),-math.sin(a)],[0,math.sin(a),math.cos(a)]]
    Y=[[math.cos(b),0,math.sin(b)],[0,1,0],[-math.sin(b),0,math.cos(b)]]
    Z=[[math.cos(c),-math.sin(c),0],[math.sin(c),math.cos(c),0],[0,0,1]]
    m=lambda p,q:[[sum(p[i][k]*q[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    return m(m(X,Y),Z)
def P(name,size,pos,color,mat='smooth',shape='box',r=(0,0,0)):
    return dict(name=name,size=size,pos=pos,color=color,mat=mat,shape=shape,R=rot(*r))
def disc(name,d,h,pos,c,mat='smooth'):            # upright cylinder
    return P(name,(h,d,d),pos,c,mat,'cyl',(0,0,90))
SKIN=(141,94,68); SKIN2=(108,70,50); DARK=(42,32,28); LEATHER=(104,68,42); WOOD=(122,86,52)
IRON=(92,96,104); GOLD=(214,168,62); HEART=(255,150,70); MOON=(150,196,255); LEAF=(78,112,60)
def person(tunic,trim,legs,skin,hair):
    p=[]
    for s in (-1,1):
        p+=[P('Boot',(.62,.45,.9),(s*.38,.22,-.08),DARK,'cloth'),disc('Leg',.55,1.5,(s*.38,1.2,0),legs,'cloth'),
            disc('Arm',.42,1.1,(s*1.02,3.05,0),tunic,'cloth'),disc('Forearm',.34,.85,(s*1.08,2.1,0),skin),
            P('Hand',(.4,.4,.4),(s*1.1,1.58,0),skin,shape='ball'),P('Shoulder',(.62,.62,.62),(s*.9,3.55,0),tunic,'cloth','ball'),
            P('Eye',(.12,.12,.08),(s*.2,4.4,-.52),DARK)]
    p+=[P('Hips',(1.35,.6,.8),(0,2.1,0),legs,'cloth'),P('Skirt',(1.55,.75,.95),(0,2.15,0),tunic,'cloth'),
        P('Torso',(1.45,1.35,.8),(0,3.05,0),tunic,'cloth'),P('Belt',(1.6,.22,1.0),(0,2.5,0),LEATHER,'cloth'),
        P('Collar',(1.0,.16,.9),(0,3.76,0),trim,'cloth'),disc('Neck',.42,.35,(0,3.9,0),skin),
        P('Head',(1.1,1.1,1.1),(0,4.38,0),skin,shape='ball'),P('Hair',(1.14,.5,1.0),(0,4.8,.12),hair,'cloth'),
        P('HairBack',(1.0,.75,.35),(0,4.42,.46),hair,'cloth')]
    return p
def forager():
    p=person((92,118,70),(196,170,110),(86,66,48),SKIN,DARK)
    p+=[disc('HatBrim',2.0,.1,(0,5.0,0),(190,156,92),'grass'),disc('HatCrown',1.05,.45,(0,5.26,0),(190,156,92),'grass'),
        disc('HatBand',1.1,.12,(0,5.12,0),(140,52,40),'cloth'),disc('PackBasket',1.15,1.35,(0,3.05,.95),(150,108,62),'wood'),
        disc('BasketRim',1.28,.15,(0,3.75,.95),LEATHER,'wood')]
    for x,z,c in ((-.25,.8,(168,50,62)),(.22,1.0,(196,92,40)),(0,1.2,LEAF),(.3,.75,LEAF)):
        p.append(P('Harvest',(.42,.42,.42),(x,3.88,z),c,shape='ball'))
    for s in (-1,1): p.append(P('Strap',(.16,1.4,.1),(s*.48,3.1,-.45),LEATHER,'cloth'))
    return p
def builder():
    p=person((150,96,60),(220,196,150),(66,70,80),SKIN2,(24,20,18))
    p+=[P('Apron',(1.05,1.6,.12),(0,2.35,-.52),LEATHER,'cloth'),P('Headwrap',(1.18,.3,1.15),(0,4.78,0),(52,94,120),'cloth'),
        P('Knot',(.3,.3,.3),(.4,4.75,.62),(52,94,120),'cloth','ball'),P('Pouch',(.42,.48,.3),(.82,2.2,-.35),DARK,'cloth'),
        disc('Rope',.95,.28,(-.85,2.3,0),(188,160,108),'cloth'),P('HammerGrip',(.18,1.35,.18),(1.15,1.9,-.35),WOOD,'wood'),
        P('HammerHead',(.75,.4,.4),(1.15,2.62,-.35),(120,116,108),'slate')]
    return p
def keeper():
    p=person((48,56,104),GOLD,(40,40,66),SKIN,(196,192,186))
    p+=[P('Robe',(1.65,1.7,1.05),(0,1.45,0),(48,56,104),'cloth'),P('RobeHem',(1.72,.16,1.1),(0,.66,0),GOLD,'metal'),
        P('Sash',(.22,2.0,.1),(0,2.95,-.5),GOLD,'cloth',r=(0,0,32)),P('Cloak',(1.85,2.7,.16),(0,2.4,.62),(34,38,74),'cloth',r=(-6,0,0)),
        P('SunStone',(.3,.3,.3),(-.25,3.35,-.5),HEART,'glow','ball'),P('Circlet',(1.16,.1,1.16),(0,4.72,0),GOLD,'metal'),
        P('MoonGem',(.2,.2,.2),(0,4.76,-.6),MOON,'glow','ball')]
    return p
def axe():
    return [P('Haft',(.28,3.2,.28),(0,1.6,0),WOOD,'wood'),P('Grip',(.34,.8,.34),(0,.55,0),LEATHER,'cloth'),
            P('Head',(1.25,.75,.32),(.4,2.85,0),(110,112,112),'slate'),P('Edge',(.2,1.05,.16),(1.1,2.85,0),(168,172,174),'slate'),
            P('Poll',(.35,.5,.42),(-.35,2.85,0),(88,90,92),'slate'),P('Lashing',(.4,.18,.42),(0,2.5,0),(188,160,108),'cloth'),
            P('Lashing',(.4,.18,.42),(0,3.2,0),(188,160,108),'cloth')]
def staff():
    p=[disc('Shaft',.24,4.6,(0,2.3,0),(92,60,40),'wood'),disc('Ferrule',.32,.25,(0,.12,0),IRON,'metal'),
       P('Heart',(.6,.6,.6),(0,5.05,0),HEART,'glow','ball')]
    for s in (-1,1):
        p+=[P('Branch',(.16,.9,.16),(s*.3,4.85,0),(92,60,40),'wood',r=(0,0,-s*28)),
            P('BranchTip',(.14,.6,.14),(s*.35,5.4,0),(92,60,40),'wood',r=(0,0,s*28)),
            P('Leaf',(.34,.14,.22),(s*.62,5.15,0),LEAF,'grass',r=(0,0,s*35))]
    return p
def lantern():
    p=[disc('Base',1.2,.2,(0,.1,0),IRON,'metal'),disc('Top',1.25,.2,(0,1.7,0),IRON,'metal'),disc('Cap',.6,.25,(0,1.9,0),GOLD,'metal'),
       P('SunHalf',(.4,.75,.4),(-.18,.9,0),HEART,'glow'),P('MoonHalf',(.4,.75,.4),(.22,.9,0),MOON,'glow'),
       P('HandleTop',(.7,.1,.1),(0,2.4,0),IRON,'metal')]
    for x in (-.45,.45):
        for z in (-.45,.45): p.append(P('Post',(.1,1.45,.1),(x,.9,z),IRON,'metal'))
    for x in (-.35,.35): p.append(P('Handle',(.1,.45,.1),(x,2.17,0),IRON,'metal'))
    return p
def coin():
    return [P('Rim',(.2,2.0,2.0),(0,1.0,0),(170,126,40),'metal','cyl',(0,90,0)),P('Face',(.28,1.65,1.65),(0,1.0,0),GOLD,'metal','cyl',(0,90,0)),
            P('Trunk',(.14,.75,.08),(0,.82,-.17),(120,86,30),'metal'),P('Crown',(.1,.7,.7),(0,1.3,-.16),(244,214,122),'metal','cyl',(0,90,0)),
            P('Root',(.6,.1,.08),(0,.45,-.17),(120,86,30),'metal')]
def gourd():
    return [P('Belly',(1.4,1.4,1.4),(0,.7,0),(178,128,62),'wood','ball'),P('Upper',(.85,.85,.85),(0,1.6,0),(178,128,62),'wood','ball'),
            disc('Neck',.3,.4,(0,2.1,0),(150,104,50),'wood'),disc('Stopper',.38,.2,(0,2.38,0),DARK,'wood'),
            disc('Cord',.62,.14,(0,1.2,0),(150,50,40),'cloth')]
def basket():
    p=[disc('Body',1.9,.9,(0,.45,0),(150,108,62),'wood'),disc('Rim',2.05,.16,(0,.95,0),LEATHER,'wood'),
       disc('Band',1.96,.14,(0,.45,0),(112,50,40),'cloth'),P('Arch',(1.9,.14,.16),(0,1.9,0),LEATHER,'wood')]
    for s in (-1,1): p.append(P('Side',(.14,1.0,.16),(s*.9,1.42,0),LEATHER,'wood'))
    for i,(x,z) in enumerate(((-.45,-.25),(.1,.3),(.45,-.3),(-.1,-.45),(.4,.35),(-.4,.4))):
        p.append(P('Fruit',(.48,.48,.48),(x,1.12,z),[(168,50,62),(206,128,40),(110,130,50)][i%3],shape='ball'))
    return p
ASSETS=[('Forager',forager,-8,0),('Builder',builder,-4,0),('SanctuaryKeeper',keeper,0,0),('StoneAxe',axe,3.5,0),
        ('HeartwoodStaff',staff,6,0),('SunMoonLantern',lantern,-7,-5),('TaurCoin',coin,-3.5,-5),('WaterGourd',gourd,0,-5),('HarvestBasket',basket,3.5,-5)]
models={n:f() for n,f,_,_ in ASSETS}
def xml():
    ref=[0]
    def nid(): ref[0]+=1; return f'RBX{ref[0]:032X}'
    v=lambda n,t:f'<Vector3 name="{n}"><X>{t[0]:.4f}</X><Y>{t[1]:.4f}</Y><Z>{t[2]:.4f}</Z></Vector3>'
    out=['<roblox version="4">',f'<Item class="Folder" referent="{nid()}"><Properties><string name="Name">HeelKawnAssets</string></Properties>']
    for name,_,ox,oz in ASSETS:
        out.append(f'<Item class="Model" referent="{nid()}"><Properties><string name="Name">{name}</string></Properties>')
        for p in models[name]:
            x,y,z=p['pos'][0]+ox,p['pos'][1],p['pos'][2]+oz
            R=''.join(f'<R{i}{j}>{p["R"][i][j]:.6f}</R{i}{j}>' for i in range(3) for j in range(3))
            col=0xFF000000|(p['color'][0]<<16)|(p['color'][1]<<8)|p['color'][2]
            out.append(f'<Item class="Part" referent="{nid()}"><Properties><string name="Name">{p["name"]}</string>'
              f'<bool name="Anchored">true</bool><bool name="CanCollide">false</bool>{v("size",p["size"])}'
              f'<CoordinateFrame name="CFrame"><X>{x:.4f}</X><Y>{y:.4f}</Y><Z>{z:.4f}</Z>{R}</CoordinateFrame>'
              f'<Color3uint8 name="Color3uint8">{col}</Color3uint8><token name="Material">{MAT[p["mat"]]}</token>'
              f'<token name="shape">{SHAPE[p["shape"]]}</token><token name="TopSurface">0</token><token name="BottomSurface">0</token></Properties></Item>')
        out.append('</Item>')
    return '\n'.join(out+['</Item></roblox>'])
def faces(p):
    sx,sy,sz=(s/2 for s in p['size'])
    if p['shape']=='box':
        c=lambda a,b,d:(a*sx,b*sy,d*sz)
        F=[]
        for ax in range(3):
            for s in (-1,1):
                q=[]
                for a,b in ((-1,-1),(1,-1),(1,1),(-1,1)):
                    t=[a,b]; t.insert(ax,s); q.append(c(*t))
                n=[0,0,0]; n[ax]=s; F.append((q,n))
    elif p['shape']=='cyl':
        N=20; r=min(sy,sz); ring=[(math.cos(i*2*math.pi/N)*r,math.sin(i*2*math.pi/N)*r) for i in range(N)]
        F=[([(s*sx,y,z) for y,z in ring],[s,0,0]) for s in (-1,1)]
        for i in range(N):
            (a,b),(c_,d)=ring[i],ring[(i+1)%N]
            F.append(([(-sx,a,b),(sx,a,b),(sx,c_,d),(-sx,c_,d)],[0,(a+c_)/2/r,(b+d)/2/r]))
    else:
        r=min(sx,sy,sz); F=[]; M,N=10,16
        pt=lambda i,j:(r*math.sin(math.pi*i/M)*math.cos(2*math.pi*j/N),r*math.cos(math.pi*i/M),r*math.sin(math.pi*i/M)*math.sin(2*math.pi*j/N))
        for i in range(M):
            for j in range(N):
                q=[pt(i,j),pt(i+1,j),pt(i+1,j+1),pt(i,j+1)]
                n=[sum(v[k] for v in q)/4/r for k in range(3)]; F.append((q,n))
    return F
def render(name,W=420,H=520,scale=None):
    img=Image.new('RGB',(W,H),(38,42,50)); d=ImageDraw.Draw(img)
    V=rot(-16,0,0); Yv=rot(0,28,0)
    tf=lambda R,v:[sum(R[i][k]*v[k] for k in range(3)) for i in range(3)]
    view=lambda v:tf(rot(16,0,0),tf(Yv,v))
    polys=[]
    for p in models[name]:
        for q,n in faces(p):
            nv=view(tf(p['R'],n))
            if nv[2]>0.02: continue          # camera looks along +Z (front is -Z)
            pts=[view([a+b for a,b in zip(tf(p['R'],v),p['pos'])]) for v in q]
            L=max(0,-0.35*nv[2]+0.6*nv[1]-0.35*nv[0]); k=1.25 if p['mat']=='glow' else 0.5+0.65*L
            polys.append((sum(v[2] for v in pts)/len(pts),pts,tuple(min(255,int(c*k)) for c in p['color'])))
    xs=[v[0] for _,q,_ in polys for v in q]; ys=[v[1] for _,q,_ in polys for v in q]
    s=min((W-60)/(max(xs)-min(xs)),(H-90)/(max(ys)-min(ys)))
    cx,cy=(max(xs)+min(xs))/2,(max(ys)+min(ys))/2
    for _,q,col in sorted(polys,key=lambda t:-t[0]):
        d.polygon([(W/2+(v[0]-cx)*s,(H-30)/2-(v[1]-cy)*s) for v in q],fill=col)
    d.text((W/2,H-28),name,fill=(232,232,232),anchor='mm',font=ImageFont.load_default(22))
    return img
here=Path(__file__).parent
(here/'HeelKawn_Assets.rbxmx').write_text(xml(),encoding='utf-8')
sheet=Image.new('RGB',(1260,1240),(38,42,50))
for i,(n,*_) in enumerate(ASSETS):
    if i<3: sheet.paste(render(n),(i*420,0))
    else: sheet.paste(render(n,420,360),(((i-3)%3)*420,520+((i-3)//3)*360))
sheet.save(here/'preview.png')
print({n:len(m) for n,m in models.items()})
