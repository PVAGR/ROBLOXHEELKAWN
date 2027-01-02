-- Layout calculations and tutorial evidence, portable for local regression tests.
local P={}
local function finite(n) return type(n)=="number" and n==n and n>-math.huge and n<math.huge end
local function snap(n,default)
 if not finite(n) then return default end
 return math.max(.5,math.min(1.4,math.floor(n*10+.5)/10))
end
local function sound(n)
 if not finite(n) then return 1 end
 return math.max(0,math.min(1,math.floor(n*4+.5)/4))
end
-- Keep repeated gameplay feedback visible without creating duplicate cards.
function P.noticeRepeat(count)
 if not finite(count) or count<1 then count=1 end
 return math.min(999,math.floor(count)+1)
end
function P.noticeText(text,count)
 if not finite(count) or count<=1 then return text end
 return "[x"..math.min(999,math.floor(count)).."] "..text
end
-- Literal, case-insensitive resident discovery across visible identity fields.
function P.residentMatches(person,query)
 if type(person)~="table" then return false end
 query=type(query)=="string" and query:lower():match("^%s*(.-)%s*$") or ""
 if query=="" then return true end
 for _,key in ipairs({"name","profession","task","group","role","family","partner"}) do
  local value=person[key]
  if type(value)=="string" and value:lower():find(query,1,true) then return true end
 end
 return false
end
-- Observer flight must not compete with open gameplay windows or text entry.
function P.observerCanMove(focused,worldOpen,modal,activePanel)
 return not focused and not worldOpen and (not modal or activePanel=="Inspector")
end
-- Never present a previous observer session's snapshot as current.
function P.acceptOverview(mode,visible,kind)
 return mode==true and visible==true and kind=="worldOverview"
end
function P.validOverviewRequest(id)
 return type(id)=="number" and id>=1 and id<=9007199254740991 and id%1==0
end
function P.matchesOverviewRequest(expected,received)
 return P.validOverviewRequest(expected) and expected==received
end
function P.preferences(value)
 value=type(value)=="table" and value or {}
 return {
  windowScale=snap(value.windowScale,1),
  hudScale=snap(value.hudScale,1),
  panelPlacement=value.panelPlacement=="center" and "center" or "top",
  toolbarDensity=value.toolbarDensity=="compact" and "compact" or "comfortable",
  soundLevel=sound(value.soundLevel),
  reducedMotion=value.reducedMotion==true,
  showNotices=value.showNotices~=false,
  showHUD=value.showHUD~=false,
  showTracker=value.showTracker~=false,
  toolbarScale=snap(value.toolbarScale,1),
 }
end
function P.samePreferences(a,b)
 a=P.preferences(a); b=P.preferences(b)
 for k,v in pairs(a) do if b[k]~=v then return false end end
 return true
end
function P.previewInterval(sameAim)
 return sameAim and 0.90 or 0.30
end
function P.previewResponseCurrent(generation,received,blocked)
 return generation==received and not blocked
end
function P.layout(w,h,keepHUD,rawPreferences,itemCount,expanded)
 w=math.max(1,w);h=math.max(1,h)
 local preferences=P.preferences(rawPreferences)
 itemCount=math.max(1,math.floor(tonumber(itemCount) or 9))
 local toolbarScale=math.min(preferences.toolbarScale,math.max(.2,(w-12)/420))
 local logicalWidth=math.max(1,(w-12)/toolbarScale)
 local deckWidth=math.min(logicalWidth,1040)
 local columns=math.max(1,math.min(itemCount,math.floor(deckWidth/102)))
 local rows=expanded==false and 0 or math.ceil(itemCount/columns)
 local dense=preferences.toolbarDensity=="compact" or logicalWidth<580
 local buttonHeight=dense and 25 or 31
 local buttonTop=38
 local rowStep=buttonHeight+4
 local header=buttonTop+rows*rowStep+4
 local hotScale=math.min(preferences.hudScale*(w>=860 and .84 or 1),math.max(0.1,(w-24)/636))
 local bottom=(keepHUD==false or not preferences.showHUD) and 18 or 12+58*hotScale+12+42*hotScale+10
 local top=header*toolbarScale+16
 local available=math.max(1,h-top-bottom-8)
 return {columns=columns,rows=rows,deckWidth=deckWidth,header=header,headerPixels=header*toolbarScale,toolbarScale=toolbarScale,buttonHeight=buttonHeight,buttonTop=buttonTop,rowStep=rowStep,hotScale=hotScale,top=top,bottom=bottom,modalWidth=math.max(1,w-24),modalHeight=available,centerY=top+available/2,preferences=preferences}
end
function P.hudVisible(preferences,panel)
 return P.preferences(preferences).showHUD and (panel==nil or panel=="" or panel=="Inventory")
end
function P.fit(l,w,h,requested)
 requested=snap(requested,1)
 return math.max(0.01,math.min(requested,l.modalWidth/w,l.modalHeight/h))
end
function P.nextPanel(current,requested)
 if requested==nil or requested=="" then return nil end
 if current==requested then return nil end
 return requested
end
function P.nextSlot(current,delta,count)
 count=math.max(1,math.floor(tonumber(count) or 8))
 current=math.max(1,math.min(count,math.floor(tonumber(current) or 1)))
 delta=math.floor(tonumber(delta) or 0)
 return ((current-1+delta)%count)+1
end
-- Touch transfers are deliberately limited to explicit UI targets.
function P.dragIntent(dx,dy,touch)
 if not finite(dx) or not finite(dy) then return false end
 return dx*dx+dy*dy>(touch and 18 or 8)^2
end
function P.touchDestination(kind)
 return kind=="hotbar" or kind=="chest"
end
-- Explicit deposit works without drag gestures; the server remains authoritative.
function P.depositEligible(key,count,depositPolicy)
 return type(key)=="string" and key~="" and key~="hands" and key~="empty" and key~="tool" and finite(count) and count>0 and depositPolicy=="personal"
end
-- Explain why a deposit cannot be attempted; server still validates every request.
function P.depositStatus(key,count,policy,used,capacity)
 if policy~="personal" then return "restricted" end
 if finite(used) and finite(capacity) and used>=capacity then return "full" end
 if not P.depositEligible(key,count,policy) then return "select" end
 return "ready"
end
P.STEPS={
 {id="move",title="Walk into the clearing",hint="Walk with WASD. Hold the right mouse button to look around. N opens the field book.",event="move"},
 {id="met",title="Meet a resident",hint="Walk up to a resident, aim at them and press E.",event="met"},
 {id="wood",title="Gather timber",hint="Follow the marker. Press 1 for hands, aim at a trunk and press E. Leave room for fiber and seeds.",event="wood",target="wood"},
 {id="shared",title="Leave one wood for the village",hint="Stand by the stockpile and aim at it. Hold Shift and press E to share one wood. E alone gives more.",event="shared",target="store"},
 {id="stone",title="Find two stones",hint="Aim at loose stone and press E. Repeat until you have two. Inventory (I) shows the amount.",event="stone",target="stone"},
 {id="tool",title="Make a stone tool",hint="Press C. Choose Stone tool, then wait for the result. A failed trial keeps both stones. X closes the panel.",event="tool"},
 {id="inventory",title="Look inside your pack",hint="Open Inventory (I). Select an item or drag it to a hotbar slot. Close with X.",event="Inventory"},
 {id="berries",title="Forage for food",hint="Press 1. Aim at ripe fruit and press E. When hungry, select the berries and click to eat.",event="berries",target="berries"},
 {id="horse",title="Befriend a horse",hint="Find a wild horse under Councils → Pastures. Hold L beside it three times, four seconds apart. Bring three red berries.",event="horse"},
 {id="bed",title="Make a bed",hint="Choose B > Furnish > Bed. Check the cost and place it on a supported surface.",event="bed"},
 {id="placed",title="Place a building piece",hint="Press B. Choose Furnish > Garden bed for 2 wood, or place a shelter piece.",event="placed"},
 {id="council",title="Visit the council hall",hint="Walk to a hall and open its Board in Councils.",event="council"},
 {id="book",title="Find your landmark",hint="Press N. My first build marks your home. Under Residents you can see who is working nearby.",event="FieldBook"}
}
function P.milestone(step,data)
 if type(data)~="table" or not step then return false end
 if step.id=="stone" then return data.tool~=nil or (data.stone~=nil and (data.carriedStone or 0)>=2) end
 if step.id=="horse" then return data.horseTamed==true end
 return (step.id=="met" or step.id=="bed" or step.id=="council" or step.id=="placed" or step.id=="wood" or step.id=="shared" or step.id=="tool" or step.id=="berries") and type(data[step.id])=="number"
end
function P.matches(step,event)
 return type(step)=="table" and step.event==event
end
function P.actionEvidence(data)
 if type(data)~="table" or data.type~="actionResult" or data.success~=true then return nil end
 local m=type(data.message)=="string" and data.message or ""
 if m:match("^Foraged %d+") or m:match("^Chopped %d+") or m:match("^Mined %d+") then return "gather" end
 if data.action=="eat" and m:match("^Ate ") then return "eat" end
end
return P
