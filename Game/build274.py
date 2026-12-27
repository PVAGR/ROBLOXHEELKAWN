from pathlib import Path
from lxml import etree as E
import hashlib,zipfile,json,sys,difflib
P=Path(__file__).resolve().parent
BASE=Path(sys.argv[1]); RESTORE=Path(sys.argv[2]); OUT=Path(sys.argv[3]); OLD='HeelKawn_273_Continuous_Play.rbxlx'; ORIG='HeelKawn_268_Local_Hearths.rbxlx'; NEW='HeelKawn_274_Restored_World.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();n=[]
  while x is not None and x.tag=='Item':n.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(n));assert k not in d;d[k]=s
 return d
def checked(z,num,place):
 assert z.testzip() is None
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 m=json.loads(z.read(f'MANIFEST_{num}.json'));raw=z.read(place);assert sha(raw)==m['candidate_sha256']
 a=E.fromstring(raw);d={k:v.text or '' for k,v in scripts(a).items()};assert len(d)==46
 assert all(z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s and sha(s.encode())==m['source_sha256'][k] for k,s in d.items())
 return m,raw,d
with zipfile.ZipFile(BASE) as z,zipfile.ZipFile(RESTORE) as r:
 m,raw,old=checked(z,273,OLD);rm,rr,orig=checked(r,268,ORIG)
 a=E.fromstring(rr);src=scripts(a);new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in src}
 changed={k for k in old if old[k]!=new[k]};restored_changes={k for k in orig if orig[k]!=new[k]}
 assert restored_changes=={'ServerScriptService/HeelKawnWorld','ServerStorage/HeelKawn/Config','ServerStorage/HeelKawn/EnvironmentAlignment','StarterPlayer/StarterPlayerScripts/HeelKawnAmbience','StarterPlayer/StarterPlayerScripts/HeelKawnDreamVeil','StarterPlayer/StarterPlayerScripts/HeelKawnPlayerUI'},restored_changes
 for k in new:src[k].text=E.CDATA(new[k])
 shadows=a.xpath('//Item[@class="Lighting"]/Properties/bool[@name="GlobalShadows"]');assert len(shadows)==1 and shadows[0].text=='true';shadows[0].text='false'
 E.ElementTree(a).write(str(P/NEW),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(P/NEW));assert {k:s.text or '' for k,s in scripts(v).items()}==new
 # Only intentional rendering property change from the full-world baseline; identical terrain blob.
 original=E.fromstring(rr)
 for q in (original,v):
  for s in scripts(q).values():s.text='SOURCE'
  q.xpath('//Item[@class="Lighting"]/Properties/bool[@name="GlobalShadows"]')[0].text='false'
 assert E.tostring(original,method='c14n')==E.tostring(v,method='c14n'),'Unexpected non-source change relative to HK268'
 g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items())
 assert all(new[k]==orig[k] for k in ('ServerStorage/HeelKawn/WorldGeo','ServerStorage/HeelKawn/Celestial','ServerStorage/HeelKawn/GenesisBrain'))
 files=['Complete_Embedded_Source/'+k+'.luau' for k in sorted(changed)]+['model_bridge.py','launch_heelkawn.py','controlled_launch.py','verify_release.py','START_HEELKAWN.bat','START_HEELKAWN_HTTPS.bat','RECONNECT_CURRENT_WORLD.bat','upgrade274.py','build274.py','test274.py']
 patch=[]
 for f in files:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_text().splitlines(True),fromfile='HK273/'+f if prior else '/dev/null',tofile='HK274/'+f))
 (P/'CHANGES_274.patch').write_text(''.join(patch))
 launch={k:sha((P/k).read_bytes()) for k in m['launch_sha256'] if k!=OLD};launch[NEW]=sha((P/NEW).read_bytes())
 for k in ('test274.py','upgrade274.py','build274.py'):launch[k]=sha((P/k).read_bytes())
 info={**m,'destination':'Creator: restored world normal local play candidate','correspondence':'274','input_archive_sha256':sha(BASE.read_bytes()),'restoration_archive_sha256':sha(RESTORE.read_bytes()),'base_sha256':sha(raw),'restoration_place_sha256':sha(rr),'candidate_sha256':sha((P/NEW).read_bytes()),'changed_scripts':sorted(changed),'unchanged_scripts':46-len(changed),'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'bridge_build':274,'native_verified':False,'selected_integration_tests':353,'new_tests':10,'inherited_integration_tests':343,'reference_ledger_tests':31,'reference_durable_tests':25,'launch_sha256':launch,'active_features':['Original HK268 revision-12 regional migration, celestial trees and Dreamland, gameplay and ordinary saves, normal local Ollama GPU/CPU automatic placement, no fixed session duration, no mouse wheel hotbar cycling, individual job timeout backoff.'],'not_integrated':['Native full-map generation and long-session graphics stability unverified; original terrain revision 7 is upgraded at runtime. Global shadows, redundant distant weather and floor cosmetic repaint disabled. No model or world state from user machine included.']}
 for f in ('MANIFEST_274.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 msg=f'PASS: {len(changed)} changed relative to HK273, {46-len(changed)} unchanged; 6 changed relative to original full HK268; original WorldGeo/Celestial/GenesisBrain unchanged; HK268 terrain and non-source XML preserved except GlobalShadows; 161 Genesis originals intact.'
 print(msg);(P/'BUILD_274_RESULTS.txt').write_text(msg+'\n')
 names={n for n in z.namelist() if not n.endswith('/') and n not in (OLD,'SHA256SUMS.txt')}
 names.update([NEW,'CHANGES_274.patch','MANIFEST_274.json','BUILD_274_RESULTS.txt','START_HERE_274.md','FAMILY_HANDOFF_274.md','OFFICIAL_CORRESPONDENCE_274.md','VERIFICATION_274.md','NATIVE_274_CHECK.md','TEST_274_NEW.txt','TEST_274_REGRESSION.txt','TEST_274_REFERENCE.txt','test274.py','build274.py','upgrade274.py'])
 (P/'SHA256SUMS.txt').write_text(''.join(f'{sha((P/n).read_bytes())}  {n}\n' for n in sorted(names)));names.add('SHA256SUMS.txt')
 with zipfile.ZipFile(OUT,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as o:
  for n in sorted(names):o.write(P/n,n)
with zipfile.ZipFile(OUT) as z:
 assert z.testzip() is None and set(z.namelist())==names
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 assert all(sha(z.read(n))==h for n,h in info['launch_sha256'].items())
 assert [n for n in z.namelist() if n.endswith('.rbxlx')]==[NEW]
 print(f'PASS: {OUT.name}, {len(names)} entries, {len(names)-1} SHA-256 checks, {OUT.stat().st_size:,} bytes')
