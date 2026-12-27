import unittest
from TEST_HK326 import source, extract, luau, decisions

class Health(unittest.TestCase):
    def run_report(self,body):
        luau(extract("FirstLight"," local function healthReport"," local viewMode=")+"""
local d={tick=145,total=6,parts=12,deferred=4,recovered=1,discarded=7}
local state={}
local function attr(key)return state[key]end
"""+body)
    def test_temporary(self):
        self.run_report("""
local r,alert=healthReport(d,attr,true,2,5)
assert(not alert and r[2][2]=="Temporary world" and r[7][2]:find("5 texture"))
assert(r[8][2]:find("Stopping Play"))
""")
    def test_save(self):
        self.run_report("""
state={HKSavePhase="Uploading",HearthSaving=true}
local r=healthReport(d,attr,false,0,0)
assert(r[8][2]:find("in progress"))
state={HKSavePhase="Verified",HKVerifiedGen=2,HKVerifiedBytes=2500000,HKVerifiedTick=120,HKSaveUploadMs=177}
r=healthReport(d,attr,false,0,0)
assert(r[3][2]:find("25 ticks") and r[4][2]:find("177 ms"))
state.HKSavePhase="Upload halted"
local alert
r,alert=healthReport(d,attr,false,0,0)
assert(alert and r[8][2]:find("unsaved") and not r[4][2]:find("177 ms"))
""")
    def test_faults(self):
        self.run_report("""
d.fauna={deer=9,wolves=3,births=4,deaths=2}
local r,alert=healthReport(d,attr,false,3,4)
assert(r[6][2]:find("9 deer") and not alert)
d.wildlifeFault=true; d.error="clock failed"
r,alert=healthReport(d,attr,false,3,4)
assert(alert and r[6][2]:find("stopped") and r[8][2]:find("stopped"))
""")
