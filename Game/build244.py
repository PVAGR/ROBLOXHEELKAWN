from pathlib import Path
from lxml import etree as E
import hashlib,json,difflib,sys,zipfile
P=Path(__file__).resolve().parent
basezip=Path(sys.argv[1]) if len(sys.argv)>1 else P.parent/'GPT_HEELKAWN_243_IMPLEMENTATION.zip'
base_name='HeelKawn_243_Resident_Inference.rbxlx';out=P/'HeelKawn_244_Village_Deliberation.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();names=[]
  while x is not None and x.tag=='Item':names.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(names));assert k not in d;d[k]=s
 return d
with zipfile.ZipFile(basezip) as z:
 data=z.read(base_name);previous=json.loads(z.read('MANIFEST_243.json'))
 assert sha(data)==previous['candidate_sha256']
 t=E.fromstring(data);m=scripts(t);old={k:v.text or '' for k,v in m.items()};assert len(old)==46
 targets={'ServerScriptService/HeelKawnWorld':P/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau','ServerStorage/HeelKawn/Construction':P/'Complete_Embedded_Source/ServerStorage/HeelKawn/Construction.luau','ServerStorage/HeelKawn/Config':P/'Complete_Embedded_Source/ServerStorage/HeelKawn/Config.luau','ServerStorage/HeelKawn/CreatorBoard':P/'CreatorBoard.luau','ServerStorage/HeelKawn/GenesisBrain':P/'GenesisBrain.luau','StarterPlayer/StarterPlayerScripts/CreatorBoardUI':P/'CreatorBoardUI.luau'}
 for k,f in targets.items():m[k].text=E.CDATA(f.read_text())
 E.ElementTree(t).write(str(out),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(out));new={k:s.text or '' for k,s in scripts(v).items()};assert set(new)==set(old);assert {k for k in new if new[k]!=old[k]}==set(targets)
 a=E.fromstring(data)
 for q in (a,v):
  for item in scripts(q).values():item.text='SOURCE'
 assert E.tostring(a,method='c14n')==E.tostring(v,method='c14n')
 patch=[]
 for k in targets:patch.extend(difflib.unified_diff(old[k].splitlines(True),new[k].splitlines(True),fromfile='243/'+k,tofile='244/'+k))
 for k in ('model_bridge.py','launch_heelkawn.py'):
  patch.extend(difflib.unified_diff(z.read(k).decode().splitlines(True),(P/k).read_text().splitlines(True),fromfile='243/'+k,tofile='244/'+k))
 for k,s in new.items():
  f=P/'Complete_Embedded_Source'/(k+'.luau');f.parent.mkdir(parents=True,exist_ok=True);f.write_text(s)
 (P/'CHANGES_244.patch').write_text(''.join(patch))
 (P/'MANIFEST_244.json').write_text(json.dumps({'base_sha256':sha(data),'candidate_sha256':sha(out.read_bytes()),'changed_scripts':list(targets),'unchanged_scripts':46-len(targets),'source_sha256':{k:sha(s.encode()) for k,s in new.items()}},indent=2))
print('verified XML round trip, six scripts changed, forty unchanged')
