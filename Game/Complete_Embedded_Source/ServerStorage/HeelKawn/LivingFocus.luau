-- HK311: small pure policies shared by the world host. No resource or physics authority.
local L={}
local labels={restoreBench="Fitting a replacement workshop bench",tameHorse="Earning a horse’s trust in the pasture",guildOrder="Making a repair kit at the village workshop",workshopSurvey="Checking the route to a workshop",chop="Gathering timber",mine="Quarrying stone",deliver="Carrying supplies",construct="Building a home",workshopBuild="Building a workshop",furnish="Furnishing a building",gardenTend="Tending crops",homeSurvey="Inspecting housing",workSurvey="Inspecting workshop access",personalStorage="Managing personal supplies",benchCraft="Crafting at a workbench",repairTool="Repairing a tool",homeRest="Resting at home",seekShelter="Seeking shelter",roam="Exploring",gatheringVisit="Visiting a gathering",forage="Gathering food",maintainStructure="Maintaining a building"}
function L.activity(p)
 local t=p.task;local kind=t and t.type
 if p.councilDuty then return "Attending council" end
 if not kind then return "Considering what to do" end
 local text=labels[kind] or (kind:gsub("(%l)(%u)","%1 %2"))
 if p.navigationState=="retry_wait" or p.navigationState=="no_route" or p.navigationState=="no_progress" then text=text.." | finding another route"
 elseif p.navigationState=="budget_wait" then text=text.." | waiting for route search" end
 local d=p.observedDecision
 if d and d.selected==kind and type(d.reason)=="string" then text=text.."\n"..d.reason:sub(1,85) end
 return text
end
function L.retryChanged(r,rev,terrain,pos)
 return r.revision~=rev or r.terrain~=terrain or (r.origin and (r.origin-pos).Magnitude>2)
end
function L.seasonWeight(season,kind,food,residents)
 if season~="Autumn" and season~="Winter" then return 1 end
 if kind=="Repairs" then return season=="Autumn" and 1.45 or 1.2 end
 if kind=="Fields" and food<math.max(1,residents)*3 then return 1.35 end
 return 1
end
function L.updateActivity(person)
        if person.model then
         local head=person.model:FindFirstChild("Head")
         if head then
          local tag=head:FindFirstChild("HKActivity")
          if not tag then
           tag=Instance.new("BillboardGui");tag.Name="HKActivity";tag.Size=UDim2.fromOffset(240,44);tag.StudsOffset=Vector3.new(0,2.8,0);tag.MaxDistance=18;tag.AlwaysOnTop=false
           local label=Instance.new("TextLabel");label.Name="Activity";label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1;label.TextColor3=Color3.fromRGB(230,225,194);label.TextStrokeTransparency=.3;label.TextSize=12;label.TextWrapped=true;label.Parent=tag;tag.Parent=head
          end
          local text=L.activity(person);if tag.Activity.Text~=text then tag.Activity.Text=text end
         end
        end
end
return L
