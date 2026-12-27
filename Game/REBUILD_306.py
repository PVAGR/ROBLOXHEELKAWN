"""Synchronize the one HK306 place from source, retaining all non-script XML."""
from pathlib import Path
from lxml import etree as E
import hashlib,json,shutil
root=Path(__file__).resolve().parent;source=root/'Complete_Embedded_Source';place=root/'HeelKawn_306_CommonGround.rbxlx';prior=root/'HeelKawn_305_CommonGround.rbxlx'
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
parser=E.XMLParser(huge_tree=True);t=E.parse(str(place),parser);before=nonsource(E.parse(str(place),parser));items=index(t);sources={}
for f in sorted(source.rglob('*.luau')):
 k=f.relative_to(source).with_suffix('').as_posix();body=f.read_text(encoding='utf-8');items[k].find('Properties/ProtectedString[@name="Source"]').text=E.CDATA(body);sources[k]=hashlib.sha256(body.encode()).hexdigest()
 for other in (root/'host_candidate'/f.name,root/f.name):
  if other.is_file():shutil.copyfile(f,other)
t.write(str(place),encoding='utf-8',xml_declaration=False)
check=E.parse(str(place),parser);rows=index(check);assert nonsource(E.parse(str(place),parser))==before
assert all(hashlib.sha256(rows[k].findtext('Properties/ProtectedString[@name="Source"]').encode()).hexdigest()==v for k,v in sources.items())
assert len([x for x in rows.values() if x.get('class') in ('Script','LocalScript','ModuleScript')])==len(sources)==64
assert len(list(root.glob('*.rbxlx')))==1
terrain=json.loads((root/'WideTerrain/index.json').read_text())
for name,_,_,digest in terrain['pages']:assert hashlib.sha256(rows['ServerStorage/HK294Terrain/'+name].findtext('Properties/string[@name="Value"]').encode()).hexdigest()==digest
original=json.loads((root/'GENESIS_SOURCE_MANIFEST.json').read_text())['source_sha256'];assert len(original)==161 and all(sha(root/'Genesis_Source'/k)==v for k,v in original.items())
old=json.loads((root/'MANIFEST_305.json').read_text());paths={k for k in old['launch_sha256'] if not k.endswith('.rbxlx')}|{place.name,'named_worlds.py','REBUILD_306.py','TEST_EVOLUTION_306.py','TEST_LAUNCH_306.py','RUN_TESTS_306.py','START_HERE_306.md','OFFICIAL_CORRESPONDENCE_306.md','FAMILY_HANDOFF_306.md','VERIFICATION_306.md','NATIVE_CHECKS_306.md','PROMPT_TO_DEVELOPER_306.txt','CHANGES_306.patch'}
paths.update(f.relative_to(root).as_posix() for f in source.rglob('*.luau'))
def path(k):return root.parent/k if k=='START_HEELKAWN.bat' and not (root/k).exists() else root/k
info=dict(correspondence=306,canonical_place=place.name,normal_launcher='START_HEELKAWN.bat',native_verified=False,source_sha256=sources,launch_sha256={k:sha(path(k)) for k in sorted(paths)},candidate_sha256=sha(place),bridge_disabled=False,prior_manifest='MANIFEST_305.json')
(root/'MANIFEST_UNIFIED.json').write_text(json.dumps(info,indent=2));print('PASS',len(sources),'embedded scripts, non-source XML equality,',len(terrain['pages']),'terrain pages,',len(original),'Genesis source hashes, one place,',len(paths),'runtime hashes')
