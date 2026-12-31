--!strict
-- HeelKawn Architecture Kit: reusable modular pieces preserving resident choice.
-- Canon: persistent Model, never Folder.

export type PieceKind = "Foundation" | "Wall" | "Window" | "Door" | "Beam" | "Roof" | "Decoration"

export type ResidentChoice = {
Material: Enum.Material?,
Color: Color3?,
SizeScale: number?,
StyleTag: string?,
}

local ArchitectureKit = {}

local DEFAULT_SIZE: { [PieceKind]: Vector3 } = {
Foundation = Vector3.new(8, 1, 8),
Wall = Vector3.new(8, 8, 1),
Window = Vector3.new(4, 4, 1),
Door = Vector3.new(3, 7, 1),
Beam = Vector3.new(8, 1, 1),
Roof = Vector3.new(10, 2, 10),
Decoration = Vector3.new(1, 1, 1),
}

function ArchitectureKit.CreatePiece(kind: PieceKind, cframe: CFrame, choice: ResidentChoice?): Model
local scale = (choice and choice.SizeScale) or 1

local model = Instance.new("Model")
model.Name = "HK_" .. kind
model:SetAttribute("HeelKawnArchitecture", true)
model:SetAttribute("PieceKind", kind)
model:SetAttribute("Reusable", true)
model:SetAttribute("ResidentChoicePreserved", true)

local part = Instance.new(Part)
part.Name = kind
part.Anchored = true
part.CanCollide = true
part.Size = DEFAULT_SIZE[kind] * scale
part.CFrame = cframe
part.TopSurface = Enum.SurfaceType.Smooth
part.BottomSurface = Enum.SurfaceType.Smooth

if choice then
if choice.Material then part.Material = choice.Material end
if choice.Color then part.Color = choice.Color end
if choice.StyleTag then part:SetAttribute("ResidentStyleTag", choice.StyleTag) end
end

part.Parent = model
model.PrimaryPart = part
model.Parent = workspace
return model
end

return ArchitectureKit
