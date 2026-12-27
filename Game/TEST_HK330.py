import unittest
from TEST_HK326 import source, extract, luau, decisions

from local_checkpoint import checksum

def code():
    return "local WorldSave={}\n"+extract('WorldSave','local function computeChecksum','local function prepareSave')+extract('WorldSave',' local V={}; WorldSave.Continuity=V',' -- Backend contract:')

class Checkpoints(unittest.TestCase):
    def test_compatible(self):
        expected=checksum({'wire':{'rows':[[1,False],['x',{'rows':[[2,'hi'],[5,True]]}]]},'checksum':0})
        luau(code()+"""
local wire=V.encode({[1]=false,x={[2]="hi",[5]=true}})
assert(wire.rows[1][1]==1 and wire.rows[2][1]=="x")
assert(computeChecksum({wire=wire,checksum=7})=="""+str(expected)+""")
assert(V.decode(wire).x[5])
""")
    def test_extra_fields(self):
        luau(code()+"""
local row={true,false};local t={wire={rows={row}}}
local h=computeChecksum(t)
row.extra=1
assert(h~=computeChecksum(t))
row.extra=nil
t.wire.extra=false
assert(h~=computeChecksum(t))
t.wire.extra=nil
row[2]=row
assert(not pcall(computeChecksum,t))
assert(not pcall(V.encode,{[false]=1}))
assert(not pcall(V.encode,{x=0/0}))
""")
