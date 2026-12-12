-- Run with the standalone Luau interpreter from the repository root.
local Combat = require("../src/shared/Combat")
local counterproof = require("../src/shared/Levels")[1]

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
