"""Rebuild the self-contained Studio file from a verified HK285 base ZIP and this tree.
Usage: python Engineering/Build/build.py PATH_TO_HK285.zip
Requires Python 3.10+ and lxml. Run in an extracted working copy.
"""
import hashlib,sys,uuid,zipfile,json,difflib
from pathlib import Path
from lxml import etree as ET
E=Path(__file__).resolve().parents[1]
OUT=E.parent/'HeelKawn_286_FirstLight.rbxlx'
H='ServerStorage/HeelKawn/'
C='StarterPlayer/StarterPlayerScripts/'
def digest(b):return hashlib.sha256(b).hexdigest()
def names(tree):
 d={}
 for p in tree.iter('Item'):
  if p.get('class') not in ('ServerStorage','StarterPlayerScripts','Folder','ModuleScript','LocalScript','Script','StringValue','HttpService'):continue
  n=[];q=p
  while q is not None and q.tag=='Item':
   n.append(q.findtext('Properties/string[@name="Name"]') or q.get('class'));q=q.getparent()
  path='/'.join(reversed(n))
  if p.get('class') in ('ModuleScript','LocalScript','Script'):assert path not in d,path
  d[path]=p
 return d
def sources(nodes):
 return {k:v.find('Properties/ProtectedString[@name="Source"]') for k,v in nodes.items() if v.get('class') in ('ModuleScript','LocalScript','Script')}
def add(parent,path,kind,body=None):
 key=uuid.uuid5(uuid.NAMESPACE_URL,'https://heelkawn.invalid/HK286/'+path)
 instance=ET.SubElement(parent,'Item',{'class':kind,'referent':'RBX'+key.hex.upper()})
 props=ET.SubElement(instance,'Properties')
 def prop(t,k,v):
  a=ET.SubElement(props,t,{'name':k});a.text=v
 prop('string','Name',path.split('/')[-1])
 if kind in ('ModuleScript','LocalScript'):
  prop('string','ScriptGuid','{'+str(key).upper()+'}')
  prop('ProtectedString','Source',ET.CDATA(body))
  if kind=='LocalScript':prop('bool','Disabled','false')
 if kind=='StringValue':prop('string','Value',body)
 return instance
def main(archive):
 base=digest(archive.read_bytes())
 assert base=='f8bbc4b14cef337e5b98e319c23afbe0a78f4f6112406632fbcdc3589badef09'
 with zipfile.ZipFile(archive) as z:
  assert z.testzip() is None and len(z.namelist())==len(set(z.namelist()))
  for row in z.read('SHA256SUMS.txt').decode().splitlines():
   h,n=row.split('  ',1);assert digest(z.read(n))==h,n
  raw=z.read('HeelKawn_285_Qualification.rbxlx')
  assert digest(raw)==json.loads(z.read('MANIFEST_285.json'))['candidate_sha256']
  tree=ET.fromstring(raw);nodes=names(tree);scripts=sources(nodes)
  old={k:t.text or '' for k,t in scripts.items()}
  assert len(old)==46 and all(z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s for k,s in old.items())
 new={p.relative_to(E/'Source').with_suffix('').as_posix():p.read_text(encoding='utf-8') for p in sorted((E/'Source').rglob('*.luau'))}
 extra=set(new)-set(old)
 assert not set(old)-set(new)
 assert extra=={H+k for k in ['TerrainStrips','WorkshopMemory','CloseApproach','VillageBook']}|{C+'FirstLight',C+'FieldBook'}
 changed=sorted(k for k in old if new[k]!=old[k])
 print('Updated',changed,'\nNew',sorted(extra))
 for k in changed:scripts[k].text=ET.CDATA(new[k])
 for k in sorted(extra):
  add(nodes[k.rsplit('/',1)[0]],k,'LocalScript' if k.startswith(C) else 'ModuleScript',new[k])
 key='ServerStorage/HK286Terrain'
 assert key not in nodes
 folder=add(nodes['ServerStorage'],key,'Folder')
 data=json.loads((E/'Terrain/stats.json').read_bytes())
 for k,n,rawlen,enc,h in data['pages']:
  b=(E/'Terrain'/(k+'.txt')).read_bytes()
  assert len(b)==enc and digest(b)==h
  add(folder,key+'/'+k,'StringValue',b.decode('ascii'))
 switch='Properties/bool[@name="HttpEnabled"]'
 assert nodes['HttpService'].findtext(switch)=='true'
 nodes['HttpService'].find(switch).text='false'
 radius='Item[@class="Workspace"]/Properties/int[@name="StreamingTargetRadius"]'
 assert tree.findtext(radius)=='1536'
 tree.find(radius).text='768' 
 ET.ElementTree(tree).write(str(OUT),encoding='utf-8',xml_declaration=False)
 check=ET.parse(str(OUT)).getroot();v=names(check)
 assert {k:a.text or '' for k,a in sources(v).items()}==new
 refs=list(check.iter('Item'));assert len(refs)==len(set(i.get('referent') for i in refs))
 assert len(v[key].findall('Item'))==len(data['pages'])==151
 for k,n,rawlen,enc,h in data['pages']:
  assert digest(v[key+'/'+k].findtext('Properties/string[@name="Value"]').encode())==h
 assert v['HttpService'].findtext(switch)=='false'
 for k in [*extra,key]:v[k].getparent().remove(v[k])
 v['HttpService'].find(switch).text='true'
 assert check.findtext(radius)=='768'
 check.find(radius).text='1536'
 orig=ET.fromstring(raw)
 for q in [orig,check]:
  for t in sources(names(q)).values():t.text='SOURCE'
 assert ET.tostring(orig,method='c14n')==ET.tostring(check,method='c14n')
 print('PASS XML round trip. Original world preserved after accounting for source edits, added scripts, server cache, 768-stud streaming target and HTTP off.',len(refs),'unique instance references.')
 patch=[]
 for k in sorted(set(changed)|extra):
  f='Complete_Embedded_Source/'+k+'.luau'
  patch.extend(difflib.unified_diff(old.get(k,'').splitlines(True),new[k].splitlines(True),fromfile='a/'+f if k in old else '/dev/null',tofile='b/'+f))
 (E/'Source_changes.patch').write_bytes(''.join(patch).encode())
 record=dict(build='HK286 First Light',place=OUT.name,place_sha256=digest(OUT.read_bytes()),original_archive_sha256=base,original_place_sha256=digest(raw),instance_count=len(refs),changed_scripts=changed,new_scripts=sorted(extra),unchanged_scripts=len(old)-len(changed),source_sha256={k:digest(b.encode()) for k,b in new.items()},http=False,streaming_target=768,studio_session_only=True,studio_tested=False,terrain_cache_pages=len(data['pages']))
 (E/'manifest.json').write_bytes((json.dumps(record,indent=2)+'\n').encode())
 print(OUT.name,OUT.stat().st_size,'bytes',record['place_sha256'])
if __name__=='__main__':main(Path(sys.argv[1]))
