"""Build HK326 in place from Complete_Embedded_Source. Requires lxml."""
import copy, hashlib, json, shutil, uuid
from pathlib import Path
from lxml import etree as ET

base=Path(__file__).resolve().parent
source=base/'Complete_Embedded_Source'
manifest=base/'MANIFEST_UNIFIED.json'
meta=json.loads((base/'MANIFEST_325.json').read_text(encoding='utf8'))
place=base/meta['canonical_place']
parser=ET.XMLParser(huge_tree=True,resolve_entities=False)
extra='StarterPlayer/StarterPlayerScripts/HeelKawnPresentation'

def sha(data):
    return hashlib.sha256(data).hexdigest()

def scripts(tree):
    result={}
    def walk(node,path):
        for item in node.findall('Item'):
            name=item.findtext('Properties/string[@name="Name"]') or item.get('class')
            key=path+name
            if item.get('class') in ('ModuleScript','LocalScript','Script'):
                assert key not in result
                result[key]=item
            walk(item,key+'/')
    walk(tree.getroot(),'')
    return result

def structural_hash(tree):
    nodes=scripts(tree)
    if extra in nodes:
        nodes[extra].getparent().remove(nodes.pop(extra))
    for item in nodes.values():
        item.find('Properties/ProtectedString[@name="Source"]').text=''
    return sha(ET.tostring(tree,method='c14n'))

tree=ET.parse(str(place),parser)
before=structural_hash(ET.parse(str(place),parser))
items=scripts(tree)
assert set(items)-{extra}==set(meta['source_sha256'])
if extra not in items:
    original=items['StarterPlayer/StarterPlayerScripts/HeelKawnLabels']
    node=copy.deepcopy(original)
    key=uuid.uuid5(uuid.NAMESPACE_URL,'heelkawn:326:'+extra)
    node.set('referent','RBX'+key.hex.upper())
    node.find('Properties/string[@name="Name"]').text=extra.split('/')[-1]
    node.find('Properties/string[@name="ScriptGuid"]').text='{'+str(key).upper()+'}'
    node.find('Properties/UniqueId[@name="UniqueId"]').text=key.hex
    original.getparent().append(node)
    items[extra]=node
hashes={}
for file in sorted(source.rglob('*.luau')):
    k=file.relative_to(source).with_suffix('').as_posix()
    body=file.read_text(encoding='utf8')
    hashes[k]=sha(body.encode())
    items[k].find('Properties/ProtectedString[@name="Source"]').text=ET.CDATA(body)
    for mirror in (base/file.name,base/'host_candidate'/file.name):
        if mirror.is_file():
            shutil.copyfile(file,mirror)
assert len(hashes)==len(items)==79
output=ET.tostring(tree,encoding='utf-8',xml_declaration=False)
verify=ET.ElementTree(ET.fromstring(output,parser))
assert before==structural_hash(verify),'Unexpected non-script change'
verify=ET.ElementTree(ET.fromstring(output,parser))
assert {k:sha(i.findtext('Properties/ProtectedString[@name="Source"]').encode()) for k,i in scripts(verify).items()}==hashes
terrain=json.loads((base/'WideTerrain/index.json').read_text(encoding='utf8'))
values={i.findtext('Properties/string[@name="Name"]'):i.findtext('Properties/string[@name="Value"]') for i in verify.iter('Item') if i.get('class')=='StringValue'}
for page,_,_,digest in terrain['pages']:
    assert sha(values[page].encode())==digest
for name,count in [('Config.LOCAL_CHECKPOINT_TOKEN = nil',1),('Config.LOCAL_WORLD_MENU = false',1),('Config.HK304_TUTOR = false',1),('ws://localhost:8767',1),('http://127.0.0.1:8766',1),('ws://localhost:8768',2)]:
    assert output.count(name.encode())==count,name
tmp=place.with_suffix('.building')
tmp.write_bytes(output)
tmp.replace(place)
paths=set(meta['launch_sha256'])|{'Complete_Embedded_Source/'+extra+'.luau','REBUILD_326.py','TEST_HK326.py','CHANGES_326.md','PLAY_GUIDE.txt','MANIFEST_325.json'}
meta.update(correspondence=326,native_verified=False,prior_manifest='MANIFEST_325.json',candidate_sha256=sha(output),source_sha256=hashes,launch_sha256={k:sha((base/k).read_bytes()) for k in sorted(paths)})
manifest.write_bytes(json.dumps(meta,indent=2).encode())
print('HK326',len(items),'scripts,',len(terrain['pages']),'terrain pages,',len(paths),'release files. Launcher substitutions verified.')
