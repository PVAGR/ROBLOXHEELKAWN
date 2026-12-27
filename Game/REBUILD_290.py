"""Rebuild merged place from original HK289 and First Light ZIPs and this source tree. Offline.
Usage: python REBUILD_290.py HK289.zip FIRST_LIGHT.zip
"""
from pathlib import Path
from lxml import etree as E
import zipfile,hashlib,copy,json,sys
P=Path(__file__).resolve().parent; M=json.loads((P/'MANIFEST_UNIFIED.json').read_text()); sha=lambda b:hashlib.sha256(b).hexdigest()
def items(t):
 d={}
 for el in t.iter('Item'):
  n=[];q=el
  while q is not None and q.tag=='Item':n.append(q.findtext('Properties/string[@name="Name"]') or q.get('class'));q=q.getparent()
  d['/'.join(reversed(n))]=el
 return d
with zipfile.ZipFile(sys.argv[1]) as a,zipfile.ZipFile(sys.argv[2]) as b:
 assert sha(Path(sys.argv[1]).read_bytes())==M['input_archive_sha256'] and sha(Path(sys.argv[2]).read_bytes())==M['first_light_archive_sha256']
 t=E.fromstring(a.read('HeelKawn_289_Qwen_Preview.rbxlx')); donor=E.fromstring(b.read('HeelKawn_286_FirstLight.rbxlx'))
 d=items(t); f=items(donor)
 for k in M['source_sha256']:
  if k not in d:d[k.rsplit('/',1)[0]].append(copy.deepcopy(f[k]));d=items(t)
  text=(P/'Complete_Embedded_Source'/(k+'.luau')).read_text();assert sha(text.encode())==M['source_sha256'][k];d[k].find('Properties/ProtectedString[@name="Source"]').text=E.CDATA(text)
 d['ServerStorage'].append(copy.deepcopy(f['ServerStorage/HK286Terrain']))
 t.find('Item[@class="Workspace"]/Properties/int[@name="StreamingTargetRadius"]').text='768'
 output=P/'REBUILT_290.rbxlx';E.ElementTree(t).write(str(output),encoding='utf-8',xml_declaration=False)
 # Serialization may differ in CDATA on unchanged scripts; exact source and world shape preserved.
 v=items(E.parse(str(output)).getroot());assert all(sha(v[k].findtext('Properties/ProtectedString[@name="Source"]').encode())==h for k,h in M['source_sha256'].items());print(output)
