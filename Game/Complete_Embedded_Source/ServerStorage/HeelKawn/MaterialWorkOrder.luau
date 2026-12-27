-- Pure, transient made-to-order leather contract policy. The existing local
-- barter registry remains the sole order owner and settlement authority.
local O={}
O.KIND="tanHide"
O.ACCEPT_TICKS=24
O.LIFETIME=120
O.WORK_TICKS=6
O.RETURN_BUDGET=12
O.BENCH_RANGE=12
O.MAX_CANDIDATES=12
O.PLAYER_RADIUS=24
O.MAX=9007199254740990
local function integer(n)
 return type(n)=="number" and n>=0 and n<=O.MAX and n%1==0
end
function O.project(inputs,woodReserve)
 if type(inputs)~="table" or not integer(woodReserve) then return nil end
 local h,w,l=inputs.rawhide,inputs.wood,inputs.leather
 h=h==nil and 0 or h;w=w==nil and 0 or w;l=l==nil and 0 or l
 if not integer(h) or not integer(w) or not integer(l) or h<1 or w<1 or l~=0 or w-1<woodReserve then return nil end
 return {rawhide=h-1,wood=w-1,leather=1}
end
function O.init(o,tick)
 if type(o)~="table" or o.manufacture~=nil or o.give~="stone" or o.take~="leather" or not integer(tick) or tick>O.MAX-O.LIFETIME then return false end
 o.manufacture=O.KIND;o.stage="requested";o.requestedTick=tick;o.acceptBy=tick+O.ACCEPT_TICKS;o.expires=tick+O.LIFETIME
 return true
end
function O.live(o,tick)
 if type(o)~="table" or o.manufacture~=O.KIND or o.give~="stone" or o.take~="leather" or not integer(tick) or not integer(o.requestedTick) or o.expires~=o.requestedTick+O.LIFETIME or o.acceptBy~=o.requestedTick+O.ACCEPT_TICKS or tick<o.requestedTick or tick>=o.expires then return false end
 if o.stage=="requested" then return tick<o.acceptBy end
 if type(o.supplierTask)~="table" or not integer(o.acceptedTick) or o.acceptedTick<o.requestedTick or o.acceptedTick>=o.acceptBy or o.acceptedTick>tick then return false end
 if o.stage=="accepted" then return true end
 if not integer(o.workTick) or o.workTick<o.acceptedTick or o.workTick>tick then return false end
 if o.stage=="working" then return true end
 return o.stage=="produced" and integer(o.producedTick) and o.producedTick>=o.workTick+O.WORK_TICKS and o.producedTick<=tick
end
function O.accept(o,task,tick)
 if not O.live(o,tick) or o.stage~="requested" or type(task)~="table" or task.offer~=o or o.expires-tick<O.WORK_TICKS+O.RETURN_BUDGET then return false end
 o.supplierTask=task;o.acceptedTick=tick;o.stage="accepted";return true
end
function O.begin(o,task,tick)
 if not O.live(o,tick) or o.stage~="accepted" or o.supplierTask~=task or o.expires-tick<O.WORK_TICKS+O.RETURN_BUDGET then return false end
 o.workTick=tick;o.stage="working";return true
end
function O.canProduce(o,task,tick)
 return O.live(o,tick) and o.stage=="working" and o.supplierTask==task and tick-o.workTick>=O.WORK_TICKS and o.expires-tick>=O.RETURN_BUDGET
end
-- Call only after the authoritative paid craft has actually succeeded.
function O.produced(o,task,tick)
 if not O.canProduce(o,task,tick) then return false end
 o.producedTick=tick;o.stage="produced";return true
end
function O.canDeliver(o,task,tick)
 return O.live(o,tick) and o.stage=="produced" and o.supplierTask==task
end
-- Call only after successful common barter settlement.
function O.delivered(o,task,tick)
 if not O.canDeliver(o,task,tick) then return false end
 o.stage="delivered";o.deliveredTick=tick;return true
end
function O.cancel(o,tick,reason)
 if type(o)~="table" or o.manufacture~=O.KIND or o.stage=="delivered" or o.stage=="cancelled" then return false end
 o.cancelledFrom=o.stage;o.stage="cancelled";o.cancelledTick=tick;o.reason=reason
 return true
end
return O
