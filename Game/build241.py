from pathlib import Path
from lxml import etree as E
import hashlib,json,difflib,sys
P=Path(__file__).resolve().parent
base=Path(sys.argv[1]) if len(sys.argv)>1 else P/'HeelKawn_240_Village_Board.rbxlx'
out=P/'HeelKawn_241_Connected.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();names=[]
  while x is not None and x.tag=='Item':names.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(names));assert k not in d;d[k]=s
 return d
t=E.parse(str(base));m=scripts(t);assert len(m)==46
old={k:v.text or '' for k,v in m.items()};changed={}
for name in ('GenesisBrain','CreatorBoard'):
 k='ServerStorage/HeelKawn/'+name;changed[k]=(P/(name+'.luau')).read_text();m[k].text=E.CDATA(changed[k])
prop=t.xpath('//Item[@class="HttpService"]/Properties/bool[@name="HttpEnabled"]');assert len(prop)==1 and prop[0].text=='false';prop[0].text='true'
t.write(str(out),encoding='utf-8',xml_declaration=False)
v=E.parse(str(out));new={k:s.text or '' for k,s in scripts(v).items()};assert set(new)==set(old);assert set(k for k in new if new[k]!=old[k])==set(changed)
# All non-source content must be preserved except the single HTTP property.
original=E.parse(str(base));expected=E.parse(str(out));
for q in (original,expected):
 for item in scripts(q).values():item.text='SOURCE'
 q.xpath('//Item[@class="HttpService"]/Properties/bool[@name="HttpEnabled"]')[0].text='NORMALIZED'
assert E.tostring(original,method='c14n')==E.tostring(expected,method='c14n')
for k,s in new.items():
 f=P/'Complete_Embedded_Source'/(k+'.luau');f.parent.mkdir(parents=True,exist_ok=True);f.write_text(s)
patch=[]
for k in changed:patch.extend(difflib.unified_diff(old[k].splitlines(True),new[k].splitlines(True),fromfile='240/'+k,tofile='241/'+k))
patch.extend(difflib.unified_diff((P/'model_bridge_240.original.py').read_text().splitlines(True),(P/'model_bridge.py').read_text().splitlines(True),fromfile='240/model_bridge.py',tofile='241/model_bridge.py'))
(P/'CHANGES_241.patch').write_text(''.join(patch)+'\n# HttpService.HttpEnabled: false -> true\n')
(P/'MANIFEST_241.json').write_text(json.dumps({'base_sha256':sha(base.read_bytes()),'candidate_sha256':sha(out.read_bytes()),'changed_scripts':list(changed),'unchanged_scripts':44,'http_enabled':True,'source_sha256':{k:sha(s.encode()) for k,s in new.items()}},indent=2))
