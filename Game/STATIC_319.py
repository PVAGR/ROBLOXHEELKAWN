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
assert manifest['correspondence']==319
place=root/manifest['canonical_place']
assert list(root.glob('*.rbxlx'))==[place]
digest=lambda b:hashlib.sha256(b).hexdigest()
assert digest(place.read_bytes())==manifest['candidate_sha256']
nodes=xml.parse(place)
sources=[node.text or '' for node in nodes.iter('ProtectedString') if node.get('name')=='Source']
assert sorted(digest(s.encode()) for s in sources)==sorted(manifest['source_sha256'].values())
files=list((root/'Complete_Embedded_Source').rglob('*.luau'))
assert len(files)==len(sources)==77
for p in files+[root/'NATIVE_PROBE_315.luau',root/'NATIVE_PROBE_314.luau',root/'NATIVE_PROBE_312.luau',root/'ASSET_LOOKUP_313.luau']:
 print("compile",p.name)
 run(adapt(p.read_text(encoding='utf-8')),execute=False)
for name,expected in manifest['source_sha256'].items():
 assert digest((root/'Complete_Embedded_Source'/(name+'.luau')).read_bytes())==expected,name
print("PASS one place, 77 source matches, 77 adapted scripts and four optional native probes compiled without execution")
for f in root.glob('*.py'):
 ast.parse(f.read_text(encoding='utf-8-sig'),filename=f.name)
print('PASS top-level Python syntax')
body='\n'.join(sources)
assert 'HK315-BeyondTheVeil' in body
assert not re.search(r'rbxassetid://203785492\b',place.read_text())
for marker in ('function L.assign','function L.execute','function L.review','t.life.signed(i,x,row,tick)','function S.advance','function L.wild','function C.start','function K.grown','function A.tree','function Construction.doorGuide','function M.duration','HKDiag.town.life.assign','HKDiag.town.life.execute','function L.listen','function C.move','function K.death','M.options','local function villageBook','function L.irrigate'):
 assert marker in body,marker
import wave
for f in ('fire','village','hooves','steps'):
 with wave.open(str(root/'Sound'/(f+'.wav')),'rb') as w:
  assert w.getnchannels()==1 and w.getsampwidth()==2 and w.getframerate()==24000 and w.getnframes()>24000
print("PASS HK315 wiring markers, exact asset URL absent, four PCM headers")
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
assert 't.steward.advance(i,"packTrade",tick,r.sender,j,r.trace)' in packs
assert 't.steward.advance(i,"press",tick,p.identityKey)' in kin
assert 'untilTick=expires' in source('Conclave')
for m in ('VillageLife','VillageArt','VillageKin','Caravans'):
 assert 'require(script.Parent.'+m+')' in body or 'require(ServerStorage.HeelKawn.'+m+')' in body,m
for r in ('ledger','freight','charter','give'):
 assert '"'+r+'"' in source('Township') and '"'+r+'"' in next(f for f in files if f.stem=='FirstLight').read_text(encoding='utf-8')
for a in ('plan','choice','duration','open','review','options'):
 assert 'function M.'+a+'(' in mind
assert 'HeelKawn_315_BeyondTheVeil.rbxlx' in (root/'launch_heelkawn.py').read_text(encoding='utf-8')
print('PASS static checks for 8 workshop and trade actions, 4 register commands, model agenda, vote expiry, worker and partner matching')
# Cross-file checks for HK315. These inspect source, metadata and coverage only.
import itertools
modules=['Guilds','Underworks','Kharadum','Amarith','VeilCraft','GreatRange','Frontier']
for module in modules:
 assert 'ServerStorage/HeelKawn/'+module in manifest['source_sha256']
 assert 'require(script.Parent.'+module+')' in body
bridge=(root/'model_bridge.py').read_text(encoding='utf-8')
py=ast.parse(bridge)
vals={n.targets[0].id:ast.literal_eval(n.value) for n in py.body if isinstance(n,ast.Assign) and isinstance(n.targets[0],ast.Name) and n.targets[0].id in ('WATCH_TOPICS','WATCH_NAMES')}
veil=source('Amarith')
keepers=json.loads('['+re.search(r'local names=\{([^}]+)',veil).group(1)+']')
assert len(set(keepers))==8 and tuple(keepers)==vals['WATCH_NAMES']
assert set(vals['WATCH_TOPICS'])=={'Fields','Homes','Works','Repairs','Food','Shelter','Study','Restore','Journey','Delve'}
for key in ['worldSession','name','site','identity','tick','options','facts','previous','traceId','priority','fingerprint','watcher','observed','run']:
 assert key in veil and key in bridge,key
for marker in ['function WorldSave.keeperProof','HKDiag.town.veil.handle','T.veil.move(dt)','T.veil.step(tick)','T.veil.init(T,tick)','local function keepersPanel','T.range.raise()','review.traceId','r.observed==packet.tick','a.event={trace=a.trace','h.labor<24','t.raiseHall(i,p,tick)','d.charter.raiseHall(4,p,tick)','if j.raising then','if q.raising then','works.install(q.install,p,tick)','works.init(d,u,face,root)','X.init(D)','f.step(tick,V.advice)','if r.dig then return v(','h.shipment','t.veil.advice','watcherReview','return Range315.height','HKKeeperAt']:
 assert marker in body,marker
client=next(f for f in files if f.stem=='FirstLight').read_text()
for cmd in ['read','watch','people','deep','fly','home','back','mark','patrol','ask']:
 assert cmd+'=true' in veil and '"'+cmd+'"' in client
for key in ['model_bridge.py','keeper_proof_315.py','local_checkpoint.py','council_proof_301.py','launch_heelkawn.py','launch_unified.py']:
 assert key in manifest['launch_sha256'],key
assert 'op==\'keeper\'' in (root/'local_checkpoint.py').read_text()
assert 'verified_digest' in bridge and 'Amarith_Reviews.sqlite3' in bridge and 'watch_input(p)' in bridge
proof=(root/'keeper_proof_315.py').read_text()
for token in ('proof[\'actor\']','proof[\'tick\']','proof[\'action\']','proof[\'home\']','test[\'ends\']','row[\'traceId\']','read_db(path)','prompt[\'facts\']==facts'):assert token in proof
print("PASS eight keeper names, ten priority keys, seven new module bindings, ten UI commands, review and work evidence hooks")
# The chart union must cover each rectangular subregion exactly once.
regions=[tuple(map(int,r)) for r in re.findall(r'x0=(-?\d+),x1=(-?\d+),z0=(-?\d+),z1=(-?\d+)',source('WorldGeo'))]
shelf=source('GreatRange').split('function G.shelf',1)[1].split('function G.raise',1)[0]
regions+=[tuple(map(int,r)) for r in re.findall(r'\{(-?\d+),(-?\d+),(-?\d+),(-?\d+)\}',shelf)]
assert len(regions)==10
xs=sorted({x for r in regions for x in r[:2]});zs=sorted({z for r in regions for z in r[2:]})
assert (xs[0],xs[-1],zs[0],zs[-1])==(-8900,8900,-11564,2400)
for x,z in itertools.product(xs[:-1],zs[:-1]):
 assert sum(x0<=x<x1 and z0<=z<z1 for x0,x1,z0,z1 in regions)==1,(x,z)
print('PASS mainland, east, west and northern chart bounds plus six infill rectangles cover the full sea rectangle exactly once')
template=place.read_text(encoding='utf-8')
for anchor in ('Config.HK304_TUTOR = false','Config.LOCAL_CHECKPOINT_TOKEN = nil'):assert template.count(anchor)==1,anchor
assert not any('Resident_Minds/' in k or 'My_World/' in k for k in manifest['launch_sha256'])
items=list(nodes.iter('Item'))
for field in ['referent']:
 ids=[a.get(field) for a in items if a.get(field)]
 assert len(ids)==len(set(ids)),field
print('PASS unique place referents, one tutor and one private checkpoint substitution point, no private slot files')
# HK314 incident checks. These inspect the shipped source, never the player's profile.
assert 'local function dutyTask(' in life and ' task.spawn(' in life and 'task.wait(' in life
assert not re.search(r'local\s+(?:function\s+)?task\b',life)
assert 'require(script.Parent.Guilds)' in life
guild=source('Guilds')
orders=set(re.findall(r'^ (\w+)=\{item=',guild,re.M))
assert orders=={'sawBoards','dressStone','weaveCloth','cutTools','fitSeat','fitHoist','bindWrap'}
assert all(("'"+name+"'") in proof for name in orders)
assert set(re.findall(r'add\("(\w+)"\)',guild))<=orders
assert 'industry[b.nextCraft]' in mind and 'for key,r in pairs(industry)' in mind
assert 'for k in pairs(require(script.Parent.Guilds).jobs)' in steward
assert 'guild.complete(i,p,q,tick)' in life and 't.workPoint(c,part.Position)' in guild
assert guild.index('if not t.workshopUse')<guild.index('pool[key]=pool[key]-n')<guild.index('t.steward.advance(i,k,tick')
assert 'api.visible(v,p,12)' in guild and 'l.guild.teacher(i,tutor,tick)' in kin
construction=source('Construction')
repair=construction.split('function Construction.repairComponent(',1)[1].split('function Construction.applyDamage(',1)[0]
assert repair.index('Construction.repairQuote')<repair.index('resourceProvider.consume')<repair.index('stock.spares=stock.spares-1')<repair.index('r.durability=max')
for token in ('Survival.individualWorkApproach(p,q,c,here.Y-3,true)','if not Survival.individualWorkContact(p,c,true)','directCommandRefresh','doorExitAlignments','lastKit','HKSizeDelta','HKLoadedGen','a.event.delivery','a.event.batch','a.event.kit'):
 assert token in body,token
assert 'D.charter.life.packs.barter(i,p.name,tick)' in source('DeepRoad')
assert 'r.trip.target,r.trip.orderTrace' in source('DeepRoad') and 'r.trace=trace' in packs
assert "d['departed']<d['tick']" in proof
assert 'proof.allQwen' in client and "out['allQwen']" in (root/'council_proof_301.py').read_text()
assert 'KeeperQuestion' in client and 'Send to keeper' in client
assert 'data.earlier' in veil and 'k.publicAdvice' in veil and 'while #k.letters>6' in veil
assert 'WATCH_VOICES' in bridge and 'invalid question' in bridge
print('PASS scheduler, seven craft actions, witnesses, kit balance, route improvements, exchanges, private questions and checkpoint telemetry')
recovery=(root/'recovery_315.py').read_text()
launch=(root/'launch_unified.py').read_text()
for token in ['_prior_session','GetTickCount64','GetProcessTimes','_exclusive(stack,8766)','_exclusive(stack,11434)','_no_runners()','path.read_bytes()!=raw','path.rename(archive)','_exclusive(stack,8767)','_exclusive(stack,8768)']:
 assert token in recovery,token
assert not any(s in recovery for s in ('.unlink(','.kill(','.terminate(','/api/chat'))
assert launch.index('with worlds.lock(base)')<launch.index('reconcile(base,worlds.names')
assert 'RESTORE_QWEN.bat' in manifest['launch_sha256'] and 'recovery_315.py' in manifest['launch_sha256']
assert '--restore-qwen' in (root/'RESTORE_QWEN.bat').read_text() and 'reconcile(base,worlds.names(base),launch.b,manual=True)' in launch
print('PASS recovery launch binding, owner and port checks, marker content check and preservation by rename')
