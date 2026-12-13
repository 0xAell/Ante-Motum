-- The client supplies world-space input. All simulation geometry is in studs.
local Lens = if script then require(script.Parent:WaitForChild("Lens")) else require("./Lens")
local Trace = if script then require(script.Parent:WaitForChild("Trace")) else require("./Trace")
local slab, solidAt, bodyAt = Trace.slab, Trace.solidAt, Trace.bodyAt
local firstEnemy, bypass, PRECISION_Y = Trace.firstEnemy, Trace.bypass, Trace.precisionY
local reflect, OFFSET = Trace.reflect, Trace.offset
local Handling = if script then require(script.Parent:WaitForChild("Handling")) else require("./Handling")
local Holster = if script then require(script.Parent:WaitForChild("Holster")) else require("./Holster")
local Combat = {}
Combat.clearView, Combat.bankPath = Trace.clearView, Trace.bankPath
Combat.alignment = Trace.alignment
Combat.magnification = Lens.magnification
Combat.fanRay = Lens.fanRay
Combat.rechargePose = Holster.pose
Combat.__index = Combat

Combat.incomingSpeed = 31
Combat.windupTime = { prism = 0.96, pistol = 0.68, fists = 0.48 }

local STEP = 1 / 120
local WIND = 144
local SPEED = 15
local EYES = 3.35
local LOW_EYES = 1.55
local HEADROOM = 0.42
local GRAVITY = 40
local APEX = 17^2 / (2 * GRAVITY)
local WALK_LOW = 6
local SLIDE = 0.45
local WAVE_LEAD = 0.45
local BODY = 0.93
local REACH = 3.5
local SPACING = 1.65
local GUN_FLOOR = 0.32
local OUTGOING_SPEED = 95
local PRISM_SPREAD = 0.21
local EPS = 1e-7
local INF = math.huge
-- Pattern timings are whole 120 Hz steps. An empty emitter refills on the
-- input clock, so taking the last shot can never strand a stationary player.
local patterns = {
	pulse = {ticks = 15, release = 16},
	prism = {ticks = 38, release = 24},
	bank = {ticks = 24, release = 20},
}

local function length(x: number, z: number): number
	return math.sqrt(x * x + z * z)
end

local function distance3(x: number, y: number, z: number): number
	return math.sqrt(x * x + y * y + z * z)
end

function Combat:lineCount(dir)
	local count = self:alignment(dir)
	return count
end

local function playerAt(self, shot, vx, vy, vz, fraction, from)
	local dx, dz = self.x - self.previousX, self.z - self.previousZ
	local eye, feet = self.eye - self.previousEye, self.feet - self.previousFeet
	return bodyAt(shot.x, shot.y, shot.z, vx - dx * fraction, vy, vz - dz * fraction,
		self.previousX + dx * from, self.previousZ + dz * from,
		BODY, self.previousEye + eye * from + HEADROOM, eye * fraction,
		self.previousFeet + feet * from + 0.15, feet * fraction)
end

-- Use the same circular footprint for standing on a block as for brushing
-- its corners. Touching only the side of a bench gives no support.
local function support(level, x, z, feet)
	local height, block = 0, nil
	if feet > 0 then
		for _, w in level.walls do
			if w.h <= height or w.h > feet + EPS then continue end
			local dx = math.max(0, math.abs(x - w.x) - w.w / 2)
			local dz = math.max(0, math.abs(z - w.z) - w.d / 2)
			if dx^2 + dz^2 < BODY^2 - EPS then height, block = w.h, w end
		end
	end
	return height, block
end

-- Clip one axis against the circular profile of each obstacle corner.
local function moveAxis(level, a, b, delta, radius, alongX, feet)
	if math.abs(delta) < EPS then return a end
	local bounds = level.bounds
	local low, high = bounds.minZ, bounds.maxZ
	if alongX then low, high = bounds.minX, bounds.maxX end
	local target = math.clamp(a + delta, low + radius, high - radius)
	for _, w in level.walls do
		if w.h <= feet + EPS then continue end
		local ca, cb, ha, hb = w.z, w.x, w.d / 2, w.w / 2
		if alongX then ca, cb, ha, hb = w.x, w.z, w.w / 2, w.d / 2 end
		local gap = math.max(0, math.abs(b - cb) - hb)
		if gap < radius then
			local reach = ha + math.sqrt(radius * radius - gap * gap)
			if delta > 0 and a <= ca - reach + EPS then
				target = math.min(target, ca - reach)
			elseif delta < 0 and a >= ca + reach - EPS then
				target = math.max(target, ca + reach)
			end
		end
	end
	return target
end

local function clipBody(a, b, target, body, horizontal)
	local ca, cb = body.z, body.x
	if horizontal then ca, cb = body.x, body.z end
	local gap = math.abs(b - cb)
	if gap >= SPACING then return target end
	local reach = math.sqrt(SPACING^2 - gap^2)
	if target > a and a <= ca - reach + EPS then return math.min(target, ca - reach) end
	if target < a and a >= ca + reach - EPS then return math.max(target, ca + reach) end
	return target
end

local function axisStep(self, actor, a, b, delta, horizontal, feet)
	local target = moveAxis(self.level, a, b, delta, BODY, horizontal, feet)
	if actor ~= self then target = clipBody(a, b, target, self, horizontal) end
	for _, other in self.enemies do
		if other ~= actor then target = clipBody(a, b, target, other, horizontal) end
	end
	return target
end

-- At a rounded corner, clipping X and Z independently can cancel both
-- components. Find the point of contact, keep the tangent part of the
-- remaining step and move the outward axis first to clear the corner.
local function move(self, actor, dx, dz)
	local x, z = actor.x, actor.z
	local level, r, feet = self.level, BODY, actor.feet or 0
	local distance2 = dx * dx + dz * dz
	if distance2 < EPS^2 then return x, z end
	for _, wall in level.walls do
		if wall.h <= feet + EPS then continue end
		local sx, sz = x - wall.x, z - wall.z
		local gx, gz = math.abs(sx) - wall.w / 2, math.abs(sz) - wall.d / 2
		if gx <= 0 or gz <= 0 or gx > r + math.abs(dx) or gz > r + math.abs(dz) then continue end
		gx, gz = math.sign(sx) * gx, math.sign(sz) * gz
		local dot = gx * dx + gz * dz
		if dot < 0 then
			local gap = gx * gx + gz * gz - r * r
			local disc = dot * dot - distance2 * gap
			if disc > 0 then
				local t = math.max(0, gap / (math.sqrt(disc) - dot))
				if t < 1 then
					local nx, nz = (gx + dx * t) / r, (gz + dz * t) / r
					local inward = (1 - t) * (nx * dx + nz * dz)
					dx, dz = dx - inward * nx, dz - inward * nz
				end
			end
		end
		if gx * dx < 0 and gz * dz > 0 then
			local nextZ = axisStep(self, actor, z, x, dz, false, feet)
			return axisStep(self, actor, x, nextZ, dx, true, feet), nextZ
		end
		break
	end
	local nextX = axisStep(self, actor, x, z, dx, true, feet)
	return nextX, axisStep(self, actor, z, nextX, dz, false, feet)
end

-- Navigation uses the same cover as collision. Corners form a small static graph.
local function clearPath(level, x: number, z: number, tx: number, tz: number): boolean
	local dx, dz = tx - x, tz - z
	local lengthSquared = dx * dx + dz * dz
	-- Touching a surface is valid. The swept body is a rounded rectangle
	-- around the block, so a player against a face or corner is still reachable.
	local r = BODY - 1e-5
	for _, w in level.walls do
		local hw, hd = w.w / 2, w.d / 2
		local lowX, highX, lowZ, highZ = w.x - hw, w.x + hw, w.z - hd, w.z + hd
		local a, b = slab(x, dx, lowX - r, highX + r)
		local c, d = slab(z, dz, lowZ - r, highZ + r)
		local enter, leave = math.max(0, a, c), math.min(1, b, d)
		if enter > leave then continue end
		local startX, startZ = x + dx * enter, z + dz * enter
		local endX, endZ = x + dx * leave, z + dz * leave
		-- A clear segment inside the expanded box can pass through only one corner.
		local cx = if startX < lowX then lowX else highX
		local cz = if startZ < lowZ then lowZ else highZ
		if math.abs(startX - w.x) <= hw or math.abs(startZ - w.z) <= hd then return false end
		if (startX - cx) * (endX - cx) <= 0 or (startZ - cz) * (endZ - cz) <= 0 then return false end
		local t = if lengthSquared == 0 then 0 else math.clamp(((cx - x) * dx + (cz - z) * dz) / lengthSquared, enter, leave)
		if (x + t * dx - cx)^2 + (z + t * dz - cz)^2 < r * r then return false end
	end
	return true
end

local function makeGraph(level)
	local nodes = {}
	local b = level.bounds
	for _, w in level.walls do
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				local x = w.x + sx * (w.w / 2 + BODY + 0.16)
				local z = w.z + sz * (w.d / 2 + BODY + 0.16)
				if x > b.minX + BODY and x < b.maxX - BODY and z > b.minZ + BODY and z < b.maxZ - BODY
					and clearPath(level, x, z, x, z) then
					table.insert(nodes, {x = x, z = z, links = {}})
				end
			end
		end
	end
	for i, a in nodes do
		for j = i + 1, #nodes do
			local dest = nodes[j]
			if clearPath(level, a.x, a.z, dest.x, dest.z) then
				local cost = length(dest.x - a.x, dest.z - a.z)
				a.links[j], dest.links[i] = cost, cost
			end
		end
	end
	return nodes
end

-- Return the next visible corner on the shortest available route.
type Point = { x: number, z: number }
function Combat:waypoint(e: Point, target: Point): (number, number)
	if clearPath(self.level, e.x, e.z, target.x, target.z) then return target.x, target.z end
	local costs, first, visited = {}, {}, {}
	for i, n in self.nodes do
		if clearPath(self.level, e.x, e.z, n.x, n.z) then
			costs[i], first[i] = length(n.x - e.x, n.z - e.z), i
		end
	end
	local best, result = INF, nil
	while true do
		local nearest, distance = nil, best
		for i, cost in costs do
			if not visited[i] and cost < distance then nearest, distance = i, cost end
		end
		if not nearest then break end
		visited[nearest] = true
		local n = self.nodes[nearest]
		local full = distance + length(n.x - target.x, n.z - target.z)
		if full < best and clearPath(self.level, n.x, n.z, target.x, target.z) then
			best, result = full, self.nodes[first[nearest]]
		end
		for i, step in n.links do
			if not visited[i] and distance + step < (costs[i] or INF) then
				costs[i], first[i] = distance + step, first[nearest]
			end
		end
	end
	if result then return result.x, result.z end
	return e.x, e.z
end

local function event(self, kind: string, x: number, y: number, z: number, details): ()
	local value = details or {}
	value.kind, value.x, value.y, value.z, value.time = kind, x, y, z, self.worldTime
	table.insert(self.events, value)
end

local function nextId(self)
	self.lastId += 1
	return self.lastId
end

-- Thin panes give way on contact. They never create invisible collision after breaking.
local function cutGlass(self, x, y, z, vx, vy, vz, radius, feet)
	for id, pane in self.panes do
		if feet and (feet >= pane.h or (radius==0 and y>pane.h)) then continue end
		local height = if feet then math.min(pane.h - 0.01, y) else y
		local halfW, halfD = pane.w / 2 + radius, pane.d / 2 + radius
		local a, b = slab(x, vx, pane.x - halfW, pane.x + halfW)
		local c, d = slab(z, vz, pane.z - halfD, pane.z + halfD)
		local bottom, top = slab(height, vy, 0, pane.h)
		local t = math.max(0, a, c, bottom)
		if t <= math.min(1, b, d, top) then
			self.panes[id] = nil
			if feet and self.handling then Handling.brace(self.handling,self.speed) end
			event(self, "glass", x + vx * t, height + vy * t, z + vz * t,
				{id=id,dx=vx,dz=vz,crossing=feet~=nil})
		end
	end
end

-- A runner meets a pane with the leading arm before the camera reaches
-- it. Sweep only along actual travel, and stop the reach at solid cover.
-- A sidestep, backpedal or high jump still uses the body alone.
local function crossPane(self,x,z)
	if not next(self.panes) then return end
	local y=self.eye-.45
	local dx,dz=x-self.x,z-self.z
	local h=self.handling
	if h and self.speed>6 then
		local forward=self.vx*h.sine-self.vz*h.cosine
		local reach=math.clamp((forward-6)/9,0,1)*1.78
		if reach>.55 then
			local vx,vz=self.vx*reach/self.speed,self.vz*reach/self.speed
			local wall=solidAt(self.level,x,y,z,vx,0,vz)
			local limit=math.min(1,wall-.0001)
			if limit>0 then cutGlass(self,x,y,z,vx*limit,0,vz*limit,0,self.feet) end
		end
	end
	cutGlass(self,self.x,y,self.z,dx,0,dz,.55,self.feet)
end

local function drop(self, x, y, z, gun, ammo, vx, vy, vz)
	local id = nextId(self)
	local d = {id = id, x = x, y = y, z = z, ammo = ammo, gun = gun,
		vx = vx or 0, vy = vy or 0, vz = vz or 0, spin = 0, moving = vx ~= nil}
	self.drops[id] = d
	return d
end

-- Mark the next entrances while the last figure is breaking up. Replace the
-- list only when a player enters a marked spot so replay can share old lists.
type Arrival = { x: number, z: number, gun: string?, ammo: number?, halo: boolean? }
local function planWave(level, px: number, pz: number, pending: {Arrival}, active): {Arrival}
	local planned: {Arrival} = pending
	local b = level.bounds
	for i, member in pending do
		local distance = length(px - member.x, pz - member.z)
		for _, e in active do
			if length(member.x - e.x, member.z - e.z) < SPACING + 0.25 then distance = 0 end
		end
		if distance >= 5.8 then continue end
		local best, alternate = distance, nil
		for _, x in { b.minX + 2, b.maxX - 2 } do
			for _, z in { b.minZ + 2, b.maxZ - 2 } do
				local clearance = length(px - x, pz - z)
				for j, other in planned do
					if j ~= i then clearance = math.min(clearance, length(other.x - x, other.z - z)) end
				end
				for _, e in active do clearance = math.min(clearance, length(e.x - x, e.z - z)) end
				if clearance > best and clearPath(level, x, z, x, z) then
					best, alternate = clearance, table.clone(member)
					alternate.x, alternate.z = x, z
				end
			end
		end
		if alternate then
			if planned == pending then planned = table.clone(pending) end
			planned[i] = alternate
		end
	end
	return planned
end

local function startWave(self): ()
	self.wave += 1
	local signals=self.level.signals
	if signals then
		local spot=signals[(self.wave-1)%#signals+1]
		self.signal={x=spot.x,z=spot.z,y=5.08,half=3.65,radius=.77,speed=38}
	end
	if self.item and self.item.frame == 4 then self.overprint = true end
	local members: {Arrival} = self.arrivals or self.level.waves[self.wave]
	self.waveDelay, self.arrivals = nil, nil
	for i, entry in members do
		local id = nextId(self)
		local curator = self.level.curator and i == 1 and self.wave == #self.level.waves
		local cantor = self.level.cantor == self.wave and i == 1 and not curator
		local gun = if curator then "prism" else entry.gun or "fists"
		local x, z = entry.x, entry.z
		self.enemies[id] = {id = id, x = x, z = z, gun = gun, halo = entry.halo,
			armor = if curator or cantor then 600 else nil, cantor = cantor,
			lane = if i % 2 == 1 then 1 else -1, shuffle = 0,
			yaw = math.atan2(self.x - x, z - self.z),
			stride = 0, motion = 0, windup = 0, stagger = 0, recoil = 0, aimPitch = 0,
			cooldown = 0.42 + (i - 1) * (if self.level.volley then 0.28 else 0.2),
			routeTimer = 0, ammo = entry.ammo or (if gun == "prism" then 2 elseif gun == "pistol" then 4 else 0)}
	end
	event(self, "wave", self.x, self.eye, self.z, {wave = self.wave})
end

function Combat.new(level)
	local self = setmetatable({level = level, nodes = makeGraph(level)}, Combat)
	self:reset()
	return self
end

-- A loadout change can never refill the current magazine or award a
-- wave-opening bonus twice. Already airborne rounds keep their own roll.
function Combat:equip(item, refill, second)
	if refill or (self.item and self.item.id)~=(item and item.id) then self.burst=nil end
	Holster.fit(self,item,second,refill)
end

function Combat:reset()
	self.x, self.z = self.level.spawn.x, self.level.spawn.z
	self.eye, self.previousEye, self.renderEye = EYES, EYES, EYES
	self.feet, self.previousFeet, self.vy, self.airborne = 0, 0, 0, false
	self.crouch, self.slide = 0, 0
	self.previousX, self.previousZ = self.x, self.z
	self.renderX, self.renderZ = self.x, self.z
	self.vx, self.vz, self.speed = 0, 0, 0
	self.clock, self.worldTime, self.accumulator, self.handRemainder = 0, 0, 0, 0
	self.pulse, self.pulseLength = 0, 0
	self.previousTime, self.renderTime, self.blend = 0, 0, 1
	self.phase, self.wave, self.kills = "play", 0, 0
	self.loss, self.fatal, self.exitTime = nil, nil, nil
	self.weapon, self.ammo, self.recovery = "fists", 0, 0
	local gear = self.level.gear
	self.charge, self.triptychs, self.marks = 0, 0, nil
	self.solar, self.draw, self.stowed, self.sunKills = 2, 0, nil, 0
	self.exchange,self.partner,self.handDraw=nil,nil,nil
	self.recall=nil
	self.switches,self.duets,self.leadFrame=0,0,nil
	self.zenith, self.winding, self.handWind, self.handPose = nil, 0, nil, nil
	self.suns, self.swept = {}, {}
	self.signal,self.surges,self.surgeHits=nil,nil,nil
	if self.level.signals then self.surges,self.surgeHits={},{} end
	self.bestSweep,self.caught=0,0
	self.chimes, self.chord, self.chimeOrigin = {}, 0, nil
	self.zoom, self.aiming, self.criticals, self.paid = 0, false, 0, false
	self.refill, self.refillLength, self.sustained = 0, 0, false
	self.capacity = 8
	if self.level.volley then self:equip(self.level.item, true, self.level.partner) end
	self.halos, self.banks, self.direct, self.refills, self.crowns = 0, 0, 0, 0, 0
	self.precision = {waiting = {}, first = 1, streak = 0, best = 0, landed = 0, flash = 0}
	self.overprint = self.level.volley == true and self.level.scene == "skyline"
	self.prints, self.longestLine = 0, 0
	self.corona, self.bestFan, self.constellation = false, 0, nil
	self.burst,self.triads=nil,0
	self.handling=if self.level.volley then Handling.new(self.level.spawn.yaw or 0) else nil
	self.closeCalls, self.counterReady, self.counters = 0, false, 0
	if self.level.volley then
		self.weapon, self.ammo = if gear then gear.gun else "pulse", self.capacity
	elseif gear then
		self.weapon, self.ammo = gear.gun, gear.ammo
	end
	self.exitChoice, self.anchor, self.sealed = nil, nil, false
	self.folds = if self.level.plate == 1 then 2 elseif self.level.night then 1 else 0
	self.enemies, self.shots, self.drops, self.events = {}, {}, {}, {}
	self.lastId, self.waveDelay, self.arrivals = 0, nil, nil
	self.panes = table.clone(self.level.panes or {})
	self.returns, self.shotsFired, self.clashes, self.crossfires = 0, 0, 0, 0
	event(self, "reset", self.x, EYES, self.z)
	for _, item in self.level.drops do
		drop(self, item.x, GUN_FLOOR, item.z, item.gun or "pistol", item.ammo or 4)
	end
	if #self.level.waves > 0 then
		startWave(self)
	else
		self.phase = "exit"
		self.exitTime = 0
	end
end

function Combat:drainEvents()
	local result = self.events
	self.events = {}
	return result
end

local function disarm(self, e)
	if self.level.volley then return end
	if e.gun ~= "fists" then
		-- Toss toward the player's feet so a successful strike can chain into a catch.
		local dx, dz = self.x - e.x, self.z - e.z
		local n = math.max(length(dx, dz), EPS)
		local item = drop(self, e.x, 2.85, e.z, e.gun, e.ammo, dx / n * 5, 3, dz / n * 5)
		item.loose = true
		e.gun = "fists"
		e.lockYaw, e.relocate, e.shift = nil, false, nil
		e.shuffle, e.ammo = 0, 0
	end
end

local function stagger(self, e)
	local disarmed = e.gun ~= "fists"
	disarm(self, e)
	e.stagger, e.windup, e.cooldown, e.recoil = 1.35, 0, 0.4, 0
	event(self, "stagger", e.x, 2.8, e.z, {id = e.id, disarmed = disarmed})
end

-- A late Echo, Crown or Bank refund follows its original frame, even
-- if the other grip is up by the time the projectile arrives.
type Ammo = {item:{frame:number}, ammo:number, capacity:number, refill:number}
type ChargeState = {
	partner:Ammo?, item:{frame:number}?, level:{volley:boolean?},
	ammo:number, capacity:number, refill:number, refillLength:number, weapon:string,
	recall:{from:number,target:number,span:number,age:number}?,
}
local function restore(self:ChargeState, count:number, frame:number?): ()
	local other=self.partner
	if frame~=nil and other and other.item.frame==frame then
		other.ammo=math.min(other.capacity,other.ammo+count)
		if other.ammo==other.capacity then other.refill=0 end
		return
	end
	-- An inventory change may have removed the original frame entirely.
	if frame~=nil and frame~=5 and self.item and frame~=self.item.frame then return end
	if not self.level.volley or self.ammo == self.capacity then return end
	Holster.refund(self)
	self.ammo = math.min(self.capacity, self.ammo + count)
	if self.ammo == self.capacity then self.refill = 0 end
end

-- Settle trigger presses in launch order. A short shot can finish before
-- an older rebound. Any one ray can earn the hit for a whole Prism fan.
local function prime(self)
	if not self.level.volley or self.overprint then return end
	self.overprint = true
	event(self, "prime", self.x, self.eye, self.z)
end

local function settle(self, shot, connected)
	local group = shot.group
	if not group or group.hit then return end
	group.left -= 1
	group.hit = connected
	-- Each pulse can contribute once, even through a line of figures.
	-- Keep the series with the flight so the last hit may arrive late.
	if connected and group.series then
		local series=group.series
		series.hits+=1
		if series.hits==3 then
			self.triads+=1
			prime(self)
			event(self,"triad",self.x,self.eye,self.z,{series=series.id})
		end
	end
	local p = self.precision
	while true do
		local first = p.waiting[p.first]
		if not first or (not first.hit and first.left > 0) then break end
		p.waiting[p.first] = nil
		p.first += 1
		if first.hit then
			p.landed += 1
			p.streak += 1
			p.best = math.max(p.best, p.streak)
			if first.frame == 1 and p.streak % 3 == 0 then restore(self, 1, first.frame) end
			if p.streak % 4 == 0 then
				restore(self, self.capacity)
				prime(self)
				p.flash = 0.36
				event(self, "streak", self.x, self.eye, self.z, {count = p.streak})
			end
		else
			p.streak = 0
		end
	end
end

local function charge(self, points: number): ()
	if self.level.volley and self.charge < 4 then
		self.charge = math.min(4,self.charge + points)
		if self.charge == 4 then event(self,"full",self.x,self.eye,self.z) end
	end
end

local function gainSun(self)
	if not self.level.volley or self.solar >= 3 then return end
	self.solar += 1
	event(self,"solar",self.x,self.eye,self.z,{cells=self.solar})
end

-- A fan has three physical flights, even if one of them pierces
-- several figures. Only the first finish on each ray can earn a point.
-- A contact list travels with the event, never the mutable shot group.
type FanPoint = {x:number,y:number,z:number,crown:boolean?}
local function fanFinish(self, shot): ()
	local group = shot.group
	if not group or not group.fan or group.scored[shot.id] then return end
	group.scored[shot.id] = true
	local points:{FanPoint} = group.points
	table.insert(points, {x=shot.x, y=shot.y, z=shot.z, crown=shot.crown})
	self.bestFan = math.max(self.bestFan, #points)
	if #points < 2 then return end
	if #points == 2 and not shot.corona then self.corona = true end
	local arc = {points=table.clone(points), fan=group.fan, corona=shot.corona}
	event(self, "fan", shot.x, shot.y, shot.z, arc)
	self.constellation = arc
end

-- Keep the original orbit with the impact, even if the actor is
-- immediately removed. Replay cuts do not require the live rig.
type Ring = {x:number,y:number,z:number,yaw:number}
local function haloPose(e:{x:number,z:number,lastX:number?,lastZ:number?,yaw:number,armor:number?},fraction:number?): Ring
	local x,z=e.x,e.z
	if fraction and e.lastX and e.lastZ then
		x=e.lastX+(x-e.lastX)*fraction
		z=e.lastZ+(z-e.lastZ)*fraction
	end
	return {x=x,y=Trace.crownHeight(e.armor~=nil),z=z,yaw=e.yaw}
end

local function kill(self, e, source): ()
	-- A slow display can miss the entire final pose between renders.
	-- Capture it before removing the held item so playback sees the same break.
	local pose = {
		x = e.x, z = e.z, yaw = e.yaw, stride = e.stride, windup = e.windup,
		stagger = e.stagger, gun = e.gun, recoil = e.recoil, aimPitch = e.aimPitch, motion = e.motion, shuffle = e.shuffle,
	}
	disarm(self, e)
	self.enemies[e.id] = nil
	self.kills += 1
	if source.hostile then
		self.crossfires += 1
	elseif source.gun then
		self.direct += 1
		if source.gun=="prism" then fanFinish(self, source) end
		if source.gun == "sunburst" then
			self.sunKills += 1
			restore(self,2)
		elseif patterns[source.gun] and (source.critical or source.banked) then
			gainSun(self)
		end
		if source.counter then self.counters += 1 end
		if not source.noCharge and not source.zenith and source.gun ~= "triptych" then charge(self, if source.critical or source.banked then 2 else 1) end
		if source.banked then
			self.banks += 1
			restore(self, 2, source.frame)
		end
		if self.level.plate == 4 then restore(self, 1) end
		if source.mod == 2 and source.critical then restore(self, 2, source.frame) end
		if source.mod == 3 and source.banked then prime(self) end
		if source.mod == 5 and source.critical then
			for _, other in self.enemies do
				local dx, dz = other.x - e.x, other.z - e.z
				if dx*dx + dz*dz <= 100 and solidAt(self.level, e.x, 2.6, e.z, dx, 0, dz) == INF then
					other.windup, other.lockYaw = 0, nil
					other.stagger = math.max(other.stagger, .46)
				end
			end
			event(self, "quench", e.x, 2.6, e.z)
		end
	end
	local opener=Holster.finish(self,source)
	event(self, "kill", source.x, source.y, source.z, {
		duet=opener~=nil,
		id = e.id, dx = source.dx, dy = source.dy, dz = source.dz,
		returned = source.returned, melee = source.melee, crossfire = source.hostile, pose = pose,
		gun = source.gun, zenith=source.zenith, banked = source.banked, line = source.line, shotId = source.id, counter = source.counter,
		fan = source.group and source.group.fan, corona = source.corona, series = source.series, beat=source.beat,
		crown=source.crown, haloPose=source.haloPose or (if e.halo then haloPose(e) else nil),
		critical = source.critical, damage = source.damage, curator = e.armor ~= nil and not e.cantor, cantor = e.cantor,
		wake = if source.line then source.wake else nil,
	})
	if opener then
		prime(self)
		event(self,"duet",self.x,self.eye,self.z,{first=opener,second=source.frame})
	end
	local first = next(self.enemies)
	local early = self.level.overlap and first and next(self.enemies, first) == nil
	if self.waveDelay then return end
	if self.wave < #self.level.waves and (not first or early) then
		self.waveDelay = 1
		self.arrivals = planWave(self.level, self.x, self.z, self.level.waves[self.wave + 1], self.enemies)
	elseif not first then
		self.phase = "exit"
		self.signal=nil
		self.exitTime = self.worldTime
		local door = self.level.exit
		event(self, "exit", door.x, 1, door.z)
	end
end

-- A critical Noon hit releases a single expanding front on the room
-- clock. Store the limits with the shot so a replay can sample any phase
-- of the wave without rerunning collisions or relying on the live room.
local function sunburst(self, shot, enemy)
	local sun = {
		id=shot.id, x=shot.x, y=2.82, z=shot.z, birth=self.worldTime,
		delay=.055, duration=.18, fade=.12, radius=11, rim={}, zenith=shot.zenith,
	}
	for i=1,36 do
		local angle = i*math.pi/18
		local dx,dz = math.cos(angle),math.sin(angle)
		local t = solidAt(self.level,sun.x,sun.y,sun.z,dx*sun.radius,0,dz*sun.radius)
		sun.rim[i] = {x=dx,z=dz,limit=math.min(1,t)}
	end
	self.suns[sun.id] = sun
	self.swept[sun.id] = {[enemy.id]=true}
	event(self,"sun",sun.x,sun.y,sun.z,{id=sun.id,zenith=shot.zenith})
end

type Chime = {x:number,y:number,z:number,ox:number,oy:number,oz:number,birth:number,tier:number,yaw:number}
type ChimeState = {
	x:number,z:number,worldTime:number,previousTime:number,chord:number,
	chimeOrigin:{x:number,z:number,rx:number,rz:number}?,
	chimes:{[number]:Chime}, events:{[number]:{[string]:unknown}},
	level:{bounds:{minX:number,minZ:number,maxX:number,maxZ:number},walls:{{x:number,z:number,w:number,d:number,h:number}},volley:boolean},
}

type Enemy = {
	id: number, x: number, z: number, yaw: number, stride: number, motion: number, shuffle: number,
	lastX: number?, lastZ: number?, lastYaw: number?, lastStride: number?, lastMotion: number?, lastShuffle: number?,
	windup: number, cooldown: number, stagger: number, recoil: number, gun: string, ammo: number,
	aimPitch: number, lockYaw: number?, armor: number?, enraged: boolean?, lane: number, relocate: boolean?,
	routeTimer: number, routeX: number?, routeZ: number?,
	shift: {x:number,z:number,dx:number,dz:number,age:number,side:number}?,
}

-- Each wing pair releases one chime. Anchor the chord at the first
-- break so a later sidestep can't pile all three targets on one spot.
-- Once launched the flight record is immutable and shared with the tape.
local function shed(self:ChimeState, enemy, tier: number): ()
	if not self.chimeOrigin then
		local dx,dz = self.x-enemy.x,self.z-enemy.z
		local range = length(dx,dz)
		if range<EPS then dx,dz,range = 0,1,1 end
		self.chimeOrigin = { x=enemy.x,z=enemy.z,rx=dz/range,rz=-dx/range }
	end
	local root = self.chimeOrigin
	local side = if tier==1 then -1 elseif tier==2 then 1 else 0
	local dx,dz = side*root.rx,side*root.rz
	local reach = 2.65
	if side~=0 then
		local limit = solidAt(self.level,root.x,3.95,root.z,dx*3.4,0,dz*3.4)
		reach = math.clamp(limit*3.4-.58,.28,2.65)
	end
	-- In a narrow lane fan upward instead of into the press housing.
	local raise = if reach<1.55 then (if tier==1 then -.42 else .15) else 0
	local note = {
		tier=tier, birth=self.worldTime, yaw=enemy.yaw,
		x=root.x+dx*reach, y=if side==0 then 6.52 else 5.14+raise, z=root.z+dz*reach,
		ox=root.x+dx*math.min(1.22,reach), oy=if side==0 then 4.52 else 4.13,
		oz=root.z+dz*math.min(1.22,reach),
	}
	self.chimes[tier]=note
	event(self,"shed",enemy.x,3.04,enemy.z,{tier=tier,yaw=enemy.yaw})
end

-- The physical and drawn centers follow the same short arc. They stop
-- at the apex of the display and stay available until the player exits.
function Combat.chimePosition(note:Chime,time:number): (number,number,number)
	local t=math.clamp((time-note.birth)/.224,0,1)
	local u=t*(2-t)
	return note.ox+(note.x-note.ox)*u,note.oy+(note.y-note.oy)*u+1.75*t*(1-t),note.oz+(note.z-note.oz)*u
end

-- A signal is transparent to friendly light. Hit it with any part of a
-- fan, rebound or piercing shot and the original flight keeps travelling.
-- Store only immutable geometry in the tape, not the sets of actors hit.
local function tripSignal(self,s,vx:number,vy:number,vz:number,step:number)
	local lamp=self.signal
	if not lamp or s.hostile or step<=0 then return end
	local dx,dy,dz=lamp.x-s.x,lamp.y-s.y,lamp.z-s.z
	local length2=vx*vx+vy*vy+vz*vz
	local t=math.clamp((vx*dx+vy*dy+vz*dz)/math.max(EPS,length2),0,step)
	local ax,ay,az=dx-t*vx,dy-t*vy,dz-t*vz
	if ax*ax+ay*ay+az*az>lamp.radius^2 then return end
	if solidAt(self.level,lamp.x-ax,lamp.y-ay,lamp.z-az,ax,ay,az)<INF then return end
	self.signal=nil
	settle(self,s,true)
	local lane=table.clone(lamp)
	lane.birth,lane.id=self.worldTime,s.id
	lane.noCharge=s.zenith~=nil or s.gun=="triptych"
	local b=self.level.bounds
	lane.duration=math.max(b.maxZ-lane.z,lane.z-b.minZ)/lane.speed
	self.surges[s.id]=lane
	self.surgeHits[s.id]={count=0}
	event(self,"signal",lamp.x,lamp.y,lamp.z,{id=s.id,dx=s.dx,dy=s.dy,dz=s.dz})
end

-- Sweep each segment relative to the moving diamond. Chimes are
-- transparent to a shot. A fan can hit several but only earns one streak.
local function triggerLights(self, s, vx:number, vy:number, vz:number, step:number, from:number, span:number): ()
	if self.signal then tripSignal(self,s,vx,vy,vz,step) end
	if not s.group or not next(self.chimes) or step<=0 then return end
	local elapsed=self.worldTime-self.previousTime
	for tier,note in self.chimes do
		if self.worldTime<=note.birth then continue end
		local x,y,z=Combat.chimePosition(note,self.previousTime+elapsed*from)
		local ex,ey,ez=Combat.chimePosition(note,self.previousTime+elapsed*(from+span*step))
		local dx,dy,dz=vx*step+x-ex,vy*step+y-ey,vz*step+z-ez
		local rx,ry,rz=x-s.x,y-s.y,z-s.z
		local t=math.clamp((rx*dx+ry*dy+rz*dz)/math.max(EPS,dx*dx+dy*dy+dz*dz),0,1)
		local a,b,c=rx-t*dx,ry-t*dy,rz-t*dz
		if a*a+b*b+c*c>.53^2 then continue end
		local px,py,pz=s.x+vx*step*t,s.y+vy*step*t,s.z+vz*step*t
		if solidAt(self.level,px,py,pz,a,b,c)<INF then continue end
		self.chimes[tier]=nil
		self.chord+=1
		settle(self,s,true)
		if self.chord==1 then gainSun(self)
		elseif self.chord==2 then prime(self)
		else restore(self,self.capacity) end
		event(self,"chime",px+a,py+b,pz+c,{tier=tier,count=self.chord,shotId=s.id,dx=s.dx,dy=s.dy,dz=s.dz})
	end
end

-- A Curator guards the last room of a chapter. Every ray retires
-- independently even when a Prism fan meets the same armored figure.
local function damage(self, enemy, shot): ()
	local critical = not shot.hostile and shot.y >= PRECISION_Y
	local power = if shot.hostile then 100 elseif shot.overprint then (if enemy.armor then 300 else 600)
		elseif shot.crown then 300
		elseif shot.gun == "noon" then (if critical then 300 else 150)
		elseif shot.gun == "sunburst" or shot.gun == "signal" then 200
		elseif shot.gun == "triptych" then (if critical then 300 else 200)
		elseif critical then (if shot.frame == 2 then 300 else 200)
		elseif shot.banked then 175 else 100
	if critical then self.criticals += 1 end
	shot.critical, shot.damage = critical, power
	if shot.crown then
		enemy.halo=false
		self.crowns+=1
		restore(self,1,shot.frame)
	end
	if shot.gun == "noon" and (critical or (shot.zenith and shot.zenith%2==0)) then
		sunburst(self,shot,enemy)
	end
	local lost = false
	if enemy.cantor then
		local before = math.ceil(enemy.armor/200)
		local after = math.max(0,math.ceil((enemy.armor-power)/200))
		for count=before,after+1,-1 do shed(self,enemy,4-count) end
		lost = after<before
		if lost then
			enemy.stagger, enemy.windup, enemy.lockYaw = .15,0,nil
			enemy.cooldown=math.max(.14,enemy.cooldown)
		end
	end
	if not enemy.armor or enemy.armor <= power then
		kill(self, enemy, shot)
		return
	end
	enemy.armor -= power
	enemy.ringTime = self.worldTime
	enemy.ringSide = if math.cos(enemy.yaw)*(shot.x-enemy.x)+math.sin(enemy.yaw)*(shot.z-enemy.z)<0 then -1 else 1
	local broken = not enemy.cantor and enemy.armor <= 300 and not enemy.enraged
	if broken then
		enemy.enraged, enemy.cooldown = true, 0.14
		if enemy.halo then shot.haloPose=haloPose(enemy) end
		enemy.halo = false
		enemy.stagger, enemy.windup, enemy.lockYaw = .17, 0, nil
	end
	event(self, "armor", shot.x, shot.y, shot.z, {
		id = enemy.id, dx = shot.dx, dy = shot.dy, dz = shot.dz,
		crown=shot.crown, haloPose=shot.haloPose,
		damage = power, critical = critical, broken = broken or lost, hostile = shot.hostile, cantor = enemy.cantor,
	})
end

-- The two vertical fronts travel in opposite directions. Solve in each
-- moving plane's frame, testing lateral position at the crossing rather
-- than at the end of the tick. All distances are in room time.
local function crossing(lane,radius:number,travel:number,x:number,z:number,vx:number,vz:number): (number,number)
	for sign=-1,1,2 do
		local dz=sign*travel-vz
		if math.abs(dz)<EPS then continue end
		local t=(z-lane.z-sign*radius)/dz
		if t>=-EPS and t<=1+EPS and math.abs(x+vx*t-lane.x)<=lane.half then
			return math.clamp(t,0,1),sign
		end
	end
	return INF,0
end

local function caught(self,s,vx:number,vy:number,vz:number,from:number,span:number): number
	local first=INF
	if not self.surges then return first end
	local dt=self.worldTime-self.previousTime
	for _,lane in self.surges do
		if lane.birth>=self.worldTime then continue end
		local r=lane.speed*(self.previousTime+from*dt-lane.birth)
		local t=crossing(lane,r,lane.speed*dt*span,s.x,s.z,vx,vz)
		if t<first and s.y+t*vy<=lane.y then first=t end
	end
	return first
end

local function stepSurges(self,dt:number)
	for id,lane in self.surges do
		local age=self.previousTime-lane.birth
		if age>=lane.duration then
			self.surges[id],self.surgeHits[id]=nil,nil
			continue
		end
		local radius,travel=age*lane.speed,dt*lane.speed
		-- All solid cover lies outside both channels. A glass screen
		-- intersecting a front breaks at its nearest exposed edge.
		for _,pane in self.panes do
			if math.abs(pane.x-lane.x)>lane.half+pane.w*.5 then continue end
			local d=pane.z-lane.z
			local edge=math.max(0,math.abs(d)-pane.d*.5)
			if edge>=radius-EPS and edge<=radius+travel then
				local x=math.clamp(lane.x,pane.x-pane.w*.5,pane.x+pane.w*.5)
				cutGlass(self,x,math.min(2.6,pane.h),lane.z+math.sign(d)*radius,0,0,math.sign(d)*travel,.001)
			end
		end
		local seen=self.surgeHits[id]
		for key,e in self.enemies do
			if seen[key] then continue end
			local x,z=e.lastX or e.x,e.lastZ or e.z
			local t,sign=crossing(lane,radius,travel,x,z,e.x-x,e.z-z)
			if t==INF then continue end
			seen[key]=true
			seen.count+=1
			self.bestSweep=math.max(self.bestSweep,seen.count)
			damage(self,e,{id=id,gun="signal",noCharge=lane.noCharge,x=e.x,y=2.77,z=e.z,dx=0,dy=.08,dz=sign})
			if seen.count==2 then
				prime(self)
				event(self,"sweep",e.x,3.45,e.z,{id=id})
			end
		end
	end
end

local function stepSuns(self)
	for key,sun in self.suns do
		local elapsed = self.worldTime-sun.birth-sun.delay
		if elapsed >= sun.duration+sun.fade then
			self.suns[key],self.swept[key] = nil,nil
			continue
		end
		local seen = self.swept[key]
		if elapsed < 0 or not seen then continue end
		local radius = sun.radius*math.min(1,elapsed/sun.duration)
		-- Glass is cut at the first reachable edge even in an empty aisle.
		for _,pane in self.panes do
			if pane.h < sun.y then continue end
			local dx = math.clamp(sun.x,pane.x-pane.w*.5,pane.x+pane.w*.5)-sun.x
			local dz = math.clamp(sun.z,pane.z-pane.d*.5,pane.z+pane.d*.5)-sun.z
			if dx*dx+dz*dz <= radius*radius and solidAt(self.level,sun.x,sun.y,sun.z,dx,0,dz)==INF then
				cutGlass(self,sun.x,sun.y,sun.z,dx,0,dz,.001)
			end
		end
		for id,e in self.enemies do
			if seen[id] then continue end
			local dx,dz = e.x-sun.x,e.z-sun.z
			local distance = length(dx,dz)
			if distance > radius then continue end
			-- A wave blocked at first contact cannot hit that same
			-- figure from behind when it later steps out of cover.
			seen[id] = true
			if solidAt(self.level,sun.x,sun.y,sun.z,dx,0,dz) < INF then continue end
			cutGlass(self,sun.x,sun.y,sun.z,dx,0,dz,0)
			local scale = 1/math.max(.001,distance)
			damage(self,e,{id=key,x=e.x,y=sun.y,z=e.z,dx=dx*scale,dy=.19,dz=dz*scale,gun="sunburst",zenith=sun.zenith})
		end
		if elapsed >= sun.duration then self.swept[key]=nil end
	end
end

local function die(self, cause, source)
	self.phase, self.clock, self.speed = "dead", 0, 0
	self.burst=nil
	self.loss = cause
	self.fatal = {
		id = source.id, owner = source.enemyId,
		yaw = math.atan2(source.x - self.x, self.z - source.z),
		pitch = math.atan2((source.y or EYES) - self.eye, length(source.x - self.x, source.z - self.z)),
	}
	event(self, "dead", self.x, self.eye, self.z)
end

local function fire(self, x: number, y: number, z: number, dx: number, dy: number, dz: number, gun: string, enemyId: number?): ()
	local hostile = enemyId ~= nil
	local overprint = not hostile and gun == "pulse" and self.overprint
	local corona = not hostile and gun == "prism" and self.corona
	if corona then self.corona = false end
	local counter = overprint and self.counterReady
	local chorus = not hostile and gun=="pulse" and self.chord==3
	local zenith = if gun=="noon" and self.zenith and not hostile then 6-self.zenith else nil
	if overprint then
		self.counterReady = false
		self.overprint = false
		self.prints += 1
	end
	local emitter = if enemyId then self.enemies[enemyId] else nil
	local spread = if emitter and emitter.enraged then 2 elseif gun == "prism" then 1 else 0
	local item = if hostile or gun == "noon" then nil else self.item
	local frame = if gun == "noon" then 5 elseif item then item.frame else 0
	if not hostile and self.handling then Handling.fire(self.handling) end
	local series=if not hostile and gun=="pulse" then self.burst else nil
	local volley = if hostile and self.level.volley then {spent=false} else nil
	local group
	if self.level.volley and not hostile then
		group = {left = spread * 2 + 1, hit = false, frame = frame, series = series}
		if self.partner and patterns[gun] then group.pass=self.switches end
		if gun == "prism" then
			-- Reuse the first ray's unique id, so grouping does not change
			-- later spawns or the deterministic sound of the release.
			group.fan, group.scored, group.points = self.lastId+1, {}, {}
		end
		self.precision.waiting[self.shotsFired] = group
	end
	for i = -spread, spread do
		local id = nextId(self)
		local angle = i * (if spread==2 then .148 elseif hostile then PRISM_SPREAD else Lens.fanAngle(frame,self.zoom))
		local sx,sz = Lens.splay(dx,dz,angle)
		self.shots[id] = {id = id, x = x, y = y, z = z, ox = x, oy = y, oz = z,
			dx = sx, dy = dy, dz = sz, hostile = hostile, enemyId = enemyId, gun = gun, group = group, frame = frame, mod = item and item.mod,
			series=series and series.id,beat=series and series.beat,
			overprint = overprint or corona, corona = corona, counter = counter, chorus = chorus, volley = volley, zenith = zenith}
		-- Record the side walls once for the central ray. A replay uses
		-- the recorded room reflections even with the camera facing away.
		local left,right
		if group and i==0 then
			local scale = 40/math.max(.001,length(dx,dz))
			local a = solidAt(self.level,x,y,z,dz*scale,0,-dx*scale)
			local b = solidAt(self.level,x,y,z,-dz*scale,0,dx*scale)
			left,right = 40*math.min(1,a),40*math.min(1,b)
		end
		event(self, "fire", x, y, z, {
			left=left,right=right,series=series and series.id,beat=series and series.beat,
			id = id, hostile = hostile, enemyId = enemyId, dx = sx, dy = dy, dz = sz, side = i ~= 0, gun = gun, frame = frame, focus = not hostile and self.zoom or 0,
			chorus=if chorus then 1+self.shotsFired%3 else nil, zenith=zenith,
			cells = if chorus then self.capacity elseif gun=="noon" then self.zenith or self.solar elseif group and i==0 then self.ammo else nil,
			cycle = if not chorus and gun~="noon" and group and i==0 and self.ammo==0 then self.refillLength else nil,
			overprint = overprint or corona, corona = corona, counter = counter,
		})
	end
end

-- Solve relative motion over one step. At full speed opposing shots can
-- pass through each other between two ticks even at 120 Hz.
type Shot = { id: number, x: number, y: number, z: number, dx: number, dy: number, dz: number, hostile: boolean, enemyId: number?, overprint: boolean?, zenith:number? }
type Contact = { a: Shot, b: Shot, t: number }
local function meeting(a: Shot, b: Shot, outgoing: number, incoming: number): number?
	local x, y, z = a.x - b.x, a.y - b.y, a.z - b.z
	local vx = a.dx * outgoing - b.dx * incoming
	local vy = a.dy * outgoing - b.dy * incoming
	local vz = a.dz * outgoing - b.dz * incoming
	local approach = -(x * vx + y * vy + z * vz)
	if approach <= 0 then return nil end
	local gap = x*x + y*y + z*z - 0.27^2
	if gap <= 0 then return 0 end
	local discriminant = approach^2 - (vx*vx + vy*vy + vz*vz) * gap
	if discriminant < 0 then return nil end
	local t = gap / (approach + math.sqrt(discriminant))
	return if t <= 1 then t else nil
end

local function clash(self, a: Shot, b: Shot, da: number, db: number, fraction: number, from: number)
	local ax, ay, az = a.dx * da, a.dy * da, a.dz * da
	local bx, by, bz = b.dx * db, b.dy * db, b.dz * db
	local x, y, z = a.x + ax, a.y + ay, a.z + az
	local dx, dy, dz = b.x + bx - x, b.y + by - y, b.z + bz - z
	-- A body or wall reached first owns the impact. Also reject contact across thin cover.
	if solidAt(self.level, a.x, a.y, a.z, ax, ay, az) < INF
		or solidAt(self.level, b.x, b.y, b.z, bx, by, bz) < INF
		or solidAt(self.level, x, y, z, dx, dy, dz) < INF
		or playerAt(self, b, bx, by, bz, fraction, from) < INF
		or (self.surges and caught(self,b,bx,by,bz,from,fraction)<INF)
		or (not a.overprint and firstEnemy(self, a.x, a.y, a.z, ax, ay, az, INF, nil, nil, fraction, from, self.level.volley) < INF)
		or firstEnemy(self, b.x, b.y, b.z, bx, by, bz, INF, nil, b.enemyId, fraction, from) < INF then return end
	if not a.overprint then
		triggerLights(self,a,ax,ay,az,1,from,fraction)
		cutGlass(self, a.x, a.y, a.z, ax, ay, az, 0)
		self.shots[a.id] = nil
	end
	cutGlass(self, b.x, b.y, b.z, bx, by, bz, 0)
	self.shots[b.id] = nil
	self.clashes += 1
	if not a.zenith and a.gun ~= "triptych" then charge(self,2) end
	settle(self, a, true)
	if patterns[a.gun] then gainSun(self) end
	restore(self, self.capacity)
	prime(self)
	event(self, "clash", x + dx / 2, y + dy / 2, z + dz / 2, {dx = a.dx, dy = a.dy, dz = a.dz})
end

local function intercept(self, dt: number, from: number, span: number)
	local outgoing, incoming = OUTGOING_SPEED * dt, Combat.incomingSpeed * dt
	local contacts: {Contact}? = nil
	for _, a in self.shots do
		if a.hostile then continue end
		for _, b in self.shots do
			if not b.hostile then continue end
			local t = meeting(a, b, outgoing, incoming)
			if t then
				contacts = contacts or {}
				table.insert(contacts, {a = a, b = b, t = t})
			end
		end
	end
	if not contacts then return end
	table.sort(contacts, function(a, b)
		if a.t ~= b.t then return a.t < b.t end
		if a.a.id ~= b.a.id then return a.a.id < b.a.id end
		return a.b.id < b.b.id
	end)
	for _, pair in contacts do
		if self.shots[pair.a.id] and self.shots[pair.b.id] then
			clash(self, pair.a, pair.b, outgoing * pair.t, incoming * pair.t, pair.t * span, from)
		end
	end
end

-- Keep the same finite segment and time interval after each contact.
-- Removing the nearest figure exposes the next one, even inside one tick.
local function pierce(self, s, vx: number, vy: number, vz: number, wall: number, span: number, from: number): ()
	while true do
		local t, enemy, crown = firstEnemy(self, s.x, s.y, s.z, vx, vy, vz, wall, nil, nil, span, from, self.level.volley)
		if not enemy then return end
		cutGlass(self, s.x, s.y, s.z, vx*t, vy*t, vz*t, 0)
		settle(self, s, true)
		s.line = (s.line or 0) + 1
		self.longestLine = math.max(self.longestLine, s.line)
		local hit = table.clone(s)
		if crown then hit.crown,hit.haloPose=true,haloPose(enemy,from+span*t) end
		hit.x, hit.y, hit.z = s.x + vx*t, s.y + vy*t, s.z + vz*t
		local traveled = distance3(hit.x - s.ox, hit.y - s.oy, hit.z - s.oz)
		hit.wake = math.clamp(traveled - (s.lastContact or 3.8), 0, 15)
		s.lastContact = traveled
		event(self, "impact", hit.x, hit.y, hit.z, {
			id = s.id, hostile = false, dx = s.dx, dy = s.dy, dz = s.dz,
			surface = "figure", overprint = true,
		})
		damage(self, enemy, hit)
		-- An intact crown catches this ray. A second pass can pierce
		-- the exposed core. Never retest the same segment against it.
		if self.enemies[enemy.id] then
			triggerLights(self,s,vx,vy,vz,t,from,span)
			self.shots[s.id] = nil
			return
		end
	end
end

-- Time to contact if both aim and stance hold. Use the same solid geometry
-- and body as the encounter so passing overhead or entering cover clears the alert.
local function contactTime(self, x: number, y: number, z: number, dx: number, dy: number, dz: number, owner: number?): number?
	local vx, vy, vz = dx * Combat.incomingSpeed, dy * Combat.incomingSpeed, dz * Combat.incomingSpeed
	local t = bodyAt(x, y, z, vx, vy, vz, self.x, self.z, BODY, self.eye + HEADROOM, 0, self.feet + 0.15)
	if t < INF and t < solidAt(self.level, x, y, z, vx, vy, vz)
		and firstEnemy(self, x, y, z, vx, vy, vz, t, nil, owner) == t then return t end
	return nil
end

type Incoming = {
	hostile:boolean, id:number, enemyId:number?,
	x:number, y:number, z:number, dx:number, dy:number, dz:number,
	danger:number?, passed:boolean?, evaded:boolean?, volley:{spent:boolean}?,
	near:{x:number, y:number, z:number, gap:number, overhead:boolean, underfoot:boolean}?,
}

-- Arm only on a real collision course in the last stretch of flight.
-- No wall-clock deadline: a frozen threat can be studied indefinitely.
local function watch(self, s:Incoming): ()
	if not self.level.volley or not s.hostile or s.passed or s.danger
		or (s.volley and s.volley.spent) or self.phase~="play" then return end
	local x,z=s.x-self.x,s.z-self.z
	if x*x+z*z>144 then return end
	local time=contactTime(self,s.x,s.y,s.z,s.dx,s.dy,s.dz,s.enemyId)
	if time and time > 0 and time <= .33 then s.danger=self.worldTime end
end

-- Closest approach in the player's moving frame. Measure distance from
-- the current outline so a jump, duck or step can all save the same shot.
local function passBy(self,s:Incoming,vx:number,vy:number,vz:number,step:number,span:number,from:number): ()
	local mx,mz=self.x-self.previousX,self.z-self.previousZ
	local ox,oz=self.previousX+mx*from-s.x,self.previousZ+mz*from-s.z
	if ox*ox+oz*oz >= 3.2^2 then return end
	local rx,rz=vx-mx*span,vz-mz*span
	local along=ox*rx+oz*rz
	local squared=rx*rx+rz*rz
	if squared<=EPS or along<0 or along>step*squared then return end
	s.passed=true
	local u=along/squared
	local at=from+span*u
	local x,y,z=s.x+vx*u,s.y+vy*u,s.z+vz*u
	local head=self.previousEye+HEADROOM+(self.eye-self.previousEye)*at
	local foot=self.previousFeet+.15+(self.feet-self.previousFeet)*at
	local dx,dz=ox-rx*u,oz-rz*u
	event(self,"whizz",x,y,z,{overhead=y>head,underfoot=y<foot})
	if not s.danger or self.worldTime-s.danger>.43 then return end
	local gap=length(math.max(0,length(dx,dz)-BODY), math.max(0,y-head,foot-y))
	if gap>1.45 or solidAt(self.level,x,y,z,dx,math.clamp(y,foot,head)-y,dz)<INF then return end
	s.near={x=x,y=y,z=z,gap=gap,overhead=y>head,underfoot=y<foot}
end

-- A moving player can still walk back into a near miss. Pay only when
-- the shot has cleared their full width and all collisions have resolved.
local function closeCall(self,s:Incoming): ()
	local miss=s.near
	if not miss or not s.danger or self.phase~="play" then return end
	local group=s.volley
	if (group and group.spent) or self.worldTime-s.danger>.51 then
		s.near=nil
		return
	end
	local back=(s.x-self.x)*s.dx+(s.z-self.z)*s.dz
	if back<=BODY*length(s.dx,s.dz) then return end
	if group then group.spent=true end
	s.near,s.evaded=nil,true
	self.closeCalls+=1
	self.counterReady=true
	prime(self)
	charge(self,1)
	event(self,"dodge",miss.x,miss.y,miss.z,{
		id=s.id,dx=s.dx,dy=s.dy,dz=s.dz,overhead=miss.overhead,underfoot=miss.underfoot,
		gap=miss.gap,enemyId=s.enemyId,
	})
end

local function shotSegment(self, dt:number, from:number, span:number): ()
	intercept(self, dt, from, span)
	for id, s in self.shots do
		local units = dt * (if s.hostile then Combat.incomingSpeed else OUTGOING_SPEED)
		local vx, vy, vz = s.dx * units, s.dy * units, s.dz * units
		local t, nx, ny, nz = solidAt(self.level, s.x, s.y, s.z, vx, vy, vz)
		-- A returned round can strike its original owner. An incoming
		-- round can hit any other figure before it reaches the player.
		local player, enemy, captured, crown
		if s.overprint then
			pierce(self, s, vx, vy, vz, t, span, from)
			if not self.shots[id] then continue end
		else
			t, enemy, crown = firstEnemy(self, s.x, s.y, s.z, vx, vy, vz, t, nil, if s.hostile then s.enemyId else nil,
				span, from, self.level.volley and not s.hostile)
		end
		if s.hostile then
			local u = playerAt(self, s, vx, vy, vz, span, from)
			if u < t then t, player, enemy = u, true, nil end
			if self.surges then
				local hit=caught(self,s,vx,vy,vz,from,span)
				if hit<t then t,captured,player,enemy=hit,true,nil,nil end
			end
		end
		local step = math.min(1, t)
		triggerLights(self,s,vx,vy,vz,step,from,span)
		cutGlass(self, s.x, s.y, s.z, vx * step, vy * step, vz * step, 0)
		if s.hostile and not captured and not player and not s.passed and step > 0 then
			passBy(self,s,vx,vy,vz,step,span,from)
		end
		s.x, s.y, s.z = s.x + vx * step, s.y + vy * step, s.z + vz * step
		if captured then
			self.shots[id]=nil
			self.caught+=1
			restore(self,1)
			event(self,"catch",s.x,s.y,s.z,{id=id,dx=s.dx,dy=s.dy,dz=s.dz})
			continue
		end
		if t < INF and not enemy and not s.banked and s.gun == "bank" then
			s.banked = true
			s.dx, s.dy, s.dz = reflect(s.dx, s.dy, s.dz, nx, ny, nz)
			s.x, s.y, s.z = s.x + nx*OFFSET, s.y + ny*OFFSET, s.z + nz*OFFSET
			s.ox, s.oy, s.oz = s.x, s.y, s.z
			s.lastX, s.lastY, s.lastZ = s.x, s.y, s.z
			event(self, "bank", s.x, s.y, s.z, {id = s.id, nx = nx, ny = ny, nz = nz})
			continue
		end
		if t < INF or s.y > 85 then
			self.shots[id] = nil
			settle(self, s, enemy ~= nil)
			if t < INF then
				event(self, "impact", s.x, s.y, s.z, {
					id = s.id, hostile = s.hostile, dx = s.dx, dy = s.dy, dz = s.dz, nx = nx, ny = ny, nz = nz,
					surface = if enemy then "figure" elseif player then "player" else "room",
					overprint = s.overprint,
				})
				if enemy and enemy.halo and not crown and not s.banked and not bypass(s.gun,s.frame,s.zenith,s.y) then
					enemy.halo, enemy.windup, enemy.lockYaw = false, 0, nil
					enemy.stagger, enemy.cooldown = 0.21, 0.18
					if not s.hostile then self.halos += 1 end
					event(self, "halo", s.x, s.y, s.z, {id = enemy.id, hostile = s.hostile, dx = s.dx, dy = s.dy, dz = s.dz,
						haloPose=haloPose(enemy,from+span*t)})
				elseif enemy then
					if crown then s.crown,s.haloPose=true,haloPose(enemy,from+span*t) end
					damage(self, enemy, s)
				end
				if player then
					die(self, "shot", s)
					return
				end
			end
		end
	end
end

-- Split the tick for every moving object at a reflection. Interception
-- remains possible on either segment, even in the very same tick.
local function stepShots(self, dt:number): ()
	for _, s in self.shots do
		s.lastX, s.lastY, s.lastZ = s.x, s.y, s.z
		watch(self,s)
	end
	local from = 0
	while from < 1 do
		local span = 1 - from
		for _, s in self.shots do
			if s.gun ~= "bank" or s.banked then continue end
			local d = dt * span * OUTGOING_SPEED
			local hit = solidAt(self.level, s.x, s.y, s.z, s.dx*d, s.dy*d, s.dz*d)
			if hit < 1 then span *= math.min(1, hit + EPS) end
		end
		shotSegment(self, dt * span, from, span)
		if self.phase == "dead" or span >= 1 - from then break end
		from += span
	end
	if self.level.volley and self.phase=="play" then
		for _, s in self.shots do
			if s.near then closeCall(self,s) end
		end
	end
end

local function stepDrops(self, dt)
	for _, d in self.drops do
		d.lastX, d.lastY, d.lastZ, d.lastSpin = d.x, d.y, d.z, d.spin
		if not d.moving then continue end
		d.spin += 5.5 * dt
		d.vy -= 38 * dt
		local vx, vy, vz = d.vx * dt, d.vy * dt, d.vz * dt
		local t, _, ny = solidAt(self.level, d.x, d.y, d.z, vx, vy, vz)
		local enemy
		if d.thrown then
			t, enemy = firstEnemy(self, d.x, d.y, d.z, vx, vy, vz, t, 1.22)
		end
		local step = math.min(1, t)
		cutGlass(self, d.x, d.y, d.z, vx * step, vy * step, vz * step, 0.12)
		if t < INF then
			-- Pull back from a vertical surface so the next gravity step stays clear.
			local s = math.max(0, t - 0.004 / math.max(0.004, distance3(vx, vy, vz)))
			d.x, d.y, d.z = d.x + vx * s, d.y + vy * s, d.z + vz * s
			d.vx, d.vy, d.vz, d.thrown = 0, 0, 0, false
			if enemy then
				stagger(self, enemy)
			elseif ny == 1 then
				d.y += vy * (t - s) + GUN_FLOOR
				d.moving = false
			elseif vy < 0 and solidAt(self.level, d.x, d.y, d.z, 0, -0.04, 0) < INF then
				d.moving = false
			end
		else
			d.x, d.y, d.z = d.x + vx, d.y + vy, d.z + vz
		end
		if d.y <= GUN_FLOOR then d.y, d.moving = GUN_FLOOR, false end
		if not d.moving then d.vx, d.vy, d.vz = 0, 0, 0 end
	end
end

-- A figure on the floor cannot route to the middle of a plinth. Pick
-- a reachable edge near the player, including when the player stops on top.
local function approach(self, e)
	local x, z = self.x, self.z
	local _, w = support(self.level, x, z, self.feet)
	if not w then return self:waypoint(e, self) end
	local best, cost = nil, INF
	local function consider(tx, tz)
		local gap = length(tx - x, tz - z)
		if gap > REACH and e.gun == "fists" then return end
		local score = gap + length(tx - e.x, tz - e.z)
		if score < cost and clearPath(self.level, tx, tz, tx, tz) then
			best, cost = { x = tx, z = tz }, score
		end
	end
	for side = -1, 1, 2 do
		consider(w.x + side * (w.w / 2 + BODY), z)
		consider(x, w.z + side * (w.d / 2 + BODY))
	end
	return self:waypoint(e, best or self)
end

-- Fan out before making contact. Keep the route around cover if there
-- isn't enough space to step to the side.
local function steer(self, e, ux, uz)
	local nearest, pull = 3.3, 0
	for _, other in self.enemies do
		if other == e then continue end
		local x, z = other.x - e.x, other.z - e.z
		local ahead, across = x * ux + z * uz, z * ux - x * uz
		if ahead > 0 and ahead < nearest and math.abs(across) < SPACING then
			local side = if math.abs(across) < 0.05 then e.lane else -math.sign(across)
			pull = side * math.min(1.6, (3.3 - ahead) * 0.9) * math.min(1, 2 - math.abs(across))
			nearest = ahead
		end
	end
	if pull ~= 0 then
		local scale = 1 / math.sqrt(1 + pull * pull)
		local x, z = (ux - uz * pull) * scale, (uz + ux * pull) * scale
		if clearPath(self.level, e.x, e.z, e.x + x * 0.5, e.z + z * 0.5) then return x, z end
	end
	return ux, uz
end

local SHIFT = 2.6
local function laneOpen(self, e, ux, uz)
	local b = self.level.bounds
	local x, z = e.x + ux * SHIFT, e.z + uz * SHIFT
	if x > b.maxX - BODY or x < b.minX + BODY or z > b.maxZ - BODY or z < b.minZ + BODY
		or not clearPath(self.level, e.x, e.z, x, z)
		or solidAt(self.level, x, EYES, z, self.x - x, self.eye - EYES, self.z - z) < INF then return false end
	local function blocked(other)
		local dx, dz = other.x - e.x, other.z - e.z
		local t = math.clamp(dx * ux + dz * uz, 0, SHIFT)
		return length(dx - t * ux, dz - t * uz) < SPACING
	end
	if blocked(self) then return false end
	for _, other in self.enemies do
		if other ~= e and blocked(other) then return false end
	end
	return true
end

-- Leave a brief window for a return. Then change positions in two
-- side steps, keeping the torso facing forward until the second plant.
local function startShift(self, e)
	for _, side in {e.lane, -e.lane} do
		local ux, uz = math.cos(e.yaw) * side, math.sin(e.yaw) * side
		if laneOpen(self, e, ux, uz) then
			e.shift = {x = e.x, z = e.z, dx = ux * SHIFT, dz = uz * SHIFT, age = 0, side = side}
			e.lane, e.routeTimer = -side, 0
			return
		end
	end
end

local function stepShift(self, e, dt)
	local shift = e.shift
	shift.age += dt
	local t = math.min(1, shift.age / 0.78)
	local u = t * t * (3 - 2 * t)
	local x, z = shift.x + shift.dx * u, shift.z + shift.dz * u
	local tx, tz = move(self, e, x - e.x, z - e.z)
	cutGlass(self, e.x, 2.8, e.z, tx - e.x, 0, tz - e.z, 0.45)
	e.x, e.z, e.shuffle = tx, tz, shift.side * u
	if t == 1 or length(tx - x, tz - z) > EPS then e.shuffle, e.shift = 0, nil end
end

local function stepEnemy(self, e: Enemy, dt: number): ()
	e.lastX, e.lastZ, e.lastStride = e.x, e.z, e.stride
	e.lastMotion, e.lastYaw, e.lastShuffle = e.motion, e.yaw, e.shuffle
	e.recoil = math.max(0, e.recoil - dt * 4.4)
	e.stagger = math.max(0, e.stagger - dt)
	if e.stagger > 0 then
		e.motion = math.max(0, e.motion - dt * 7)
		return
	end
	if e.gun ~= "fists" and e.ammo == 0 and e.recoil == 0 then
		disarm(self, e)
		e.cooldown, e.routeTimer = 0.4, 0
		event(self, "spent", e.x, 2.85, e.z, {id = e.id})
	end
	local dx, dz = self.x - e.x, self.z - e.z
	local distance = length(dx, dz)
	local heading = e.lockYaw or (if distance > EPS then math.atan2(dx, -dz) else e.yaw)
	local armed = e.gun ~= "fists"
	local sees = solidAt(self.level, e.x, EYES, e.z, dx, self.eye - EYES, dz) == INF
	local inRange = e.lockYaw ~= nil or (sees and distance <= (if armed then 30 else REACH))
	local canAttack = inRange and (armed or self.feet <= 2.8)
	if not e.lockYaw then
		e.aimPitch = math.atan2(self.eye - EYES, distance)
	end
	if not canAttack then e.windup = 0 end
	if e.relocate and (not inRange or e.cooldown <= 0.94) then
		e.relocate = false
		if inRange then startShift(self, e) end
	end
	if e.shift then
		stepShift(self, e, dt)
		heading = e.yaw
	elseif not inRange then
		e.routeTimer -= dt
		local tx, tz = e.routeX, e.routeZ
		if e.routeTimer <= 0 or tx == nil or length(tx - e.x, tz - e.z) < 0.2 then
			tx, tz = approach(self, e)
			e.routeX, e.routeZ, e.routeTimer = tx, tz, 0.32
		end
		local nx, nz = tx - e.x, tz - e.z
		local n = length(nx, nz)
		if n > EPS then
			local step = math.min(n, (if armed then 5.8 else 9.3) * dt)
			local ux, uz = steer(self, e, nx / n, nz / n)
			local x, z = move(self, e, ux * step, uz * step)
			cutGlass(self, e.x, 2.8, e.z, x - e.x, 0, z - e.z, 0.45)
			local traveled = length(x - e.x, z - e.z)
			if traveled > EPS then heading = math.atan2(x - e.x, e.z - z) end
			e.stride += traveled
			e.x, e.z = x, z
		end
	end
	local turn = (heading - e.yaw + math.pi) % (2 * math.pi) - math.pi
	e.yaw += math.clamp(turn, -12 * dt, 12 * dt)
	e.motion = math.clamp(e.motion + dt * (if e.stride > e.lastStride then 8 else -6), 0, 1)
	e.cooldown = math.max(0, e.cooldown - dt)
	if not canAttack or e.cooldown > 0 then return end
	if e.windup == 0 then event(self, "ready", e.x, 3, e.z, {id = e.id, gun = e.gun}) end
	local interval = Combat.windupTime[e.gun]
	e.windup = math.min(1, e.windup + dt / interval)
	-- Commit both angles at the glint. A late dodge works even if the
	-- player reaches cover before release.
	if armed and e.windup >= 0.75 and not e.lockYaw then
		e.lockYaw = heading
		event(self, "lock", e.x, EYES, e.z, {id = e.id})
	end
	if e.windup < 1 then return end
	if armed then
		e.windup, e.cooldown = 0, if e.enraged then .68 elseif e.armor or self.level.tempo then 0.94 else 1.52
		e.recoil = 1
		if not self.level.volley then e.ammo -= 1 end
		local horizontal = math.cos(e.aimPitch)
		fire(self, e.x, EYES, e.z, math.sin(heading) * horizontal, math.sin(e.aimPitch),
			-math.cos(heading) * horizontal, e.gun, e.id)
		e.lockYaw, e.relocate = nil, true
	else
		-- Keep the contact pose in the final live frame and on the tape.
		die(self, "strike", e)
	end
end

-- Every action gets a short, finite interval of world time, even when
-- movement ends in the same tick the action is taken.
-- Sample a smoothstep at fixed-step midpoints. Its integral is exactly half
-- the window. A shot clears the hand, then hangs about six studs away.
local function release(self, ticks)
	self.pulse = math.max(self.pulse, ticks)
	self.pulseLength = self.pulse
end

local function rate(self, dt, flow)
	if flow then
		self.pulse = 0
		return 1
	end
	local speed = math.max(self.speed, math.abs(self.eye - self.previousEye) / dt)
	local movement = if speed < 0.0001 then 0 else math.min(1, speed / SPEED)
	-- Launch runs the clock up to the apex. Ease out over the last bit
	-- of the climb, taking an exact final step even from a low platform.
	if self.vy > 0 then
		local rise = self.vy / GRAVITY
		movement = math.max(movement, math.min(1, math.sqrt(rise / 0.09), rise / dt))
	end
	if self.pulse == 0 then return movement end
	local t = (self.pulse - 0.5) / self.pulseLength
	self.pulse -= 1
	return math.max(movement, t * t * (3 - 2 * t))
end

local function stance(self, dt, ix, iz, low)
	local moving = ix ~= 0 or iz ~= 0
	if self.airborne or not low or not moving then
		self.slide = 0
	elseif self.crouch == 0 and self.speed >= SPEED * 0.78 then
		self.slide = 1
		event(self, "slide", self.x, 0.15, self.z)
	else
		self.slide = math.max(0, self.slide - dt / SLIDE)
	end
	-- Fixed-duration smoothstep, with an exact stop at either end. The
	-- vertical distance spent getting low also advances the encounter.
	local u = math.clamp(self.crouch + (if low then dt / (22 * STEP) else -dt / (26 * STEP)), 0, 1)
	if u < EPS then u = 0 elseif u > 1 - EPS then u = 1 end
	self.crouch = u
	local bend = u * u * (3 - 2 * u)
	self.eye = self.feet + EYES + (LOW_EYES - EYES) * bend
	return SPEED - (SPEED - WALK_LOW) * bend * (1 - self.slide)
end

local function stepHeight(self, dt)
	if not self.airborne and self.feet == 0 then return end
	local floor = support(self.level, self.x, self.z, self.feet)
	if not self.airborne and floor == self.feet then return end
	self.airborne = true
	local y = self.feet + (self.vy - GRAVITY * dt / 2) * dt
	self.vy -= GRAVITY * dt
	if math.abs(self.vy) < EPS then self.vy = 0 end
	if y <= floor and self.vy <= 0 then
		local speed = math.sqrt(math.max(0, self.vy^2 - 2 * GRAVITY * (floor - y)))
		y, self.vy, self.airborne = floor, 0, false
		event(self, "land", self.x, floor, self.z, { speed = speed })
	end
	self.eye += y - self.feet
	self.feet = y
end

-- Both grips share a recovery deadline. Drawing cannot skip the tail of
-- a heavy shot and the primary still recharges while it's stowed.
type Loadout = {
	x:number,eye:number,z:number,events:{{[string]:unknown}},weapon:string,stowed:string?,sustained:boolean,
	zenith:number?,solar:number,draw:number,winding:number,recovery:number,marks:{unknown}?,charge:number,
}
local function swap(self: Loadout, pattern: string?): boolean
	if self.weapon == "noon" then
		self.weapon,self.stowed = pattern or self.stowed or "pulse",nil
		if self.zenith==0 then self.zenith=nil end
	elseif self.zenith or self.solar>0 then
		self.stowed,self.weapon = self.weapon,"noon"
	else
		return false
	end
	self.draw = 1
	self.sustained = false
	self.recovery = math.max(self.recovery,20*STEP)
	event(self,"swap",self.x,self.eye,self.z,{gun=self.weapon})
	return true
end

-- Before setting the first Triptych direction, turn its light into
-- three pairs on a separate dial. Noon keeps its ordinary reserve.
local function wind(self: Loadout): boolean
	if not self.marks or #self.marks>0 or self.zenith~=nil then return false end
	self.marks,self.charge,self.sustained=nil,0,false
	self.zenith,self.winding=6,1
	if self.weapon~="noon" then swap(self) end
	self.recovery=(WIND+self.draw*20)*STEP
	event(self,"wind",self.x,self.eye,self.z,{stage=0})
	return true
end

local function stepHands(self, dt: number): ()
	if self.phase == "dead" or self.phase == "won" then return end
	self.recovery = math.max(0, self.recovery - dt)
	if self.handling and self.handling.age<1 then self.handling.age=math.min(1,self.handling.age+dt) end
	if self.winding>0 and self.draw==0 then
		local left=math.round(self.winding*WIND)-1
		self.winding=left/WIND
		local stage=if left==119 then 1 elseif left==88 then 2 elseif left==69 then 3
			elseif left==50 then 4 elseif left==29 then 5 elseif left==0 then 6 else nil
		if stage then event(self,"wind",self.x,self.eye,self.z,{stage=stage}) end
	end
	Holster.advance(self,dt)
	if self.draw>0 then
		local ticks=if self.exchange then self.exchange.ticks else 20
		self.draw-=dt/(ticks*STEP)
		if self.draw<EPS then self.draw,self.exchange=0,nil end
	end
	if self.weapon=="noon" and (self.zenith or self.solar)==0 and self.recovery<=EPS then swap(self) end
	self.precision.flash = math.max(0, self.precision.flash - dt)
	if self.refill > 0 then
		self.refill = math.max(0, self.refill - dt)
		if self.refill <= EPS then
			self.ammo, self.refill = self.capacity, 0
			self.refills += 1
			event(self, "charged", self.x, self.eye, self.z)
		end
	end
end

function Combat:_step(dt: number, ix: number, iz: number, flow: boolean?, low: boolean?): ()
	if self.phase == "dead" or self.phase == "won" then return end
	local speed = stance(self, dt, ix, iz, low)
	local dvx, dvz = ix * speed - self.vx, iz * speed - self.vz
	local dv = length(dvx, dvz)
	if dv > 0 then
		local acceleration = if ix == 0 and iz == 0 then 135 else 105 - 65 * self.slide
		local gain = math.min(1, acceleration * dt / dv)
		self.vx, self.vz = self.vx + dvx * gain, self.vz + dvz * gain
	end
	local x, z = move(self, self, self.vx * dt, self.vz * dt)
	self.vx, self.vz = (x - self.x) / dt, (z - self.z) / dt
	self.speed = length(self.vx, self.vz)
	if self.speed < WALK_LOW then self.slide = 0 end
	if self.handling then
		local ready=self.draw==0 and self.zoom==0 and (if self.weapon=="noon" then (self.zenith or self.solar)>0 else self.ammo>0 or self.chord==3)
		Handling.move(self.handling,self.vx,self.vz,self.speed,self.slide,self.airborne,self.feet,ready)
	end
	self.clock = rate(self, dt, flow)
	if self.sustained then self.clock = math.max(self.clock, 0.72) end
	if self.speed > 0 then crossPane(self,x,z) end
	self.x, self.z = x, z
	local worldDt = dt * self.clock
	if worldDt > 0 then
		self.worldTime += worldDt
		stepHeight(self, worldDt)
		local seal = self.level.seal
		if seal and not self.sealed and self.phase == "play" and self.feet >= seal.y - 0.1
			and length(seal.x - self.x, seal.z - self.z) <= 1.65 then
			self.sealed, self.folds = true, self.folds + 1
			event(self, "seal", seal.x, seal.y + 1.1, seal.z)
		end
		if self.waveDelay then
			self.waveDelay -= worldDt / WAVE_LEAD
			local planned = planWave(self.level, self.x, self.z, self.arrivals, self.enemies)
			if planned ~= self.arrivals then
				self.arrivals = planned
				self.waveDelay = math.max(self.waveDelay, 0.2 / WAVE_LEAD)
			end
			if self.waveDelay <= 0 then startWave(self) end
		end
		for _, e in self.enemies do
			stepEnemy(self, e, worldDt)
			if self.phase == "dead" then return end
		end
		if next(self.suns) then stepSuns(self) end
		if self.surges then stepSurges(self,worldDt) end
		stepShots(self, worldDt)
		if self.phase == "dead" then return end
		stepDrops(self, worldDt)
	end
	if self.phase == "exit" and not self.airborne then
		-- A player can cross one threshold sideways to reach the other.
		-- Take a route only on a deliberate step into the far wall.
		if self.level.gates and (self.worldTime == self.exitTime or iz > -0.35) then return end
		for i, exit in self.level.gates or {self.level.exit} do
			if length(self.x - exit.x, self.z - exit.z) > 2.2 then continue end
			self.phase, self.clock, self.speed, self.exitChoice = "won", 0, 0, i
			self.burst=nil
			event(self, "won", self.x, self.eye, self.z, {door = i})
			break
		end
	end
end

-- A tap during the last twelve recharge ticks belongs to the next
-- shot. Preserve at most one tap, and use the live aim at release.
function Combat:closing()
	return self.level.volley and self.weapon~="noon" and self.ammo==0
		and not (self.weapon=="pulse" and self.chord==3)
		and self.refill>0 and self.refill<=12*STEP+EPS
end

type Aim = { x: number, y: number, z: number }
type Burst = {id:number,beat:number,hits:number,aim:Aim,due:number}
type PulseState = {
	burst:Burst?, shotsFired:number, lastId:number, chord:number, recovery:number,
	ammo:number, refillLength:number, refill:number, overprint:boolean,
	item:{ticks:number,empty:number,refill:number}, x:number, eye:number, z:number,
}
-- Cadence spends a cell on each release, not at the start of the burst.
-- The first ray fixes the next trigger deadline. The other two use the
-- current hand pose even if the player has already let the trigger go.
local function beat(self: PulseState, dx:number, dy:number, dz:number): ()
	local b=self.burst
	local chorus=self.chord==3
	if not chorus then
		self.ammo-=1
		self.refillLength=if self.ammo==0 then self.item.empty else self.item.refill
		self.refill=self.refillLength
	end
	b.beat+=1
	b.due=8
	release(self,if self.overprint then 28 else patterns.pulse.release)
	fire(self,self.x,self.eye,self.z,dx,dy,dz,"pulse",nil)
	if b.beat==3 or (not chorus and self.ammo==0) then self.burst=nil end
end

local function beginBurst(self: PulseState,dx:number,dy:number,dz:number): ()
	local ticks=self.item.ticks
	self.burst={id=self.lastId+1,beat=0,hits=0,due=0,aim={x=dx,y=dy,z=dz}}
	self.recovery=(if self.chord==3 then math.round(ticks*.8) else ticks)*STEP
	beat(self,dx,dy,dz)
end

local function follow(self: PulseState, aim:Aim?): ()
	local b=self.burst
	b.due-=1
	if b.due>0 then return end
	local dir=aim or b.aim
	local n=distance3(dir.x,dir.y,dir.z)
	if n<EPS then dir,n=b.aim,1 end
	self.shotsFired+=1
	beat(self,dir.x/n,dir.y/n,dir.z/n)
end

type Motion = { x: number, z: number, flow: boolean?, low: boolean?, aim: Aim? }
function Combat:advance(dt: number, intent: Motion,
	queued: Aim?, held: Aim?, responseDt: number?): boolean
	-- A brief hit pause holds the room only. Both clocks still tick at
	-- 120 Hz, with separate fractional remainders. Never let impact length
	-- or the number of rendered frames change the emitter's cadence.
	dt = math.clamp(dt, 0, .25)
	local elapsed = if self.level.volley and responseDt then math.clamp(responseDt, dt, .25) else dt
	if self.handling and self.phase~="dead" and self.phase~="won" then
		local frame=if self.weapon=="noon" then 5 elseif self.item then self.item.frame else 0
		Handling.look(self.handling,elapsed,intent.aim,frame)
	end
	if self.marks then
		-- Only the sight can move. No firing, recharge or physics ticks
		-- accumulate while composing, including on a held trigger.
		self.zoom = Lens.sample(self,elapsed,0)
		if self.handling then self.handPose=Handling.sample(self.handling,self.handRemainder/STEP) end
		return false
	end
	-- Winding consumes hand ticks, even on a stalled frame. The room
	-- resumes only for the fraction beyond the last tick of the turn.
	if self.winding>0 then
		local pause=(self.winding*WIND+self.draw*20)*STEP-self.handRemainder
		dt=math.clamp(elapsed-pause,0,dt)
	end
	local ix, iz = intent.x or 0, intent.z or 0
	local mag = length(ix, iz)
	if mag > 1 then ix, iz = ix / mag, iz / mag end
	local trigger:Aim? = if self.level.volley then held else nil
	local startedNoon = self.weapon == "noon"
	if not trigger then self.sustained = false end

	-- The pause occupies the start of a frame. Interleave deadlines so a
	-- shot cannot fly during the hold, or cross a figure before release.
	-- Advance the lens continuously between ticks, charging each
	-- fraction to the button state that actually occupied it. Keep
	-- shot timing and the refill itself on the fixed hand clock.
	local past = self.handRemainder
	local handsAt = STEP - past
	local roomAt = elapsed - dt + STEP - self.accumulator
	while math.min(handsAt, roomAt) <= elapsed + EPS do
		local hands = handsAt <= roomAt + EPS and handsAt <= elapsed + EPS
		local room = roomAt <= handsAt + EPS and roomAt <= elapsed + EPS
		if hands then
			if self.phase~="dead" and self.phase~="won" then
				self.zoom = Lens.sample(self, STEP - past, past)
			end
			past = 0
			stepHands(self, STEP)
			if startedNoon and self.weapon ~= "noon" then
				queued,trigger = nil,nil
			end
			handsAt += STEP
		end
		if room then
			self.previousX, self.previousZ = self.x, self.z
			self.previousEye, self.previousFeet = self.eye, self.feet
			self.previousTime = self.worldTime
			self:_step(STEP, ix, iz, intent.flow, intent.low)
			roomAt += STEP
		end
		-- Tied deadlines preserve the original motion-before-fire order.
		if hands and self.burst then follow(self,intent.aim or trigger or queued) end
		if hands and self.recovery <= EPS and (queued or trigger) and not self:closing() then
			local fired = self:act("primary", queued or trigger)
			if fired and trigger then self.sustained = true end
			queued = nil
		end
		if hands and self.handling then Handling.stepPose(self.handling) end
	end
	self.handRemainder = math.max(0, elapsed + STEP - handsAt)
	-- Sample the moving hands between deadlines. Keep the firing gate on
	-- fixed ticks even on displays faster than the simulation.
	local ticks=if self.exchange then self.exchange.ticks else 20
	self.handDraw=if self.draw>0 then math.max(0,self.draw-self.handRemainder/(STEP*ticks)) else nil
	if self.handling then self.handPose=Handling.sample(self.handling,self.handRemainder/STEP) end
	self.handWind=if self.winding>0 and self.draw==0 then math.max(0,self.winding-self.handRemainder/(STEP*WIND)) else nil
	if self.handRemainder>past and self.phase~="dead" and self.phase~="won" then
		self.zoom = Lens.sample(self,self.handRemainder-past,past)
	end
	self.accumulator = math.max(0, elapsed + STEP - roomAt)
	local alpha = self.accumulator / STEP
	self.blend = if self.clock == 0 then 1 else alpha
	self.renderTime = self.previousTime + (self.worldTime - self.previousTime) * self.blend
	self.renderX = self.previousX + (self.x - self.previousX) * alpha
	self.renderZ = self.previousZ + (self.z - self.previousZ) * alpha
	self.renderEye = self.previousEye + (self.eye - self.previousEye) * alpha
	return queued ~= nil
end

function Combat:grabTarget(dir)
	if self.level.volley then return nil end
	if self.phase == "won" or self.phase == "dead" then return nil end
	local bestScore, best = INF, nil
	for _, d in self.drops do
		local ox, oz = d.x - self.x, d.z - self.z
		local depth = length(ox, oz)
		local facing = (ox * dir.x + oz * dir.z) / math.max(depth, EPS)
		if depth <= 6.6 and math.abs(self.eye - d.y) <= 5 and (depth <= 2.8 or facing >= 0.45)
			and solidAt(self.level, self.x, self.eye, self.z, ox, d.y - self.eye, oz) == INF then
			local score = depth - 1.45 * facing + (if d.ammo == 0 then 6 else 0)
			if score < bestScore then best, bestScore = d, score end
		end
	end
	return best
end

local function grab(self, dir)
	local best = self:grabTarget(dir)
	if not best then return false end
	self.drops[best.id] = nil
	if self.weapon ~= "fists" then
		if self.feet > 0 then
			drop(self, self.x, self.eye, self.z, self.weapon, self.ammo, self.vx * 0.4, self.vy, self.vz * 0.4)
		else
			drop(self, self.x, GUN_FLOOR, self.z, self.weapon, self.ammo)
		end
	end
	self.weapon, self.ammo, self.recovery = best.gun, best.ammo, 0.08
	event(self, "grab", best.x, best.y, best.z, {id = best.id, caught = best.moving and best.loose})
	return true
end

function Combat:threat(shot)
	if not shot.hostile then return nil end
	return contactTime(self, shot.x, shot.y, shot.z, shot.dx, shot.dy, shot.dz, shot.enemyId)
end

-- A tracking attack can still turn. Once the glint opens, only alert
-- for paths that would reach the player, including both edges of a fan.
function Combat:chargeThreat(e)
	if not e.lockYaw then return true end
	local side = if e.gun == "prism" then 1 else 0
	local horizontal = math.cos(e.aimPitch)
	for i = -side, side do
		local yaw = e.lockYaw + i * PRISM_SPREAD
		if contactTime(self, e.x, EYES, e.z, math.sin(yaw) * horizontal,
			math.sin(e.aimPitch), -math.cos(yaw) * horizontal, e.id) then return true end
	end
	return false
end

-- A parry takes priority over a punch only if the round is approaching within reach.
function Combat:returnTarget(dir)
	if self.weapon ~= "fists" or self.recovery > EPS then return nil end
	local closest, target = 7, nil
	for _, shot in self.shots do
		if not shot.hostile then continue end
		local x, y, z = shot.x - self.x, shot.y - self.eye, shot.z - self.z
		local distance = distance3(x, y, z)
		if distance > closest or x * shot.dx + y * shot.dy + z * shot.dz >= 0 then continue end
		if dir.x * x + (dir.y or 0) * y + dir.z * z < 0.82 * distance then continue end
		if solidAt(self.level, self.x, self.eye, self.z, x, y, z) == INF
			and firstEnemy(self, self.x, self.eye, self.z, x, y, z, INF, nil, shot.enemyId) == INF then
			closest, target = distance, shot
		end
	end
	return target
end

-- The prompt and the strike must agree, including when a wall is in the way.
function Combat:strikeTarget(dir)
	local vx, vy, vz = dir.x * 4.55, dir.y * 4.55, dir.z * 4.55
	local t = solidAt(self.level, self.x, self.eye, self.z, vx, vy, vz)
	local reach, e = firstEnemy(self, self.x, self.eye, self.z, vx, vy, vz, t, 1.12)
	local fraction = math.min(1, reach)
	return e, vx * fraction, vy * fraction, vz * fraction
end

-- Fold only moves the player. The clock, projectiles, equipment and
-- enemies stay where they are. Never sweep a body across the gap.
function Combat:foldAction()
	if self.folds == 0 then return nil end
	local mark = self.anchor
	if not mark then return if self.airborne then "LAND" else "MARK" end
	if distance3(mark.x - self.x, mark.y - self.feet, mark.z - self.z) < 1 then return "CANCEL" end
	for _, e in self.enemies do
		if length(mark.x - e.x, mark.z - e.z) < SPACING then return "BLOCKED" end
	end
	return "FOLD"
end

local function fold(self)
	local action = self:foldAction()
	if action == "MARK" then
		self.anchor = {x = self.x, y = self.feet, z = self.z}
		event(self, "mark", self.x, self.feet, self.z)
	elseif action == "CANCEL" then
		self.anchor = nil
		event(self, "unmark", self.x, self.feet, self.z)
	elseif action == "FOLD" then
		local mark = self.anchor
		local from = {x = self.x, y = self.eye, z = self.z}
		self.anchor, self.folds = nil, self.folds - 1
		self.eye = self.eye - self.feet + mark.y
		self.x, self.z, self.feet = mark.x, mark.z, mark.y
		self.previousX, self.previousZ, self.previousFeet, self.previousEye = self.x, self.z, self.feet, self.eye
		self.renderX, self.renderZ, self.renderEye = self.x, self.z, self.eye
		self.speed, self.vx, self.vz, self.vy, self.slide, self.airborne = 0, 0, 0, 0, 0, false
		if self.handling then
			-- Preserve the step count, but do not carry lateral momentum
			-- across a Fold or draw a footfall across the gap on replay.
			self.handPose=Handling.fold(self.handling)
		end
		-- A teleport never counts as passing through the incoming line.
		for _,shot in self.shots do shot.danger,shot.near=nil,nil end
		event(self, "fold", self.x, self.eye, self.z, {from = from})
	else
		return false
	end
	return true
end

-- Triptych costs four charges. Each click stores one direction, never
-- a target id. A moving figure can still dodge or cross a planned line.
local function compose(self, dir: Aim): boolean
	local n = distance3(dir.x,dir.y,dir.z)
	if n < EPS then return false end
	local d = {x=dir.x/n,y=dir.y/n,z=dir.z/n}
	table.insert(self.marks, d)
	local index = #self.marks
	event(self, "compose", self.x, self.eye, self.z, {index=index})
	if index < 3 then return true end
	self.charge = 0
	self.triptychs += 1
	self.recovery = .23
	release(self, 32)
	for _, aim in self.marks do
		self.shotsFired += 1
		fire(self,self.x,self.eye,self.z,aim.x,aim.y,aim.z,"triptych",nil)
	end
	self.marks = nil
	event(self, "triptych", self.x, self.eye, self.z)
	return true
end

function Combat:act(kind: string, dir: Aim?): boolean
	if kind == "retry" then
		self:reset()
		return true
	end
	if self.phase == "won" or self.phase == "dead" then return false end
	if self.level.volley then
		if self.winding>0 then return false end
		if kind == "compose" then
			if self.marks then
				self.marks = nil
				event(self,"cancel",self.x,self.eye,self.z)
				return true
			end
			if self.draw > 0 or self.charge < 4 or self.phase ~= "play" then return false end
			self.marks, self.sustained, self.burst = {}, false, nil
			event(self,"compose",self.x,self.eye,self.z,{index=0})
			return true
		end
		if self.marks then
			if kind=="noon" then return wind(self) end
			if kind ~= "primary" or not dir then return false end
			return compose(self,dir)
		end
		if kind=="switch" then
			if not Holster.exchange(self) then return false end
			event(self,"swap",self.x,self.eye,self.z,{gun=self.weapon, frame=self.item.frame, ticks=self.exchange.ticks})
			return true
		end
		if kind == "noon" then
			if self.draw>0 then return false end
			if swap(self) then
				self.burst=nil
				return true
			end
			event(self,"emptySun",self.x,self.eye,self.z)
			return false
		end
		if kind == "bank" or kind == "prism" then
			if self.draw>0 then return false end
			if self.weapon == "noon" then return swap(self,kind) end
			self.burst=nil
			self.weapon = if self.weapon == kind then "pulse" else kind
			event(self, "pattern", self.x, self.eye, self.z, {gun = self.weapon})
			return true
		end
		if kind == "grab" or kind == "throw" then return false end
	end
	if kind == "fold" then return fold(self) end
	if kind == "jump" then
		if self.airborne or self.feet >= APEX then return false end
		-- One absolute ceiling keeps every launch clear of the suspended art.
		self.vy = math.sqrt(2 * GRAVITY * (APEX - self.feet))
		self.airborne, self.slide = true, 0
		event(self, "jump", self.x, self.feet, self.z, { speed = self.vy })
		return true
	end
	if not dir then return false end
	local dx, dy, dz = dir.x, dir.y, dir.z
	local n = distance3(dx, dy, dz)
	if n < EPS then return false end
	dx, dy, dz = dx / n, dy / n, dz / n
	if kind == "grab" then return grab(self, {x = dx, z = dz}) end
	if kind == "throw" then
		if self.weapon == "fists" then return false end
		local d = drop(self, self.x, self.eye, self.z, self.weapon, self.ammo, dx * 45, dy * 45 + 3, dz * 45)
		d.thrown = true
		release(self, 20)
		self.weapon, self.ammo, self.recovery = "fists", 0, 0.1
		event(self, "throw", d.x, d.y, d.z, {id = d.id, dx = dx, dy = dy, dz = dz})
		return true
	end
	if kind ~= "primary" or self.recovery > EPS then return false end
	if self.level.volley then
		local noon = self.weapon == "noon"
		local chorus = self.chord==3 and self.weapon=="pulse"
		if not chorus and (if noon then self.zenith or self.solar else self.ammo) == 0 then return false end
		if self.phase == "exit" then
			local danger = false
			for _, s in self.shots do
				if s.hostile then
					danger = true
					break
				end
			end
			if not danger and not next(self.chimes) then return false end
		end
		self.shotsFired += 1
		if noon then
			if self.zenith then
				self.zenith -= 1
				self.recovery = 24*STEP
				release(self,22)
			else
				self.solar -= 1
				self.recovery = 45*STEP
				release(self,34)
			end
			fire(self,self.x,self.eye,self.z,dx,dy,dz,"noon",nil)
			return true
		end
		local pattern = patterns[self.weapon]
		local item = self.item
		if self.weapon=="pulse" and item and item.frame==6 then
			beginBurst(self,dx,dy,dz)
			return true
		end
		if chorus then
			-- The other patterns keep sharing their actual reserve. The
			-- echo runs independently until this room's threshold.
			local ticks = math.max(8,math.round((if item then item.ticks else pattern.ticks)*.8))
			self.recovery = ticks*STEP
			release(self,if self.overprint then 28 else pattern.release)
			fire(self,self.x,self.eye,self.z,dx,dy,dz,"pulse",nil)
			return true
		end
		self.ammo -= 1
		self.refillLength = if self.ammo == 0 then .58 else .74
		local ticks = pattern.ticks
		if item then
			self.refillLength = if self.ammo == 0 then item.empty else item.refill
			if self.weapon == "pulse" then ticks = item.ticks
			elseif self.weapon == "prism" and item.frame == 3 then ticks = 25 end
			if self.weapon ~= "pulse" and item.mod == 4 then ticks -= 2 end
		end
		self.refill, self.recovery = self.refillLength, ticks * STEP
		release(self, if self.overprint and self.weapon == "pulse" then 28 else pattern.release)
		fire(self, self.x, self.eye, self.z, dx, dy, dz, self.weapon, nil)
		return true
	end
	if self.weapon ~= "fists" then
		if self.ammo == 0 then
			self.recovery = 0.2
			event(self, "dry", self.x, self.eye, self.z)
			return true
		end
		self.ammo -= 1
		self.shotsFired += 1
		release(self, 16)
		self.recovery = if self.weapon == "prism" then 0.44 else 0.24
		fire(self, self.x, self.eye, self.z, dx, dy, dz, self.weapon, nil)
	else
		local aim = {x = dx, y = dy, z = dz}
		local shot = self:returnTarget(aim)
		if shot then
			release(self, 16)
			shot.hostile, shot.returned = false, true
			shot.ox, shot.oy, shot.oz = shot.x, shot.y, shot.z
			shot.dx, shot.dy, shot.dz = dx, dy, dz
			self.recovery, self.returns = 0.16, self.returns + 1
			event(self, "return", shot.x, shot.y, shot.z, {id = shot.id, dx = dx, dy = dy, dz = dz})
			return true
		end
		local e, vx, vy, vz = self:strikeTarget(aim)
		cutGlass(self, self.x, self.eye, self.z, vx, vy, vz, 0.1)
		self.recovery = 0.25
		event(self, "punch", self.x, self.eye, self.z, {hit = e ~= nil, dx = dx, dy = dy, dz = dz})
		if e then
			release(self, 12)
			if e.gun ~= "fists" then
				stagger(self, e)
			else
				kill(self, e, {
					x = self.x + vx, y = self.eye + vy, z = self.z + vz,
					dx = dx, dy = dy, dz = dz, melee = true,
				})
			end
		end
	end
	return true
end

return Combat
