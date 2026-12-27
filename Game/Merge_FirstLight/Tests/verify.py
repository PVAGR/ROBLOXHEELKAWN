"""Verify an extracted package. Python 3.10+, standard library. Never touches Roblox."""
from pathlib import Path
from collections import Counter
import hashlib,sys,xml.etree.ElementTree as ET,json,base64
E=Path(__file__).resolve().parents[1]
ROOT=E.parent
def sha(b):return hashlib.sha256(b).hexdigest()
def load(p):return json.loads(p.read_bytes())
def verify():
 if not __debug__:raise RuntimeError('Use standard Python without -O')
 m=load(E/'manifest.json');xml=ROOT/m['place']
 assert list(ROOT.rglob('*.rbxlx'))==[xml] and sha(xml.read_bytes())==m['place_sha256']
 place=ET.parse(xml).getroot()
 items=list(place.iter('Item'));refs=[x.get('referent') for x in items]
 assert len(items)==len(set(refs))==m['instance_count'] and None not in refs
 nodes={};classes=Counter();seen=set()
 def walk(x,prefix):
  for node in x.findall('Item'):
   name=node.findtext('Properties/string[@name="Name"]') or node.get('class')
   path=prefix+name
   props=node.find('Properties')
   kind=node.get('class')
   if kind in ['ModuleScript','LocalScript','Script']:
    text=props.findtext('ProtectedString[@name="Source"]') or ''
    assert path not in seen and sha(text.encode())==m['source_sha256'][path],path
    assert (E/'Source'/(path+'.luau')).read_bytes()==text.encode(),path
    assert props.findtext('bool[@name="Disabled"]')!='true'
    seen.add(path);classes[kind]+=1
   nodes[path]=node
   walk(node,path+'/')
 walk(place,'')
 assert len(seen)==len(m['source_sha256'])==52
 assert len(list((E/'Source').rglob('*.luau')))==len(seen)
 assert classes['Script']==5 and classes['LocalScript']==13 and classes['ModuleScript']==34,classes
 print('PASS direct place file',m['place_sha256'],len(refs),'unique instance references',dict(classes))
 assert nodes['HttpService'].findtext('Properties/bool[@name="HttpEnabled"]')=='false'
 assert nodes['Workspace'].findtext('Properties/int[@name="StreamingTargetRadius"]')=='768'
 assert nodes['Workspace'].findtext('Properties/bool[@name="StreamingEnabled"]')=='true'
 for k in ['Log','Mode','CivData','PlayerAction','Chat','Ambience','DuplicateAction']:
  assert nodes['ReplicatedStorage/HeelKawn'+k].get('class')=='RemoteEvent'
 for name in ['FieldBook','FirstLight']:
  assert nodes['StarterPlayer/StarterPlayerScripts/'+name].get('class')=='LocalScript'
 world=(E/'Source/ServerScriptService/HeelKawnWorld.luau').read_text(encoding='utf-8')
 config=(E/'Source/ServerStorage/HeelKawn/Config.luau').read_text(encoding='utf-8')
 for s in ['HeelKawnGenesisModel",false','HeelKawnGenesisDisabled",false','HeelKawnAllowTestMutations",false','HeelKawnSessionOnly",true','HeelKawnCreatorBoardDisabled",true','assert(game:GetService("RunService"):IsStudio()']:assert s in world,s
 for s in ['Config.WORLD_SIZE = 1200','Config.WORLD_SEED = 4401','Config.STUDIO_SAVE_TEST_NAMESPACE = nil','Config.LOCAL_CHECKPOINT_TOKEN = nil']:assert s in config,s
 print('PASS Studio flags, streaming, seven remote events, UI and storage configuration')
 cache=load(E/'Terrain/stats.json')
 assert len(cache['pages'])==151 and sum(p[1] for p in cache['pages'])==1845
 for name,blocks,rawsize,length,h in cache['pages']:
  enc=nodes['ServerStorage/HK286Terrain/'+name].findtext('Properties/string[@name="Value"]').encode('ascii')
  assert enc==(E/'Terrain'/(name+'.txt')).read_bytes() and len(enc)==length and sha(enc)==h
  assert base64.b64decode(enc,validate=True).startswith(bytes.fromhex('28b52ffd'))
 print('PASS embedded server cache',len(cache['pages']),'pages',cache['calls'],'strips')
 h=E/'History';ref=h/'HK285'
 old=load(ref/'GENESIS_SOURCE_MANIFEST.json')['source_sha256']
 assert len(old)==161 and all(sha((ref/'Genesis_Source'/k).read_bytes())==v for k,v in old.items())
 inputs=load(h/'inputs.json')
 base=next(x for x in inputs.values() if x['sha256']==m['original_archive_sha256'])
 for k in ['Canon/TORRES_PRINCIPLE_MASTER_HANDOFF_001.md','TORRES_INTEGRATION_CONTRACT_282.md']:assert sha((h/k).read_bytes())==base['members'][k]
 for k in ['model_bridge.py','experience_context.py','host_provenance.py','project_reasoning.py']:assert sha((ref/k).read_bytes())==base['members'][k]
 print('PASS 161 original Genesis files, bridge reference, creator handoff and contract')
 checks=ROOT/'SHA256SUMS.txt'
 if checks.exists():
  rows=checks.read_text(encoding='utf-8').splitlines()
  for row in rows:
   h,path=row.split('  ',1);p=(ROOT/path).resolve();assert p.is_relative_to(ROOT) and sha(p.read_bytes())==h,path
  print('PASS',len(rows),'packaged file hashes')
if __name__=='__main__':verify()
