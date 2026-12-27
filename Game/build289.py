from pathlib import Path
from lxml import etree as E
import hashlib,zipfile,json,sys,difflib
P=Path(__file__).resolve().parent;BASE=Path(sys.argv[1]);OUT=Path(sys.argv[2]);OLD='HeelKawn_288_Qwen_Preview.rbxlx';NEW='HeelKawn_289_Qwen_Preview.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();n=[]
  while x is not None and x.tag=='Item':n.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(n));assert k not in d;d[k]=s
 return d
def shape(t):
 for s in scripts(t).values():s.text='SOURCE'
 return E.tostring(t,method='c14n')
with zipfile.ZipFile(BASE) as z:
 assert z.testzip() is None and len(z.namelist())==len(set(z.namelist()))
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 m=json.loads(z.read('MANIFEST_UNIFIED.json'));raw=z.read(OLD);assert sha(raw)==m['candidate_sha256'];tree=E.fromstring(raw);src=scripts(tree);old={k:v.text or '' for k,v in src.items()};assert len(old)==46
 assert all(sha(s.encode())==m['source_sha256'][k] and z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s for k,s in old.items())
 new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in src};changed={k for k in old if old[k]!=new[k]};assert changed=={'ServerScriptService/HeelKawnWorld','ServerStorage/HeelKawn/Person','ServerStorage/HeelKawn/ConstructionMind','ServerStorage/HeelKawn/CreatorBoard'},changed
 for k in new:src[k].text=E.CDATA(new[k])
 E.ElementTree(tree).write(str(P/NEW),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(P/NEW));assert {k:s.text or '' for k,s in scripts(v).items()}==new;assert shape(E.fromstring(raw))==shape(v)
 g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items())
 for n in ['Canon/TORRES_PRINCIPLE_MASTER_HANDOFF_001.md','TORRES_INTEGRATION_CONTRACT_282.md','GenesisBrain.luau']:assert (P/n).read_bytes()==z.read(n)
 changes=['Complete_Embedded_Source/'+k+'.luau' for k in sorted(changed)]+['host_candidate/HeelKawnWorld.luau','host_candidate/CreatorBoard.luau','CreatorBoard.luau','model_bridge.py','EXPORT_NATIVE_260.py','launch_heelkawn.py','launch_unified.py','local_checkpoint.py','prepare_native_280.py','test254.py','test284.py','test_unified.py','test289.py','build289.py','START_HERE.md','FAMILY_HANDOFF.md','VERIFICATION_REPORT.md']
 patch=[]
 for f in changes:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_text().splitlines(True),fromfile='HK288/'+f if prior else '/dev/null',tofile='HK289/'+f))
 (P/'CHANGES_289.patch').write_text(''.join(patch))
 (P/OLD).unlink(missing_ok=True)
 launch={k:sha((P/k).read_bytes()) for k in m['launch_sha256'] if k!=OLD};launch.update({k:sha((P/k).read_bytes()) for k in changes+[NEW]})
 info={**m,'destination':'Unified Qwen engineering candidate; native qualification outstanding','correspondence':'289','input_archive_sha256':sha(BASE.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/NEW).read_bytes()),'changed_scripts':sorted(changed),'unchanged_scripts':42,'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'selected_integration_tests':550,'new_tests':11,'inherited_integration_tests':539,'native_verified':False,'release_hold':True,'preview_launch_allowed':True,'launch_sha256':launch,'bridge_build':289,'canonical_place':NEW,'active_features':m['active_features']+['HK289: fair route admission, bounded construction/storage progress, alternate site survey, accurate current shelter costs, known workshop consideration, stale report correction.']}
 for f in ('MANIFEST_289.json','MANIFEST.json','MANIFEST_UNIFIED.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 from verify_release import verify
 assert verify(P)==len(launch)
 (P/'BUILD_289_RESULTS.txt').write_text('PASS: original archive hashes, 46 embedded sources, 42 unchanged scripts, identical non-source world XML, 161 original Genesis source hashes. No native launch.\n')
 names=set(z.namelist())-{OLD,'SHA256SUMS.txt'}
 names.update([NEW,'CHANGES_289.patch','MANIFEST_289.json','BUILD_289_RESULTS.txt','START_HERE_289.md','FAMILY_HANDOFF_289.md','OFFICIAL_CORRESPONDENCE_289.md','VERIFICATION_289.md','PROMPT_TO_INTELLIGENCE_289.txt',*changes,*[p.name for p in P.glob('TEST_289_*.txt')],*[str(p.relative_to(P)) for p in (P/'Evidence/HK288_4623').glob('*')],*[str(p.relative_to(P)) for p in (P/'Review/HK288_BASE').rglob('*') if p.is_file()]])
 names={n for n in names if not n.endswith('/')};assert all((P/n).is_file() for n in names)
 (P/'SHA256SUMS.txt').write_text(''.join(sha((P/n).read_bytes())+'  '+n+'\n' for n in sorted(names)))
 with zipfile.ZipFile(OUT,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as out:
  for n in sorted(names|{'SHA256SUMS.txt'}):out.write(P/n,n)
with zipfile.ZipFile(OUT) as z:
 assert z.testzip() is None
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 print('ZIP verified:',len(z.namelist()),'members',sha(OUT.read_bytes()))
