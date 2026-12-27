-- HK216 settlement commerce. Pure bounded stack transaction and quote policy.
local E={}
E.MAX=9007199254740990
E.QUOTE_LIFETIME=12
E.REFRESH_COOLDOWN=1.2
E.MAX_ROWS=8
E.MAX_PEERS=12
local function quantity(x)
 return type(x)=="number" and x>=0 and x<=E.MAX and x%1==0
end
local function key(k)
 return type(k)=="string" and #k<=80 and #k>0
end
function E.validToken(s)
 return type(s)=="string" and #s<=24 and s:match("^m%d+$")~=nil
end
function E.tradePairs()
 local rows={}
 for _,material in ipairs({"leather","rawhide"}) do
  for _,base in ipairs({"wood","stone"}) do
   rows[#rows+1]={give=base,take=material}
   rows[#rows+1]={give=material,take=base}
  end
 end
 return rows
end
-- Side A gives n of give, receives m of take; side B is reciprocal.
-- The engine validates ownership, contact, permissions and post-debit capacity.
function E.plan(a,b,give,take,n,m)
 if type(a)~="table" or type(b)~="table" or a==b or not key(give) or not key(take) or give==take or not quantity(n) or n==0 or not quantity(m) or m==0 then return nil end
 local ag,at,bg,bt=a[give],a[take],b[give],b[take]
 ag=ag==nil and 0 or ag;at=at==nil and 0 or at;bg=bg==nil and 0 or bg;bt=bt==nil and 0 or bt
 if not quantity(ag) or not quantity(at) or not quantity(bg) or not quantity(bt) or ag<n or bt<m or at>E.MAX-m or bg>E.MAX-n then return nil end
 return {ag=ag-n,at=at+m,bg=bg+n,bt=bt-m}
end
function E.commit(a,b,give,take,n,m)
 local p=E.plan(a,b,give,take,n,m)
 if not p then return false end
 a[give]=p.ag; a[take]=p.at; b[give]=p.bg; b[take]=p.bt
 return true
end
function E.boundQuote(batch,player,actor,now)
 return type(batch)=="table" and batch.player==player and batch.actor==actor and batch.identity==actor.identityKey and batch.body==actor.model and batch.epoch==(actor.controlEpoch or 0) and batch.bodyEpoch==(actor.bodyEpoch or 0) and type(now)=="number" and now>=batch.created and now<batch.expires
end
function E.boundPeer(q,p)
 return type(q)=="table" and q.peer==p and q.identity==p.identityKey and q.body==p.model and q.epoch==(p.controlEpoch or 0) and q.bodyEpoch==(p.bodyEpoch or 0) and q.settlement==(p.settlementId or "founding")
end
return E
