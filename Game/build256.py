"""Rebuild HK256 using the final source files and original 255-H archive."""
from pathlib import Path
from lxml import etree as E
import zipfile,hashlib,json,difflib,sys
P=Path(__file__).resolve().parent
base=Path(sys.argv[1])
sha=lambda b:hashlib.sha256(b).hexdigest()
oldname='HeelKawn_255_Measured_Development.rbxlx';newname='HeelKawn_256_Payment_Continuity.rbxlx'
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
 raw=z.read(oldname);assert sha(raw)=='02f7b621e25b29f11f724a2a13a3173477bcc8c5c10b1d8544cac406b79df762'
 t=E.fromstring(raw);m=scripts(t);old={k:v.text or '' for k,v in m.items()};assert len(old)==46
 assert all(z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s for k,s in old.items())
 new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in m};assert {k for k in m if new[k]!=old[k]}==expected
 for k in expected:m[k].text=E.CDATA(new[k])
 E.ElementTree(t).write(str(P/newname),encoding='utf-8',xml_declaration=False)
 v=E.parse(str(P/newname));assert {k:s.text or '' for k,s in scripts(v).items()}==new
 a=E.fromstring(raw)
 for q in (a,v):
  for item in scripts(q).values():item.text='SOURCE'
 assert E.tostring(a,method='c14n')==E.tostring(v,method='c14n')
 g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items())
 patch=[]
 for k in sorted(expected):patch.extend(difflib.unified_diff(old[k].splitlines(True),new[k].splitlines(True),fromfile='HK255H/'+k,tofile='HK256/'+k))
 for f in ('model_bridge.py','launch_heelkawn.py','test254.py'):
  patch.extend(difflib.unified_diff(z.read(f).decode().splitlines(True),(P/f).read_text().splitlines(True),fromfile='HK255H/'+f,tofile='HK256/'+f))
 for f in ('test256.py','build256.py'):
  patch.extend(difflib.unified_diff([], (P/f).read_text().splitlines(True),fromfile='/dev/null',tofile='HK256/'+f))
 (P/'CHANGES_256.patch').write_text(''.join(patch))
 info={'destination':'intelligence development conversation','correspondence':256,'input_archive_sha256':sha(base.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/newname).read_bytes()),'changed_scripts':sorted(expected),'unchanged_scripts':44,'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'wire_protocol':242,'bridge_build':256,'exact_decision_default':True,'native_verified':False,'genesis_files_verified':len(g),'selected_integration_tests':114,'reference_ledger_tests':31,'active_features':['255H physical stage comparison','scoped live competing placement debit guard','scoped live competing portable construction kit debit guard'],'not_integrated':['global exclusive material holds','durable exact evidence outbox'],'reference_only':['Review/HK255H/DebitGuard.luau','Review/HK254G/allocation.py','Review/HK254G/lifecycle.py']}
 for f in ('MANIFEST_256.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2))
print('PASS: 46 scripts, 2 changed, 44 unchanged; non-source XML equivalent; 161 Genesis hashes match.')
