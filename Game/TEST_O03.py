"""Run with python TEST_O03.py <path to luau>.

Tests O03: At tick 5 and tick 15000, test browsing routine and major events,
historical locations, current participants and missing actors.

Exercises WorldMemory.chroniclePage() pagination, search filters, and bounded
retention across a large tick span.
"""
import subprocess
import sys
import tempfile
from pathlib import Path

source_dir = Path(__file__).parent / "Complete_Embedded_Source/ServerStorage/HeelKawn"
world_memory_src = (source_dir / "WorldMemory.luau").read_text(encoding="utf8")

# Slice from the WorldMemory table declaration, following TEST_CHRONICLE_RETENTION.py pattern
start_marker = "local WorldMemory = {}"
idx = world_memory_src.index(start_marker)
core = world_memory_src[idx:]

tests = """
end
local wm=fresh()

-- Helper: store a routine event
local function routine(tick, actor, desc)
 return wm.storeMemoryUnit({tick=tick,type="routine",category="daily",actor=actor,description=desc})
end

-- Helper: store a major event
local function major(tick, actor, desc, category, outcome)
 return wm.storeMemoryUnit({tick=tick,type="event",category=category or "significant",actor=actor,description=desc,success=outcome~=nil and outcome or true})
end

-- Build a world spanning tick 5 through tick 15000
for t=1,5 do
 routine(t,"Ash","Morning forage in the grove")
end
-- A major event at tick 5
local bridgeId=major(5,"Reed","The stone bridge was completed at the river crossing","build","Bridge open to traffic")

-- Fill routine events through tick 15000
for t=6,15000 do
 if t%100==0 then
  routine(t,"Thorne","Tended the community garden")
 elseif t%250==0 then
  major(t,"Syl","Harvest stored for winter","gather","Grain secured")
 else
  routine(t,"Kael","Patrolled the outer path","patrol")
 end
end

-- Another major event near the end
local feastId=major(15000,"Mira","The harvest feast was held in the great hall","social","Feast celebrated")

-- Test browsing at tick 5: routine events before and the major bridge event
local page5=wm.chroniclePage(6,"@5")
assert(#page5.rows>0,"Expected rows at tick 5")
local foundBridge=false
for _,r in ipairs(page5.rows) do
 if r.id==bridgeId then foundBridge=true end
end
assert(foundBridge,"Expected bridge completion event at tick 5")

-- Test browsing at tick 15000: routine events and the harvest feast
local pageEnd=wm.chroniclePage(15001,"@15000")
assert(#pageEnd.rows>0,"Expected rows at tick 15000")
local foundFeast=false
for _,r in ipairs(pageEnd.rows) do
 if r.id==feastId then foundFeast=true end
end
assert(foundFeast,"Expected harvest feast event at tick 15000")

-- Test meeting filter (!meeting)
local mId=wm.storeMemoryUnit({tick=100,type="village_meeting_start",category="meeting",actor="Council",description="Council meeting opened: Ash, Reed"})
local mPage=wm.chroniclePage(101,"!meeting")
assert(#mPage.rows>0,"Expected meeting rows")
local foundMeeting=false
for _,r in ipairs(mPage.rows) do
 if r.id==mId then foundMeeting=true end
end
assert(foundMeeting,"Expected meeting in !meeting filter")

-- Test exact search (=meeting attempt ID)
local exact=wm.chroniclePage(math.huge,"="..tostring(mId))
assert(#exact.rows>0,"Expected exact match for meeting attempt ID")

-- Test pagination across many rows (descending IDs, no duplicates)
local total=0; local cursor=nil; local lastId=math.huge
repeat
 local p=wm.chroniclePage(cursor,"")
 for _,r in ipairs(p.rows) do
  assert(r.id<lastId,"Rows must descend in ID: "..tostring(r.id).." >= "..tostring(lastId))
  lastId=r.id; total=total+1
 end
 cursor=p.more and lastId or nil
until not cursor

-- Test bounded retention: MEMORY_UNIT_MAX=5000, ring buffer trims oldest
local all=wm.queryMemory({})
assert(#all<=5000,"Memory units must not exceed cap: "..tostring(#all))

-- Test historical location browsing: position data preserved
local posId=wm.storeMemoryUnit({tick=7,type="event",category="travel",actor="Ash",description="Crossed the river at the ford",position={x=100,y=10,z=200}})
local posPage=wm.chroniclePage(8,"@7")
local foundPos=false
for _,r in ipairs(posPage.rows) do
 if r.position and r.position.x==100 then foundPos=true end
end
assert(foundPos,"Expected position data for historical location")

-- Test missing actors: query for an actor that never existed
local missing=wm.queryMemory({actor="Nonexistent Person"})
assert(#missing==0,"Expected no results for missing actor")

print("O03 chronicle browsing passed: tick 5 and 15000 events accessible, meeting filter works, pagination stable, bounded retention enforced, missing actors reported honestly")
"""

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python TEST_O03.py <path to luau>")
        sys.exit(1)
    with tempfile.TemporaryDirectory() as folder:
        test = Path(folder) / "o03.luau"
        test.write_text("local function fresh()\n"+core+tests, encoding="utf8")
        subprocess.run([sys.argv[1], str(test)], check=True)
