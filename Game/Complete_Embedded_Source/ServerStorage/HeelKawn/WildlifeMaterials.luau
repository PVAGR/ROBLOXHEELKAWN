-- HeelKawn 215. Pure wildlife material policy; engine-specific contact,
-- ownership, station, reserve and task validation remain in the world adapter.
local M={}
M.MAX=9007199254740990
M.STACK=10
M.ENERGY=.035
local recipes={
 tanHide={output="leather",cost={rawhide=1,wood=1},label="Worked leather"},
 leatherPack={output="basicPack",cost={leather=2,wood=2},label="Leather backpack"},
}
local function quantity(n)
 return type(n)=="number" and n>=0 and n<=M.MAX and n%1==0
end
function M.recipe(id)
 if type(id)~="string" then return nil end
 local r=recipes[id]; if not r then return nil end
 local cost={}; for k,n in pairs(r.cost) do cost[k]=n end
 return {output=r.output,cost=cost,label=r.label}
end
function M.isMaterial(k) return k=="rawhide" or k=="leather" end
-- A carcass is indivisible: always recover food when possible. A hide is
-- recovered only if it fits AFTER the food credit. Roll both back on fault.
-- add and free must be synchronous and must not publish external side effects.
function M.recover(inv,add,free)
 if type(inv)~="table" then return false,0 end
 local food,hide=inv.food,inv.rawhide
 local f,h=food==nil and 0 or food,hide==nil and 0 or hide
 if not quantity(f) or f>=M.MAX or not quantity(h) then return false,0 end
 local function rollback() inv.food=food; inv.rawhide=hide; return false,0 end
 local ok,count=pcall(add,"food",1)
 if not ok or count~=1 or inv.food~=f+1 or inv.rawhide~=hide then return rollback() end
 local capacityOk,space=pcall(free,"rawhide")
 if not capacityOk or not quantity(space) then return rollback() end
 if space==0 or h==M.MAX then return true,0 end
 ok,count=pcall(add,"rawhide",1)
 if not ok or count~=1 or inv.rawhide~=h+1 or inv.food~=f+1 then return rollback() end
 return true,1
end
function M.tradeUnits(item,other)
 local material,base
 if M.isMaterial(item) and (other=="wood" or other=="stone") then return 1
 elseif M.isMaterial(other) and (item=="wood" or item=="stone") then material,base=other,item
 else return nil end
 return material=="rawhide" and (base=="wood" and 2 or 1) or (base=="wood" and 3 or 2)
end
-- True only for materially meaningful, voluntary exchanges. A person without
-- an existing backpack reserves up to two hide/leather units for their own.
-- The engine separately validates live bodies, terms, contact and capacity.
function M.hasPack(inv)
 if type(inv)~="table" then return false end
 if inv.backpack==true then return true end
 for _,k in ipairs({"basicPack","minerPack","farmerPack"}) do if quantity(inv[k]) and inv[k]>0 then return true end end
 return false
end
function M.tradeInterest(inv,give,take,reserve)
 if type(inv)~="table" then return false end
 local n,m=M.tradeUnits(give,take),M.tradeUnits(take,give)
 if not n or not m or not quantity(reserve) then return false end
 local h,l=inv.rawhide or 0,inv.leather or 0
 local have,want=inv[give] or 0,inv[take] or 0
 if not quantity(h) or not quantity(l) or not quantity(have) or not quantity(want) or have<n then return false end
 if M.isMaterial(give) then
  return (M.hasPack(inv) or h+l-n>=2) and want<reserve
 end
 return not M.hasPack(inv) and h+l<2 and have-n>=reserve
end
return M
