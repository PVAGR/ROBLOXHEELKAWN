from pathlib import Path
from lxml import etree as E
import hashlib,json,difflib,zipfile,sys
P=Path(__file__).resolve().parent
BASE=Path(sys.argv[1]) if len(sys.argv)>1 else P.parent/'GPT_HEELKAWN_248_IMPLEMENTATION.zip'
OLD='HeelKawn_248_Stage1_Shadow.rbxlx';NEW='HeelKawn_249_Compact_Reader.rbxlx';KEY='StarterPlayer/StarterPlayerScripts/CreatorBoardUI';SRC='Complete_Embedded_Source/'+KEY+'.luau'
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();n=[]
  while x is not None and x.tag=='Item':n.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(n));assert k not in d;d[k]=s
 return d
with zipfile.ZipFile(BASE) as z:
 data=z.read(OLD);prior=json.loads(z.read('MANIFEST_248.json'));assert sha(data)==prior['candidate_sha256'];t=E.fromstring(data);m=scripts(t);old={k:v.text or '' for k,v in m.items()};assert len(old)==46
 ui=(P/'CreatorBoardUI.luau').read_text();assert old[KEY]==z.read(SRC).decode();m[KEY].text=E.CDATA(ui);E.ElementTree(t).write(str(P/NEW),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(P/NEW));new={k:s.text or '' for k,s in scripts(v).items()};assert set(new)==set(old);assert {k for k in new if new[k]!=old[k]}=={KEY}
 a=E.fromstring(data)
 for q in (a,v):
  for item in scripts(q).values():item.text='SOURCE'
 assert E.tostring(a,method='c14n')==E.tostring(v,method='c14n')
 launcher=z.read('launch_heelkawn.py').decode();assert launcher.count(OLD)==1;updated=launcher.replace(OLD,NEW).replace('HeelKawn_248_HTTPS_PRIVATE.rbxlx','HeelKawn_249_HTTPS_PRIVATE.rbxlx');(P/'launch_heelkawn.py').write_text(updated)
 patch=''.join(difflib.unified_diff(old[KEY].splitlines(True),ui.splitlines(True),fromfile='248/'+KEY,tofile='249/'+KEY))+''.join(difflib.unified_diff(launcher.splitlines(True),updated.splitlines(True),fromfile='248/launch_heelkawn.py',tofile='249/launch_heelkawn.py'));(P/'CHANGES_249.patch').write_text(patch)
 manifest={'base_sha256':sha(data),'candidate_sha256':sha((P/NEW).read_bytes()),'changed_scripts':[KEY],'unchanged_scripts':45,'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'wire_protocol':242,'simulation_build':'HK248-stage1-shadow','reader_revision':'HK249-compact-reader','bridge_build':248};(P/'MANIFEST_249.json').write_text(json.dumps(manifest,indent=2))
print('PASS: 46 scripts; exactly one client UI changed; 45 identical; non-source XML identical.')
