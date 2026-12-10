-- A local chronometer, mounted below the sight line. Its forks carry a moving phase needle.
local Instrument = {}
Instrument.__index = Instrument

local bronze = Color3.fromRGB(179, 128, 68)
local steel = Color3.fromRGB(42, 62, 66)
local light = Color3.fromRGB(122, 239, 224)
local ivory = Color3.fromRGB(244, 219, 161)

local function part(model, name, size, transform, color, material, shape)
	local object = Instance.new("Part")
	object.Name = name
	object.Size = size
	object.Color = color
	object.Material = material
	object.Shape = shape or Enum.PartType.Block
	object.Anchored = true
	object.CanCollide = false
	object.CanQuery = false
	object.CanTouch = false
	object.CastShadow = false
	object.CFrame = transform
	object.Parent = model
	return object
end

function Instrument.new()
	local model = Instance.new("Model")
	model.Name = "LocalChronometer"
	local housing = part(model, "Housing", Vector3.new(0.36, 0.22, 0.65), CFrame.identity, steel, Enum.Material.Metal)
	model.PrimaryPart = housing
	for _, side in {-1, 1} do
		local x = side * 0.19
		part(model, "Fork", Vector3.new(0.055, 0.10, 0.97), CFrame.new(x, 0.03, -0.20), bronze, Enum.Material.Metal)
		part(model, "Tip", Vector3.new(0.065, 0.13, 0.09), CFrame.new(x, 0.03, -0.65), light, Enum.Material.Neon)
	end
	local face = CFrame.new(0, 0.125, 0.06) * CFrame.Angles(0, 0, math.pi / 2)
	part(model, "Bezel", Vector3.new(0.055, 0.34, 0.34), face, bronze, Enum.Material.Metal, Enum.PartType.Cylinder)
	part(model, "Dial", Vector3.new(0.022, 0.28, 0.28), face * CFrame.new(0.031, 0, 0), steel, Enum.Material.Metal, Enum.PartType.Cylinder)
	local needle = part(model, "Needle", Vector3.new(0.016, 0.015, 0.11), CFrame.new(0, 0.176, 0.015), ivory, Enum.Material.Neon)
	local core = part(model, "PhaseCore", Vector3.new(0.115, 0.115, 0.115), CFrame.new(0, 0.03, -0.56), light, Enum.Material.Neon, Enum.PartType.Ball)
	return setmetatable({model = model, needle = needle, core = core, kick = 0, elapsed = 0}, Instrument)
end

function Instrument:fire()
	self.kick = 1
end

function Instrument:update(camera, delta, flow, moving, visible, ready)
	local target = if visible then camera else nil
	if self.model.Parent ~= target then self.model.Parent = target end
	if not visible then return end
	self.elapsed += delta * (1.6 + moving * 7)
	self.kick *= math.exp(-delta * 12)
	local bob = math.sin(self.elapsed) * (0.004 + moving * 0.012)
	local lateral = math.min(0.47, 0.48 * camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y))
	local offset = CFrame.new(lateral, -0.48 + bob, -0.92 + self.kick * 0.10)
	local tilt = CFrame.Angles(math.rad(9 + self.kick * 7), math.rad(8), math.rad(-5))
	local mount = camera.CFrame * offset * tilt
	self.model:PivotTo(mount)
	self.needle.CFrame = mount * CFrame.new(0, 0.176, 0.06) * CFrame.Angles(0, math.rad(-65 + flow * 130), 0) * CFrame.new(0, 0, -0.055)
	self.core.Color = if ready then light else bronze
end

return Instrument
