-- Optional one-shot Studio Server Command Bar readout, after the world opens.
-- This only reads. There are no requests, callbacks or simulated actions.
local w=game:GetService("Workspace")
local totals={teams=0,travelling=0,trees=0,roads=0}
local found,seen={},{}
for _,obj in ipairs(w:GetDescendants()) do
 if obj:GetAttribute("Packhorse") then
  totals.teams+=1
  if obj:GetAttribute("OnRoad") then totals.travelling+=1 end
  if seen[obj.Name] then warn("Duplicate packhorse",obj.Name) end
  seen[obj.Name]=true
 end
 if obj:GetAttribute("TreeSpecies") then totals.trees+=1 end
 if obj:GetAttribute("Paved") then totals.roads+=1 end
 local work=obj:GetAttribute("VillageWork")
 if work then found[work]=true end
end
local names={}
for k in pairs(found) do names[#names+1]=k end
table.sort(names)
print("Build",w:GetAttribute("HeelKawnBuild"),"Local tutor enabled",w:GetAttribute("HK304Tutor"),"Mixer",w:GetAttribute("HKSound"))
print("Current council",w:GetAttribute("HKCouncilStage"),w:GetAttribute("HKCouncilName"))
print("Packhorses",totals.teams,"moving",totals.travelling,"tagged trees",totals.trees,"paved cells",totals.roads,"visible works",table.concat(names,", "))
print("Asset diagnostic",w:GetAttribute("HKStudioAssetNotice") or "No matching warning captured by the server")
