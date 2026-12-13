-- Exercise the title with fresh and restored profiles through the real
-- director. A new login resumes at a case boundary, never partway through.
local Director = require("../src/shared/Director")
local Shift = require("../src/shared/NightShift")
local Card = require("../src/shared/Timecard")
local Levels = require("../src/shared/Levels")
local Combat = require("../src/shared/Combat")
local Replay = require("../src/shared/Replay")
local Vault = require("../src/shared/Vault")

local function title(saved)
	local run = Director.new(Levels, Combat, Replay, Shift, 845)
	local vault = Vault.new(run.seed)
	if saved then assert(vault:merge(saved, true)) end
	run:attachVault(vault)
	return run
end

local function tick(run, key, dt)
	dt = dt or 1/60
	run:step(dt, dt, 0, 0, 0, 0, false, if key then {key} else {})
end

local function expect(run, id, floor, final)
	local chapter, number, atFinal = run:destination()
	assert(chapter == id and number == floor and atFinal == final)
end

-- The original daily and manual keypad always allow a first shift.
assert(Shift.daily(0) == Shift.new(907).code)
for id = 2, Card.size + 1 do
	local seen = {}
	for day = 0, 7 do
		local code = Shift.daily(day * 86400, id)
		assert(code == Shift.daily(day * 86400 + 86399, id))
		local s = assert(Shift.load(code))
		assert(s:chapterNumber() == id and s.plate == 1 and not s.ticket.risk)
		assert(not seen[s.ticket.index] and s:build(Levels).floor == 1)
		seen[s.ticket.index] = true
	end
end

local profile = Vault.new(4)
for id = 1, Card.size + 1 do
	local run = title(profile:pack())
	local number = 1 + (id - 1) * Card.length
	expect(run, id, number, false)
	local before = os.time()
	tick(run, "night")
	local s = run.shift
	assert(s.number == number and s.clears == 0 and s.score == 0 and s.punches == 0)
	assert(run.vault:pack() == profile:pack() and run.vault.revision == 0)
	if id == 1 then
		assert(s.code == Shift.new(845).code and run.level.title == "Payroll")
	else
		assert(s.code == Shift.daily(before, id) or s.code == Shift.daily(os.time(), id))
	end
	if id <= Card.size then
		assert(run.mode == "concourse" and s.concourse.file == Card.file(id))
		profile.cards[id] = if id % 2 == 1 then 0 else Card.full
	else
		assert(run.mode == "play" and not s.concourse)
		tick(run, "menu")
		expect(run, 9, 41, false)
	end
end

-- Revisit codes may have filed later cards first. Practice, cancelled
-- code entry and a late cloud merge must leave the live route intact.
do
	local sparse = Vault.new(5)
	sparse.cards[1], sparse.cards[3], sparse.cards[8] = 0, Card.full, 0
	local run = title(sparse:pack())
	expect(run, 2, 6, false)
	tick(run, "start")
	assert(run.mode == "play" and not run.shift)
	tick(run, "menu")
	tick(run, "night")
	local shift, visit = run.shift, run.shift.concourse
	assert(visit.file == Card.file(2))
	tick(run, "primary")
	tick(run, "menu")
	assert(run.vault:merge(profile:pack(), true))
	expect(run, 2, 6, false)
	tick(run, "watch")
	tick(run, "menu")
	tick(run, "night")
	assert(run.shift == shift and shift.concourse == visit and visit.read)
	tick(run, "retry")
	tick(run, "menu")
	expect(run, 2, 6, false)
	tick(run, "night")
	assert(run.shift == shift and run.mode == "play")
end

-- All eight cards still allow Ada by code. Distinguish the pending
-- trip, the empty desk itself and an already boarded Overtime train.
do
	local run = title(profile:pack())
	tick(run, "watch")
	for digit in Shift.revisit(Card.size):gmatch(".") do tick(run, digit) end
	tick(run, "load")
	for floor = 1, Card.length do
		if run.mode == "concourse" then tick(run, "retry") end
		assert(run.mode == "play" and run.level.floor == floor and run.level.case.id == Card.size)
		if floor==Card.length then
			assert(run.level.pass.loan and run.level.pass.id==8 and run.sim.passLeft==1)
			local before=run.vault:pack()
			run.sim.passLeft=0
			tick(run,"retry")
			assert(run.sim.passLeft==1 and run.vault:pack()==before)
			assert(run.vault:pin(3))
			tick(run,"retry")
			assert(not run.level.pass.loan and run.level.pass.id==3)
			assert(run.vault:pin(0))
			tick(run,"retry")
			assert(run.level.pass.loan and run.vault:pack()==before)
		else
			assert(not run.level.pass)
		end
		local sim = run.sim
		sim.enemies, sim.shots = {}, {}
		sim.phase, sim.exitTime, sim.exitChoice = "won", sim.worldTime, 1
		tick(run)
		if floor == 1 or floor == Card.length then
			tick(run, "menu")
			if floor == 1 then expect(run, 8, 37, false) else expect(run, 9, 41, true) end
			tick(run, "night")
		else
			tick(run, nil, .25)
		end
	end
	local stop = run.shift.concourse
	assert(run.mode == "concourse" and stop.final)
	tick(run, "menu")
	expect(run, 9, 41, true)
	tick(run, "night")
	assert(run.shift.concourse == stop)
	tick(run, "retry")
	tick(run, "menu")
	expect(run, 9, 41, false)
	tick(run, "night")
	assert(run.mode == "play" and not run.shift.concourse)
end
print("Return visits | first missing clerk, daily routes, live conversations, Last Train and Overtime")
