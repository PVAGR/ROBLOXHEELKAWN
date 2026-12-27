"""Rebuild integrated candidate from unmodified HK257 input and final sources."""
from pathlib import Path
from lxml import etree as E
import zipfile,hashlib,json,difflib,sys
P=Path(__file__).resolve().parent; sha=lambda b:hashlib.sha256(b).hexdigest(); base=Path(sys.argv[1]);oldname='HeelKawn_257_Route_Continuity.rbxlx';newname='HeelKawn_257J_Host_Provenance.rbxlx'
expected={'ServerScriptService/HeelKawnWorld','ServerStorage/HeelKawn/GenesisBrain','ServerStorage/HeelKawn/Person','ServerStorage/HeelKawn/CreatorBoard'}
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
 manifest=json.loads(z.read('MANIFEST_257.json'));raw=z.read(oldname);assert sha(raw)==manifest['candidate_sha256']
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
 patch=[]
 files=['Complete_Embedded_Source/'+k+'.luau' for k in sorted(expected)]+['model_bridge.py','project_reasoning.py','launch_heelkawn.py','test254.py','host_provenance.py','test257j.py','build257j.py']
 files += [k for k in ('GenesisBrain.luau','CreatorBoard.luau','host_candidate/HeelKawnWorld.luau','host_candidate/CreatorBoard.luau') if k in z.namelist() and (P/k).read_bytes()!=z.read(k)]
 for f in files:
  prior=z.read(f).decode().splitlines(True) if f in z.namelist() else []
  patch.extend(difflib.unified_diff(prior,(P/f).read_text().splitlines(True),fromfile='HK257/'+f if prior else '/dev/null',tofile='HK257J/'+f))
 (P/'CHANGES_257J.patch').write_text(''.join(patch))
 info={**manifest,'destination':'embodiment development conversation','correspondence':'257J','input_archive_sha256':sha(base.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/newname).read_bytes()),'changed_scripts':sorted(expected),'unchanged_scripts':42,'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'bridge_build':25701,'native_verified':False,'selected_integration_tests':128,'new_tests':14,'reference_ledger_tests':31,'reference_durable_tests':25,'active_features':manifest['active_features']+['server-generated host lineage and fork provenance','host run registry consistency fence','physical observation run separation','submitted-batch-only legacy acknowledgement removal'],'not_integrated':['global exclusive material holds','durable v2 evidence transport/host outbox','authenticated host identity','atomic physical mutation persistence']}
 for f in ('MANIFEST_257J.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
 print(f'PASS: 46 embedded scripts; 4 changed, 42 unchanged; equivalent non-source XML; 161 Genesis files and {len(ref)} reference files preserved.')
