"""A commissioning integration fixture with the real place modules, a synthetic desk order, a mock Roblox engine and a controlled clock."""
import TEST_RETURN_301 as rt
import tempfile
base=rt.Driver.run
def exercise(self,s):
 s=s[:s.index('-- Reproduce a blocked first lot')]+r'''
press("Play new world")
local person=R.census(1)[1];local site=1
local U=T.steward
local works=T.state.works;local h=works[site];local high=works[5]
person.inventory.wood=18;person.inventory.stone=2
person.needs.energy=.99;person.needs.hunger=.99
local ok,note=T.build(person,"Workshop",1,1,1)
assert(ok,note)
local c,q=T.bench(site);assert(c and q)
local p=person.model.PrimaryPart
local pos=Vector3.new(q.x,q.y+3.5,q.z)
local here=p.CFrame
local tick=serializeWorld().simTick
local job={kind="Works",source=5,home=site,at=tick-1,expires=tick+600,action="bundle",completed=0,trace="kit"}
high.directive=table.clone(job);h.compact=table.clone(job)
h.directive={kind="Fields",source=1,home=site,at=tick-1,expires=tick+100,action="sown",completed=0,trace="plant"}
local trial={kind="Works",home=site,started=tick-1,ends=tick+600,action="bundle",trace="kit",count=0,target=1}
high.trials={trial}
for j=1,2 do U.advance(site,"mine",tick,"fixture");U.advance(site,"chop",tick,"fixture") end
assert(high.directive.completed==0 and trial.count==0)
local c2=w.construction.getComponent(c.id)
assert(c2~=c and c.id==c2.id and c2.incarnation==c.incarnation)
local floor=w.construction.floorAt(pos,pos.Y-3)
local roof=w.construction.getOverheadCover(pos,pos.Y+2)
assert(floor and roof and T.workPoint(c,pos),"no covered working position")
assert(not T.fabricate(person,c,floor,roof,tick,"kit"),"paid from a distance")
p.CFrame=CFrame.new(pos)
local stale=table.clone(c);stale.incarnation='wrong'
assert(not T.fabricate(person,stale,floor,roof,tick,"kit"))
assert(not T.fabricate(person,c,nil,roof,tick,"kit"))
assert(not T.fabricate(person,c,floor,nil,tick,"kit"))
assert(not T.fabricate(person,c,floor,roof,tick,"old"))
assert(not T.fabricate(person,c,floor,roof,tick+601,"kit"))
person.inventory.stone=0
assert(not T.fabricate(person,c,floor,roof,tick,"kit"))
assert(person.inventory.wood==2 and not h.spares)
print("PASS wrong site, two chops plus two mines, missing support, stale identity, wrong order, shortage and expiry rejected")
person.inventory.stone=2
local option=assert(Survival.guildOption(person),'no order offered')
assert(option.type=="guildOrder" and option.kitTrace=="kit")
person.task=option;person.taskStart=tick
local points=w.construction.facilityPoints(c.type,c.position,c.rotationY,Survival.bodyRadius(person))
local candidate=nil
for _,v in ipairs(points) do if T.workPoint(c,v) then candidate=v;break end end
assert(candidate,'no working tile')
p.CFrame=CFrame.new(candidate)
-- The engine double has no real ray scene. Assert the real floor and roof and
-- substitute a visible contact at the measured working point for this fixture.
local oldApproach=Survival.approachFacility;local oldContact=Survival.stationContact
Survival.approachFacility=function(who,task,component) return who==person and component.id==c.id and T.workPoint(component,p.Position) end
Survival.stationContact=function(who,component,k,d) return who==person and k=="workbench" and component.id==c.id and (p.Position-component.position).Magnitude<=d end
Survival.guildStep(person,option);assert(option.cutting and not h.spares)
option.cutting=tick-4
Survival.guildStep(person,option)
Survival.approachFacility=oldApproach;Survival.stationContact=oldContact
assert(person.inventory.wood==1 and person.inventory.stone==1 and h.spares==1 and h.kitsMade==1,'kit debit')
assert(high.directive.completed==1 and h.compact.completed==1 and trial.count==1 and h.directive.completed==0)
assert(not T.fabricate(person,c,floor,roof,tick,"kit") and not Survival.guildOption(person))
assert(T.workshopStatus().uses==1 and T.workshopStatus().made==1)
assert(T.root:FindFirstChild("Repair shelf"))
print("PASS actual covered bench, work interval, one wood and one stone, visible spare, exact credit, unrelated local goal preserved")
for n=6,360,6 do T.civicStep(n) end
assert(high.review and high.review.met and high.review.note:find("agreed job is complete",1,true),"missing completion prose must use fallback")
local post=assert(T.halls[1].model:FindFirstChild("Pillar"))
root.CFrame=CFrame.new(post.Position+Vector3.new(0,3,0))
player.inventory.wood=0
U.strike(player,post,false,401);local out=U.strike(player,post,true,402)
assert(out=="Repaired." and h.spares==0 and not T.root:FindFirstChild("Repair shelf"),out)
assert(T.workshopStatus().used==1)
print("PASS paid kit spent once to restore a damaged hall pillar")
'''
 base(self,s)
 raise Done()
class Done(Exception):pass
rt.Driver.run=exercise
with tempfile.TemporaryDirectory() as d:
 try:rt.vm(d,'play')
 except Done:pass
 else:raise AssertionError('test did not reach end')
