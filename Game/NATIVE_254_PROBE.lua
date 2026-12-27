-- Read-only, Roblox Studio SERVER command bar during Play.
local w=game:GetService('Workspace')
local report={}
for _,key in ipairs({'HeelKawnExactDecisionEnabled','HeelKawnExactBound','HeelKawnExactEntered','HeelKawnExactAcked','HeelKawnExactQueued','HeelKawnExactReceiptError','HeelKawnExactReceiptOverflow','HeelKawnGenesisConnection','HeelKawnModelWork','HeelKawnModelProposals','HeelKawnModelApplied','HeelKawnModelDiscarded','HeelKawnModelFailures','HeelKawnCompletedTick','HeelKawnRuntimeStatus'}) do report[key]=w:GetAttribute(key) end
print('HK254_LIVE '..game:GetService('HttpService'):JSONEncode(report))
