local Combat = require("../src/shared/Combat")
local Replay = require("../src/shared/Replay")
local Director = require("../src/shared/Director")
local Scenario = require("./support/Scenario")
local map, run, close = Scenario.level, Scenario.run, Scenario.close

local stand = { x = 0, z = 0 }
local duck = { x = 0, z = 0, low = true }
local flow = { x = 0, z = 0, flow = true }
local waitLow = { x = 0, z = 0, low = true, flow = true }
local forward = { x = 0, y = 0, z = -1 }

local function fireLane(hz)
	local lane = map()
	lane.waves = {{{ x = 0, z = -18, gun = "pistol" }}}
	local sim = Combat.new(lane)
	run(sim, 1.5, flow, hz)
	local _, s = next(sim.shots)
	assert(s and s.dy == 0 and sim:threat(s))
	local height, time = sim.eye, sim.worldTime
	run(sim, 0.5, duck, hz)
	close(sim.eye, 1.55)
	close(sim.worldTime, time + (height - sim.eye) / 15)
	assert(sim.clock == 0 and sim.phase == "play" and not sim:threat(s))
	local z = s.z
	run(sim, 0.5, duck, hz)
	assert(s.z == z and sim.renderEye == sim.eye)
	run(sim, 0.5, waitLow, hz)
	local overhead = 0
	for _, event in sim:drainEvents() do
		if event.kind == "whizz" and event.overhead then overhead += 1 end
	end
	assert(overhead == 1 and s.z > 0 and sim.phase == "play")
	run(sim, 3, waitLow, hz)
	assert(sim.phase == "dead" and sim.loss == "shot", "the next attack should adjust to the lower stance")
	local lowAim = false
	for _, event in sim:drainEvents() do
		if event.kind == "fire" and event.dy < -0.09 then lowAim = true end
	end
	assert(lowAim)
	sim:reset()
	assert(sim.eye == height and sim.renderEye == height and sim.slide == 0)
	run(sim, 1, flow, hz)
	run(sim, 1, waitLow, hz)
	assert(sim.phase == "play", "changing height in the last quarter of a charge must beat it")
	sim:reset()
	run(sim, 2, flow, hz)
	assert(sim.loss == "shot", "the same round must hit at standing height")
end

local function slide(hz)
	local runGame = Director.new({map()}, Combat, Replay)
	runGame:step(0, 0, 0, 0, 0, 0, false, {"primary"})
	local started, dt = 0, 1 / hz
	local function travel(seconds, z, low)
		for _ = 1, math.round(hz * seconds) do
			local _, events = runGame:step(dt, dt, 0, z, 0, 0, false, {}, low)
			for _, event in events do
				if event.kind == "slide" then started += 1 end
			end
		end
	end
	local sim = runGame.sim
	travel(0.5, -1, false)
	close(sim.speed, 15)
	travel(1, -1, true)
	close(sim.speed, 6)
	assert(sim.slide == 0 and started == 1)
	travel(0.5, 0, true)
	local still = sim.worldTime
	travel(0.5, 0, true)
	assert(sim.worldTime == still and sim.clock == 0)
	travel(0.5, 0, false)
	close(sim.eye, 3.35)
	close(sim.worldTime, still + 0.12)
	local record = runGame.tape
	record:begin()
	local slides, lowest, previous = 0, 4, 3.35
	while true do
		local frame, events, done = record:sample(1 / 240)
		for _, event in events do
			if event.kind == "slide" then slides += 1 end
		end
		assert(math.abs(frame.renderEye - previous) <= 15 / 240 + 1e-6)
		lowest = math.min(lowest, frame.renderEye)
		previous = frame.renderEye
		if done then break end
	end
	close(lowest, 1.55)
	close(previous, 3.35)
	assert(slides == 1)
	return sim.z
end

local distance
for _, hz in {30, 60, 144, 240} do
	fireLane(hz)
	local z = slide(hz)
	if distance then close(z, distance) end
	distance = z
end
print("Late duck, overhead pass, follow-up aim and slide playback agree from 30 to 240 Hz")

local room = map()
room.walls = {{x = 0, z = -2, w = 8, d = 1, h = 2.15}}
room.drops = {{x = 0, z = 0, gun = "pistol", ammo = 3}}
room.waves = {{{x = 0, z = -7, gun = "pistol"}}}
local sim = Combat.new(room)
assert(sim:act("grab", forward))
local pushing = { x = 0, z = -1, low = true }
run(sim, 0.6, pushing, 120)
assert(sim.clock == 0 and sim.speed == 0 and sim.eye < 2.15)
assert(sim:act("primary", forward))
run(sim, 0.5, pushing, 120)
assert(not next(sim.shots) and sim.kills == 0)
local blocked = false
for _, event in sim:drainEvents() do
	if event.kind == "impact" then
		close(event.y, sim.eye)
		close(event.z, -1.5)
		blocked = true
	end
end
assert(blocked and not sim:strikeTarget(forward))
run(sim, 0.5, stand, 120)
assert(sim:act("primary", forward))
run(sim, 0.5, stand, 120)
assert(sim.kills == 1 and sim.phase == "exit")
print("Low cover stops shots while crouched, even with forward held. Rising clears the sightline")
