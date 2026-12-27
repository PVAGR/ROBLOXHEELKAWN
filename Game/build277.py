"""Build a held integrated world from the exact HK275 source place. Offline only."""
from pathlib import Path
from lxml import etree as E
import hashlib,zipfile,json,sys,difflib
P=Path(__file__).resolve().parent;BASE=Path(sys.argv[1]);OUT=Path(sys.argv[2]);OLD='HeelKawn_275_Rest_Stability.rbxlx';NEW='HeelKawn_277_Qualification.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();n=[]
  while x is not None and x.tag=='Item':n.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(n));assert k not in d;d[k]=s
 return d
with zipfile.ZipFile(BASE) as z:
 assert sha(BASE.read_bytes())=='0daea34776883374b721002d9755b4c7873610ec2659c63aac5de8188c8e1ad4'
 assert z.testzip() is None
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 m=json.loads(z.read('MANIFEST_275.json'));raw=z.read(OLD);assert sha(raw)==m['candidate_sha256']
 a=E.fromstring(raw);src=scripts(a);old={k:v.text or '' for k,v in src.items()};assert len(old)==46
 assert all(z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s and sha(s.encode())==m['source_sha256'][k] for k,s in old.items())
 new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in src};changed={k for k in old if old[k]!=new[k]};assert changed=={'ServerScriptService/HeelKawnWorld','ServerStorage/HeelKawn/GenesisBrain','ServerStorage/HeelKawn/CreatorBoard','StarterPlayer/StarterPlayerScripts/CreatorBoardUI'},changed
 assert 'version = "HK277-joint-regression-qualification"' in new['ServerScriptService/HeelKawnWorld']
 for k in new:src[k].text=E.CDATA(new[k])
 E.ElementTree(a).write(str(P/NEW),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(P/NEW));assert {k:s.text or '' for k,s in scripts(v).items()}==new
 original=E.fromstring(raw)
 for q in (original,v):
  for s in scripts(q).values():s.text='SOURCE'
 assert E.tostring(original,method='c14n')==E.tostring(v,method='c14n'),'Unexpected non-source changes'
 g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items())
 assert all(new[k]==old[k] for k in ('ServerStorage/HeelKawn/WorldGeo','ServerStorage/HeelKawn/Celestial'))
 mirrors={'host_candidate/HeelKawnWorld.luau':'ServerScriptService/HeelKawnWorld','host_candidate/CreatorBoard.luau':'ServerStorage/HeelKawn/CreatorBoard','CreatorBoard.luau':'ServerStorage/HeelKawn/CreatorBoard','GenesisBrain.luau':'ServerStorage/HeelKawn/GenesisBrain','CreatorBoardUI.luau':'StarterPlayer/StarterPlayerScripts/CreatorBoardUI'}
 assert all((P/k).read_text()==new[v] for k,v in mirrors.items())
 files=['Complete_Embedded_Source/'+k+'.luau' for k in sorted(changed)]+list(mirrors)+['model_bridge.py','experience_context.py','launch_heelkawn.py','verify_release.py','START_HEELKAWN_HTTPS.bat','test254.py','test264.py','test276.py','test277.py','prepare_native_277.py','build277.py']
 patch=[]
 for f in files:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_text().splitlines(True),fromfile='HK275/'+f if prior else '/dev/null',tofile='HK277/'+f))
 (P/'CHANGES_277.patch').write_text(''.join(patch))
 launch={k:sha((P/k).read_bytes()) for k in m['launch_sha256'] if k!=OLD};launch[NEW]=sha((P/NEW).read_bytes())
 for k in ('test276.py','test277.py','prepare_native_277.py','build277.py',*mirrors):launch[k]=sha((P/k).read_bytes())
 info={**m,'destination':'Creator: development qualification hold; DO NOT PLAY','correspondence':'277','input_archive_sha256':sha(BASE.read_bytes()),'intelligence_response_sha256':'670990a1ce16f247d2dd893577d9eedcd655170ed8feb11928fb9cc866dbc3ab','base_sha256':sha(raw),'candidate_sha256':sha((P/NEW).read_bytes()),'changed_scripts':sorted(changed),'unchanged_scripts':46-len(changed),'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'bridge_build':277,'native_verified':False,'release_hold':True,'bridge_disabled':False,'cpu_policy':'HK275 mixed 12 GPU layers retained; development-only CPU comparison optional; ordinary launch held','selected_integration_tests':391,'new_tests':32,'inherited_integration_tests':359,'reference_ledger_tests':31,'reference_durable_tests':25,'native_report_audit_tests':7,'launch_sha256':launch,'active_features':['Full restored geography, all HK275 physical systems preserved; HK276 material-state reconciliation, inference arbitration/hold and terrain telemetry; HK277 human-readable material status, scope guard and development A/B preparation. Ordinary launch blocked pending native qualification.'],'not_integrated':['Native crash root cause, native stability, physical detours, verified autonomous participation and durable world saves remain unqualified.']}
 for f in ('MANIFEST_277.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 # Exercise actual place preparation offline and verify that only the world source differs.
 import tempfile,prepare_native_277 as prep
 with tempfile.TemporaryDirectory() as td:
  dest=Path(td)/'variants';out=prep.prepare(P,dest);assert len(out)==2
  for fname,flag in [('A_full_world_no_inference.rbxlx',True),('B_full_world_mixed_inference.rbxlx',False)]:
   vv=E.parse(str(dest/fname));ss={k:s.text or '' for k,s in scripts(vv).items()};assert {k for k in new if new[k]!=ss[k]}=={'ServerScriptService/HeelKawnWorld'}
   assert ss['ServerScriptService/HeelKawnWorld']==prep.variant(new['ServerScriptService/HeelKawnWorld'],flag)
   for s in scripts(vv).values():s.text='SOURCE'
   assert E.tostring(vv,method='c14n')==E.tostring(v,method='c14n')
 msg='PASS: 4 embedded scripts updated, 42 unchanged; original non-source XML, terrain and WorldGeo/Celestial preserved; 161 Genesis hashes; active mirrors synchronized; actual matched developer variants created and geometry equality checked without execution.'
 (P/'BUILD_277_RESULTS.txt').write_text(msg+'\n');print(msg)
 names={n for n in z.namelist() if not n.endswith('/') and n not in (OLD,'SHA256SUMS.txt')}
 names.update([NEW,'CHANGES_277.patch','MANIFEST_277.json','BUILD_277_RESULTS.txt','START_HERE_277.md','FAMILY_HANDOFF_277.md','OFFICIAL_CORRESPONDENCE_277.md','VERIFICATION_277.md','NATIVE_277_CHECK.md','TEST_277_INITIAL.txt','TEST_277_NEW.txt','TEST_277_REGRESSION_INITIAL.txt','TEST_277_REGRESSION.txt','TEST_277_REFERENCE.txt','TEST_277_NATIVE_REPORT_AUDIT.txt','test276.py','test277.py','prepare_native_277.py','build277.py'])
 names.update(str(f.relative_to(P)) for f in (P/'Review/HK276').rglob('*') if f.is_file() and '__pycache__' not in f.parts)
 (P/'SHA256SUMS.txt').write_text(''.join(f'{sha((P/n).read_bytes())}  {n}\n' for n in sorted(names)));names.add('SHA256SUMS.txt')
 with zipfile.ZipFile(OUT,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as o:
  for n in sorted(names):o.write(P/n,n)
with zipfile.ZipFile(OUT) as z:
 assert z.testzip() is None and set(z.namelist())==names
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 assert all(sha(z.read(n))==h for n,h in info['launch_sha256'].items());assert [n for n in z.namelist() if n.endswith('.rbxlx')]==[NEW]
 print(f'PASS: {OUT.name}, {len(names)} entries, {len(names)-1} SHA-256 checks, {OUT.stat().st_size:,} bytes')
