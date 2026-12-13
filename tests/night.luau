local Combat = require("../src/shared/Combat")
local Replay = require("../src/shared/Replay")
local Levels = require("../src/shared/Levels")
local Night = require("../src/shared/NightShift")
local S = require("./support/Scenario")
local ahead = {x = 0, y = 0, z = -1}
local flow = {x = 0, z = 0, flow = true}
local function lane()
	local map = S.level()
	map.night = 1
	map.waves = {{{x = 0, z = -32, gun = "pistol"}}}
	return map
end

-- Fold is a cut in space. Time, equipment and in-flight objects continue.
do
	local map = lane()
	map.gear = {gun = "pistol", ammo = 2}
	local sim, tape = Combat.new(map), Replay.new()
	assert(sim:act("fold") and sim:foldAction() == "CANCEL")
	assert(sim:act("fold") and not sim.anchor and sim.folds == 1)
	assert(sim:act("fold"))
	S.run(sim, 0.35, {x = 1, z = 0})
	local e = S.only(sim.enemies)
	local x, z = e.x, e.z
	e.x, e.z = 0, 0
	assert(sim:foldAction() == "BLOCKED" and not sim:act("fold") and sim.folds == 1)
	e.x, e.z = x, z
	assert(sim:act("primary", ahead))
	S.run(sim, 0.05, flow)
	local shot = S.only(sim.shots)
	local start, time, depth, enemyZ = sim.x, sim.worldTime, shot.z, e.z
	tape:record(sim, 0, 0, 0, sim:drainEvents())
	assert(sim:act("fold") and not sim:act("fold"))
	tape:record(sim, 0, 0, 0, sim:drainEvents())
	assert(sim.anchor == nil and sim.ammo == 1 and sim.folds == 0)
	assert(sim.x == 0 and sim.renderX == 0 and sim.previousX == 0 and start > 2)
	assert(sim.worldTime == time and S.only(sim.shots).z == depth and e.z == enemyZ)
	tape:begin()
	local old = tape:sample(tape.duration * 0.8)
	assert(old.renderX == start and old.anchor)
	local back, events = tape:sample(tape.duration)
	assert(back.renderX == 0 and not back.anchor and S.has(events, "fold"))
end

-- Crossing the time clock never awards a stamp. Fold still works in the air.
for _, hz in {30, 60, 144} do
	local map = lane()
	map.walls = {{x = 0, z = -8, w = 6, d = 2, h = 2.15}}
	map.seal = {x = 0, z = -8, y = 2.15}
	map.plate = 1
	map.job = {stat="criticals",target=2}
	local sim = Combat.new(map)
	assert(sim.folds == 2 and sim:act("fold") and sim:act("jump"))
	S.run(sim, 0.6, ahead, hz)
	assert(not sim.sealed and sim.folds == 2 and not S.has(sim:drainEvents(), "seal"))
	assert(sim:act("fold") and sim.feet == 0 and sim.z == 0 and not sim.airborne)
	assert(sim:act("jump") and not sim:act("fold") and sim:foldAction() == "LAND")
	S.run(sim, 0.6, ahead, hz)
	assert(sim.folds == 1 and not S.has(sim:drainEvents(), "seal"))
end

do
	local map = lane()
	map.overlap = true
	map.waves = {{{x = 0, z = -3}, {x = 24, z = -20}}, {{x = 24, z = -20}}}
	local sim = Combat.new(map)
	assert(sim:act("primary", ahead) and sim.kills == 1 and sim.waveDelay)
	assert(S.only(sim.arrivals).x ~= 24)
	S.run(sim, 0.55, flow)
	local first = next(sim.enemies)
	assert(sim.wave == 2 and first and next(sim.enemies, first))
end

do
	local map = lane()
	map.volley, map.plate = true, 3
	assert(Combat.new(map).ammo == 12)
	map.plate = 4
	map.waves = {{{x = 0, z = -3, gun = "pistol"}}}
	local sim = Combat.new(map)
	assert(sim:act("primary", ahead) and sim.ammo == 7)
	S.run(sim, 0.1, flow)
	assert(sim.kills == 1 and sim.ammo == 8 and sim.refill == 0)
end

do
	local run = Night.new(845)
	run:resetRoom()
	assert(Night.daily(0) == Night.daily(86399) and Night.daily(86400) ~= Night.daily(86399))
	assert(Night.load(Night.daily(172800)).number == 1)
	assert(run.code == "0001522509" and Night.load(run.code).ticket.seed == 845)
	for i = 1, #run.code do
		local digit = (tonumber(run.code:sub(i, i)) + 1) % 10
		assert(not Night.load(run.code:sub(1, i-1) .. digit .. run.code:sub(i+1)))
	end
	for _, invalid in {"", "abcdefghi0", "0000000000", "00015225090"} do
		assert(not Night.load(invalid))
	end
	run:record({{kind = "grab"}, {kind = "stagger"}})
	assert(run.points == 0)
	run:record({{kind = "kill", time = 0}, {kind = "kill", time = 0.2}})
	assert(run.points == 200 and run.multiplier == 1)
	run:record({{kind = "kill", gun = "pulse", time = 1}, {kind = "kill", gun = "pulse", time = 2}})
	assert(run.multiplier == 3)
	run:record({{kind = "clash", time = 3}, {kind = "kill", gun = "bank", banked = true, time = 4}, {kind = "seal", time = 5}})
	assert(run.multiplier == 5 and run.lastGain == 1500)
	run:record({{kind = "kill", time = 7}})
	assert(run.multiplier == 1 and run.high == 5)
	run.ticket.risk, run.plate = true, 2
	run:resetRoom()
	run:record({{kind = "kill", time = 0}, {kind = "seal", time = 2.7}})
	assert(run.points == 1400 and run.multiplier == 2)
end

-- Exiting pays out once. The stamp reward lasts through perk selection,
-- then the next chapter starts with its own count and chosen perk.
for count = 2, 3 do
	local run = Night.new(845)
	for room = 1, Night.chapter do
		run:resetRoom()
		local finish = {level = run:build(Levels), exitChoice = 1, ammo = 2, weapon = "prism", sealed = room <= count}
		run:bank(finish)
		run:bank(finish)
		assert(run.chapterSeals == math.min(room, count))
		if room < Night.chapter then
			run:advance()
			local nextRoom = Combat.new(run:build(Levels))
			assert(nextRoom.weapon == "prism" and nextRoom.ammo == nextRoom.capacity)
		end
	end
	assert(#run.options == count)
	local offered = {}
	for i, plate in run.options do
		run.choice = i
		assert(not offered[plate] and Night.load(run:nextCode()).plate == plate)
		offered[plate] = true
	end
	run:advance()
	assert(run.seals == count and run.chapterSeals == 0 and not run.gear)
end

-- A route must leave space for every entrance, pickup and threshold.
for i = 1, 6 do
	local run = Night.new(i * 177)
	for j = 1, 10 do
		run:resetRoom()
		local map = run:build(Levels)
		local sim = Combat.new(map)
		local function inspect(p)
			for _, w in map.walls do
				local dx = math.max(0, math.abs(p.x - w.x) - w.w / 2)
				local dz = math.max(0, math.abs(p.z - w.z) - w.d / 2)
				assert(dx * dx + dz * dz >= 0.93 ^ 2, map.title .. " blocked entrance")
			end
			local x, z = sim:waypoint(sim, p)
			assert(x ~= sim.x or z ~= sim.z, map.title .. " missing path")
		end
		for _, wave in map.waves do for _, member in wave do inspect(member) end end
		for _, gate in map.gates do inspect(gate) end
		for _, item in map.drops do inspect(item) end
		local s, found = map.seal, false
		for _, w in map.walls do
			if w.x == s.x and w.z == s.z and s.y == w.h and w.h < 3 then found = true end
		end
		assert(found, map.title .. " missing platform")
		run:bank({level = map, exitChoice = (i+j)%2+1, ammo = 0})
		run:advance()
	end
end
print("Night Shift | Fold cuts, stamps, overlap, perks, codes, chains and 60 room layouts")
