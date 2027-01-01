"""Run with blender -b --factory-startup --python-exit-code 1 -P library.py"""
from pathlib import Path
import bpy
from mathutils import Vector

root = Path(__file__).resolve().parent
catalog = "583b31e3-ec86-4bd1-a40f-e63b131d7bb8"
(root/"blender_assets.cats.txt").write_text(f"VERSION 1\n\n{catalog}:HeelKawn/Materials:HeelKawn Materials\n")
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 8
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 384
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.world = bpy.data.worlds.new("Softbox")
scene.world.color = (.38,.41,.48)
bpy.ops.object.camera_add(location=(0,-5,1.4))
cam = scene.camera = bpy.context.object
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 2.15
cam.rotation_euler = (-cam.location).to_track_quat('-Z','Y').to_euler()
for pos,power,size in [((-3,-4,5),530,4),((3,2,3),650,3),((4,-3,0),100,2)]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    obj = bpy.context.object
    obj.data.energy = power
    obj.data.shape = 'DISK'
    obj.data.size = size
    obj.rotation_euler = (-obj.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.mesh.primitive_uv_sphere_add(segments=128, ring_count=64)
ball = bpy.context.object
bpy.ops.object.shade_smooth()
materials = set()
for folder in sorted((root/'Maps').iterdir()):
    if not folder.is_dir():
        continue
    mat = bpy.data.materials.new('HK - '+folder.name)
    materials.add(mat)
    mat.use_nodes = True
    nodes,links = mat.node_tree.nodes,mat.node_tree.links
    shader = nodes.get('Principled BSDF')
    shader.location = (320,300)
    nodes.get('Material Output').location = (650,300)
    uv = nodes.new('ShaderNodeTexCoord')
    uv.location = (-980,200)
    scale = nodes.new('ShaderNodeMapping')
    scale.location = (-740,200)
    links.new(uv.outputs['UV'],scale.inputs['Vector'])
    for i,(kind,socket) in enumerate(zip(['Color','Metalness','Roughness','Normal'],
                                          ['Base Color','Metallic','Roughness','Normal'])):
        tex = nodes.new('ShaderNodeTexImage')
        tex.location = (-440,580-i*330)
        tex.label = kind
        img = tex.image = bpy.data.images.load(str(folder/(kind+'.png')))
        img.name = folder.name+' '+kind
        if i:
            img.colorspace_settings.name = 'Non-Color'
        img.pack()
        img.filepath = '//Maps/'+folder.name+'/'+kind+'.png'
        links.new(scale.outputs['Vector'],tex.inputs['Vector'])
        output = tex.outputs['Color']
        if kind == 'Normal':
            normal = nodes.new('ShaderNodeNormalMap')
            normal.location = (-80,-360)
            links.new(output,normal.inputs['Color'])
            output = normal.outputs['Normal']
        links.new(output,shader.inputs[socket])
    mat.asset_mark()
    mat.asset_data.catalog_id = catalog
    mat.asset_data.description = 'HeelKawn | '+folder.name+' | Tileable PBR, 1K UV'
    for tag in ['HeelKawn','PBR',*folder.name.split()]:
        mat.asset_data.tags.new(tag)
    ball.data.materials.clear()
    ball.data.materials.append(mat)
    preview = root/'Previews'/(folder.name+'.png')
    scene.render.filepath = str(preview)
    scale.inputs['Scale'].default_value = (2,1,1)
    bpy.ops.render.render(write_still=True)
    scale.inputs['Scale'].default_value = (1,1,1)
    with bpy.context.temp_override(id=mat):
        bpy.ops.ed.lib_id_load_custom_preview(filepath=str(preview))
bpy.data.libraries.write(str(root/'HeelKawn.blend'),materials,fake_user=True,compress=True)
