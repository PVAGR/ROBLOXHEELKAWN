import unittest
from pathlib import Path
from lua_test_harness import run
SRC=(Path(__file__).parent/'Review/HK255H/DebitGuard.luau').read_text()
PRE='local G=(function()\n'+SRC+'\nend)()\n'+'''local scope={world='w',run='r',actor='a',body=1,control=1};local inv={wood=5,kit_bed=1};local state={scope=scope,revision=3,tick=5,task='t',committed={},holds={bench={expires=20,held={wood=4}}}};local req={scope=scope,revision=3,tick=6,id='e',task='t',authority='personal',cost={wood=2}};'''
class Guard(unittest.TestCase):
 def test_competing_and_urgent(self):run(PRE+"assert(not G.plan(inv,state,req));req.urgentAuthorized=true;local p=assert(G.plan(inv,state,req));assert(p.releaseBeforeDebit[1]=='bench' and p.expectedAfter.wood==3 and inv.wood==5 and state.holds.bench)")
 def test_stale_task_epoch(self):run(PRE+"req.task='old';assert(not G.plan(inv,state,req));req.task='t';req.scope={world='w',run='r',actor='a',body=2,control=1};assert(not G.plan(inv,state,req))")
 def test_kit_direct_payment(self):run(PRE+"req.cost={kit_bed=1};local p=assert(G.plan(inv,state,req));assert(p.expectedAfter.kit_bed==0 and p.expectedAfter.wood==nil and inv.kit_bed==1)")
 def test_held_project_crafting(self):run(PRE+"req.project='bench';req.cost={wood=4};local p=assert(G.plan(inv,state,req));assert(p.expectedAfter.wood==1 and inv.wood==5);req.cost={wood=5};assert(not G.plan(inv,state,req))")
 def test_barter_loss_duplicate_communal(self):run(PRE+"req.cost={wood=1};assert(G.plan(inv,state,req));inv.wood=3;assert(not G.plan(inv,state,req));inv.wood=5;state.committed.e=true;assert(not G.plan(inv,state,req));state.committed.e=nil;req.authority='communal';assert(not G.plan(inv,state,req))")
 def test_acquisition_and_expiry(self):run(PRE+"inv.wood=6;assert(G.plan(inv,state,req));req.tick=20;assert(not G.plan(inv,state,req))")
if __name__=='__main__':unittest.main()
