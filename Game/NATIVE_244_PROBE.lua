-- Read-only, server Command Bar in Studio Play. Repeat after 30 seconds at 1x.
local w=game:GetService('Workspace')
print('HEELKAWN 244 NATIVE PROBE',os.clock())
for _,key in ipairs({'HeelKawnLiveTick','HeelKawnCompletedTick','HeelKawnGatheringHallCount','HeelKawnMeetingReports','HeelKawnStalledJourneyRecoveries','HeelKawnGenesisConnection'}) do print(key,w:GetAttribute(key)) end
