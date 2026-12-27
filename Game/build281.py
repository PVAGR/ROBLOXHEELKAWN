"""Reconstruct HK281 from the exact supplied HK280 archive and staged sources.
No native launch, model calls or private data. Run from the delivered source tree.
"""
from pathlib import Path
from lxml import etree as E
import hashlib,zipfile,json,sys,difflib,tempfile
P=Path(__file__).resolve().parent
BASE=Path(sys.argv[1]); OUT=Path(sys.argv[2]);OLD='HeelKawn_280_Qualification.rbxlx';NEW='HeelKawn_281_Qualification.rbxlx'; KEY='ServerScriptService/HeelKawnWorld'
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();n=[]
  while x is not None and x.tag=='Item':n.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(n));assert k not in d;d[k]=s
 return d
with zipfile.ZipFile(BASE) as z:
 assert sha(BASE.read_bytes())=='c033d0cfcb0a120140a2921af03825807c96c35be950668fadb32e11766a8da6'
 assert z.testzip() is None and len(z.namelist())==len(set(z.namelist()))==1026
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 m=json.loads(z.read('MANIFEST_280.json'));raw=z.read(OLD);assert sha(raw)==m['candidate_sha256'];a=E.fromstring(raw);src=scripts(a);old={k:v.text or '' for k,v in src.items()};assert len(old)==46
 assert all(sha(s.encode())==m['source_sha256'][k] and z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s for k,s in old.items())
 new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in src};assert {k for k in old if old[k]!=new[k]}=={KEY};assert (P/'host_candidate/HeelKawnWorld.luau').read_text()==new[KEY]
 for k in new:src[k].text=E.CDATA(new[k])
 E.ElementTree(a).write(str(P/NEW),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(P/NEW));assert {k:s.text or '' for k,s in scripts(v).items()}==new
 orig=E.fromstring(raw)
 for q in (orig,v):
  for s in scripts(q).values():s.text='SOURCE'
 assert E.tostring(orig,method='c14n')==E.tostring(v,method='c14n')
 g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items());assert (P/'model_bridge.py').read_bytes()==z.read('model_bridge.py')
 changes=['Complete_Embedded_Source/'+KEY+'.luau','host_candidate/HeelKawnWorld.luau','test280.py','launch_heelkawn.py','local_checkpoint.py','prepare_native_280.py','verify_release.py','test281.py','build281.py']
 patch=[]
 for f in changes:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_text().splitlines(True),fromfile='HK280/'+f if prior else '/dev/null',tofile='HK281/'+f))
 (P/'CHANGES_281.patch').write_text(''.join(patch))
 launch={k:sha((P/k).read_bytes()) for k in m['launch_sha256'] if k!=OLD};launch[NEW]=sha((P/NEW).read_bytes());launch.update({k:sha((P/k).read_bytes()) for k in changes})
 info={**m,'destination':'SEND_TO_INTELLIGENCE: development hold, DO NOT PLAY','correspondence':'281','input_archive_sha256':sha(BASE.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/NEW).read_bytes()),'changed_scripts':[KEY],'unchanged_scripts':45,'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'selected_integration_tests':454,'new_tests':7,'inherited_integration_tests':447,'native_verified':False,'release_hold':True,'launch_sha256':launch,'active_features':m['active_features']+['HK281: shared resource approach transition clears local stall history and point allowance; original total journey bound and telemetry preserved.']}
 for f in ('MANIFEST_281.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 import prepare_native_280 as prep,local_checkpoint
 with tempfile.TemporaryDirectory() as td:
  dest=Path(td)/'variants';out=prep.prepare(P,dest);assert len(out)==2
  for fname,flag in [('A_full_world_no_inference.rbxlx',True),('B_full_world_mixed_inference.rbxlx',False)]:
   vv=E.parse(str(dest/fname));ss={k:s.text or '' for k,s in scripts(vv).items()};assert {k for k in new if new[k]!=ss[k]}=={KEY};assert ss[KEY]==prep.variant(new[KEY],flag)
   for s in scripts(vv).values():s.text='SOURCE'
   assert E.tostring(vv,method='c14n')==E.tostring(v,method='c14n')
  private=Path(td)/'private';place=local_checkpoint.prepare(private);vv=E.parse(str(place));ss={k:s.text or '' for k,s in scripts(vv).items()};assert {k for k in new if new[k]!=ss[k]}=={KEY,'ServerStorage/HeelKawn/Config'};assert local_checkpoint.Store(private/'physical.sqlite3').load()[0]==0
  for s in scripts(vv).values():s.text='SOURCE'
  assert E.tostring(vv,method='c14n')==E.tostring(v,method='c14n')
 msg='PASS: exact input archive and checksums; 1 script updated, 45 unchanged; non-source XML canonically identical; 161 Genesis sources and model bridge unchanged; developer variants and isolated checkpoint prepared offline. No native execution.'
 (P/'BUILD_281_RESULTS.txt').write_text(msg+'\n');print(msg)
 names={n for n in z.namelist() if not n.endswith('/') and n not in (OLD,'SHA256SUMS.txt')}
 names.update([NEW,'CHANGES_281.patch','MANIFEST_281.json','BUILD_281_RESULTS.txt','START_HERE_281.md','FAMILY_HANDOFF_281.md','OFFICIAL_CORRESPONDENCE_281.md','VERIFICATION_281.md','NATIVE_281_CHECK.md','PROMPT_TO_INTELLIGENCE_281.txt',*changes,*[p.name for p in P.glob('TEST_281_*.txt')]])
 assert not any('Resident_Minds' in n or '__pycache__' in n or n.endswith('.sqlite3') or n.endswith('local_checkpoint_token.txt') for n in names)
 (P/'SHA256SUMS.txt').write_text(''.join(f'{sha((P/n).read_bytes())}  {n}\n' for n in sorted(names)));names.add('SHA256SUMS.txt')
 with zipfile.ZipFile(OUT,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as o:
  for n in sorted(names):o.write(P/n,n)
with zipfile.ZipFile(OUT) as z:
 assert z.testzip() is None and set(z.namelist())==names
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 assert all(sha(z.read(n))==h for n,h in info['launch_sha256'].items());assert [n for n in z.namelist() if n.endswith('.rbxlx')]==[NEW]
 print(f'PASS: {OUT.name}, {len(names)} entries, {len(names)-1} checksums, {OUT.stat().st_size:,} bytes')
