"""Rebuild exact final place from the original HK254-G archive and final embedded sources."""
from pathlib import Path
from lxml import etree as E
import zipfile,hashlib,json,difflib,sys
P=Path(__file__).resolve().parent
base=Path(sys.argv[1]) if len(sys.argv)>1 else P.parent/'GPT_HEELKAWN_254G_INTELLIGENCE_RESPONSE.zip'
oldname='HeelKawn_254_Project_Continuity.rbxlx';newname='HeelKawn_255_Measured_Development.rbxlx'
expected={'ServerScriptService/HeelKawnWorld','ServerStorage/HeelKawn/Construction','ServerStorage/HeelKawn/CreatorBoard'}
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
    d={}
    for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
        x=s.getparent().getparent();n=[]
        while x is not None and x.tag=='Item':
            n.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
        k='/'.join(reversed(n));assert k not in d;d[k]=s
    return d
assert sha(base.read_bytes())=='d27d88f3a01d7f57f994de1bc8c5530f42d4f88950449fa5af597b2b61c496b6'
with zipfile.ZipFile(base) as z:
    assert z.testzip() is None
    raw=z.read(oldname);assert sha(raw)==json.loads(z.read('MANIFEST_254G.json'))['unchanged_world_sha256']
    t=E.fromstring(raw);m=scripts(t);old={k:v.text or '' for k,v in m.items()};assert len(old)==46
    assert all(z.read('Complete_Embedded_Source/'+k+'.luau').decode()==s for k,s in old.items())
    new={k:(P/'Complete_Embedded_Source'/(k+'.luau')).read_text() for k in m}
    assert {k for k in m if new[k]!=old[k]}==expected
    for k in expected:m[k].text=E.CDATA(new[k])
    E.ElementTree(t).write(str(P/newname),encoding='utf-8',xml_declaration=False)
    v=E.parse(str(P/newname));assert {k:s.text or '' for k,s in scripts(v).items()}==new
    a=E.fromstring(raw)
    for q in (a,v):
        for item in scripts(q).values():item.text='SOURCE'
    assert E.tostring(a,method='c14n')==E.tostring(v,method='c14n')
    g=json.loads(z.read('GENESIS_SOURCE_MANIFEST.json'))['source_sha256'];assert len(g)==161 and all(sha((P/'Genesis_Source'/k).read_bytes())==h for k,h in g.items())
    patches=[]
    for k in sorted(expected):patches.extend(difflib.unified_diff(old[k].splitlines(True),new[k].splitlines(True),fromfile='HK254G/'+k,tofile='HK255/'+k))
    for f in ('model_bridge.py','project_reasoning.py','launch_heelkawn.py','test253.py','test254.py'):
        patches.extend(difflib.unified_diff(z.read(f).decode().splitlines(True),(P/f).read_text().splitlines(True),fromfile='HK254G/'+f,tofile='HK255/'+f))
    patches.extend(difflib.unified_diff([], (P/'test255.py').read_text().splitlines(True),fromfile='/dev/null',tofile='HK255/test255.py'))
    (P/'CHANGES_255.patch').write_text(''.join(patches))
    excluded={k:sha(z.read(k)) for k in z.namelist() if k.lower().endswith('.zip')}
    info={'input_archive_sha256':sha(base.read_bytes()),'base_sha256':sha(raw),'candidate_sha256':sha((P/newname).read_bytes()),'changed_scripts':sorted(expected),'unchanged_scripts':43,'source_sha256':{k:sha(s.encode()) for k,s in new.items()},'wire_protocol':242,'bridge_build':255,'exact_decision_default':True,'native_verified':False,'status':'live host evidence and scoped material protection; native verification pending','genesis_files_verified':len(g),'selected_integration_tests':92,'reference_ledger_tests':31,'reference_only':['Review/HK254G/allocation.py','Review/HK254G/lifecycle.py'],'historical_nested_archives_excluded_from_delivery':excluded,'active_features':['selected unpaid furniture material protection','stale linked furnishing rejection','personal paid placement observation','completed geometry observation','ray confirmed facility access observation','paid bench output observation','bounded evidence projection','254-G selected project tradeoffs']}
    for f in ('MANIFEST_255.json','MANIFEST.json'):(P/f).write_text(json.dumps(info,indent=2))
print('PASS: pinned HK254-G; 46 scripts, 3 changed, 43 unchanged; non-source XML equivalent; 161 Genesis hashes match.')
