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
assert manifest['correspondence']==314
place=root/manifest['canonical_place']
assert list(root.glob('*.rbxlx'))==[place]
digest=lambda b:hashlib.sha256(b).hexdigest()
assert digest(place.read_bytes())==manifest['candidate_sha256']
nodes=xml.parse(place)
sources=[node.text or '' for node in nodes.iter('ProtectedString') if node.get('name')=='Source']
assert sorted(digest(s.encode()) for s in sources)==sorted(manifest['source_sha256'].values())
files=list((root/'Complete_Embedded_Source').rglob('*.luau'))
assert len(files)==len(sources)==70
for p in files+[root/'NATIVE_PROBE_314.luau',root/'NATIVE_PROBE_312.luau',root/'ASSET_LOOKUP_313.luau']:
 print("compile",p.name)
 run(adapt(p.read_text(encoding='utf-8')),execute=False)
for name,expected in manifest['source_sha256'].items():
 assert digest((root/'Complete_Embedded_Source'/(name+'.luau')).read_bytes())==expected,name
print("PASS one place, 70 source matches, 70 adapted scripts and three optional native probes compiled without execution")
for f in root.glob('*.py'):
 ast.parse(f.read_text(encoding='utf-8-sig'),filename=f.name)
print('PASS top-level Python syntax')
body='\n'.join(sources)
assert 'HK314-CommonGround' in body
assert not re.search(r'rbxassetid://203785492\b',place.read_text())
for marker in ('function L.assign','function L.execute','function L.review','t.life.signed(i,x,row,tick)','function S.advance','function L.wild','function C.start','function K.grown','function A.tree','function Construction.doorGuide','function M.duration','HKDiag.town.life.assign','HKDiag.town.life.execute','function L.listen','function C.move','function K.death','M.options','local function villageBook','function L.irrigate'):
 assert marker in body,marker
import wave
for f in ('fire','village','hooves','steps'):
 with wave.open(str(root/'Sound'/(f+'.wav')),'rb') as w:
  assert w.getnchannels()==1 and w.getsampwidth()==2 and w.getframerate()==24000 and w.getnframes()>24000
print("PASS HK314 wiring markers, exact asset URL absent, four PCM headers")
print("PASS",verify(root),"immutable release hashes")
# Static linkage checks only. No artificial observations or residents are created.
def source(name):return (root/'Complete_Embedded_Source'/'ServerStorage'/'HeelKawn'/(name+'.luau')).read_text(encoding='utf-8')
life,kin,packs,mind,steward=[source(k) for k in ('VillageLife','VillageKin','Caravans','ResidentMind','Stewardship')]
for name in ('well','mill','packTrade','depot','experiment','inspectBench','press','supplies'):
 assert 'plan("'+name+'"' in mind,name
 assert name+'="Works"' in steward,name
 assert '"'+name+'"' in life,name
assert 'a.partner==partner' in mind and 'a.partner==partner' in steward
assert 'a.home==i' in mind and 'a.home==i' in steward
assert 'a.forResident==who' in mind and 'a.forResident==who' in steward
assert 'trial.withdrawn=text' in life and 'a.note=a.withdrawn' in mind
assert 't.steward.advance(i,"packTrade",tick,r.sender,j)' in packs
assert 't.steward.advance(i,"press",tick,p.identityKey)' in kin
assert 'untilTick=expires' in source('Conclave')
for m in ('VillageLife','VillageArt','VillageKin','Caravans'):
 assert 'require(script.Parent.'+m+')' in body or 'require(ServerStorage.HeelKawn.'+m+')' in body,m
for r in ('ledger','freight','charter','give'):
 assert '"'+r+'"' in source('Township') and '"'+r+'"' in next(f for f in files if f.stem=='FirstLight').read_text(encoding='utf-8')
for a in ('plan','choice','duration','open','review','options'):
 assert 'function M.'+a+'(' in mind
assert 'HeelKawn_314_CommonGround.rbxlx' in (root/'launch_heelkawn.py').read_text(encoding='utf-8')
print('PASS static checks for 8 workshop and trade actions, 4 register commands, model agenda, vote expiry, worker and partner matching')
