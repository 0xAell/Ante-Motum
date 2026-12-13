-- Night Shift owns a route and banked totals. A room is a pure function
-- of its entry ticket, so trying again never rerolls a bad opening.
local Card=if script then require(script.Parent:WaitForChild("Timecard")) else require("./Timecard")
local Shift = {}
Shift.__index = Shift
Shift.chapter = Card.length
Shift.window = 1.65

-- Payroll opens every new shift. The two rows of counters
-- channel the approach toward the office's clock terminal.
local loom = {
	title = "Payroll", scene = "loom",
	spawn = {x = 0, z = 16, yaw = 0},
	bounds = {minX = -19, maxX = 19, minZ = -25, maxZ = 21},
	exit = {x = 0, z = -22.5},
	walls = {
		{x = -7, z = 7, w = 6.5, d = 2.2, h = 2.15, finish = "bed"},
		{x = 7, z = 7, w = 6.5, d = 2.2, h = 2.15, finish = "bed"},
		{x = -11, z = -1.1, w = 3, d = 6, h = 5.2, finish = "spool"},
		{x = 11, z = -1.1, w = 3, d = 6, h = 5.2, finish = "spool"},
		{x = 0, z = -3, w = 4.8, d = 3, h = 2.4, finish = "bed"},
		{x = -6.8, z = -12, w = 4, d = 4, h = 4.8, finish = "spool"},
		{x = 6.8, z = -12, w = 4, d = 4, h = 4.8, finish = "spool"},
	},
	panes = {
		{x = 0, z = 7, w = 7.5, d = 0.08, h = 4.85},
		{x = -6, z = -3, w = 7.1, d = 0.08, h = 5.1},
		{x = 6, z = -3, w = 7.1, d = 0.08, h = 5.1},
	},
	drops = {
		{x = -1.25, z = 11.9, gun = "pistol", ammo = 3},
		{x = 13.6, z = 5.2, gun = "prism", ammo = 2},
	},
	waves = {
		{{x = 0, z = 2, gun = "pistol"}, {x = -12, z = 13}, {x = 13, z = 8}},
		{{x = 3.4, z = -11, gun = "prism"}, {x = -8, z = -8}, {x = -15, z = 6}},
		{{x = -3, z = -18, gun = "pistol"}, {x = 15, z = -12, gun = "pistol"},
			{x = -15, z = -14}, {x = 5, z = 15}},
	},
}

local contracts = {
	relay = {name = "Relay", hint = "Switch patterns to keep a shot chain alive."},
	rush = {name = "Tempo", hint = "Red volleys arrive more often. Shoot them out."},
	glass = {name = "Glass", hint = "Extra panes divide the floor. Break through."},
	split = {name = "Prisms", hint = "Every ranged attack splits into three."},
	dry = {name = "Shell", hint = "Break the red shell in two hits or one through the center."},
	swift = {name = "Overlap", hint = "The next wave arrives before the last figure falls."},
}

local function random(seed)
	local state = seed % 2147483646 + 1
	return function(n)
		state = (state * 48271) % 2147483647
		return state % n + 1
	end
end

-- Existing chapter codes use 6 for Payroll. Lift follows it in Night
-- Shift, while the individual room selector skips the exclusive opener.
local function room(levels, index)
	if index == 6 then return loom end
	return levels[if index > 6 then index - 1 else index]
end

local function copy(list, sign)
	local result = {}
	for i, item in list do
		local clone = table.clone(item)
		clone.x *= sign
		result[i] = clone
	end
	return result
end

-- A chapter ticket contains the first room, rule, layout seed and perk.
-- It is a route shortcut, never a claim on a score or a saved inventory.
local names = {"relay", "rush", "glass", "dry", "split", "swift"}
local plates = {"Two Folds per room", "Longer chains", "+4 energy cells", "Kills restore energy",
	"Open with Overprint","Start with +2 Power","Open with Corona"}
local function checkDigit(value)
	local sum = 0
	for i = 1, 9 do
		sum += (value % 10) * (if i % 2 == 0 then 1 else 3)
		value = math.floor(value / 10)
	end
	return sum % 10
end

-- The original interleaved codes retain all six room IDs. Lift
-- and Shuttle each use a contiguous block of 1,000 chapters.
local block = 1000 * 4096
local function encode(chapter, ticket, plate)
	if chapter > 1000 then return nil end
	local n = (chapter - 1) * 4096 + ticket.seed % 4096
	n = if ticket.index >= 7 then (ticket.index-1)*block + n else n * 6 + ticket.index - 1
	n = n * 6 + table.find(names, ticket.rule) - 1
	n = n * 5 + (if plate>=5 then 0 else plate)
	return string.format("%09d%d", n, checkDigit(n))
end

-- A filed employee can be revisited from the title. This fills the
-- normal keypad, with a fresh score and no earned stamps in the chapter.
function Shift.revisit(id:number)
	assert(id>=1 and id<=Card.size)
	return encode(id,{index=6,seed=845,rule="relay"},if id==1 then 0 else 1)
end

function Shift.load(code)
	if #code ~= 10 or not string.match(code, "^%d+$") then return nil end
	local n = tonumber(string.sub(code, 1, 9))
	if checkDigit(n) ~= tonumber(string.sub(code, 10)) then return nil end
	local plate = n % 5
	n = math.floor(n / 5)
	local rule = n % 6 + 1
	n = math.floor(n / 6)
	local index = if n >= block*6 then math.floor(n/block)+1 else n%6+1
	if index>8 then return nil end
	n = if index>=7 then n%block else math.floor(n/6)
	local chapter = math.floor(n / 4096) + 1
	if chapter > 1000 then return nil end
	if chapter == 1 and (index ~= 6 or rule ~= 1 or plate ~= 0) then return nil end
	if chapter > 1 and plate == 0 then plate = Card.benefit(chapter) end
	local shift = Shift.new(n % 4096)
	shift.ticket.index, shift.ticket.rule, shift.ticket.risk = index, names[rule], rule > 3
	shift.number, shift.plate, shift.code = 1 + (chapter - 1) * Shift.chapter, plate, code
	return shift
end

function Shift:nextCode()
	if not self.options then return nil end
	return encode(self:chapterNumber() + 1, self.next, self.options[self.choice])
end

function Shift:plateName()
	return plates[if self.options then self.options[self.choice] else self.plate]
end

function Shift.new(seed)
	local ticket = {index = 6, seed = seed % 4096, rule = "relay", risk = false}
	return setmetatable({
		number = 1, score = 0, seals = 0, chapterSeals = 0, punches = 0, peak = 1, clears = 0, losses = 0,
		ticket = ticket, plate = 0, code = encode(1, ticket, 0),
		seen = {}, gear = nil,
	}, Shift)
end

-- The same chapter can be compared across clients without a server or
-- account. Milliseconds, timezone and session start never enter the ticket.
function Shift.daily(unix, chapter)
	local day = math.floor(unix / 86400)
	local seed = day * 1723 + 907
	if not chapter or chapter == 1 then return Shift.new(seed).code end
	-- Returning staff rotate through all eight departments. Start with
	-- a blue-door rule and the same basic perk as an explicit revisit.
	local ticket = {
		index = (day + chapter - 2) % 8 + 1,
		rule = names[(day + chapter - 2) % 3 + 1],
		seed = seed,
	}
	return encode(chapter, ticket, 1)
end

function Shift:chapterNumber()
	return math.ceil(self.number / Shift.chapter)
end

-- Both doors offer a room we have not seen this chapter. At the
-- chapter boundary exclude the room the player has just left.
local function gates(self, levels, level, roll)
	local pool = {}
	-- Keep both introductory choices on existing opening codes.
	-- The train enters the draw on the following floor.
	local last=if self.number==1 then math.min(7,#levels+1) else #levels+1
	for i = 1, last do
		if i ~= self.ticket.index and (self.number % Shift.chapter == 0 or not self.seen[i]) then
			table.insert(pool, i)
		end
	end
	local pair = {}
	for side, rules in {{"relay", "rush", "glass"}, {"dry", "split", "swift"}} do
		local index = table.remove(pool, roll(#pool))
		local rule = rules[roll(#rules)]
		if rule == self.ticket.rule then rule = rules[assert(table.find(rules, rule)) % #rules + 1] end
		local x = (if side == 1 then -1 else 1) * math.min(8, level.bounds.maxX - 5)
		local destination = room(levels, index)
		pair[side] = {
			x = x, z = level.exit.z, index = index, seed = roll(2147483645),
			title = destination.title, scene = destination.scene, rule = rule, label = contracts[rule].name, risk = side == 2,
		}
	end
	for _,gate in pair do gate.job=Card.job(self.number+1,gate) end
	return pair
end

-- Keep each opening readable. One in three waves has a single runner.
-- Later slots fire on staggered beats. A red shell takes one extra hit.
local function volley(wave, phase, rule, number)
	for j, e in wave do
		local runner = j == #wave and #wave >= 3 and (phase + number) % 3 == 0 and rule ~= "split"
		if runner then
			e.gun = "fists"
		elseif rule == "split" or e.gun == "prism" then
			e.gun = "prism"
		else
			e.gun = "pistol"
		end
		e.shell = rule == "dry" or (not runner and (j + phase + number) % 3 == 0)
		e.ammo = nil
	end
	return wave
end

local prompts = {
	"Shoot the red figures. A center hit breaks the shell in one.",
	"Shoot a red shot to refill your energy.",
	"Dodge at the gold brackets to arm a countershot.",
	"Rebound Bank around the cabinets.",
	"Fire through the glass between the cabinets.",
	"Strafe right. Line up three figures for Overprint.",
	"Shoot the hanging gold diamond. Catch two figures for Overprint.",
}

-- The front trio spans an open Prism. The rear trio fits a focused
-- Meridian from the same spot or a wide fan from the nearer desk.
-- Only change the copied Pulse waves. Carbon keeps both side lanes.
local function totality(waves, dry)
	local front, rear = waves[1], waves[2]
	for i,side in {-1,1} do
		local outer = front[i+1]
		outer.x, outer.z, outer.shell = side*1.9, 4, dry
		if outer.gun=="fists" then outer.gun="pistol" end
	end
	front[1].shell = true
	local guards = {rear[#rear-1], rear[#rear]}
	-- Keep the two edge entrances in either second-wave layout.
	local trio = {{x=0, z=-5.5, gun="prism", shell=true}}
	for i,side in {-1,1} do
		local gun = if rear[i].gun=="prism" then "prism" else "pistol"
		table.insert(trio, {x=side*1.54,z=-9.4,gun=gun,shell=true})
	end
	for _,guard in guards do table.insert(trio,guard) end
	waves[2] = trio
end

function Shift.practice(source, index)
	local level = table.clone(source)
	level.volley, level.prompt = true, prompts[index]
	if source.scene=="press" then
		level.cantor = 1
		level.prompt = "Hit the red figure. Each pair of wings lost sounds a note."
	end
	level.waves, level.drops = {}, {}
	for i, wave in source.waves do
		level.waves[i] = volley(copy(wave, 1), i, "relay", index)
	end
	if source.scene=="eclipse" then
		totality(level.waves, false)
		level.prompt="Break two figures with one Prism to charge Corona."
	end
	return level
end

local function waves(source, sign, roll, ticket, number)
	local result = {}
	local closer = number % Shift.chapter == 0
	local count = if closer or number > 5 then 3 else 2
	local order = {1, 2, 3}
	if roll(2) == 2 then order[2], order[3] = 3, 2 end
	for i = 1, count do
		local wave = copy(source.waves[order[i]], sign)
		-- Hand-authored entrances stay clear of cover. The role that
		-- takes each entrance changes independently from the geometry.
		local offset = if i == 1 and number == 1 then 0 else roll(#wave) - 1
		for j, e in wave do
			local gun = source.waves[order[i]][(j + offset - 1) % #wave + 1].gun or "fists"
			if number >= 11 and gun == "pistol" and roll(3) == 1 then gun = "prism" end
			e.gun = gun
		end
		result[i] = volley(wave, i, ticket.rule, number)
		if source.scene == "skyline" and i == 1 and wave[#wave].gun == "fists" then
			-- Keep the opening diagonal intact while the player lines it up.
			wave[#wave].gun = "prism"
		end
	end
	if closer then
		local coda = copy(source.waves[1], sign)
		coda[1].gun = "prism"
		table.insert(result, volley(coda, 4, ticket.rule, number))
	end
	return result
end

-- Time between entrances belongs to the simulation. Give the first
-- handoff room to breathe and tighten the approach to the third floor.
-- Preserve the stagger in Overlap, including on a loaded ticket.
local pauses={{.62,.50},{.45,.41},{.38,.40},{.68,.55},{.44,.38,.63}}

function Shift:build(levels)
	local ticket = self.ticket
	local roll = random(ticket.seed)
	local source = room(levels, ticket.index)
	local level = table.clone(source)
	local sign = if roll(2) == 1 then -1 else 1
	level.mirror = sign < 0
	level.spawn = {x = source.spawn.x * sign, z = source.spawn.z, yaw = source.spawn.yaw * sign}
	level.walls = copy(source.walls, sign)
	level.panes = copy(source.panes, sign)
	if source.signals then level.signals=copy(source.signals,sign) end
	level.drops = {}
	level.volley, level.tempo = true, ticket.rule == "rush"
	level.waves = waves(source, sign, roll, ticket, self.number)
	if self.number==1 and ticket.rule~="dry" then
		for _,entry in level.waves[1] do entry.shell=false end
	end
	if source.scene=="eclipse" then totality(level.waves,ticket.rule=="dry") end
	level.gates = gates(self, levels, level, roll)
	level.night, level.risk, level.overlap = self.number, ticket.risk, ticket.rule == "swift"
	-- The third room always has a Cantor. Amber routes add one on
	-- other mid-chapter floors. Never overlap the two elite encounters.
	local floor = (self.number-1)%Shift.chapter+1
	if floor==3 or (ticket.risk and (floor==2 or floor==4)) then level.cantor=2 end
	level.contract, level.prompt = contracts[ticket.rule].name, contracts[ticket.rule].hint
	level.gear, level.plate = self.gear, self.plate
	level.gatePower=floor<Shift.chapter
	level.job=Card.job(self.number,ticket)
	level.case=Card.file(self:chapterNumber())
	level.floor=floor
	if not level.overlap then level.pauses=pauses[floor] end
	level.punches=self.punches
	level.overtime=self.number>Card.size*Card.length
	level.notice=if level.overtime then (if floor==Card.length then "FILED   /   "..level.case.pass.title
		else string.format("OVERTIME   /   %d OF %d",floor,Card.length))
		else level.case.notes[floor] or ("CLOCK OUT   /   "..level.case.name)
	if ticket.rule == "glass" then
		for _, side in {-1, 1} do
			table.insert(level.panes, {x = side * 4.2, z = level.bounds.minZ + 4.7, w = 8.4, d = 0.08, h = 4.6})
		end
	end
	-- Vary sightlines without moving the support footprint or making
	-- the movement graph narrower. Every room has a reachable low piece.
	local tall, low = {}, {}
	for _, w in level.walls do
		if w.h > 3.6 then table.insert(tall, w)
		else table.insert(low, w) end
	end
	if self.number > 1 and #tall > 0 then
		local w = tall[roll(#tall)]
		w.h, w.finish = 2.3, "bed"
		table.insert(low, w)
	end
	local seat = low[roll(#low)]
	level.seal = {x = seat.x, y = seat.h, z = seat.z}
	return level
end

local awards = { BREAK = 100, PULSE = 125, PRISM = 140, BANK = 245, SHELL = 65, BREACH = 325, DUET = 250,
	FAN = 180, TRIAD = 225, CORONA = 360, CHIME = 125, CHORUS = 400, CANTOR = 350, SWEEP = 225, SUNBURST = 240, NOON = 150, TRIPTYCH = 190, PRECISION = 175, SHATTER = 500,
	STREAK = 200, CLASH = 185, CROSS = 180, VAULT = 100, DUCK = 100, STAMP = 300, OVERPRINT = 200, COUNTER = 275 }
function Shift:resetRoom()
	self.window = if self.plate == 2 then 2.8 else Shift.window
	self.points, self.multiplier, self.chainTime, self.last = 0, 1, -10, nil
	self.high, self.done, self.lastGain = 1, false, 0
end

local function kind(e)
	if e.kind == "kill" then
		if e.crossfire then return "CROSS" end
		if e.cantor then return "CANTOR" end
		if e.curator then return "SHATTER" end
		if e.breach then return "BREACH" end
		if e.counter then return "COUNTER" end
		if e.line then return "OVERPRINT" end
		if e.banked then return "BANK" end
		if e.gun == "triptych" then return "TRIPTYCH" end
		if e.gun == "sunburst" then return "SUNBURST" end
		if e.gun == "signal" then return "SWEEP" end
		if e.gun == "noon" then return if e.critical then "PRECISION" else "NOON" end
		if e.critical then return "PRECISION" end
		if e.gun == "prism" then return "PRISM" end
		return if e.gun then "PULSE" else "BREAK"
	elseif e.kind=="armor" and e.breach then return "BREACH"
	elseif e.kind=="triad" then return "TRIAD"
	elseif e.kind=="duet" then return "DUET"
	elseif e.kind=="fan" then return if #e.points==3 then "CORONA" else "FAN"
	elseif e.kind == "chime" then return if e.count==3 then "CHORUS" else "CHIME"
	elseif e.kind == "shell" and not e.hostile then return "SHELL"
	elseif e.kind == "streak" then return "STREAK"
	elseif e.kind == "clash" then return "CLASH"
	elseif e.kind == "seal" then return "STAMP"
	elseif e.kind == "whizz" and e.underfoot then return "VAULT"
	elseif e.kind == "whizz" and e.overhead then return "DUCK" end
	return nil
end

function Shift:record(events)
	if self.done then return end
	for _, e in events do
		local action = kind(e)
		if action then
			if e.time - self.chainTime > self.window then self.multiplier = 1
			elseif action ~= self.last or (e.kind == "kill" and e.gun and not e.crossfire) then
				self.multiplier = math.min(5, self.multiplier + 1)
			end
			self.last, self.chainTime = action, e.time
			self.high = math.max(self.high, self.multiplier)
			local base = awards[action] + (if e.line then 100 * (e.line - 1) else 0)
			self.lastGain = base * self.multiplier * (if self.ticket.risk then 2 else 1)
			self.points += self.lastGain
		end
	end
end

function Shift:bank(sim)
	if self.done then return end
	self.done = true
	self.score += self.points
	if sim.sealed then
		self.seals += 1
		self.chapterSeals += 1
		self.punches=Card.punch(self.punches,(self.number-1)%Shift.chapter+1)
	end
	self.peak = math.max(self.peak, self.high)
	self.clears += 1
	self.next = table.clone(sim.level.gates[sim.exitChoice])
	if self.number % Shift.chapter == 0 then
		self.next.seed %= 4096
		local roll = random(self.next.seed)
		local pool = {1, 2, 3, 4}
		if self.plate > 0 and self.plate <= #pool then table.remove(pool, self.plate) end
		self.options, self.choice = {}, 1
		for _ = 1, 2 do
			table.insert(self.options, table.remove(pool, roll(#pool)))
		end
		if self.chapterSeals>=3 then
			self.options[3]=Card.benefit(self:chapterNumber()+1)
		end
	end
	self.gear = if sim.weapon then {gun = sim.stowed or sim.weapon,
		power = sim.gateShot and sim.gateShot.power or nil} else nil
end

function Shift:advance()
	assert(self.done and self.next)
	if self.options then
		table.clear(self.seen)
		self.chapterSeals, self.punches = 0, 0
		self.code, self.plate = self:nextCode(), self.options[self.choice]
		self.options, self.choice, self.gear = nil, nil, nil
	else
		self.seen[self.ticket.index] = true
	end
	self.number += 1
	self.ticket, self.next = self.next, nil
	self:resetRoom()
end

return Shift
