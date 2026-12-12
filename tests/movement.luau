-- Run with the standalone Luau interpreter from the repository root.
local Combat = require("../src/shared/Combat")

local idle = {x = 0, z = 0}
local forward = {x = 0, y = 0, z = -1}
local east = {x = 1, y = 0, z = 0}
local west = {x = -1, y = 0, z = 0}

local Scenario = require("./support/Scenario")
local level, run, close = Scenario.level, Scenario.run, Scenario.close
local only = Scenario.only

local count = 0
local function test(name: string, fn: () -> ())
	fn()
	count += 1
	print(`ok {count} - {name}`)
end

test("fixed-step movement and clock agree at 30, 60 and 144 Hz", function()
	local results = {}
	for _, fps in {30, 60, 144} do
		local sim = Combat.new(level())
		run(sim, 1, {x = 1, z = -1}, fps)
		close(sim.speed, 15)
		close(sim.clock, 1)
		close(sim.x, -sim.z)
		run(sim, 0.5, idle, fps)
		assert(sim.clock == 0)
		table.insert(results, {x = sim.x, time = sim.worldTime})
	end
	close(results[1].x, results[2].x)
	close(results[1].x, results[3].x)
	close(results[1].time, results[3].time)
	local sim = Combat.new(level())
	run(sim, 0.25, east, 144)
	for _ = 1, 72 do
		local previous = sim.renderX
		sim:advance(1 / 144, east)
		close(sim.renderX - previous, 15 / 144)
	end
end)

test("cover stops the body and the world clock, wall sliding advances both", function()
	local map = level()
	map.walls = {{x = 0, z = -3, w = 16, d = 1, h = 5}}
	local sim = Combat.new(map)
	run(sim, 1, forward)
	close(sim.z, -1.57)
	assert(sim.clock == 0)
	local paused = sim.worldTime
	run(sim, 1, forward)
	assert(sim.worldTime == paused)
	run(sim, 0.25, {x = 1, z = -1})
	assert(sim.x > 1 and sim.clock > 0)
	close(sim.z, -1.57)
end)

test("bounds contain the player at every input angle", function()
	local map = level()
	map.bounds = {minX = -4, maxX = 4, minZ = -4, maxZ = 4}
	local sim = Combat.new(map)
	run(sim, 1, {x = -1, z = 1})
	close(sim.x, -3.07)
	close(sim.z, 3.07)
	assert(sim.clock == 0)
end)

test("a live target blocks forward motion until a finishing strike clears the path", function()
	local map = level()
	map.waves = {{{x = 0, z = -4, gun = "pistol"}}}
	local sim = Combat.new(map)
	assert(sim:act("primary", forward))
	run(sim, 0.75, forward)
	close(sim.z, -2.35)
	assert(sim.clock == 0)
	assert(sim:act("primary", forward) and sim.kills == 1)
	run(sim, 0.5, forward)
	assert(sim.z < -5)
end)

test("rushing enemies route around solid cover to reach the player", function()
	local map = level()
	map.walls = {{x = 0, z = -7, w = 5, d = 2, h = 6}}
	map.waves = {{{x = 0, z = -15, gun = "fists"}}}
	local sim = Combat.new(map)
	local widest = 0
	for i = 1, 600 do
		local phase = math.floor((i - 1) / 12) % 4
		local direction = if phase == 0 then east elseif phase == 2 then west else idle
		sim:advance(1 / 60, direction)
		widest = math.max(widest, math.abs(only(sim.enemies).x))
		if sim.phase == "dead" then break end
	end
	local enemy = only(sim.enemies)
	assert(sim.loss == "strike")
	assert(widest > 3.3 and sim.phase == "dead", `route width {widest}, end ({enemy.x}, {enemy.z}), world {sim.worldTime}, phase {sim.phase}`)
end)

test("a player flush against a face or a rounded corner is reachable around cover", function()
	local map = level()
	map.walls = {{x = 0, z = -6, w = 6, d = 4, h = 5}}
	map.waves = {{{x = 0, z = -14, gun = "fists"}}}
	for side = -1, 1 do
		-- Walk along the surface normal. A glancing approach slides past.
		local nx = side * 0.5 / 0.93
		local nz = math.sqrt(1 - nx^2)
		map.spawn.x, map.spawn.z = side * 3 + 4 * nx, -4 + 4 * nz
		local sim = Combat.new(map)
		run(sim, 0.5, {x = -nx, z = -nz})
		close(sim.x, side * 3 + 0.93 * nx)
		close(sim.z, -4 + 0.93 * nz)
		assert(sim.clock == 0)
		run(sim, 5, {x = 0, z = 0, flow = true})
		assert(sim.phase == "dead" and sim.loss == "strike")
	end
end)

test("a grazing pass slides around any corner without entering cover or stopping the clock", function()
	local map = level()
	map.walls = {{x = 0, z = 0, w = 4, d = 4, h = 5}}
	for _, hz in {30, 60, 144, 240} do
		for _, side in {-1, 1} do
			for _, endSign in {-1, 1} do
				for _, across in {false, true} do
					local x, z = 2.35 * side, 5 * endSign
					map.spawn.x, map.spawn.z = if across then z else x, if across then x else z
					local intent = if across then {x = -endSign, z = 0} else {x = 0, z = -endSign}
					local sim = Combat.new(map)
					for _ = 1, hz do
						sim:advance(1 / hz, intent)
						local gapX, gapZ = math.max(0, math.abs(sim.x) - 2), math.max(0, math.abs(sim.z) - 2)
						assert(gapX^2 + gapZ^2 >= 0.93^2 - 1e-6)
						if sim.worldTime > 0 then assert(sim.clock > 0 and sim.speed <= 15.001) end
					end
					assert((if across then sim.x else sim.z) * endSign < -6)
				end
			end
		end
	end
end)

print(`{count} movement checks passed`)
