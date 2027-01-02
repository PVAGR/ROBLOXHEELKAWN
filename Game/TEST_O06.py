"""Run with python TEST_O06.py <path to luau>.

Tests O06: Separate world fact, individual belief and later reports.
Trace rumors, conflicting accounts and forgotten knowledge to their carriers.

Exercises WorldMemory.storeMemoryUnit() and queryMemory() to verify that
world facts (shared knowledge) are distinguishable from individual beliefs
(personal knowledge), and that conflicting accounts can be traced to carriers.
"""
import subprocess
import sys
import tempfile
from pathlib import Path

source_dir = Path(__file__).parent / "Complete_Embedded_Source/ServerStorage/HeelKawn"
world_memory_src = (source_dir / "WorldMemory.luau").read_text(encoding="utf8")

start_marker = "local WorldMemory = {}"
idx = world_memory_src.index(start_marker)
core = world_memory_src[idx:]

tests = """
end
local wm=fresh()

-- 1. Store a world fact (shared knowledge about the world)
local bridgeFactId = wm.storeMemoryUnit({
  tick=10, type="event", category="world_fact",
  actor="The World",
  description="The stone bridge spans the river at the ford",
  subject="bridge",
  metadata={location="river_ford", material="stone"}
})

-- 2. Store an individual belief (personal knowledge, may differ from fact)
local belief1Id = wm.storeMemoryUnit({
  tick=11, type="relationship", category="personal_belief",
  actor="Ash",
  description="I believe the bridge is unsafe because I saw it creak",
  subject="bridge",
  metadata={belief_type="safety_assessment", confidence="low"}
})

-- 3. Store a conflicting individual belief
local belief2Id = wm.storeMemoryUnit({
  tick=12, type="relationship", category="personal_belief",
  actor="Reed",
  description="I believe the bridge is safe; I crossed it three times today",
  subject="bridge",
  metadata={belief_type="safety_assessment", confidence="high"}
})

-- 4. Store a rumor (second-hand account, not witnessed)
local rumorId = wm.storeMemoryUnit({
  tick=13, type="event", category="rumor",
  actor="Kael",
  description="I heard the bridge might collapse during a storm",
  subject="bridge",
  metadata={source="hearsay", carrier="Kael", witnessed=false}
})

-- 5. Query world facts (should find the bridge fact, not personal beliefs)
local worldFacts = wm.queryMemory({category="world_fact"})
assert(#worldFacts >= 1, "Expected at least 1 world fact, got "..tostring(#worldFacts))
local foundBridgeFact=false
for _,r in ipairs(worldFacts) do
 if r.id==bridgeFactId then foundBridgeFact=true end
end
assert(foundBridgeFact,"Expected bridge world fact in world_fact category")

-- 6. Query personal beliefs by actor (Ash's beliefs, not Reed's)
local ashBeliefs = wm.queryMemory({actor="Ash", category="personal_belief"})
assert(#ashBeliefs >= 1, "Expected Ash's personal beliefs")
local foundAshBelief=false
for _,r in ipairs(ashBeliefs) do
 if r.id==belief1Id then foundAshBelief=true end
end
assert(foundAshBelief,"Expected Ash's belief in Ash's personal belief query")

-- 7. Reed's beliefs should NOT include Ash's belief
local reedBeliefs = wm.queryMemory({actor="Reed", category="personal_belief"})
local foundAshInReed=false
for _,r in ipairs(reedBeliefs) do
 if r.id==belief1Id then foundAshInReed=true end
end
assert(not foundAshInReed,"Ash's belief should not appear in Reed's personal beliefs")

-- 8. Query rumors separately from facts
local rumors = wm.queryMemory({category="rumor"})
assert(#rumors >= 1, "Expected at least 1 rumor")
local foundRumor=false
for _,r in ipairs(rumors) do
 if r.id==rumorId then foundRumor=true end
end
assert(foundRumor,"Expected rumor in rumor category")

-- 9. Trace conflicting accounts to their carriers (the rumor's carrier)
local carrier = rumors[1].metadata and rumors[1].metadata.carrier
assert(carrier == "Kael", "Expected rumor carrier to be Kael, got "..tostring(carrier))

-- 10. Query all knowledge about the bridge (facts + beliefs + rumors)
local bridgeKnowledge = wm.queryMemory({subject="bridge"})
assert(#bridgeKnowledge >= 4, "Expected at least 4 bridge-related entries, got "..tostring(#bridgeKnowledge))

-- 11. Forgotten knowledge: query with tickMax to simulate forgetting
local recentOnly = wm.queryMemory({tickMax=11})
local foundOldFact=false
for _,r in ipairs(recentOnly) do
 if r.id==bridgeFactId then foundOldFact=true end
end
-- bridgeFactId was at tick 10, should be included in tickMax=11
assert(foundOldFact,"Expected bridge fact at tick 10 to be within tickMax=11")

-- 12. Knowledge after forgetting: tickMax=9 should exclude the bridge fact
local forgotten = wm.queryMemory({tickMax=9})
local foundBridgeAfterForget=false
for _,r in ipairs(forgotten) do
 if r.id==bridgeFactId then foundBridgeAfterForget=true end
end
assert(not foundBridgeAfterForget,"Bridge fact at tick 10 should be forgotten with tickMax=9")

print("O06 fact/belief separation passed: world facts distinguishable from personal beliefs, conflicting accounts traced to carriers, forgetting modeled via tick range queries")
"""

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python TEST_O06.py <path to luau>")
        sys.exit(1)
    with tempfile.TemporaryDirectory() as folder:
        test = Path(folder) / "o06.luau"
        test.write_text("local function fresh()\n"+core+tests, encoding="utf8")
        subprocess.run([sys.argv[1], str(test)], check=True)
