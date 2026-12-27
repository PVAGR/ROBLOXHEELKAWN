"""Rebuild HK288 from the supplied HK287 ZIP and staged source, no native launch."""
from pathlib import Path
from lxml import etree as E
import hashlib,zipfile,json,sys,difflib,tempfile
P=Path(__file__).resolve().parent
BASE=Path(sys.argv[1]);OUT=Path(sys.argv[2]);OLD='HeelKawn_287_Qwen_Preview.rbxlx';OLDLOCAL='HeelKawn_287_Local_Preview.rbxlx';MIX='HeelKawn_288_Qwen_Preview.rbxlx';LOCAL='HeelKawn_288_Local_Preview.rbxlx'
KEY='ServerScriptService/HeelKawnWorld';sha=lambda b:hashlib.sha256(b).hexdigest()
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
 m=json.loads(z.read('MANIFEST_287.json'));raw=z.read(OLD);assert sha(raw)==m['candidate_sha256'];assert sha(z.read(OLDLOCAL))==m['local_preview_sha256'];tree=E.fromstring(raw);src=scripts(tree);old={k:v.text or '' for k,v in src.items()};assert len(old)==46
 assert all(sha(s.encode())==m['source_sha256'][k] and z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s for k,s in old.items())
 new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in src};assert {k for k in old if old[k]!=new[k]}=={KEY};assert (P/'host_candidate/HeelKawnWorld.luau').read_text()==new[KEY]
 for k in new:src[k].text=E.CDATA(new[k])
 E.ElementTree(tree).write(str(P/MIX),encoding='utf-8',xml_declaration=False)
 from prepare_native_280 import variant
 (P/LOCAL).write_text(variant((P/MIX).read_text(),True),encoding='utf-8')
 v=E.parse(str(P/MIX));l=E.parse(str(P/LOCAL));assert {k:s.text or '' for k,s in scripts(v).items()}==new
 local_sources={k:s.text or '' for k,s in scripts(l).items()};assert {k for k in new if new[k]!=local_sources[k]}=={KEY};assert local_sources[KEY]==variant(new[KEY],True)
 assert shape(E.fromstring(raw))==shape(E.fromstring(z.read(OLDLOCAL)))==shape(v)==shape(l)
 g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items())
 for n in ['Canon/TORRES_PRINCIPLE_MASTER_HANDOFF_001.md','TORRES_INTEGRATION_CONTRACT_282.md','GenesisBrain.luau','model_bridge.py']:assert (P/n).read_bytes()==z.read(n)
 changes=['Complete_Embedded_Source/'+KEY+'.luau','host_candidate/HeelKawnWorld.luau','launch_heelkawn.py','local_checkpoint.py','prepare_native_280.py','verify_release.py','START_HEELKAWN.bat','START_WITH_QWEN.bat','test287.py','test288.py','build288.py','START_HERE.md','FAMILY_HANDOFF.md','VERIFICATION_REPORT.md']
 patch=[]
 for f in changes:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_bytes().decode().splitlines(True),fromfile='HK287/'+f if prior else '/dev/null',tofile='HK288/'+f))
 (P/'CHANGES_288.patch').write_text(''.join(patch));(P/'LOCAL_PREVIEW_FLAGS_288.patch').write_text(''.join(difflib.unified_diff(new[KEY].splitlines(True),local_sources[KEY].splitlines(True),fromfile='mixed/HeelKawnWorld.luau',tofile='local/HeelKawnWorld.luau')))
 launch={k:sha((P/k).read_bytes()) for k in m['launch_sha256'] if k not in (OLD,OLDLOCAL)};launch.update({k:sha((P/k).read_bytes()) for k in changes+[MIX,LOCAL]})
 info={**m,'destination':'Embodiment: final source engineering candidate; native qualification outstanding','correspondence':'288','input_archive_sha256':sha(BASE.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/MIX).read_bytes()),'local_preview_sha256':sha((P/LOCAL).read_bytes()),'changed_scripts':[KEY],'unchanged_scripts':45,'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'local_source_sha256':{k:sha(s.encode()) for k,s in local_sources.items()},'selected_integration_tests':532,'new_tests':10,'inherited_integration_tests':522,'native_verified':False,'release_hold':True,'preview_launch_allowed':True,'launch_sha256':launch,'active_features':m['active_features']+['HK288: forestry project commit only on selected undertaking; fresh exact decision review before elective backpack plans.']}
 for f in ('MANIFEST_288.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 from verify_release import verify
 assert verify(P)==len(launch)
 import prepare_native_280 as prep,local_checkpoint
 with tempfile.TemporaryDirectory() as td:
  out=prep.prepare(P,Path(td)/'variants');assert len(out)==2
  private=Path(td)/'private';place=local_checkpoint.prepare(private);vv=E.parse(str(place));ss={k:s.text or '' for k,s in scripts(vv).items()};assert {k for k in new if new[k]!=ss[k]}=={KEY,'ServerStorage/HeelKawn/Config'};assert local_checkpoint.Store(private/'physical.sqlite3').load()[0]==0
  assert shape(vv)==shape(E.fromstring(raw))
 msg='PASS: 1163 input member hashes; 46 source bodies in each preview; 45 unchanged from HK287 mixed; both non-source XML trees identical to HK287; 161 independent Genesis sources, canon and model bridge unchanged; isolated checkpoint preparation only; no native launch.'
 (P/'BUILD_288_RESULTS.txt').write_text(msg+'\n');print(msg)
 names=set(z.namelist())-{OLD,OLDLOCAL,'SHA256SUMS.txt'}
 names.update([MIX,LOCAL,'CHANGES_288.patch','LOCAL_PREVIEW_FLAGS_288.patch','MANIFEST_288.json','BUILD_288_RESULTS.txt','START_HERE_288.md','FAMILY_HANDOFF_288.md','OFFICIAL_CORRESPONDENCE_288.md','VERIFICATION_288.md','PROMPT_TO_EMBODIMENT_288.txt','Review/HK287_BASE/HeelKawnWorld.luau',*changes,*[p.name for p in P.glob('TEST_288_*.txt')]])
 names={n for n in names if not n.endswith('/')};assert all((P/n).is_file() for n in names)
 (P/'SHA256SUMS.txt').write_text(''.join(sha((P/n).read_bytes())+'  '+n+'\n' for n in sorted(names)))
 with zipfile.ZipFile(OUT,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as out:
  for n in sorted(names|{'SHA256SUMS.txt'}):out.write(P/n,n)
with zipfile.ZipFile(OUT) as z:
 assert z.testzip() is None
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 print('ZIP verified:',len(z.namelist()),'members',sha(OUT.read_bytes()))
