-- Isolated executable candidate. Not required by the running world.
-- Host supplies trusted opaque token issuance and current eligible concrete options.
-- Only primitive descriptors cross the model boundary; a token is never authority.
local M={}
local fields={"world","run","actor","body","control"}
local optionFields={"action","target","incarnation","preconditions"}
local function same(a,b,keys)
 if type(a)~="table" or type(b)~="table" then return false end
 for _,key in ipairs(keys) do if a[key]==nil or a[key]~=b[key] then return false end end
 return true
end
local function copy(a,keys)
 local b={};for _,k in ipairs(keys) do local v=a[k];assert(type(v)=="string" or type(v)=="number","missing primitive field: "..k);b[k]=v end;return b
end
function M.freeze(scope,options,observed,expires,issue)
 assert(type(observed)=="number" and type(expires)=="number" and expires>=observed and #options>=1 and #options<=40)
 local registry={scope=copy(scope,fields),observed=observed,expires=expires,options={}}
 local offer={};for _,option in ipairs(options) do
  local d=copy(option,optionFields);local token=issue();assert(type(token)=="string" and #token>0 and not registry.options[token],"invalid or duplicate token")
  registry.options[token]=d;local visible=copy(d,optionFields);visible.token=token;offer[#offer+1]=visible
 end
 return registry,offer
end
function M.resolve(registry,token,liveScope,tick,eligible)
 if not registry or type(token)~="string" or not registry.options[token] then return nil,"unknown_option" end
 if not same(registry.scope,liveScope,fields) then return nil,"scope_changed" end
 if type(tick)~="number" or tick<registry.observed or tick>registry.expires then return nil,"expired_or_invalid_tick" end
 local chosen=registry.options[token];local matched
 for _,candidate in ipairs(eligible) do
  if same(chosen,candidate,optionFields) then if matched then return nil,"ambiguous_exact_option" end;matched=candidate end
 end
 if not matched then return nil,"no_longer_eligible" end
 return matched,"exact_match_only"
end
return M
