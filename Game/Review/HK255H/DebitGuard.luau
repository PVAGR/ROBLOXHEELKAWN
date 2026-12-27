-- Reference only. Read actual host inventory, never copy or mutate it here.
-- Caller must validate task/authority, then apply existing debit exactly once
-- and reconcile holds in the same no-yield host transaction. Not an authorization API.
local G={}
local function qty(n) return type(n)=='number' and n>=0 and n<=24000000 and n%1==0 end
local function validkey(k) return type(k)=='string' and #k>0 and #k<=160 end
local function same(a,b)
 if type(a)~='table' or type(b)~='table' then return false end
 for _,k in ipairs({'world','run','actor','body','control'}) do if a[k]==nil or a[k]~=b[k] then return false end end
 return true
end
function G.plan(inv,state,req)
 if type(inv)~='table' or type(state)~='table' or type(req)~='table' or not same(state.scope,req.scope) or not qty(state.revision) or state.revision~=req.revision then return nil,'stale scope or revision' end
 if not qty(req.tick) or not qty(state.tick) or req.tick<state.tick or type(state.holds)~='table' or type(state.committed)~='table' or not validkey(req.id) or state.committed[req.id] then return nil,'invalid or duplicate request' end
 if req.authority~='personal' or not validkey(req.task) or req.task~=state.task or type(req.cost)~='table' or not next(req.cost) then return nil,'task or authority mismatch' end
 if req.project~=nil and not validkey(req.project) then return nil,'project mismatch' end
 local totals={};local others={};local releases={};local owned=state.holds[req.project or '']
 if req.project and not owned then return nil,'missing project hold' end
 for project,h in pairs(state.holds) do
  if not validkey(project) or type(h)~='table' or not qty(h.expires) or type(h.held)~='table' then return nil,'invalid hold' end
  if h.expires<=req.tick then return nil,'reconcile expired holds first' end
  for k,n in pairs(h.held) do
   if not validkey(k) or not qty(n) then return nil,'invalid hold quantity' end
   totals[k]=(totals[k] or 0)+n
   if project~=req.project then others[k]=(others[k] or 0)+n end
  end
 end
 for k,n in pairs(totals) do if not qty(inv[k] or 0) or n>(inv[k] or 0) then return nil,'stock lost; reconcile holds' end end
 local after={};local conflict=false
 for k,n in pairs(req.cost) do
  if not validkey(k) or not qty(n) or n==0 or not qty(inv[k] or 0) or n>(inv[k] or 0) then return nil,'insufficient stock or invalid cost' end
  if req.project and ((owned.held[k] or 0)<n) then return nil,'project hold insufficient' end
  after[k]=(inv[k] or 0)-n
  if after[k]<(others[k] or 0) then conflict=true end
 end
 if conflict then
  if req.project or req.urgentAuthorized~=true then return nil,'competing holds' end
  for k in pairs(state.holds) do releases[#releases+1]=k end;table.sort(releases)
 end
 return {id=req.id,revision=state.revision,expectedAfter=after,releaseBeforeDebit=releases,project=req.project,requiresHostCommit=true}
end
return G
