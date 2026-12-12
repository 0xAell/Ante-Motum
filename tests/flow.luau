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
assert(run.index == #Levels and run.mode == "title")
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
	local events = { { kind = "frame", index = i } }
	if i % 100 == 0 then table.insert(events, {kind = "kill"}) end
	tape:record(frozen, yaw, 1 / 60, 1 / 60, events)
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
assert(#tape.marks == 27)
tape:begin(3.25)
assert(#tape.marks == 2 and tape:jump(-1) and tape.selected == 2)
assert(tape:jump(1) and tape.selected == 1 and tape.time >= tape.startTime)
local _, seekEvents = tape:sample(0)
assert(#seekEvents == 1 and seekEvents[1].kind == "reset")
print("Bounded playback, angle wrap and ordered event delivery confirmed")

-- A view that travels all the way around and stops at the original direction
-- must retain the turn, without retaining the long pause that follows it.
for _, hz in {30, 60, 144, 240} do
	local turn = Replay.new()
	turn:record(frozen, 0, 0, 0, {})
	for i = 1, hz * 2 do
		turn:record(frozen, math.pi * i / hz, 0, 1 / hz, {})
	end
	for _ = 1, 5 * hz do turn:record(frozen, 0, 0, 1 / hz, {}) end
	turn:record(frozen, 0, 0, 0, {{ kind = "end" }})
	assert(turn.duration < 0.90 and turn.duration > 0.72)
	turn:begin()
	local traveled, last = 0, 0
	while true do
		local frame, _, done = turn:sample(1 / hz)
		local step = (frame.yaw - last + math.pi) % (2 * math.pi) - math.pi
		assert(step >= -1e-6 and step <= 8 / hz + 1e-5)
		traveled += step
		last = frame.yaw
		if done then break end
	end
	assert(math.abs(traveled - math.pi * 2) < 1e-5)
end
print("Full turn retained through stationary pauses from 30 to 240 Hz")

local function reviewLoss(kind, hz)
	local level = {
		spawn = {x = 0, z = 0, yaw = 0}, bounds = {minX = -64, maxX = 64, minZ = -64, maxZ = 64},
		walls = {}, drops = {}, waves = {{{x = 0, z = 48, gun = kind}}}, exit = {x = 0, z = -20},
	}
	local session = Director.new({level}, Combat, Replay)
	local function step(action)
		return session:step(1/hz, 1/hz, 0, 0, 0, 0, true, if action then {action} else {})
	end
	step("primary")
	for _ = 1, hz * 8 do
		step(nil)
		if session.mode == "dead" then break end
	end
	local record = session.tape
	assert(session.mode == "dead" and record.duration > 3.25)
	assert(session.sim.loss == (if kind == "fists" then "strike" else "shot"))
	assert(session.best[1] == nil and session.sim.fatal.id)
	if kind == "fists" then
		local id = session.sim.fatal.id
		assert(session.sim.enemies[id].windup == 1 and record.frames[record.tail].enemies[id].windup == 1)
	end
	local _, events = step("watch")
	assert(session.review and #events == 1 and events[1].kind == "reset")
	assert(record:progress() == 0 and record.time > 0)
	assert(#record.marks == 1 and record.marks[1].kind == "dead" and record.marks[1].time == record.duration)
	assert(math.abs(record.duration - record.time - 3.25) < 1e-5)
	local elapsed, tracked, deaths, last = 0, false, 0, 0
	while session.mode == "replay" do
		local frame, these = step(nil)
		for _, event in these do
			if event.kind == "dead" then deaths += 1 end
			assert(event.kind ~= "reset" and event.kind ~= "wave")
		end
		if session.focus == 1 then
			tracked = true
			assert(math.cos(frame.yaw) < -0.999)
			assert(frame.aimYaw == 0 and frame.aimPitch == 0)
		end
		assert(record:progress() >= last)
		last = record:progress()
		elapsed += 1 / hz
		assert(elapsed < 5.0)
	end
	assert(tracked and deaths == 1 and elapsed >= 4.8 and session.mode == "dead")
	assert(record.frames[record.tail].yaw == 0 and record:progress() == 1)
	step("watch")
	step("primary")
	assert(session.mode == "dead" and session.attempts == 1)
	step("watch")
	step("retry")
	assert(session.mode == "play" and session.attempts == 2 and session.yaw == 0 and not session.sim.fatal)
end
for _, hz in {30, 60, 144} do
	reviewLoss("fists", hz)
	reviewLoss("pistol", hz)
end
print("Last Hit tracks the unseen attack, keeps the original tape and never awards a clear")

-- Rush the next entrance during the warning. Moving it must not retroactively
-- move earlier frames of that take or the spawn points stored in the room.
local function entrance(hz)
	local room = {
		spawn = {x = 0, z = 0, yaw = 0}, bounds = {minX = -16, maxX = 16, minZ = -18, maxZ = 18},
		walls = {}, drops = {}, waves = {{{x = 0, z = -4}}, {{x = 0, z = -9, gun = "prism"}}},
		exit = {x = 0, z = -15},
	}
	local take = Director.new({room}, Combat, Replay)
	local function step(z, actions)
		take:step(1/hz, 1/hz, 0, z, 0, 0, false, actions)
	end
	step(0, {"primary"})
	step(0, {"primary"})
	for _ = 1, hz do step(0, {}) end
	local game = take.sim
	local first = game.arrivals
	assert(game.kills == 1 and first == room.waves[2] and game.clock == 0)
	local second
	for _ = 1, hz do
		step(-1, {})
		if game.wave == 2 then break end
		if game.arrivals ~= first then second = game.arrivals end
	end
	assert(second and second[1].x ~= 0 and first[1].x == 0 and first[1].z == -9)
	local _, live = next(game.enemies)
	assert(game.wave == 2 and not game.arrivals and live.gun == "prism")
	assert(math.abs(live.x - second[1].x) < 0.21 and math.abs(live.z - second[1].z) < 0.21)
	take.tape:begin()
	local seen = {}
	while true do
		local sample, _, done = take.tape:sample(1/120)
		if sample.arrivals then seen[sample.arrivals] = true end
		if done then break end
	end
	assert(seen[first] and seen[second])
	step(0, {"retry"})
	assert(game.wave == 1 and not game.arrivals and not game.waveDelay)
end
for _, hz in {30, 60, 144} do entrance(hz) end
print("A rushed entrance relocated safely and both marker positions survived playback")
