"""Actual source fixtures. No Roblox physics, GPU, or real Qwen."""
import sys,unittest,os
from pathlib import Path
R=Path(__file__).resolve().parent
sys.path.insert(0,str(R/'Merge_FirstLight/Tests'))
from portable import adapt,run
H=Path(os.environ.get('HK308_SOURCE_OVERRIDE',str(R/'Complete_Embedded_Source/ServerStorage/HeelKawn')));W=((H/'HeelKawnWorld.luau') if os.environ.get('HK308_SOURCE_OVERRIDE') else R/'Complete_Embedded_Source/ServerScriptService/HeelKawnWorld.luau').read_text()
def chunk(s,a,b):return s[s.index(a):s.index(b,s.index(a))]
class Tests(unittest.TestCase):
 def test_hall_move_and_trade(self):
  source=(H/'DeepRoad.luau').read_text();a=source.rindex('return D');source=source[:a]+'''D.test={visit=visit,finish=finish,phasePoint=phasePoint,homePose=homePose}\n'''+source[a:]
  run((R/'Merge_FirstLight/Tests/engine.lua').read_text()+'\nlocal D=(function()\n'+adapt(source)+'''\nend)()
local credits={};D.steward={advance=function(i,k,t,who)credits[#credits+1]=k end,bias=function()end}
D.river={towns={{name="Fork",pool={food=0,stone=0}},{name="Ford",pool={food=5,stone=0}},{name="Ember",pool={food=5,stone=0}}},state={projects={{},{},{}},edges={},news={{},{},{}}},record=function()end,refresh=function()end}
local function resident(i)return {index=i,name="p"..i,identityKey="p"..i,soul={name="p"..i,adult=true,children={},parents={},line={},nature=i,practice={0,0,0,0},contacts={{opinion=0},{opinion=0},{opinion=0}},memory={},next=0,journeys=0,cargo=0,salt=0}}end
local p,q=resident(1),resident(2);D.people={p,q};D.state={folk={p.soul,q.soul},food=20,salt=6,fruit=0,garden=0,trust=2,log={},ward={lots={{index=1,stage=3,kind="raiseHome"},{index=2,stage=3,kind="raiseHome",owner=2,due=500}},expected=1,history={},customs={{count=0,voices=0,witnesses={}},{count=0,voices=0,witnesses={}},{count=0,voices=0,witnesses={}},{count=0,voices=0,witnesses={}}}}};D.counts={};D.lots={};D.now=10
local function offer(p,k,d)for _,o in ipairs(D.offers(p))do if o.type==k and (not d or o.destination==d)then return o end end end
assert(D.housing().unhoused==2 and D.housing().vacant==1)
local o=assert(offer(p,"settleHome"));assert(D.commit(p,o,nil,{},10));assert(not p.soul.home and D.state.salt==6 and not offer(q,"settleHome"))
local m=p.soul.trip;m.distance=100000;local pos,there,left=D.test.phasePoint(p,100);assert(there);m.distance=m.distance-left
D.test.visit(p,m,100);assert(p.soul.home==1 and D.state.ward.lots[1].owner==1 and credits[1]=="settleHome" and D.test.homePose(p)==pos)
D.test.finish(p,112,true);assert(not p.soul.trip and D.housing().unhoused==1 and D.state.salt==6)
D.now=200;local bad=assert(offer(p,"tradeSalt",1));assert(D.commit(p,bad,nil,{},200));D.test.visit(p,p.soul.trip,400);assert(p.soul.salt==1 and p.soul.cargo==0 and not p.soul.trip.success)
D.test.finish(p,600,false);D.now=600;assert(D.state.salt==6 and not offer(p,"tradeSalt",1) and offer(p,"tradeSalt",2));assert(#credits==1)
assert(D.commit(p,offer(p,"tradeSalt",2),nil,{},700));D.test.visit(p,p.soul.trip,900);assert(D.river.towns[2].pool.food==4 and D.river.towns[2].pool.stone==1 and #credits==1)
D.test.finish(p,1100,true);assert(D.state.food==21 and D.state.salt==5 and credits[2]=="tradeSalt")
''')
 def test_lesson_contact_lifecycle(self):
  f=chunk(W,'function Survival.studyAttempt','function Survival.studyPause')+chunk(W,'function Survival.studyTransfer','function Survival.studyInvitationReady')+chunk(W,'function Survival.studyStep','function Survival.agriculturalActionKey')
  run('''Survival={};simTick=100;local i={technique="haftedTool",teacher="local-7",teacherIdentity="persistent-7",since=95,witnessTick=95,status="considering"};local s={intent=i,witnesses={}};local learned=false;local p={identityKey="learner",model={},controlEpoch=0,bodyEpoch=0,taskStart=100,knowsTechnique=function()return learned end};local teacher={identityKey="persistent-7",model={},controlEpoch=0,bodyEpoch=0,knowsTechnique=function()return true end}
function Survival.studyState()return s end;function Survival.count()end;function Survival.studyReady()return true end;function Survival.studyTeacher()return teacher end;function Survival.helpContact()return true end;function Survival.studyConsent()return true end;function Survival.personKey()return "local-learner"end
local rec={};function p:learnTechnique(k,tick,method,name,origin)assert(k==i.technique and method=="teaching" and origin=="discovery");learned=true;return rec end
function p:techniqueRecord()return rec end;function teacher:techniqueRecord()return {origin="discovery",generation=1,acquiredTick=20,lastSuccessfulTick=90,method="discovery"}end
function teacher:fullName()return "Teacher"end;function Survival.teachable()return true end;function Survival.cwKey(t)return t.identityKey end;function Survival.studyRecord()end
function Survival.studyPause()error("unexpected pause")end
'''+adapt(f)+'''
local t={type="knowledgeLearn",lessonTechnique=i.technique,lessonTeacher=i.teacherIdentity,lessonWitnessTick=95};p.task=t
Survival.studyStep(p,t);assert(t.began==100 and t.lessonTeacher==i.teacherIdentity and t.lessonWitnessTick==95)
for k=101,103 do simTick=k;Survival.studyStep(p,t) end
assert(learned and not p.task and not teacher.task and s.lessonHistory[1].outcome=="completed" and rec.generation==2 and rec.sourceIdentity=="persistent-7" and rec.sourcePracticeTick==90)
-- Parent acceptance uses the same binding even when no offer fields existed.
learned=false;simTick=200;i.since=200;i.witnessTick=nil;i.status="considering";local u={type="knowledgeLearn"};p.task=u;Survival.studyBegin(p,teacher,u,i,false);assert(u.lessonTeacher==i.teacherIdentity and u.lessonWitnessTick==200)
''')
 def test_funded_workshop_followup(self):
  f=chunk(W,'function Survival.workSurveyOption','function Survival.workSurveyStep')
  run('''Survival={};simTick=20;local c={id=1,incarnation="a"};local seen={cause="material",tick=10};HKDiag={town={index=function()return 1 end,mind={workRecovery=function()return {trace="t",observations={["p:1:a"]=seen}}end}}}
function Survival.helpAutonomous()return true end;function Survival.productionStation()return c end;function Survival.productionCapacity()return true end;function Survival.productionMaterial()return {type="mine"}end
local p={identityKey="p",inventory={wood=1,stone=2,fiber=1},needs={hunger=1,energy=1},hasTool=function()return false end}
'''+adapt(f)+'''
local a=assert(Survival.workSurveyOption(p,{}));assert(a.type=="benchCraft" and a.componentId==1 and a.componentIncarnation=="a" and a.productionCost.stone==2)
p.inventory.stone=0;local b=assert(Survival.workSurveyOption(p,{}));assert(b.type=="mine" and b.returnBenchId==1)
p.inventory.stone=2;Survival.productionCapacity=function()return false end;assert(not Survival.workSurveyOption(p,{}))
''')
 def test_hall_model_menu_and_slow_response(self):
  s=(H/'GenesisBrain.luau').read_text();f=chunk(s,'local function exactOffer','local function queueExact')+chunk(s,'local function signature','local function validId')+chunk(s,'function B.pendingReview','function B.advice')
  run('''local B={};local advisory={};local now=190;os.clock=function()return now end;local function finite(x)return type(x)=="number" and x==x end
local Exact={freeze=function(scope,selected,tick,expires,issue)local offers={} for i,r in ipairs(selected)do offers[i]={token=tostring(i),action=r.action,target=r.target,incarnation=r.incarnation}end return {},offers end};local function exactScope()return {}end;local function exactId()return "o"end
'''+adapt(f)+'''
local p={soul={},identityKey="p",model={},needs={hunger=.8,energy=.8,warmth=.8}};local rows={};for i=1,25 do rows[i]={action="tradeSalt",target=tostring(i),incarnation="none",preconditions=tostring(i),detail="",choice={weight=30-i}}end;rows[26]={action="settleHome",target="home",incarnation="none",preconditions="home",detail="",choice={weight=1}}
local _,offers=exactOffer({},p,1,rows);assert(#offers==20);local found=false;for _,o in ipairs(offers)do if o.action=="settleHome" then found=true end end;assert(found)
advisory[p]={focus="settleHome",identity="p",epoch=0,bodyEpoch=0,body=p.model,tick=1,started=1,completed=180,signature=signature(p),needs=p.needs,weather="Clear"};assert(B.pendingReview(p,100,"Clear"));assert(not B.pendingReview(p,2402,"Clear"));assert(not B.pendingReview(p,100,"Rain"));now=302;assert(not B.pendingReview(p,100,"Clear"))
''')
 def test_reinspection_replaces_stale_cause(self):
  run('local M=(function()\n'+adapt((H/'ResidentMind.luau').read_text())+"""\nend)()
local a={trace="t",ends=900,observations={},causes={},productive=0};local t={state={works={{workRecovery={Works=a}}}}}
assert(M.workObserved(t,1,"Works","t","p",1,"a","material",10));assert(not M.workObserved(t,1,"Works","t","p",1,"a","ready",20));assert(M.workObserved(t,1,"Works","t","p",1,"a","ready",310));assert(a.causes.material==0 and a.causes.ready==1 and a.productive==0)
""")
 def test_committed_commission_not_displaced(self):
  f=chunk(W,'function Survival.commissionOpportunity','-- 111:')
  run('''Survival={};simTick=100;local p={spark={artisan={order={status="accepted"}}}};function Survival.artisanReady()return true end;function Survival.artisanCounterPlan()error("new offer preempted")end;function Survival.artisanPlan()return {type="craft"},"accepted"end;function Survival.count()end
'''+adapt(f)+'''
local t=Survival.commissionOpportunity(p,{},true);assert(t.type=="craft");p.commissionReview=0;p.spark.artisan.order=nil;assert(not Survival.commissionOpportunity(p,{},true))
''')
if __name__=='__main__':unittest.main(verbosity=2)
