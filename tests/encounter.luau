local Combat = require("../src/shared/Combat")
local Replay = require("../src/shared/Replay")
local S = require("./support/Scenario")
local run, only, close = S.run, S.only, S.close

local flow = {x = 0, z = 0, flow = true}
local still = {x = 0, z = 0}
local right = {x = 1, z = 0, flow = true}
local forward = {x = 0, y = 0, z = -1}

local function lane(gun, ammo)
	local map = S.level()
	map.waves = {{{x = 0, z = -18, gun = gun, ammo = ammo}}}
	return map
end

local function dodge(hz)
	local sim = Combat.new(lane("pistol", 2))
	local e = only(sim.enemies)
	run(sim, 0.95, flow, hz)
	assert(e.windup >= 0.75 and e.lockYaw and not next(sim.shots))
	local charge, yaw = e.windup, e.yaw
	run(sim, 0.5, still, hz)
	assert(e.windup == charge and e.yaw == yaw)
	run(sim, 0.25, right, hz)
	local shot = only(sim.shots)
	assert(sim.x > 2 and e.ammo == 1 and not e.lockYaw and not sim:threat(shot))
	close(shot.dx, 0)
	close(shot.dz, 1)
	local locks = 0
	for _, event in sim:drainEvents() do
		if event.kind == "lock" then locks += 1 end
	end
	assert(locks == 1)
	run(sim, 0.8, flow, hz)
	local x, z, progress = e.x, e.z, e.shuffle
	assert(sim.phase == "play" and progress > 0 and progress < 1)
	run(sim, 0.5, still, hz)
	assert(e.x == x and e.z == z and e.shuffle == progress and sim.clock == 0)
	run(sim, 0.55, flow, hz)
	close(math.sqrt(e.x^2 + (e.z + 18)^2), 2.6)
	assert(e.shuffle == 0 and e.ammo == 1)
	run(sim, 1.6, flow, hz)
	assert(sim.loss == "shot" and e.gun == "fists")
	local drop = only(sim.drops)
	assert(drop.gun == "pistol" and drop.ammo == 0)
end

for _, hz in {20, 30, 60, 144, 240} do dodge(hz) end
print("Late sidesteps beat the locked angle. Footwork freezes mid-step and the next shot tracks again at 20–240 Hz")

-- After a cue the shot still launches even when cover obscures the player.
local corner = lane("pistol", 2)
corner.walls = {{x = 1.28, z = -2.8, w = 2, h = 5, d = 1}}
local cover = Combat.new(corner)
run(cover, 0.95, flow)
local shooter = only(cover.enemies)
assert(shooter.lockYaw and cover:chargeThreat(shooter))
run(cover, 0.1, right)
assert(shooter.lockYaw and cover:chargeThreat(shooter), "still partly exposed")
run(cover, 2 / 60, right)
assert(shooter.lockYaw and not cover:chargeThreat(shooter))
run(cover, 10 / 60, right)
close(only(cover.shots).dx, 0)
assert(only(cover.enemies).ammo == 1)
run(cover, 0.5, flow)
assert(cover.phase == "play")

local split = lane("prism", 1)
split.waves[1][1].z = -10
local edge = Combat.new(split)
run(edge, 1.15, flow)
run(edge, 0.2, right)
local prism = only(edge.enemies)
assert(prism.lockYaw and edge.x > 1.8 and edge:chargeThreat(prism))
print("The warning clears behind cover and stays on for a side ray of a locked Prism")

-- A lane too close to a wall can only open on the opposite side.
local narrow = lane("pistol", 2)
narrow.bounds.minX = -1.1
local wall = Combat.new(narrow)
run(wall, 1, flow)
run(wall, 1.6, {x = 0, z = 0, flow = true, low = true})
close(only(wall.enemies).x, 2.6)
narrow.bounds.maxX = 1.1
local boxed = Combat.new(narrow)
run(boxed, 1, flow)
run(boxed, 1.6, {x = 0, z = 0, flow = true, low = true})
close(only(boxed.enemies).x, 0)
print("A blocked step uses the opposite side or stays put when neither side fits")

-- A fan costs one charge. An empty drop stays empty and can still be thrown.
local short = lane("prism", 1)
short.waves[1][1].z = -6
local fan = Combat.new(short)
run(fan, 1.2, flow)
run(fan, 0.25, {x = 0, z = 0, flow = true, low = true})
local count = 0
for _ in fan.shots do count += 1 end
assert(count == 3 and only(fan.enemies).ammo == 0)
run(fan, 0.4, {x = 0, z = 0, flow = true, low = true})
assert(only(fan.enemies).gun == "fists" and only(fan.drops).ammo == 0)
assert(S.has(fan:drainEvents(), "spent"))
assert(fan:act("grab", forward) and fan.ammo == 0 and fan.weapon == "prism")
assert(fan:act("throw", forward) and only(fan.drops).thrown)
run(fan, 0.15, flow)
assert(only(fan.enemies).stagger > 0)

local parry = Combat.new(lane("pistol", 3))
run(parry, 1.5, flow)
assert(parry:act("primary", forward))
run(parry, 0.25, flow)
assert(parry.kills == 1 and parry.returns == 1 and parry.crossfires == 0)
assert(only(parry.drops).ammo == 2)
print("The Prism spends a single charge, an empty figure closes the gap, and a return leaves only unspent rounds")

-- A nearer figure blocks a shot, its warning and its return prompt.
local line = S.level()
line.waves = {{{x = 0, z = -6.5, gun = "pistol"}, {x = 0, z = -3.5, gun = "prism"}}}
local sim, tape = Combat.new(line), Replay.new()
local function record(count)
	for _ = 1, count do
		sim:advance(1 / 60, flow)
		tape:record(sim, 0, 0, 1 / 60, sim:drainEvents())
	end
end
record(67)
local shot = only(sim.shots)
assert(not sim:threat(shot) and not sim:returnTarget(forward))
record(55)
assert(sim.phase == "play" and sim.kills == 1 and sim.crossfires == 1 and sim.shotsFired == 0)
assert(only(sim.enemies).id == shot.enemyId and only(sim.drops).gun == "prism")
tape:begin()
local mark = only(tape.marks)
assert(mark.kind == "kill" and mark.crossfire)
local frame, sound = tape:sample(mark.time)
assert(S.has(sound, "kill") and frame.kills == 1)
local moving = only(tape:sample(tape.duration - tape.time - 0.004).enemies)
assert(moving.shuffle > 0 and moving.shuffle < 1)
close(moving.x, -2.6 * moving.shuffle, 1e-4)
sim:reset()
assert(sim.crossfires == 0 and sim.kills == 0)
print("A nearer figure takes the hit, suppresses the alert and leaves a crossfire mark with the sidestep intact on replay")

local function crowd(walls, group)
	local hall = S.level()
	hall.walls, hall.waves = walls, {group}
	local chase = Combat.new(hall)
	local spread = 0
	for _ = 1, 4 * 120 do
		chase:advance(1 / 120, flow)
		for _, a in chase.enemies do
			assert((a.x - chase.x)^2 + (a.z - chase.z)^2 >= 1.65^2 - 1e-6)
			for _, b in chase.enemies do
				if a.id >= b.id then continue end
				assert((a.x - b.x)^2 + (a.z - b.z)^2 >= 1.65^2 - 1e-6)
				spread = math.max(spread, math.abs(a.x - b.x))
			end
		end
		if chase.phase == "dead" then break end
	end
	assert(chase.loss == "strike" and spread > 1.65)
end
crowd({}, {{x = 0, z = -8}, {x = 0, z = -10}, {x = 0, z = -12}})
crowd({{x = 0, z = -8, w = 5, d = 2, h = 5}},
	{{x = 0, z = -14}, {x = -2, z = -14}, {x = 2, z = -14}, {x = 0, z = -16}})
print("Figures fan out and close in around a pillar without stacking or passing through each other")
