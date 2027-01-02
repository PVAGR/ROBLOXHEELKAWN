"""Build the CURRENT release into a disposable candidate. Never touches the canonical place or MANIFEST_UNIFIED.json. Requires lxml."""
import copy, hashlib, json, uuid
from pathlib import Path
from lxml import etree as ET

base=Path(__file__).resolve().parent
source=base/'Complete_Embedded_Source'
meta=json.loads((base/'MANIFEST_UNIFIED.json').read_text(encoding='utf8'))
corr=int(meta['correspondence']); canonical=base/meta['canonical_place']
place=canonical.with_name(canonical.stem+'_CANDIDATE').with_suffix('.rbxlx')
out_manifest=base/'MANIFEST_CANDIDATE.json'
parser=ET.XMLParser(huge_tree=True,resolve_entities=False)
# Explicit additions only. Existing non-script structure and all existing source
# entries must still match the verified release; unknown files remain errors.
new_modules={
    'ServerStorage/HeelKawn/Sanctuary',
    'ServerStorage/HeelKawn/SanctuaryTrade',
    'ReplicatedStorage/Shared/HeelKawnHeartwood',
    'ReplicatedStorage/Shared/HeelKawnMaterials',
    'ReplicatedStorage/Shared/HeelKawnArchitectureKit',
    'ReplicatedStorage/Shared/HeelKawnSimulationLedger',
    'ReplicatedStorage/Shared/CommunityBuildingKit',
}

def sha(data): return hashlib.sha256(data).hexdigest()

def scripts(tree):
    result={}
    def walk(node,path):
        for item in node.findall('Item'):
            name=item.findtext('Properties/string[@name="Name"]') or item.get('class')
            key=path+name
            if item.get('class') in ('ModuleScript','LocalScript','Script'):
                assert key not in result,key
                result[key]=item
            walk(item,key+'/')
    walk(tree.getroot(),'')
    return result

def structural_hash(tree,added=()):
    nodes=scripts(tree)
    for key in added:
        item=nodes.pop(key,None)
        if item is not None:
            item.getparent().remove(item)
    for item in nodes.values():
        item.find('Properties/ProtectedString[@name="Source"]').text=''
    return sha(ET.tostring(tree,method='c14n'))

assert not place.exists() and not out_manifest.exists(),'candidate files already exist; preserve or remove them explicitly first'
tree=ET.parse(str(canonical),parser)
# Add only the named HK376 variants. Keep all other place structure covered
# by the original structural check, including unrelated MaterialService items.
def install_materials(document):
    service=document.find('Item[@class="MaterialService"]')
    assert service is not None
    data=json.loads((base/'material_maps.json').read_text())
    assert len(data['variants'])==11 and len(data['maps'])==9
    for name,material,token,size in data['variants']:
        label=f'HK376_{name}_{material}'
        ref='RBX'+uuid.uuid5(uuid.NAMESPACE_URL,'urn:heelkawn:'+label).hex.upper()
        existing=service.find(f'Item[@referent="{ref}"]')
        if existing is not None:
            assert existing.get('class')=='MaterialVariant'
            assert existing.findtext('Properties/string[@name="Name"]')==label
            service.remove(existing)
        node=ET.SubElement(service,'Item',{'class':'MaterialVariant','referent':ref})
        props=ET.SubElement(node,'Properties')
        ET.SubElement(props,'string',name='Name').text=label
        ET.SubElement(props,'token',name='BaseMaterial').text=str(token)
        ET.SubElement(props,'float',name='StudsPerTile').text=str(size)
        for kind in ('Color','Normal','Roughness','Metalness'):
            asset=data['maps'][name][kind]
            assert asset.isdigit() and int(asset)>0
            prop=ET.SubElement(props,'Content',name=kind+'MapContent')
            ET.SubElement(prop,'uri').text='rbxassetid://'+asset

expected=ET.parse(str(canonical),parser)
install_materials(expected)
before=structural_hash(expected,new_modules)
del expected
install_materials(tree)
items=scripts(tree)
files={p.relative_to(source).with_suffix('').as_posix():p for p in source.rglob('*.luau')}
assert set(files)==set(items)|new_modules,'unexpected source additions or missing source files'
assert set(meta['source_sha256'])<=set(files),'manifest source missing on disk'
template=items.get('ReplicatedStorage/Shared/Hello')
assert template is not None and template.get('class')=='ModuleScript' and len(template.findall('Item'))==0,'invalid new-module template'
existing_referents={item.get('referent') for item in tree.iter('Item')}
for key in sorted(new_modules-set(items)):
    identity=uuid.uuid5(uuid.NAMESPACE_URL,'urn:heelkawn:explicit-module:'+key)
    referent='RBX'+identity.hex.upper()
    assert referent not in existing_referents,'new module referent collision'
    existing_referents.add(referent)
    node=copy.deepcopy(template)
    node.set('referent',referent)
    node.find('Properties/string[@name="Name"]').text=key.rsplit('/',1)[-1]
    node.find('Properties/string[@name="ScriptGuid"]').text='{'+str(identity).upper()+'}'
    node.find('Properties/UniqueId[@name="UniqueId"]').text=identity.hex
    parent=items['ServerStorage/HeelKawn/Township'].getparent() if key.startswith('ServerStorage/HeelKawn/') else template.getparent()
    parent.append(node)
    items[key]=node
hashes={}
for k,file in sorted(files.items()):
    body=file.read_text(encoding='utf8')
    hashes[k]=sha(body.encode())
    items[k].find('Properties/ProtectedString[@name="Source"]').text=ET.CDATA(body)
assert set(hashes)==set(meta['source_sha256'])|new_modules,'missing source files on disk'
assert len(hashes)==len(items)
output=ET.tostring(tree,encoding='utf-8',xml_declaration=False)
verify=ET.ElementTree(ET.fromstring(output,parser))
assert before==structural_hash(verify,new_modules),'Unexpected non-script change'
verify=ET.ElementTree(ET.fromstring(output,parser))
assert {k:sha(i.findtext('Properties/ProtectedString[@name="Source"]').encode()) for k,i in scripts(verify).items()}==hashes
terrain=json.loads((base/'WideTerrain/index.json').read_text(encoding='utf8'))
values={i.findtext('Properties/string[@name="Name"]'):i.findtext('Properties/string[@name="Value"]') for i in verify.iter('Item') if i.get('class')=='StringValue'}
for page,_,_,digest in terrain['pages']:
    assert sha(values[page].encode())==digest
for name,count in [('Config.LOCAL_CHECKPOINT_TOKEN = nil',1),('Config.LOCAL_WORLD_MENU = false',1),('Config.HK304_TUTOR = false',1),('ws://localhost:8767',1),('http://127.0.0.1:8766',1),('ws://localhost:8768',2)]:
    assert output.count(name.encode())==count,name
# Never silently pair a changed terrain generator with a stale baked grid.
fresh_sources={
    'GreatRange':'e1879a5cb78f0aa3ee6ec70a27247cbfd125b48abd03dca188304ebc5281a9d3',
    'WorldGeo':'3b2f24533ab29f98b9719909b2408e4c77c11845e69d49b21495ae5c9fa13e65',
    'TerrainStrips':'fee8f227990608f09af5edce2d224a33d18a466469eb4e2297939d51a505c463',
}
for module,digest in fresh_sources.items():
    assert hashes['ServerStorage/HeelKawn/'+module]==digest, 'Check fresh terrain cache compatibility: '+module
place.write_bytes(output)
paths=set(meta['launch_sha256'])|{place.name,'REBUILD_CURRENT.py','PROMOTE_CANDIDATE.py','PACKAGE_RELEASE.py'}
paths.update({'WideTerrain/Fresh371.zlib','material_maps.json'})
paths.update('Complete_Embedded_Source/'+key+'.luau' for key in new_modules)
launch={k:sha((base/k).read_bytes()) if (base/k).is_file() else sha((base.parent/k).read_bytes()) for k in sorted(paths)}
meta.update(development_revision="HeelKawn Build 0.45",correspondence=corr,native_verified=False,prior_manifest='MANIFEST_UNIFIED.json',
    candidate_place=place.name,candidate_sha256=sha(output),source_sha256=hashes,launch_sha256=launch)
out_manifest.write_bytes(json.dumps(meta,indent=2).encode())
print(f'HK{corr}',len(items),'scripts,',len(terrain['pages']),'terrain pages,',len(paths),'release files ->',place.name)
