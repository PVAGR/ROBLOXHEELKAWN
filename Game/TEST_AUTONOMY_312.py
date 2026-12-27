"""Unscripted choices on mock flat ground with a kinematic MoveTo adapter. No native collision or Qwen claims."""
import os,tempfile,sys,subprocess
from pathlib import Path
import TEST_RETURN_301 as rt
from council_proof_301 import panel
from VERIFY_WORLD import checkpoint
base=rt.Driver.run
def observe(self,s):
 s=s.replace('workspace:SetAttribute("HeelKawnCreatorBoardDisabled",true)','workspace:SetAttribute("HeelKawnCreatorBoardDisabled",false)').replace('workspace:SetAttribute("HeelKawnGenesisModel",false)','workspace:SetAttribute("HeelKawnGenesisModel",true)')
 s=s.replace("workspace:GetAttribute('HeelKawnGenesisModel')==false","workspace:GetAttribute('HeelKawnGenesisModel')==true and workspace:GetAttribute('HK304Tutor')==false")
 if '-- Reproduce a blocked first lot' in s:
  s=s[:s.index('-- Reproduce a blocked first lot')]+r'''
press("Observe new world");pump(20)
assert(not HKDiag.genesis.enabled())
-- The stock double stores WalkToPoint without physics. Approximate movement
-- at each command's speed. The world, targets and decisions come from the game.
game.RunService.PreSimulation:Connect(function(dt)
 for _,p in ipairs(w.people) do
  local h=p.humanoid;local body=p.model;local root=body and body.PrimaryPart
  if root and not root.Anchored and not p.councilDuty and h and h.WalkToPoint and p.moveTarget and p.alive then
   local d=h.WalkToPoint-root.Position
   local flat=Vector3.new(d.X,0,d.Z);local speed=(h.WalkSpeed or 12)*dt
   if flat.Magnitude>.05 and speed>0 then body:PivotTo(body:GetPivot()+flat.Unit*math.min(speed,flat.Magnitude)) end
  end
 end
end)
local called=false;local last=0
for cycle=1,95 do
 pump(320)
 local n=serializeWorld().simTick
 assert(n>last and not Survival.clockFault and not T.moveFault)
 last=n
 local j=T.state.journey
 local board=HKDiag.creatorLetters
 local count=workspace:GetAttribute("HeelKawnGatheringHallCount")
 if count==5 and not called then
  called=true
  print("Request",T.handle(player,"summon",5,n,true).message)
 end
 local r=board.rows[#board.rows]
 if cycle%5==0 then
  local total=0;for _,q in ipairs(T.state.buildings)do if q.kind=="House" then total=total+1 end end
  print("Districts",total,"houses",#T.state.buildings,"buildings",T.beasts:counts().tame,"tamed")
 end
 print("Autonomy",n,"halls",count,"posts",#board.rows,j and j.site or "-",j and j.phase or "-",r and r.village or "-",T.latest)
 if T.state.works[5].review and #board.rows>=5 then
  local forums={}
  for _,row in ipairs(board.rows) do forums[row.village]=true end
  if forums.concord and forums.founding and forums.varkesh and forums["1"] and forums["2"] then break end
 end
end
assert(called and T.state.works[5].review,"No summit review")
assert(HKDiag.genesis.stats.requested==0)
print("PASS automatic assemblies, count",#HKDiag.creatorLetters.rows,last)
''' + s[s.rindex('press("Save & title");pump(28)'):]
 s=s.replace('local fresh=serializeWorld()',r"""
 local fresh=serializeWorld()
 local function pathMap(paths)
  local keyed={}
  for _,v in ipairs(paths) do keyed[v.cellX..","..v.cellZ]=v.voxels end
  return keyed
 end
 assert(#old.footpaths>0)
 same(pathMap(old.footpaths),pathMap(fresh.footpaths),"footpath")
 print("PASS worn footpaths restored",#fresh.footpaths)
 for k,p in ipairs(old.people) do
  local new
  for _,q in ipairs(fresh.people) do if q.identityKey==p.identityKey then new=q end end
  assert(new and new.spark and new.spark.genesis.torres)
  same(p.spark.genesis.torres,new.spark.genesis.torres,"learned decisions")
 end
 print("PASS individual surface memories restored")
 assert(T.beasts:counts().goats==6 and T.beasts:counts().horses==9 and T.beasts:counts().hounds==6)
 print("PASS 21 pasture animals restored in saved districts")
 """)
 return base(self,s)
rt.Driver.run=observe
def read_saved(root):
 from VERIFY_WORLD import audit
 from unittest.mock import patch
 from contextlib import redirect_stdout
 import io
 for i in range(1,6):
  x=panel(root,i)
  assert x.get('complete') and not x['matched'] and x['resident']==len(x['speakers']),x
  print('PASS verified roll',i,'local records',x['resident'],'signed at',x['posted'],'Qwen',x['matched'])
 data=checkpoint(root)[3]
 for k,actors in [('Surface',data['people']),('Hall',data['deepRoad']['folk'])]:
  trials=[p.get('spark',{}).get('genesis',{}).get('torres',{}) for p in actors.values()]
  print(k,'NPCs',len(trials),'with trials',sum(t.get('results',0)>0 for t in trials),'total outcomes',sum(t.get('results',0) for t in trials))
  assert all(t.get('owner') and t.get('mentored')==0 for t in trials)
  assert sum(t.get('results',0) for t in trials)>0
 report={}
 with patch('VERIFY_WORLD.health',return_value=False),redirect_stdout(io.StringIO()): audit(root,report=report)
 print('PASS snapshot evidence',report)
 assert report['forums']==5 and report['samples']>0 and report['entered']==0 and report['tutorSamples']==0
 high=next(x for x in data['creatorBoard']['rows'].values() if x['village']=='concord')
 print('High Council',high['text'])
 for turn in high['evidence']['meeting']['turns'].values(): print(turn['name'],turn['text'])
 print('Agreed outcome',high['project']['action'],high['project']['where'])
 print('District building types',__import__('collections').Counter(x['kind'] for x in data['riverCouncil']['districts']['buildings'].values()))
 print('Measured follow-up',high['review'])
 assert high['review']
if __name__=='__main__':
 if len(sys.argv)==3:rt.vm(sys.argv[1],sys.argv[2])
 else:
  with tempfile.TemporaryDirectory() as d:
   root=Path(d);home=root/'My_World';home.mkdir()
   subprocess.run([sys.executable,'-Bu',__file__,str(home),'play'],check=True)
   read_saved(root)
   subprocess.run([sys.executable,'-Bu',__file__,str(home),'reopen'],check=True)
