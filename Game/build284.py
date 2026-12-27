"""Rebuild integrated HK284 from the exact HK283 input and staged source."""
from pathlib import Path
from lxml import etree as E
import hashlib,zipfile,json,sys,difflib
P=Path(__file__).resolve().parent
BASE=Path(sys.argv[1]);OUT=Path(sys.argv[2]);OLD='HeelKawn_283_Qualification.rbxlx';NEW='HeelKawn_284_Qualification.rbxlx'
KEY='ServerScriptService/HeelKawnWorld';BOARD='ServerStorage/HeelKawn/CreatorBoard';BRAIN='ServerStorage/HeelKawn/GenesisBrain'
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();n=[]
  while x is not None and x.tag=='Item':n.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(n));assert k not in d;d[k]=s
 return d
with zipfile.ZipFile(BASE) as z:
 assert sha(BASE.read_bytes())=='c3d39b4683692d0ba82bf2963be58a1cacaf8524482d87df1456c6e5cf6a55c0'
 assert z.testzip() is None and len(z.namelist())==len(set(z.namelist()))==1082
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 m=json.loads(z.read('MANIFEST_283.json'));raw=z.read(OLD);assert sha(raw)==m['candidate_sha256'];tree=E.fromstring(raw);src=scripts(tree);old={k:v.text or '' for k,v in src.items()};assert len(old)==46
 assert all(sha(s.encode())==m['source_sha256'][k] and z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s for k,s in old.items())
 new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in src};assert {k for k in old if old[k]!=new[k]}=={KEY,BOARD,BRAIN};assert (P/'host_candidate/HeelKawnWorld.luau').read_text()==new[KEY]
 for k in new:src[k].text=E.CDATA(new[k])
 E.ElementTree(tree).write(str(P/NEW),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(P/NEW));assert {k:s.text or '' for k,s in scripts(v).items()}==new
 orig=E.fromstring(raw)
 for q in (orig,v):
  for s in scripts(q).values():s.text='SOURCE'
 assert E.tostring(orig,method='c14n')==E.tostring(v,method='c14n')
 g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items());assert (P/'GenesisBrain.luau').read_text()==new[BRAIN];assert (P/'CreatorBoard.luau').read_text()==new[BOARD]==(P/'host_candidate/CreatorBoard.luau').read_text();assert (P/'model_bridge.py').read_text().count("MODEL='qwen3.5:9b'")==1
 for n in ['Canon/TORRES_PRINCIPLE_MASTER_HANDOFF_001.md','TORRES_INTEGRATION_CONTRACT_282.md']:assert (P/n).read_bytes()==z.read(n)
 changes=['Complete_Embedded_Source/'+k+'.luau' for k in (KEY,BOARD,BRAIN)]+['host_candidate/HeelKawnWorld.luau','host_candidate/CreatorBoard.luau','CreatorBoard.luau','GenesisBrain.luau','model_bridge.py','launch_heelkawn.py','local_checkpoint.py','prepare_native_280.py','verify_release.py','test284.py','build284.py']
 patch=[]
 for f in changes:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_text().splitlines(True),fromfile='HK283/'+f if prior else '/dev/null',tofile='HK284/'+f))
 (P/'CHANGES_284.patch').write_text(''.join(patch))
 launch={k:sha((P/k).read_bytes()) for k in m['launch_sha256'] if k!=OLD};launch[NEW]=sha((P/NEW).read_bytes());launch.update({k:sha((P/k).read_bytes()) for k in changes})
 info={**m,'destination':'SEND_TO_EMBODIMENT: development hold, DO NOT PLAY','correspondence':'284','bridge_build':284,'input_archive_sha256':sha(BASE.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/NEW).read_bytes()),'changed_scripts':[KEY,BOARD,BRAIN],'unchanged_scripts':43,'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'selected_integration_tests':493,'new_tests':10,'inherited_integration_tests':483,'native_verified':False,'release_hold':True,'launch_sha256':launch,'active_features':m['active_features']+['HK284: one nominal funding snapshot per fresh construction search, superseded hypothetical blockers cleared, known recipe stack counts prioritized, funded_pending evidence, diverse exact offers and existing fresh decision review before a new discretionary invitation.']}
 for f in ('MANIFEST_284.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 import tempfile,prepare_native_280 as prep,local_checkpoint
 with tempfile.TemporaryDirectory() as td:
  dest=Path(td)/'variants';out=prep.prepare(P,dest);assert len(out)==2
  for fname,flag in [('A_full_world_no_inference.rbxlx',True),('B_full_world_mixed_inference.rbxlx',False)]:
   vv=E.parse(str(dest/fname));ss={k:s.text or '' for k,s in scripts(vv).items()};assert {k for k in new if new[k]!=ss[k]}=={KEY};assert ss[KEY]==prep.variant(new[KEY],flag)
   for s in scripts(vv).values():s.text='SOURCE'
   assert E.tostring(vv,method='c14n')==E.tostring(v,method='c14n')
  private=Path(td)/'private';place=local_checkpoint.prepare(private);vv=E.parse(str(place));ss={k:s.text or '' for k,s in scripts(vv).items()};assert {k for k in new if new[k]!=ss[k]}=={KEY,'ServerStorage/HeelKawn/Config'};assert local_checkpoint.Store(private/'physical.sqlite3').load()[0]==0
  for s in scripts(vv).values():s.text='SOURCE'
  assert E.tostring(vv,method='c14n')==E.tostring(v,method='c14n')
 msg='PASS: pinned input and member hashes; 3 updated scripts, 43 unchanged; canonical non-source XML identical; all 161 independent Genesis sources and founder handoff unchanged. Native developer variants and isolated checkpoint prepared without launching.'
 (P/'BUILD_284_RESULTS.txt').write_text(msg+'\n');print(msg)
 names={n for n in z.namelist() if not n.endswith('/') and n not in (OLD,'SHA256SUMS.txt')}
 names.update([NEW,'CHANGES_284.patch','MANIFEST_284.json','BUILD_284_RESULTS.txt','START_HERE_284.md','FAMILY_HANDOFF_284.md','OFFICIAL_CORRESPONDENCE_284.md','VERIFICATION_284.md','NATIVE_284_CHECK.md','PROMPT_TO_EMBODIMENT_284.txt',*changes,*[p.name for p in P.glob('TEST_284_*.txt')],*[str(p.relative_to(P)) for p in (P/'Review/HK283_BASE').rglob('*') if p.is_file()]])
 assert not any('Resident_Minds' in n or '__pycache__' in n or n.endswith('.sqlite3') or n.endswith('local_checkpoint_token.txt') for n in names)
 (P/'SHA256SUMS.txt').write_text(''.join(f'{sha((P/n).read_bytes())}  {n}\n' for n in sorted(names)));names.add('SHA256SUMS.txt')
 with zipfile.ZipFile(OUT,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as o:
  for n in sorted(names):o.write(P/n,n)
with zipfile.ZipFile(OUT) as z:
 assert z.testzip() is None and set(z.namelist())==names
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 assert all(sha(z.read(n))==h for n,h in info['launch_sha256'].items());assert [n for n in z.namelist() if n.endswith('.rbxlx')]==[NEW]
 print(f'PASS: {OUT.name}, {len(names)} entries, {OUT.stat().st_size:,} bytes')
