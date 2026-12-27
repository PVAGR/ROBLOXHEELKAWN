"""Rebuild exact HK279 into HK280 held world; offline integrity and preparation only."""
from pathlib import Path
from lxml import etree as E
import hashlib,zipfile,json,sys,difflib,tempfile
P=Path(__file__).resolve().parent;BASE=Path(sys.argv[1]);OUT=Path(sys.argv[2]);OLD='HeelKawn_279_Qualification.rbxlx';NEW='HeelKawn_280_Qualification.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();n=[]
  while x is not None and x.tag=='Item':n.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(n));assert k not in d;d[k]=s
 return d
with zipfile.ZipFile(BASE) as z:
 assert sha(BASE.read_bytes())=='b90bc6c27dbc25924abac80f440243f4e9f08d0893d98a88955775fc609412aa'
 assert z.testzip() is None and len(set(z.namelist()))==len(z.namelist())==1001
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 m=json.loads(z.read('MANIFEST_279.json'));raw=z.read(OLD);assert sha(raw)==m['candidate_sha256']
 a=E.fromstring(raw);src=scripts(a);old={k:v.text or '' for k,v in src.items()};assert len(old)==46
 assert all(z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s and sha(s.encode())==m['source_sha256'][k] for k,s in old.items())
 new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in src};changed={k for k in old if old[k]!=new[k]};assert changed=={'ServerScriptService/HeelKawnWorld','ServerStorage/HeelKawn/Config','ServerStorage/HeelKawn/CreatorBoard','ServerStorage/HeelKawn/GenesisBrain','ServerStorage/HeelKawn/WorldSave'},changed
 for k in ('WorldGeo','Celestial','Person','Construction'):assert new['ServerStorage/HeelKawn/'+k]==old['ServerStorage/HeelKawn/'+k]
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
 add_code=['local_checkpoint.py','test280.py','RUN_280_REGRESSIONS.py','prepare_native_280.py','build280.py']
 files=[n for n in z.namelist() if not n.endswith('/') and n!=OLD and n not in ('SHA256SUMS.txt','MANIFEST.json') and (P/n).is_file() and z.read(n)!=(P/n).read_bytes()]+add_code
 patch=[]
 for f in sorted(set(files)):
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_text().splitlines(True),fromfile='HK279/'+f if prior else '/dev/null',tofile='HK280/'+f))
 (P/'CHANGES_280.patch').write_text(''.join(patch))
 launch={k:sha((P/k).read_bytes()) for k in m['launch_sha256'] if k!=OLD};launch[NEW]=sha((P/NEW).read_bytes())
 for k in (*add_code,*mirrors,'test265.py','test275.py','test279.py'):launch[k]=sha((P/k).read_bytes())
 info={**m,'destination':'SEND_TO_EMBODIMENT: development hold, DO NOT PLAY','correspondence':'280','input_archive_sha256':sha(BASE.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/NEW).read_bytes()),'changed_scripts':sorted(changed),'unchanged_scripts':46-len(changed),'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'bridge_build':280,'native_verified':False,'release_hold':True,'bridge_disabled':False,'selected_integration_tests':447,'new_tests':23,'inherited_integration_tests':424,'reference_ledger_tests':31,'reference_durable_tests':25,'native_report_audit_tests':7,'historical_280':{'sweep':'incomplete with failures/errors','separate_legacy_checks':46,'failures':13,'errors':15},'launch_sha256':launch,'active_features':['HK279 full world retained; fair ready terrain demand and transient retries, resource approach alternative continuity, sparse stack and funded projection reconciliation, exact advice admission and selection continuity, UTC host/inference correlation.','Optional isolated physical checkpoint path, disabled in shared held world; developer-only prepare and loopback service.'],'not_integrated':['Native GPU crash root cause/stability, native detour and facility productivity, measured real Qwen participation, native physical checkpoint capture/restart and ordinary player persistence remain unqualified.']}
 for f in ('MANIFEST_280.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 import prepare_native_280 as prep,local_checkpoint
 with tempfile.TemporaryDirectory() as td:
  dest=Path(td)/'variants';out=prep.prepare(P,dest);assert len(out)==2
  for fname,flag in [('A_full_world_no_inference.rbxlx',True),('B_full_world_mixed_inference.rbxlx',False)]:
   vv=E.parse(str(dest/fname));ss={k:s.text or '' for k,s in scripts(vv).items()};assert {k for k in new if new[k]!=ss[k]}=={'ServerScriptService/HeelKawnWorld'}
   assert ss['ServerScriptService/HeelKawnWorld']==prep.variant(new['ServerScriptService/HeelKawnWorld'],flag)
   for s in scripts(vv).values():s.text='SOURCE'
   assert E.tostring(vv,method='c14n')==E.tostring(v,method='c14n')
  private=Path(td)/'private';place=local_checkpoint.prepare(private);vv=E.parse(str(place));ss={k:s.text or '' for k,s in scripts(vv).items()};assert {k for k in new if new[k]!=ss[k]}=={'ServerScriptService/HeelKawnWorld','ServerStorage/HeelKawn/Config'}
  token=(private/'local_checkpoint_token.txt').read_text();assert len(token)==64 and ss['ServerStorage/HeelKawn/Config']==new['ServerStorage/HeelKawn/Config'].replace('Config.LOCAL_CHECKPOINT_TOKEN = nil','Config.LOCAL_CHECKPOINT_TOKEN = "'+token+'"',1)
  assert ss['ServerScriptService/HeelKawnWorld']==prep.variant(new['ServerScriptService/HeelKawnWorld'],True)
  assert local_checkpoint.Store(private/'physical.sqlite3').load()[0]==0
  for s in scripts(vv).values():s.text='SOURCE'
  assert E.tostring(vv,method='c14n')==E.tostring(v,method='c14n')
 msg='PASS: 5 scripts updated, 41 unchanged; non-source XML identical canonically; WorldGeo, Celestial, Person and Construction byte-identical; all 161 Genesis hashes verified; active mirrors synchronized; matched developer variants and isolated checkpoint place/database prepared offline; private token and DB excluded.'
 (P/'BUILD_280_RESULTS.txt').write_text(msg+'\n');print(msg)
 names={n for n in z.namelist() if not n.endswith('/') and n not in (OLD,'SHA256SUMS.txt')}
 names.update([NEW,'CHANGES_280.patch','MANIFEST_280.json','BUILD_280_RESULTS.txt','START_HERE_280.md','FAMILY_HANDOFF_280.md','OFFICIAL_CORRESPONDENCE_280.md','VERIFICATION_280.md','NATIVE_280_CHECK.md','PROMPT_TO_EMBODIMENT_280.txt',*add_code,*[p.name for p in P.glob('TEST_280_*.txt')]])
 assert not any('Resident_Minds' in n or '__pycache__' in n or n.endswith('.sqlite3') or n.endswith('local_checkpoint_token.txt') for n in names)
 (P/'SHA256SUMS.txt').write_text(''.join(f'{sha((P/n).read_bytes())}  {n}\n' for n in sorted(names)));names.add('SHA256SUMS.txt')
 with zipfile.ZipFile(OUT,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as o:
  for n in sorted(names):o.write(P/n,n)
with zipfile.ZipFile(OUT) as z:
 assert z.testzip() is None and set(z.namelist())==names
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 assert all(sha(z.read(n))==h for n,h in info['launch_sha256'].items());assert [n for n in z.namelist() if n.endswith('.rbxlx')]==[NEW]
 print(f'PASS: {OUT.name}, {len(names)} entries, {len(names)-1} SHA-256 checks, {OUT.stat().st_size:,} bytes')
