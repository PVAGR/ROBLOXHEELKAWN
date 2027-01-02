"""Runs the original item generator with Roblox part builders in place of mesh export."""
import json, math
from pathlib import Path
import numpy as np, trimesh as t
from PIL import Image, ImageDraw, ImageFont
here=Path(__file__).resolve().parent
src=(here/'source_geometry.py').read_text()
head,body=src.split('# 01 waterskin',1); body=body.split('# combined scene',1)[0]
g={'__file__':str(here/'source_geometry.py')}; exec(head,g)
manifest={m['id']:m for m in json.loads((here/'asset_manifest.json').read_text())}
cur=[]; items=[]
def unit(v): return v/np.linalg.norm(v)
def frame(axis):                          # orthonormal frame whose first column is axis
    x=unit(np.array(axis,float)); ref=np.array([0,0,1.]) if abs(x[2])<.9 else np.array([0,1.,0])
    y=unit(np.cross(ref,x)); return np.column_stack([x,y,np.cross(x,y)])
def rec(kind,c,mesh,**k): cur.append(dict(kind=kind,c=c,mesh=mesh,**k)); return mesh
def box(s,at,c,rot=0):
    R=t.transformations.rotation_matrix(rot,[0,0,1])[:3,:3]; m=t.creation.box(s); m.vertices=m.vertices@R.T+at
    return rec('box',c,m,size=s,at=np.array(at,float),R=R)
def cyl(r,h,at,c,n=12,axis=(0,0,1)):
    m=t.creation.cylinder(r,h,sections=n); m.apply_transform(t.geometry.align_vectors([0,0,1],axis)); m.apply_translation(at)
    return rec('cyl',c,m,size=(h,2*r,2*r),at=np.array(at,float),R=frame(axis))
def ball(s,at,c,sub=1):
    m=t.creation.icosphere(subdivisions=sub); m.apply_scale(s); m.apply_translation(at)
    return rec('ball',c,m,size=tuple(2*v for v in s),at=np.array(at,float),R=np.eye(3))
def rod(a,b,r,c,n=8):
    a,b=np.array(a,float),np.array(b,float); return cyl(r,np.linalg.norm(b-a),(a+b)/2,c,n,b-a)
def ring(r,w,at,c,axis=(0,0,1),n=24):
    m=t.creation.torus(major_radius=r,minor_radius=w,major_sections=n,minor_sections=6)
    T=t.geometry.align_vectors([0,0,1],axis); m.apply_transform(T); m.apply_translation(at)
    R=T[:3,:3]; n=min(n,16); L=2*(r+w*.3)*math.sin(math.pi/n)
    for i in range(n):
        a=2*math.pi*(i+.5)/n
        p=np.array(at,float)+R@[r*math.cos(a),r*math.sin(a),0]
        rec('cyl',c,m,size=(L,2*w,2*w),at=p,R=frame(R@[-math.sin(a),math.cos(a),0]))
    return m
rs,rg=g['slab'],g['gem']
def keep(fn,kind,c,*a):
    mesh=fn(*a); g['parts'].pop(); cur.append(dict(kind=kind,c=c,mesh=mesh)); return mesh
g.update(box=box,cyl=cyl,ball=ball,rod=rod,ring=ring,
    slab=lambda poly,depth,at,c: keep(rs,'slab',c,poly,depth,at,c),
    gem=lambda r,h,at,c,n=6: keep(rg,'gem',c,r,h,at,c,n))
def wedges(a,b,c,thick):                  # two WedgeParts that exactly fill triangle abc
    ab,ac,bc=b-a,c-a,c-b; d=[ab@ab,ac@ac,bc@bc]
    if d[0]>d[1] and d[0]>d[2]: c,a=a,c
    elif d[1]>d[2] and d[1]>d[0]: a,b=b,a
    ab,ac,bc=b-a,c-a,c-b
    right=unit(np.cross(ac,ab)); back=unit(bc); up=unit(np.cross(bc,right)); h=abs(ab@up)
    return [dict(kind='wedge',size=(thick,h,abs(ab@back)),at=(a+b)/2,R=np.column_stack([right,up,back])),
            dict(kind='wedge',size=(thick,h,abs(ac@back)),at=(a+c)/2,R=np.column_stack([-right,up,-back]))]
def finish(id,name,group,purpose):
    global cur
    low=min(p['mesh'].bounds[0][2] for p in cur); out=[]
    for p in cur:
        v=p['mesh'].vertices; c=p['c']
        if p['kind']=='slab':
            n=len(v)//2; mid=(v[:n]+v[n:])/2; th=np.linalg.norm(v[n]-v[0])
            new=[w for i in range(1,n-1) for w in wedges(mid[0],mid[i],mid[i+1],th)]
        elif p['kind']=='gem':
            new=[w for f in p['mesh'].faces for w in wedges(*v[f],.012)]
        else: new=[{k:p[k] for k in ('kind','size','at','R')}]
        out+=[dict(q,c=c,at=q['at']-[0,0,low]) for q in new]
    items.append((id,name,out)); cur=[]
g['finish']=finish
exec(body,g)
# Convert to Roblox space: metres-like model units -> studs, Z up -> Y up, front -Y -> -Z.
A=np.array([[-1,0,0],[0,0,1],[0,1,0]],float)
rgb={k:tuple(int(h[i:i+2],16) for i in (1,3,5)) for k,h in g['P'].items()}
def material(c): return 1088 if c in ('iron','steel','gold','copper') else 288 if c=='amber' else 272 if c in ('blue','violet','white') else 512 if c in ('oak','wood','dark') else 1312 if c in ('cloth','leather','teal') else 272
models=[]
for id,name,ps in items:
    s=manifest[id]['suggested_studs_per_model_unit']
    out=[]
    for p in ps:
        R=A@p['R']; size=p['size']
        if p['kind']=='box': R=R; size=size
        out.append(dict(kind=p['kind'],c=p['c'],pos=A@p['at']*s,size=np.array(size,float)*s,R=R))
    models.append((id,name,out))
def xml():
    n=[0]
    def nid(): n[0]+=1; return f'RBX{n[0]:032X}'
    v=lambda k,x:f'<Vector3 name="{k}"><X>{x[0]:.4f}</X><Y>{x[1]:.4f}</Y><Z>{x[2]:.4f}</Z></Vector3>'
    out=['<roblox version="4">',f'<Item class="Folder" referent="{nid()}"><Properties><string name="Name">HeelKawnItems20</string></Properties>']
    for i,(id,name,ps) in enumerate(models):
        out.append(f'<Item class="Model" referent="{nid()}"><Properties><string name="Name">{id} {name}</string></Properties>')
        off=np.array([(i%5-2)*6,0,(i//5)*6.])
        for p in ps:
            pos=p['pos']+off; r,gr,b=rgb[p['c']]
            R=''.join(f'<R{a}{c}>{p["R"][a][c]:.6f}</R{a}{c}>' for a in range(3) for c in range(3))
            cls='WedgePart' if p['kind']=='wedge' else 'Part'
            shape='' if cls=='WedgePart' else f'<token name="shape">{2 if p["kind"]=="cyl" else 1}</token>'
            out.append(f'<Item class="{cls}" referent="{nid()}"><Properties><string name="Name">{p["c"]}</string><bool name="Anchored">true</bool><bool name="CanCollide">false</bool>'
              f'{v("size",p["size"])}<CoordinateFrame name="CFrame"><X>{pos[0]:.4f}</X><Y>{pos[1]:.4f}</Y><Z>{pos[2]:.4f}</Z>{R}</CoordinateFrame>'
              f'<Color3uint8 name="Color3uint8">{0xFF000000|r<<16|gr<<8|b}</Color3uint8><token name="Material">{material(p["c"])}</token>{shape}</Properties>')
            if p['kind']=='ball':          # SpecialMesh sphere keeps the stretched shape
                out.append(f'<Item class="SpecialMesh" referent="{nid()}"><Properties><string name="Name">Mesh</string><token name="MeshType">3</token></Properties></Item>')
            out.append('</Item>')
        out.append('</Item>')
    return '\n'.join(out+['</Item></roblox>'])
(here/'HeelKawn_Items_20.rbxmx').write_text(xml(),encoding='utf-8')
def faces(p):
    x,y,z=p['size']/2; k=p['kind']
    if k=='wedge':
        v=lambda a,b,c:np.array([a*x,b*y,c*z])
        F=[[v(s,-1,-1),v(s,-1,1),v(s,1,1)] for s in (-1,1)]
        F+=[[v(-1,-1,-1),v(1,-1,-1),v(1,-1,1),v(-1,-1,1)],[v(-1,-1,1),v(1,-1,1),v(1,1,1),v(-1,1,1)],[v(-1,-1,-1),v(1,-1,-1),v(1,1,1),v(-1,1,1)]]
        return F
    if k=='box': m=t.creation.box(p['size'])
    elif k=='ball': m=t.creation.icosphere(subdivisions=2); m.apply_scale(p['size']/2)
    else:
        m=t.creation.cylinder(min(y,z),2*x,sections=14); m.apply_transform(t.geometry.align_vectors([0,0,1],[1,0,0]))
    return list(m.triangles)
view=unit(np.array([-3.,2.6,-6])); right=unit(np.cross(view,[0,1,0])); up=np.cross(right,view)
right=-right; light=unit(np.array([-.5,1,-.6]))
def render(name,ps,W=360,H=360):
    img=Image.new('RGB',(W,H),(38,52,55)); d=ImageDraw.Draw(img); polys=[]
    for p in ps:
        for f in faces(p):
            w=np.array([p['R']@q+p['pos'] for q in f]); n=np.cross(w[1]-w[0],w[2]-w[0])
            if np.linalg.norm(n)<1e-9: continue
            sh=.55+.45*abs(unit(n)@light) if p['c']!='amber' else 1.1
            polys.append((w.mean(0)@view,np.column_stack([w@right,w@up]),tuple(min(255,int(c*sh)) for c in rgb[p['c']])))
    pts=np.vstack([q for _,q,_ in polys]); lo,hi=pts.min(0),pts.max(0); s=min((W-60)/(hi-lo)[0],(H-80)/(hi-lo)[1]); mid=(lo+hi)/2
    for _,q,col in sorted(polys,key=lambda a:a[0]):
        d.polygon([(W/2+(a-mid[0])*s,(H-30)/2-(b-mid[1])*s) for a,b in q],fill=col)
    d.text((W/2,H-22),name,fill=(244,231,203),anchor='mm',font=ImageFont.load_default(19)); return img
sheet=Image.new('RGB',(1800,1440),(38,52,55))
for i,(id,name,ps) in enumerate(models): sheet.paste(render(id[:2]+'  '+name,ps),((i%5)*360,(i//5)*360))
sheet.save(here/'preview.png')
print(len(models),'items',sum(len(m[2]) for m in models),'parts',max(len(m[2]) for m in models),'max')
