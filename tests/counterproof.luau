-- Exercise the shipped encounter from spawn to exit using only player actions.
local Combat = require("../src/shared/Combat")
local Level = require("../src/shared/Levels")[1]

local function direction(x, z)
	local n = math.max(0.001, math.sqrt(x * x + z * z))
	return { x = x / n, y = 0, z = z / n }
end

local function clearRoom(hz)
	local sim = Combat.new(Level)
	local seen = {}
	assert(sim:act("grab", direction(0, -1)), "The opening pistol must be reachable")
	for frame = 0, 45 * hz do
		local target, distanceSquared = Level.exit, math.huge
		for _, enemy in sim.enemies do
			local distance = (enemy.x - sim.x) ^ 2 + (enemy.z - sim.z) ^ 2
			if distance < distanceSquared then target, distanceSquared = enemy, distance end
		end
		local aim = direction(target.x - sim.x, target.z - sim.z)
		local movement = aim
		if next(sim.enemies) then
			-- Strafe on approach, then close in for a strike.
			local strafe = if distanceSquared < 25 then 0 else math.sin(frame / hz * 2 + 3) * 1.15
			movement = direction(aim.x + aim.z * strafe, aim.z - aim.x * strafe)
			if sim.weapon == "pistol" then
				if sim.ammo == 4 then
					sim:act("primary", aim)
				elseif sim.kills >= 1 then
					sim:act("throw", aim)
				end
			elseif distanceSquared < 29 then
				sim:act("primary", aim)
			end
		elseif sim.z > -8 and math.abs(sim.x) < 4 then
			-- Pass the right-hand end of the tall cabinet on the way to the exit.
			movement = direction(4.8 - sim.x, -7 - sim.z)
		end
		sim:advance(1 / hz, movement)
		for _, event in sim:drainEvents() do seen[event.kind] = true end
		if sim.phase == "dead" or sim.phase == "won" then break end
	end
	assert(sim.phase == "won" and sim.wave == 3 and sim.kills == 9, "Counterproof clear failed at " .. hz .. " Hz")
	for _, kind in { "grab", "fire", "throw", "punch", "kill", "exit", "won" } do
		assert(seen[kind], "Missing encounter event: " .. kind)
	end
	print("Counterproof cleared all three waves and reached the exit at " .. hz .. " Hz")
end

for _, hz in { 30, 60, 144 } do clearRoom(hz) end
