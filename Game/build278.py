"""Rebuild held HK278 from exact incoming HK277 archive and this source tree. Offline only."""
from pathlib import Path
from lxml import etree as E
import hashlib,zipfile,json,sys,difflib,tempfile
P=Path(__file__).resolve().parent;BASE=Path(sys.argv[1]);OUT=Path(sys.argv[2]);OLD='HeelKawn_277_Qualification.rbxlx';NEW='HeelKawn_278_Qualification.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();n=[]
  while x is not None and x.tag=='Item':n.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(n));assert k not in d;d[k]=s
 return d
with zipfile.ZipFile(BASE) as z:
 assert sha(BASE.read_bytes())=='44b7c359a6b5aae710de9a5dd19b8d003b508bf4b6eaaa821c992212ae9f1bd2'
 assert z.testzip() is None
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 m=json.loads(z.read('MANIFEST_277.json'));raw=z.read(OLD);assert sha(raw)==m['candidate_sha256']
 a=E.fromstring(raw);src=scripts(a);old={k:v.text or '' for k,v in src.items()};assert len(old)==46
 assert all(z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s and sha(s.encode())==m['source_sha256'][k] for k,s in old.items())
 new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in src};changed={k for k in old if old[k]!=new[k]};assert changed=={'ServerScriptService/HeelKawnWorld','ServerStorage/HeelKawn/Construction'},changed
 assert 'version = "HK278-route-inference-qualification"' in new['ServerScriptService/HeelKawnWorld']
 construction=old['ServerStorage/HeelKawn/Construction'];start=construction.index('function Construction.workPoints(');end=construction.index('function Construction.furnishingCandidates',start)
 assert (P/'Review/HK277/workPoints_277.luau').read_text()==construction[start:end]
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
 files=['Complete_Embedded_Source/'+k+'.luau' for k in sorted(changed)]+['host_candidate/HeelKawnWorld.luau','model_bridge.py','launch_heelkawn.py','verify_release.py','START_HEELKAWN_HTTPS.bat','test275.py','test278.py','RUN_278_REGRESSIONS.py','prepare_native_278.py','build278.py','Review/HK277/workPoints_277.luau']
 patch=[]
 for f in files:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_text().splitlines(True),fromfile='HK277/'+f if prior else '/dev/null',tofile='HK278/'+f))
 (P/'CHANGES_278.patch').write_text(''.join(patch))
 launch={k:sha((P/k).read_bytes()) for k in m['launch_sha256'] if k!=OLD};launch[NEW]=sha((P/NEW).read_bytes())
 for k in ('test278.py','RUN_278_REGRESSIONS.py','prepare_native_278.py','build278.py','Review/HK277/workPoints_277.luau',*mirrors):launch[k]=sha((P/k).read_bytes())
 info={**m,'destination':'SEND_TO_EMBODIMENT: development hold, DO NOT PLAY','correspondence':'278','input_archive_sha256':sha(BASE.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/NEW).read_bytes()),'changed_scripts':sorted(changed),'unchanged_scripts':46-len(changed),'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'bridge_build':278,'native_verified':False,'release_hold':True,'bridge_disabled':False,'selected_integration_tests':416,'new_tests':20,'inherited_integration_tests':396,'reference_ledger_tests':31,'reference_durable_tests':25,'native_report_audit_tests':7,'launch_sha256':launch,'active_features':['HK277 full geography and accepted physical systems, material state and qualification hold preserved; HK278 weighted route cursor, exact duplicate-free work point enumeration, exclusive pre-dispatch inference marker, explicit terminal response check and launcher guard.'],'not_integrated':['Native GPU crash root cause, native stability, physical detours, verified autonomous participation and durable world saves remain unqualified. Cross-root external inference is not governed by the per-root marker.']}
 for f in ('MANIFEST_278.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 import prepare_native_278 as prep
 with tempfile.TemporaryDirectory() as td:
  dest=Path(td)/'variants';out=prep.prepare(P,dest);assert len(out)==2
  for fname,flag in [('A_full_world_no_inference.rbxlx',True),('B_full_world_mixed_inference.rbxlx',False)]:
   vv=E.parse(str(dest/fname));ss={k:s.text or '' for k,s in scripts(vv).items()};assert {k for k in new if new[k]!=ss[k]}=={'ServerScriptService/HeelKawnWorld'}
   assert ss['ServerScriptService/HeelKawnWorld']==prep.variant(new['ServerScriptService/HeelKawnWorld'],flag)
   for s in scripts(vv).values():s.text='SOURCE'
   assert E.tostring(vv,method='c14n')==E.tostring(v,method='c14n')
 msg='PASS: 2 embedded scripts updated, 44 unchanged; original non-source XML, terrain, WorldGeo/Celestial preserved; 161 Genesis hashes verified; active mirrors synchronized; matched developer variants prepared offline and compared.'
 (P/'BUILD_278_RESULTS.txt').write_text(msg+'\n');print(msg)
 names={n for n in z.namelist() if not n.endswith('/') and n not in (OLD,'SHA256SUMS.txt')}
 names.update([NEW,'CHANGES_278.patch','MANIFEST_278.json','BUILD_278_RESULTS.txt','START_HERE_278.md','FAMILY_HANDOFF_278.md','OFFICIAL_CORRESPONDENCE_278.md','VERIFICATION_278.md','NATIVE_278_CHECK.md','START_HERE_277_INPUT.md','FAMILY_HANDOFF_277_INPUT.md','VERIFICATION_REPORT_277_INPUT.md','TEST_278_FOCUSED_INITIAL.txt','TEST_278_WORKPOINTS.txt','TEST_278_REGRESSION_INITIAL.txt','TEST_278_REGRESSION.txt','TEST_278_REFERENCE_INITIAL.txt','TEST_278_REFERENCE.txt','TEST_278_NATIVE_REPORT_AUDIT.txt','test278.py','RUN_278_REGRESSIONS.py','prepare_native_278.py','build278.py','Review/HK277/workPoints_277.luau'])
 assert not any('Resident_Minds' in n or '__pycache__' in n for n in names)
 (P/'SHA256SUMS.txt').write_text(''.join(f'{sha((P/n).read_bytes())}  {n}\n' for n in sorted(names)));names.add('SHA256SUMS.txt')
 with zipfile.ZipFile(OUT,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as o:
  for n in sorted(names):o.write(P/n,n)
with zipfile.ZipFile(OUT) as z:
 assert z.testzip() is None and set(z.namelist())==names
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 assert all(sha(z.read(n))==h for n,h in info['launch_sha256'].items());assert [n for n in z.namelist() if n.endswith('.rbxlx')]==[NEW]
 print(f'PASS: {OUT.name}, {len(names)} entries, {len(names)-1} SHA-256 checks, {OUT.stat().st_size:,} bytes')
