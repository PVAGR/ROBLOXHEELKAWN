--!strict
--[[
	HeelKawn NaturePlacement (work item 044)
	Reusable asset-placement utilities for natural-world decoration.

	Prevents three classic placement defects:
		- FLOATING assets: every placement grounds the template base to the
		  real terrain surface via downward raycast (water detected before placement).
		- BURIED assets: slope sampling rejects steep sites, and a small
		  optional sink lets roots hug uneven ground without hiding the trunk.
		- OVERLAPPING assets: an occupied-site registry enforces a minimum
		  spacing radius between placed footprints.

	All functions are safe to call from edit-time tooling AND from the
	running server: state lives in a table, templates are cloned, never reused.

	API:
		NaturePlacement.surface(x, z)                  -> {y, material, normal} | nil
		NaturePlacement.slopeAt(x, z, radius)          -> number (max height delta)
		NaturePlacement.isClear(x, z, spacing)         -> boolean (registry check)
		NaturePlacement.registerSite(x, z, radius)     -> ()
		NaturePlacement.clearSites()                   -> ()
		NaturePlacement.placeTemplate(template, parent, x, z, opts) -> Model | nil, string?
		NaturePlacement.scatter(template, parent, center, radius, count, opts) -> {Model}

	opts (placeTemplate):
		{ scale = number | {min, max}, rotation = radians | {min, max},
		  sink = number (default 0.4), spacing = number (default BaseRadius attr),
		  maxSlope = number (default 4), allowWater = false }
	opts (scatter) also accepts:
		{ tries = number (default count * 12), minSpacing = number (default 14) }
]]

local NaturePlacement = {}

local Workspace = game:GetService("Workspace")

-- ---------------------------------------------------------------- state

local occupied = {} -- { {x = n, z = n, r = n} }

-- ---------------------------------------------------------------- queries

function NaturePlacement.surface(x, z)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = {Workspace.Terrain}
	params.IgnoreWater = false
	local origin = Vector3.new(x, 1000, z)
	local hit = Workspace:Raycast(origin, Vector3.new(0, -4000, 0), params)
	if not hit then return nil end
	return {
		y = hit.Position.Y,
		material = hit.Material,
		normal = hit.Normal,
	}
end

-- Max height difference between the center sample and a ring of samples.
-- Small values mean flat, safe ground; large values mean cliffs/embankments.
function NaturePlacement.slopeAt(x, z, radius)
	radius = radius or 6
	local center = NaturePlacement.surface(x, z)
	if not center then return math.huge end
	local maxDelta = 0
	for i = 1, 6 do
		local a = i * math.pi / 3
		local s = NaturePlacement.surface(x + math.cos(a) * radius, z + math.sin(a) * radius)
		if not s then return math.huge end
		local d = math.abs(s.y - center.y)
		if d > maxDelta then maxDelta = d end
	end
	return maxDelta
end

function NaturePlacement.isClear(x, z, spacing)
	spacing = spacing or 6
	for _, site in ipairs(occupied) do
		local dx = x - site.x
		local dz = z - site.z
		local minDist = spacing + site.r
		if dx * dx + dz * dz < minDist * minDist then
			return false
		end
	end
	return true
end

function NaturePlacement.registerSite(x, z, radius)
	table.insert(occupied, { x = x, z = z, r = radius or 6 })
end

function NaturePlacement.clearSites()
	table.clear(occupied)
end

function NaturePlacement.siteCount()
	return #occupied
end

-- ---------------------------------------------------------------- helpers

local function pickRange(value, fallbackMin, fallbackMax, rng)
	if value == nil then
		return fallbackMin + (fallbackMax - fallbackMin) * rng:NextNumber()
		elseif type(value) == "number" then
		return value
		elseif type(value) == "table" then
		local lo = value[1] or fallbackMin
		local hi = value[2] or fallbackMax
		return lo + (hi - lo) * rng:NextNumber()
	end
	return fallbackMin
end

-- ---------------------------------------------------------------- placement

--[[
	Grounds a template onto real terrain, base-first. The template's pivot
	is whatever its PrimaryPart CFrame is (Model.WorldPivot writes do not
	persist reliably), so the vertical offset from pivot to the lowest part
	bottom is measured from the cloned parts after scaling — placement is
	therefore correct for ANY normalized or unnormalized template.
	Returns the placed Model, or nil + reason when the site is rejected.
]]
function NaturePlacement.placeTemplate(template, parent, x, z, opts)
	assert(typeof(template) == "Instance" and template:IsA("Model"), "template must be a Model")
	opts = opts or {}
	local rng = opts.rng or Random.new()

	local surf = NaturePlacement.surface(x, z)
	if not surf then
		return nil, "no terrain surface"
	end
	if surf.material == Enum.Material.Water and not opts.allowWater then
		return nil, "site is water"
	end

	local baseRadius = template:GetAttribute("BaseRadius") or 6
	local spacing = opts.spacing or baseRadius
	if not NaturePlacement.isClear(x, z, spacing) then
		return nil, "overlaps occupied site"
	end

	local maxSlope = opts.maxSlope
	if maxSlope ~= 0 then
		local slope = NaturePlacement.slopeAt(x, z, math.max(3, baseRadius * 0.8))
		if slope > (maxSlope or 4) then
			return nil, "slope too steep"
		end
	end

	local sink = opts.sink
	if sink == nil then sink = 0.4 end
	local scale = pickRange(opts.scale, 0.85, 1.25, rng)
	local rotation = pickRange(opts.rotation, 0, math.pi * 2, rng)

	local m = template:Clone()
	m.Name = template.Name:gsub("Template", "")
	if opts.scale ~= 1 then
		m:ScaleTo(scale)
	end

	-- Measure the lowest part bottom relative to the pivot AFTER scaling,
	-- so the tree base lands exactly on the ground regardless of pivot choice.
	local pivotPos = m:GetPivot().Position
	local baseY = nil
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local bottom = p.Position.Y - p.Size.Y / 2
			if baseY == nil or bottom < baseY then baseY = bottom end
		end
	end
	local baseOffsetY = (baseY or pivotPos.Y) - pivotPos.Y

	m:PivotTo(CFrame.new(x, surf.y - sink - baseOffsetY, z) * CFrame.Angles(0, rotation, 0))
	m.Parent = parent

	NaturePlacement.registerSite(x, z, spacing)
	return m
end

--[[
	Scatters `count` placements of `template` around center within radius,
	rejecting water, steep and overlapping sites. Returns placed models.
]]
function NaturePlacement.scatter(template, parent, center, radius, count, opts)
	opts = opts or {}
	local rng = opts.rng or Random.new()
	local tries = opts.tries or count * 12
	local placed = {}
	local failures = { water = 0, slope = 0, overlap = 0, surface = 0 }

	for _ = 1, tries do
		if #placed >= count then break end
		local a = rng:NextNumber(0, math.pi * 2)
		local d = math.sqrt(rng:NextNumber()) * radius
		local x = center.X + math.cos(a) * d
		local z = center.Z + math.sin(a) * d

		local m, reason = NaturePlacement.placeTemplate(template, parent, x, z, {
			scale = opts.scale,
			rotation = opts.rotation,
			sink = opts.sink,
			maxSlope = opts.maxSlope,
			spacing = opts.minSpacing,
			rng = rng,
		})
		if m then
			table.insert(placed, m)
		elseif reason == "site is water" then
			failures.water += 1
		elseif reason == "slope too steep" then
			failures.slope += 1
		elseif reason == "overlaps occupied site" then
			failures.overlap += 1
		else
			failures.surface += 1
		end
	end
	return placed, failures
end

return NaturePlacement