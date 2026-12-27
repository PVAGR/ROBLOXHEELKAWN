from pathlib import Path
from lxml import etree as E
import hashlib,json,difflib,sys,zipfile
P=Path(__file__).resolve().parent
basezip=Path(sys.argv[1]) if len(sys.argv)>1 else P/'Review/HK247_BASELINE.zip'
base_name='HeelKawn_247_Development_Insights.rbxlx';out=P/'HeelKawn_248_Stage1_Shadow.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();names=[]
  while x is not None and x.tag=='Item':names.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(names));assert k not in d;d[k]=s
 return d
with zipfile.ZipFile(basezip) as z:
 data=z.read(base_name);previous=json.loads(z.read('MANIFEST_247.json'));assert sha(data)==previous['candidate_sha256']
 t=E.fromstring(data);m=scripts(t);old={k:v.text or '' for k,v in m.items()};assert len(old)==46
 targets=['ServerScriptService/HeelKawnWorld','ServerStorage/HeelKawn/GenesisBrain','StarterPlayer/StarterPlayerScripts/HeelKawnInterface','StarterPlayer/StarterPlayerScripts/CreatorBoardUI']
 for k in targets:m[k].text=E.CDATA((P/'Complete_Embedded_Source'/(k+'.luau')).read_text())
 E.ElementTree(t).write(str(out),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(out));new={k:s.text or '' for k,s in scripts(v).items()};assert set(new)==set(old);assert {k for k in new if new[k]!=old[k]}==set(targets)
 a=E.fromstring(data)
 for q in (a,v):
  for item in scripts(q).values():item.text='SOURCE'
 assert E.tostring(a,method='c14n')==E.tostring(v,method='c14n')
 patch=[]
 for k in targets:patch.extend(difflib.unified_diff(old[k].splitlines(True),new[k].splitlines(True),fromfile='247/'+k,tofile='248/'+k))
 for k in ('model_bridge.py','launch_heelkawn.py'):
  patch.extend(difflib.unified_diff(z.read(k).decode().splitlines(True),(P/k).read_text().splitlines(True),fromfile='247/'+k,tofile='248/'+k))
 for k,s in new.items():
  f=P/'Complete_Embedded_Source'/(k+'.luau');assert f.read_text()==s
 (P/'CHANGES_248.patch').write_text(''.join(patch))
 manifest={'base_sha256':sha(data),'candidate_sha256':sha(out.read_bytes()),'changed_scripts':targets,'unchanged_scripts':46-len(targets),'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'wire_protocol':242,'stage':1}
 (P/'MANIFEST_248.json').write_text(json.dumps(manifest,indent=2));(P/'MANIFEST.json').write_text(json.dumps(manifest,indent=2))
print('verified XML round trip, four scripts changed, forty-two unchanged')
