"""Rebuild HK257 from original 256-I response and final embedded sources."""
from pathlib import Path
from lxml import etree as E
import zipfile,hashlib,json,difflib,sys
P=Path(__file__).resolve().parent
base=Path(sys.argv[1]); sha=lambda b:hashlib.sha256(b).hexdigest()
oldname='HeelKawn_256_Payment_Continuity.rbxlx';newname='HeelKawn_257_Route_Continuity.rbxlx'
expected={'ServerScriptService/HeelKawnWorld','ServerStorage/HeelKawn/Construction'}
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
 manifest=json.loads(z.read('MANIFEST_256.json')); incoming=json.loads(z.read('MANIFEST_256I.json'))
 for k,h in incoming['files'].items():assert sha(z.read(k))==h,k
 raw=z.read(oldname);assert sha(raw)==manifest['candidate_sha256']=='30083fe759260009f6f26ecd873fb6edbfc77c20aeb836a8e2da7445ac9dcc5d'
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
 assert all(sha((P/k).read_bytes())==h for k,h in incoming['files'].items() if k.startswith('Review/HK256I/'))
 patch=[]
 for k in sorted(expected):patch.extend(difflib.unified_diff(old[k].splitlines(True),new[k].splitlines(True),fromfile='HK256I/'+k,tofile='HK257/'+k))
 for f in ('project_reasoning.py','model_bridge.py','launch_heelkawn.py','test254.py','test255.py'):
  patch.extend(difflib.unified_diff(z.read(f).decode().splitlines(True),(P/f).read_text().splitlines(True),fromfile='HK256I/'+f,tofile='HK257/'+f))
 for f in ('test257.py','build257.py'):
  patch.extend(difflib.unified_diff([], (P/f).read_text().splitlines(True),fromfile='/dev/null',tofile='HK257/'+f))
 (P/'CHANGES_257.patch').write_text(''.join(patch))
 info={'destination':'intelligence development conversation','correspondence':257,'input_archive_sha256':sha(base.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/newname).read_bytes()),'changed_scripts':sorted(expected),'unchanged_scripts':44,'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'wire_protocol':242,'bridge_build':257,'exact_decision_default':True,'native_verified':False,'genesis_files_verified':len(g),'selected_integration_tests':114,'new_tests':14,'reference_ledger_tests':31,'reference_durable_tests':25,'active_features':manifest['active_features']+['full search-domain retention for journaled distant construction changes','pre/post carried artifact membership on paid tool output','bridge revalidation of artifact membership'],'not_integrated':['global exclusive material holds','durable v2 evidence transport/host outbox'],'reference_only':manifest['reference_only']+['Review/HK256I/durable_evidence.py']}
 for f in ('MANIFEST_257.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2)+'\n')
print('PASS: 46 embedded scripts, 2 changed, 44 unchanged; non-source XML equivalent; 161 Genesis hashes match; 256-I reference preserved.')
