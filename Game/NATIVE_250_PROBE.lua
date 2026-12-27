-- Studio SERVER command bar, read-only. No authority or state changes.
local f=game:GetService('ServerStorage'):FindFirstChild('HeelKawnIntegrationEvidence250')
assert(f and f:IsA('BindableFunction'),'HK250 integration evidence not available')
local e=f:Invoke();print('HK250_INTEGRATION '..game:GetService('HttpService'):JSONEncode(e))
