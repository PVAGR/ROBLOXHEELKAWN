"""Synchronize the HK325 connected-world place from source, retaining all non-script XML."""
from pathlib import Path
from lxml import etree as E
import hashlib,json,shutil,uuid
root=Path(__file__).resolve().parent;source=root/'Complete_Embedded_Source';place=root/'HeelKawn_315_BeyondTheVeil.rbxlx';prior=root/'HeelKawn_314_CommonGround.rbxlx'
if not place.exists():prior.rename(place)
def index(t):
 d={}
 for e in t.iter('Item'):
  names=[];v=e
  while v is not None and v.tag=='Item':names.append(v.findtext('Properties/string[@name="Name"]') or v.get('class'));v=v.getparent()
  d['/'.join(names[::-1])]=e
 return d
def nonsource(t):
 for e in t.iter('ProtectedString'):
  if e.get('name')=='Source':e.text=''
 return hashlib.sha256(E.tostring(t,method='c14n')).hexdigest()
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
parser=E.XMLParser(huge_tree=True);t=E.parse(str(place),parser);items=index(t);sources={}
# Copy only the ModuleScript shell. Keep the generated IDs stable across rebuilds.
import copy
for name in ('VillageLife','Caravans','VillageKin','VillageArt','GreatRange','VeilCraft','Frontier','Kharadum','Amarith','Underworks','Guilds'):
 k='ServerStorage/HeelKawn/'+name
 if k in items:continue
 template=items['ServerStorage/HeelKawn/ResidentMind'];node=copy.deepcopy(template)
 uid=uuid.uuid5(uuid.NAMESPACE_DNS,'hk315.'+name)
 node.set('referent','RBX'+uid.hex.upper())
 node.find('Properties/string[@name="Name"]').text=name
 node.find('Properties/string[@name="ScriptGuid"]').text='{'+str(uid).upper()+'}'
 template.getparent().append(node);items[k]=node
before=nonsource(E.fromstring(E.tostring(t.getroot()),parser).getroottree())
for f in sorted(source.rglob('*.luau')):
 k=f.relative_to(source).with_suffix('').as_posix();body=f.read_text(encoding='utf-8');items[k].find('Properties/ProtectedString[@name="Source"]').text=E.CDATA(body);sources[k]=hashlib.sha256(body.encode()).hexdigest()
 for other in (root/'host_candidate'/f.name,root/f.name):
  if other.is_file():shutil.copyfile(f,other)
t.write(str(place),encoding='utf-8',xml_declaration=False)
check=E.parse(str(place),parser);rows=index(check);assert nonsource(E.parse(str(place),parser))==before
assert all(hashlib.sha256(rows[k].findtext('Properties/ProtectedString[@name="Source"]').encode()).hexdigest()==v for k,v in sources.items())
assert len([x for x in rows.values() if x.get('class') in ('Script','LocalScript','ModuleScript')])==len(sources)==77
assert len(list(root.glob('*.rbxlx')))==1
terrain=json.loads((root/'WideTerrain/index.json').read_text())
for name,_,_,digest in terrain['pages']:assert hashlib.sha256(rows['ServerStorage/HK294Terrain/'+name].findtext('Properties/string[@name="Value"]').encode()).hexdigest()==digest
original=json.loads((root/'GENESIS_SOURCE_MANIFEST.json').read_text())['source_sha256'];assert len(original)==161 and all(sha(root/'Genesis_Source'/k)==v for k,v in original.items())
old=json.loads((root/'MANIFEST_UNIFIED.json').read_text());paths={k for k in old['launch_sha256'] if not k.endswith('.rbxlx')}|{place.name,'named_worlds.py','REBUILD_309.py','REBUILD_310.py','REBUILD_311.py','TEST_BEASTS_310.py','CHANGES_310.md','TEST_RETURN_301.py','TEST_CIVILIZATION_309.py','START_HERE_309.md','OFFICIAL_CORRESPONDENCE_309.md','FAMILY_HANDOFF_309.md','VERIFICATION_309.md','NATIVE_CHECKS_309.md','PROMPT_TO_DEVELOPER_309.txt','CHANGES_309.patch'}
paths.update(f.relative_to(root).as_posix() for f in source.rglob('*.luau'))
paths.update(f.name for f in root.glob('*315.py'))
paths.update(f.name for f in root.glob('*316.py'))
paths.update(f.name for f in root.glob('*317.py'))
paths.add('MANIFEST_316.json')
paths.add('MANIFEST_317.json')
paths.update(f.name for f in root.glob('*318.py'))
paths.update(f.name for f in root.glob('*320.py'))
paths.add('MANIFEST_319.json')
paths.add('MANIFEST_320.json')
paths.update(f.name for f in root.glob('*321.py'))
paths.update(f.name for f in root.glob('*322.py'))
paths.add('MANIFEST_321.json')
paths.add('MANIFEST_322.json')
paths.update(f.name for f in root.glob('*323.py'))
paths.update(f.name for f in root.glob('*324.py'))
paths.add('world_menu.py')
paths.update(f.name for f in root.glob('*325.py'))
paths.update({'OFFICIAL_CORRESPONDENCE_325.md','FAMILY_HANDOFF_325.md','VERIFICATION_325.md','NATIVE_CHECKS_325.md','CHANGES_325.patch'})
paths.update({'MANIFEST_314.json','NATIVE_PROBE_312.luau','RESUME_WORLD.bat','CHECK_RELEASE.bat','RESTORE_QWEN.bat','START_HERE.md'})
paths.update(f.relative_to(root).as_posix() for f in (root/'Sound').glob('*.wav'))
paths.update(f.name for f in root.glob('*315.luau'))
def path(k):return root.parent/k if k=='START_HEELKAWN.bat' and not (root/k).exists() else root/k
info=dict(correspondence=325,canonical_place=place.name,normal_launcher='START_HEELKAWN.bat',native_verified=False,source_sha256=sources,launch_sha256={k:sha(path(k)) for k in sorted(paths)},candidate_sha256=sha(place),bridge_disabled=False,prior_manifest='MANIFEST_322.json')
(root/'MANIFEST_UNIFIED.json').write_text(json.dumps(info,indent=2));print('PASS',len(sources),'embedded scripts, non-source XML equality,',len(terrain['pages']),'terrain pages,',len(original),'Genesis source hashes, one place,',len(paths),'runtime hashes')
