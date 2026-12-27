from pathlib import Path
from lxml import etree as E
import zipfile,hashlib,json,difflib,sys
P=Path(__file__).resolve().parent;sha=lambda b:hashlib.sha256(b).hexdigest();base=Path(sys.argv[1]);oldname='HeelKawn_258K_Measured_Storage.rbxlx';newname='HeelKawn_259_Comparable_Experience.rbxlx'
expected={'ServerScriptService/HeelKawnWorld','ServerStorage/HeelKawn/Person','ServerStorage/HeelKawn/CreatorBoard'}
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();n=[]
  while x is not None and x.tag=='Item':
   n.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(n));assert k not in d;d[k]=s
 return d
with zipfile.ZipFile(base) as z:
 assert z.testzip() is None
 manifest=json.loads(z.read('MANIFEST_258K.json'));raw=z.read(oldname);assert sha(raw)==manifest['candidate_sha256']
 t=E.fromstring(raw);m=scripts(t);old={k:v.text or '' for k,v in m.items()};assert len(old)==46
 assert all(z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s and sha(s.encode())==manifest['source_sha256'][k] for k,s in old.items())
 new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in m};assert {k for k in m if new[k]!=old[k]}==expected
 for k in expected:m[k].text=E.CDATA(new[k])
 E.ElementTree(t).write(str(P/newname),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(P/newname));assert {k:s.text or '' for k,s in scripts(v).items()}==new
 a=E.fromstring(raw)
 for q in (a,v):
  for item in scripts(q).values():item.text='SOURCE'
 assert E.tostring(a,method='c14n')==E.tostring(v,method='c14n')
 g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items())
 ref=[k for k in z.namelist() if k.startswith('Review/') and not k.endswith('/')];assert all((P/k).read_bytes()==z.read(k) for k in ref)
 files=['Complete_Embedded_Source/'+k+'.luau' for k in sorted(expected)]+['model_bridge.py','project_reasoning.py','launch_heelkawn.py','test254.py','test258.py','test259.py','build259.py','upgrade259.py','extend259.py','custody259.py','CreatorBoard.luau','host_candidate/HeelKawnWorld.luau','host_candidate/CreatorBoard.luau']
 patch=[]
 for f in files:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_text().splitlines(True),fromfile='HK258K/'+f if prior else '/dev/null',tofile='HK259/'+f))
 (P/'CHANGES_259.patch').write_text(''.join(patch))
 info={**manifest,'destination':'intelligence development conversation','correspondence':'259','input_archive_sha256':sha(base.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/newname).read_bytes()),'changed_scripts':sorted(expected),'unchanged_scripts':43,'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'bridge_build':25900,'native_verified':False,'selected_integration_tests':188,'inherited_integration_tests':169,'new_tests':19,'reference_ledger_tests':31,'reference_durable_tests':25,'legacy_regression_failures':10,'legacy_regression_errors':9,'active_features':manifest['active_features']+['run-local mining node incarnation and hand/tool committed samples','bounded matched per-commit mining comparisons without causal claim','cooking input/output and energy observations','paid bench output creator, creation tick and body/control scope','exact tool drop/pickup paired membership observations','bounded retention of older opposite-mode mining sample']}
 for f in ('MANIFEST_259.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 print(f'PASS: 46 embedded scripts; 3 changed, 43 unchanged; equivalent non-source XML; 161 Genesis files and {len(ref)} reference files preserved.')
 print('Input archive sha256:',sha(base.read_bytes()));print('World sha256:',info['candidate_sha256'])
