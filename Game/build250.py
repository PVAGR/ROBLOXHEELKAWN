from pathlib import Path
from lxml import etree as E
import hashlib,json,difflib,zipfile,sys
P=Path(__file__).resolve().parent
BASE=Path(sys.argv[1]) if len(sys.argv)>1 else P.parent/'GPT_HEELKAWN_249_IMPLEMENTATION.zip'
OLD='HeelKawn_249_Compact_Reader.rbxlx';NEW='HeelKawn_250_Evidence_Integration.rbxlx';KEYS={'StarterPlayer/StarterPlayerScripts/CreatorBoardUI','ServerScriptService/HeelKawnWorld','ServerStorage/HeelKawn/Construction'}
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();n=[]
  while x is not None and x.tag=='Item':n.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(n));assert k not in d;d[k]=s
 return d
with zipfile.ZipFile(BASE) as z:
 data=z.read(OLD);prior=json.loads(z.read('MANIFEST_249.json'));assert sha(data)==prior['candidate_sha256'];t=E.fromstring(data);m=scripts(t);old={k:v.text or '' for k,v in m.items()};assert len(old)==46
 for k in KEYS:
  src='Complete_Embedded_Source/'+k+'.luau';assert old[k]==z.read(src).decode();m[k].text=E.CDATA((P/src).read_text())
 E.ElementTree(t).write(str(P/NEW),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(P/NEW));new={k:s.text or '' for k,s in scripts(v).items()};assert set(new)==set(old);assert {k for k in new if new[k]!=old[k]}==KEYS
 a=E.fromstring(data)
 for q in (a,v):
  for item in scripts(q).values():item.text='SOURCE'
 assert E.tostring(a,method='c14n')==E.tostring(v,method='c14n')
 launcher=z.read('launch_heelkawn.py').decode();assert launcher.count(OLD)==1;updated=launcher.replace(OLD,NEW).replace('HeelKawn_249_HTTPS_PRIVATE.rbxlx','HeelKawn_250_HTTPS_PRIVATE.rbxlx');(P/'launch_heelkawn.py').write_text(updated)
 patch=''.join(''.join(difflib.unified_diff(old[k].splitlines(True),new[k].splitlines(True),fromfile='249/'+k,tofile='250/'+k)) for k in sorted(KEYS))+''.join(difflib.unified_diff(launcher.splitlines(True),updated.splitlines(True),fromfile='249/launch_heelkawn.py',tofile='250/launch_heelkawn.py'));(P/'CHANGES_250.patch').write_text(patch)
 manifest={'base_sha256':sha(data),'candidate_sha256':sha((P/NEW).read_bytes()),'changed_scripts':sorted(KEYS),'unchanged_scripts':43,'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'wire_protocol':242,'simulation_build':'HK250-evidence-integration','reader_revision':'HK250-evidence-reader','bridge_build':248};(P/'MANIFEST_250.json').write_text(json.dumps(manifest,indent=2))
print('PASS: 46 scripts; 3 changed, 43 identical; non-source XML identical.')
