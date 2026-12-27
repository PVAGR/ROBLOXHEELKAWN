-- A single physical correspondence fixture per actual settlement. No jobs,
-- resources, or fabricated resident actions. Mounts only follow completed buildings.
function B.village(p) return tostring(p.settlementId or 'founding') end
local function validVillage(v) return type(v)=='string' and #v>0 and #v<=160 end
function B.mountLive(s,v,construction)
 local m=s.mounts[v]
 if not m or not m.part or not m.part.Parent then return false end
 local c=construction.getComponent(m.id)
 return c~=nil and c.progress>=1 and c.incarnation==m.incarnation and construction.creatorBoardHost(c.id)==m.part.Parent
end
function B.mountPlan(s,candidates,construction,create)
 -- The first accepted host wins. Later houses never replace a valid board.
 for v,m in pairs(s.mounts) do
  if not B.mountLive(s,v,construction) then if m.part then m.part:Destroy() end;s.mounts[v]=nil end
 end
 table.sort(candidates,function(a,b)
  local ar=s.mountRefs[a.village];local br=s.mountRefs[b.village]
  local ap=ar and ar.id==a.id and ar.incarnation==a.incarnation and 0 or 1
  local bp=br and br.id==b.id and br.incarnation==b.incarnation and 0 or 1
  if ap~=bp then return ap<bp end
  if a.order~=b.order then return a.order<b.order end
  if a.id~=b.id then return a.id<b.id end
  return a.village<b.village
 end)
 local occupied={};for _,m in pairs(s.mounts) do occupied[m.id]=true end
 for _,a in ipairs(candidates) do
  if validVillage(a.village) and not s.mounts[a.village] and not occupied[a.id] then
   local c=construction.getComponent(a.id);local host=construction.creatorBoardHost(a.id)
   if c and c.progress>=1 and c.incarnation==a.incarnation and host and host.Parent then
    local part=create(host,a)
    if part and part.Parent==host then
     s.mounts[a.village]={id=a.id,incarnation=a.incarnation,part=part};s.mountRefs[a.village]={id=a.id,incarnation=a.incarnation,kind=a.kind,side=a.side or 1};occupied[a.id]=true
    end
   end
  end
 end
end
function B.mountVisual(host,a,onClick)
 local old=host:FindFirstChild('HeelKawnCreatorBoardFixture')
 if old then old:Destroy() end
 local part=Instance.new('Part');part.Name='HeelKawnCreatorBoardFixture';part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=true;part.Material=Enum.Material.WoodPlanks;part.Color=Color3.fromRGB(105,73,42)
 local shed=a.kind=='stockpile_shed';local post=a.kind=='post';local width=math.min(5.2,host.Size.X*.78);if shed or post then width=4.2 end
 part.Size=Vector3.new(width,2.55,.18)
 local y=math.clamp(3.1-host.Size.Y/2,-host.Size.Y/2+1.3,math.max(-host.Size.Y/2+1.3,host.Size.Y/2-1.3))
 local side=a.side or 1
 if shed then part.CFrame=host.CFrame*CFrame.new(host.Size.X/2+.16,2.25,0)*CFrame.Angles(0,-math.pi/2,0)
 else part.CFrame=host.CFrame*CFrame.new(0,y,side*(host.Size.Z/2+.13))*CFrame.Angles(0,side==1 and math.pi or 0,0) end
 part:SetAttribute('CreatorBoardVillage',a.village);part:SetAttribute('CreatorBoardHost',a.id)
 local surface=Instance.new('SurfaceGui');surface.Name='Inscription';surface.Face=Enum.NormalId.Front;surface.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;surface.PixelsPerStud=65;surface.LightInfluence=.15;surface.Parent=part
 local background=Instance.new('Frame');background.Size=UDim2.fromScale(1,1);background.BackgroundColor3=Color3.fromRGB(68,45,27);background.BorderSizePixel=0;background.Parent=surface
 local inset=Instance.new('Frame');inset.Position=UDim2.fromScale(.04,.07);inset.Size=UDim2.fromScale(.92,.86);inset.BackgroundColor3=Color3.fromRGB(185,149,96);inset.BorderSizePixel=0;inset.Parent=background
 local label=Instance.new('TextLabel');label.Size=UDim2.fromScale(1,.68);label.BackgroundTransparency=1;label.Font=Enum.Font.Garamond;label.TextColor3=Color3.fromRGB(55,36,21);label.TextScaled=true;label.TextWrapped=true;label.Text="CREATOR'S\nBOARD";label.Parent=inset
 local hint=Instance.new('TextLabel');hint.Position=UDim2.fromScale(0,.7);hint.Size=UDim2.fromScale(1,.22);hint.BackgroundTransparency=1;hint.Text='Read correspondence';hint.Font=Enum.Font.GothamMedium;hint.TextScaled=true;hint.TextColor3=Color3.fromRGB(55,36,21);hint.Parent=inset
 local detector=Instance.new('ClickDetector');detector.MaxActivationDistance=160;detector.Parent=part;detector.MouseClick:Connect(function(player)onClick(player,a.village)end)
 local offset=host.CFrame:ToObjectSpace(part.CFrame)
 local connection=host:GetPropertyChangedSignal('CFrame'):Connect(function() if part.Parent==host then part.CFrame=host.CFrame*offset end end)
 part.Destroying:Connect(function() connection:Disconnect() end)
 part.Parent=host;return part
end
