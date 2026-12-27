"""Compile only. Never open a world, execute a Lua function or contact a model."""
import ast,hashlib,json,re,sys
from pathlib import Path
from xml.etree import ElementTree as xml
root=Path(__file__).resolve().parent
sys.path.insert(0,str(root/'Merge_FirstLight'/'Tests'))
from portable import adapt
from lua_test_harness import run
from verify_release import verify
manifest=json.loads((root/'MANIFEST_UNIFIED.json').read_bytes())
assert manifest['correspondence']==313
place=root/manifest['canonical_place']
assert list(root.glob('*.rbxlx'))==[place]
digest=lambda b:hashlib.sha256(b).hexdigest()
assert digest(place.read_bytes())==manifest['candidate_sha256']
nodes=xml.parse(place)
sources=[node.text or '' for node in nodes.iter('ProtectedString') if node.get('name')=='Source']
assert sorted(digest(s.encode()) for s in sources)==sorted(manifest['source_sha256'].values())
files=list((root/'Complete_Embedded_Source').rglob('*.luau'))
assert len(files)==len(sources)==66
for p in files+[root/'NATIVE_PROBE_312.luau',root/'ASSET_LOOKUP_313.luau']:
 run(adapt(p.read_text(encoding='utf-8')),execute=False)
for name,expected in manifest['source_sha256'].items():
 assert digest((root/'Complete_Embedded_Source'/(name+'.luau')).read_bytes())==expected,name
print("PASS one place, 66 source matches, 66 adapted scripts and two optional native probes compiled without execution")
for f in root.glob('*.py'):
 ast.parse(f.read_text(encoding='utf-8-sig'),filename=f.name)
print('PASS top-level Python syntax')
text=(root/'IMPROVEMENTS_313.md').read_text(encoding='utf-8')
assert [int(n) for n in re.findall(r'^(\d+)\. ',text,re.M)]==list(range(1,184))
body='\n'.join(sources)
assert 'HK313-CommonGround' in body and 'HK312-CommonGround' not in body
assert 'function T.restoreBench(' in body and 'function Survival.restoreBenchStep(' in body
assert 'function M.options(' in body and 'function M.choice(' in body
assert 'local finished=a.done or' in body and 'a.forResident==who' in body
for s in ('here is where we landed','supply the workshops with locally won materials','good jobs done on it soon'):
 assert s not in body,s
print('PASS 183 numbered changes, version, active council, household, repair and completion markers')
print('PASS',verify(root),'release hashes')
