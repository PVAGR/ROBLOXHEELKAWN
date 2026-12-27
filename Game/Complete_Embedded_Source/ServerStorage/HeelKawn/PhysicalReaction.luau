-- Server-side physical reactions for temporary combat entities only.
local Reaction = {}
function Reaction.collapse(model)
    if not model or not model.Parent or model:GetAttribute("HKCollapsed") then return end
    model:SetAttribute("HKCollapsed", true)
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid.AutoRotate = false
        humanoid.RequiresNeck = false
        humanoid.PlatformStand = true
    end
    model:SetAttribute("HKStaggered", false)
    if model:GetAttribute("TrainingDummy") then
        for _, part in ipairs(model:GetDescendants()) do
            if part:IsA("BasePart") then part.Anchored = false end
        end
        local root = model:FindFirstChild("HumanoidRootPart")
        if root and root:CanSetNetworkOwnership() then root:SetNetworkOwner(nil) end
    end
    for _, joint in ipairs(model:GetDescendants()) do
        if joint:IsA("Motor6D") and joint.Part0 and joint.Part1 then
            local a = Instance.new("Attachment")
            a.CFrame = joint.C0
            a.Parent = joint.Part0
            local b = Instance.new("Attachment")
            b.CFrame = joint.C1
            b.Parent = joint.Part1
            local socket = Instance.new("BallSocketConstraint")
            socket.Attachment0 = a
            socket.Attachment1 = b
            socket.LimitsEnabled = true
            socket.UpperAngle = 45
            socket.TwistLimitsEnabled = true
            socket.TwistLowerAngle = -35
            socket.TwistUpperAngle = 35
            socket.Parent = joint.Part0
            joint.Enabled = false
        end
    end
end
function Reaction.impact(attackerRoot, target, targetRoot, damage)
    if not (target:GetAttribute("DuplicateId") or target:GetAttribute("TrainingDummy")) or targetRoot.Anchored then return end
    local delta = targetRoot.Position - attackerRoot.Position
    local flat = Vector3.new(delta.X, 0, delta.Z)
    if flat.Magnitude < 0.01 then return end
    local speed = math.clamp(damage * 0.22, 0, 8)
    targetRoot:ApplyImpulse(flat.Unit * targetRoot.AssemblyMass * speed)
    local humanoid = target:FindFirstChildOfClass("Humanoid")
    if target:GetAttribute("DuplicateId") and humanoid and humanoid.Health > 0
        and damage >= 15 and not target:GetAttribute("HKStaggered")
        and not humanoid.PlatformStand then
        target:SetAttribute("HKStaggered", true)
        humanoid.PlatformStand = true
        humanoid:MoveTo(targetRoot.Position)
        task.delay(0.8, function()
            if target.Parent and humanoid.Parent == target and humanoid.Health > 0
                and not target:GetAttribute("HKCollapsed") then
                humanoid.PlatformStand = false
                target:SetAttribute("HKStaggered", false)
                humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
            end
        end)
    end
end
return Reaction
