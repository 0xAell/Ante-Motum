-- Owns the transition between a live take, its playback and the next room.
local Director = {}
Director.__index = Director

local function setMode(self, mode)
	self.mode, self.age = mode, 0
end

local function loadRoom(self, index, mode)
	self.index = index
	self.level = self.levels[index]
	self.sim = self.combat.new(self.level)
	self.tape = self.replay.new()
	self.yaw, self.pitch = self.level.spawn.yaw, 0
	self.pending = 0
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
		self.pending = 0
		setMode(self, "play")
	else
		loadRoom(self, index, "play")
	end
	self.attempts += 1
end

local function playBack(self)
	self.tape:begin()
	setMode(self, "replay")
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
	elseif mode == "replay" and enter then
		setMode(self, "results")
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

local function liveStep(self, dt, x, z, lookX, lookY, flow, actions)
	self.yaw = (self.yaw + lookX) % (math.pi * 2)
	self.pitch = math.clamp(self.pitch - lookY, -1.43, 1.43)
	local sine, cosine = math.sin(self.yaw), math.cos(self.yaw)
	local dir = { x = sine * math.cos(self.pitch), y = math.sin(self.pitch), z = -cosine * math.cos(self.pitch) }
	local sim = self.sim
	-- Carry an early press across the final few frames of an attack's recovery.
	for _, action in actions do
		if action == "primary" then
			self.pending = 0.105
		elseif action == "throw" or action == "grab" then
			if sim:act(action, dir) then self.pending = 0 end
		end
	end
	if self.pending > 0 then
		self.pending = if sim:act("primary", dir) then 0 else self.pending - dt
	end
	sim:advance(dt, { x = x * cosine - z * sine, z = x * sine + z * cosine, flow = flow })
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

function Director:step(dt, simulationDt, x, z, lookX, lookY, flow, actions)
	self.age += dt
	for _, action in actions do
		if self.mode ~= "play" or action == "menu" or action == "retry" then
			local previous = self.mode
			navigate(self, action)
			if previous ~= self.mode or self.age == 0 then
				-- A navigation press must never also trigger the first attack.
				if self.mode == "replay" then return self.tape:sample(0) end
				local events = self.sim:drainEvents()
				if self.mode == "play" then self.tape:record(self.sim, self.yaw, self.pitch, 0, events) end
				if previous == "replay" and self.mode == "results" then table.insert(events, { kind = "reset" }) end
				return self.sim, events
			end
		end
	end
	if self.mode == "play" then
		return liveStep(self, simulationDt, x, z, lookX, lookY, flow, actions)
	end
	if self.mode == "clear" and self.age > 0.42 then playBack(self) end
	if self.mode == "replay" then
		local frame, events, done = self.tape:sample(dt)
		if done then setMode(self, "results") end
		return frame, events
	end
	return self.sim, self.sim:drainEvents()
end

return Director
