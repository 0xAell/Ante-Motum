local shared = game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum")
local Flight = require(shared:WaitForChild("Flight"))

local Fragments = {}
Fragments.__index = Fragments
local V, C = Vector3.new, CFrame.new
local down = V(0, -Flight.gravity, 0)
local cap = 320

local function wedge()
	local part = Instance.new("WedgePart")
	part.Name = "Splinter"
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CastShadow, part.CanCollide, part.CanQuery, part.CanTouch = false, false, false, false
	return part
end

function Fragments.new(level, folder, audio)
	return setmetatable({
		level = level, folder = folder, audio = audio, lastSound = -1,
		active = {}, spare = {}, moving = {}, frames = {}, count = 0, limit = cap,
	}, Fragments)
end

local function release(self, i)
	local last = #self.active
	local f = self.active[i]
	self.active[i] = self.active[last]
	self.active[last] = nil
	f.part.Parent = nil
	table.insert(self.spare, f.part)
	if f.mate then
		f.mate.Parent = nil
		table.insert(self.spare, f.mate)
	end
end

function Fragments:reset()
	for i = #self.active, 1, -1 do release(self, i) end
	table.clear(self.moving)
	table.clear(self.frames)
	self.lastSound = -1
end

function Fragments:destroy()
	self:reset()
	for _, part in self.spare do part:Destroy() end
end

-- Spread the cost of the first break over the opening frames.
function Fragments:warm()
	for _ = 1, math.min(8, 148 - self.count) do
		table.insert(self.spare, wedge())
		self.count += 1
	end
end

-- In a single flight three figures and two windows can break in a
-- quarter second. Reuse dust and small transparent shards first. Large
-- red planes survive across impacts without increasing the part budget.
local function priority(born, size, opacity, fixed)
	if fixed then return born end
	local area = size.Y * size.Z
	if opacity > 0.4 then return born + 0.07 + math.min(0.5, area * 0.25) end
	return born + 0.08 + math.min(0.68, area * 2.65) + math.min(0.16, size.X * 0.52)
end

local function acquire(self, cf, size, color, opacity, joining)
	while self.count - #self.spare >= self.limit do
		local oldest, first = 0, math.huge
		for i, f in self.active do
			if f ~= joining and f.priority < first then
				oldest, first = i, f.priority
			end
		end
		release(self, oldest)
	end
	local part = table.remove(self.spare)
	if not part then part = wedge() self.count += 1 end
	part.CFrame, part.Size = cf, size
	part.Color, part.Transparency = color, opacity
	part.Parent = self.folder
	return part
end

local function arc(self, f)
	local p, v = f.origin.Position, f.velocity
	local dt, x, y, z = Flight.contact(self.level, p.X, p.Y, p.Z, v.X, v.Y, v.Z, f.radius)
	f.contact, f.normal = dt, V(x, y, z)
end

function Fragments:add(cf, size, color, velocity, spin, life, opacity, fixed)
	local speed = spin.Magnitude
	local f = {
		part = acquire(self, cf, size, color, opacity or 0),
		origin = cf, velocity = velocity, opacity = opacity or 0,
		speed = speed, axis = if speed > 0 then spin.Unit else Vector3.yAxis,
		radius = math.min(0.14, size.X * 0.5), born = self.born,
		life = life, start = 0, bounces = 0, fixed = fixed,
		priority = priority(self.born, size, opacity or 0, fixed),
	}
	if not fixed then arc(self, f) end
	table.insert(self.active, f)
	return f
end

-- A triangular face often needs two Roblox wedges. Use one transform
-- and one flight for the pair so the diagonal never opens in midair.
function Fragments:join(f, cf, size, color)
	f.mate = acquire(self, cf, size, color, f.opacity, f)
	f.priority = math.max(f.priority, priority(f.born, size, f.opacity, f.fixed))
	f.offset = f.origin:ToObjectSpace(cf)
end

local function sample(f, t)
	local shift = (f.velocity + down * (0.5 * t)) * t
	return (f.origin + shift) * CFrame.fromAxisAngle(f.axis, f.speed * t)
end

local function bounce(self, f, age)
	local frame = sample(f, f.contact)
	local v, n = f.velocity + down * f.contact, f.normal
	local speed = -v:Dot(n)
	f.start += f.contact
	if n.Y > 0 and f.bounces == 0 and speed > 6 and age > 0.07 and speed > self.loudest then
		self.loudest, self.point = speed, frame.Position
	end
	if n.Y > 0 and (speed < 3 or f.bounces >= 1) then
		local side = frame.UpVector * V(1, 0, 1)
		if side.Magnitude < 0.01 then side = Vector3.xAxis end
		-- The broad face settles flat, with thickness along the normal.
		local height = f.part.Size.X * 0.5 - f.radius
		local right = if frame.RightVector:Dot(n) < 0 then -n else n
		f.flat = CFrame.fromMatrix(frame.Position + n * height, right, side.Unit)
		f.origin, f.contact = frame, math.huge
		return
	end
	f.bounces += 1
	f.origin = frame + n * 0.002
	f.velocity = (v + n * speed) * 0.62 + n * (speed * 0.32)
	-- A piece trapped in a narrow gap should still fall to the floor.
	if f.bounces >= 5 then f.velocity = Vector3.yAxis * f.velocity.Y end
	f.speed *= 0.53
	arc(self, f)
end

local function stage(self, part, cf)
	table.insert(self.moving, part)
	table.insert(self.frames, cf)
end

function Fragments:render(time, silent)
	table.clear(self.moving)
	table.clear(self.frames)
	self.loudest = 0
	for i = #self.active, 1, -1 do
		local f = self.active[i]
		local age = math.max(0, time - f.born)
		if age >= f.life then
			release(self, i)
			continue
		end
		-- Both halves of a hot edge cool together, even after a replay seek.
		if f.hot then
			local t = math.clamp((age - 0.03) / 0.135, 0, 1)
			f.part.Color = f.hot:Lerp(f.tint, t)
			if f.mate then f.mate.Color = f.part.Color end
			if t == 1 then f.hot = nil end
		end
		if not f.fixed then
			while age >= f.start + f.contact do
				bounce(self, f, age)
			end
			local elapsed = age - f.start
			local cf
			if f.flat then
				local t = math.min(1, elapsed / 0.068)
				cf = f.origin:Lerp(f.flat, t * (2 - t))
				f.fixed = t >= 1
			else
				cf = sample(f, elapsed)
			end
			stage(self, f.part, cf)
			if f.mate then stage(self, f.mate, cf * f.offset) end
		end
		if age > f.life * 0.72 then
			local fade = f.opacity + (1 - f.opacity) * (age / f.life - 0.72) / 0.28
			f.part.Transparency = fade
			if f.mate then f.mate.Transparency = fade end
		end
	end
	if #self.moving > 0 then
		workspace:BulkMoveTo(self.moving, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if not silent and self.loudest > 0 and time - self.lastSound > 0.095 then
		self.lastSound = time
		self.audio:land(self.point, self.loudest)
	end
end

return Fragments
