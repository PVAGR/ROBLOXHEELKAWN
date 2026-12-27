-- Paste into Studio server command bar during solo Play. Read-only.
local w=workspace
local counts={}
for _,o in ipairs(w:GetDescendants()) do
 if o:IsA('BasePart') and o.Name=='HeelKawnCreatorBoardFixture' then
  local v=o:GetAttribute('CreatorBoardVillage') or 'unknown'
  counts[v]=(counts[v] or 0)+1
  print('CREATOR BOARD',v,o:GetFullName(),o:GetAttribute('CreatorBoardHost'),o.CanCollide,o.CanQuery)
 end
end
for v,n in pairs(counts) do if n~=1 then warn('DUPLICATE BOARD',v,n) end end
print('HK240',w:GetAttribute('HeelKawnStartup'),w:GetAttribute('HeelKawnCompletedTick'),w:GetAttribute('HeelKawnCreatorBoardCount'),w:GetAttribute('HeelKawnCreatorBoardFoundingReady'),w:GetAttribute('HeelKawnStartupError'))
for _,p in ipairs(game:GetService('Players'):GetPlayers()) do print('CLIENT',p.Name,p:GetAttribute('HeelKawnClientReady'),p:GetAttribute('HeelKawnObserverMode')) end
