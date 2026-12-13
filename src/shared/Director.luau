-- Owns the transition between a live take, its playback and the next room.
local Director = {}
Director.__index = Director

local function setMode(self, mode)
	self.mode, self.age = mode, 0
	self.review, self.focus, self.turn = false, 0, nil
	self.feature = nil
	self.paused, self.slow, self.playbackDelta = false, false, 0
end

-- Roll once per room. The same offer survives retry and the same input
-- tape can be reviewed indefinitely without touching the collection.
local function outfit(self)
	local vault = self.vault
	if not vault or not self.level.volley then return end
	local level = table.clone(self.level)
	local shift = self.shift
	level.item, level.partner = vault:current(), vault:second()
	level.offers = vault:offers(level, self.index, shift and shift.ticket.seed)
	level.curator = shift and shift.number % self.night.chapter == 0
	self.level = level
end

function Director:attachVault(vault)
	self.vault = vault
	outfit(self)
	self.sim = self.combat.new(self.level)
end

function Director:applyItem()
	if self.level.volley and not self.trial then
		self.level.item, self.level.partner = self.vault:current(), self.vault:second()
		if self.mode == "play" or self.mode == "title" then
			self.sim:equip(self.level.item, self.mode == "title" or self.sim.shotsFired == 0, self.level.partner)
		end
	end
end

local function loadRoom(self, index, mode, level)
	self.index = index
	if self.trial then
		self.level = table.clone(self.practice[index])
		self.level.item, self.level.offers = self.trial, nil
		local other=self.vault:current()
		if other.frame==self.trial.frame then other=self.vault:second() end
		self.level.partner=other
	else
		self.level = level or (if self.classic then self.levels[index] else self.practice[index])
		outfit(self)
	end
	self.sim = self.combat.new(self.level)
	self.tape = self.replay.new()
	self.yaw, self.pitch = self.level.spawn.yaw, 0
	self.pending = false
	setMode(self, mode)
end

-- An overlay can be opened over a live take. It consumes the whole frame
-- even if the last input closes it, so a menu click cannot also shoot.
local function inventory(self, actions)
	local v = self.vault
	if self.trial then
		local finish = self.mode == "results" and (table.find(actions,"start") or table.find(actions,"primary"))
		if not finish and not table.find(actions,"vault") and not table.find(actions,"menu") then return false end
		v.open, v.cursor = true, self.trial.id
		self.trial, self.attempts, self.priorAttempts = nil, self.priorAttempts, nil
		loadRoom(self, self.index, "title")
		return true
	end
	if not v or self.codeInput or self.mode == "replay" or self.mode == "turn" or self.mode == "clear" then return false end
	if not v.open then
		if not table.find(actions, "vault") then return false end
		if self.mode == "results" and self.sim.paid then v:inspectPrize("vault") end
		v.open, self.inspectStep = true, 0
		self.pending = false
		return true
	end
	for _, action in actions do
		if action == "vault" or action == "menu" then
			v.open = false
			break
		elseif action == "rotate" or action == "retry" then
			self.inspectStep += 1
		elseif (action == "trial" or action == "watch") and self.mode == "title" and self.practice[self.index] then
			-- Trial copies are never equipped, rolled for rewards or saved.
			self.trial = v.item(v.cursor, math.max(1, v.marks[v.cursor] or 0))
			self.priorAttempts, self.attempts = self.attempts, 1
			v.open = false
			loadRoom(self, self.index, "play")
			break
		elseif action == "left" or action == "right" or action == "night" or action == "fold" then
			v:move(if action=="left" then -1 elseif action=="right" then 1 else 0,
				if action=="night" then -1 elseif action=="fold" then 1 else 0)
		elseif string.sub(action, 1, 5) == "slot:" then
			local slot = tonumber(string.sub(action, 6))
			if slot and slot % 1 == 0 and slot >= 0 and slot <= v.count then v.cursor = slot end
		elseif action=="3" or action=="pair" or action=="throw" then
			if v:pair(v.cursor) then self:applyItem() end
		elseif action == "track" or action == "grab" then
			v:track(v.cursor)
		elseif action == "start" or action == "load" or action == "equip" or action == "primary" then
			local changed=v.cursor~=v.selected
			if v:equip(v.cursor) then
				-- Confirming the saved order during a draw must leave the
				-- active grip, its stored pattern and a pending Duet intact.
				if changed or self.mode~="play" then self:applyItem() end
				v.open = false
				break
			end
		end
	end
	return true
end

function Director.new(levels, combat, replay, night, seed)
	local self = setmetatable({
		levels = levels, combat = combat, replay = replay, best = {}, attempts = 0,
		night = night, seed = seed or 1, classic = not night, practice = {}, otherBest = {},
	}, Director)
	if night then
		for i, level in levels do self.practice[i] = night.practice(level, i) end
	end
	loadRoom(self, 1, "title")
	return self
end

local function nextPage(self)
	local shift = self.shift
	if shift.done then shift:advance() else shift:resetRoom() end
	self.attempts = 1
	loadRoom(self, shift.ticket.index, "play", shift:build(self.levels))
end

local function start(self, index)
	if self.shift then self.shift:resetRoom() end
	if index == self.index then
		if self.vault and self.level.volley and not self.trial then
			self.level.item,self.level.partner=self.vault:current(),self.vault:second()
		end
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

local function bestShot(self, take)
	if not self.tape:highlight(take) then return end
	setMode(self, "replay")
	self.feature, self.slow = take or self.tape.feature, true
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
	if self.feature then dt = math.min(dt, math.max(0, self.feature.finish - tape.time)) end
	self.playbackDelta = dt
	local frame, events, done = tape:sample(dt)
	if self.feature and tape.time >= self.feature.finish - 1e-7 then
		setMode(self, "results")
		return self.sim, {{kind = "reset"}}
	end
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
		if self.codeInput then
			if action == "menu" then
				self.codeInput = nil
			elseif action == "erase" or action == "grab" then
				self.codeInput, self.invalid = self.codeInput:sub(1, -2), false
			elseif action == "left" or action == "right" or action == "night" or action == "fold" then
				local delta = if action == "left" then -1 elseif action == "right" then 1 else 5
				self.digit = (self.digit + delta) % 10
			elseif action == "watch" or action == "load" then
				if self.codeInput == "" then
					self.codeInput, self.invalid = self.night.daily(os.time()), false
					return
				end
				local saved = self.night.load(self.codeInput)
				if not saved then
					self.invalid = true
					return
				end
				self.codeInput, self.shift, self.savedShift, self.bookmark = nil, saved, nil, self.index
				nextPage(self)
			elseif action == "start" or string.match(action, "^%d$") then
				if #self.codeInput < 10 then
					self.codeInput ..= if action == "start" then tostring(self.digit) else action
					self.invalid = false
				end
			end
		elseif action == "style" and self.night then
			self.classic = not self.classic
			self.best, self.otherBest = self.otherBest, self.best
			loadRoom(self, self.index, "title")
		elseif action == "watch" and self.night then
			self.codeInput, self.digit, self.invalid = "", 0, false
		elseif action == "night" and self.night then
			self.shift = self.savedShift or self.night.new(self.seed)
			self.savedShift, self.bookmark = nil, self.index
			nextPage(self)
		elseif enter then
			self.attempts = 0
			start(self, self.index)
		elseif action == "left" or action == "right" then
			local step = if action == "left" then -1 else 1
			loadRoom(self, (self.index - 1 + step) % #self.levels + 1, "title")
		end
	elseif action == "menu" then
		if self.shift then
			self.savedShift, self.shift = self.shift, nil
			loadRoom(self, self.bookmark, "title")
		else
			loadRoom(self, self.index, "title")
		end
	elseif self.shift and self.shift.done and action == "retry" then
		-- A completed page has already paid out. Never restart it for credit.
		return
	elseif action == "retry" or (mode == "dead" and enter and self.age >= 0.18) then
		start(self, self.index)
	elseif mode == "replay" then
		if action == "primary" or action == "skip" then
			setMode(self, if self.review then "dead" else "results")
		elseif action == "grab" or action == "highlight" then
			if self.feature then playBack(self) else bestShot(self) end
		elseif action == "start" or action == "pause" then
			self.paused = not self.paused
		elseif action == "watch" or action == "speed" then
			self.slow = not self.slow
		elseif action == "left" or action == "right" or action == "previous" or action == "next" then
			local previous = action == "left" or action == "previous"
			local step = if previous then -1 else 1
			if self.feature then
				local list = self.tape.takes
				bestShot(self, list[(self.feature.index - 1 + step) % #list + 1])
			elseif self.tape:jump(step) then
				self.paused, self.turn, self.focus = false, nil, 0
			end
		end
	elseif mode == "dead" and action == "watch" then
		playBack(self)
	elseif mode == "results" then
		if self.vault and self.sim.paid and (action == "drop1" or action == "drop2" or action == "throw") then
			self.vault:inspectPrize(action)
		elseif self.shift and (action == "left" or action == "right") then
			local step = if action == "left" then -1 else 1
			self.shift.choice = (self.shift.choice - 1 + step) % #self.shift.options + 1
		elseif action == "grab" or action == "highlight" then
			bestShot(self)
		elseif action == "watch" then
			playBack(self)
		elseif enter and self.shift then
			nextPage(self)
		elseif enter and self.index < #self.levels then
			self.attempts = 0
			start(self, self.index + 1)
		elseif enter then
			loadRoom(self, 1, "title")
		end
	end
end

local function liveStep(self, dt, x, z, lookX, lookY, flow, actions, low, held, responseDt)
	self.yaw = (self.yaw + lookX) % (math.pi * 2)
	self.pitch = math.clamp(self.pitch - lookY, -1.43, 1.43)
	local sine, cosine = math.sin(self.yaw), math.cos(self.yaw)
	local dir = { x = sine * math.cos(self.pitch), y = math.sin(self.pitch), z = -cosine * math.cos(self.pitch) }
	local sim = self.sim
	-- Execute presses in order. A quick strike followed by a grab can disarm
	-- and catch within one frame, even when the display stalls.
	for _, action in actions do
		if action=="3" or action=="switch" then
			if self.level.volley and sim:act("switch") then self.pending,held=false,false end
		elseif action == "noon" or (action == "2" and (sim.marks or sim.weapon ~= "noon")) or (action == "1" and not sim.marks and sim.weapon == "noon") then
			if self.level.volley and sim:act("noon") then self.pending, held = false, false end
		elseif action == "compose" then
			if sim:act("compose") then self.pending, held = false, false end
		elseif action == "fold" then
			sim:act("fold")
		elseif action == "jump" then
			sim:act("jump")
		elseif action == "primary" then
			if sim.marks then held = false end
			self.pending = not sim:act(action, dir) and sim.recovery <= 0.105
				and (not self.level.volley or sim:closing() or (sim.chord==3 and sim.weapon=="pulse")
					or (if sim.weapon=="noon" then sim.zenith or sim.solar else sim.ammo)>0)
		elseif action == "throw" or action == "grab" then
			local choice = if not self.level.volley then action elseif action == "grab" then "prism" else "bank"
			if sim:act(choice, dir) then self.pending = false end
		end
	end
	local intent = { x = x * cosine - z * sine, z = x * sine + z * cosine, flow = flow, low = low, aim = dir }
	self.pending = sim:advance(dt, intent, if self.pending then dir else nil, if held then dir else nil, responseDt)
	local events = sim:drainEvents()
	self.tape:record(sim, self.yaw, self.pitch, if self.level.volley then responseDt else dt, events)
	if self.shift then self.shift:record(events) end
	if sim.phase == "won" then
		if self.vault and sim.level.offers then self.vault:bank(sim) end
		if self.shift then
			self.shift:bank(sim)
			setMode(self, if self.shift.number % self.night.chapter == 0 then "clear" else "turn")
		else
			if not self.trial then
				self.best[self.index] = math.min(self.best[self.index] or math.huge, sim.worldTime)
			end
			setMode(self, "clear")
		end
	elseif sim.phase == "dead" then
		if self.shift then self.shift.losses += 1 end
		setMode(self, "dead")
	end
	return sim, events
end

function Director:step(dt, simulationDt, x, z, lookX, lookY, flow, actions, low, held, aim)
	if inventory(self, actions) then
		self.catalogueTime = (self.catalogueTime or 0) + dt
		if self.mode == "play" and self.trial then
			local events = self.sim:drainEvents()
			self.tape:record(self.sim, self.yaw, self.pitch, 0, events)
			return self.sim, events
		end
		return self.sim, {}
	end
	if self.vault and self.vault.age and self.mode ~= "replay" then self.vault.age += dt end
	self.sim.aiming = self.mode == "play" and self.level.volley and aim == true
	-- The same mouse, stick or touch movement covers the same distance
	-- near screen center as the lens narrows.
	local sensitivity = 1 / self.combat.magnification(self.sim)
	lookX, lookY = lookX * sensitivity, lookY * sensitivity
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
		return liveStep(self, simulationDt, x, z, lookX, lookY, flow, actions, low, held, dt)
	end
	if self.mode == "turn" and self.age >= 0.24 then
		nextPage(self)
		local events = self.sim:drainEvents()
		self.tape:record(self.sim, self.yaw, self.pitch, 0, events)
		return self.sim, events
	end
	if self.mode == "clear" and self.age > 0.42 then playBack(self) end
	if self.mode == "replay" then
		return playbackStep(self, dt)
	end
	return self.sim, self.sim:drainEvents()
end

return Director
