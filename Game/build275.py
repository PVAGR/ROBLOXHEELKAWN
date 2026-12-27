"""Rebuild from verified HK274 place and patched full source; package exact manifest."""
from pathlib import Path
from lxml import etree as E
import hashlib, zipfile, json, sys, difflib
P=Path(__file__).resolve().parent;BASE=Path(sys.argv[1]);OUT=Path(sys.argv[2]);OLD='HeelKawn_274_Restored_World.rbxlx';NEW='HeelKawn_275_Rest_Stability.rbxlx'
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
 m=json.loads(z.read('MANIFEST_274.json'));raw=z.read(OLD);assert sha(raw)==m['candidate_sha256']
 a=E.fromstring(raw);src=scripts(a);old={k:v.text or '' for k,v in src.items()};assert len(old)==46
 assert all(z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s and sha(s.encode())==m['source_sha256'][k] for k,s in old.items())
 new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in src};changed={k for k in old if old[k]!=new[k]};assert changed=={'ServerScriptService/HeelKawnWorld'},changed
 for k in new:src[k].text=E.CDATA(new[k])
 E.ElementTree(a).write(str(P/NEW),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(P/NEW));assert {k:s.text or '' for k,s in scripts(v).items()}==new
 original=E.fromstring(raw)
 for q in (original,v):
  for s in scripts(q).values():s.text='SOURCE'
 assert E.tostring(original,method='c14n')==E.tostring(v,method='c14n'),'Unexpected non-source changes'
 g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items())
 assert all(new[k]==old[k] for k in ('ServerStorage/HeelKawn/WorldGeo','ServerStorage/HeelKawn/Celestial','ServerStorage/HeelKawn/GenesisBrain'))
 files=['Complete_Embedded_Source/'+k+'.luau' for k in sorted(changed)]+['model_bridge.py','launch_heelkawn.py','verify_release.py','START_HEELKAWN_HTTPS.bat','build275.py','test275.py']
 patch=[]
 for f in files:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_text().splitlines(True),fromfile='HK274/'+f if prior else '/dev/null',tofile='HK275/'+f))
 (P/'CHANGES_275.patch').write_text(''.join(patch))
 launch={k:sha((P/k).read_bytes()) for k in m['launch_sha256'] if k!=OLD};launch[NEW]=sha((P/NEW).read_bytes())
 for k in ('test275.py','build275.py'):launch[k]=sha((P/k).read_bytes())
 info={**m,'destination':'Creator: HK275 full world rest and stability candidate','correspondence':'275','input_archive_sha256':sha(BASE.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/NEW).read_bytes()),'changed_scripts':sorted(changed),'unchanged_scripts':46-len(changed),'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'bridge_build':275,'native_verified':False,'selected_integration_tests':360,'new_tests':14,'inherited_integration_tests':346,'reference_ledger_tests':31,'reference_durable_tests':25,'launch_sha256':launch,'active_features':['HK274 full restored geography and celestial lifecycle; grounded standing and sitting rest; wider resource searches and private-yard chest fallback; paced terrain writes; mixed CPU/GPU inference, ordinary one-click start, no fixed session time.'],'not_integrated':['Native stability, visual sitting, construction speed and actual Qwen accuracy unverified; historical failures unresolved; no durable physical persistence or native model/GPU benchmark.']}
 for f in ('MANIFEST_275.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 msg='PASS: one embedded world script changed, 45 unchanged; all original HK274 non-source XML and terrain preserved; all 161 Genesis originals verified.'
 (P/'BUILD_275_RESULTS.txt').write_text(msg+'\n');print(msg)
 names={n for n in z.namelist() if not n.endswith('/') and n not in (OLD,'SHA256SUMS.txt')}
 names.update([NEW,'CHANGES_275.patch','MANIFEST_275.json','BUILD_275_RESULTS.txt','START_HERE_275.md','FAMILY_HANDOFF_275.md','OFFICIAL_CORRESPONDENCE_275.md','VERIFICATION_275.md','NATIVE_275_CHECK.md','TEST_275_NEW.txt','TEST_275_REGRESSION.txt','TEST_275_WORLD_REGRESSION.txt','TEST_275_REFERENCE.txt','test275.py','build275.py'])
 (P/'SHA256SUMS.txt').write_text(''.join(f'{sha((P/n).read_bytes())}  {n}\n' for n in sorted(names)));names.add('SHA256SUMS.txt')
 with zipfile.ZipFile(OUT,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as o:
  for n in sorted(names):o.write(P/n,n)
with zipfile.ZipFile(OUT) as z:
 assert z.testzip() is None and set(z.namelist())==names
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 assert all(sha(z.read(n))==h for n,h in info['launch_sha256'].items());assert [n for n in z.namelist() if n.endswith('.rbxlx')]==[NEW]
 print(f'PASS: {OUT.name}, {len(names)} entries, {len(names)-1} SHA-256 checks, {OUT.stat().st_size:,} bytes')
