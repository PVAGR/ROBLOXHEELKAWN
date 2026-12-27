"""HK286: actual adapter and world excerpts, deterministic Lua 5.4 fixtures.
No real model or engine. Baseline switches to pinned HK285 excerpts."""
import os, unittest
from pathlib import Path
from lua_test_harness import run, extract
import test252, test285
P=Path(__file__).parent
R=P/'Review/HK285_BASE' if os.getenv('HK286_BASELINE')=='1' else P
G=(R/'GenesisBrain.luau').read_text()
W=(R/('HeelKawnWorld.luau' if R!=P else 'host_candidate/HeelKawnWorld.luau')).read_text()
PRE=test252.PRE.replace(test252.B,G,1)
class Offers(unittest.TestCase):
 def test_equal_planner_duplicates_one_live_token(self):
  run(PRE+'''local a=opts[2];local duplicate=table.clone(a);duplicate.weight=8;opts={a,duplicate};B.request=function(kind,payload)offered=payload;assert(#payload.exactOptions==1 and payload.exactOptions[1].priority==8);return {focus='construct',proposal=id,exactToken=payload.exactOptions[1].token} end;assert(not B.advice(p,opts,10,C,'clear',true));assert(cb and B.stats.requested==1);cb();assert(B.pendingReview(p,11,'clear'));local d,prop=B.advice(p,opts,11,C,'clear',true);assert(d==duplicate and prop==id);assert(a.weight==3 and duplicate.weight==8 and #opts==2)''')
 def test_duplicates_emerging_during_review(self):
  run(PRE+'''assert(not B.advice(p,opts,10,C,'clear',true));cb();local d=table.clone(opts[2]);d.weight=9;opts[4]=d;local choice,prop=B.advice(p,opts,11,C,'clear',true);assert(choice==d and prop==id)''')
 def test_conflicting_reasons_still_ambiguous(self):
  run(PRE+'''local a=opts[2];a.intentReason='A';local dup=table.clone(a);dup.intentReason='B';opts={a,dup};assert(not B.advice(p,opts,10,C,'clear',true));assert(not cb and B.stats.requested==0)''')
 def test_distinct_target_identities_still_ambiguous(self):
  run(PRE+'''local a={type='construct',target={id=1},weight=4};local b={type='construct',target={id=1},weight=5};opts={a,b};assert(not B.advice(p,opts,10,C,'clear',true));assert(not cb and B.stats.requested==0)''')
 def test_structurally_equal_distinct_nested_tables_not_merged(self):
  run(PRE+'''local a={type='construct',action={kind='place',type='wall'},weight=4};local b={type='construct',action={kind='place',type='wall'},weight=5};opts={a,b};assert(not B.advice(p,opts,10,C,'clear',true));assert(not cb and B.stats.requested==0)''')
 def test_changed_target_still_rejected(self):
  run(PRE+'''assert(not B.advice(p,opts,10,C,'clear',true));cb();opts[2].componentId=3;assert(not B.advice(p,opts,11,C,'clear',true));assert(B.stats.discarded==1)''')
 def test_conflicting_reason_on_review_rejected(self):
  run(PRE+'''assert(not B.advice(p,opts,10,C,'clear',true));cb();local d=table.clone(opts[2]);d.intentReason='different project reason';opts[4]=d;assert(not B.advice(p,opts,11,C,'clear',true));assert(B.stats.discarded==1)''')
 def test_workshop_stage_in_model_context(self):
  run(PRE+'''opts={{type='workshopBuild',workshopIndex=7,workshopExpansion=true,weight=2}};B.request=function(_,payload)assert(#payload.exactOptions==1);local o=payload.exactOptions[1];assert(o.detail:find('workshopIndex=7',1,true) and o.detail:find('optional workshop expansion',1,true));return {focus='workshopBuild',proposal=id,exactToken=o.token} end;B.advice(p,opts,10,C,'clear',true);cb();assert(B.pendingReview(p,11,'clear'))''')
 def test_live_opt_in(self): self.assertIn('pcall(HKDiag.genesis.advice,person,desires,simTick,HKDiag.creatorBoard,currentWeather,true)',W)
class Workshop(unittest.TestCase):
 def check(self,scenario):
  f=extract(W,'function Survival.workshopOption','function Survival.workshopPlacementAllowed')
  run(test285.PRE+'''simTick=400;people={p};stockpilePart={Position=now};local q={x=0,y=3,z=0};Survival.workshop=q;local cost={stone=3,wood=5};local funds={wood=0,stone=0};local paid=nil;local tried={};Survival.cwReady=function()return true end;Survival.cwSettlement=function()return 'founding' end;Survival.workshopState=function()return 1,paid end;Survival.paidWorkActor=function()return true end;Survival.workshopSteps=function()return {{kind='floor'}}end;Construction.getComponentType=function()return {cost=cost}end;Survival.planFunds=function(_,item)return funds[item] end;Survival.planFundsSnapshot=function()return funds end;Survival.snapshotFunds=function(f,item)return f[item] or 0 end;Person={Reason={sortedKeys=function(t)local r={};for k in pairs(t)do r[#r+1]=k end;table.sort(r);return r end}};local search=false;local wood=true;Survival.prerequisiteGather=function(_,item)tried[#tried+1]=item;if item=='wood' and wood then return {type='chop'},true end;return nil,item=='wood' and search end;Survival.prerequisiteSearchOption=function(_,item)return {type='roam',seekResource=item,prerequisiteSearch=true}end;local traits={community=.6};'''+f+scenario)
 def test_before_survey_can_gather(self):self.check('Survival.workshop=nil;local a=Survival.workshopOption(p,traits);assert(a and a.type=="chop" and a.weight>1 and Survival.workshop==nil)')
 def test_before_survey_can_search(self):self.check('Survival.workshop=nil;wood=false;search=true;local a=Survival.workshopOption(p,traits);assert(a and a.type=="roam" and a.seekResource=="wood")')
 def test_other_shortage_still_actionable(self):self.check('local a=Survival.workshopOption(p,traits);assert(a and a.type=="chop" and tried[1]=="stone" and tried[2]=="wood")')
 def test_all_unavailable_no_unfunded_build(self):self.check('wood=false;assert(not Survival.workshopOption(p,traits));paid={};assert(Survival.workshopOption(p,traits).type=="workshopBuild")')
 def test_matching_chest_progress_not_timeout(self):
  f=extract(W,'function Survival.workshopTimeExpired','function Survival.furnishingTimeExpired')
  run(test285.PRE+'''p.taskStart=0;Survival.recentTravelProgress=function(_,pt) return pt==point end;Survival.standingDeferred=function()return false end;'''+f+'''t.personalMaterialChest={id=1,incarnation='A'};t.approach={id=1,incarnation='A',travelTarget=point,deadline=250};assert(not Survival.workshopTimeExpired(p,t,200));assert(Survival.workshopTimeExpired(p,t,251));assert(Survival.workshopTimeExpired(p,t,281));t.approach.incarnation='B';assert(Survival.workshopTimeExpired(p,t,200))''')
if __name__=='__main__':unittest.main(verbosity=2)
