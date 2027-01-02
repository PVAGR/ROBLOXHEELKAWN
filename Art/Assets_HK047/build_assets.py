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
def rod(name,a,b,t,c,mat='wood'):        # straight beam between two points in the XY plane
    dx,dy=b[0]-a[0],b[1]-a[1]
    return P(name,(t,math.hypot(dx,dy),t),((a[0]+b[0])/2,(a[1]+b[1])/2,a[2]),c,mat,r=(0,0,-math.degrees(math.atan2(dx,dy))))
def farmer():
    p=person((176,146,84),(122,60,42),(104,80,54),SKIN2,(30,24,20))
    p+=[disc('HatBrim',2.2,.1,(0,5.0,0),(206,176,104),'grass'),disc('HatCrown',.95,.35,(0,5.2,0),(206,176,104),'grass'),
        P('Scarf',(1.05,.28,.92),(0,3.72,0),(150,52,40),'cloth'),P('SeedBag',(.55,.65,.35),(-.85,2.2,-.3),(188,160,108),'cloth'),
        P('HoeHaft',(.14,3.6,.14),(1.15,2.1,-.35),WOOD,'wood'),P('HoeBlade',(.75,.18,.45),(.85,3.9,-.35),IRON,'metal')]
    return p
def fisher():
    p=person((62,122,132),(214,206,180),(70,62,52),SKIN,(60,40,26))
    p+=[P('Cap',(1.18,.36,1.15),(0,4.84,0),(44,74,86),'cloth'),P('Vest',(1.52,1.0,.9),(0,3.1,0),(126,98,60),'cloth'),
        rod('FishingRod',(1.15,1.2,-.4),(2.0,5.6,-.4),.1,WOOD),P('Line',(.03,2.4,.03),(2.0,4.4,-.4),(220,220,214)),
        P('Catch',(.25,.6,.18),(2.0,3.0,-.4),(150,168,178),'metal'),disc('Creel',.75,.55,(-.95,2.1,0),(150,108,62),'wood')]
    return p
def healer():
    p=person((206,198,176),(94,128,86),(112,104,90),SKIN,(36,26,22))
    p+=[P('Robe',(1.62,1.65,1.0),(0,1.45,0),(206,198,176),'cloth'),P('Mantle',(1.9,.5,1.05),(0,3.5,0),(94,128,86),'cloth'),
        P('Satchel',(.6,.6,.35),(.95,2.1,-.35),LEATHER,'cloth'),P('Strap',(.14,2.0,.1),(.15,2.95,-.55),LEATHER,'cloth',r=(0,0,-34)),
        P('Headband',(1.18,.14,1.1),(0,4.74,0),(94,128,86),'cloth')]
    for x in (.8,.98,1.14): p.append(P('Herb',(.2,.38,.14),(x,2.55,-.4),LEAF,'grass'))
    return p
def trader():
    p=person((128,48,62),GOLD,(58,46,60),SKIN2,(20,16,16))
    p+=[P('Turban',(1.25,.5,1.2),(0,4.9,0),(214,190,140),'cloth'),P('Jewel',(.2,.2,.2),(0,4.9,-.62),(70,170,160),'glow','ball'),
        P('Coat',(1.6,1.5,.16),(0,1.8,.5),(128,48,62),'cloth'),P('Purse',(.5,.55,.35),(-.8,2.1,-.4),LEATHER,'cloth'),
        P('Clasp',(.18,.18,.1),(-.8,2.35,-.6),GOLD,'metal'),disc('Bundle',.8,1.7,(0,3.4,.85),(74,96,130),'cloth')]
    return p
def pickaxe():
    return [P('Haft',(.26,3.2,.26),(0,1.6,0),WOOD,'wood'),P('Grip',(.32,.8,.32),(0,.55,0),LEATHER,'cloth'),
            P('Socket',(.5,.45,.45),(0,3.05,0),IRON,'metal'),rod('PickL',(-.15,3.15,0),(-1.35,2.65,0),.24,(120,116,108),'slate'),
            rod('PickR',(.15,3.15,0),(1.35,2.65,0),.24,(120,116,108),'slate')]
def bread():
    p=[disc('Board',2.4,.14,(0,.07,0),WOOD,'wood'),P('Loaf',(1.6,.6,.95),(0,.44,0),(196,138,70)),
       P('Crown',(1.35,.3,.75),(0,.82,0),(214,158,84))]
    for x in (-.4,0,.4): p.append(P('Score',(.1,.06,.7),(x,.99,0),(240,208,150),r=(0,22,0)))
    return p
def pot():
    return [disc('Foot',.9,.2,(0,.1,0),(150,82,52),'slate'),P('Belly',(1.7,1.7,1.7),(0,.95,0),(176,96,60),'slate','ball'),
            disc('Neck',.85,.4,(0,1.85,0),(164,88,56),'slate'),disc('Lip',1.1,.16,(0,2.1,0),(190,112,72),'slate'),
            disc('Band',1.74,.14,(0,1.0,0),(232,206,158))]
def herbs():
    p=[disc('Tie',.5,.22,(0,.9,0),(188,160,108),'cloth')]
    for a in (-34,-17,0,17,34):
        dx=math.sin(math.radians(a))
        p+=[rod('Stem',(0,.15,0),(dx*2.1,2.0,0),.09,(104,120,62)),P('Leaves',(.4,.55,.3),(dx*2.1,2.1,0),LEAF,'grass',r=(0,0,-a)),
            P('Bloom',(.2,.2,.2),(dx*2.3,2.45,0),(176,130,196),shape='ball')]
    return p
def campfire():
    p=[]
    for i in range(8):
        a=i*math.pi/4; p.append(P('Stone',(.6,.6,.6),(1.2*math.cos(a),.25,1.2*math.sin(a)),(116,112,106),'slate','ball'))
    p+=[rod('LogA',(-.9,.25,-.1),(.5,1.0,-.1),.28,(92,60,40)),rod('LogB',(.9,.25,.15),(-.5,1.0,.15),.28,(92,60,40)),
        P('Flame',(.55,1.0,.55),(0,.8,0),HEART,'glow',r=(0,45,0)),P('FlameCore',(.3,.6,.3),(0,1.4,0),(255,216,110),'glow',r=(0,45,0))]
    return p
def bedroll():
    p=[P('Mat',(2.0,.16,3.6),(0,.08,0),(150,122,82),'cloth'),P('Blanket',(2.05,.3,2.2),(0,.3,-.55),(72,92,128),'cloth'),
       P('Stripe',(2.08,.32,.22),(0,.31,.1),(188,64,48),'cloth'),P('Pillow',(1.4,.42,.7),(0,.37,1.2),(214,204,178),'cloth')]
    return p
def bucket():
    p=[disc('Pail',1.6,1.3,(0,.65,0),WOOD,'wood'),disc('HoopLow',1.68,.14,(0,.25,0),IRON,'metal'),
       disc('HoopHigh',1.68,.14,(0,1.1,0),IRON,'metal'),disc('Water',1.4,.06,(0,1.33,0),(70,130,160)),
       P('Handle',(1.7,.1,.1),(0,2.3,0),IRON,'metal')]
    for s in (-1,1): p.append(P('Arm',(.1,1.1,.1),(s*.8,1.8,0),IRON,'metal'))
    return p
def cart():
    p=[P('Bed',(3.2,.2,2.0),(0,1.3,0),WOOD,'wood'),P('Back',(3.2,.7,.14),(0,1.75,.93),(104,72,44),'wood'),
       P('Front',(3.2,.5,.14),(0,1.65,-.93),(104,72,44),'wood'),P('EndL',(.14,.6,2.0),(-1.53,1.7,0),(104,72,44),'wood'),
       P('EndR',(.14,.6,2.0),(1.53,1.7,0),(104,72,44),'wood'),rod('Shaft',(1.5,1.3,-.5),(3.4,.5,-.5),.16,WOOD),
       rod('Shaft',(1.5,1.3,.5),(3.4,.5,.5),.16,WOOD),P('Sack',(1.0,.9,1.0),(-.7,1.9,0),(188,160,108),'cloth','ball'),
       P('Crate',(.9,.8,.9),(.6,1.8,0),(150,108,62),'wood')]
    for z in (-1.15,1.15):
        p+=[P('Wheel',(.24,1.9,1.9),(-.3,.95,z),(82,54,34),'wood','cyl',(0,90,0)),
            P('Hub',(.36,.45,.45),(-.3,.95,z),IRON,'metal','cyl',(0,90,0))]
    return p
MORE=[('Farmer',farmer,-9,-12),('Fisher',fisher,-4,-12),('Healer',healer,1,-12),('Trader',trader,5,-12),
      ('StonePickaxe',pickaxe,-9,-18),('Bread',bread,-5,-18),('ClayPot',pot,-1.5,-18),('HerbBundle',herbs,2,-18),
      ('Campfire',campfire,-9,-24),('Bedroll',bedroll,-4.5,-24),('WaterBucket',bucket,-.5,-24),('HandCart',cart,3.5,-24)]
models={n:f() for n,f,_,_ in ASSETS+MORE}
def xml():
    ref=[0]
    def nid(): ref[0]+=1; return f'RBX{ref[0]:032X}'
    v=lambda n,t:f'<Vector3 name="{n}"><X>{t[0]:.4f}</X><Y>{t[1]:.4f}</Y><Z>{t[2]:.4f}</Z></Vector3>'
    out=['<roblox version="4">',f'<Item class="Folder" referent="{nid()}"><Properties><string name="Name">HeelKawnAssets</string></Properties>']
    for name,_,ox,oz in ASSETS+MORE:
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
    Yv=rot(0,28,0)
    tf=lambda R,v:[sum(R[i][k]*v[k] for k in range(3)) for i in range(3)]
    view=lambda v:tf(rot(-16,0,0),tf(Yv,v))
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
more=Image.new('RGB',(1680,1240),(38,42,50))
for i,(n,*_) in enumerate(MORE):
    if i<4: more.paste(render(n),(i*420,0))
    else: more.paste(render(n,420,360),(((i-4)%4)*420,520+((i-4)//4)*360))
more.save(here/'preview_more.png')
