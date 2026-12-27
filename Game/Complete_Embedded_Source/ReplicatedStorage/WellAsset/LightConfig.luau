-- Local decorative lighting. No external asset-module execution.
local Lighting=game:GetService("Lighting")
local model=script.Parent
local lights={}
for _,part in ipairs(model:GetDescendants()) do
 if part:IsA("BasePart") and part.Name=="LightPart" then
  local light=part:FindFirstChild("qSpotLight")
  if not light then light=Instance.new("SpotLight"); light.Name="qSpotLight"; light.Parent=part end
  if light:IsA("SpotLight") then
   light.Face=Enum.NormalId.Bottom; light.Angle=120; light.Range=60; light.Color=Color3.fromRGB(255,237,183); light.Brightness=1; light.Shadows=true
   lights[#lights+1]=light
  end
 end
end
local function refresh()
 local hour=workspace:GetAttribute("HeelKawnVisualClock") or Lighting.ClockTime
 local night=hour>=17.5 or hour<=6.25
 for _,light in ipairs(lights) do if light.Parent then light.Enabled=night end end
end
refresh(); workspace:GetAttributeChangedSignal("HeelKawnVisualClock"):Connect(refresh)
