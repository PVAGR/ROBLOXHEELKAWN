"""Run with python TEST_O03.py <path to luau>.

Tests O03: At tick 5 and tick 15000, test browsing routine and major events,
historical locations, current participants and missing actors.

Exercises WorldMemory.chroniclePage() pagination, search filters, and bounded
retention across a large tick span. Tests tick-5 browsing before the ring
buffer turns over, and tick-15000 browsing with meeting archive retention.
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

-- Helper: store a routine event
local function routine(tick, actor, desc)
 return wm.storeMemoryUnit({tick=tick,type="routine",category="daily",actor=actor,description=desc})
end

-- Helper: store a major event
local function major(tick, actor, desc, category, outcome)
 return wm.storeMemoryUnit({tick=tick,type="event",category=category or "significant",actor=actor,description=desc,success=outcome~=nil and outcome or true})
end

-- ===== TICK 5: early browsing =====
for t=1,5 do
 routine(t,"Ash","Morning forage in the grove")
end
local bridgeId=major(5,"Reed","The stone bridge was completed at the river crossing","build","Bridge open to traffic")
local posId=wm.storeMemoryUnit({tick=5,type="event",category="travel",actor="Ash",description="Crossed the river at the ford",position={x=100,y=10,z=200}})

-- Browse routine + major events at tick 5
local page5=wm.chroniclePage(nil,"@5")
assert(#page5.rows>0,"Expected rows at tick 5")
local foundBridge=false; local foundRoutine=false; local foundPos=false
for _,r in ipairs(page5.rows) do
 if r.id==bridgeId then foundBridge=true end
 if r.kind=="routine" then foundRoutine=true end
 if r.id==posId and r.position and r.position.x==100 then foundPos=true end
end
assert(foundBridge,"Expected bridge completion event at tick 5")
assert(foundRoutine,"Expected routine events at tick 5")
assert(foundPos,"Expected historical location position data at tick 5")

-- Meeting at tick 5 with participants
local m5=wm.recordMeeting("start",{id="m5",people={{name="Ash",identity="a"},{name="Reed",identity="b"}}},nil,5)
local mPage5=wm.chroniclePage(nil,"!meeting")
assert(#mPage5.rows>0,"Expected meeting rows at tick 5")
assert(mPage5.rows[1].participants[2]=="Reed","Expected participant Reed in meeting minutes")

-- Missing actor should be reported honestly
local missing=wm.queryMemory({actor="Nonexistent Person"})
assert(#missing==0,"Expected no results for missing actor")

-- ===== TICK 15000: long-run browsing =====
local mId=wm.storeMemoryUnit({tick=100,type="village_meeting_start",category="meeting",actor="Council",description="Council meeting opened: Ash, Reed",metadata={attempt="c100",participants={"Ash","Reed"}}})
for t=6,15000 do
 if t%100==0 then
  routine(t,"Thorne","Tended the community garden")
 elseif t%250==0 then
  major(t,"Syl","Harvest stored for winter","gather","Grain secured")
 else
  routine(t,"Kael","Patrolled the outer path","patrol")
 end
end
local feastId=major(15000,"Mira","The harvest feast was held in the great hall","social","Feast celebrated")

local pageEnd=wm.chroniclePage(nil,"@15000")
assert(#pageEnd.rows>0,"Expected rows at tick 15000")
local foundFeast=false
for _,r in ipairs(pageEnd.rows) do
 if r.id==feastId then foundFeast=true end
end
assert(foundFeast,"Expected harvest feast event at tick 15000")

-- Meeting filter (!meeting) — archive survives ring buffer turnover
local mPage=wm.chroniclePage(nil,"!meeting")
assert(#mPage.rows>0,"Expected archived meeting rows")
local foundMeeting=false; local foundM5=false
for _,r in ipairs(mPage.rows) do
 if r.attempt=="c100" then foundMeeting=true end
 if r.attempt=="m5" then foundM5=true end
end
assert(foundMeeting,"Expected council meeting in !meeting filter after 15000 ticks")
assert(foundM5,"Expected tick-5 meeting preserved in meeting archive")

-- Exact search by attempt ID
local exact=wm.chroniclePage(nil,"=c100")
assert(#exact.rows>0,"Expected exact match for meeting attempt ID")

-- Pagination across retained rows (descending IDs, no duplicates)
local total=0; local cursor=nil; local lastId=math.huge
repeat
 local p=wm.chroniclePage(cursor,"")
 for _,r in ipairs(p.rows) do
  assert(r.id<lastId,"Rows must descend in ID: "..tostring(r.id).." >= "..tostring(lastId))
  lastId=r.id; total=total+1
 end
 cursor=p.more and lastId or nil
until not cursor
assert(total>0,"Expected paginated rows")

-- Bounded retention: MEMORY_UNIT_MAX=5000
local all=wm.queryMemory({})
assert(#all<=5000,"Memory units must not exceed cap: "..tostring(#all))

print("O03 chronicle browsing passed: tick 5 routine/major/location browsing, tick 15000 browsing, meeting archive survival, pagination, bounded retention, missing actors")
"""

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python TEST_O03.py <path to luau>")
        sys.exit(1)
    with tempfile.TemporaryDirectory() as folder:
        test = Path(folder) / "o03.luau"
        test.write_text("local function fresh()\n"+core+tests, encoding="utf8")
        subprocess.run([sys.argv[1], str(test)], check=True)
