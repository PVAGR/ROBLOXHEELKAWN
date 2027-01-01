-- Client presentation. Never replace terrain or global material defaults.
local service = game:GetService("MaterialService")
local M = Enum.Material
local Materials = {}
local started = false

local function choose(part)
    local base = part.Material
    if base == M.Wood then
        local n = part.Name:lower()
        if n:find("tree") or n:find("trunk") or n:find("bark") or n:find("branch")
            or n:find("rootsong") or part:FindFirstChild("Wood") then
            return "GreatwoodBark"
        end
        return "HoneyAsh"
    elseif base == M.WoodPlanks then
        return "HoneyAsh"
    elseif base == M.Granite or base == M.Cobblestone then
        return "LichenGranite"
    elseif base == M.Slate then
        return "TideSlate"
    elseif base == M.Brick then
        return "KilnBrick"
    elseif base == M.Metal then
        local c = part.Color
        return (part.Name:lower():find("copper") or c.R > c.B * 1.35) and "VerdigrisCopper" or "ForgedIron"
    elseif base == M.Fabric then
        local c = part.Color
        return (c.B > c.R or part.Name:lower():find("banner")) and "WoadLinen" or "FlaxCanvas"
    end
end

function Materials.start()
    if started then return end
    started = true
    -- The place includes the variant definitions. Runtime scripts
    -- only select matching variants, never write plugin-only map properties.
    local variants = {}
    local count = 0
    for _, v in ipairs(service:GetChildren()) do
        local name, base = v.Name:match("^HK376_(%w+)_(%w+)$")
        if name and v:IsA("MaterialVariant") then
            local material = M[base]
            variants[material] = variants[material] or {}
            variants[material][name] = v.Name
            count += 1
        end
    end
    service:SetAttribute("HK376Ready", count)
    if count == 0 then return end

    local function apply(part)
        if not part:IsA("BasePart") or not variants[part.Material] or part.MaterialVariant ~= ""
            or part.Transparency >= 1 or part:FindFirstChildOfClass("SurfaceAppearance")
            or (part:IsA("MeshPart") and part.TextureID ~= "") then return end
        local mesh = part:FindFirstChildOfClass("SpecialMesh")
        if (mesh and mesh.TextureId ~= "") or part:FindFirstChildWhichIsA("Decal") then return end
        local name = choose(part)
        local variant = variants[part.Material][name]
        if variant then
            part.MaterialVariant = variant
            -- Base colour multiplies the albedo. Retain some of the original dye.
            part.Color = part.Color:Lerp(Color3.new(1, 1, 1), 0.58)
        end
    end
    workspace.DescendantAdded:Connect(function(item)
        if item:IsA("BasePart") and variants[item.Material] then task.defer(apply, item) end
    end)
    for i, item in ipairs(workspace:GetDescendants()) do
        if item.Parent then apply(item) end
        if i % 1500 == 0 then task.wait() end
    end
end

return Materials
