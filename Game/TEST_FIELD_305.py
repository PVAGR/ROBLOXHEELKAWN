"""Focused real-source tests, adapted Lua 5.4; no native engine or model."""
import sys,zipfile,unittest
from pathlib import Path
root=Path(__file__).resolve().parent
sys.path.insert(0,str(root/'Merge_FirstLight'/'Tests'))
from portable import adapt,run
S=root/'Complete_Embedded_Source'
world='ServerScriptService/HeelKawnWorld.luau'
mind='ServerStorage/HeelKawn/ResidentMind.luau'
def get(rel):
 if '--baseline' in sys.argv:
  with zipfile.ZipFile(root.parent.parent/'GPT_HEELKAWN_304_IMPLEMENTATION.zip') as z:return z.read('Game/Complete_Embedded_Source/'+rel).decode()
 return (S/rel).read_text()
def chunk(s,a,b):return s[s.index(a):s.index(b,s.index(a))]
class Checks(unittest.TestCase):
 def test_signed_alternative_matches_failed_trial(self):
  run('''game={GetService=function()return {GenerateGUID=function()return '12345678901234567890123456789012'end}end}
local M=(function()\n'''+adapt(get(mind))+'''\nend)()
local register={community='The Fork',farms=6,review={kind='Fields',met=false,count=2,target=4}}
local m={phase='report',village='concord',index=1,people={{}},turns={{priority='Fields',name='Oak',text='We should check the route to the fields and the seed supply.',register=register},{priority='Works',name='Cliff',text='Works'}}}
local r=M.reply(m,{})
assert(r.priority=='Fields' and r.text:find('Proposal — check the route to the fields and the seed supply.',1,true),r.text)
register.review.met=true
assert(M.reply(m,{}).text:find('Proposal — stagger sowing',1,true))
m.challenge={kind='Fields',count=2}
assert(M.reply(m,{}).text:find('Proposal — check the route',1,true))
''')
 def test_garden_access_backoff_and_recovery(self):
  s=get(world)
  f=chunk(s,'function Survival.gardenAccessRefused','function Survival.tendGarden')
  run('''Survival={};simTick=100;Person={Reason={}}
local p={anchors={}};local c={id=1,incarnation='a',position={X=1,Y=2,Z=3}}
function Person.Reason.experience(p)return p end
function Person.Reason.rememberAnchor(p,k,v,t) local a=p.anchors[k] or {};for key,x in pairs(v) do a[key]=x end;p.anchors[k]=a;return a end
'''+adapt(f)+'''
for i=1,6 do
 Survival.gardenAccessRefused(p,c);local a=p.anchors['facility:1']
 assert(a.gardenAccessFailures==math.min(i,5))
 assert(a.gardenAccessRetryAfter-simTick==math.min(1200,80*2^(math.min(i,5)-1)))
 assert(Survival.gardenAccessDeferred(a,c,simTick));assert(not Survival.gardenAccessDeferred(a,c,a.gardenAccessRetryAfter))
 assert(not Survival.gardenAccessDeferred(a,{incarnation='b'},simTick))
 simTick=a.gardenAccessRetryAfter
end
Survival.gardenAccessObserved(p,c);assert(p.anchors['facility:1'].gardenAccessFailures==0)
Survival.gardenAccessRefused(p,c);assert(p.anchors['facility:1'].gardenAccessRetryAfter==simTick+80)
c.incarnation='b';Survival.gardenAccessRefused(p,c);assert(p.anchors['facility:1'].gardenAccessFailures==1)
''')
 def test_bound_garden_choices(self):
  s=get(world)
  for v in ['componentId=garden.id,componentIncarnation=garden.incarnation','componentId=review.id,componentIncarnation=review.incarnation','componentId=fallow.id,componentIncarnation=fallow.incarnation','componentId=amend.id,componentIncarnation=amend.incarnation','t.type=="gardenTend" and (c.type~="garden_bed" or t.componentIncarnation and c.incarnation~=t.componentIncarnation)']:
   self.assertTrue(v in s, v)
 def test_selection_respects_refusal_and_visible_change(self):
  s=get(world);f=chunk(s,'function Survival.gardenAccessDeferred','function Survival.tendGarden')+chunk(s,'function Survival.selectGarden','function Survival.accessStepAllowed')
  run('''Survival={gardens={}};simTick=100;Person={Reason={}}
local visible=false;local allowed=false
local pos=setmetatable({X=0,Y=0,Z=0},{__sub=function()return {Magnitude=1}end})
local c={id=1,incarnation='a',type='garden_bed',progress=1,position=pos}
local p={model={PrimaryPart={Position=pos}},inventory={berrySeeds=2},anchors={['facility:1']={functionKind='garden_bed',componentId=1,gardenAccessBinding='a',gardenAccessRetryAfter=500}},freeFor=function()return 10 end,sparkState=function()return {projects={}}end}
Person.Reason.experience=function(p)return p end
Construction={getNearXZ=function()return {c}end,getComponent=function()return c end}
LandWorks={ray=function()return visible and {} or nil end,hitComponentId=function()return 1 end}
Survival.facilityDeferred=function()return false end;Survival.gardenTendAllowed=function()return allowed end
'''+adapt(f)+'''
assert(Survival.selectGarden(p,25)==nil)
visible=true;allowed=true;assert(Survival.selectGarden(p,25)==c)
visible=false;allowed=false;c.incarnation='b';assert(Survival.selectGarden(p,25)==c)
c.incarnation='a';simTick=500;assert(Survival.selectGarden(p,25)==c)
''')
if __name__=='__main__':
 baseline='--baseline' in sys.argv
 if baseline:
  sys.argv.remove('--baseline')
  original=get
  def get(rel):
   with zipfile.ZipFile(root.parent.parent/'GPT_HEELKAWN_304_IMPLEMENTATION.zip') as z:return z.read('Game/Complete_Embedded_Source/'+rel).decode()
 unittest.main(verbosity=2)
