from pathlib import Path
from lxml import etree as E
import hashlib,json,difflib,sys
P=Path(__file__).resolve().parent
base=Path(sys.argv[1]) if len(sys.argv)>1 else P/'HeelKawn_242_Studio_Bridge.rbxlx'
out=P/'HeelKawn_243_Resident_Inference.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();names=[]
  while x is not None and x.tag=='Item':names.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(names));assert k not in d;d[k]=s
 return d
t=E.parse(str(base));m=scripts(t);old={k:v.text or '' for k,v in m.items()};assert len(old)==46
key='ServerStorage/HeelKawn/GenesisBrain';world='ServerScriptService/HeelKawnWorld';newworld=old[world].replace('HK242-studio-bridge','HK243-resident-inference');assert newworld!=old[world]
for k,s in [(key,(P/'GenesisBrain.luau').read_text()),(world,newworld)]:m[k].text=E.CDATA(s)
t.write(str(out),encoding='utf-8',xml_declaration=False)
v=E.parse(str(out));new={k:s.text or '' for k,s in scripts(v).items()};assert set(new)==set(old);assert {k for k in new if new[k]!=old[k]}=={key,world}
for q in (t,v):
 for item in scripts(q).values():item.text='SOURCE'
a=E.parse(str(base));
for item in scripts(a).values():item.text='SOURCE'
assert E.tostring(a,method='c14n')==E.tostring(v,method='c14n')
for k,s in new.items():
 f=P/'Complete_Embedded_Source'/(k+'.luau');f.parent.mkdir(parents=True,exist_ok=True);f.write_text(s)
patch=[]
for k in (key,world):patch.extend(difflib.unified_diff(old[k].splitlines(True),new[k].splitlines(True),fromfile='242/'+k,tofile='243/'+k))
for k in ('model_bridge','launch_heelkawn'):
 patch.extend(difflib.unified_diff((P/(k+'_242.original.py')).read_text().splitlines(True),(P/(k+'.py')).read_text().splitlines(True),fromfile='242/'+k,tofile='243/'+k))
(P/'CHANGES_243.patch').write_text(''.join(patch))
(P/'MANIFEST_243.json').write_text(json.dumps({'base_sha256':sha(base.read_bytes()),'candidate_sha256':sha(out.read_bytes()),'changed_scripts':[key,world],'unchanged_scripts':44,'source_sha256':{k:sha(s.encode()) for k,s in new.items()}},indent=2))
