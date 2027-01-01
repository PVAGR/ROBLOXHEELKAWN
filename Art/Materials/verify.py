from pathlib import Path
from tempfile import TemporaryDirectory
import shutil
import bpy

root = Path(__file__).resolve().parent
with TemporaryDirectory() as tmp:
    copy = shutil.copy(root/'HeelKawn.blend',tmp)
    bpy.ops.wm.open_mainfile(filepath=copy)
    assert len(bpy.data.materials)==9
    assert len(bpy.data.images)==36
    for m in bpy.data.materials:
        assert m.asset_data and m.preview and m.preview.image_size[0]>0, m.name
        bsdf = m.node_tree.nodes.get('Principled BSDF')
        for name in ['Base Color','Normal','Roughness','Metallic']:
            assert bsdf.inputs[name].is_linked
        for node in m.node_tree.nodes:
            if node.type=='TEX_IMAGE':
                im = node.image
                assert im.packed_file and tuple(im.size)==(1024,1024)
                assert im.colorspace_settings.name==('sRGB' if node.label=='Color' else 'Non-Color')
                assert bytes(im.packed_file.data)==(root/im.filepath[2:]).read_bytes()
    print("Verified 9 assets and 36 packed maps")
