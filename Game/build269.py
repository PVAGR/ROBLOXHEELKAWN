from pathlib import Path
from lxml import etree as E
import hashlib,json,zipfile,difflib,sys
P=Path(__file__).resolve().parent;base=Path(sys.argv[1]);oldname='HeelKawn_268_Local_Hearths.rbxlx';newname='DO_NOT_OPEN_HK269_STABILITY_DIAGNOSTIC.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();n=[]
  while x is not None and x.tag=='Item':n.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(n));assert k not in d;d[k]=s
 return d
expected={'ServerScriptService/HeelKawnWorld','ServerScriptService/HeelKawnDuplication','ServerStorage/HeelKawn/Config','ServerStorage/HeelKawn/EnvironmentAlignment','ServerStorage/HeelKawn/GenesisBrain','StarterPlayer/StarterPlayerScripts/HeelKawnAmbience','StarterPlayer/StarterPlayerScripts/HeelKawnDreamVeil'}
with zipfile.ZipFile(base) as z:
 assert z.testzip() is None
 for row in z.read('SHA256SUMS.txt').decode().splitlines():
  h,n=row.split('  ',1);assert sha(z.read(n))==h,n
 manifest=json.loads(z.read('MANIFEST_268.json'));raw=z.read(oldname);assert sha(raw)==manifest['candidate_sha256']
 t=E.fromstring(raw);m=scripts(t);old={k:v.text or '' for k,v in m.items()};assert len(old)==46
 assert all(z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s and sha(s.encode())==manifest['source_sha256'][k] for k,s in old.items())
 new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in m};assert {k for k in m if new[k]!=old[k]}==expected
 for k in expected:m[k].text=E.CDATA(new[k])
 render=[]
 def setprop(cls,name,value):
  p=t.xpath('//Item[@class=$c]/Properties/*[@name=$n]',c=cls,n=name);assert len(p)==1,(cls,name,len(p));render.append([cls,name,p[0].text,value]);p[0].text=value
 for cls,name,value in [('Workspace','StreamingMinRadius','128'),('Workspace','StreamingTargetRadius','512'),('Terrain','Decoration','false'),('Terrain','WaterReflectance','0.1'),('Terrain','WaterWaveSize','0'),('Terrain','WaterWaveSpeed','0'),('Lighting','GlobalShadows','false'),('Lighting','PrioritizeLightingQuality','false'),('Lighting','EnvironmentSpecularScale','0'),('SunRaysEffect','Enabled','false'),('BloomEffect','Enabled','false')]:setprop(cls,name,value)
 E.ElementTree(t).write(str(P/newname),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(P/newname));assert {k:s.text or '' for k,s in scripts(v).items()}==new
 a=E.fromstring(raw)
 for cls,name,before,after in render:
  x=v.xpath('//Item[@class=$c]/Properties/*[@name=$n]',c=cls,n=name)[0];assert x.text==after;x.text=before
 for q in (a,v):
  for item in scripts(q).values():item.text='SOURCE'
 assert E.tostring(a,method='c14n')==E.tostring(v,method='c14n'),'Unexpected non-source changes'
 g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items())
 files=['Complete_Embedded_Source/'+k+'.luau' for k in sorted(expected)]+['model_bridge.py','launch_heelkawn.py','verify_release.py','START_HEELKAWN.bat','START_HEELKAWN_HTTPS.bat','RECONNECT_CURRENT_WORLD.bat','COLLECT_CRASH_EVIDENCE.py','COLLECT_CRASH_EVIDENCE.bat','test269.py','build269.py','upgrade269.py','package269.py']
 patch=[]
 for f in files:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_text().splitlines(True),fromfile='HK268/'+f if prior else '/dev/null',tofile='HK269/'+f))
 (P/'CHANGES_269.patch').write_text(''.join(patch))
 launch={k:sha((P/k).read_bytes()) for k in manifest['launch_sha256'] if k!=oldname};launch[newname]=sha((P/newname).read_bytes())
 for k in ['COLLECT_CRASH_EVIDENCE.py','COLLECT_CRASH_EVIDENCE.bat','START_HEELKAWN_HTTPS.bat','RECONNECT_CURRENT_WORLD.bat']:launch[k]=sha((P/k).read_bytes())
 info={**manifest,'destination':'Creator: crash evidence collection only; DO NOT PLAY','correspondence':'269','input_archive_sha256':sha(base.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/newname).read_bytes()),'changed_scripts':sorted(expected),'unchanged_scripts':46-len(expected),'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'bridge_build':268,'bridge_disabled':True,'exact_decision_default':False,'native_verified':False,'selected_integration_tests':352,'inherited_integration_tests':343,'new_tests':9,'reference_ledger_tests':31,'reference_durable_tests':25,'launch_sha256':launch,'render_property_changes':render,'active_features':['Crash evidence collector only; world startup deliberately held. Diagnostic source retains existing implementation but pauses model and terrain mutation.'],'preserved_features_from_268':manifest['active_features']}
 for f in ('MANIFEST_269.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 print(f'PASS: 46 embedded scripts; {len(expected)} changed, {46-len(expected)} unchanged; only {len(render)} whitelisted visual/streaming properties changed outside source; 161 Genesis files preserved; terrain grids unchanged.')
 print('Input archive SHA256:',sha(base.read_bytes()));print('World SHA256:',info['candidate_sha256'])
