-- Record world time, keeping actions and shortening the time spent planning a turn.
-- A circular buffer caps memory even if a player never leaves the room.
local Replay = {}
Replay.__index = Replay
local CAPACITY = 2700
local function nextSlot(slot)
	return slot % CAPACITY + 1
end

local function angleDelta(a, b)
	return (b - a + math.pi) % (2 * math.pi) - math.pi
end

local function copyActors(actors)
	local result = {}
	for id, actor in actors do result[id] = table.clone(actor) end
	return result
end

function Replay.new()
	return setmetatable({ frames = {}, head = 1, tail = 0, duration = 0, idle = 0 }, Replay)
end

function Replay:record(sim, yaw, pitch, dt, events)
	local prev = self.frames[self.tail]
	local elapsed = if prev then sim.worldTime - prev.worldTime else 0
	self.idle += math.max(0, dt * (1 - sim.clock))
	if prev and #events == 0 and elapsed < 1 / 60 - 1e-6 then return end

	local duration = elapsed
	if prev and self.idle > 0 then
		local turn = math.abs(angleDelta(prev.yaw, yaw)) + math.abs(prev.pitch - pitch)
		local pause = if #events > 0 then 0.085 else 0
		duration += math.min(self.idle, math.max(pause, turn / 8))
	end
	self.idle = 0
	local slot = nextSlot(self.tail)
	if self.frames[slot] then self.head = nextSlot(self.head) end
	self.tail = slot
	self.frames[slot] = {
		t = if prev then prev.t + math.max(duration, 0.001) else 0,
		x = sim.x, z = sim.z, renderX = sim.x, renderZ = sim.z, speed = sim.speed, vx = sim.vx, vz = sim.vz,
		yaw = yaw, pitch = pitch, worldTime = sim.worldTime, clock = sim.clock,
		phase = sim.phase, weapon = sim.weapon, ammo = sim.ammo, wave = sim.wave, kills = sim.kills,
		enemies = copyActors(sim.enemies), shots = copyActors(sim.shots), drops = copyActors(sim.drops),
		panes = table.clone(sim.panes), events = events,
	}
	self.duration = self.frames[slot].t - self.frames[self.head].t
end

function Replay:begin()
	self.time, self.slot, self.first = 0, self.head, true
end

local function interpolate(a, b, fraction)
	return a + (b - a) * fraction
end

local function interpolateActors(before, after, t, keys)
	local actors = {}
	for id, a in before do
		local b = after[id]
		local actor = table.clone(a)
		if b then
			for _, key in keys do actor[key] = interpolate(a[key], b[key], t) end
			if a.yaw then actor.yaw = a.yaw + angleDelta(a.yaw, b.yaw) * t end
		end
		actors[id] = actor
	end
	return actors
end

function Replay:sample(dt)
	local events = {}
	local function emit(frame)
		for _, event in frame.events do table.insert(events, event) end
	end
	if self.first then
		self.first = false
		if self.frames[self.head].events[1] == nil or self.frames[self.head].events[1].kind ~= "reset" then
			table.insert(events, { kind = "reset" })
		end
		emit(self.frames[self.head])
	end
	self.time = math.min(self.duration, self.time + dt)
	local target = self.time + self.frames[self.head].t
	while self.slot ~= self.tail and self.frames[nextSlot(self.slot)].t <= target + 1e-7 do
		self.slot = nextSlot(self.slot)
		emit(self.frames[self.slot])
	end
	local a = self.frames[self.slot]
	if self.slot == self.tail then return a, events, true end
	local b = self.frames[nextSlot(self.slot)]
	local t = (target - a.t) / (b.t - a.t)
	local frame = table.clone(a)
	frame.renderX = interpolate(a.x, b.x, t)
	frame.renderZ = interpolate(a.z, b.z, t)
	frame.worldTime = interpolate(a.worldTime, b.worldTime, t)
	frame.yaw = a.yaw + angleDelta(a.yaw, b.yaw) * t
	frame.pitch = interpolate(a.pitch, b.pitch, t)
	frame.enemies = interpolateActors(a.enemies, b.enemies, t, { "x", "z", "stride", "windup", "stagger" })
	frame.shots = interpolateActors(a.shots, b.shots, t, { "x", "y", "z" })
	frame.drops = interpolateActors(a.drops, b.drops, t, { "x", "y", "z", "spin" })
	return frame, events, false
end

return Replay
