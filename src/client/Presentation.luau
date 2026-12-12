local Room = require(script.Parent:WaitForChild("Room"))
local Art = require(script.Parent:WaitForChild("Art"))
local Audio = require(script.Parent:WaitForChild("Audio"))
local Hud = require(script.Parent:WaitForChild("Hud"))

local Presentation = {}
Presentation.__index = Presentation

local ink = Color3.fromRGB(22, 23, 22)
local scarlet = Color3.fromRGB(255, 53, 29)
local ivory = Color3.fromRGB(255, 237, 197)
local ice = Color3.fromRGB(112, 224, 255)
local glass = {
	Color3.fromRGB(147, 9, 19), Color3.fromRGB(204, 21, 30),
	Color3.fromRGB(237, 44, 36), Color3.fromRGB(255, 82, 57),
}
local stone = { Color3.fromRGB(79, 81, 79), Color3.fromRGB(173, 171, 164), ivory }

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

-- Keep dismantled figures and fragments out of Workspace. The next wave, retry
-- or replay can reattach them without rebuilding hundreds of instances at once.
local function releaseRig(self, actor)
	actor.rig.model.Parent = nil
	table.insert(self.rigs[actor.form], actor.rig)
end

local function releaseShard(self, index)
	local object = table.remove(self.shards, index).part
	object.Parent = nil
	table.insert(self.spares, object)
end

local function removeActors(self)
	for _, actor in pairs(self.actors) do releaseRig(self, actor) end
	for _, shot in pairs(self.shots) do shot.folder:Destroy() end
	for _, gun in pairs(self.drops) do gun:Destroy() end
	table.clear(self.actors)
	table.clear(self.shots)
	table.clear(self.drops)
	table.clear(self.launches)
end

local function reset(self)
	removeActors(self)
	for i = #self.shards, 1, -1 do releaseShard(self, i) end
	self.fx:ClearAllChildren()
	table.clear(self.moving)
	table.clear(self.frames)
	table.clear(self.flares)
	self.audio:reset()
	self.kick, self.kickVelocity = 0, 0
	self.reaction, self.coolHit = 0, false
	self.punch, self.grab, self.hit, self.flash, self.stop = 0, 0, 0, 0, 0
	self.time = -1
	self.walk = 0
	self.gait = 0
	self.slide = 0
	self.muzzleLocal, self.grip = nil, nil
	self.offHand, self.roll, self.lagX, self.lagY = false, 0, 0, 0
	self.lastYaw, self.lastPitch, self.stride = nil, nil, 0
	self.pickup = nil
	self.rng = Random.new(407)
end

function Presentation.new(level, guiParent, enqueue)
	local folder = Instance.new("Folder")
	folder.Name = "AnteMotumScene"
	folder.Parent = workspace
	local fx = Instance.new("Folder")
	fx.Name = "Fragments"
	fx.Parent = folder
	local self = setmetatable({
		folder = folder, fx = fx, level = level, world = Room.build(level, folder), hands = Art.hands(folder),
		hud = Hud.new(level, guiParent, enqueue), audio = Audio.new(folder), rng = Random.new(407),
		actors = {}, shots = {}, drops = {}, shards = {}, flares = {}, launches = {},
		rigs = {sidearm = {}, prism = {}}, spares = {}, moving = {}, frames = {},
	}, Presentation)
	reset(self)
	return self
end

function Presentation:simulationDelta(dt)
	local held = math.min(self.stop, dt)
	self.stop -= held
	return dt - held
end

local function shard(self, position, velocity, size, color, life, ground, rotation, opacity, resting)
	-- Limit work even if a whole group gets hit at the same instant.
	if #self.shards >= 160 then releaseShard(self, 1) end
	local object = table.remove(self.spares)
	if object then
		object.Size, object.Color = size, color
	else
		object = part(self.fx, "WedgePart", "Splinter", color, size)
	end
	local axis = randomVector(self.rng, math.pi)
	local frame = CFrame.new(position) * (rotation or CFrame.Angles(axis.X, axis.Y, axis.Z))
	object.Transparency = opacity or 0
	object.CFrame = frame
	object.Parent = self.fx
	table.insert(self.shards, {
		part = object, pos = position, rotation = frame.Rotation, velocity = velocity,
		spin = randomVector(self.rng, 8), age = 0, life = life, ground = ground, opacity = opacity or 0,
		resting = resting,
	})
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

-- Start fragments on the actual pose so an extended punch and a hunched stagger break differently.
local function shatter(self, event)
	local actor = self.actors[event.id]
	local points = if actor then actor.rig:breakPoints() else {}
	local center = Vector3.new(event.x, event.y, event.z)
	local direction = Vector3.new(event.dx, event.dy, event.dz)
	local rng = self.rng
	for index, piece in points do
		local start = piece.Position
		local offset = start - center
		local force = (if event.returned then 15 elseif event.melee then 11 else 10) / (1 + 0.7 * offset.Magnitude)
		local velocity = offset * 1.65 + direction * force + randomVector(rng, 3.3) + Vector3.new(0, 4.5, 0)
		local size = piece.Size
		if piece.Name == "Cut plane" then
			size = Vector3.new(0.13, math.max(0.18, size.Y), math.max(0.18, size.Z)) * 1.22
		end
		local color = if index % 6 == 0 then glass[4] else piece.Color
		shard(self, start + velocity * 0.026, velocity, size, color, rng:NextNumber(1.3, 2.0), size.Y * 0.3, piece.CFrame.Rotation)
	end
	impact(self, event, glass, if #points == 0 then 25 else 8)
end

-- Chip a dark impression into the hit plane. Keep its wedges in the same
-- bounded pool as flying debris so retries and replays clear both together.
local function chip(self, event, position)
	local normal = Vector3.new(event.nx, event.ny, event.nz)
	local incoming = Vector3.new(event.dx, event.dy, event.dz)
	local glance = incoming - normal * normal:Dot(incoming)
	local basis = look(position, normal)
	local across, up = basis.RightVector, basis.UpVector
	local rng = self.rng
	local center = position + normal * 0.018
	local spin = rng:NextNumber(0, math.pi * 2)
	for i = 1, 4 do
		local angle = spin + i * math.pi / 2
		local tangent = across * math.cos(angle) + up * math.sin(angle)
		local side = normal:Cross(tangent)
		local width = rng:NextNumber(0.10, 0.16)
		local length = rng:NextNumber(0.13, 0.3) * (1 + 0.6 * glance:Dot(tangent))
		local cf = CFrame.fromMatrix(center + tangent * (length * 0.38) + normal * (i * 0.002), normal, side, -tangent)
		shard(self, cf.Position, Vector3.zero, Vector3.new(0.015, width, length),
			if i == 3 then stone[1] else ink, 5, 0, cf.Rotation, 0.08, true)
	end
	for i = 1, 9 do
		local theta = spin + i * math.pi * 2 / 9
		local tangent = across * math.cos(theta) + up * math.sin(theta)
		local velocity = normal * rng:NextNumber(2.4, 5.1) + tangent * rng:NextNumber(1.5, 6.1) + glance * 6
		local size = rng:NextNumber(0.04, 0.13)
		local color = if i % 3 == 0 then ivory else stone[rng:NextInteger(1, 2)]
		shard(self, center + velocity * 0.018, velocity, Vector3.new(size, size, size * 2.3),
			color, rng:NextNumber(0.3, 0.65), size * 0.38, look(Vector3.zero, velocity.Unit))
	end
end

local function breakGlass(self, event)
	local pane = self.level.panes[event.id]
	local center = Vector3.new(event.x, event.y, event.z)
	local across = pane.w > pane.d
	local width = math.max(pane.w, pane.d)
	local origin = Vector3.new(pane.x, 0, pane.z)
	local lateral = if across then Vector3.xAxis else Vector3.zAxis
	local u = math.clamp((center - origin):Dot(lateral), 0.1 - width / 2, width / 2 - 0.1)
	local strike = origin + lateral * u + Vector3.yAxis * math.clamp(event.y, 0.1, pane.h - 0.1)
	local direction = Vector3.new(event.dx, 0, event.dz)
	if direction.Magnitude > 0 then direction = direction.Unit end
	local rim, inner = {}, {}
	local function point(x, y)
		local edge = origin + lateral * x + Vector3.yAxis * y
		table.insert(rim, edge)
		table.insert(inner, strike:Lerp(edge, self.rng:NextNumber(0.21, 0.63)))
	end
	-- Uneven spokes meet a second ring of cracks. Share all edge vertices so the
	-- shards still form the pane on the first frame of a stopped impact.
	for _, sign in { 1, -1 } do
		local bottom = if sign == 1 then 0 else pane.h
		point(-sign * width / 2, bottom)
		for i = 1, 3 do
			point(sign * width * ((i + self.rng:NextNumber(-0.32, 0.32)) / 4 - 0.5), bottom)
		end
		point(sign * width / 2, bottom)
		for i = 1, 2 do
			point(sign * width / 2, bottom + sign * pane.h * (i + self.rng:NextNumber(-0.3, 0.3)) / 3)
		end
	end
	local function triangle(a, b, c)
		local offset = (a + b + c) / 3 - strike
		local charge = 1 / (1 + offset.Magnitude * 0.36)
		local velocity = offset * 0.94 + direction * (1.6 + charge * 4) + randomVector(self.rng, 2.7)
		local shade = Color3.fromRGB(119, 180, 206):Lerp(ivory, self.rng:NextNumber(0.12, 0.9))
		local life = self.rng:NextNumber(0.58, 1.18)
		Art.triangle(a, b, c, function(size, cf)
			shard(self, cf.Position, velocity, size, shade, life, 0.03, cf.Rotation, 0.53)
		end)
	end
	for i = 1, #rim do
		local j = i % #rim + 1
		triangle(strike, inner[i], inner[j])
		triangle(inner[i], rim[i], rim[j])
		triangle(inner[i], rim[j], inner[j])
	end
	self.audio:note("crack", center, 2.15, 0.28, 0.14, -0.74)
	self.audio:fracture(center, true)
end

local function updateFragments(self, dt)
	if dt <= 0 or #self.shards == 0 then return end
	table.clear(self.moving)
	table.clear(self.frames)
	for i = #self.shards, 1, -1 do
		local f = self.shards[i]
		f.age += dt
		if f.age >= f.life then
			releaseShard(self, i)
		else
			if not f.resting then
				local v = f.velocity + Vector3.new(0, -20 * dt, 0)
				local pos = f.pos + (f.velocity + v) * (dt * 0.5)
				if pos.Y <= f.ground then
					pos = Vector3.new(pos.X, f.ground, pos.Z)
					if math.abs(v.Y) > 2 and not f.bounced then
						v = Vector3.new(v.X * 0.42, -v.Y * 0.26, v.Z * 0.42)
						f.bounced = true
					else
						f.resting = true
					end
				end
				f.velocity, f.pos = v, pos
				local spin = f.spin * dt
				f.rotation *= CFrame.Angles(spin.X, spin.Y, spin.Z)
				table.insert(self.moving, f.part)
				table.insert(self.frames, CFrame.new(pos) * f.rotation)
			end
			if f.age > f.life * 0.72 then
				f.part.Transparency = f.opacity + (1 - f.opacity) * (f.age / f.life - 0.72) / 0.28
			end
		end
	end
	if #self.moving > 0 then
		workspace:BulkMoveTo(self.moving, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function newShot(self, hostile)
	local holder = Instance.new("Folder")
	holder.Name = if hostile then "IncomingRound" else "Round"
	holder.Parent = self.folder
	local parts, offsets, frames = {}, {}, {}
	local function piece(name, class, size, frame, color, glow)
		local item = part(holder, class, name, color, size)
		if glow then item.Material = Enum.Material.Neon end
		table.insert(parts, item)
		table.insert(offsets, frame)
		return item
	end
	-- A diamond silhouette and four differently lit facets keep a point
	-- legible even when the entire length of its trail is hidden behind it.
	local diamond = CFrame.Angles(0, 0, math.pi / 4)
	local hot = if hostile then scarlet else ivory
	piece("Core", "Part", Vector3.new(0.17, 0.17, 0.43), CFrame.new(0, 0, 0.058) * diamond, ink)
	piece("Edge", "Part", Vector3.new(0.203, 0.203, 0.052), CFrame.new(0, 0, -0.17) * diamond, hot, true)
	local apex = Vector3.new(0, 0, -0.42)
	local function rim(i)
		local angle = math.pi * 0.5 * i
		return Vector3.new(math.sin(angle) * 0.14, math.cos(angle) * 0.14, -0.192)
	end
	for i = 1, 4 do
		local color = if hostile then glass[i] else stone[1 + i % 3]
		Art.triangle(rim(i-1), rim(i), apex, function(size, cf)
			piece("Point", "WedgePart", size, cf, color)
		end)
	end
	local tip = piece("Tip", "Part", Vector3.new(0.049, 0.049, 0.075),
		CFrame.new(0, 0, -0.391) * diamond, if hostile then ivory else hot, true)
	local trail = part(holder, "Part", "Trace", if hostile then scarlet else ink, Vector3.new(0.105, 0.105, 1))
	trail.Transparency = if hostile then 0.18 else 0.40
	local tail = part(holder, "Part", "FineTrace", if hostile then scarlet else ink, Vector3.new(0.045, 0.045, 1))
	tail.Transparency = 0.60
	return { folder = holder, parts = parts, offsets = offsets, frames = frames, tip = tip, trail = trail, tail = tail }
end

-- Light decays in display time. Fragments below it keep the encounter's clock.
local function burst(self, position, direction, color, radius, duration)
	local basis = look(position, direction)
	local seed = self.rng:NextNumber(0, 2 * math.pi)
	for i = 1, 4 do
		local angle = seed + i * math.pi / 2
		local size = Vector3.new(0.067, radius * 0.23, radius * (if i % 2 == 0 then 0.90 else 0.56))
		local face = part(self.fx, "WedgePart", "Flare", color, size)
		face.Material = Enum.Material.Neon
		face.CFrame = basis * CFrame.Angles(0, 0, angle) * CFrame.Angles(0.43, 0, 0) * CFrame.new(0, 0, -size.Z / 2)
		local light
		if i == 1 then
			light = Instance.new("PointLight")
			light.Color, light.Range, light.Brightness = color, 5 * radius, 1.9
			light.Parent = face
		end
		table.insert(self.flares, { part = face, light = light, duration = duration, remaining = duration })
	end
end

local function collide(self, event, position)
	local heading = Vector3.new(event.dx, event.dy, event.dz)
	local basis = look(position, heading)
	burst(self, position, heading, ice, 1.12, 0.09)
	for i = 1, 12 do
		local theta = i * math.pi / 6 + self.rng:NextNumber(-0.12, 0.12)
		local side = basis.RightVector * math.cos(theta) + basis.UpVector * math.sin(theta)
		local velocity = side * self.rng:NextNumber(5, 10) + randomVector(self.rng, 1.5)
		local color = if i % 3 == 0 then ice elseif i % 2 == 0 then ink else scarlet
		local size = Vector3.new(0.045, 0.085, self.rng:NextNumber(0.22, 0.48))
		shard(self, position + side * 0.23, velocity, size, color, 0.56, 0.04, look(Vector3.zero, side))
	end
	self.hit, self.coolHit, self.stop = 0.14, true, math.max(self.stop, 0.04)
	self.audio:note("glass", position, 2.3, 0.42, 0.19, -0.81)
	self.audio:note("crack", position, 1.75, 0.36, 0.14, -0.32)
	self.audio:note("ring", position, 3.6, 0.31, 0.11, -0.7, 0.049)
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
	if event.side then return end
	burst(self, muzzle, direction, if event.gun == "prism" then ice else ivory, if event.hostile then 0.94 else 0.74, 0.062)
	if not event.hostile then
		self.kick = math.min(1, self.kick + (if event.gun == "prism" then 0.9 else 0.62))
		self.kickVelocity = math.min(18, self.kickVelocity + 15)
	end
	self.audio:note("crack", muzzle, if event.hostile then 1.25 else 1.47, if event.hostile then 0.50 else 0.64, 0.15, -0.29)
	self.audio:note("grit", muzzle, 1.49, 0.17, 0.086, -0.18)
	self.audio:note("glass", muzzle, 2.25, 0.17, 0.046, -0.65)
end

local function process(self, event)
	local kind = event.kind
	if kind == "reset" then reset(self) return end
	local position = Vector3.new(event.x, event.y, event.z)
	if kind == "fire" then
		fire(self, event)
	elseif kind == "clash" then
		collide(self, event, position)
	elseif kind == "glass" then
		breakGlass(self, event)
	elseif kind == "ready" then
		self.audio:note("glass", position, if event.gun == "prism" then 0.76 else 1.15, 0.16, 0.31, 0.56)
	elseif kind == "whizz" then
		self.audio:note("air", position, if event.overhead then 2.45 else 1.86, 0.41, 0.25, -1.1)
		if event.overhead then self.audio:note("ring", position, 2.64, 0.17, 0.19, -1.6) end
	elseif kind == "slide" then
		self.audio:note("grit", position, 0.73, 0.31, 0.48, -0.28)
		self.audio:note("air", position, 0.86, 0.27, 0.44, -0.45)
	elseif kind == "return" then
		local old = self.shots[event.id]
		if old then old.folder:Destroy() end
		local shot = newShot(self, false)
		shot.start, shot.offset = position, Vector3.zero
		shot.trail.Color = Color3.fromRGB(64, 197, 229)
		self.shots[event.id] = shot
		self.offHand, self.punch, self.hit, self.stop = true, 1, 0.13, 0.045
		self.reaction, self.coolHit = 0.066, true
		burst(self, position, Vector3.new(event.dx, event.dy, event.dz), ice, 0.86, 0.07)
		impact(self, event, stone, 9)
		self.audio:note("crack", position, 1.9, 0.45, 0.2, -0.7)
		self.audio:note("glass", position, 1.2, 0.48, 0.3, 1.1)
	elseif kind == "impact" then
		if event.surface == "room" then
			chip(self, event, position)
			burst(self, position, Vector3.new(event.nx, event.ny, event.nz), ivory, 0.47, 0.044)
			self.audio:note("knock", position, 2.08, 0.22, 0.078, -0.34)
			self.audio:note("grit", position, 1.7, 0.27, 0.18, -0.55)
		end
	elseif kind == "kill" then
		shatter(self, event)
		local back = -Vector3.new(event.dx, event.dy, event.dz)
		burst(self, position, back, if event.returned then ice else scarlet, if event.melee then 0.47 else 0.72, 0.062)
		self.hit, self.stop = 0.15, math.max(self.stop, 0.035)
		self.coolHit = event.returned == true
		self.flash = math.max(self.flash, 0.10)
		self.audio:note("knock", position, 1.65, 0.47, 0.095, -0.4)
		self.audio:note("glass", position, 1.42, 0.5, 0.22, -0.48)
		self.audio:fracture(position, false)
	elseif kind == "punch" then
		self.offHand = not self.offHand
		self.punch = 1
		if event.hit then self.stop, self.reaction = math.max(self.stop, 0.022), 0.085 end
		self.audio:note("knock", position, if event.hit then 0.76 else 1.65, if event.hit then 0.64 else 0.20, 0.12, -0.16)
	elseif kind == "stagger" then
		self.hit, self.coolHit = 0.085, false
		impact(self, event, glass, 5)
		self.audio:note("glass", position, 1.8, 0.24, 0.12, -0.5)
	elseif kind == "grab" or kind == "throw" then
		if kind == "throw" then
			self.launches[event.id] = self.grip
			self.offHand, self.punch, self.grab = false, 0.84, 0
			self.audio:note("air", position, 1.74, 0.36, 0.22, -0.83)
		else
			self.grab = 1
		end
		if kind == "grab" and self.drops[event.id] then
			if self.pickup then self.pickup.model:Destroy() end
			local model = self.drops[event.id]
			self.drops[event.id] = nil
			model.Parent = self.fx
			self.pickup = { model = model, start = model:GetPivot(), age = 0 }
		end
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
	self.world:sync(sim)
	-- Use the camera's substep for the rest of the world, including fast-moving rounds.
	-- Replay frames have already been interpolated on the recording timeline.
	local alpha = sim.blend or 1
	local function blend(before, current)
		if before == nil or alpha == 1 then return current end
		return before + (current - before) * alpha
	end
	local function position(v)
		return Vector3.new(blend(v.lastX, v.x), blend(v.lastY, v.y), blend(v.lastZ, v.z))
	end
	for id, actor in pairs(self.actors) do
		if not sim.enemies[id] then releaseRig(self, actor) self.actors[id] = nil end
	end
	for id, enemy in pairs(sim.enemies) do
		local actor = self.actors[id]
		if not actor then
			local form = if enemy.gun == "prism" then "prism" else "sidearm"
			local rig = table.remove(self.rigs[form]) or Art.enemy(self.folder, enemy.gun)
			rig.model.Parent = self.folder
			actor = { rig = rig, form = form }
			self.actors[id] = actor
		end
		local x, z = blend(enemy.lastX, enemy.x), blend(enemy.lastZ, enemy.z)
		local stride = blend(enemy.lastStride, enemy.stride)
		local motion = blend(enemy.lastMotion, enemy.motion)
		local yaw = blend(enemy.lastYaw, enemy.yaw)
		if actor.x ~= x or actor.z ~= z or actor.yaw ~= yaw or actor.stride ~= stride or actor.motion ~= motion
			or actor.windup ~= enemy.windup or actor.stagger ~= enemy.stagger or actor.gun ~= enemy.gun
			or actor.recoil ~= enemy.recoil or actor.aimPitch ~= enemy.aimPitch then
			actor.rig:pose(x, z, yaw, stride, enemy.windup, enemy.stagger, enemy.gun, enemy.recoil, enemy.aimPitch, motion)
			actor.x, actor.z, actor.yaw, actor.stride, actor.motion = x, z, yaw, stride, motion
			actor.windup, actor.stagger, actor.gun = enemy.windup, enemy.stagger, enemy.gun
			actor.recoil, actor.aimPitch = enemy.recoil, enemy.aimPitch
		end
	end
	for id, gun in pairs(self.drops) do
		if not sim.drops[id] then gun:Destroy() self.drops[id] = nil end
	end
	for id in self.launches do
		if not sim.drops[id] then self.launches[id] = nil end
	end
	for id, drop in pairs(sim.drops) do
		local gun = self.drops[id]
		if not gun then gun = Art.gun(self.folder, drop.gun) self.drops[id] = gun end
		-- On its side at rest. The simulated angle supplies rotation in flight.
		local spin = blend(drop.lastSpin, drop.spin)
		local frame = CFrame.new(position(drop)) * CFrame.Angles(spin, 1.1 + spin * 0.4, math.pi / 2)
		local launch = self.launches[id]
		if launch then
			local t = math.min(1, spin / 0.43)
			if drop.thrown and t < 1 then
				frame = launch:Lerp(frame, t * (2 - t))
			else
				self.launches[id] = nil
			end
		end
		gun:PivotTo(frame)
	end
	for id, shot in pairs(self.shots) do
		if not sim.shots[id] then shot.folder:Destroy() self.shots[id] = nil end
	end
	for id, round in pairs(sim.shots) do
		local shot = self.shots[id]
		local actual = position(round)
		if not shot then
			shot = newShot(self, round.hostile)
			shot.start = if round.ox then Vector3.new(round.ox, round.oy, round.oz) else actual
			shot.offset = Vector3.zero
			if round.returned then shot.trail.Color = Color3.fromRGB(64, 197, 229) end
			self.shots[id] = shot
		end
		local distance = (actual - shot.start).Magnitude
		local direction = Vector3.new(round.dx, round.dy, round.dz)
		local visual = actual + shot.offset * math.max(0, 1 - distance / 4.5)
		local cf = look(visual, direction)
		for i, offset in shot.offsets do shot.frames[i] = cf * offset end
		workspace:BulkMoveTo(shot.parts, shot.frames, Enum.BulkMoveMode.FireCFrameChanged)
		local length = math.clamp(distance, 0.05, if round.hostile then 3.1 else 2.15)
		shot.trail.Size = Vector3.new(0.105, 0.105, length)
		shot.trail.CFrame = cf * CFrame.new(0, 0, 0.28 + length / 2)
		local fine = math.clamp(distance - length, 0.05, 2.6)
		shot.tail.Size = Vector3.new(0.045, 0.045, fine)
		shot.tail.CFrame = cf * CFrame.new(0, 0, 0.28 + length + fine / 2)
	end
end

function Presentation:render(sim, camera, yaw, pitch, dt, events, device, run)
	local playing = run.mode == "play"
	local replaying = run.mode == "replay"
	local elapsed = math.clamp(if replaying then run.playbackDelta else dt, 0, 0.25)
	local speed = if replaying and dt > 0 then elapsed / dt else 1
	self.audio:update(elapsed, if playing then sim.clock elseif replaying then 1 else 0, speed)
	self.punch = math.max(0, self.punch - elapsed * 5.9)
	self.grab = math.max(0, self.grab - elapsed * 4.9)
	self.hit = math.max(0, self.hit - elapsed)
	self.reaction *= math.exp(-elapsed * 24)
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
		else
			local remaining = flare.remaining / flare.duration
			flare.part.Transparency = 1 - remaining
			if flare.light then flare.light.Brightness = 1.9 * remaining * remaining end
		end
	end
	-- Step existing fragments first. Fresh breaks appear in their intact silhouettes.
	local renderTime = sim.renderTime or sim.worldTime
	if self.time >= 0 then updateFragments(self, math.max(0, renderTime - self.time)) end
	for _, event in ipairs(events) do process(self, event) end
	if self.time ~= renderTime or #events > 0 then syncScene(self, sim) end
	self.time = renderTime

	local eye = Vector3.new(sim.renderX, sim.renderEye, sim.renderZ)
	local horizontal = math.cos(pitch)
	local dir = Vector3.new(math.sin(yaw) * horizontal, math.sin(pitch), -math.cos(yaw) * horizontal)
	local aspect = camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
	local handWidth = math.clamp(aspect, 0.49, 1)
	local stride = if sim.slide > 0 then 0 else math.clamp(sim.speed / 15, 0, 1)
	self.gait += (stride - self.gait) * (1 - math.exp(-elapsed * 14))
	local title = run.mode == "title"
	if self.wasTitle ~= title then
		self.world:signs(not title)
		self.wasTitle = title
	end
	local view, gripView
	if title then
		-- Frame the first figure against the room. Portrait layouts put the title below the subject.
		local entry, spawn = self.level.waves[1][1], self.level.spawn
		local portrait = aspect < 0.92
		local orbit = ({0.47, -0.36, 0.69, -0.53})[run.index] + 0.075 * math.sin(run.age * 0.43)
		local toSpawn = math.atan2(spawn.x - entry.x, spawn.z - entry.z)
		local radius = (if portrait then 5.2 else 4.29) + math.exp(-run.age * 2) * 0.5
		local center = Vector3.new(entry.x, if portrait then 1.37 else 2.13, entry.z)
		eye = Vector3.new(entry.x + math.sin(toSpawn + orbit) * radius, 2.73, entry.z + math.cos(toSpawn + orbit) * radius)
		view = CFrame.lookAt(eye, center)
		if not portrait then view *= CFrame.Angles(0, math.atan(math.min(2.8, aspect) * 0.23), 0) end
		camera.FieldOfView = 64
	else
		-- Last Hit can look over the player's shoulder. Keep the recorded
		-- hands pointing at the original target as the camera turns away.
		local aimYaw, aimPitch = sim.aimYaw or yaw, sim.aimPitch or pitch
		local turn = if self.lastYaw then (aimYaw - self.lastYaw + math.pi) % (2 * math.pi) - math.pi else 0
		local tilt = if self.lastPitch then aimPitch - self.lastPitch else 0
		local decayLag = math.exp(-elapsed * 16)
		self.lagX = math.clamp(self.lagX * decayLag + turn * 0.16, -0.05, 0.05)
		self.lagY = math.clamp(self.lagY * decayLag + tilt * 0.14, -0.035, 0.035)
		self.lastYaw, self.lastPitch = aimYaw, aimPitch
		local strafe = ((sim.vx or 0) * math.cos(yaw) + (sim.vz or 0) * math.sin(yaw)) / 15
		self.slide += (sim.slide - self.slide) * (1 - math.exp(-elapsed * 21))
		local bank = strafe * 0.014 + self.slide * 0.052
		self.roll += (bank - self.roll) * (1 - math.exp(-elapsed * 13))
		local fall = if run.mode == "dead" then 1 - math.exp(-run.age * 6) else 0
		eye += dir * self.reaction - Vector3.new(0, 1.12 * fall, 0)
		local roll = CFrame.Angles(0, 0, -self.kick * 0.012 - self.roll + fall * 0.19)
		view = look(eye, dir) * roll
		gripView = if sim.aimYaw then CFrame.new(eye) * CFrame.Angles(0, -aimYaw, 0) * CFrame.Angles(aimPitch, 0, 0) * roll else view
		camera.FieldOfView = 76 + self.kick * 1.15 + self.gait * 1.2 + self.slide * 2.8 - run.focus * 7
	end
	camera.CFrame = view
	camera.Focus = view * CFrame.new(0, 0, -12)
	if (playing or replaying) and elapsed > 0 then
		self.audio:score(eye, sim.worldTime, run.index, sim.wave)
		if sim.slide <= 0 then self.walk += sim.speed * elapsed * 0.90 end
		if math.floor(self.walk / math.pi) > self.stride then
			self.stride = math.floor(self.walk / math.pi)
			self.audio:note("knock", eye, 0.83 + (self.stride % 2) * 0.09, 0.12, 0.115, -0.21)
		end
	end
	local sway = CFrame.new(math.sin(self.walk) * 0.028 * self.gait - self.lagX, math.cos(self.walk * 2) * 0.018 * self.gait - self.lagY, 0)
	local punch = math.sin(self.punch * math.pi * 0.83)
	local grab = math.sin(self.grab * math.pi * 0.78)
	local held = sim.weapon
	if title or run.mode == "dead" then gripView = CFrame.new(0, -30, 0) end
	if self.pickup then
		local pickup = self.pickup
		pickup.age += elapsed
		local t = math.min(1, pickup.age / 0.11)
		local target = gripView * CFrame.new(0.45 * handWidth, -0.54, -0.89)
		pickup.model:PivotTo(pickup.start:Lerp(target, 1 - (1 - t)^2))
		if t == 1 or sim.weapon == "fists" or self.kick > 0.25 then
			pickup.model:Destroy()
			self.pickup = nil
		else
			held = "fists"
		end
	end
	local hands = gripView * sway
	self.grip = self.hands:pose(hands, held, self.kick, punch, grab, renderTime, self.offHand, handWidth)
	self.muzzleLocal = if held ~= "fists" then gripView:PointToObjectSpace(self.hands:muzzle()) else nil
	local aim = { x = dir.X, y = dir.Y, z = dir.Z }
	local target = if playing then sim:grabTarget(aim) else nil
	local counter = playing and sim:returnTarget(aim)
	local strike = playing and sim.weapon == "fists" and sim.recovery == 0 and sim:strikeTarget(aim)
	self.hud:update(sim, camera, device, run, self.hit, self.flash, target, counter, strike, self.coolHit, self.shots)
end

function Presentation:destroy()
	removeActors(self)
	for _, pool in self.rigs do
		for _, rig in pool do rig:destroy() end
	end
	for _, object in self.spares do object:Destroy() end
	self.hands:destroy()
	self.world:destroy()
	self.hud:destroy()
	self.folder:Destroy()
end

return Presentation
