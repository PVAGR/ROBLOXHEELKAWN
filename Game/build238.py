from pathlib import Path
from lxml import etree as E
import sys,hashlib,json,difflib
P=Path(__file__).resolve().parent
base=Path(sys.argv[1]);out=Path(sys.argv[2]);out.mkdir(parents=True,exist_ok=True)
sha=lambda b:hashlib.sha256(b).hexdigest()
def scripts(t):
 d={}
 for s in t.xpath('//Item/Properties/ProtectedString[@name="Source"]'):
  x=s.getparent().getparent();names=[]
  while x is not None and x.tag=='Item':names.append(x.findtext('Properties/string[@name="Name"]') or x.get('class'));x=x.getparent()
  k='/'.join(reversed(names));assert k not in d;d[k]=s
 return d
def rep(s,a,b):
 assert s.count(a)==1,(a[:100],s.count(a));return s.replace(a,b,1)
t=E.parse(str(base));m=scripts(t);old={k:v.text or '' for k,v in m.items()};assert len(old)==46
k='ServerScriptService/HeelKawnWorld';s=old[k]
s=rep(s,'HK237-creator-board','HK238-genesis-embodiment')
s=rep(s,' local selected,roll,totalWeight,genesisReason\n local random=', ' local selected,roll,totalWeight,genesisReason,genesisProposal\n local random=')
s=rep(s,'  local focus=HKDiag.genesis.advice(person,desires,simTick)\n  selected,roll,totalWeight,genesisReason=HKDiag.genesis.choose(desires,random,Survival.selectElective,focus,HKDiag.genesis.exploration(person))','''  local modelOK,focus,proposal=pcall(HKDiag.genesis.advice,person,desires,simTick,HKDiag.creatorBoard,currentWeather)
  if not modelOK then focus=nil;proposal=nil;Survival.count("genesisBridgeError") end
  selected,totalWeight=HKDiag.genesis.modelChoice(desires,focus)
  if selected then genesisReason="model-advised feasible choice";genesisProposal=proposal
  else selected,roll,totalWeight,genesisReason=HKDiag.genesis.choose(desires,random,Survival.selectElective,nil,HKDiag.genesis.exploration(person)) end''')
s=rep(s,'  person.task=Survival.taskFromDesire(person,selected)\n  HKDiag.genesis.beginContext','  person.task=Survival.taskFromDesire(person,selected)\n  if genesisProposal then HKDiag.genesis.attachDecision(person,person.task,genesisProposal,selected.type,simTick) end\n  HKDiag.genesis.beginContext')
s=rep(s,'HKDiag.creatorBoard.step,HKDiag.creatorLetters,people,simTick)','HKDiag.creatorBoard.step,HKDiag.creatorLetters,people,simTick,HKDiag.genesis,currentWeather)')
changes={k:s,'ServerStorage/HeelKawn/GenesisBrain':(P/'GenesisBrain.luau').read_text(),'ServerStorage/HeelKawn/CreatorBoard':(P/'CreatorBoard.luau').read_text(),'StarterPlayer/StarterPlayerScripts/CreatorBoardUI':(P/'CreatorBoardUI.luau').read_text()}
for key,code in changes.items():m[key].text=code
expected={**old,**changes};f=out/'HeelKawn_238_Genesis_Embodiment.rbxlx';t.write(str(f),encoding='utf-8',xml_declaration=False)
check=E.parse(str(f));mm=scripts(check);assert {k:v.text or '' for k,v in mm.items()}==expected
for key in changes:mm[key].text=old[key]
assert E.tostring(check,method='c14n')==E.tostring(E.parse(str(base)),method='c14n')
for key,code in expected.items():
 dest=out/'Complete_Embedded_Source'/(key+'.luau');dest.parent.mkdir(parents=True,exist_ok=True);dest.write_text(code)
(out/'CHANGES.patch').write_text(''.join(''.join(difflib.unified_diff(old[key].splitlines(True),code.splitlines(True),fromfile='a/'+key+'.luau',tofile='b/'+key+'.luau')) for key,code in changes.items()))
(out/'MANIFEST.json').write_text(json.dumps({'base_sha256':sha(base.read_bytes()),'candidate_sha256':sha(f.read_bytes()),'changed_existing':list(changes),'unchanged_existing':42,'source_sha256':{key:sha(v.encode()) for key,v in expected.items()}},indent=2))
print('PASS: 42 sources unchanged, 4 modified; remaining XML identical')
