--!strict
-- HeelKawn Community Building Kit: unique modular building profiles per community.
-- Canon: persistent Model, never Folder; reusable pieces; resident choice preserved.

export type CommunityId = "founding" | "emberfell" | "lapisford" | "varkesh"

export type CommunityProfile = {
	name: string,
	material: Enum.Material,
	color: Color3,
	roofMaterial: Enum.Material,
	roofColor: Color3,
	accentColor: Color3,
	doorStyle: string,
	windowStyle: string,
}

local CommunityBuildingKit = {}

local PROFILES: { [CommunityId]: CommunityProfile } = {
	founding = {
		name = "The Fork",
		material = Enum.Material.WoodPlanks,
		color = Color3.fromRGB(139, 90, 43),
		roofMaterial = Enum.Material.Slate,
		roofColor = Color3.fromRGB(90, 80, 70),
		accentColor = Color3.fromRGB(210, 180, 120),
		doorStyle = "arched-timber",
		windowStyle = "mullioned",
	},
	emberfell = {
		name = "Emberfell",
		material = Enum.Material.Brick,
		color = Color3.fromRGB(120, 60, 40),
		roofMaterial = Enum.Material.Metal,
		roofColor = Color3.fromRGB(70, 50, 40),
		accentColor = Color3.fromRGB(220, 120, 40),
		doorStyle = "iron-banded",
		windowStyle = "slit",
	},
	lapisford = {
		name = "Lapis Ford",
		material = Enum.Material.SmoothPlastic,
		color = Color3.fromRGB(180, 200, 210),
		roofMaterial = Enum.Material.Glass,
		roofColor = Color3.fromRGB(120, 160, 180),
		accentColor = Color3.fromRGB(60, 120, 160),
		doorStyle = "stone-arch",
		windowStyle = "lattice",
	},
	varkesh = {
		name = "Varkesh",
		material = Enum.Material.Cobblestone,
		color = Color3.fromRGB(90, 90, 95),
		roofMaterial = Enum.Material.Slate,
		roofColor = Color3.fromRGB(50, 50, 55),
		accentColor = Color3.fromRGB(160, 140, 90),
		doorStyle = "vaulted",
		windowStyle = "rose",
	},
}

function CommunityBuildingKit.GetProfile(id: CommunityId): CommunityProfile
	return PROFILES[id] or PROFILES.founding
end

function CommunityBuildingKit.ListCommunities(): { CommunityId }
	local out: { CommunityId } = {}
	for k in pairs(PROFILES) do table.insert(out, k :: CommunityId) end
	return out
end

return CommunityBuildingKit