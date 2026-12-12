-- Complete all four rooms through the same input, transition and playback path as the client.
local Combat = require("../src/shared/Combat")
local Levels = require("../src/shared/Levels")
local Director = require("../src/shared/Director")
local Replay = require("../src/shared/Replay")

local function unit(x, z)
	local n = math.max(0.001, math.sqrt(x * x + z * z))
	return x / n, z / n
end

local function clear(index, hz, curve)
	local run = Director.new(Levels, Combat, Replay)
	local function input(dt, x, z, yaw, actions)
		local a, b = math.sin(yaw), math.cos(yaw)
		return run:step(dt, dt, x * b + z * a, -x * a + z * b, yaw - run.yaw, 0, false, actions)
	end
	for _ = 2, index do input(0, 0, 0, 0, { "right" }) end
	input(0, 0, 0, 0, { "primary" })
	local level, sim = run.level, run.sim
	local function aim(target)
		local x, z = unit(target.x - sim.x, target.z - sim.z)
		return math.atan2(x, -z)
	end
	if index ~= 3 then input(0, 0, 0, aim(level.drops[1]), { "grab" }) end
	local eventsSeen = {}
	for frame = 1, 35 * hz do
		local target, distanceSquared = level.exit, math.huge
		for _, enemy in sim.enemies do
			local distance = (enemy.x - sim.x) ^ 2 + (enemy.z - sim.z) ^ 2
			if distance < distanceSquared then target, distanceSquared = enemy, distance end
		end
		local yaw = aim(target)
		local x, z = math.sin(yaw), -math.cos(yaw)
		local actions = {}
		if next(sim.enemies) then
			local strafe = if distanceSquared < 25 then 0 else math.sin((frame - 1) / hz * 2 + curve) * 1.15
			x, z = unit(x + z * strafe, z - x * strafe)
			if sim.weapon ~= "fists" then
				if sim.shotsFired == 0 then
					actions = { "primary" }
				elseif sim.kills >= 1 or sim.worldTime > 0.35 then
					actions = { "throw" }
				end
			elseif distanceSquared < 29 then
				actions = { "primary" }
			end
		end
		local tx, tz = sim:waypoint(sim, target)
		if (tx ~= target.x or tz ~= target.z) and (tx ~= sim.x or tz ~= sim.z) and distanceSquared > 25 then
			x, z = unit(tx - sim.x, tz - sim.z)
		end
		if not next(sim.enemies) and sim.phase == "play" and sim.clock == 0 then x, z = 1, 0 end
		-- Turn toward a close incoming shot for a return, keeping our current footwork.
		if sim.weapon == "fists" and sim.recovery <= 0 then
			for _, shot in sim.shots do
				if not shot.hostile then continue end
				local ox, oz = shot.x - sim.x, shot.z - sim.z
				if ox * ox + oz * oz > 25 then continue end
				local ax, az = unit(ox, oz)
				if sim:returnTarget({x = ax, y = 0, z = az}) == shot then
					yaw, actions = aim(shot), { "primary" }
					break
				end
			end
		end
		local _, events = input(1 / hz, x, z, yaw, actions)
		for _, event in events do table.insert(eventsSeen, event.kind) end
		if run.mode ~= "play" then break end
	end
	local total = 0
	for _, wave in level.waves do total += #wave end
	assert(run.mode == "clear" and sim.kills == total, `{level.title} failed at {hz} Hz with {sim.kills} kills`)
	local playback, elapsed = {}, 0
	while run.mode ~= "results" and elapsed < 50 do
		local frame, events = input(1 / hz, 0, 0, 0, {})
		if run.mode == "replay" or run.mode == "results" then
			for _, event in events do
				if event.kind ~= "reset" and event.kind ~= "grab" then table.insert(playback, event.kind) end
			end
			if run.mode == "results" then
				assert(frame.phase == "won" and frame.worldTime == sim.worldTime and frame.kills == total)
			end
		end
		elapsed += 1 / hz
	end
	assert(run.mode == "results" and run.best[index] == sim.worldTime)
	assert(playback[1] == "wave")
	table.remove(playback, 1)
	assert(table.concat(playback, ",") == table.concat(eventsSeen, ","), "Replay dropped or duplicated events")
	input(0, 0, 0, 0, { "watch" })
	assert(run.mode == "replay")
	input(0, 0, 0, 0, { "primary" })
	assert(run.mode == "results")
	input(0, 0, 0, 0, { "primary" })
	assert(run.index == index % #Levels + 1)
	assert(run.mode == (if index == #Levels then "title" else "play"))
	print(`{level.title} | {hz} Hz | {total} opponents | replay and advance verified`)
end

-- Play the same route at all three input rates.
for _, hz in { 30, 60, 144 } do
	clear(1, hz, 4.45)
	clear(2, hz, 1)
	clear(3, hz, 0.35)
	clear(4, hz, 0)
end
