-- Read-only. Studio server command bar during Play.
local f=game:GetService('ServerStorage'):FindFirstChild('HeelKawnRouteEvidence251')
assert(f and f:IsA('BindableFunction'),'HK251 route evidence unavailable')
local e=f:Invoke(true);local rows=e.recent or {};e.recent=nil
local http=game:GetService('HttpService')
print('HK251_ROUTE_SUMMARY '..http:JSONEncode(e))
for i,row in ipairs(rows) do print('HK251_ROUTE_ROW '..i..'/'..#rows..' '..http:JSONEncode(row)) end
