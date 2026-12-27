from pathlib import Path
import sys, tempfile,subprocess,json
root=Path(__file__).resolve().parent
sys.path.insert(0,str(root/'Merge_FirstLight'/'Tests'))
from smoke import *
import local_checkpoint as cp
def literal(v):
 if isinstance(v,dict):return '{'+','.join('['+literal(k)+']='+literal(value) for k,value in v.items())+'}'
 if isinstance(v,list):return '{'+','.join(map(literal,v))+'}'
 if isinstance(v,str):return '"'+''.join(chr(b) if 32<=b<127 and b not in [34,92] else chr(92)+str(b).zfill(3) for b in v.encode())+'"'
 return json.dumps(v)
def test(portablefile,restore=None):
 parts=[(T/'engine.lua').read_text()]
 for f in sorted(S.rglob('*.luau')):
  path=f.relative_to(S).with_suffix('').as_posix()
  s=geo() if f==H/'WorldGeo.luau' else adapt(f.read_text())
  if f==W:
   anchor='Players.PlayerAdded:Connect(onPlayerAdded)'
   s=s.replace(anchor,anchor+'\nworldFixture={people=people,players=playerPeople,trees=trees,bushes=bushes,stones=stones,pile=stockpilePart,stock=stockpile,construction=Construction,save=WorldSave,person=Person}')
  if restore and f==W:
   s=s.replace('local savedData, didLoad, loadErr','local savedData, didLoad, loadErr\n WorldSave.localEnabled=function()return true end; WorldSave.loadLocalCheckpoint=function()local row,rev,err=WorldSave.Continuity.inspect(restoredRaw);assert(row,err);return row,true,nil end')
  parts.append('source("'+path+'",[=======['+s+']=======])')
 play=(T/'play.lua').read_text().replace("'FieldBook','Chronicle'","'FieldBook','Origins','Chronicle'")
 play=play.split('pump(880)')[0]
 if restore:
  parts.insert(1,'restoredRaw='+literal(restore)+';for i=1,400 do game:GetService("HttpService"):GenerateGUID(false) end;game.BindToClose=function()end')
  body=play.split('local function snapshot()')[0]
  body+="""
local snapshot=assert(worldFixture.save.Continuity.inspect(restoredRaw))
local prior=snapshot.accounts["123"]
assert(player.heritage.serial==5 and player.heritage.pending and player.heritage.cursor==prior.heritage.cursor)
assert(player.heritage.credits==prior.heritage.credits)
assert(player.inventory.wood==prior.inventory.wood and player.inventory.stone==prior.inventory.stone)
assert(player.skills.building==prior.skills.building)
assert(#worldFixture.people==#snapshot.people+1)
assert(HKDiag.genesis.hostContext().parentRun==snapshot.hostLineage.run)
print("PASS separate game VM restored account, inventory, building skill, genome, pending preview, population and branch")
"""
  parts.append(body)
  return run('\n'.join(parts))
 parts.append(play)
 parts.append(r"""
local d=HKDiag.destiny
local g=d.ensure(player)
print("Earned in play",g.credits);assert(g.credits>=2 and #g.genes==4);g.credits=2;g.worked={};g.practice=0
local last=g.genes[2].a.rank
assert(d.choose(player,'draw',1,0))
assert(g.pending[2].a.rank==last and g.credits==1)
assert(not d.choose(player,'draw',0,1))
assert(not d.choose(player,'accept',0,0))
assert(d.choose(player,'keep',0,1))
assert(d.choose(player,'draw',0,2))
assert(d.choose(player,'accept',0,3))
assert(not d.choose(player,'draw',1,4))
player:gainSkill('building',1);player:gainSkill('tooling',1);player:gainSkill('foraging',1)
assert(g.credits>=1 and d.choose(player,'draw',4,4))
local kid={}
d.birth(kid,player,worldFixture.people[1])
assert(kid.heritage.line[1]==player.name and #kid.heritage.genes==4)
print('PASS selective and full previews, stale refusal, accept, keep, credit and inheritance')
remote:FireServer('hearth','view')
assert(packets.hearth and packets.hearth.preview)
print('PASS private lineage response')
local save=worldFixture.save
save.localEnabled=function()return true end
local before=HKDiag.genesis.hostCheckpoint;HKDiag.genesis.hostCheckpoint=function(t) local line=before(t);line.snapshotStorage="available_not_verified";return line end
local snapshot=serializeWorld()
assert(snapshot.accounts['123'].heritage.pending)
local env=save.Continuity.fixture(snapshot)
local frozen=assert(save.Continuity.inspect(env))
assert(frozen.accounts['123'].heritage.serial==5)
print('PASS world projection incl pending draw',frozen.simTick)
local function json(v)
 if type(v)=='number' then return string.format('%.17g',v) end
 if type(v)=='string' then return '"'..v:gsub('[%z\1-\31\\"]',function(c)return string.format('\\u%04x',string.byte(c)) end)..'"' end
 if type(v)~='table' then return tostring(v) end
 local z={}
 if v[1] or next(v)==nil then for i,a in ipairs(v) do z[i]=json(a) end;return '['..table.concat(z,',')..']' end
 for k,a in pairs(v) do z[#z+1]=json(k)..':'..json(a) end
 return '{'..table.concat(z,',')..'}'
end
local out=assert(io.open('OUTFILE','wb'));out:write(json(env));out:close()
""".replace("OUTFILE",portablefile.as_posix()))
 src='\n'.join(parts)
 import re
 try:run(src)
 except AssertionError as e:
  m=re.search(r']:(\d+):',str(e))
  if m:print('FAILED LINE',src.split('\n')[int(m[1])-1][:160])
  raise
if __name__=='__main__':
 with tempfile.TemporaryDirectory() as td:
  path=Path(td)/'world.json'
  test(path)
  raw=path.read_bytes();d=cp.decode_wire(json.loads(raw)['wire']);print('ABSENT',sorted(cp.PHYSICAL-d.keys()),'BAD',[k for k in cp.PHYSICAL if not isinstance(d.get(k),dict)],'KEYS',sorted(d));print('Captured bytes',len(raw))
  db=Path(td)/'world.sqlite3';service=cp.Store(db,True);assert service.commit(0,raw)==1
  assert service.commit(0,raw)==1
  env=json.loads(raw)
  env['savedAt']+=1;env['checksum']=cp.checksum(env)
  different=json.dumps(env,separators=(',',':')).encode()
  def mustfail(fn):
   try:fn()
   except ValueError:return
   raise AssertionError('Expected rejection')
  mustfail(lambda:service.commit(0,different))
  assert service.commit(1,different)==2
  bad=env.copy();bad['checksum']+=1
  mustfail(lambda:service.commit(2,json.dumps(bad).encode()))
  a=d['hostLineage']
  mustfail(lambda:cp.validate_successor(a,dict(a,branch='a'*32)))
  mustfail(lambda:cp.validate_successor(a,dict(a,checkpointTick=0)))
  assert service.load()[0]==2
  path.write_bytes(different)
  print("PASS duplicate, stale writer, same-tick change, damaged checksum, branch and rollback guards")
  subprocess.run([sys.executable,'-c','import local_checkpoint as cp,sys;from pathlib import Path;assert cp.Store(sys.argv[1]).load()[4]==Path(sys.argv[2]).read_bytes()',str(db),str(path)],cwd=root,check=True)
  print('PASS new Python process reopened exact physical checkpoint')
  test(path,json.loads(service.load()[4]))
