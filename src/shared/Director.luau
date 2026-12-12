-- Owns the transition between a live take, its playback and the next room.
local Director = {}
Director.__index = Director

local function setMode(self, mode)
	self.mode, self.age = mode, 0
	self.review, self.focus, self.turn = false, 0, nil
	self.paused, self.slow, self.playbackDelta = false, false, 0
end

local function loadRoom(self, index, mode)
	self.index = index
	self.level = self.levels[index]
	self.sim = self.combat.new(self.level)
	self.tape = self.replay.new()
	self.yaw, self.pitch = self.level.spawn.yaw, 0
	self.pending = false
	setMode(self, mode)
end

function Director.new(levels, combat, replay)
	local self = setmetatable({
		levels = levels, combat = combat, replay = replay, best = {}, attempts = 0,
	}, Director)
	loadRoom(self, 1, "title")
	return self
end

local function start(self, index)
	if index == self.index then
		self.sim:reset()
		self.tape = self.replay.new()
		self.yaw, self.pitch = self.level.spawn.yaw, 0
		self.pending = false
		setMode(self, "play")
	else
		loadRoom(self, index, "play")
	end
	self.attempts += 1
end

local function playBack(self)
	setMode(self, "replay")
	self.review = self.sim.phase == "dead"
	self.tape:begin(if self.review then 3.25 else nil)
end

-- A failed attempt is opt-in. Keep the original view until the last fraction
-- of a second, then follow the actual source of the hit in slow motion.
local function playbackStep(self, dt)
	local tape = self.tape
	local window = 0.62
	if self.paused then
		dt = 0
	elseif self.slow then
		dt *= 0.25
	elseif self.review then
		local full = math.clamp(tape.duration - tape.time - window, 0, dt)
		dt = full + (dt - full) * 0.28
	end
	self.playbackDelta = dt
	local frame, events, done = tape:sample(dt)
	if self.review and tape.duration - tape.time <= window then
		local fatal = self.sim.fatal
		local subject = if done then nil else frame.shots[fatal.id] or frame.enemies[fatal.id] or frame.enemies[fatal.owner]
		local angle = if subject then math.atan2(subject.x - frame.renderX, frame.renderZ - subject.z) else fatal.yaw
		local elevation = fatal.pitch
		if subject then
			local distance = math.sqrt((subject.x - frame.renderX)^2 + (subject.z - frame.renderZ)^2)
			elevation = math.atan2((subject.y or 3.35) - frame.renderEye, distance)
		end
		if not self.turn then self.turn = { yaw = frame.yaw, pitch = frame.pitch, angle = frame.yaw } end
		local turn = self.turn
		turn.angle += (angle - turn.angle + math.pi) % (2 * math.pi) - math.pi
		local t = math.clamp((window - (tape.duration - tape.time)) / 0.38, 0, 1)
		self.focus = t * t * (3 - 2 * t)
		-- The final sample can be a reference into the tape. Never write review angles back.
		if done then frame = table.clone(frame) end
		frame.aimYaw, frame.aimPitch = frame.yaw, frame.pitch
		frame.yaw = turn.yaw + (turn.angle - turn.yaw) * self.focus
		frame.pitch = turn.pitch + (elevation - turn.pitch) * self.focus
		if done then self.yaw, self.pitch = frame.yaw, frame.pitch end
	end
	if done then setMode(self, if self.review then "dead" else "results") end
	return frame, events
end

local function navigate(self, action)
	local mode = self.mode
	local enter = action == "primary" or action == "start"
	if mode == "title" then
		if enter then
			self.attempts = 0
			start(self, self.index)
		elseif action == "left" or action == "right" then
			local step = if action == "left" then -1 else 1
			loadRoom(self, (self.index - 1 + step) % #self.levels + 1, "title")
		end
	elseif action == "menu" then
		loadRoom(self, self.index, "title")
	elseif action == "retry" or (mode == "dead" and enter and self.age >= 0.18) then
		start(self, self.index)
	elseif mode == "replay" then
		if action == "primary" or action == "skip" then
			setMode(self, if self.review then "dead" else "results")
		elseif action == "start" or action == "pause" then
			self.paused = not self.paused
		elseif action == "watch" or action == "speed" then
			self.slow = not self.slow
		elseif action == "left" or action == "right" or action == "previous" or action == "next" then
			local previous = action == "left" or action == "previous"
			if self.tape:jump(if previous then -1 else 1) then
				self.paused, self.turn, self.focus = false, nil, 0
			end
		end
	elseif mode == "dead" and action == "watch" then
		playBack(self)
	elseif mode == "results" then
		if action == "watch" then
			playBack(self)
		elseif enter and self.index < #self.levels then
			self.attempts = 0
			start(self, self.index + 1)
		elseif enter then
			loadRoom(self, 1, "title")
		end
	end
end

local function liveStep(self, dt, x, z, lookX, lookY, flow, actions, low)
	self.yaw = (self.yaw + lookX) % (math.pi * 2)
	self.pitch = math.clamp(self.pitch - lookY, -1.43, 1.43)
	local sine, cosine = math.sin(self.yaw), math.cos(self.yaw)
	local dir = { x = sine * math.cos(self.pitch), y = math.sin(self.pitch), z = -cosine * math.cos(self.pitch) }
	local sim = self.sim
	-- Execute presses in order. A quick strike followed by a grab can disarm
	-- and catch within one frame, even when the display stalls.
	for _, action in actions do
		if action == "jump" then
			sim:act("jump")
		elseif action == "primary" then
			self.pending = not sim:act(action, dir) and sim.recovery <= 0.105
		elseif action == "throw" or action == "grab" then
			if sim:act(action, dir) then self.pending = false end
		end
	end
	local intent = { x = x * cosine - z * sine, z = x * sine + z * cosine, flow = flow, low = low }
	self.pending = sim:advance(dt, intent, if self.pending then dir else nil)
	local events = sim:drainEvents()
	self.tape:record(sim, self.yaw, self.pitch, dt, events)
	if sim.phase == "won" then
		self.best[self.index] = math.min(self.best[self.index] or math.huge, sim.worldTime)
		setMode(self, "clear")
	elseif sim.phase == "dead" then
		setMode(self, "dead")
	end
	return sim, events
end

function Director:step(dt, simulationDt, x, z, lookX, lookY, flow, actions, low)
	self.age += dt
	for _, action in actions do
		if self.mode ~= "play" or action == "menu" or action == "retry" then
			local previous = self.mode
			navigate(self, action)
			if previous ~= self.mode or self.age == 0 then
				-- A navigation press must never also trigger the first attack.
				if self.mode == "replay" then return playbackStep(self, 0) end
				local events = self.sim:drainEvents()
				if self.mode == "play" then self.tape:record(self.sim, self.yaw, self.pitch, 0, events) end
				if previous == "replay" and (self.mode == "results" or self.mode == "dead") then
					table.insert(events, { kind = "reset" })
				end
				return self.sim, events
			end
		end
	end
	if self.mode == "play" then
		return liveStep(self, simulationDt, x, z, lookX, lookY, flow, actions, low)
	end
	if self.mode == "clear" and self.age > 0.42 then playBack(self) end
	if self.mode == "replay" then
		return playbackStep(self, dt)
	end
	return self.sim, self.sim:drainEvents()
end

return Director
