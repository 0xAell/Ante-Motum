local Combat = require("../src/shared/Combat")
local Levels = require("../src/shared/Levels")
local Replay = require("../src/shared/Replay")
local Director = require("../src/shared/Director")
local forward = { x = 0, y = 0, z = -1 }
local idle = { x = 0, z = 0 }
local flow = { x = 0, z = 0, flow = true }

local function count(items)
	local n = 0
	for _ in items do n += 1 end
	return n
end

local function simulate(sim, seconds, move)
	for _ = 1, math.round(seconds * 120) do sim:advance(1 / 120, move) end
end

-- Hold in the central lane of Lightwell, release, then redirect the suspended shot.
local sim = Combat.new(Levels[3])
simulate(sim, 1.5, flow)
assert(sim.z == Levels[3].spawn.z and sim.clock == 1)
local shot = sim:returnTarget(forward)
assert(shot and shot.hostile and sim.z - shot.z < 7)
local heldZ = shot.z
simulate(sim, 1.5, idle)
assert(shot.z == heldZ and sim.clock == 0)
assert(not sim:returnTarget({x = 0, y = 0, z = 1}))
assert(sim:act("primary", forward))
assert(shot.returned and not shot.hostile and sim.returns == 1)
simulate(sim, 0.22, flow)
assert(sim.kills == 1 and sim.shots[shot.id] == nil and sim.phase == "play")
print("Flow, release, facing check and return confirmed")

-- Three trajectories intersect one sheet. It should break once, then restore on retry.
sim = Combat.new(Levels[4])
assert(sim:act("grab", forward) and sim.weapon == "prism")
simulate(sim, 0.1, idle)
assert(sim:act("primary", forward))
assert(count(sim.shots) == 3 and sim.ammo == 1 and sim.shotsFired == 1)
simulate(sim, 0.25, idle)
assert(count(sim.panes) == 3)
simulate(sim, 0.2, flow)
assert(count(sim.panes) == 2 and sim.kills == 1)
local breaks = 0
for _, event in sim:drainEvents() do
	if event.kind == "glass" then breaks += 1 end
end
assert(breaks == 1)
assert(sim:act("throw", forward))
assert(sim:act("grab", forward) and sim.weapon == "prism" and sim.ammo == 1)
sim:reset()
assert(count(sim.panes) == 3 and sim.shotsFired == 0 and sim.weapon == "fists")
print("Prism fan, frozen glass, one fracture per pane, catch and retry confirmed")

local run = Director.new(Levels, Combat, Replay)
local function tick(dt, actions, advance)
	return run:step(dt, dt, 0, 0, 0, 0, advance, actions)
end
tick(0, { "left" }, false)
assert(run.index == 4 and run.mode == "title")
tick(0, { "right" }, false)
tick(0, { "primary" }, false)
assert(run.index == 1 and run.mode == "play" and run.sim.kills == 0)
tick(0, { "grab" }, false)
tick(1/60, { "primary" }, false)
for _ = 1, 6 do tick(1/60, {}, false) end
assert(run.sim.shotsFired == 1, "An early press during pickup should fire exactly once")
for _ = 1, 600 do tick(1/60, {}, false) end
assert(run.tape.duration < 0.2, "Ten seconds of stillness leaked into replay")
for _ = 1, 300 do tick(1/60, {}, true) end
assert(run.mode == "dead")
tick(1/60, { "retry" }, false)
assert(run.mode == "play" and run.attempts == 2 and run.tape.duration == 0)
tick(1/60, { "menu" }, false)
assert(run.mode == "title" and run.sim.worldTime == 0)
print("Room selection, input buffering, idle compression and immediate retry confirmed")

-- Playback visits retained events once in order, including after the ring buffer wraps.
local tape = Replay.new()
local frozen = Combat.new(Levels[1])
for i = 1, 3100 do
	local yaw = if i % 2 == 0 then 0.02 else math.pi * 2 - 0.02
	tape:record(frozen, yaw, 1 / 60, 1 / 60, { { kind = "frame", index = i } })
end
assert(#tape.frames < 3100 and tape.head ~= 1)
local previous = 3100 - #tape.frames
tape:begin()
for _ = 1, 2000 do
	local frame, events, done = tape:sample(1 / 30)
	assert(math.cos(frame.yaw) > 0.998)
	for _, event in events do
		if event.kind == "frame" then
			assert(event.index == previous + 1)
			previous = event.index
		end
	end
	if done then break end
end
assert(previous == 3100)
print("Bounded playback, angle wrap and ordered event delivery confirmed")
