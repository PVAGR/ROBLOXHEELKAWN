from pathlib import Path
from lxml import etree as E
import hashlib,zipfile,json,sys,difflib
P=Path(__file__).resolve().parent;BASE=Path(sys.argv[1]);OLD='HeelKawn_272_Controlled_Recovery.rbxlx';NEW='HeelKawn_273_Continuous_Play.rbxlx'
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
 m=json.loads(z.read('MANIFEST_272.json'));raw=z.read(OLD);assert sha(raw)==m['candidate_sha256']
 a=E.fromstring(raw);src=scripts(a);old={k:v.text or '' for k,v in src.items()};assert len(old)==46
 assert all(z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s and sha(s.encode())==m['source_sha256'][k] for k,s in old.items())
 new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in src}
 changed={k for k in old if old[k]!=new[k]};assert changed=={'ServerScriptService/HeelKawnWorld','ServerStorage/HeelKawn/Config'},changed
 for k in changed:src[k].text=E.CDATA(new[k])
 E.ElementTree(a).write(str(P/NEW),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(P/NEW));assert {k:s.text or '' for k,s in scripts(v).items()}==new
 original=E.fromstring(raw)
 for q in (original,v):
  for s in scripts(q).values():s.text='SOURCE'
 assert E.tostring(original,method='c14n')==E.tostring(v,method='c14n'),'Non-source XML was changed'
 g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items())
 files=['Complete_Embedded_Source/'+k+'.luau' for k in sorted(changed)]+['model_bridge.py','verify_release.py','controlled_launch.py','upgrade273.py','build273.py','test273.py','package273.py']
 patch=[]
 for f in files:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_text().splitlines(True),fromfile='HK272/'+f if prior else '/dev/null',tofile='HK273/'+f))
 (P/'CHANGES_273.patch').write_text(''.join(patch))
 launch={k:sha((P/k).read_bytes()) for k in m['launch_sha256'] if k!=OLD};launch[NEW]=sha((P/NEW).read_bytes())
 for k in ('test273.py','upgrade273.py','build273.py','package273.py'):launch[k]=sha((P/k).read_bytes())
 info={**m,'destination':'Creator: continuous local Studio play candidate','correspondence':'273','input_archive_sha256':sha(BASE.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/NEW).read_bytes()),'changed_scripts':sorted(changed),'unchanged_scripts':46-len(changed),'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'bridge_build':273,'native_verified':False,'selected_integration_tests':67,'new_tests':8,'inherited_integration_tests':59,'reference_ledger_tests':0,'reference_durable_tests':0,'launch_sha256':launch,'active_features':['Continuous local Studio simulation without fixed duration, direct batch launch without prompt, separate Roblox Player allowed, CPU-isolated original Qwen, inherited construction/storage/hearth/social systems, terrain revision 7 without migration.'],'not_integrated':['Native long-session stability and simultaneous Roblox sessions unverified; terrain edits, quarrying, path painting, distant terrain migration, celestial scenery, duplication, visual weather, accelerated simulation and live saves remain disabled as in HK272. No crash immunity or unlimited progress guarantee.']}
 for f in ('MANIFEST_273.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 print('PASS: 2 changed and 44 unchanged embedded scripts; 161 Genesis files; non-source XML identical including terrain.')
