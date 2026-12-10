local PhysicsService = game:GetService("PhysicsService")

local Squad = {}
local group = "AnteSquad"
if not PhysicsService:IsCollisionGroupRegistered(group) then
	PhysicsService:RegisterCollisionGroup(group)
end
PhysicsService:CollisionGroupSetCollidable(group, group, false)

-- A light enamel shell, ink-black sleeves and a slit visor distinguish
-- teammates from the scarlet opponents. The existing humanoid supplies joints.
local function plate(limb, name, size, offset, color, shape)
	local piece = Instance.new(shape or "Part")
	piece.Name = name
	piece.Size = size
	piece.Color = color
	piece.Material = Enum.Material.SmoothPlastic
	piece.Massless = true
	piece.CanCollide = false
	piece.CanQuery = false
	piece.CanTouch = false
	piece.CFrame = limb.CFrame * offset
	piece.Parent = limb
	local joint = Instance.new("WeldConstraint")
	joint.Part0, joint.Part1 = limb, piece
	joint.Parent = piece
	return piece
end

function Squad.dress(character, finish)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or character:GetAttribute("Dressed") then return end
	character:SetAttribute("Dressed", true)
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local ink = Color3.fromRGB(42, 48, 54)
	local ivory = Color3.fromRGB(202, 211, 212)
	for _, part in character:GetChildren() do
		if part:IsA("BasePart") then
			part.CollisionGroup = group
			part.Color = ink
			part.Material = Enum.Material.SmoothPlastic
		end
	end
	local head = character:FindFirstChild("Head")
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if head then
		head.Transparency = 1
		local face = head:FindFirstChildOfClass("Decal")
		if face then face:Destroy() end
		plate(head, "Hood", Vector3.new(1.25, 1.04, 1.12), CFrame.new(), ivory)
		plate(head, "Visor", Vector3.new(1.1, 0.23, 0.1), CFrame.new(0, 0.07, -0.57), ink)
		plate(head, "Finish", Vector3.new(0.42, 0.065, 0.11), CFrame.new(-0.24, 0.08, -0.58), finish)
	end
	if torso then
		plate(torso, "Bib", torso.Size * Vector3.new(0.85, 0.75, 0.2), CFrame.new(0, 0.03, -torso.Size.Z * 0.48), ivory)
		plate(torso, "Finish", Vector3.new(0.1, 0.5, 0.09), CFrame.new(-0.54, 0, -torso.Size.Z * 0.62), finish)
	end
end

function Squad.recolor(character, finish)
	if not character then return end
	for _, item in character:GetDescendants() do
		if item:IsA("BasePart") and item.Name == "Finish" then item.Color = finish end
	end
end

return Squad
