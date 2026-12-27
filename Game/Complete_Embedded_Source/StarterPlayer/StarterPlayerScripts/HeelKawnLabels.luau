-- HeelKawnLabels: Adds soft, subtle labels to world objects
-- Very unobtrusive - small text, semi-transparent, only visible when close

local Workspace = game:GetService("Workspace")

local LABEL_MAP = {
	["BerryBush"] = "Berries",
	["Tree"] = "Tree",
	["Stone"] = "Stone",
	["Stockpile"] = "Stockpile",
	["Shelter"] = "Shelter",
	["Storage"] = "Storage",
	["Hearth"] = "Hearth",
	["Marker"] = "Marker",
	["Market"] = "Market",
	["Watchtower"] = "Watchtower",
	["Shrine"] = "Shrine",
	["Farm"] = "Farm",
	["Grave"] = "Grave",
	["Crop"] = "Crop",
	["Log"] = "Log",
	["SettlementMarker"] = "Settlement",
	["Well"] = "Well",
	["Workshop"] = "Workshop",
	["Sign"] = "Settlement Sign",
	["BerryDot"] = "Berry",
	["Foliage"] = "Leaves",
	["Flame"] = "Fire",
	["Post"] = "Post",
	["WallLog"] = "Wall",
	["Roof"] = "Roof",
}

local function getLabelForName(name)
	if LABEL_MAP[name] then return LABEL_MAP[name] end
	for prefix, label in pairs(LABEL_MAP) do
		if string.sub(name, 1, #prefix) == prefix then
			return label
		end
	end
	return nil
end

-- Structures carry unique names ("Shelter 2", "Hearth 1") — show the full
-- name so players can tell individual buildings apart.
local STRUCTURE_PREFIXES = {
	"Shelter", "Storage", "Hearth", "Marker", "Market", "Watchtower",
	"Shrine", "Farm", "Well", "Workshop", "Grave",
}

local function isStructureInstance(name)
	for _, prefix in ipairs(STRUCTURE_PREFIXES) do
		if string.sub(name, 1, #prefix) == prefix then return true end
	end
	return false
end

local function addLabel(instance)
	if instance.Name=="Stockpile" or instance:FindFirstChild("SoftLabel") then return end
	if not instance:IsA("BasePart") and not instance:IsA("Model") then return end

	if not isStructureInstance(instance.Name) and instance.Name~="Stockpile" and instance.Name~="SettlementMarker" then return end
	local labelText = getLabelForName(instance.Name)
	if not labelText then return end

	if instance.Name == "SettlementMarker" then
		labelText = "Settlement"
	elseif isStructureInstance(instance.Name) then
		labelText = instance.Name
	end

	local attachPart = instance
	if instance:IsA("Model") then
		attachPart = instance.PrimaryPart or instance:FindFirstChildWhichIsA("BasePart")
		if not attachPart then return end
	end

	if attachPart:FindFirstChild("SoftLabel") then return end

	local gui = Instance.new("BillboardGui")
	gui.Name = "SoftLabel"
	gui.Size = UDim2.new(0, 80, 0, 18)
	gui.StudsOffset = Vector3.new(0, 3, 0)
	gui.MaxDistance = 24
	gui.AlwaysOnTop = false
	gui.LightInfluence = 0

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(190, 190, 195)
	label.TextTransparency = 0.35
	label.TextStrokeTransparency = 0.6
	label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	label.Font = Enum.Font.Gotham
	label.TextSize = 11
	label.Text = labelText
	label.Parent = gui

	gui.Parent = attachPart
end

for _, descendant in Workspace:GetDescendants() do
	addLabel(descendant)
end

Workspace.DescendantAdded:Connect(addLabel)