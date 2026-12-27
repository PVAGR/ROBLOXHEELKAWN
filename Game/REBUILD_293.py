"""Run on an extracted HK293 release to synchronize its only place with source."""
from pathlib import Path
from lxml import etree as E
import hashlib,uuid,shutil,json
root=Path(__file__).resolve().parent
source=root/'Complete_Embedded_Source'
place=root/'HeelKawn_293_ThreeFires.rbxlx'
prior=root/'HeelKawn_292_Homecoming.rbxlx'
if not place.exists():prior.rename(place)
def index(t):
 d={}
 for e in t.iter('Item'):
  names=[];v=e
  while v is not None and v.tag=='Item':
   names.append(v.findtext('Properties/string[@name="Name"]') or v.get('class'));v=v.getparent()
  d['/'.join(names[::-1])]=e
 return d
t=E.parse(str(place),E.XMLParser(huge_tree=True));items=index(t)
sources={}
for f in sorted(source.rglob('*.luau')):
 k=f.relative_to(source).with_suffix('').as_posix()
 if k not in items:
  assert k.endswith(('/Inheritance','/Origins','/Homecoming','/RiverHall','/RiverCouncil'))
  kind='LocalScript' if k.endswith(('/Origins','/RiverHall')) else 'ModuleScript'
  guid=uuid.uuid5(uuid.NAMESPACE_URL,'urn:heelkawn:293:'+k)
  obj=E.SubElement(items[k.rsplit('/',1)[0]],'Item',{'class':kind,'referent':'RBX'+guid.hex.upper()})
  props=E.SubElement(obj,'Properties')
  for tag,name,value in [('string','Name',f.stem),('string','ScriptGuid','{'+str(guid).upper()+'}'),('ProtectedString','Source','')]:
   E.SubElement(props,tag,{'name':name}).text=value
  if kind=='LocalScript':E.SubElement(props,'bool',{'name':'Disabled'}).text='false'
  items[k]=obj
 body=f.read_text(encoding='utf-8')
 items[k].find('Properties/ProtectedString[@name="Source"]').text=E.CDATA(body)
 sources[k]=hashlib.sha256(body.encode()).hexdigest()
 if (root/'host_candidate'/f.name).is_file():shutil.copyfile(f,root/'host_candidate'/f.name)
 if (root/f.name).is_file():shutil.copyfile(f,root/f.name)
t.write(str(place),encoding='utf-8',xml_declaration=False)
check=index(E.parse(str(place),E.XMLParser(huge_tree=True)))
assert all(hashlib.sha256(check[k].findtext('Properties/ProtectedString[@name="Source"]').encode()).hexdigest()==v for k,v in sources.items())
assert len(list(place.parent.glob('*.rbxlx')))==1
assert len([x for x in check.values() if x.get('class') in ['LocalScript','ModuleScript','Script']])==len(sources)
manifest=root/'MANIFEST_UNIFIED.json'
old=json.loads(manifest.read_text())
paths={k for k in old['launch_sha256'] if not k.endswith('.rbxlx')}|{place.name,'hearth.py','TEST_HEARTH.py','TEST_LOCAL_293.py','TEST_RETURN_293.py','REBUILD_293.py','RETURN_WORLD.py','creator_digest.py','TEST_REACHES_293.py','TEST_COUNCIL_293.py','local_checkpoint.py'}
paths.update(f.relative_to(root).as_posix() for f in source.rglob('*.luau'))
def sha(path):
 if path.name=='START_HEELKAWN.bat' and not path.exists() and root.name=='Game':path=root.parent/path.name
 return hashlib.sha256(path.read_bytes()).hexdigest()
info=dict(correspondence=293,canonical_place=place.name,normal_launcher='START_HEELKAWN.bat',native_verified=False,source_sha256=sources,launch_sha256={k:sha(root/k) for k in sorted(paths)},candidate_sha256=sha(place),bridge_disabled=False,prior_manifest='MANIFEST_292.json')
manifest.write_text(json.dumps(info,indent=2))
print('PASS',len(sources),'embedded scripts identical, one place, source and runtime hashes')
