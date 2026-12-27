"""Build HK287 from original HK286 archive plus staged source. No native execution."""
from pathlib import Path
from lxml import etree as E
import hashlib,zipfile,json,sys,difflib,tempfile
P=Path(__file__).resolve().parent
BASE=Path(sys.argv[1]);OUT=Path(sys.argv[2]);OLD='HeelKawn_286_Qualification.rbxlx';MIX='HeelKawn_287_Qwen_Preview.rbxlx';LOCAL='HeelKawn_287_Local_Preview.rbxlx'
KEY='ServerScriptService/HeelKawnWorld';BRAIN='ServerStorage/HeelKawn/GenesisBrain'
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
 m=json.loads(z.read('MANIFEST_286.json'));raw=z.read(OLD);assert sha(raw)==m['candidate_sha256'];tree=E.fromstring(raw);src=scripts(tree);old={k:v.text or '' for k,v in src.items()};assert len(old)==46
 assert all(sha(s.encode())==m['source_sha256'][k] and z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s for k,s in old.items())
 new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in src};assert {k for k in old if old[k]!=new[k]}=={KEY,BRAIN};assert (P/'host_candidate/HeelKawnWorld.luau').read_text()==new[KEY];assert (P/'GenesisBrain.luau').read_text()==new[BRAIN]
 for k in new:src[k].text=E.CDATA(new[k])
 E.ElementTree(tree).write(str(P/MIX),encoding='utf-8',xml_declaration=False)
 from prepare_native_280 import variant
 (P/LOCAL).write_text(variant((P/MIX).read_text(),True),encoding='utf-8')
 v=E.parse(str(P/MIX));l=E.parse(str(P/LOCAL));assert {k:s.text or '' for k,s in scripts(v).items()}==new
 local_sources={k:s.text or '' for k,s in scripts(l).items()};assert {k for k in new if new[k]!=local_sources[k]}=={KEY};assert local_sources[KEY]==variant(new[KEY],True)
 assert shape(E.fromstring(raw))==shape(v)==shape(l)
 g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items())
 for n in ['Canon/TORRES_PRINCIPLE_MASTER_HANDOFF_001.md','TORRES_INTEGRATION_CONTRACT_282.md']:assert (P/n).read_bytes()==z.read(n)
 changes=['Complete_Embedded_Source/'+k+'.luau' for k in (KEY,BRAIN)]+['host_candidate/HeelKawnWorld.luau','GenesisBrain.luau','launch_heelkawn.py','local_checkpoint.py','prepare_native_280.py','verify_release.py','START_HEELKAWN.bat','RECONNECT_CURRENT_WORLD.bat','START_WITH_QWEN.bat','launch_preview.py','test287.py','test287_launch.py','build287.py','START_HERE.md','FAMILY_HANDOFF.md','VERIFICATION_REPORT.md']
 patch=[]
 for f in changes:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_bytes().decode().splitlines(True),fromfile='HK286/'+f if prior else '/dev/null',tofile='HK287/'+f))
 (P/'CHANGES_287.patch').write_text(''.join(patch));(P/'LOCAL_PREVIEW_FLAGS_287.patch').write_text(''.join(difflib.unified_diff(new[KEY].splitlines(True),local_sources[KEY].splitlines(True),fromfile='mixed/HeelKawnWorld.luau',tofile='local/HeelKawnWorld.luau')))
 launch={k:sha((P/k).read_bytes()) for k in m['launch_sha256'] if k!=OLD};launch.update({k:sha((P/k).read_bytes()) for k in changes+[MIX,LOCAL]})
 info={**m,'destination':'Creator and Intelligence: direct-open Studio development previews, not qualified release','correspondence':'287','input_archive_sha256':sha(BASE.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/MIX).read_bytes()),'local_preview_sha256':sha((P/LOCAL).read_bytes()),'changed_scripts':[KEY,BRAIN],'unchanged_scripts':44,'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'local_source_sha256':{k:sha(s.encode()) for k,s in local_sources.items()},'selected_integration_tests':522,'new_tests':7,'inherited_integration_tests':515,'native_verified':False,'release_hold':True,'preview_launch_allowed':True,'launch_sha256':launch,'active_features':m['active_features']+['HK287: renewal proposals compete in ordinary Genesis choice pool; direct-open local and explicit Qwen Studio previews.']}
 for f in ('MANIFEST_287.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 from verify_release import verify
 assert verify(P)==len(launch)
 import prepare_native_280 as prep,local_checkpoint
 with tempfile.TemporaryDirectory() as td:
  out=prep.prepare(P,Path(td)/'variants');assert len(out)==2
  private=Path(td)/'private';place=local_checkpoint.prepare(private);vv=E.parse(str(place));ss={k:s.text or '' for k,s in scripts(vv).items()};assert {k for k in new if new[k]!=ss[k]}=={KEY,'ServerStorage/HeelKawn/Config'};assert local_checkpoint.Store(private/'physical.sqlite3').load()[0]==0
  assert shape(vv)==shape(E.fromstring(raw))
 msg='PASS: input member hashes; 46 source bodies in each preview; 44 unchanged from HK286; both non-source XML trees identical to HK286; 161 independent Genesis sources and philosophical handoff unchanged; isolated checkpoint preparation only; no native launch.'
 (P/'BUILD_287_RESULTS.txt').write_text(msg+'\n');print(msg)
 names={n for n in z.namelist() if not n.endswith('/') and n not in (OLD,'SHA256SUMS.txt')}
 names.update([MIX,LOCAL,'CHANGES_287.patch','LOCAL_PREVIEW_FLAGS_287.patch','MANIFEST_287.json','BUILD_287_RESULTS.txt','START_HERE_287.md','FAMILY_HANDOFF_287.md','OFFICIAL_CORRESPONDENCE_287.md','VERIFICATION_287.md','PROMPT_TO_INTELLIGENCE_287.txt',*changes,*[p.name for p in P.glob('TEST_287_*.txt')]])
 assert not any('Resident_Minds' in n or '__pycache__' in n or n.endswith('.sqlite3') or n.endswith('local_checkpoint_token.txt') for n in names)
 (P/'SHA256SUMS.txt').write_text(''.join(f'{sha((P/n).read_bytes())}  {n}\n' for n in sorted(names)));names.add('SHA256SUMS.txt')
 with zipfile.ZipFile(OUT,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as o:
  for n in sorted(names):o.write(P/n,n)
with zipfile.ZipFile(OUT) as z:
 assert z.testzip() is None and set(z.namelist())==names
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 assert all(sha(z.read(n))==h for n,h in info['launch_sha256'].items());assert sorted(n for n in z.namelist() if n.endswith('.rbxlx'))==sorted([MIX,LOCAL])
 print(f'PASS: {OUT.name}, {len(names)} entries, {OUT.stat().st_size:,} bytes')
