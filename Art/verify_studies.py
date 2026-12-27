"""Read back the Blender master, FBX and GLB files in a separate Blender process."""
import json,bpy
from pathlib import Path
folder=Path(__file__).resolve().parent/'v01'
rows=[]
for path in sorted(folder.glob("*.blend")):
    meta=json.loads(path.with_suffix('.json').read_text(encoding="utf8"))
    bpy.ops.wm.open_mainfile(filepath=str(path))
    for level in ('LOD0','LOD1','Collision'):
        expected=meta[level]['triangles']
        def validate(items,file):
            meshes=[o.data for o in items if o.type=='MESH']
            assert meshes and all(len(mesh.uv_layers)>0 and len(mesh.materials)>0 for mesh in meshes),file
            tri=sum(len(p.vertices)-2 for mesh in meshes for p in mesh.polygons)
            assert tri==expected,(file,tri,expected)
            rows.append(dict(file=file,lod=level,meshes=len(meshes),triangles=tri))
        validate(bpy.data.collections[level].objects,path.name)
    assert all(i.packed_file for i in bpy.data.images if i.source=='FILE' and i.type=='IMAGE')
    for level in ('LOD0','LOD1','Collision'):
        expected=meta[level]['triangles']
        for ext in ('.fbx','.glb'):
            f=folder/(path.stem+'_'+level+ext)
            bpy.ops.wm.read_factory_settings(use_empty=True)
            op=bpy.ops.import_scene.fbx if ext=='.fbx' else bpy.ops.import_scene.gltf
            assert 'FINISHED' in op(filepath=str(f))
            validate(bpy.context.scene.objects,f.name)
(folder.parent/'validation.json').write_text(json.dumps(rows,indent=2))
print('Checked',len(rows),'geometry sets')
