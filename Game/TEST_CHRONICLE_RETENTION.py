"""Exercise the production history module without starting Roblox remotes."""
from pathlib import Path
import subprocess
import sys
import tempfile

source = Path(__file__).parent / 'Complete_Embedded_Source/ServerStorage/HeelKawn/WorldMemory.luau'
checks = """
end
local w=fresh()
local m={id="c1",index=1,people={{name="Ash",identity="a"},{name="Reed",identity="b"}}}
w.recordMeeting("start",m,nil,1)
w.recordMeeting("turn",m,{name="Ash",text="Repair the bridge."},2)
w.recordMeeting("end",m,"report received",3)
w.storeMemoryUnit({category="meeting",tick=4,metadata={attempt="c10"}})
for i=5,15000 do w.storeMemoryUnit({tick=i,description="Routine"}) end
local data=w.exportState()
assert(#data.memoryUnits==5000 and #data.olderMeetings==4)
local r=fresh()
r.importState(data)
local entries=r.chroniclePage(nil,"=c1").rows
assert(#entries==3 and entries[1].outcome=="report received")
assert(entries[2].said=="Repair the bridge." and entries[3].participants[2]=="Reed")
assert(#r.chroniclePage(nil,"!meeting").rows==4)
assert(r.chroniclePage(nil,"@5").rows[1].tick==4)
local cursor=nil
local last=math.huge
local total=0
repeat
 local page=r.chroniclePage(cursor,"")
 for _,v in ipairs(page.rows) do
  assert(v.id<last);last=v.id;total+=1
 end
 cursor=page.more and last or nil
until not cursor
assert(total==5004)
local old=fresh()
data.olderMeetings=nil
old.importState(data)
assert(#old.chroniclePage(nil,"!meeting").rows==0)
for i=1,300 do old.storeMemoryUnit({category="meeting",tick=15000+i}) end
for i=1,5000 do old.storeMemoryUnit({tick=15300+i}) end
assert(#old.exportState().olderMeetings==256)
print("15,000 tick history, minutes, pagination, cap and legacy reload passed")
"""
if __name__ == "__main__":
    raw=source.read_text(encoding="utf8")
    with tempfile.TemporaryDirectory() as temp:
        path=Path(temp)/"history.luau"
        path.write_text("local function fresh()\n"+raw[raw.index("local WorldMemory = {}"):]+checks, encoding="utf8")
        subprocess.run([sys.argv[1],str(path)],check=True)
