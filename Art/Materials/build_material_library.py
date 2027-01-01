"""HeelKawn PBR material library v01. Blender 4.5+. Requires numpy.

Builds fifteen seamless 256x256 tileable material texture sets (Albedo + Roughness)
with the same periodic-coordinate convention as Art/build_studies.py, wires each
into a Principled material through an Image Texture node, packs the PNGs into
the library .blend and renders a swatch sheet.

Review only. No upload, no Roblox import, no production use without creator approval.
Run in a dedicated process on an empty file. Writes only beside itself.
"""
import bpy,math,json,sys
from pathlib import Path
from math import sin,cos,pi
import numpy as np

out=Path(__file__).resolve().parent/'v01'
out.mkdir(exist_ok=True)
N=256
tau=2*pi
# Periodic grid: every texture is a function of periodic coordinates so it tiles seamlessly.
y,x=np.mgrid[0:N,0:N]*tau/N
rng=np.random.default_rng(37401)

def hexrgb(h):return np.array([int(h[i:i+2],16)/255 for i in (0,2,4)],np.float32)
def hexlin(h):return hexrgb(h)**2.2

# name: (base hex, roughness low, roughness high, metallic, family, second hex or None)
SPEC={
 'Wood_Oak':      ('8a5a2a',.55,.85,0,'wood',  '3a2210'),
 'Wood_Dark':     ('4a2c16',.50,.80,0,'wood',  '1a0e06'),
 'Iron_Forged':   ('2e2e33',.30,.70,1,'metal', None),
 'Steel_Edge':    ('a0a3a8',.10,.30,1,'metal', None),
 'Stone_Granite':  ('666669',.65,.95,0,'stone', 'b0b0b6'),
 'Stone_Limestone':('c8bf9e',.55,.85,0,'stone','ebe6d2'),
 'Leather_Wrap':  ('5a3a1c',.55,.75,0,'leather',None),
 'Rope_Hemp':     ('a08a5a',.80,.95,0,'rope',  None),
 'Bark_Greatwood':('3a2416',.85,.98,0,'bark',  '140a04'),
 'Leaves_Canopy': ('3c7a1e',.60,.80,0,'leaf',  '1c4810'),
 'Grass_Meadow':  ('5a9a30',.65,.85,0,'leaf',  '2e6018'),
 'Thatch_Roof':   ('b89a4a',.85,.98,0,'thatch','6a5020'),
 'Clay_Tile':     ('a84a24',.70,.88,0,'clay',  '702a10'),
 'Cloth_Linen':   ('e0d8c4',.90,.98,0,'cloth', 'b8b09c'),
 'Copper_Aged':   ('b05a2a',.30,.85,1,'copper',None),
}

def grain_field(family,base,second):
 """Return (color_field[N,N,3] linear, rough_field[N,N], metal_field[N,N] or None)."""
 g=np.zeros((N,N),np.float32)
 if family=='wood':
  # Grain stretched along Y: periodic in both axes.
  z=x*2+sin(y*3+2*sin(x))+1.3*sin(3*x+y)
  g+=.16*np.sin(z*4)+.06*np.sin(3*z*4)-.25*np.maximum(0,np.cos(z*4))**9
  g+=.03*np.sin(x*40+y*2)   # fine fibers
 elif family=='metal':
  # Hammered dents: sum of periodic bumps plus fine noise. Deterministic per material.
  for _ in range(40):
   cx,cy=rng.uniform(0,tau,2);r=rng.uniform(.12,.5);a=rng.uniform(-.12,.12)
   dx=np.minimum(np.abs(x-cx),tau-np.abs(x-cx));dy=np.minimum(np.abs(y-cy),tau-np.abs(y-cy))
   g+=a*np.exp(-((dx*dx+dy*dy)/(r*r)))
  g+=.02*rng.normal(0,1,(N,N)).astype(np.float32)
 elif family=='stone':
  z=y*8+sin(2*x+y)+.5*cos(5*x)
  g+=.10*np.sin(z)+.14*np.maximum(0,np.cos(z*3))**10
  g+=.04*np.sin(x*30)*np.sin(y*30)
 elif family=='leather':
  # Pebbled: periodic voronoi-like via layered cosines.
  g+=.07*np.sin(x*9+sin(y*7))+.05*np.sin(y*11+sin(x*5))
  g+=.02*rng.normal(0,1,(N,N)).astype(np.float32)
 elif family=='rope':
  # Twisted diagonal strands, periodic in both axes.
  d=(x+y)*6
  g+=.20*np.sin(d)+.08*np.sin(3*d)
  g-=.30*np.maximum(0,np.cos(d))**7
 elif family=='bark':
  # Vertical ridges (along Y), deep grooves.
  z=x*7+sin(y*2)
  g+=.22*np.sin(z)+.10*np.sin(3*z)-.40*np.maximum(0,np.cos(z))**8
  g+=.04*np.sin(y*25+x*3)
 elif family=='leaf':
  g+=.09*np.sin(17*y-6*np.abs(np.sin(x)))+.22*np.exp(-60*(np.sin(x-pi/2))**2)+.07*np.cos(x*2)
  g+=.03*rng.normal(0,1,(N,N)).astype(np.float32)
 elif family=='thatch':
  # Long straw strands along X.
  z=y*14+sin(x*2)*.6
  g+=.14*np.sin(z)+.06*np.sin(3*z)-.18*np.maximum(0,np.cos(z))**6
  g+=.03*np.sin(x*20)
 elif family=='clay':
  z=y*6+sin(2*x+y)*.8
  g+=.06*np.sin(z)+.05*np.cos(x*9)
  g+=.015*rng.normal(0,1,(N,N)).astype(np.float32)
 elif family=='cloth':
  g+=.06*(np.sin(48*x)*np.sin(48*y))
  g+=.02*np.sin(x*4+y*4)
 elif family=='copper':
  # Patina patches: low-frequency periodic noise. Where high -> patina teal.
  g+=.30*np.sin(x*2+sin(y*3))+.20*np.sin(y*3+cos(x*2))+.12*np.sin(x*5+y*4)
 color=np.clip(base[None,None,:]*(1+g[:,:,None]),0,1)
 if second is not None:
  # Blend toward second colour where grain is high (e.g. wood highlight, stone speck, patina).
  t=np.clip((g-.08)/.35,0,1)[:,:,None]
  color=color*(1-t*.55)+second[None,None,:]*(t*.55)
 return color,g

def build(name,hexbase,rlo,rhi,metal,family,hexsecond):
 base=hexlin(hexbase);second=hexlin(hexsecond) if hexsecond else None
 color,g=grain_field(family,base,second)
 # Roughness map in the material's own band.
 rough=np.clip(rlo+(rhi-rlo)*np.clip(.5+g*2.2,0,1),0,1)
 metal_field=None
 if family=='copper':
  # Patina regions: non-metallic, rougher, teal.
  pat=np.clip((g-.12)/.18,0,1)
  teal=hexlin('2e8570')
  color=color*(1-pat[:,:,None])+teal[None,None,:]*pat[:,:,None]
  rough=np.clip(rlo+(rhi-rlo)*pat,0,1)
  metal_field=np.clip(1-pat,0,1)
 def save(arr,rgba,suffix):
  h,w=arr.shape[:2]
  im=bpy.data.images.new(f'HK_{name}_{suffix}',h,w,alpha=rgba)
  if rgba:
   px=np.ones((h,w,4),np.float32);px[:,:,:3]=arr;im.pixels.foreach_set(px.ravel())
  else:
   px=np.ones((h,w,4),np.float32);px[:,:,:3]=arr[:,:,None];im.pixels.foreach_set(px.ravel())
  im.filepath_raw=str(out/f'HK_{name}_{suffix}.png');im.file_format='PNG';im.save();im.pack()
  return im
 albedo=save(color,True,'Albedo')
 roughim=save(rough,False,'Roughness')
 m=bpy.data.materials.new(f'HK_{name}');m.use_nodes=True
 nt=m.node_tree;bs=nt.nodes.get('Principled BSDF')
 m.diffuse_color=(*base,1)
 bs.inputs['Metallic'].default_value=metal
 tex=nt.nodes.new('ShaderNodeTexImage');tex.location=(-620,260);tex.image=albedo
 nt.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
 rt=nt.nodes.new('ShaderNodeTexImage');rt.location=(-620,-40);rt.image=roughim;rt.image.colorspace_settings.name='Non-Color'
 nt.links.new(rt.outputs['Color'],bs.inputs['Roughness'])
 if metal_field is not None:
  mt=nt.nodes.new('ShaderNodeTexImage');mt.location=(-620,-340);mt.image=save(metal_field,False,'Metallic');mt.image.colorspace_settings.name='Non-Color'
  nt.links.new(mt.outputs['Color'],bs.inputs['Metallic'])
 # Bump from the same grain field for the .blend preview.
 bt=nt.nodes.new('ShaderNodeTexImage');bt.location=(-620,-640);bt.image=save(np.clip(.5+g*.5,0,1),False,'Height');bt.image.colorspace_settings.name='Non-Color'
 bump=nt.nodes.new('ShaderNodeBump');bump.location=(-320,-640);bump.inputs['Strength'].default_value={'bark':.7,'rope':.6,'thatch':.55,'stone':.45,'wood':.4,'leather':.5,'metal':.3,'clay':.2,'cloth':.15,'leaf':.3,'copper':.15}[family]
 nt.links.new(bt.outputs['Color'],bump.inputs['Height']);nt.links.new(bump.outputs['Normal'],bs.inputs['Normal'])
 return m,{'base':hexbase,'second':hexsecond,'family':family,'roughness':[rlo,rhi],'metallic':metal,
  'maps':['Albedo','Roughness','Height']+(['Metallic'] if metal_field is not None else []),
  'tiles_seamlessly':True,'resolution':N}

def main():
 # The caller must start from an empty scene. This script deliberately performs no
 # file reset: loading a new .blend tears down the running Python context and
 # silently aborts everything after the call when run through the MCP bridge.
 for ob in list(bpy.data.objects): bpy.data.objects.remove(ob, do_unlink=True)
 for m in list(bpy.data.materials): bpy.data.materials.remove(m)
 scene=bpy.context.scene
 scene.render.engine='CYCLES';scene.cycles.samples=32;scene.cycles.use_denoising=True
 scene.render.resolution_x=1400;scene.render.resolution_y=960;scene.render.resolution_percentage=100
 scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast'
 scene.world=bpy.data.worlds.new('Studio');scene.world.use_nodes=True
 bg=scene.world.node_tree.nodes['Background'];bg.inputs['Color'].default_value=(.22,.25,.30,1);bg.inputs['Strength'].default_value=.9
 meta={'schema':'heelkawn.material_library/1','version':'v01','status':'Review only. PENDING creator approval. No upload, no Roblox import.',
       'convention':'Seamless 256x256 periodic-coordinate textures, same as Art/build_studies.py (v01 studies).',
       'roblox_note':'Procedural node graphs do not transfer. These packed PNGs are the upload-ready form. Apply via SurfaceAppearance (ColorMap=Albedo, RoughnessMap=Roughness, MetalnessMap=Metallic). Normal map is authored as Height; convert for Roblox in a later pass.',
       'materials':{}}
 mats=[]
 for name,(hb,rlo,rhi,metal,fam,hs) in SPEC.items():
  m,info=build(name,hb,rlo,rhi,metal,fam,hs);mats.append(m);meta['materials'][f'HK_{name}']=info
 # Swatch sheet: one sphere per material, 5 columns.
 cols=5;sp=2.4;names=[m.name for m in mats]
 for i,mn in enumerate(names):
  bpy.ops.mesh.primitive_uv_sphere_add(radius=.9,segments=48,ring_count=24,location=((i%cols)*sp,-(i//cols)*sp,0))
  o=bpy.context.active_object;o.name='SW_'+mn
  for p in o.data.polygons:p.use_smooth=True
  o.data.materials.append(bpy.data.materials[mn])
  # UV spheres already carry a valid UV map; no edit-mode operator (unreliable headless).
 rows=(len(names)+cols-1)//cols
 bpy.ops.mesh.primitive_plane_add(size=40,location=((cols-1)*sp/2,-(rows-1)*sp/2,-1.0))
 fl=bpy.context.active_object;fl.name='SW_Floor'
 fm=bpy.data.materials.new('SW_Floor');fm.use_nodes=True;fm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.10,.10,.11,1);fm.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.9
 fl.data.materials.append(fm)
 def light(nm,loc,energy,rot,size):
  d=bpy.data.lights.new(nm,'AREA');d.energy=energy;d.size=size
  o=bpy.data.objects.new(nm,d);o.location=loc;o.rotation_euler=rot;scene.collection.objects.link(o)
 light('Key',(4,4,7),1400,(math.radians(-45),math.radians(20),math.radians(30)),4)
 light('Fill',(-4,2,4),450,(math.radians(-60),0,math.radians(-40)),5)
 light('Rim',(4,-7,5),700,(math.radians(60),0,0),3)
 cam=bpy.data.cameras.new('SwatchCam');cam.lens=42
 co=bpy.data.objects.new('SwatchCam',cam);scene.collection.objects.link(co)
 cx,cy=(cols-1)*sp/2,-(rows-1)*sp/2
 co.location=(cx,cy-14.5,10.5);co.rotation_euler=(math.radians(50),0,0);scene.camera=co
 if bpy.context.screen is not None:
  for a in bpy.context.screen.areas:
   if a.type=='VIEW_3D':a.spaces.active.shading.color_type='MATERIAL'
 meta['swatch_sheet']='HK_MaterialLibrary_v01_Swatch.png'
 meta['blend']='HK_MaterialLibrary_v01.blend'
 (out/'HK_MaterialLibrary_v01.json').write_text(json.dumps(meta,indent=2),encoding='utf8')
 bpy.context.preferences.filepaths.save_version=0
 bpy.ops.wm.save_as_mainfile(filepath=str(out/'HK_MaterialLibrary_v01.blend'))
 scene.render.filepath=str(out/'HK_MaterialLibrary_v01_Swatch.png')
 bpy.ops.render.render(write_still=True)
 print('LIBRARY',len(mats),'materials ->',out)

if __name__=='__main__':main()
