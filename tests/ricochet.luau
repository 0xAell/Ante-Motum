local Combat = require("../src/shared/Combat")
local Levels = require("../src/shared/Levels")
local Night = require("../src/shared/NightShift")
local Replay = require("../src/shared/Replay")
local S = require("./support/Scenario")

local idle, flow = {x = 0, z = 0}, {x = 0, z = 0, flow = true}
local ahead = {x = 0, y = 0, z = -1}
local function lane()
	local level = S.level()
	level.volley = true
	level.waves = {{{x = -30, z = 28}}}
	return level
end

-- The figure stands behind a partition. A single rebound at (8, -8)
-- must bypass its shell, including on the recorded and scrubbed timeline.
local function bank(hz)
	local map = lane()
	map.bounds.maxX = 8
	map.walls = {{x = 0, z = -8, w = 4, h = 5, d = 1}}
	map.waves = {{{x = 0, z = -16, gun = "pistol", shell = true}}}
	local sim, tape = Combat.new(map), Replay.new()
	-- Freeze the target long enough to check a present-pose prediction.
	S.only(sim.enemies).stagger = 1
	local dir = {x = math.sqrt(0.5), y = 0, z = -math.sqrt(0.5)}
	assert(sim:act("bank"))
	local path = sim:bankPath(dir)
	assert(path and path.target == S.only(sim.enemies).id)
	S.close(path.x, 8, 0.001)
	S.close(path.z, -8, 0.001)
	assert(not sim:bankPath(ahead).target)
	assert(sim:act("primary", dir))
	local function record(dt)
		local events = sim:drainEvents()
		tape:record(sim, math.pi / 4, 0, dt, events)
		for _, event in events do
			if event.kind == "kill" then
				assert(event.banked)
				S.close(event.x, path.ex, 0.001)
				S.close(event.z, path.ez, 0.001)
			end
		end
	end
	record(0)
	for _ = 1, hz do
		sim:advance(1/hz, flow)
		record(1/hz)
		if sim.kills == 1 then break end
	end
	assert(sim.banks == 1 and sim.direct == 1 and sim.shells == 0 and sim.ammo == sim.capacity)
	assert(sim.solar == 3)
	tape:begin()
	local bounces, breaks = 0, 0
	repeat
		local frame, events, done = tape:sample(1/240)
		for _, s in frame.shots do assert(s.x <= 8 and s.x >= 0) end
		for _, e in events do
			if e.kind == "bank" then bounces += 1 end
			if e.kind == "kill" then breaks += 1 end
		end
	until done
	assert(bounces == 1 and breaks == 1)
end
for _, hz in {20, 30, 60, 144, 240} do bank(hz) end
print("Bank guide, shell bypass, refund and replay agree at 20–240 Hz")

-- Reproduce the openings described in the player guide on the authored
-- layouts, including the pane between the right pillar and the figure.
do
	local sim = Combat.new(Night.practice(Levels[4], 4))
	local yaw = math.atan2(5.78, 13)
	local aim = {x = math.sin(yaw), y = 0, z = -math.cos(yaw)}
	assert(sim:act("bank") and sim:bankPath(aim).target)
	assert(sim:act("primary", aim))
	S.run(sim, 0.3, idle)
	assert(S.only(sim.shots).banked and sim.clock == 0)
	S.run(sim, 0.2, flow)
	assert(sim.banks == 1 and sim.kills == 1 and sim.shells == 0)
	assert(S.has(sim:drainEvents(), "glass"))
	local hall = Combat.new(Night.practice(Levels[3], 3))
	assert(hall:act("prism"))
	S.run(hall, 88/60, flow)
	assert(hall:act("primary", ahead))
	S.run(hall, 0.2, idle)
	assert(hall.clashes == 1 and hall.ammo == hall.capacity and hall.phase == "play")
end

do
	local map = lane()
	map.bounds.maxX = 8
	local sim = Combat.new(map)
	local dir = {x = 0.6, y = 0, z = -0.8}
	sim:act("bank")
	sim:act("primary", dir)
	-- Advance to the tick immediately before the rebound.
	S.run(sim, 16/120, flow, 120)
	local a = S.only(sim.shots)
	assert(not a.banked)
	local remaining = (8 - a.x) / 0.6
	S.run(sim, 1/120, flow, 120)
	assert(a.banked)
	S.close(a.x, 8 - 0.0001 - (95/120 - remaining)*0.6, 0.00001)
	S.run(sim, 1, flow)
	local n = 0
	for _, ev in sim:drainEvents() do if ev.kind == "bank" then n += 1 end end
	assert(n == 1 and not next(sim.shots))
end

do
	local sim = Combat.new(lane())
	sim:act("primary", ahead)
	sim.shots[900] = {id = 900, hostile = true, x = 0, y = sim.eye, z = -4, dx = 0, dy = 0, dz = 1}
	S.run(sim, 0.1, idle)
	assert(sim.clashes == 1 and not next(sim.shots))
	assert(sim.ammo == sim.capacity and sim.refill == 0 and sim.precision.streak == 1)
end
