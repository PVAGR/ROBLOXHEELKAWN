from pathlib import Path
from lxml import etree as E
import hashlib,zipfile,json,sys,difflib,base64,struct
P=Path(__file__).resolve().parent
BASE=Path(sys.argv[1]);OLD='DO_NOT_OPEN_HK269_STABILITY_DIAGNOSTIC.rbxlx';NEW='HeelKawn_272_Controlled_Recovery.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();n=[]
  while x is not None and x.tag=='Item':n.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(n));assert k not in d;d[k]=s
 return d
with zipfile.ZipFile(BASE) as z:
 assert z.testzip() is None
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 m=json.loads(z.read('MANIFEST_271.json'));raw=z.read(OLD);assert sha(raw)==m['candidate_sha256']
 a=E.fromstring(raw);src=scripts(a);old={k:v.text or '' for k,v in src.items()};assert len(old)==46
 assert all(z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s and sha(s.encode())==m['source_sha256'][k] for k,s in old.items())
 new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in src}
 changed={k for k in old if old[k]!=new[k]};assert changed=={'ServerScriptService/HeelKawnWorld','ServerStorage/HeelKawn/Config','ServerStorage/HeelKawn/GenesisBrain'},changed
 for k in changed:src[k].text=E.CDATA(new[k])
 E.ElementTree(a).write(str(P/NEW),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(P/NEW));assert {k:s.text or '' for k,s in scripts(v).items()}==new
 # Confirm the saved terrain metadata using the exact serialized double fields.
 terrain=v.xpath('//Item[@class="Terrain"]/Properties/BinaryString[@name="AttributesSerialize"]')[0]
 data=base64.b64decode(terrain.text);i=4;attrs={}
 for _ in range(struct.unpack_from('<I',data,0)[0]):
  n=struct.unpack_from('<I',data,i)[0];i+=4;k=data[i:i+n].decode();i+=n;assert data[i]==6;i+=1;attrs[k]=struct.unpack_from('<d',data,i)[0];i+=8
 assert attrs=={'HeelKawnSeed':4401.0,'HeelKawnTerrainRev':7.0},attrs
 original=E.fromstring(raw)
 for q in (original,v):
  for s in scripts(q).values():s.text='SOURCE'
 assert E.tostring(original,method='c14n')==E.tostring(v,method='c14n'),'Non-source XML was changed'
 g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items())
 files=['Complete_Embedded_Source/'+k+'.luau' for k in sorted(changed)]+['model_bridge.py','launch_heelkawn.py','verify_release.py','START_HEELKAWN.bat','controlled_launch.py','upgrade272.py','build272.py','test272.py']
 patch=[]
 for f in files:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_text().splitlines(True),fromfile='HK271/'+f if prior else '/dev/null',tofile='HK272/'+f))
 (P/'CHANGES_272.patch').write_text(''.join(patch))
 launch={k:sha((P/k).read_bytes()) for k in m['launch_sha256'] if k!=OLD};launch[NEW]=sha((P/NEW).read_bytes())
 for k in ('controlled_launch.py','test272.py','upgrade272.py','build272.py'):launch[k]=sha((P/k).read_bytes())
 info={**m,'destination':'Creator: controlled recovery candidate, local Studio only','correspondence':'272','input_archive_sha256':sha(BASE.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/NEW).read_bytes()),'changed_scripts':sorted(changed),'unchanged_scripts':46-len(changed),'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'bridge_build':272,'bridge_disabled':False,'exact_decision_default':True,'native_verified':False,'selected_integration_tests':65,'new_tests':10,'inherited_integration_tests':55,'reference_ledger_tests':0,'reference_durable_tests':0,'launch_sha256':launch,'active_features':['Controlled local Studio simulation, CPU-isolated original Qwen with one inference at a time, inherited construction and personal storage, local hearth and social systems, historical terrain revision 7 without migration; 600s simulation cap.'],'not_integrated':['Native GPU stability and actual CPU residency unverified; terrain edits, quarrying, path painting, distant terrain migration, celestial scenery, duplication, visual weather, accelerated simulation and live saves disabled in recovery profile. No permanent crash guarantee.'],'cpu_policy':'HK271 dedicated port, exact pinned existing Qwen 3.5 9B, zero reported VRAM guard; native qualification pending','terrain_metadata':attrs}
 for f in ('MANIFEST_272.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 print('PASS: 3 changed and 43 unchanged scripts; 161 Genesis files; revision 7/seed 4401 unchanged; non-source XML identical')
