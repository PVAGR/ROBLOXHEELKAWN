"""Rebuild HK279 from exact HK278 archive, preserving place geometry. Offline."""
from pathlib import Path
from lxml import etree as E
import hashlib,zipfile,json,sys,difflib,tempfile
P=Path(__file__).resolve().parent;BASE=Path(sys.argv[1]);OUT=Path(sys.argv[2]);OLD='HeelKawn_278_Qualification.rbxlx';NEW='HeelKawn_279_Qualification.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();n=[]
  while x is not None and x.tag=='Item':n.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(n));assert k not in d;d[k]=s
 return d
with zipfile.ZipFile(BASE) as z:
 assert sha(BASE.read_bytes())=='7f7d5cbe3252acaf54abc22d619e64dd3f6dd93cbe740d78bd13bba31997dea9'
 assert z.testzip() is None
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 m=json.loads(z.read('MANIFEST_278.json'));raw=z.read(OLD);assert sha(raw)==m['candidate_sha256']
 a=E.fromstring(raw);src=scripts(a);old={k:v.text or '' for k,v in src.items()};assert len(old)==46
 assert all(z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s and sha(s.encode())==m['source_sha256'][k] for k,s in old.items())
 new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in src};changed={k for k in old if old[k]!=new[k]};assert changed=={'ServerScriptService/HeelKawnWorld','ServerStorage/HeelKawn/WorldGeo'},changed
 assert 'version = "HK279-terrain-workload-qualification"' in new['ServerScriptService/HeelKawnWorld']
 # WorldGeo must contain only the four added telemetry statements, with original write and yield identical.
 geo='ServerStorage/HeelKawn/WorldGeo';g=new[geo].splitlines(True);removed=[l for l in g if any(t in l for t in ('local evidence=WorldGeo.generationWriteEvidence','evidence.calls+=1;evidence.voxels+=','local writeStarted=os.clock()','[HK279 terrain generation] starting chunk','local elapsed=(os.clock()-writeStarted)'))];assert len(removed)==5
 assert ''.join(l for l in g if l not in removed)==old[geo]
 assert new['ServerStorage/HeelKawn/Celestial']==old['ServerStorage/HeelKawn/Celestial']
 for k in new:src[k].text=E.CDATA(new[k])
 E.ElementTree(a).write(str(P/NEW),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(P/NEW));assert {k:s.text or '' for k,s in scripts(v).items()}==new
 original=E.fromstring(raw)
 for q in (original,v):
  for s in scripts(q).values():s.text='SOURCE'
 assert E.tostring(original,method='c14n')==E.tostring(v,method='c14n')
 g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items())
 mirrors={'host_candidate/HeelKawnWorld.luau':'ServerScriptService/HeelKawnWorld','host_candidate/CreatorBoard.luau':'ServerStorage/HeelKawn/CreatorBoard','CreatorBoard.luau':'ServerStorage/HeelKawn/CreatorBoard','GenesisBrain.luau':'ServerStorage/HeelKawn/GenesisBrain','CreatorBoardUI.luau':'StarterPlayer/StarterPlayerScripts/CreatorBoardUI'}
 assert all((P/k).read_text()==new[v] for k,v in mirrors.items())
 files=['Complete_Embedded_Source/'+k+'.luau' for k in sorted(changed)]+['host_candidate/HeelKawnWorld.luau','model_bridge.py','launch_heelkawn.py','verify_release.py','START_HEELKAWN_HTTPS.bat','test279.py','RUN_279_REGRESSIONS.py','prepare_native_279.py','build279.py']
 patch=[]
 for f in files:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_text().splitlines(True),fromfile='HK278/'+f if prior else '/dev/null',tofile='HK279/'+f))
 (P/'CHANGES_279.patch').write_text(''.join(patch))
 launch={k:sha((P/k).read_bytes()) for k in m['launch_sha256'] if k!=OLD};launch[NEW]=sha((P/NEW).read_bytes())
 for k in ('test279.py','RUN_279_REGRESSIONS.py','prepare_native_279.py','build279.py',*mirrors):launch[k]=sha((P/k).read_bytes())
 info={**m,'destination':'SEND_TO_INTELLIGENCE: development hold, DO NOT PLAY','correspondence':'279','input_archive_sha256':sha(BASE.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/NEW).read_bytes()),'changed_scripts':sorted(changed),'unchanged_scripts':46-len(changed),'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'bridge_build':279,'native_verified':False,'release_hold':True,'bridge_disabled':False,'selected_integration_tests':424,'new_tests':8,'inherited_integration_tests':416,'reference_ledger_tests':31,'reference_durable_tests':25,'native_report_audit_tests':7,'launch_sha256':launch,'active_features':['HK278 held full world and all inherited behavior retained; HK279 common terrain call cooldown, trench operation admission, runtime and startup call telemetry.'],'not_integrated':['Native GPU crash root cause and stability, fair cross-operation scheduling, physical detours, verified autonomous participation, durable world saves remain unqualified.']}
 for f in ('MANIFEST_279.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 import prepare_native_279 as prep
 with tempfile.TemporaryDirectory() as td:
  dest=Path(td)/'variants';out=prep.prepare(P,dest);assert len(out)==2
  for fname,flag in [('A_full_world_no_inference.rbxlx',True),('B_full_world_mixed_inference.rbxlx',False)]:
   vv=E.parse(str(dest/fname));ss={k:s.text or '' for k,s in scripts(vv).items()};assert {k for k in new if new[k]!=ss[k]}=={'ServerScriptService/HeelKawnWorld'}
   assert ss['ServerScriptService/HeelKawnWorld']==prep.variant(new['ServerScriptService/HeelKawnWorld'],flag)
   for s in scripts(vv).values():s.text='SOURCE'
   assert E.tostring(vv,method='c14n')==E.tostring(v,method='c14n')
 msg='PASS: 2 scripts updated, 44 unchanged; non-source XML identical canonically; WorldGeo generation unchanged after removing only telemetry; Celestial byte-identical; all 161 Genesis hashes verified; active mirrors synchronized; matched developer variants prepared offline.'
 (P/'BUILD_279_RESULTS.txt').write_text(msg+'\n');print(msg)
 names={n for n in z.namelist() if not n.endswith('/') and n not in (OLD,'SHA256SUMS.txt')}
 names.update([NEW,'CHANGES_279.patch','MANIFEST_279.json','BUILD_279_RESULTS.txt','START_HERE_279.md','FAMILY_HANDOFF_279.md','OFFICIAL_CORRESPONDENCE_279.md','VERIFICATION_279.md','NATIVE_279_CHECK.md','PROMPT_TO_INTELLIGENCE_279.txt','TEST_279_FOCUSED.txt','TEST_279_REGRESSION_INITIAL.txt','TEST_279_REGRESSION.txt','TEST_279_REFERENCE.txt','TEST_279_NATIVE_REPORT_AUDIT.txt','test279.py','RUN_279_REGRESSIONS.py','prepare_native_279.py','build279.py'])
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
