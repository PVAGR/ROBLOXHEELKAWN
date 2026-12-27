-- HeelKawnVisuals: non-invasive visual mesh enhancer for HeelKawn.
-- Upgrades primitive world props (vegetation, characters, architecture & furniture)
-- using generated textured 3D MeshParts in ServerStorage.HeelKawn.Assets.
-- Zero modifications to HeelKawnWorld, AI, Qwen3.5:9b, civilization, or saves.

local Workspace = game:GetService("Workspace")
local ServerStorage = game:GetService("ServerStorage")
local CollectionService = game:GetService("CollectionService")

local hkFolder = ServerStorage:WaitForChild("HeelKawn", 15)
local assets = hkFolder and hkFolder:FindFirstChild("Assets")
local vegAssets = assets and assets:FindFirstChild("Vegetation")
local charAssets = assets and assets:FindFirstChild("Characters")
local propAssets = assets and assets:FindFirstChild("Props")

local UPGRADED_TAG = "HKVisualUpgraded"
local IN_FLIGHT_ATTR = "HKVisualUpgradeInFlight"
local RETRY_MAX=3
local RETRY_DELAYS={0.25,1.0,3.0}
local retryQueue={}
local retryHeartbeat=false
local function queueRetry(node,fn)
 retryQueue[node]={fn=fn,at=node:GetAttribute("HKVisualNextRetry") or os.clock()}
 if retryHeartbeat then return end
 retryHeartbeat=true
 task.spawn(function()
  while next(retryQueue) do
   local now=os.clock()
   for n,item in pairs(retryQueue) do
    if not n.Parent then retryQueue[n]=nil
    elseif now>=item.at and retryAllowed(n) then retryQueue[n]=nil; item.fn() end
   end
   task.wait(.2)
  end
  retryHeartbeat=false
 end)
end
local function retryAllowed(node)
 local now=os.clock(); local nextAt=node:GetAttribute("HKVisualNextRetry") or 0
 local attempts=node:GetAttribute("HKVisualRetryCount") or 0
 return attempts<RETRY_MAX and now>=nextAt
end
local function scheduleRetry(node,reason,fn)
 if not node or not node.Parent then return end
 local attempts=(node:GetAttribute("HKVisualRetryCount") or 0)+1
 node:SetAttribute("HKVisualRetryCount",attempts)
 node:SetAttribute("HKVisualRetryReason",reason or "asset unavailable")
 node:SetAttribute(IN_FLIGHT_ATTR,nil)
 if attempts<RETRY_MAX then
  node:SetAttribute("HKVisualNextRetry",os.clock()+RETRY_DELAYS[attempts])
  if fn then queueRetry(node,fn) end
 else node:SetAttribute("HKVisualRetryTerminal",true) end
end
local function beginUpgrade(node)
 if node:GetAttribute(IN_FLIGHT_ATTR) or CollectionService:HasTag(node, UPGRADED_TAG) or not retryAllowed(node) then return false end
 node:SetAttribute(IN_FLIGHT_ATTR,true); return true
end
local function finishUpgrade(node,success)
 if not node or not node.Parent then return end
 node:SetAttribute(IN_FLIGHT_ATTR,nil)
 if success then CollectionService:AddTag(node,UPGRADED_TAG) end
end

-- Keep each original playable until the replacement exists. A client
-- unable to fetch its geometry can reveal these exact parts locally.
local function cover(part, owner)
 if part:GetAttribute("HKBeforeVisual")==nil then
  part:SetAttribute("HKBeforeVisual",part.Transparency)
  part:SetAttribute("HKBeforeShadow",part.CastShadow)
 end
 if owner then part:SetAttribute("HKVisualOwner",owner) end
 part.Transparency=1
 part.CastShadow=false
end
local function hideOldParts(root, keepNames)
	for _, c in ipairs(root:GetChildren()) do
		if c:IsA("BasePart") and not c:GetAttribute("HKMeshVisual") then
			if not (keepNames and c.Name:match(keepNames)) then
				cover(c)
			end
		end
	end
end

-- ============================================================
-- STAGE 2: VEGETATION MESHES
-- ============================================================
local function attachMeshSet(templateName, parent, basePos, yaw, scale, tintColor, isTree)
	local tpl = vegAssets and vegAssets:FindFirstChild(templateName)
	if not tpl then return nil end
 for _,part in ipairs(tpl:GetDescendants()) do
  if part:IsA("MeshPart") and (not part.Archivable or part.MeshId=="") then return nil end
 end
	local yawCF = CFrame.Angles(0, yaw or 0, 0)
	local meshes = {}
	local canopyParts = {}
	for _, child in ipairs(tpl:GetDescendants()) do
		if child:IsA("MeshPart") then
			local m = child:Clone()
			local isCanopy = child.Name:lower():find("canopy", 1, true) ~= nil or child.Name == "body_geom"
			m.Name = isCanopy and "HKCanopyMesh" or "HKTrunkMesh"
   CollectionService:AddTag(m,"HKFoliage")
			m:SetAttribute("HKMeshVisual", true)
			m:SetAttribute("HKRelPos", child.CFrame.Position * scale)
			m:SetAttribute("HKBaseSize", child.Size * scale)
			m:SetAttribute("HKBaseRot", child.CFrame.Rotation)
			if tintColor then m.Color = tintColor end
			m:SetAttribute("HKOrigColor", m.Color)
			m.Size = child.Size * scale
			m.CFrame = CFrame.new(basePos) * yawCF * CFrame.new(child.CFrame.Position * scale) * child.CFrame.Rotation
			m.Anchored = true
			m.CanCollide = false
			m.CanTouch = false
			m.CanQuery = false
			m.CastShadow = true
			m.Parent = parent
			table.insert(meshes, m)
			if isCanopy then table.insert(canopyParts, m) end
		end
	end
	if #meshes==0 then return nil end
 if isTree then
		local function syncHarvest()
			local avail = parent:GetAttribute("AvailableResource")
			if type(avail) ~= "number" then return end
			local alpha = avail <= 0 and 0.85 or (avail < 3 and 0.35 or 0)
			for _, m in ipairs(canopyParts) do
				if m.Parent then
					local orig = m:GetAttribute("HKOrigColor") or Color3.new(1, 1, 1)
					m.Color = orig:Lerp(Color3.fromRGB(98, 92, 62), alpha)
				end
			end
		end
		parent:GetAttributeChangedSignal("AvailableResource"):Connect(syncHarvest)
		syncHarvest()
	end
	local function applyScale(growth)
		if type(growth) ~= "number" then return end
		local g = math.clamp(growth, 0.2, 2.2)
		for _, m in ipairs(meshes) do
			if m.Parent then
				local bSize = m:GetAttribute("HKBaseSize")
				local rel = m:GetAttribute("HKRelPos")
				if bSize and rel then
					m.Size = bSize * g
					m.CFrame = CFrame.new(basePos) * yawCF * CFrame.new(rel * g) * (m:GetAttribute("HKBaseRot") or CFrame.identity)
				end
			end
		end
	end
	parent:GetAttributeChangedSignal("GrowthScale"):Connect(function()
		applyScale(parent:GetAttribute("GrowthScale"))
	end)
	local initScale = parent:GetAttribute("GrowthScale")
	if type(initScale) == "number" then applyScale(initScale) end
	return meshes
end

local function isTreeNode(node)
	if not node:IsA("BasePart") then return false end
	if node:FindFirstChild("Wood") then return true end
	return node.Name:match("^Tree%d+$") or node.Name:match("^PlantedTree%d+$") or node.Name:match("^Rootsong_%d+$") or node.Name:match("^Greatwood%d+$")
end

local function isBushNode(node)
	if not node:IsA("BasePart") then return false end
	if node.Name:match("^Cactus%d+$") then return false end
	if node:FindFirstChild("Berries") then return true end
	return node.Name:match("Berry") ~= nil
end

local function isCactusNode(node)
	return node:IsA("BasePart") and node.Name:match("^Cactus%d+$") ~= nil
end

-- ============================================================
-- STAGE 3B: CHARACTER ACCESSORY MESHES
-- ============================================================
local function weldMeshToPart(templateName, targetPart, localOffset, scaleVec, tagName)
	if not charAssets or not targetPart or not targetPart.Parent then return nil end
	if targetPart:FindFirstChild(tagName) then return nil end
	local tpl = charAssets:FindFirstChild(templateName)
	local mesh = tpl and tpl:FindFirstChildWhichIsA("MeshPart", true)
	if not mesh or not mesh.Archivable or mesh.MeshId=="" then return nil end
	local m = mesh:Clone()
	m.Name = tagName
	m:SetAttribute("HKMeshVisual", true)
	m.Size = mesh.Size * scaleVec
	m.Anchored = false
	m.CanCollide = false
	m.CanQuery = false
	m.CanTouch = false
	m.Massless = true
	m.CastShadow = true
	m.CFrame = targetPart.CFrame * localOffset
	local w = Instance.new("WeldConstraint")
	w.Part0 = targetPart
	w.Part1 = m
	w.Parent = m
	m.Parent = targetPart
	return m
end

local function upgradeCharacterAccessory(model, child)
	if not child:IsA("BasePart") then return end
	if child.Name == "PersonalBackpack" and not child:GetAttribute("HKMeshReplaced") then
		if weldMeshToPart("BackpackMesh", child, CFrame.new(0, 0.08, 0.04) * CFrame.Angles(0, math.pi, 0), Vector3.new(1.22, 1.15, 1.0), "HKBackpackMesh") then
			cover(child)
			child:SetAttribute("HKMeshReplaced",true)
		end
	elseif child.Name == "PersonalTorchHandle" and not child:GetAttribute("HKMeshReplaced") then
		if weldMeshToPart("TorchMesh", child, CFrame.new(0, 0.15, 0), Vector3.new(1.05, 1.2, 1.05), "HKTorchMesh") then
			cover(child)
			child:SetAttribute("HKMeshReplaced",true)
		end
	end
end

local function upgradeCharacterHeadgear(model)
	local head = model:FindFirstChild("Head")
	local hc = model:FindFirstChild("House colours")
	if not head or not hc or head:GetAttribute("HKHeadgearUpgraded") then return end
	local crown = hc:FindFirstChild("Crown")
	local brim = hc:FindFirstChild("Brim")
	if crown and crown:IsA("BasePart") and brim and brim:IsA("BasePart") then
		local replacement
		-- Match straw hat (Fabric) vs forged kettle helm (Metal) to VillageArt profession hat
		if brim.Material == Enum.Material.Fabric then
			replacement=weldMeshToPart("StrawHatMesh", head, CFrame.new(0, 0.56, 0), Vector3.new(1.06, 1.0, 1.06), "HKStrawHatMesh")
		elseif brim.Material == Enum.Material.Metal then
			replacement=weldMeshToPart("KettleHelmMesh", head, CFrame.new(0, 0.52, 0), Vector3.new(1.12, 1.08, 1.12), "HKKettleHelmMesh")
		end
  if replacement then
   head:SetAttribute("HKHeadgearUpgraded",true)
   cover(crown,"Head");cover(brim,"Head")
   local band=hc:FindFirstChild("Band")
   if band and band:IsA("BasePart") then cover(band,"Head") end
  end
	end
end

local function upgradeCharacter(model)
	if not model:IsA("Model") or CollectionService:HasTag(model, UPGRADED_TAG) then return end
	if not (model.Name:match("^HeelKawnian%d+$") or model.Name:match("^Wanderer%d+$")) then return end
		if not beginUpgrade(model) then return end
		task.defer(function()
			if not model.Parent then return end
		for _, c in ipairs(model:GetChildren()) do
			upgradeCharacterAccessory(model, c)
		end
		upgradeCharacterHeadgear(model)
		model.ChildAdded:Connect(function(c)
			task.defer(function()
				upgradeCharacterAccessory(model, c)
				if c.Name == "House colours" then
					task.wait(0.2)
					upgradeCharacterHeadgear(model)
				end
			end)
		end)
		local hc = model:FindFirstChild("House colours")
			finishUpgrade(model,true)
			if hc then
				hc.ChildAdded:Connect(function()
				task.defer(function() upgradeCharacterHeadgear(model) end)
			end)
		end
	end)
end

-- ============================================================
-- STAGE 4: ARCHITECTURE & VILLAGE PROPS
-- ============================================================
local PROP_MAP = {
	hearth         = {template="HearthMesh",        sizeScale=Vector3.new(1.42, 1.12, 1.42), yShift=0.05},
	workbench      = {template="WorkbenchMesh",     sizeScale=Vector3.new(1.42, 1.05, 1.22), yShift=0.0},
	chest          = {template="ChestMesh",         sizeScale=Vector3.new(1.68, 1.02, 1.56), yShift=0.0},
	bed            = {template="BedMesh",           sizeScale=Vector3.new(1.30, 0.95, 1.48), yShift=0.0},
	garden_bed     = {template="GardenBedMesh",     sizeScale=Vector3.new(1.02, 0.85, 1.02), yShift=0.0},
	stockpile_shed = {template="StockpileShedMesh", sizeScale=Vector3.new(1.05, 1.05, 1.05), yShift=0.0},
}

local function matchPropKey(name)
	local lower = name:lower()
	for key, spec in pairs(PROP_MAP) do
		if lower:sub(1, #key) == key and (lower == key or lower:sub(#key + 1, #key + 1):match("[_%d]")) then
			return key, spec
		end
	end
	return nil
end

local function upgradeConstructionPart(part)
	if not part:IsA("BasePart") or CollectionService:HasTag(part, UPGRADED_TAG) then return end
	local rawType = part:GetAttribute("Type") or part:GetAttribute("ComponentType") or part.Name
	local key, spec = matchPropKey(tostring(rawType))
	if key and propAssets then
			if not beginUpgrade(part) then return end
			task.defer(function()
				if not part.Parent then return end
			local tpl = propAssets:FindFirstChild(spec.template)
			local mesh = tpl and tpl:FindFirstChildWhichIsA("MeshPart", true)
				if not mesh or not mesh.Archivable or mesh.MeshId=="" then scheduleRetry(part,"prop mesh unavailable"); return end
			local m = mesh:Clone()
			m.Name = "HKPropMesh_" .. key
			m:SetAttribute("HKMeshVisual", true)
			m.Size = mesh.Size * spec.sizeScale
			-- Seat cleanly on bottom of component bounding box so zero floating
			local bottomLocal = -part.Size.Y * 0.5 + spec.yShift
			m.CFrame = part.CFrame * CFrame.new(0, bottomLocal + m.Size.Y * 0.5, 0)
			m.Anchored = true
			m.CanCollide = false
			m.CanQuery = false
			m.CanTouch = false
			m.CastShadow = true
				m.Parent = part
				cover(part)
				finishUpgrade(part,true)
		end)
		return
	end
	-- Warm up architectural primitives subtly without altering collision or colors forced by Township
	local n = part.Name:lower()
	if n:find("grand_wall", 1, true) then
		if part.Material == Enum.Material.Wood or part.Material == Enum.Material.Plastic then
			part.Material = Enum.Material.Plaster
		end
	elseif n:find("grand_roof", 1, true) then
		if part.Material == Enum.Material.WoodPlanks or part.Material == Enum.Material.Plastic then
			part.Material = Enum.Material.RoofShingles
		end
	elseif n:find("grand_floor", 1, true) then
		part.Material = Enum.Material.WoodPlanks
	end
end

local function upgradeNode(node)
	if node:IsA("Model") then
		upgradeCharacter(node)
		return
	end
	if node:IsA("Folder") and node.Name == "ConstructionComponents" then
		node.ChildAdded:Connect(upgradeConstructionPart)
		local list = node:GetChildren()
		for i, c in ipairs(list) do
			upgradeConstructionPart(c)
			if i % 80 == 0 then task.wait() end
		end
		return
	end
	if CollectionService:HasTag(node, UPGRADED_TAG) then return end
	if node:GetAttribute("HKNativeGreatwood") then return end
	if isTreeNode(node) then
		if not beginUpgrade(node) then return end
		task.defer(function()
			if not node.Parent then return end
			local pos = node.Position
			local isGreat = node.Name:match("^Greatwood") ~= nil
			local baseY = pos.Y - node.Size.Y * 0.5 - 0.25
			local basePos = Vector3.new(pos.X, baseY, pos.Z)
			local style = math.floor(math.abs(pos.X * 13.41 + pos.Z * 19.63)) % 5
			local yaw = (pos.X * 0.73 + pos.Z * 1.19) % (math.pi * 2)
			local tplName = isGreat and "GreatwoodMesh" or ((style == 0) and "PineTreeMesh" or "OakTreeMesh")
			local sc = isGreat and 1.08 or (0.88 + (math.floor(math.abs(pos.X + pos.Z)) % 5) * 0.06)
			local tint = nil
			if not isGreat and style == 3 then tint = Color3.fromRGB(232, 206, 172)
			elseif not isGreat and style == 2 then tint = Color3.fromRGB(218, 240, 206) end
				local upgraded=attachMeshSet(tplName, node, basePos, yaw, sc, tint, true)
				if not upgraded then scheduleRetry(node,"tree mesh unavailable") end
if upgraded then
						cover(node)
						hideOldParts(node, nil)
						for _,c in ipairs(node:GetChildren()) do if c:IsA('BasePart') and c:GetAttribute('HKMeshVisual')~=true and c.Name:match('^Foliage') then c.Transparency=1 end end
					end
				finishUpgrade(node,upgraded~=nil)
		end)
	elseif isCactusNode(node) then
		if not beginUpgrade(node) then return end
		task.defer(function()
			if not node.Parent then return end
			local pos = node.Position
			local basePos = Vector3.new(pos.X, pos.Y - node.Size.Y * 0.5 - 0.15, pos.Z)
			local yaw = (pos.X * 0.9 + pos.Z * 1.4) % (math.pi * 2)
				local upgraded=attachMeshSet("CactusMesh", node, basePos, yaw, 1.0, nil, false)
				if not upgraded then scheduleRetry(node,"cactus mesh unavailable") end
				if upgraded then
					cover(node)
					hideOldParts(node, "^BerryDot%d+$")
				end
				finishUpgrade(node,upgraded~=nil)
		end)
	elseif isBushNode(node) then
		if not beginUpgrade(node) then return end
		task.defer(function()
			if not node.Parent then return end
			local pos = node.Position
			local basePos = Vector3.new(pos.X, pos.Y - node.Size.Y * 0.5 - 0.12, pos.Z)
			local yaw = (pos.X * 1.7 + pos.Z * 2.3) % (math.pi * 2)
			local sc = 0.98 + (math.floor(math.abs(pos.X * 3 + pos.Z * 2)) % 7) * 0.04
			local tint = nil
			if node.Name:find("Frost", 1, true) then tint = Color3.fromRGB(185, 224, 245)
			elseif node.Name:find("Lunar", 1, true) then tint = Color3.fromRGB(198, 220, 246)
			elseif node.Name:find("Sunlight", 1, true) then tint = Color3.fromRGB(246, 232, 182)
			elseif node.Name:find("Jungle", 1, true) then tint = Color3.fromRGB(196, 238, 190) end
				local upgraded=attachMeshSet("BerryBushMesh", node, basePos, yaw, sc, tint, false)
				if not upgraded then scheduleRetry(node,"berry mesh unavailable") end
				if upgraded then
					cover(node)
					hideOldParts(node, "^BerryDot%d+$")
				end
				finishUpgrade(node,upgraded~=nil)
		end)
	end
end

local function watchWorldFolder(folder)
	folder.ChildAdded:Connect(upgradeNode)
	local list = folder:GetChildren()
	for i, child in ipairs(list) do
		upgradeNode(child)
		if i % 100 == 0 then task.wait() end
	end
end

local existingWorld = Workspace:FindFirstChild("HeelKawnWorld")
if existingWorld then task.spawn(watchWorldFolder, existingWorld) end
Workspace.ChildAdded:Connect(function(child)
	if child.Name == "HeelKawnWorld" then
		task.spawn(watchWorldFolder, child)
	end
end)
