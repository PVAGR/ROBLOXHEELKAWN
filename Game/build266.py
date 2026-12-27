"""Rebuild HK266 from a verified HK265 ZIP and the supplied current embedded source."""
from pathlib import Path
from lxml import etree as E
import zipfile,hashlib,json,difflib,sys
P=Path(__file__).resolve().parent
base=Path(sys.argv[1]);oldname='HeelKawn_265_Quarry_Controls.rbxlx';newname='HeelKawn_266_Settlement_Hearths.rbxlx'
sha=lambda b:hashlib.sha256(b).hexdigest()
expected={'StarterPlayer/StarterPlayerScripts/Chronicle', 'ServerStorage/HeelKawn/CreatorBoard', 'ServerStorage/HeelKawn/ConstructionMind', 'ServerStorage/HeelKawn/Config', 'StarterPlayer/StarterPlayerScripts/HeelKawnInterface', 'ServerScriptService/HeelKawnWorld'}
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
 manifest=json.loads(z.read('MANIFEST_265.json'));raw=z.read(oldname);assert sha(raw)==manifest['candidate_sha256']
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
 for k in ('project_reasoning.py','studio_transport.py','host_provenance.py'):
  assert (P/k).read_bytes()==z.read(k)
 files=['Complete_Embedded_Source/'+k+'.luau' for k in sorted(expected)]+['model_bridge.py','experience_context.py','launch_heelkawn.py','verify_release.py','test266.py','build266.py','package266.py']
 patch=[]
 for f in files:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_text().splitlines(True),fromfile='HK265/'+f if prior else '/dev/null',tofile='HK266/'+f))
 (P/'CHANGES_266.patch').write_text(''.join(patch))
 launch={k:sha((P/k).read_bytes()) for k in manifest['launch_sha256'] if k!=oldname};launch[newname]=sha((P/newname).read_bytes())
 # Only the actual launcher, verifier and model bridge may differ from old immutable non-place files.
 assert {k for k,h in manifest['launch_sha256'].items() if k!=oldname and launch[k]!=h}=={'launch_heelkawn.py','verify_release.py','model_bridge.py','experience_context.py'}
 info={**manifest,'destination':'Intelligence-development branch; response requested before next play release','correspondence':'266','input_archive_sha256':sha(base.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/newname).read_bytes()),'changed_scripts':sorted(expected),'unchanged_scripts':46-len(expected),'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'bridge_build':266,'native_verified':False,'selected_integration_tests':314,'inherited_integration_tests':301,'new_tests':13,'reference_ledger_tests':31,'reference_durable_tests':25,'launch_sha256':launch,'active_features':manifest['active_features']+['new residential spacing and private yard planning reserves; shared village center','fuel-paid public hearth warmth, voluntary gathering and measured evidence','bounded multi-cut quarry sessions and resource exploration','surplus-only donations and readable chronicle preview','bounded standing search service']}
 for f in ('MANIFEST_266.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 print(f'PASS: 46 embedded scripts; {len(expected)} changed, {46-len(expected)} unchanged; equivalent non-source XML; 161 Genesis files and {len(ref)} reference files preserved. Bridge and recall classification changed intentionally; transport unchanged.')
 print('Input archive SHA256:',sha(base.read_bytes()));print('World SHA256:',info['candidate_sha256'])
