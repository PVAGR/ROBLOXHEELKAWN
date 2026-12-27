import unittest
from TEST_HK326 import source, extract, luau, decisions

def setup():
    return decisions()+extract('GenesisBrain','local answered={}','function S.sweep')+"""
local game={GetService=function(self)return self end,SetAttribute=function()end,GetAttribute=function()end}
local demand,exactQueue={},{}
local function queueExact()end
B.enabled=function()return true end
B.shadowCall=function()end
B.stats.discarded=0
p.name="Resident"
""" + extract("GenesisBrain","function B.audit","function B.coverage")+extract("GenesisBrain","function B.advice","\nreturn B")+"""
local opts={{type="repairTool",toolKind="axe",weight=2}}
local reg,offers=exactOffer(opts,p,10,exactEligible(opts))
local r={focus="repairTool",identity=p.identityKey,body=p.model,epoch=0,bodyEpoch=0,tick=10,started=os.clock(),completed=os.clock(),signature=signature(p),weather="clear",registry=reg,token=offers[1].token,proposal="job"}
advisory[p]=r
assert(not B.advice(p,{},11,nil,"clear") and r.focus and B.stats.deferred==1)
"""
class Review(unittest.TestCase):
    def test_recover(self):
        luau(setup()+"""
assert(B.advice(p,opts,15,nil,"clear")==opts[1] and not r.focus and B.stats.recovered==1)
""")
    def test_reject(self):
        luau(setup()+"""
assert(not B.pendingReview(p,42,"clear"))
opts[1].toolKind="hoe"
assert(not B.advice(p,opts,15,nil,"clear") and not r.focus and B.stats.discarded==1)
""")
    def test_history(self):
        luau(setup()+"""
answered.resident={entry="old",outcome="old",everStarted=true,everObserved=true}
B.reply(p,{traceId=string.rep("b",32),proposal="new",focus="repairTool"},12,"action")
local a=B.audit({p},1,12)
assert(a.started==1 and a.observed==1 and a.rows[1][4]=="review" and a.rows[1][5]~="old")
""")
