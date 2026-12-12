local Combat = require("../src/shared/Combat")
local idle = {x = 0, z = 0}
local forward = {x = 0, y = 0, z = -1}
local east = {x = 1, y = 0, z = 0}
local west = {x = -1, y = 0, z = 0}

local Scenario = require("./support/Scenario")
local level, run, close = Scenario.level, Scenario.run, Scenario.close
local only, has = Scenario.only, Scenario.has

local count = 0
local function test(name: string, fn: () -> ())
	fn()
	count += 1
	print(`ok {count} - {name}`)
end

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

test("figure hits track the silhouette and emit fragments at first contact", function()
	local function attempt(x, y)
		local map = level()
		map.waves = {{{x = 0, z = -6, gun = "pistol"}}}
		local sim = Combat.new(map)
		sim.shots[2] = {id = 2, x = x, y = y, z = -4.4, dx = 0, dy = 0, dz = -1, hostile = false}
		sim:advance(0.1, {x = 0, z = 0, flow = true})
		local hit
		for _, event in sim:drainEvents() do
			if event.kind == "impact" then
				assert(event.surface == "figure")
				hit = event
			elseif event.kind == "kill" then
				assert(hit and hit.x == event.x and hit.y == event.y and hit.z == event.z)
				assert(event.z > -6 and event.x == x and event.y == y)
			end
		end
		return sim.kills == 1
	end
	assert(attempt(0.12, 3.7) and not attempt(0.61, 3.7))
	assert(attempt(0.61, 2.95) and not attempt(0.96, 2.95))
	assert(not attempt(0, 4.32))
end)

test("floor, edge and cover contacts emit an outward normal", function()
	local map = level()
	map.walls = {{x = 0, z = -3, w = 4, d = 1, h = 2}}
	local function surface(x, y, z, dx, dy, dz)
		local sim = Combat.new(map)
		sim.shots[1] = {id = 1, x = x, y = y, z = z, dx = dx, dy = dy, dz = dz, hostile = false}
		sim:advance(0.1, {x = 0, z = 0, flow = true})
		for _, e in sim:drainEvents() do
			if e.kind == "impact" then
				assert(e.surface == "room")
				close(e.nx * dx + e.ny * dy + e.nz * dz, -1)
				return
			end
		end
		error("missing surface hit")
	end
	surface(0, 1, 0, 0, 0, -1)
	surface(0, 4, -3, 0, -1, 0)
	surface(3, 1, -3, -1, 0, 0)
	surface(0, 3, 4, 0, -1, 0)
	surface(48, 3, 0, 1, 0, 0)
end)

print(`{count} contact checks passed`)
