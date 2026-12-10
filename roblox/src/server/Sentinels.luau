-- Each sentinel and its slow-moving signal are advanced by the shared simulation clock.
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Sentinels = {}
Sentinels.__index = Sentinels

local INK = Color3.fromRGB(44, 24, 47)
local CORAL = Color3.fromRGB(255, 101, 114)
local AMBER = Color3.fromRGB(255, 188, 94)
local LILAC = Color3.fromRGB(227, 130, 255)
local BEAM = Color3.fromRGB(152, 255, 235)
local CHARGE = Color3.fromRGB(152, 255, 108)
local UP = Vector3.yAxis
local TYPES = {
	Arc = { hp = 1, color = CORAL, speed = 11, interval = 2.7, boltSpeed = 26, range = 28, size = 1, fins = 3 },
	Lens = { hp = 2, color = AMBER, speed = 8, interval = 3.4, boltSpeed = 28, range = 38, size = 1.18, fins = 4 },
	Choirmaster = { hp = 5, color = LILAC, speed = 6, interval = 3.7, boltSpeed = 24, range = 35, size = 1.55, fins = 5 },
}

local function newPart(parent, name, size, color, material, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.Shape = shape or Enum.PartType.Block
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

local function include(instances)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = instances
	params.IgnoreWater = true
	return params
end

local function flatUnit(vector)
	local flat = Vector3.new(vector.X, 0, vector.Z)
	return if flat.Magnitude > 0.01 then flat.Unit else Vector3.xAxis
end

local function rayLine(parent, start, finish, color, thickness, duration)
	local length = (finish - start).Magnitude
	if length < 0.02 then return end
	local line = newPart(parent, "Afterimage", Vector3.new(thickness, thickness, length), color, Enum.Material.Neon)
	line.CFrame = CFrame.lookAt((start + finish) / 2, finish)
	line.Transparency = 0.17
	Debris:AddItem(line, duration)
end

function Sentinels.new(arena, onElimination)
	local folder = Instance.new("Folder")
	folder.Name = "Resonance"
	folder.Parent = Workspace
	local enemies = Instance.new("Folder")
	enemies.Name = "Sentinels"
	enemies.Parent = folder
	return setmetatable({
		arena = arena,
		onElimination = onElimination,
		folder = folder,
		enemies = enemies,
		units = {},
		byHitbox = {},
		bolts = {},
		drops = {},
		obstacles = include({arena.model}),
		shotTargets = include({arena.model, enemies}),
		serial = 0,
	}, Sentinels)
end

function Sentinels:clearBolts()
	for _, bolt in self.bolts do bolt.body:Destroy() end
	table.clear(self.bolts)
end

function Sentinels:clear()
	for _, unit in self.units do unit.model:Destroy() end
	self:clearBolts()
	for _, drop in self.drops do drop:Destroy() end
	table.clear(self.drops)
	table.clear(self.units)
	table.clear(self.byHitbox)
end

function Sentinels:spawn(kind, spawnPosition, tempo)
	local spec = TYPES[kind]
	self.serial += 1
	local model = Instance.new("Model")
	model.Name = kind
	local scale = spec.size
	local hitbox = newPart(model, "PulseReceiver", Vector3.new(5, 5, 5) * scale, INK, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	hitbox.Transparency = 1
	hitbox.CanQuery = true
	model.PrimaryPart = hitbox
	local shell = newPart(model, "Resonator", Vector3.new(2.65, 2.65, 2.65) * scale, INK, Enum.Material.Metal, Enum.PartType.Ball)
	shell.Reflectance = 0.18
	local lens = newPart(model, "Iris", Vector3.one * 1.5 * scale, spec.color, Enum.Material.Neon, Enum.PartType.Ball)
	lens.CFrame = CFrame.new(0, 0, -1.13 * scale)
	for index = 1, spec.fins do
		local angle = 2 * math.pi * index / spec.fins
		local fin = newPart(model, "TuningFork", Vector3.new(0.42, 1.5, 0.7) * scale, spec.color, Enum.Material.Neon)
		fin.CFrame = CFrame.Angles(0, 0, angle) * CFrame.new(0, 1.75 * scale, 0) * CFrame.Angles(0, 0, 0.36)
	end
	local pos = spawnPosition + UP * 1.7
	local unit = {
		model = model, hitbox = hitbox, lens = lens, spec = spec, kind = kind,
		hp = spec.hp, tempo = tempo or 1, position = pos, age = 0, nextShot = 1.6 + (self.serial % 5) * 0.32,
		charge = 0, aim = Vector3.zAxis, facing = Vector3.zAxis, side = if self.serial % 2 == 0 then 1 else -1,
	}
	model:SetAttribute("Integrity", unit.hp)
	model:SetAttribute("MaxIntegrity", spec.hp)
	model:PivotTo(CFrame.new(pos))
	model.Parent = self.enemies
	table.insert(self.units, unit)
	self.byHitbox[hitbox] = unit
end

function Sentinels:dropCharge(position)
	local ground = Workspace:Raycast(position, -UP * 24, self.obstacles)
	local resting = (if ground then ground.Position else Vector3.new(position.X, self.arena.center.Y, position.Z)) + UP * 2
	local shard = newPart(self.folder, "ResonantCharge", Vector3.new(1.35, 2, 1.35), CHARGE, Enum.Material.Neon)
	shard.CFrame = CFrame.new(resting) * CFrame.Angles(0.3, 0.6, math.pi / 4)
	local light = Instance.new("PointLight")
	light.Brightness = 1.6
	light.Range = 7
	light.Color = CHARGE
	light.Parent = shard
	table.insert(self.drops, shard)
end

function Sentinels:collect(targets, grant)
	for index = #self.drops, 1, -1 do
		local drop = self.drops[index]
		for _, target in targets do
			local delta = drop.Position - target.root.Position
			if delta.Magnitude > 6.5 then continue end
			if delta.Magnitude >= 0.05 and Workspace:Raycast(target.root.Position, delta, self.obstacles) then continue end
			if grant(target.player, drop.Position) then
				drop:Destroy()
				table.remove(self.drops, index)
				break
			end
		end
	end
end

function Sentinels:strike(unit, strength)
	unit.hp = math.max(0, unit.hp - (strength or 1))
	unit.model:SetAttribute("Integrity", unit.hp)
	if unit.hp > 0 then
		unit.lens.Color = Color3.new(1, 1, 1)
		return "Hit", 25
	end
	self.byHitbox[unit.hitbox] = nil
	table.remove(self.units, table.find(self.units, unit))
	for index = 1, 5 do
		local angle = index * math.pi * 2 / 5
		local offset = Vector3.new(math.cos(angle), 0.25, math.sin(angle))
		rayLine(self.folder, unit.position + offset, unit.position + offset * 3.5, unit.spec.color, 0.14, 0.21)
	end
	self:dropCharge(unit.position)
	if self.onElimination then self.onElimination(unit.position, unit.kind) end
	unit.model:Destroy()
	return "Down", 100 * unit.spec.hp
end

function Sentinels:pulse(origin, direction, empowered)
	local cast = Workspace:Raycast(origin, direction * 245, self.shotTargets)
	local endpoint = if cast then cast.Position else origin + direction * 245
	rayLine(self.folder, origin + direction * 0.65, endpoint, if empowered then CHARGE else BEAM, if empowered then 0.36 else 0.17, 0.14)
	if not cast then return "Pulse", endpoint, 0 end
	local unit = self.byHitbox[cast.Instance]
	if not unit then return "Blocked", endpoint, 0 end
	local kind, points = self:strike(unit, if empowered then 2 else 1)
	return kind, endpoint, points
end

local function inParryCone(self, origin, direction, position, reach)
	local delta = position - origin
	if delta.Magnitude > reach then return false end
	if delta.Magnitude < 0.1 then return true end
	return direction:Dot(delta.Unit) >= 0.45 and not Workspace:Raycast(origin, delta, self.obstacles)
end

function Sentinels:parry(origin, direction)
	local frame = CFrame.lookAt(origin, origin + direction,
		if math.abs(direction.Y) > 0.96 then Vector3.zAxis else UP)
	local last
	for index = 0, 8 do
		local angle = math.pi * 2 * index / 8
		local point = frame:PointToWorldSpace(Vector3.new(math.cos(angle) * 4, math.sin(angle) * 4, -4))
		if last then rayLine(self.folder, last, point, BEAM, 0.23, 0.18) end
		last = point
	end

	local interruptions = 0
	for index = #self.bolts, 1, -1 do
		local bolt = self.bolts[index]
		local offset = bolt.body.Position - origin
		if bolt.velocity:Dot(offset) <= 0 and inParryCone(self, origin, direction, bolt.body.Position, 18) then
			rayLine(self.folder, origin, bolt.body.Position, BEAM, 0.13, 0.18)
			bolt.body:Destroy()
			table.remove(self.bolts, index)
			interruptions += 1
		end
	end

	local points = 15 * interruptions
	local nearest, distance = nil, math.huge
	for _, unit in self.units do
		local range = (unit.position - origin).Magnitude
		if range < distance and inParryCone(self, origin, direction, unit.position, 14) then
			nearest, distance = unit, range
		end
	end
	if nearest then
		nearest.charge = 0
		nearest.nextShot = math.max(nearest.nextShot, 1.3)
		local _, reward = self:strike(nearest)
		points += reward
		interruptions += 1
	end
	return interruptions, points
end

function Sentinels:launch(unit, direction)
	local speed = unit.spec.boltSpeed * math.sqrt(unit.tempo)
	local core = newPart(self.folder, "Signal", Vector3.one * 0.96, unit.spec.color, Enum.Material.Neon, Enum.PartType.Ball)
	core.Position = unit.position + direction * 1.4
	local front = Instance.new("Attachment")
	front.Position = Vector3.new(0, 0.27, 0)
	front.Parent = core
	local rear = Instance.new("Attachment")
	rear.Position = Vector3.new(0, -0.27, 0)
	rear.Parent = core
	local trail = Instance.new("Trail")
	trail.Attachment0 = front
	trail.Attachment1 = rear
	trail.Color = ColorSequence.new(unit.spec.color)
	trail.Transparency = NumberSequence.new(0.15, 1)
	trail.Lifetime = 0.23
	trail.FaceCamera = true
	trail.Parent = core
	table.insert(self.bolts, {body = core, velocity = direction * speed, age = 0})
end

function Sentinels:moveUnit(unit, desired, dt)
	local distance = unit.spec.speed * dt
	local sideways = flatUnit(desired):Cross(UP) * unit.side
	for _, candidate in {desired, desired + sideways, sideways, -sideways} do
		local heading = flatUnit(candidate)
		if not Workspace:Raycast(unit.position, heading * (distance + 3), self.obstacles) then
			local nextPosition = unit.position + heading * distance
			local displacement = nextPosition - self.arena.center
			if math.max(math.abs(displacement.X), math.abs(displacement.Z)) < self.arena.radius - 3 then
				unit.position = nextPosition
				return
			end
		end
	end
end

local function closestUnitTarget(position, targets)
	local best, nearest = nil, math.huge
	for _, target in targets do
		local distance = (target.root.Position - position).Magnitude
		if distance < nearest then best, nearest = target, distance end
	end
	return best
end

function Sentinels:stepUnit(unit, target, dt)
	unit.age += dt
	local delta = target.root.Position - unit.position
	if delta.Magnitude < 0.1 then return end
	local clear = not Workspace:Raycast(unit.position, delta, self.obstacles)
	local toward = flatUnit(delta)
	local tangent = toward:Cross(UP) * unit.side
	local travel = if clear then toward * math.clamp((delta.Magnitude - unit.spec.range) / 12, -0.6, 1) + tangent * 0.66 else toward + tangent * 0.35
	unit.facing = toward
	if unit.charge > 0 then
		unit.charge = math.max(0, unit.charge - dt)
		unit.facing = flatUnit(unit.aim)
		unit.lens.Color = Color3.new(1, 0.98, 0.87)
		if unit.charge == 0 then
			self:launch(unit, unit.aim)
			if unit.kind == "Choirmaster" then
				for _, angle in {-0.18, 0.18} do
					self:launch(unit, CFrame.fromAxisAngle(UP, angle):VectorToWorldSpace(unit.aim))
				end
			end
			unit.nextShot = unit.spec.interval
		end
	else
		self:moveUnit(unit, travel, dt)
		unit.lens.Color = unit.spec.color
		unit.nextShot = math.max(0, unit.nextShot - dt)
		if clear and unit.nextShot == 0 then
			unit.aim = delta.Unit
			unit.charge = 0.8
			rayLine(self.folder, unit.position, target.root.Position, unit.spec.color, 0.045, 0.3)
		end
	end
	local height = math.sin(unit.age * 2.2) * 0.42
	local pos = unit.position + UP * height
	unit.model:PivotTo(CFrame.lookAt(pos, pos + unit.facing) * CFrame.Angles(0, 0, math.sin(unit.age) * 0.16))
end

function Sentinels:step(dt, targets, damage)
	if dt <= 0 or #targets == 0 then return end
	local collision = {self.arena.model}
	local owners = {}
	for _, target in targets do
		table.insert(collision, target.character)
		owners[target.character] = target.player
	end
	local hitTargets = include(collision)
	for _, unit in self.units do
		self:stepUnit(unit, closestUnitTarget(unit.position, targets), dt * unit.tempo)
	end
	for index = #self.bolts, 1, -1 do
		local bolt = self.bolts[index]
		local delta = bolt.velocity * dt
		local hit = Workspace:Spherecast(bolt.body.Position, 0.42, delta, hitTargets)
		bolt.age += dt
		if hit or bolt.age > 6.5 then
			if hit then
				local obj = hit.Instance
				while obj and not owners[obj] do obj = obj.Parent end
				if obj then damage(owners[obj], hit.Position) end
			end
			bolt.body:Destroy()
			table.remove(self.bolts, index)
		else
			bolt.body.Position += delta
		end
	end
end

return Sentinels
