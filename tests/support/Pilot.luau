-- A shared input route for the simulation and the packaged keyboard test.
local function unit(x, z)
	local n = math.max(0.001, math.sqrt(x * x + z * z))
	return x / n, z / n
end

return function(run, frame, hz, curve, door)
	local level, sim = run.level, run.sim
	local function aim(target)
		local x, z = unit(target.x - sim.x, target.z - sim.z)
		return math.atan2(x, -z)
	end
	if frame == 0 and not level.volley then return 0, 0, aim(level.drops[1]), {"grab"} end
	local target = if level.gates then level.gates[door or 1] else level.exit
	if level.gates and sim.phase == "exit" and sim.z < level.bounds.minZ + 4.6 then
		local dx = target.x - sim.x
		if math.abs(dx) > 1 then return math.sign(dx), 0, 0, {} end
		return 0, -1, 0, {}
	end
	local distanceSquared = math.huge
	for _, enemy in sim.enemies do
		local distance = (enemy.x - sim.x) ^ 2 + (enemy.z - sim.z) ^ 2
		if distance < distanceSquared then target, distanceSquared = enemy, distance end
	end
	local yaw = aim(target)
	local x, z = math.sin(yaw), -math.cos(yaw)
	local actions = {}
	-- Solo practice still exercises the jump. Walk every Night Shift route.
	if not level.gates and level.scene == "bindery" and sim.phase == "exit" and sim.z < -10.5 then
		if sim.z > -14.55 and not sim.airborne and sim.feet == 0 then actions = { "jump" } end
		return x, z, yaw, actions
	end
	if next(sim.enemies) then
		local strafe = if distanceSquared < 25 then 0 else math.sin((frame - 1) / hz * 2 + curve) * 1.15
		x, z = unit(x + z * strafe, z - x * strafe)
		if level.volley then
			if frame == 1 then actions = {"primary"} end
		elseif sim.weapon ~= "fists" then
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
	return x, z, yaw, actions, level.volley and next(sim.enemies) ~= nil
end
