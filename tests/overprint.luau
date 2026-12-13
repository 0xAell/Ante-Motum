local Combat = require("../src/shared/Combat")
local Levels = require("../src/shared/Levels")
local Night = require("../src/shared/NightShift")
local Replay = require("../src/shared/Replay")
local S = require("./support/Scenario")

local idle, flow = {x = 0, z = 0}, {x = 0, z = 0, flow = true}
local ahead = {x = 0, y = 0, z = -1}
local function lane()
	local map = S.level()
	map.volley = true
	map.waves = {{{x = 0, z = -6, gun = "pistol", shell = true}, {x = 0, z = -11, gun = "pistol", shell = true},
		{x = 0, z = -16, gun = "pistol", shell = true}, {x = 0, z = -25, gun = "pistol"}}}
	map.panes = {{x = 0, z = -10, w = 4, h = 5, d = 0.06}}
	map.walls = {{x = 0, z = -18, w = 6, h = 5, d = 0.04}}
	return map
end
local function red(sim, id, z)
	sim.shots[id] = {id = id, hostile = true, x = 0, y = sim.eye, z = z, dx = 0, dy = 0, dz = 1}
end

for _, hz in {5, 20, 30, 60, 144, 240} do
	local sim = Combat.new(lane())
	assert(not sim.overprint and sim:lineCount(ahead) == 0)
	red(sim, 901, -3)
	assert(sim:act("primary", ahead))
	S.run(sim, 0.2, idle, hz)
	assert(sim.overprint and sim.clashes == 1 and sim.ammo == 8 and not next(sim.shots))
	assert(sim.solar == 3)
	assert(sim:lineCount(ahead) == 3 and sim:lineCount({x = 1, y = 0, z = 0}) == 0)
	assert(sim:act("bank") and sim:lineCount(ahead) == 0)
	assert(sim:act("prism") and sim:act("primary", {x = 1, y = 0, z = 0}))
	assert(sim.overprint and not sim:act("primary", ahead))
	S.run(sim, 0.4, idle, hz)
	assert(sim:act("prism") and sim:act("primary", ahead))
	assert(not sim.overprint and sim.prints == 1)
	S.run(sim, 0.4, idle, hz)
	local printRay
	for _, shot in sim.shots do if shot.overprint then printRay = shot end end
	assert(printRay and sim.kills == 2 and sim.shells == 0 and not next(sim.panes))
	local frozen = printRay.z
	S.run(sim, 0.4, idle, hz)
	assert(printRay.z == frozen and sim.clock == 0)
	S.run(sim, 0.8, flow, hz)
	assert(sim.longestLine == 3 and sim.kills == 3 and sim.direct == 3 and S.only(sim.enemies).id == 4)
	assert(sim.precision.landed == 2 and sim.precision.streak == 1 and not next(sim.precision.waiting))
	local order, charges, wall = 0, 0, false
	for _, e in sim:drainEvents() do
		if e.kind == "prime" then charges += 1 end
		if e.kind == "kill" then
			order += 1
			assert(e.line == order and e.shotId == printRay.id and not e.banked)
		end
		if e.kind == "impact" and e.overprint and e.surface == "room" then
			S.close(e.z, -17.98)
			wall = true
		end
	end
	assert(charges == 1 and order == 3 and wall)
	sim:reset()
	assert(not sim.overprint and sim.longestLine == 0 and sim.prints == 0)
end
print("Overprint crossed glass and shells in contact order, stopped at thin cover and held between hits at 5–240 Hz")

do
	local map = lane()
	map.walls = {}
	local sim = Combat.new(map)
	for i = 1, 4 do
		assert(sim:act("primary", ahead))
		S.run(sim, 0.2, flow)
		assert(sim.overprint == (i == 4))
	end
	assert(sim.precision.streak == 4 and sim.ammo == 8)
	red(sim, 902, -7)
	red(sim, 903, -10)
	assert(sim:act("primary", ahead))
	S.run(sim, 0.37, flow)
	assert(sim.clashes == 2 and sim.overprint and sim.prints == 1 and sim.kills == 4)
	assert(sim.longestLine == 2 and sim.precision.streak == 5 and sim.precision.landed == 5)
end

local function opening(hz)
	local level = Night.practice(Levels[6], 6)
	local sim, tape = Combat.new(level), Replay.new()
	local yaw = 0
	local function record(dt)
		tape:record(sim, yaw, 0, dt, sim:drainEvents())
	end
	record(0)
	for _ = 1, math.round(hz*0.28) do
		sim:advance(1/hz, {x = 1, z = 0})
		record(1/hz)
	end
	for _ = 1, math.round(hz*0.3) do
		sim:advance(1/hz, idle)
		record(1/hz)
	end
	yaw = math.atan2(-sim.x, 9)
	local aim = {x = math.sin(yaw), y = 0, z = -math.cos(yaw)}
	assert(sim:lineCount(aim) == 3)
	assert(sim:act("primary", aim))
	record(0)
	for _ = 1, hz do
		sim:advance(1/hz, flow)
		record(1/hz)
	end
	assert(sim.kills == 3 and sim.precision.streak == 1 and sim.longestLine == 3 and sim.shotsFired == 1)
	tape:begin()
	assert(tape.feature and #tape.feature.hits == 3)
	for _, hit in tape.feature.hits do assert(hit.shotId == tape.feature.hits[1].shotId) end
	for _ = 1, 2 do
		assert(tape:highlight() and tape.time == tape.feature.start)
		local hits, glass, seen = 0, 0, false
		while tape.time < tape.feature.finish do
			local frame, events = tape:sample(1/120)
			for _, shot in frame.shots do if shot.overprint then seen = true end end
			for _, e in events do
				if e.kind == "kill" then
					hits += 1
					assert(e.line == hits)
				end
				if e.kind == "glass" then glass += 1 end
			end
		end
		assert(seen and hits == 3 and glass == 2)
	end
end
for _, hz in {20, 30, 60, 144, 240} do opening(hz) end
print("Lift opening and repeated Best Shot playbacks preserved all three hits and both glass breaks")

do
	local run = Night.new(845)
	run:resetRoom()
	for i = 1, 3 do run:record({{kind = "kill", gun = "pulse", time = i/10, line = i}}) end
	assert(run.points == 200+600+1200 and run.last == "OVERPRINT")
	-- A chapter code may start in Lift without changing the numeric
	-- meaning of a previously issued Payroll or individual room code.
	for _, chapter in {2, 499, 1000} do
		for _, seed in {0, 1, 4095} do
			run.number = (chapter-1)*Night.chapter
			run.next = {index = 7, rule = "dry", seed = seed}
			run.options, run.choice = {1, 2, 3, 4}, 4
			local saved = Night.load(run:nextCode())
			assert(saved.ticket.seed == seed and saved.plate == 4 and saved:chapterNumber() == chapter)
			assert(saved:build(Levels).scene == "skyline" and saved.ticket.risk)
		end
	end
	local old = Night.load("0001522509"):build(Levels)
	assert(old.scene == "loom" and old.gates[2].title == "Copy Room")
end
