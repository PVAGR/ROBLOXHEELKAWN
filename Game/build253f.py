"""Build an isolated integration candidate from the pinned, unmodified HK253 archive."""
from pathlib import Path
from lxml import etree as E
import zipfile,hashlib,json,difflib,sys,shutil
P=Path(__file__).resolve().parent
BASE=Path(sys.argv[1]) if len(sys.argv)>1 else P.parent/'GPT_HEELKAWN_253_IMPLEMENTATION.zip'
OLD='HeelKawn_253_Personal_Storage.rbxlx';NEW='HeelKawn_254_Project_Evidence_Candidate.rbxlx'
keys={'ServerScriptService/HeelKawnWorld':'HeelKawnWorld.luau','ServerStorage/HeelKawn/CreatorBoard':'CreatorBoard.luau'}
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();n=[]
  while x is not None and x.tag=='Item':n.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(n));assert k not in d;d[k]=s
 return d
with zipfile.ZipFile(BASE) as z:
 data=z.read(OLD);manifest=json.loads(z.read('MANIFEST_253.json'));assert sha(data)==manifest['candidate_sha256'];tree=E.fromstring(data);m=scripts(tree);old={k:v.text or '' for k,v in m.items()};assert len(old)==46
 assert all(sha(v.encode())==manifest['source_sha256'][k] for k,v in old.items())
 for k,f in keys.items():
  content=(P/'host_candidate'/f).read_text();m[k].text=E.CDATA(content)
  (P/'Complete_Embedded_Source'/(k+'.luau')).write_text(content)
  if f=='CreatorBoard.luau':(P/f).write_text(content)
 E.ElementTree(tree).write(str(P/NEW),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(P/NEW));new={k:s.text or '' for k,s in scripts(v).items()};assert set(new)==set(old);assert {k for k in new if new[k]!=old[k]}==set(keys)
 for k,s in new.items():assert (P/'Complete_Embedded_Source'/(k+'.luau')).read_text()==s
 a=E.fromstring(data)
 for q in (a,v):
  for item in scripts(q).values():item.text='SOURCE'
 assert E.tostring(a,method='c14n')==E.tostring(v,method='c14n')
 patches=[]
 for k in sorted(keys):patches.extend(difflib.unified_diff(old[k].splitlines(True),new[k].splitlines(True),fromfile='HK253/'+k,tofile='HK253F/'+k))
 for f in ('model_bridge.py','launch_heelkawn.py'):
  patches.extend(difflib.unified_diff(z.read(f).decode().splitlines(True),(P/f).read_text().splitlines(True),fromfile='HK253/'+f,tofile='HK253F/'+f))
 patches.extend(difflib.unified_diff([], (P/'project_reasoning.py').read_text().splitlines(True),fromfile='/dev/null',tofile='HK253F/project_reasoning.py'))
 (P/'CHANGES_253F.patch').write_text(''.join(patches))
 g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items())
 preserved={k:h for k,h in json.loads(z.read('PRESERVED_INTELLIGENCE_250.json')).items() if k.startswith('Genesis_Source/')};assert all(sha((P/k).read_bytes())==h for k,h in preserved.items())
 info={'input_archive_sha256':sha(BASE.read_bytes()),'base_sha256':sha(data),'candidate_sha256':sha((P/NEW).read_bytes()),'changed_scripts':sorted(keys),'unchanged_scripts':44,'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'wire_protocol':242,'bridge_build':254,'exact_decision_default':True,'native_verified':False,'status':'joint candidate, not official embodiment release','genesis_files_verified':len(g)}
 (P/'MANIFEST_253F.json').write_text(json.dumps(info,indent=2));(P/'MANIFEST.json').write_text(json.dumps(info,indent=2))
print('PASS: pinned HK253; 46 scripts, 2 changed, 44 unchanged; non-source XML equivalent; 161 Genesis source hashes match.')
