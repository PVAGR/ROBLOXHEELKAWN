"""Open the unconfigured Studio place, skip the launcher and require observation, Audit and the assembly UI offline."""
import TEST_RETURN_301 as rt
import tempfile
base=rt.Driver.run
def local(self,s):
 s=s.replace('Config.LOCAL_CHECKPOINT_TOKEN = "'+rt.token+'"','Config.LOCAL_CHECKPOINT_TOKEN = nil')
 s=s[:s.index('-- Reproduce a blocked first lot')]+r'''
assert(workspace:GetAttribute("HK304Direct") and not w.save.localEnabled() and not HKDiag.genesis.enabled())
assert(not HKDiag.genesis.resident.tutor and not HKDiag.genesis.available("action"))
press("Observe new world");pump(20)
assert(player.observerMode and not workspace:GetAttribute("HKTitle") and not root.Anchored)
root.CFrame=CFrame.new(T.centers[1]+Vector3.new(0,3,0));pump(16)
packets.villageBook=nil;remote:FireServer('villageBook')
local journal=assert(packets.villageBook)
assert(journal.living>=8 and journal.places.horse and journal.places.goat and journal.places.hound)
print("PASS field book finds three species near The Fork")
press("Audit");pump(6)
press("Minds   /   Show Qwen evidence");pump(5)
press("Qwen   /   Show resident minds");pump(5)
press("Audit");press("Councils");press("Voice • Resident");pump(5)
assert(not T.mind.qwenFirst)
press("Pastures");pump(5)
for i,name in ipairs({"The Fork","Emberfell","Lapis Ford"}) do
 press(name);pump(2);local data=T.handle(player,"pasture",i,22,true)
 assert(data.observing and #data.herd==7)
 local r=data.herd[7];assert(r.kind=="Hill goat")
 local camera=T.handle(player,"watchAnimal",r.id,22,true);assert(camera.dest and camera.label==r.name)
end
press("View");pump(5)
press("Councils");press("Minutes");pump(5);press("Details");press("Hide details");press("Back")
print("PASS three pasture rosters, goat cameras and human / technical minutes")
press("Councils")
local before=serializeWorld().simTick;pump(100)
assert(serializeWorld().simTick>before and not Survival.clockFault)
assert(#HKDiag.genesis.audit(R.census(1),1,99).minds>0)
print("PASS direct title, Observe, Audit toggles, Councils, no tutor and simulation tick",serializeWorld().simTick)
'''
 base(self,s)
 raise Completed()
class Completed(Exception):pass
rt.Driver.run=local
with tempfile.TemporaryDirectory() as d:
 try: rt.vm(d,'play')
 except Completed:pass
 else:raise AssertionError('No direct test')
