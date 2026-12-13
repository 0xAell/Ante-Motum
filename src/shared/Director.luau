-- Owns the transition between a live take, its playback and the next room.
local Retake = if script then require(script.Parent:WaitForChild("Retake")) else require("./Retake")
local Still = if script then require(script.Parent:WaitForChild("Still")) else require("./Still")
local Card = if script then require(script.Parent:WaitForChild("Timecard")) else require("./Timecard")
local Relief = if script then require(script.Parent:WaitForChild("Relief")) else require("./Relief")
local Director = {}
Director.__index = Director

local function setMode(self, mode)
	self.mode, self.age = mode, 0
	self.review, self.focus, self.turn = false, 0, nil
	self.feature, self.still, self.ramp = nil, nil, nil
	self.paused, self.slow, self.playbackDelta = false, false, 0
end

-- The clerk lends a card for the last floor. The real card only enters
-- Personnel once the player clocks out. An explicit pin always wins.
local function floorCard(self,level)
	if not self.shift then return nil end
	local pass=self.vault:pass()
	if not pass and level.floor==Card.length and level.night<=Card.length*Card.size then
		return {id=level.case.id,uses=1,loan=true}
	end
	return pass
end

-- Roll once per room. The same offer survives retry and the same input
-- tape can be reviewed indefinitely without touching the collection.
local function outfit(self)
	local vault = self.vault
	if not vault or not self.level.volley then return end
	local level = table.clone(self.level)
	local shift = self.shift
	level.item, level.partner = vault:current(), vault:second()
	level.pass = floorCard(self,level)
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
	if self.level.volley then
		self.level.item, self.level.partner = self.vault:current(), self.vault:second()
		-- A favorite takes effect on the next start. Opening the overlay
		-- or finishing a cloud load cannot replace a moving grip.
		if self.mode == "title" then
			self.sim:equip(self.level.item,true,self.level.partner)
		end
	end
end

local function record(self, dt, events)
	local slot = self.tape:record(self.sim, self.yaw, self.pitch, dt, events)
	Retake.capture(self, slot)
end

local function loadRoom(self, index, mode, level)
	self.index = index
	self.level = level or (if self.carbon then self.levels[index] else self.practice[index])
	if not level and self.carbon and self.night then
		self.level = table.clone(self.level)
		self.level.carbon = true
	end
	outfit(self)
	self.sim = self.combat.new(self.level)
	self.tape = self.replay.new()
	self.yaw, self.pitch = self.level.spawn.yaw, 0
	self.pending = false
	Retake.start(self)
	setMode(self, mode)
end

local function fileAction(self,v,action)
	local id=v.file
	if action=="vault" or action=="menu" then
		v.open,v.file=false,nil
	elseif action=="watch" or action=="cards" then
		v.file=nil
	elseif action=="left" or action=="fold" then
		v.file=(id-2)%Card.size+1
	elseif action=="right" or action=="night" then
		v.file=id%Card.size+1
	elseif action=="start" or action=="load" or action=="equip" or action=="primary" then
		if v:pin(if v.pinned==id then 0 else id) then v.open,v.file=false,nil end
	elseif (action=="retry" or action=="revisit") and self.mode=="title" and self.night and v.cards[id] then
		v.open,v.file=false,nil
		self.codeInput,self.digit,self.invalid=self.night.revisit(id),0,false
	else
		local number=tonumber(action:match("^file:([1-8])$") or action:match("^([1-8])$"))
		if number then v.file=number end
	end
end

-- An overlay can be opened over a live take. It consumes the whole frame
-- even if the last input closes it, so a menu click cannot also shoot.
local function inventory(self, actions)
	local v = self.vault
	if not v or self.codeInput or self.mode == "replay" or self.mode == "turn" or self.mode == "clear" or self.mode == "rewind" then return false end
	if not v.open then
		local receipt=self.mode=="results" and self.shift and v.receipt
		local openFile=receipt and (table.find(actions,"night") or table.find(actions,"cards"))
		if not openFile and not table.find(actions,"vault") then return false end
		v.file=if openFile then receipt.id else nil
		if self.mode=="results" and self.sim.paid then
			v:inspectPrize("vault")
		else
			v.cursor=v.selected
		end
		v.open, self.inspectStep = true, 0
		self.pending = false
		return true
	end
	for _, action in actions do
		if v.file then
			fileAction(self,v,action)
			if not v.open then break end
		elseif (action=="watch" or action=="cards") and self.night then
			v.file=if v.pinned~=0 then v.pinned elseif v.receipt then v.receipt.id
				elseif self.level.case then self.level.case.id else 1
		elseif action == "vault" or action == "menu" then
			v.open = false
			break
		elseif action == "rotate" or action == "retry" then
			self.inspectStep += 1
		elseif action=="left" or action=="right" or action=="night" or action=="fold" then
			v:move()
		elseif action=="slot:0" or action=="1" then
			v.cursor=0
		elseif action=="slot:2" or action=="2" then
			v.cursor=2
		elseif action == "start" or action == "load" or action == "equip" or action == "primary" then
			if v:equip(v.cursor) then
				self:applyItem()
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
		night = night, seed = seed or 1, carbon = not night, practice = {}, otherBest = {},
	}, Director)
	if night then
		for i, level in levels do self.practice[i] = night.practice(level, i) end
	end
	loadRoom(self, 1, "title")
	return self
end

-- Resolve the title and its action against the same progress. Only a
-- live shift can carry a choice, a conversation or the final departure.
function Director:destination()
	local shift = self.savedShift or self.shift
	if shift then
		local number = shift.number + (if shift.done then 1 else 0)
		local final = shift.visited ~= number and Relief.stop(number, shift.clears) == "outside"
		return math.ceil(number / Card.length), number, final
	end
	-- A zero-stamp card is still filed. Codes can leave gaps, so start
	-- at the first missing clerk, or the first Overtime floor after Ada.
	local cards = self.vault and self.vault.cards
	local chapter = 1
	while cards and chapter <= Card.size and cards[chapter] ~= nil do chapter += 1 end
	return chapter, (chapter - 1) * Card.length + 1, false
end

local function nextPage(self)
	local shift = self.shift
	if shift.done then shift:advance() else shift:resetRoom() end
	self.attempts = 1
	local stop=Relief.enter(shift)
	loadRoom(self, shift.ticket.index, if stop then "concourse" else "play", shift:build(self.levels))
end

local function start(self, index)
	if self.shift then self.shift:resetRoom() end
	if index == self.index then
		if self.vault and self.level.volley then
			self.level.item,self.level.partner=self.vault:current(),self.vault:second()
			self.level.pass=floorCard(self,self.level)
		end
		self.sim:reset()
		self.tape = self.replay.new()
		self.yaw, self.pitch = self.level.spawn.yaw, 0
		self.pending = false
		Retake.start(self)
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

function Director:adjustStill(turn, seconds)
	Still.adjust(self, turn, seconds)
end

local function freezeFrame(self,selected)
	local take,mark=selected or self.feature,nil
	if not take then
		if self.mode=="results" then take=self.tape.feature
		else take,mark=self.tape:nearest() end
	end
	if not take then return end
	-- Enter a new still directly. Going through highlight would seek to
	-- the lead-in first, only to seek a second time to the actual break.
	if selected or not self.feature then
		setMode(self,"replay")
		self.feature,self.slow=take,true
	end
	Still.select(self,take,mark)
end

-- A case should go from the last impact to the person's clock-out.
-- Index the complete tape once, then show a single short take. Keeping
-- the full index lets Replay and Next work just as they do in Practice.
local function clockOut(self)
	playBack(self)
	local best
	for _,take in self.tape.takes do
		if take.finish-take.start<=2.4 and (not best or take.rank>=best.rank) then best=take end
	end
	if best then
		bestShot(self,best)
		self.slow=false
		self.ramp=Still.ramp(best)
		return true
	end
	-- A short tape containing only the exit can play as it stands.
	if self.tape.duration>0 and self.tape.duration<=2.4 then return true end
	setMode(self,"results")
	return false
end

-- A failed attempt is opt-in. Keep the original view until the last fraction
-- of a second, then follow the actual source of the hit in slow motion.
local function playbackStep(self, dt)
	local tape = self.tape
	if self.paused and self.still then
		self.playbackDelta=0
		local time=self.still.pending
		if time then
			self.still.pending=nil
			local frame,events=tape:still(time)
			self.still.frame=frame
			return frame,events
		end
		if self.still.frame then return self.still.frame,{} end
		local frame,events=tape:sample(0)
		self.still.frame=frame
		return frame,events
	end
	local window = 0.62
	if self.paused then
		dt = 0
	elseif self.ramp then
		dt=Still.advance(self.ramp,tape.time,dt)
	elseif self.slow then
		-- Ease into the crossing. Normal speed and the rest of the
		-- slow replays keep their existing playback rates.
		if self.feature and self.feature.clash then
			local distance=math.abs(tape.time-self.feature.impact)
			local u=math.clamp((distance-.022)/.077,0,1)
			dt *= .055+.195*u*u*(3-2*u)
		else
			dt *= .25
		end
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
	if self.review and tape.duration - tape.time <= window and not (self.comfort and self.comfort.steady) then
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
			self.carbon = not self.carbon
			self.best, self.otherBest = self.otherBest, self.best
			loadRoom(self, self.index, "title")
		elseif action == "watch" and self.night then
			self.codeInput, self.digit, self.invalid = "", 0, false
		elseif action == "night" and self.night then
			local chapter = self:destination()
			self.shift = self.savedShift or (if chapter == 1 then self.night.new(self.seed)
				else self.night.load(self.night.daily(os.time(), chapter)))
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
		elseif (action=="fold" or action=="still") and self.tape.feature then
			freezeFrame(self)
		elseif action=="hide" and self.paused and self.still then
			self.still.clean=not self.still.clean
		elseif action == "grab" or action == "highlight" then
			if self.feature then playBack(self) else bestShot(self) end
		elseif action == "start" or action == "pause" then
			if self.paused then Still.resume(self)
			elseif self.feature then Still.pause(self)
			else self.paused=true end
		elseif action == "watch" or action == "speed" then
			self.ramp=nil
			self.slow = not self.slow
		elseif action == "left" or action == "right" or action == "previous" or action == "next" then
			local previous = action == "left" or action == "previous"
			local step = if previous then -1 else 1
			if self.feature then
				local list = self.tape.takes
				local nextTake=list[(self.feature.index - 1 + step) % #list + 1]
				if self.paused then freezeFrame(self,nextTake) else bestShot(self,nextTake) end
			elseif self.tape:jump(step) then
				self.paused, self.turn, self.focus = false, nil, 0
			end
		end
	elseif mode == "dead" and self.retake and (action == "retake" or action == "fold") then
		Retake.begin(self)
		setMode(self, "rewind")
	elseif mode == "dead" and action == "watch" then
		playBack(self)
	elseif mode == "results" then
		if (action=="fold" or action=="still") and self.tape.feature then
			freezeFrame(self)
		elseif self.vault and self.sim.paid and (action == "drop1" or action == "drop2" or action == "throw") then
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
	if Retake.hold(self, responseDt, x, z, flow, low, actions, held, dir) then
		local events = {}
		record(self, responseDt, events)
		return sim, events
	end
	-- Execute presses in order. A quick strike followed by a grab can disarm
	-- and catch within one frame, even when the display stalls.
	for _, action in actions do
		if (action=="1" or action=="2") and self.level.volley and sim.item and not sim.marks then
			local target=if action=="1" then 0 else 2
			local draw=if sim.item.frame~=target then "switch" elseif sim.weapon=="noon" then "noon" else nil
			if draw and sim:act(draw) then self.pending,held=false,false end
		elseif action=="3" or action=="switch" then
			if self.level.volley and sim:act("switch") then self.pending,held=false,false end
		elseif action == "noon" or (action=="2" and sim.marks) then
			if self.level.volley and sim:act("noon") then self.pending, held = false, false end
		elseif action == "compose" then
			if sim:act("compose") then self.pending, held = false, false end
		elseif action == "fold" then
			sim:act("fold",dir)
		elseif action == "jump" then
			sim:act("jump")
		elseif action == "primary" then
			if sim.phase=="exit" and sim:sendGate(dir) then
				self.pending,held=false,false
				break
			end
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
	if self.shift then self.shift:record(events) end
	record(self, if self.level.volley then responseDt else dt, events)
	if sim.phase == "exit" or sim.phase == "won" then self.history = nil end
	if sim.phase == "won" then
		if self.vault and sim.level.offers then self.vault:bank(sim) end
		if self.shift then
			self.shift:bank(sim)
			setMode(self, if self.shift.number % self.night.chapter == 0 then "clear" else "turn")
		else
			self.best[self.index] = math.min(self.best[self.index] or math.huge, sim.worldTime)
			setMode(self, "clear")
		end
	elseif sim.phase == "dead" then
		self.impactAngle = sim.fatal.yaw - self.yaw
		Retake.offer(self, x, z, flow, low)
		if self.shift then self.shift.losses += 1 end
		setMode(self, "dead")
	end
	return sim, events
end

function Director:step(dt, simulationDt, x, z, lookX, lookY, flow, actions, low, held, aim)
	-- The room is staged, but its initial events, history and time all
	-- wait for the crossing. Menu resume restores the clerk's last line.
	if self.mode=="concourse" then
		if table.find(actions,"menu") then
			navigate(self,"menu")
			return self.sim,self.sim:drainEvents()
		end
		local shift=self.shift
		if shift.concourse:step(dt,x,z,lookX,lookY,actions) then
			shift.visited,shift.concourse=shift.number,nil
			setMode(self,"play")
			local opening=self.sim:drainEvents()
			record(self,0,opening)
			return self.sim,opening
		end
		return self.sim,{}
	end
	if inventory(self, actions) then
		self.catalogueTime = (self.catalogueTime or 0) + dt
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
				if self.mode == "rewind" then return Retake.step(self) end
				if self.mode=="concourse" then return self.sim,{} end
				local events = self.sim:drainEvents()
				if self.mode == "play" then record(self, 0, events) end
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
	if self.mode == "rewind" then
		local frame, events = Retake.step(self)
		if self.waiting then setMode(self, "play") end
		return frame, events
	end
	if self.mode == "turn" and self.age >= 0.24 then
		nextPage(self)
		if self.shift.concourse then return self.sim,{} end
		local events = self.sim:drainEvents()
		record(self, 0, events)
		return self.sim, events
	end
	if self.mode == "clear" and self.age > 0.42 then
		if self.shift then
			if clockOut(self) then return playbackStep(self,0) end
			return self.sim,{{kind="reset"}}
		else
			playBack(self)
		end
	end
	if self.mode == "replay" then
		return playbackStep(self, dt)
	end
	return self.sim, self.sim:drainEvents()
end

return Director
