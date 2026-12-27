-- Optional, read-only. Use once from the Studio server Command Bar while the world is open.
local w=game:GetService("Workspace")
local ids,wards={},{}
local total,people,shafts=0,0,0
for _,m in ipairs(w:GetDescendants()) do
 if m:IsA("Model") and m:GetAttribute("Keeper")==true then
  local id=m:GetAttribute("VeilIndex")
  local ward=m:GetAttribute("Ward")
  assert(id and not ids[id] and not wards[ward] and m.PrimaryPart,"Missing or duplicate keeper")
  ids[id]=true;wards[ward]=true;total=total+1
  print(id,ward,m.Name,m:GetAttribute("Activity"),m:GetAttribute("ReviewID") or "No review",m.PrimaryPart.Position)
 elseif m:IsA("Model") and m:GetAttribute("People") and m:GetAttribute("Keeper")==false and not m.Name:find("projection") then people=people+1
 elseif m:IsA("BasePart") and m.Name=="Downcast" then shafts=shafts+1 end
end
print("Build",w:GetAttribute("HeelKawnBuild"),"Keeper count",total,"Frontier people",people,"Excavations",shafts)
assert(total==8 and people>=16,"Wait for the world to open or inspect the server log")
print("For saved observations, open Councils, Amarith and Verify review.")
