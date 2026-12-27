-- Optional Studio Server Command Bar check. Start during Play after entering the world.
-- One read-only two-minute watch. Reports unusual steps for inspection, never moves bodies.
task.spawn(function()
 local folder=assert(workspace:FindFirstChild("Animals"),"Enter the world and wait for the pastures.")
 local ids,positions,tally={},{},{horse=0,hound=0,goat=0}
 local prompts=0
 for _,m in ipairs(folder:GetChildren()) do
  local id=m:GetAttribute("AnimalId")
  if id then
   assert(not ids[id],"Two animals have the same identity")
   assert(m:IsA("Model") and m.PrimaryPart,"Animal body is missing")
   ids[id]=m
   local kind=m.Name:match("^Horse ") and "horse" or m.Name:match("^Hound ") and "hound" or m.Name:match("^Hill goat ") and "goat"
   assert(kind,"Unknown herd member")
   tally[kind]+=1
   local bound={}
   for _,q in ipairs(m:GetDescendants()) do
    if q:IsA("ProximityPrompt") then
     assert(not bound[q.KeyboardKeyCode],"Repeated key on one animal")
     bound[q.KeyboardKeyCode]=true
     prompts+=1
    end
   end
   assert(bound[Enum.KeyCode.L] and bound[Enum.KeyCode.P],"Missing feeding or wait prompt")
   positions[id]=m.PrimaryPart.Position
  end
 end
 print("Horses",tally.horse,"Hounds",tally.hound,"Goats",tally.goat,"Prompts",prompts)
 if tally.horse~=9 or tally.hound~=6 or tally.goat~=6 or prompts~=42 then
  warn("Different from the HK312 fresh-world population. Check whether this is a returning world.")
 end
 local start=os.clock()
 local last=start
 local gaps,odd,frames=0,0,0
 while os.clock()-start<120 do
  task.wait(.08)
  local now=os.clock()
  local dt=now-last
  if dt>.35 then gaps+=1 end
  for id,m in pairs(ids) do
   assert(m.Parent==folder and m.PrimaryPart and m:GetAttribute("AnimalId")==id,"Lost or replaced animal "..id)
   local point=m.PrimaryPart.Position
   local d=(point-positions[id]).Magnitude
   if d>4+dt*55 then
    odd+=1
    if odd<=12 then warn("Inspect movement",id,m.Name,m:GetAttribute("Keeper"),d,"studs after",dt,"seconds") end
   end
   positions[id]=point
  end
  frames+=1
  last=now
 end
 print("Pasture checks",frames,"Long intervals",gaps,"Unusual movements",odd)
 print("Open halls",workspace:GetAttribute("HeelKawnGatheringHallCount"),"Boards",workspace:GetAttribute("HeelKawnCreatorBoardCount"),"Workshop uses",workspace:GetAttribute("HeelKawnWorkshopUses"))
end)
