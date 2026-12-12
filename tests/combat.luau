-- Run with the standalone Luau interpreter from the repository root.
local Combat = require("../src/shared/Combat")
local counterproof = require("../src/shared/Levels")[1]

local idle = {x = 0, z = 0}
local forward = {x = 0, y = 0, z = -1}
local east = {x = 1, y = 0, z = 0}
local west = {x = -1, y = 0, z = 0}

local function level()
	return {
		spawn = {x = 0, z = 0, yaw = 0},
		bounds = {minX = -50, maxX = 50, minZ = -50, maxZ = 50},
		walls = {}, drops = {}, waves = {}, exit = {x = 45, z = -45},
	}
end

type Simulation = typeof(Combat.new(level()))
local function run(sim: Simulation, seconds: number, move: {x: number, z: number}, fps: number?)
	fps = fps or 60
	for _ = 1, math.round(seconds * fps) do sim:advance(1 / fps, move) end
end

local function close(actual: number, expected: number, tolerance: number?)
	assert(math.abs(actual - expected) <= (tolerance or 1e-6), `expected {expected}, got {actual}`)
end

local function only<T>(collection: {[number]: T}): T
	local key, item = next(collection)
	assert(item and next(collection, key) == nil, "expected exactly one item")
	return item
end

local function has(events, kind)
	for _, e in events do
		if e.kind == kind then return true end
	end
	return false
end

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

test("a fast shot advances smoothly between fixed steps and stays put on release", function()
	for _, hz in {144, 165, 240} do
		local map = level()
		map.drops = {{x = 0, z = -1, gun = "pistol", ammo = 1}}
		local sim = Combat.new(map)
		assert(sim:act("grab", forward))
		run(sim, 0.2, idle)
		assert(sim:act("primary", forward))
		local shot = only(sim.shots)
		local lastTime = nil
		for _ = 1, math.floor(hz * 0.4) do
			sim:advance(1 / hz, {x = 0, z = 0, flow = true})
			if shot.lastZ then
				local z = shot.lastZ + (shot.z - shot.lastZ) * sim.blend
				close(z, -95 * sim.renderTime)
				if lastTime then close(sim.renderTime - lastTime, 1 / hz) end
				lastTime = sim.renderTime
			end
		end
		assert(lastTime and lastTime > 0.38)
		run(sim, 0.1, idle, hz)
		close(sim.blend, 1)
		close(shot.z, -95 * sim.renderTime)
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

test("Counterproof opens with a strike, disarm and frozen follow-up", function()
	local sim = Combat.new(counterproof)
	assert(sim.weapon == "fists" and sim.wave == 1)
	assert(sim:strikeTarget(forward).gun == "pistol")
	assert(sim:strikeTarget(east) == nil)
	assert(sim:act("primary", forward))
	local events = sim:drainEvents()
	assert(has(events, "punch") and has(events, "stagger"))
	assert(#sim:drainEvents() == 0)
	local stunned = nil
	for _, enemy in sim.enemies do
		if enemy.stagger > 0 then stunned = enemy end
	end
	assert(stunned and stunned.gun == "fists")
	local duration = stunned.stagger
	run(sim, 1, idle)
	close(sim.worldTime, 0.05)
	close(stunned.stagger, duration - 0.05)
	run(sim, 2, idle)
	close(stunned.stagger, duration - 0.05)
	assert(sim.clock == 0)
	assert(sim:act("primary", forward) and sim.kills == 1)
	assert(has(sim:drainEvents(), "kill"))
end)

test("an airborne toss can be caught while stopped and retains its rounds", function()
	local map = level()
	map.drops = {{x = 0, z = -1, gun = "pistol", ammo = 3}}
	local sim = Combat.new(map)
	assert(sim:grabTarget(forward).ammo == 3)
	assert(sim:act("grab", forward) and sim.ammo == 3)
	run(sim, 0.2, idle)
	assert(sim:act("primary", forward) and sim.ammo == 2)
	local shot = only(sim.shots)
	assert(not shot.hostile)
	run(sim, 2, idle)
	close(shot.z, -95 / 15)
	close(sim.worldTime, 1 / 15)
	assert(sim.clock == 0)
	assert(sim:act("throw", forward))
	local tossed = only(sim.drops)
	assert(tossed.thrown and tossed.moving)
	run(sim, 1, idle)
	close(tossed.z, -3.75)
	close(sim.worldTime, 1 / 15 + 1 / 12)
	assert(sim.clock == 0)
	assert(sim:grabTarget(forward) == tossed)
	assert(sim:act("grab", forward) and sim.ammo == 2)
	assert(sim.clock == 0 and next(sim.drops) == nil)
	local events = sim:drainEvents()
	assert(has(events, "fire") and has(events, "throw") and has(events, "grab"))
end)

test("an empty pistol clicks once without creating a round", function()
	local map = level()
	map.drops = {{x = 0, z = -1, gun = "pistol", ammo = 0}}
	local sim = Combat.new(map)
	assert(sim:act("grab", forward))
	run(sim, 0.2, idle)
	assert(sim:act("primary", forward) and next(sim.shots) == nil)
	assert(not sim:act("primary", forward))
	assert(has(sim:drainEvents(), "dry"))
	run(sim, 0.4, idle)
	assert(sim.worldTime == 0)
end)

test("stationary trigger, pulse cancellation and retry are consistent across displays", function()
	for _, hz in {30, 60, 144, 240} do
		local sim = Combat.new(counterproof)
		assert(sim:act("grab", forward))
		run(sim, 0.2, idle, hz)
		assert(sim:act("primary", forward))
		run(sim, 0.1, idle, hz)
		assert(sim.kills == 1)
		run(sim, 1, idle, hz)
		close(sim.worldTime, 1 / 15)
		assert(sim.clock == 0 and sim.z == counterproof.spawn.z)
		assert(sim:act("primary", forward))
		sim:advance(1 / 60, {x = 0, z = 0, flow = true})
		run(sim, 0.5, idle, hz)
		close(sim.worldTime, 1 / 15 + 1 / 60)
		assert(sim:act("primary", forward))
		sim:reset()
		run(sim, 0.4, idle, hz)
		assert(sim.worldTime == 0)
	end
end)

test("melee, pickup and bullets respect solid cover, including thin walls", function()
	local map = level()
	map.walls = {{x = 0, z = -1.8, w = 16, d = 0.05, h = 5}}
	map.drops = {{x = 0, z = -3, gun = "pistol", ammo = 3}}
	map.waves = {{{x = 0, z = -3.8, gun = "fists"}}}
	local sim = Combat.new(map)
	assert(sim:act("primary", forward) and sim.kills == 0)
	assert(sim:grabTarget(forward) == nil and not sim:act("grab", forward))
	map.drops[1].z = -0.6
	sim:reset()
	assert(sim:act("grab", forward))
	run(sim, 0.2, idle)
	assert(sim:act("primary", forward))
	run(sim, 0.25, east, 30)
	assert(sim.kills == 0 and next(sim.shots) == nil)
	assert(has(sim:drainEvents(), "impact"))
end)

test("eye-height shots pass over low cover, grounded and vertical shots expire", function()
	local map = level()
	map.walls = {{x = 0, z = -2, w = 5, d = 0.3, h = 2}}
	map.drops = {{x = 0, z = 0, gun = "pistol", ammo = 3}}
	map.waves = {{{x = 0, z = -6, gun = "pistol"}}}
	local sim = Combat.new(map)
	assert(sim:act("grab", forward))
	run(sim, 0.2, idle)
	assert(sim:act("primary", forward))
	run(sim, 0.25, east)
	assert(sim.kills == 1 and sim.phase == "exit")
	assert(sim:act("primary", {x = 0, y = -1, z = 0}))
	run(sim, 0.5, west)
	assert(next(sim.shots) == nil)
	assert(sim:act("primary", {x = 0, y = 1, z = 0}))
	run(sim, 2, east)
	assert(next(sim.shots) == nil and sim.ammo == 0)
end)

test("tossing a gun at an armed enemy disarms and staggers them", function()
	local map = level()
	map.waves = {{{x = 0, z = -9, gun = "pistol"}}}
	map.drops = {{x = 0, z = -1, gun = "pistol", ammo = 3}}
	local sim = Combat.new(map)
	assert(sim:act("grab", forward) and sim:act("throw", forward))
	run(sim, 0.5, east)
	local enemy = only(sim.enemies)
	assert(enemy.gun == "fists" and enemy.stagger > 0)
	local numDrops = 0
	for _ in sim.drops do numDrops += 1 end
	assert(numDrops == 2)
end)

test("stationary enemies and hostile bullets freeze exactly on release", function()
	local map = level()
	map.waves = {{{x = 0, z = -22, gun = "pistol"}}}
	local sim = Combat.new(map)
	local enemy = only(sim.enemies)
	run(sim, 3, idle)
	assert(enemy.windup == 0 and next(sim.shots) == nil)
	local direction = east
	for i = 1, 180 do
		if i % 20 == 0 then direction = if direction == west then east else west end
		sim:advance(1 / 60, direction)
		if next(sim.shots) ~= nil then break end
	end
	local shot = only(sim.shots)
	assert(shot.hostile)
	run(sim, 0.25, idle)
	local x, z, t = shot.x, shot.z, sim.worldTime
	run(sim, 3, idle)
	assert(sim.clock == 0 and sim.worldTime == t)
	assert(shot.x == x and shot.z == z and sim.phase == "play")
end)

test("a shot through a suspended incoming round cancels both, once, across frame rates", function()
	for _, hz in {30, 60, 144, 240} do
		local map = level()
		map.waves = {{{x = 0, z = -22, gun = "pistol"}}}
		map.drops = {{x = 0, z = -1, gun = "pistol", ammo = 3}}
		local sim = Combat.new(map)
		assert(sim:act("grab", forward))
		run(sim, 1.6, {x = 0, z = 0, flow = true}, hz)
		run(sim, 0.2, idle, hz)
		assert(only(sim.shots).hostile)
		assert(sim:act("primary", forward))
		run(sim, 0.4, idle, hz)
		assert(sim.phase == "play" and sim.clashes == 1 and next(sim.shots) == nil)
		assert(sim.kills == 0 and sim.ammo == 2 and sim.clock == 0)
		local events = sim:drainEvents()
		assert(has(events, "clash") and not has(events, "dead"))
		sim:reset()
		assert(sim.clashes == 0)
	end
end)

test("crossing paths respect height, cover and the first contact in a crowded tick", function()
	local function scene(wall, height)
		local map = level()
		if wall then map.walls = {{x = 0, z = -5, w = 1, d = 0.02, h = 5}} end
		local sim = Combat.new(map)
		sim.shots = {
			[1] = {id = 1, x = 0, y = 3.35, z = -4.2, dx = 0, dy = 0, dz = -1, hostile = false},
			[2] = {id = 2, x = 0, y = height, z = -5.35, dx = 0, dy = 0, dz = 1, hostile = true},
		}
		return sim
	end
	local flow = {x = 0, z = 0, flow = true}
	local shielded = scene(true, 3.35)
	shielded:advance(1/60, flow)
	assert(shielded.clashes == 0 and next(shielded.shots) == nil)
	local miss = scene(false, 3.66)
	miss:advance(1/60, flow)
	assert(miss.clashes == 0 and miss.shots[1] and miss.shots[2])
	local pair = scene(false, 3.35)
	pair.shots[3] = table.clone(pair.shots[2])
	pair.shots[3].id, pair.shots[3].z = 3, -5.1
	pair:advance(1/120, flow)
	assert(pair.clashes == 1 and only(pair.shots).id == 2)
end)

test("hostile shots can be fatal and retry restores a fresh encounter", function()
	local map = level()
	map.waves = {{{x = 0, z = -29, gun = "pistol"}}}
	map.drops = {{x = 1, z = 0, gun = "pistol", ammo = 2}}
	local sim = Combat.new(map)
	run(sim, 3, forward)
	assert(sim.phase == "dead" and sim.clock == 0 and sim.loss == "shot")
	assert(has(sim:drainEvents(), "dead") and not sim:act("grab", forward))
	assert(sim:act("retry"))
	assert(sim.wave == 1 and sim.phase == "play" and sim.kills == 0 and sim.loss == nil)
	assert(sim.weapon == "fists" and sim.clock == 0 and sim.worldTime == 0)
	assert(sim.x == map.spawn.x and sim.z == map.spawn.z and next(sim.shots) == nil)
	assert(only(sim.drops).ammo == 2 and has(sim:drainEvents(), "reset"))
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
	for _, offset in {0, 3.5, -3.5} do
		map.spawn.x = offset
		local sim = Combat.new(map)
		run(sim, 0.5, forward)
		close(sim.z, -4 + math.sqrt(0.93^2 - math.max(0, math.abs(offset) - 3)^2))
		run(sim, 5, {x = 0, z = 0, flow = true})
		assert(sim.phase == "dead" and sim.loss == "strike")
	end
end)

test("a second wave and the final exit can be cleared through normal inputs", function()
	local map = level()
	map.waves = {{{x = 0, z = -4, gun = "pistol"}}, {{x = 0, z = -18, gun = "pistol"}}}
	map.exit = {x = 0, z = -23}
	local sim = Combat.new(map)
	assert(sim:act("primary", forward))
	run(sim, 0.3, idle)
	assert(sim:act("primary", forward) and sim.kills == 1)
	assert(sim:act("grab", forward))
	run(sim, 0.7, forward)
	assert(sim.wave == 2 and sim.phase == "play")
	assert(sim:act("primary", forward))
	run(sim, 0.35, forward)
	assert(sim.phase == "exit" and sim.kills == 2)
	run(sim, 0.8, forward)
	assert(sim.phase == "won" and sim.clock == 0)
	assert(has(sim:drainEvents(), "won"))
end)

print(`{count} combat checks passed`)
