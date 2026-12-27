"""Exercise the Studio player-bound prompt handler, then reopen the two real checkpoint files in a second process."""
import TEST_RETURN_301 as rt
import sys,tempfile,subprocess
base=rt.Driver.run
def session(self,s):
 if '-- Reproduce a blocked first lot' in s:
  s=s[:s.index('-- Reproduce a blocked first lot')]+r'''
press("Play new world");pump(14)
assert(T.personOf(pl)==player,"no permission to interact")
local herd=T.beasts
local horse,goat=herd.actors[1],herd.actors[16]
assert(horse.row.kind=="horse" and goat.row.kind=="goat")
player.inventory.berries=7
local function stand(a)
 local r=a.row
 root.CFrame=CFrame.new(r.x,r.y+3,r.z)
end
local function trigger(a,key)
 if a.prompts[key].Triggered then a.prompts[key].Triggered:Fire(pl) else herd:prompted(pl,a,key) end
end
local function feed(a)
 for i=1,3 do
  stand(a);trigger(a,1)
  assert(a.row.trust==i,"feeding "..i)
  if i<3 then pump(90) end
 end
 assert(a.row.owner==player.identityKey)
end
feed(horse)
stand(horse);trigger(horse,1)
assert(herd.riding[player]==horse and player.hkMounted)
pump(10)
trigger(horse,1)
assert(not player.hkMounted and not herd.riding[player] and horse.row.stay)
feed(goat)
local n=player.inventory.fiber or 0
stand(goat);trigger(goat,1)
assert(player.inventory.fiber==n+2 and player.inventory.berries==1)
assert(goat.row.nextBrush>herd.clock)
trigger(goat,2);assert(goat.row.stay)
print("PASS player-bound prompts, two named companions, paid berries, ride, dismount, brush and wait")
''' + s[s.rindex('press("Save & title");pump(28)'):]
 else:
  s=s.replace('press("Load & observe");pump(24)',r'''
press("Load & play");pump(14)
local h=assert(T.beasts:owned(player.identityKey,"horse"))
local g=assert(T.beasts:owned(player.identityKey,"goat"))
assert(h.row.id==1 and h.row.rides==1 and g.row.id==16 and g.row.nextBrush>T.beasts.clock)
assert(h.row.stay and g.row.stay and g.fleece.Transparency==1)
remote:FireServer("villageBook")
local s=assert(packets.villageBook)
assert(s.places.horse.mine and s.places.goat.mine and s.places.goat.wait>0)
print("PASS reopened player bonds, earned gear, ownership, positions, fleece deadline, rides and field book")
''')
 return base(self,s)
rt.Driver.run=session
if __name__=='__main__':
 if len(sys.argv)==3:rt.vm(sys.argv[1],sys.argv[2])
 else:
  with tempfile.TemporaryDirectory() as d:
   for mode in ['play','reopen']:subprocess.run([sys.executable,'-Bu',__file__,d,mode],check=True)
