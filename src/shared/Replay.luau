-- Record world time, keeping actions and shortening the time spent planning a turn.
-- A circular buffer caps memory even if a player never leaves the room.
local Handling = if script then require(script.Parent:WaitForChild("Handling")) else require("./Handling")
local Holster = if script then require(script.Parent:WaitForChild("Holster")) else require("./Holster")
local Lens = if script then require(script.Parent:WaitForChild("Lens")) else require("./Lens")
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
			actor.aimPitch, actor.motion, actor.shuffle = a.aimPitch, a.motion, a.shuffle
			actor.shell, actor.armor, actor.enraged = a.shell, a.armor, a.enraged
			actor.cantor, actor.ringTime, actor.ringSide = a.cantor, a.ringTime, a.ringSide
		elseif kind == "shots" then
			actor.hostile, actor.dx, actor.dy, actor.dz = a.hostile, a.dx, a.dy, a.dz
			actor.ox, actor.oy, actor.oz, actor.returned = a.ox, a.oy, a.oz, a.returned
			actor.gun, actor.banked, actor.frame = a.gun, a.banked, a.frame
			actor.zenith, actor.corona = a.zenith, a.corona
			actor.series,actor.beat,actor.carbon=a.series,a.beat,a.carbon
			actor.overprint, actor.line, actor.chorus = a.overprint, a.line, a.chorus
			actor.counter, actor.evaded = a.counter, a.evaded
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
	local turn = if prev then math.sqrt(angleDelta(prev.yaw, yaw)^2 + (prev.pitch - pitch)^2) else 0
	local draw=sim.handDraw or sim.draw
	local handling=sim.handPose or sim.handling
	local wind=sim.handWind or sim.winding
	local winding = prev and prev.winding ~= wind
	local settled = prev and ((sim.crouch ~= prev.crouch and (sim.crouch == 0 or sim.crouch == 1))
		or (prev.vy > 0 and sim.vy == 0))
	local reload = Holster.pose(sim)
	-- The glove may still be returning when the next charge begins.
	-- The sound follows the new dial from the moment it starts.
	local cycle=if sim.recall and sim.ammo==0 then (sim.refill-(sim.handRemainder or 0))/sim.refillLength else nil
	local interval = 1/60 - 1e-6
	local follow = 0
	if prev and prev.handling and handling and elapsed < interval and elapsed + self.idle >= interval
		and Handling.moving(handling,prev.handling) then
		-- A moving grip is visible with the room at rest. Bound the gap
		-- before a fresh turn so planning time stays out of playback.
		follow = math.min(1/30,elapsed + self.idle)
	end
	if prev and not settled and not winding and follow==0 and prev.draw == draw and prev.reload == reload
		and prev.zoom == sim.zoom and prev.item == sim.item and #events == 0 and elapsed < interval and turn < 0.105 then return end

	-- Give a fast turn enough screen time even when the player was running.
	-- This changes only playback, never the original aim or the scored time.
	local pause = if #events > 0 then math.min(self.idle, 0.085) else 0
	local duration = math.max(elapsed + pause, turn / 8, follow, if prev and (winding or prev.zoom ~= sim.zoom or prev.reload ~= reload or prev.draw ~= draw) then dt else 0)
	local cut = false
	for _, e in events do
		if e.kind == "fold" then cut = true end
	end
	self.idle = 0
	local slot = nextSlot(self.tail)
	if self.frames[slot] then self.head = nextSlot(self.head) end
	self.tail = slot
	self.frames[slot] = {
		t = if prev then prev.t + math.max(duration, 0.001) else 0,
		x = sim.x, z = sim.z, renderX = sim.x, renderZ = sim.z, speed = sim.speed, vx = sim.vx, vz = sim.vz,
		eye = sim.eye, renderEye = sim.eye, slide = sim.slide,
		handling = if handling then Handling.capture(handling) else nil,
		feet = sim.feet, vy = sim.vy, airborne = sim.airborne, crouch = sim.crouch,
		yaw = yaw, pitch = pitch, worldTime = sim.worldTime, clock = sim.clock,
		phase = sim.phase, weapon = sim.weapon, ammo = sim.ammo, wave = sim.wave, kills = sim.kills,
		overprint = sim.overprint, corona = sim.corona, bestFan = sim.bestFan, constellation = sim.constellation,
		counterReady = sim.counterReady, zoom = sim.zoom, handFocus = sim.handFocus, item = sim.item, reload = reload, cycle=cycle,
		solar = sim.solar, draw = draw, stowed = sim.stowed, exchange = sim.exchange, paired = sim.partner~=nil,
		zenith = sim.zenith, winding = wind,
		chord = sim.chord,
		signal=sim.signal, surges=if sim.surges and next(sim.surges) then table.clone(sim.surges) else nil,
		suns = if sim.suns and next(sim.suns) then table.clone(sim.suns) else nil,
		marks = if sim.marks then table.clone(sim.marks) else nil, charge = sim.charge, breaches = sim.breaches, duets = sim.duets,
		arrivals = sim.arrivals, waveDelay = sim.waveDelay,
		passLeft = sim.passLeft, passWave = sim.passWave, papers = sim.papers, drafts = sim.drafts,
		exitTime = sim.exitTime, gateShot = sim.gateShot, sealed = sim.sealed, anchor = sim.anchor, cut = cut,
		imprint=sim.imprint,copyPairs=sim.copyPairs,
		enemies = copyActors(sim.enemies, nil, "enemies"), shots = copyActors(sim.shots, nil, "shots"),
		drops = copyActors(sim.drops, prev and prev.drops, "drops"),
		panes = table.clone(sim.panes), events = events,
	}
	self.duration = self.frames[slot].t - self.frames[self.head].t
	return slot
end

local function seek(self, time)
	self.time, self.slot, self.first = time, self.head, true
	local target = time + self.frames[self.head].t
	while self.slot ~= self.tail and self.frames[nextSlot(self.slot)].t <= target do
		self.slot = nextSlot(self.slot)
	end
end

-- Index the retained section only. A three-way hit from a single spread
-- gets one stop on the timeline, even if it crosses a recording boundary.
local marked = { signal=true, chime = true, dodge = true, kill = true, clash = true, ["return"] = true, dead = true, fold = true, bank = true, shell = true }

-- Index the flight that made the contact. A Prism fan shares its first
-- flight id, independent of arrival order or nearby timeline diamonds.
-- A stationary turn or a swap adds screen time without advancing
-- the fall. Wait for the recorded room clock to cover the landing.
-- Cap the wait on a long pause or a tape that ends in midair.
local function endOfHit(self,slot,time,event)
	if event.line or (event.y and event.y<1.85) then return math.min(time+.50,self.duration) end
	local target=self.frames[slot].worldTime+.8
	local zero=self.frames[self.head].t
	local limit=math.min(time+1.36,self.duration)
	while slot~=self.tail do
		slot=nextSlot(slot)
		local sample=self.frames[slot]
		if sample.t-zero>=limit then break end
		if sample.worldTime>=target then return sample.t-zero end
	end
	return limit
end

local function highlight(self, paths, event, time, slot, opening)
	-- Keep the automatic selection on finishing shots. The individual
	-- crossings can be reached with Prev and Next in the same viewer.
	if event.kind=="clash" and event.incomingX then
		local prev=self.takes[#self.takes]
		if prev and prev.clash and time-prev.impact<.115 then
			table.insert(prev.marks,{time=time,kind="clash"})
			return
		end
		local take={clash=event,index=#self.takes+1,start=math.max(0,time-.179),impact=time,
			finish=math.min(time+.48,self.duration),marks={{time=time,kind="clash"}},hits={},rank=9}
		table.insert(self.takes,take)
		if not self.feature then self.feature=take end
		return
	end
	if event.kind ~= "kill" or not event.pose or not event.shotId then return end
	local id = event.pair or event.series or event.fan or event.shotId
	local take = paths[id]
	if not take then
		take = { start = math.max(0, (opening or time) - 0.23), impact=time, hits = {}, marks = {} }
		paths[id] = take
		take.index = #self.takes + 1
		take.counter = event.counter
		table.insert(self.takes, take)
	end
	if event.gun == "sunburst" then take.sunburst=true end
	if event.duet then take.duet=true end
	if event.breach then take.breaches=(take.breaches or 0)+1 end
	if event.series and take.hits[1] and take.hits[1].shotId~=event.shotId then take.series=true end
	if event.fan and take.hits[1] and take.hits[1].shotId~=event.shotId then
		take.fan, take.corona = true, event.corona
	end
	table.insert(take.hits, event)
	table.insert(take.marks, {time = time, kind = event.kind, line = event.line, crossfire = event.crossfire, counter = event.counter, fan = event.fan, breach = event.breach, duet=event.duet})
	take.finish = endOfHit(self,slot,time,event)
	take.rank = #take.hits * 10 + (if take.duet then 8 elseif take.breaches then 7 elseif event.counter then 6 elseif take.fan or take.series then 5 elseif event.banked then 4 elseif event.returned then 3
		elseif event.line then 2 elseif event.crossfire then 1 else 0)
	if not self.feature or take.rank >= self.feature.rank then self.feature = take end
end

function Replay:highlight(take)
	local selected = take or self.feature
	if not selected then return false end
	self.selected = nil
	seek(self, selected.start)
	return true
end

function Replay:begin(window)
	self.startTime = if window then math.max(0, self.duration - window) else 0
	self.marks, self.takes, self.selected, self.feature = {}, {}, nil, nil
	local paths,openings = {},{}
	local slot, zero = self.head, self.frames[self.head].t
	while true do
		local frame = self.frames[slot]
		local time = frame.t - zero
		if time >= self.startTime then
			for _, event in frame.events do
				if event.kind=="fire" and event.beat==1 then openings[event.series]=time end
				if not marked[event.kind] and not event.breach then continue end
				if not window then highlight(self, paths, event, time, slot,openings[event.series]) end
				local prior = self.marks[#self.marks]
				if not prior or time - prior.time > 0.115 then
					table.insert(self.marks, {time = time, kind = event.kind, crossfire = event.crossfire, line = event.line, counter = event.counter, fan = event.fan, breach = event.breach, duet=event.duet})
				elseif event.kind == "dead" then
					prior.time, prior.kind, prior.crossfire = time, event.kind, nil
				else
					if event.fan then prior.fan = event.fan end
					if event.breach then prior.breach=true end
					if event.duet then prior.duet=true end
					if event.line then prior.line = event.line end
					if event.counter or event.kind == "dodge" then prior.counter = true end
				end
			end
		end
		if slot == self.tail then break end
		slot = nextSlot(slot)
	end
	seek(self, self.startTime)
end

-- A short lead-in makes the cause of the impact visible. Repeated presses
-- can step through the list before the first lead-in has finished.
function Replay:jump(direction)
	local n = #self.marks
	if n == 0 then return false end
	local index = self.selected
	if not index or self.time > self.marks[index].time + 0.12 then
		index = 0
		for i, mark in self.marks do
			if mark.time > self.time + 1e-6 then break end
			index = i
		end
		if direction < 0 and (index == 0 or self.time - self.marks[index].time > 0.12) then index += 1 end
	end
	index = (index - 1 + direction) % n + 1
	self.selected = index
	seek(self, math.max(self.startTime, self.marks[index].time - 0.34))
	return true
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
			if b.banked and not a.banked then
				-- Follow the incoming segment to the contact point before
				-- changing direction on the frame that contains the flash.
				actor.x, actor.y, actor.z = interpolate(a.x, b.ox, t), interpolate(a.y, b.oy, t), interpolate(a.z, b.oz, t)
				actors[id] = actor
				continue
			end
			for _, key in keys do
				-- A release or hit takes effect on the event's frame.
				if (key == "windup" and b[key] < a[key]) or (key == "shuffle" and b[key] == 0) or
					((key == "recoil" or key == "stagger") and b[key] > a[key]) then continue end
				actor[key] = interpolate(a[key], b[key], t)
			end
			if a.yaw then actor.yaw = a.yaw + angleDelta(a.yaw, b.yaw) * t end
		end
		actors[id] = actor
	end
	return actors
end

-- Both shots may be absent from the next sample. Follow each to its
-- recorded point of contact during that last interval. A piercing shot
-- still has a next pose and must continue through the crossing.
local function approach(shots,after,id,x,y,z,u)
	if after.shots[id] then return end
	local shot=shots[id]
	if not shot then
		-- A point-blank crossing can fit inside a single render step.
		for _,e in after.events do
			if e.kind=="fire" and e.id==id then
				shot=table.clone(e)
				shot.ox,shot.oy,shot.oz=e.x,e.y,e.z
				shots[id]=shot
				break
			end
		end
	end
	if shot then
		shot.x=interpolate(shot.x,x,u)
		shot.y=interpolate(shot.y,y,u)
		shot.z=interpolate(shot.z,z,u)
	end
end

-- On a cut, reconstruct visible debris silently. Use room seconds here,
-- since time spent turning the camera doesn't age a suspended fragment.
local function recentBreaks(self, floorTime, includeHead)
	local recent = {}
	if self.slot == self.head and not includeHead then return recent end
	local now, slot = floorTime or self.frames[self.slot].worldTime, self.slot
	while slot ~= self.head do
		local prior = (slot - 2) % CAPACITY + 1
		if now - self.frames[prior].worldTime > 5 then break end
		slot = prior
	end
	while true do
		for _, event in self.frames[slot].events do
			local lifetime = if event.kind == "kill" then 2.2 elseif event.kind == "glass" then 1.18
				elseif event.kind=="shell" or event.breach then .72 elseif event.kind == "shed" then 1.38 elseif event.kind == "chime" then .85
				elseif event.kind == "impact" and event.surface == "room" then 5
				elseif event.kind=="signal" or event.kind=="catch" then .29
				elseif event.kind == "clash" then .57
				elseif event.kind == "armor" or event.kind == "bank" or event.kind == "shell" then .29 else 0
			if lifetime > 0 and event.time and now - event.time < lifetime then table.insert(recent, event) end
		end
		if slot == self.slot then return recent end
		slot = nextSlot(slot)
	end
end

-- Look for the first visible opening of the fracture. A player can hold
-- the world completely still during the interval between two recordings.
-- Search by room seconds but never drift far into a different action.
function Replay:opening(take, mark)
	local contact=mark or take.impact
	local limit=math.min(take.finish,contact+(if take.clash then .11 else .28))
	local zero=self.frames[self.head].t
	local slot=self.head
	while slot~=self.tail and self.frames[slot].t-zero<contact-1e-7 do slot=nextSlot(slot) end
	local goal=self.frames[slot].worldTime+(if take.clash then .038 else .095)
	while slot~=self.tail do
		local a=self.frames[slot]
		slot=nextSlot(slot)
		local b=self.frames[slot]
		if b.worldTime>=goal then
			local u=(goal-a.worldTime)/math.max(1e-9,b.worldTime-a.worldTime)
			return math.clamp(a.t-zero+(b.t-a.t)*u,contact,limit)
		end
		if b.t-zero>=limit then break end
	end
	return limit
end

-- A full replay may contain multiple simultaneous contacts from the same
-- take. Prefer the closest one to the playhead, breaking ties by rank.
function Replay:nearest()
	local winner,gap,contact=nil,math.huge,nil
	for _,take in self.takes do
		for _,mark in take.marks do
			local d=math.abs(mark.time-self.time)
			if d<gap or (d==gap and winner and take.rank>winner.rank) then
				winner,gap,contact=take,d,mark.time
			end
		end
	end
	return winner,contact
end

-- Seeking a still is silent in both directions. Rebuild from the events
-- that had already happened, including a hit on the oldest retained frame.
-- The first resumed sample then emits only what follows this moment.
function Replay:still(time)
	self.selected=nil
	seek(self,math.clamp(time,0,self.duration))
	self.first=false
	local frame=self:sample(0)
	return frame,{{kind="reset",still=true,debris=recentBreaks(self,frame.worldTime,true)}}
end

-- Both the initial release and the secondary lift are append-only,
-- immutable maps. A long display frame can span either or both.
local function atTime(a,b,time)
	if a==b or not b then return a end
	local entered
	for id,motion in b do
		if not a[id] and motion.time<=time then
			entered=entered or table.clone(a)
			entered[id]=motion
		end
	end
	return if entered then table.freeze(entered) else a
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
			table.insert(events, { kind = "reset", debris = recentBreaks(self) })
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
	local t = math.clamp((target - a.t) / (b.t - a.t), 0, 1)
	local frame = table.clone(a)
	local playerT = if b.cut then 0 else t
	frame.renderX = interpolate(a.x, b.x, playerT)
	frame.renderZ = interpolate(a.z, b.z, playerT)
	frame.renderEye = interpolate(a.eye, b.eye, playerT)
	frame.feet = interpolate(a.feet, b.feet, playerT)
	frame.vy = interpolate(a.vy, b.vy, t)
	frame.slide = interpolate(a.slide, b.slide, t)
	if a.handling and b.handling then
		frame.handling=Handling.blend(a.handling,b.handling,playerT)
	end
	-- Never animate through a whole empty cycle on a new shot, a
	-- handoff or the last frame of a cancelled reach.
	if a.reload>0 and a.item==b.item and not (a.ammo>0 and b.ammo==0) then
		local wrap=a.cycle and b.reload-a.reload>.5
		local goal=if wrap then b.reload-1 elseif b.reload==0 and a.reload>.52 then 1 else b.reload
		local value=interpolate(a.reload,goal,t)
		frame.reload=if wrap then value%1 else value
		if a.cycle then frame.cycle=interpolate(a.cycle,b.cycle or b.reload,t) end
	end
	if a.winding and b.winding and b.winding<=a.winding then frame.winding=interpolate(a.winding,b.winding,t) end
	if a.draw and b.draw and b.draw <= a.draw then frame.draw = interpolate(a.draw,b.draw,t) end
	frame.zoom = interpolate(a.zoom or 0, b.zoom or 0, t)
	if a.handFocus or b.handFocus then frame.handFocus=interpolate(Lens.focus(a),Lens.focus(b),t) end
	frame.vx, frame.vz = interpolate(a.vx, b.vx, t), interpolate(a.vz, b.vz, t)
	frame.speed = interpolate(a.speed, b.speed, t)
	frame.worldTime = interpolate(a.worldTime, b.worldTime, t)
	-- At low capture rates an impulse can fall between two samples.
	-- Expose only the releases whose own timestamp has passed.
	frame.papers=atTime(a.papers,b.papers,frame.worldTime)
	frame.drafts=atTime(a.drafts,b.drafts,frame.worldTime)
	if a.waveDelay then frame.waveDelay = interpolate(a.waveDelay, b.waveDelay or 0, t) end
	frame.yaw = a.yaw + angleDelta(a.yaw, b.yaw) * t
	frame.pitch = interpolate(a.pitch, b.pitch, t)
	frame.enemies = interpolateActors(a.enemies, b.enemies, t,
		{ "x", "z", "stride", "windup", "stagger", "recoil", "aimPitch", "motion", "shuffle" })
	frame.shots = interpolateActors(a.shots, b.shots, t, { "x", "y", "z" })
	if t>0 then
		for _,e in b.events do
			if e.kind=="clash" and e.ax then
				approach(frame.shots,b,e.id,e.bx,e.by,e.bz,t)
				approach(frame.shots,b,e.shotId,e.ax,e.ay,e.az,t)
			end
		end
	end
	frame.drops = interpolateActors(a.drops, b.drops, t, { "x", "y", "z", "spin" })
	return frame, events, false
end

-- Walk backwards through the existing ring, including across a wrap.
-- Incoming frames are visual only. No past inputs, rewards or sounds fire.
function Replay:reverse(point, u, fresh, bias)
	local events = {}
	local first, last = point.frame, self.frames[self.tail]
	if fresh then
		self.slot, self.first = self.tail, false
		table.insert(events, {kind="reset", reverse=true, lead=last.worldTime-first.worldTime,
			debris=recentBreaks(self,first.worldTime)})
	end
	-- A player can turn for minutes between two room ticks. Weight
	-- the scrub toward room time in that case. Keep a little screen
	-- time so bursts and swaps inside a frozen interval still read.
	local function cursor(frame)
		return if bias then frame.worldTime + (frame.t-first.t)*bias else frame.t
	end
	local target = cursor(last) - u*(cursor(last)-cursor(first))
	while self.slot~=point.slot and cursor(self.frames[self.slot])>target do
		self.slot = (self.slot - 2) % CAPACITY + 1
	end
	local a = self.frames[self.slot]
	local absolute = a.t
	if self.slot~=self.tail then
		local b = self.frames[nextSlot(self.slot)]
		local alpha = math.clamp((target-cursor(a))/(cursor(b)-cursor(a)),0,1)
		absolute += (b.t-a.t)*alpha
	end
	self.time = math.max(0, absolute - self.frames[self.head].t)
	local frame = self:sample(0)
	if frame == self.frames[self.tail] then frame = table.clone(frame) end
	return frame, events
end

-- Remove the lost future, including its indexed shots. A later replay
-- sees one continuous take and no extra reset at the branch point.
function Replay:branch(slot)
	while self.tail ~= slot do
		self.frames[self.tail] = nil
		self.tail = (self.tail - 2) % CAPACITY + 1
	end
	self.duration = self.frames[slot].t - self.frames[self.head].t
	self.idle, self.time, self.startTime = 0, self.duration, 0
	self.slot, self.first = slot, false
	self.marks, self.takes, self.selected, self.feature = nil, nil, nil, nil
	return {{kind="reset", resume=true, debris=recentBreaks(self)}}
end

return Replay
