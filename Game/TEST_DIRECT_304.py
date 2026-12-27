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
press("Audit");pump(6)
press("Minds   /   Show Qwen evidence");pump(5)
press("Qwen   /   Show resident minds");pump(5)
press("Audit");press("Councils");press("Voice • Resident");pump(5)
assert(not T.mind.qwenFirst)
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
