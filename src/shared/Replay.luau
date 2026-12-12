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

-- Keep poses, never pathfinding or collision state. Most late frames also
-- contain several stationary pickups, whose transforms can be shared.
local function copyActors(actors, previous, kind)
	local result = {}
	for id, a in actors do
		if kind == "drops" and not a.moving and previous and previous[id] and not previous[id].moving then
			result[id] = previous[id]
			continue
		end
		local actor = { id = id, x = a.x, y = a.y, z = a.z }
		if kind == "enemies" then
			actor.stride, actor.yaw, actor.gun = a.stride, a.yaw, a.gun
			actor.windup, actor.stagger, actor.recoil = a.windup, a.stagger, a.recoil
			actor.aimPitch, actor.motion = a.aimPitch, a.motion
		elseif kind == "shots" then
			actor.hostile, actor.dx, actor.dy, actor.dz = a.hostile, a.dx, a.dy, a.dz
		else
			actor.gun, actor.spin, actor.thrown, actor.moving = a.gun, a.spin, a.thrown, a.moving
		end
		result[id] = actor
	end
	return result
end

function Replay.new()
	return setmetatable({ frames = {}, head = 1, tail = 0, duration = 0, idle = 0 }, Replay)
end

function Replay:record(sim, yaw, pitch, dt, events)
	local prev = self.frames[self.tail]
	local elapsed = if prev then sim.worldTime - prev.worldTime else 0
	self.idle += math.max(0, dt * (1 - sim.clock))
	-- Preserve the route through a stationary turn, even if it ends at its starting angle.
	local turn = if prev then math.abs(angleDelta(prev.yaw, yaw)) + math.abs(prev.pitch - pitch) else 0
	local settled = prev and sim.eye ~= prev.eye and (sim.crouch == 0 or sim.crouch == 1)
	if prev and not settled and #events == 0 and elapsed < 1 / 60 - 1e-6 and turn < 0.105 then return end

	local duration = elapsed
	if prev and self.idle > 0 then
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
		eye = sim.eye, renderEye = sim.eye, slide = sim.slide,
		yaw = yaw, pitch = pitch, worldTime = sim.worldTime, clock = sim.clock,
		phase = sim.phase, weapon = sim.weapon, ammo = sim.ammo, wave = sim.wave, kills = sim.kills,
		arrivals = sim.arrivals, waveDelay = sim.waveDelay,
		enemies = copyActors(sim.enemies, nil, "enemies"), shots = copyActors(sim.shots, nil, "shots"),
		drops = copyActors(sim.drops, prev and prev.drops, "drops"),
		panes = table.clone(sim.panes), events = events,
	}
	self.duration = self.frames[slot].t - self.frames[self.head].t
end

function Replay:begin(window)
	self.startTime = if window then math.max(0, self.duration - window) else 0
	self.time, self.slot, self.first = self.startTime, self.head, true
	local target = self.startTime + self.frames[self.head].t
	while self.slot ~= self.tail and self.frames[nextSlot(self.slot)].t <= target do
		self.slot = nextSlot(self.slot)
	end
end

function Replay:progress()
	return (self.time - self.startTime) / math.max(0.001, self.duration - self.startTime)
end

local function interpolate(a, b, fraction)
	return a + (b - a) * fraction
end

local function interpolateActors(before, after, t, keys)
	local actors = {}
	for id, a in before do
		local b = after[id]
		if a == b then
			actors[id] = a
			continue
		end
		local actor = table.clone(a)
		if b then
			for _, key in keys do
				-- A release or hit takes effect on the event's frame.
				if (key == "windup" and b[key] < a[key]) or
					((key == "recoil" or key == "stagger") and b[key] > a[key]) then continue end
				actor[key] = interpolate(a[key], b[key], t)
			end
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
		local first = self.frames[self.slot]
		if self.slot ~= self.head or not first.events[1] or first.events[1].kind ~= "reset" then
			table.insert(events, { kind = "reset" })
		end
		if self.slot == self.head then emit(first) end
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
	frame.renderEye = interpolate(a.eye, b.eye, t)
	frame.slide = interpolate(a.slide, b.slide, t)
	frame.vx, frame.vz = interpolate(a.vx, b.vx, t), interpolate(a.vz, b.vz, t)
	frame.speed = interpolate(a.speed, b.speed, t)
	frame.worldTime = interpolate(a.worldTime, b.worldTime, t)
	if a.waveDelay then frame.waveDelay = interpolate(a.waveDelay, b.waveDelay or 0, t) end
	frame.yaw = a.yaw + angleDelta(a.yaw, b.yaw) * t
	frame.pitch = interpolate(a.pitch, b.pitch, t)
	frame.enemies = interpolateActors(a.enemies, b.enemies, t, { "x", "z", "stride", "windup", "stagger", "recoil", "aimPitch", "motion" })
	frame.shots = interpolateActors(a.shots, b.shots, t, { "x", "y", "z" })
	frame.drops = interpolateActors(a.drops, b.drops, t, { "x", "y", "z", "spin" })
	return frame, events, false
end

return Replay
