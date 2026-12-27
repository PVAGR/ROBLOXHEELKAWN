-- Read-only Studio server command bar probe during Play. No world mutation.
local f=game:GetService('ServerStorage'):FindFirstChild('HeelKawnHostProvenance257J')
assert(f and f:IsA('BindableFunction'),'HK257J host provenance unavailable')
print('HK257J_HOST_PROVENANCE '..game:GetService('HttpService'):JSONEncode(f:Invoke()))
