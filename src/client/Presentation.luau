local Art = require(script.Parent:WaitForChild("Art"))
local Audio = require(script.Parent:WaitForChild("Audio"))
local Hud = require(script.Parent:WaitForChild("Hud"))

local Presentation = {}
Presentation.__index = Presentation

local ink = Color3.fromRGB(22, 23, 22)
local scarlet = Color3.fromRGB(255, 53, 29)
local ivory = Color3.fromRGB(255, 237, 197)
local glass = {
	Color3.fromRGB(147, 9, 19), Color3.fromRGB(204, 21, 30),
	Color3.fromRGB(237, 44, 36), Color3.fromRGB(255, 82, 57),
}
local stone = { Color3.fromRGB(79, 81, 79), Color3.fromRGB(173, 171, 164), ivory }
local eyeHeight = 3.35

local function part(parent, class, name, color, size)
	local object = Instance.new(class)
	object.Name = name
	object.Color = color
	object.Material = Enum.Material.SmoothPlastic
	object.Size = size
	object.Anchored = true
	object.CanCollide = false
	object.CanQuery = false
	object.CanTouch = false
	object.CastShadow = false
	object.Parent = parent
	return object
end

local function look(position, dir)
	local up = if math.abs(dir.Y) > 0.995 then Vector3.zAxis else Vector3.yAxis
	return CFrame.lookAt(position, position + dir, up)
end

local function randomVector(rng, spread)
	return Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * spread
end

local function removeActors(self)
	for _, actor in pairs(self.actors) do actor.rig:destroy() end
	for _, shot in pairs(self.shots) do shot.folder:Destroy() end
	for _, gun in pairs(self.drops) do gun:Destroy() end
	table.clear(self.actors)
	table.clear(self.shots)
	table.clear(self.drops)
end

local function reset(self)
	removeActors(self)
	self.fx:ClearAllChildren()
	table.clear(self.shards)
	table.clear(self.flares)
	self.audio:reset()
	self.world:exit(false)
	self.exitOpen = false
	self.kick, self.kickVelocity = 0, 0
	self.punch, self.grab, self.hit, self.flash, self.stop = 0, 0, 0, 0, 0
	self.time = -1
	self.walk = 0
	self.gait = 0
	self.muzzleLocal = nil
	self.rng = Random.new(407)
end

function Presentation.new(level, guiParent)
	local folder = Instance.new("Folder")
	folder.Name = "AnteMotumScene"
	folder.Parent = workspace
	local fx = Instance.new("Folder")
	fx.Name = "Fragments"
	fx.Parent = folder
	local self = setmetatable({
		folder = folder, fx = fx, world = Art.build(level, folder), hands = Art.hands(folder),
		hud = Hud.new(level, guiParent), audio = Audio.new(folder), rng = Random.new(407),
		actors = {}, shots = {}, drops = {}, shards = {}, flares = {},
	}, Presentation)
	reset(self)
	return self
end

function Presentation:simulationDelta(dt)
	local held = math.min(self.stop, dt)
	self.stop -= held
	return dt - held
end

local function shard(self, position, velocity, size, color, life, ground)
	-- Limit work even if a whole group gets hit at the same instant.
	if #self.shards >= 160 then
		table.remove(self.shards, 1).part:Destroy()
	end
	local object = part(self.fx, "WedgePart", "Splinter", color, size)
	local axis = randomVector(self.rng, math.pi)
	local frame = CFrame.new(position) * CFrame.Angles(axis.X, axis.Y, axis.Z)
	object.CFrame = frame
	table.insert(self.shards, {
		part = object, pos = position, rotation = frame.Rotation, velocity = velocity,
		spin = randomVector(self.rng, 8), age = 0, life = life, ground = ground,
	})
end

-- Rebuild the breaking silhouette out of facets covering its head, spine, arms, and legs.
local fractureSites = {
	Vector3.new(0, 4.12, 0), Vector3.new(0, 3.42, 0), Vector3.new(0, 3.02, 0),
	Vector3.new(0, 2.52, 0), Vector3.new(-0.55, 3.34, 0), Vector3.new(0.55, 3.34, 0),
	Vector3.new(-0.82, 2.83, -0.22), Vector3.new(0.84, 2.89, -0.28),
	Vector3.new(-0.35, 1.73, 0), Vector3.new(0.35, 1.72, 0),
	Vector3.new(-0.39, 0.76, -0.08), Vector3.new(0.39, 0.75, 0.10),
}

local function shatter(self, event)
	local actor = self.actors[event.id]
	local alignment = CFrame.new(event.x, 0, event.z) * CFrame.Angles(0, -(actor and actor.yaw or 0), 0)
	local center = Vector3.new(event.x, 2.3, event.z)
	local rng = self.rng
	for _, site in ipairs(fractureSites) do
		for _ = 1, 2 do
			local start = alignment:PointToWorldSpace(site + randomVector(rng, 0.21))
			local velocity = (start - center) * rng:NextNumber(1.8, 3.2)
				+ randomVector(rng, 3.4) + Vector3.new(0, 3.8, 0)
			local size = Vector3.new(rng:NextNumber(0.28, 0.60), rng:NextNumber(0.39, 0.81), rng:NextNumber(0.21, 0.45))
			shard(self, start, velocity, size, glass[rng:NextInteger(1, #glass)], rng:NextNumber(1.35, 1.95), size.Y * 0.30)
		end
	end
end

local function impact(self, event, colors, amount)
	local origin = Vector3.new(event.x, event.y, event.z)
	local back = -Vector3.new(event.dx or 0, event.dy or 0, event.dz or 0)
	for _ = 1, amount do
		local size = self.rng:NextNumber(0.09, 0.24)
		local v = randomVector(self.rng, 4.5) + back * 2.8 + Vector3.new(0, 2.5, 0)
		shard(self, origin, v, Vector3.new(size * 0.6, size, size * 1.5),
			colors[self.rng:NextInteger(1, #colors)], self.rng:NextNumber(0.36, 0.70), size * 0.35)
	end
end

local function updateFragments(self, dt)
	if dt <= 0 then return end
	for i = #self.shards, 1, -1 do
		local f = self.shards[i]
		f.age += dt
		if f.age >= f.life then
			f.part:Destroy()
			table.remove(self.shards, i)
		else
			if not f.resting then
				local v = f.velocity + Vector3.new(0, -20 * dt, 0)
				local pos = f.pos + (f.velocity + v) * (dt * 0.5)
				if pos.Y <= f.ground then
					pos = Vector3.new(pos.X, f.ground, pos.Z)
					f.resting = true
				end
				f.velocity, f.pos = v, pos
				local spin = f.spin * dt
				f.rotation *= CFrame.Angles(spin.X, spin.Y, spin.Z)
				f.part.CFrame = CFrame.new(pos) * f.rotation
			end
			f.part.Transparency = math.clamp((f.age / f.life - 0.72) / 0.28, 0, 1)
		end
	end
end

local function newShot(self, hostile)
	local holder = Instance.new("Folder")
	holder.Name = if hostile then "IncomingRound" else "Round"
	holder.Parent = self.folder
	local core = part(holder, "Part", "Core", ink, Vector3.new(0.20, 0.20, 0.56))
	local tip = part(holder, "Part", "Tip", if hostile then scarlet else ivory, Vector3.new(0.23, 0.23, 0.17))
	tip.Material = Enum.Material.Neon
	local trail = part(holder, "Part", "Trace", if hostile then scarlet else ink, Vector3.new(0.105, 0.105, 1))
	trail.Transparency = if hostile then 0.18 else 0.40
	local tail = part(holder, "Part", "FineTrace", if hostile then scarlet else ink, Vector3.new(0.045, 0.045, 1))
	tail.Transparency = 0.60
	return { folder = holder, core = core, tip = tip, trail = trail, tail = tail }
end

local function fire(self, event)
	local direction = Vector3.new(event.dx, event.dy, event.dz)
	local position = Vector3.new(event.x, event.y, event.z)
	local aligned = look(position, direction)
	local offset = if event.hostile then Vector3.new(0.23, -0.10, -1.56)
		else self.muzzleLocal or Vector3.new(0.40, -0.29, -1.50)
	local actor = self.actors[event.enemyId]
	local muzzle = if actor then actor.rig:muzzle() else aligned:PointToWorldSpace(offset)
	local shot = newShot(self, event.hostile)
	shot.start, shot.offset = position, muzzle - position
	self.shots[event.id] = shot
	local flash = part(self.fx, "WedgePart", "Muzzle", ivory, Vector3.new(0.25, 0.27, 0.66))
	flash.Material = Enum.Material.Neon
	flash.CFrame = look(muzzle + direction * 0.20, direction) * CFrame.Angles(0, 0, self.rng:NextNumber(0, 6.28))
	table.insert(self.flares, { part = flash, remaining = 0.046 })
	if not event.hostile then
		self.kick = math.min(1, self.kick + 0.62)
		self.kickVelocity = math.min(18, self.kickVelocity + 15)
	end
	self.audio:note("crack", muzzle, if event.hostile then 1.25 else 1.47, if event.hostile then 0.50 else 0.64, 0.15, -0.29)
	self.audio:note("glass", muzzle, 2.25, 0.17, 0.046, -0.65)
end

local function process(self, event)
	local kind = event.kind
	if kind == "reset" then reset(self) return end
	local position = Vector3.new(event.x, event.y, event.z)
	if kind == "fire" then
		fire(self, event)
	elseif kind == "impact" then
		impact(self, event, stone, 5)
		self.audio:note("glass", position, 2.4, 0.17, 0.084, -0.7)
	elseif kind == "kill" then
		shatter(self, event)
		self.hit, self.stop = 0.15, math.max(self.stop, 0.035)
		self.flash = math.max(self.flash, 0.10)
		self.audio:note("knock", position, 1.65, 0.47, 0.095, -0.4)
		self.audio:note("glass", position, 1.42, 0.5, 0.22, -0.48)
		self.audio:note("glass", position, 2.06, 0.29, 0.14, -0.37)
	elseif kind == "punch" then
		self.punch = 1
		if event.hit then self.stop = math.max(self.stop, 0.022) end
		self.audio:note("knock", position, if event.hit then 0.76 else 1.65, if event.hit then 0.64 else 0.20, 0.12, -0.16)
	elseif kind == "stagger" then
		self.hit = 0.085
		impact(self, event, glass, 5)
		self.audio:note("glass", position, 1.8, 0.24, 0.12, -0.5)
	elseif kind == "grab" or kind == "throw" then
		self.grab = 1
		self.audio:note("knock", position, 2.4, 0.27, 0.10, -0.5)
		self.audio:note("glass", position, if kind == "grab" then 1.8 else 2.2, 0.15, 0.085, -0.24)
	elseif kind == "dry" then
		self.kickVelocity = 2
		self.audio:note("glass", position, 2.85, 0.13, 0.042, -0.76)
	elseif kind == "dead" then
		self.flash = 0.22
		self.audio:note("knock", position, 0.62, 0.65, 0.36, -0.31)
	elseif kind == "exit" or kind == "won" or (kind == "wave" and event.wave > 1) then
		self.audio:note("glass", position, if kind == "wave" then 0.93 else 1.2, 0.36, 0.26, 0.18)
	end
end

local function syncScene(self, sim)
	for id, actor in pairs(self.actors) do
		if not sim.enemies[id] then actor.rig:destroy() self.actors[id] = nil end
	end
	for id, enemy in pairs(sim.enemies) do
		local actor = self.actors[id]
		if not actor then
			actor = { rig = Art.enemy(self.folder) }
			self.actors[id] = actor
		end
		actor.yaw = enemy.yaw
		actor.rig:pose(enemy.x, enemy.z, enemy.yaw, enemy.stride, enemy.windup, enemy.stagger, enemy.gun)
	end
	for id, gun in pairs(self.drops) do
		if not sim.drops[id] then gun:Destroy() self.drops[id] = nil end
	end
	for id, drop in pairs(sim.drops) do
		local gun = self.drops[id]
		if not gun then gun = Art.gun(self.folder) self.drops[id] = gun end
		-- On its side at rest. The simulated angle supplies rotation in flight.
		local spin = drop.spin
		gun:PivotTo(CFrame.new(drop.x, drop.y, drop.z) * CFrame.Angles(spin, 1.1 + spin * 0.4, math.pi / 2))
	end
	for id, shot in pairs(self.shots) do
		if not sim.shots[id] then shot.folder:Destroy() self.shots[id] = nil end
	end
	for id, round in pairs(sim.shots) do
		local shot = self.shots[id]
		local actual = Vector3.new(round.x, round.y, round.z)
		if not shot then
			shot = newShot(self, round.hostile)
			shot.start, shot.offset = actual, Vector3.zero
			self.shots[id] = shot
		end
		local distance = (actual - shot.start).Magnitude
		local direction = Vector3.new(round.dx, round.dy, round.dz)
		local visual = actual + shot.offset * math.max(0, 1 - distance / 4.5)
		local cf = look(visual, direction)
		shot.core.CFrame = cf
		shot.tip.CFrame = cf * CFrame.new(0, 0, -0.35)
		local length = math.clamp(distance, 0.05, if round.hostile then 2.15 else 1.5)
		shot.trail.Size = Vector3.new(0.105, 0.105, length)
		shot.trail.CFrame = cf * CFrame.new(0, 0, 0.28 + length / 2)
		local fine = math.clamp(distance - length, 0.05, 1.85)
		shot.tail.Size = Vector3.new(0.045, 0.045, fine)
		shot.tail.CFrame = cf * CFrame.new(0, 0, 0.28 + length + fine / 2)
	end
	local open = sim.phase == "exit" or sim.phase == "won"
	if open ~= self.exitOpen then
		self.exitOpen = open
		self.world:exit(open)
	end
end

function Presentation:render(sim, camera, yaw, pitch, dt, events, device, started)
	local elapsed = math.clamp(dt, 0, 0.25)
	self.audio:update(elapsed)
	self.punch = math.max(0, self.punch - elapsed * 5.9)
	self.grab = math.max(0, self.grab - elapsed * 4.9)
	self.hit = math.max(0, self.hit - elapsed)
	self.flash *= math.exp(-elapsed * 20)
	-- Closed-form critical spring, stable when a display frame is late.
	local frequency = 22
	local tangent = self.kickVelocity + frequency * self.kick
	local decay = math.exp(-frequency * elapsed)
	self.kick = (self.kick + tangent * elapsed) * decay
	self.kickVelocity = (self.kickVelocity - frequency * tangent * elapsed) * decay
	for i = #self.flares, 1, -1 do
		local flare = self.flares[i]
		flare.remaining -= elapsed
		if flare.remaining <= 0 then
			flare.part:Destroy()
			table.remove(self.flares, i)
		end
	end
	-- Step existing fragments first. Fresh breaks appear in their intact silhouettes.
	if self.time >= 0 then updateFragments(self, math.max(0, sim.worldTime - self.time)) end
	for _, event in ipairs(events) do process(self, event) end
	if self.time ~= sim.worldTime or #events > 0 then syncScene(self, sim) end
	self.time = sim.worldTime

	local eye = Vector3.new(sim.renderX, eyeHeight, sim.renderZ)
	local horizontal = math.cos(pitch)
	local dir = Vector3.new(math.sin(yaw) * horizontal, math.sin(pitch), -math.cos(yaw) * horizontal)
	local view = look(eye, dir) * CFrame.Angles(0, 0, -self.kick * 0.012)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = view
	camera.Focus = CFrame.new(eye + dir * 12)
	camera.FieldOfView = 76 + self.kick * 1.15
	self.walk += sim.speed * elapsed * 0.90
	self.gait += (math.clamp(sim.speed / 15, 0, 1) - self.gait) * (1 - math.exp(-elapsed * 14))
	local sway = CFrame.new(math.sin(self.walk) * 0.028 * self.gait, math.cos(self.walk * 2) * 0.018 * self.gait, 0)
	local punch = math.sin(self.punch * math.pi * 0.83)
	local grab = math.sin(self.grab * math.pi * 0.78)
	self.hands:pose(view * sway, sim.weapon, self.kick, punch, grab, sim.worldTime)
	self.muzzleLocal = if sim.weapon == "pistol" then view:PointToObjectSpace(self.hands:muzzle()) else nil
	local target = if started then sim:grabTarget({ x = dir.X, y = dir.Y, z = dir.Z }) else nil
	self.hud:update(sim, camera, device, started, self.hit, self.flash, target ~= nil)
end

function Presentation:destroy()
	removeActors(self)
	self.hands:destroy()
	self.world:destroy()
	self.hud:destroy()
	self.folder:Destroy()
end

return Presentation
