local Combat = require("../src/shared/Combat")
local Director = require("../src/shared/Director")
local Replay = require("../src/shared/Replay")
local S = require("./support/Scenario")
local run, close = S.run, S.close
local still = { x = 0, z = 0 }
local flow = { x = 0, z = 0, flow = true }
local forward = { x = 0, z = -1 }

local function crossing(hz)
	local lane = S.level()
	lane.waves = {{{x = 0, z = -18, gun = "pistol"}}}
	local sim = Combat.new(lane)
	run(sim, 1.25, flow, hz)
	local round = S.only(sim.shots)
	local time = sim.worldTime
	assert(sim:threat(round))
	assert(sim:act("jump") and not sim:act("jump"))
	run(sim, 1, still, hz)
	close(sim.worldTime, time + 0.425)
	close(sim.feet, 3.6125)
	close(sim.renderEye, sim.feet + 3.35)
	assert(sim.airborne and sim.vy == 0 and sim.clock == 0)
	assert(round.z >= 0 and not sim:threat(round))
	local height, z, frozen = sim.feet, round.z, sim.worldTime
	run(sim, 2, still, hz)
	assert(sim.feet == height and z == round.z and sim.worldTime == frozen)
	assert(not sim:act("jump"))
	run(sim, 0.5, flow, hz)
	assert(not sim.airborne and sim.feet == 0 and sim.phase == "play")
	local heard, landed = 0, 0
	for _, event in sim:drainEvents() do
		if event.kind == "whizz" and event.underfoot and not event.overhead then heard += 1 end
		if event.kind == "land" then
			landed += 1
			close(event.speed, 17)
		end
	end
	assert(heard == 1 and landed == 1)
	sim:reset()
	run(sim, 1.5, flow, hz)
	assert(sim:act("jump"))
	run(sim, 1, still, hz)
	assert(sim.phase == "dead" and sim.loss == "shot", "a late jump cannot clear the same shot")
	sim:reset()
	assert(sim.feet == 0 and sim.vy == 0 and not sim.airborne and sim.renderEye == 3.35)
end

local function platform(hz)
	local room = S.level()
	room.walls = {{x = 0, z = -7, w = 6, d = 4, h = 2.65}}
	local sim = Combat.new(room)
	run(sim, 0.5, forward, hz)
	close(sim.z, -4.07)
	assert(sim:act("jump"))
	run(sim, 0.5, forward, hz)
	run(sim, 0.5, flow, hz)
	assert(sim.z < -5 and sim.z > -9 and not sim.airborne)
	close(sim.feet, 2.65)
	close(sim.eye, 6)
	assert(sim:act("jump"))
	run(sim, 1, still, hz)
	close(sim.feet, 3.6125)
	assert(sim.vy == 0 and sim.airborne)
	run(sim, 0.5, flow, hz)
	close(sim.feet, 2.65)
	run(sim, 1, forward, hz)
	assert(sim.feet == 0 and not sim.airborne and sim.z < -17)
	room.walls[1].h = 3.95
	sim:reset()
	assert(sim:act("jump"))
	run(sim, 1, {x = 0, z = -1, flow = true}, hz)
	close(sim.z, -4.07)
	assert(sim.feet == 0)
end

for _, hz in {20, 30, 60, 144, 240} do
	crossing(hz)
	platform(hz)
end
print("A timed leap clears the shot at 20–240 Hz. Low cover supports landings and high cover blocks them")

-- A moving shot crosses the feet as they descend. It starts below the body
-- and is still inside the horizontal radius when contact happens.
local sim = Combat.new(S.level())
assert(sim:act("jump"))
run(sim, 1, still)
run(sim, 0.2, flow)
sim.shots[1] = {id = 1, x = 0, y = sim.feet + 0.117, z = -0.6, dx = 0, dy = 0, dz = 1, hostile = true}
sim:advance(1 / 120, flow)
assert(sim.phase == "dead" and sim.fatal.id == 1)
print("A descending foot intercepts a shot between ticks")

-- Both ends of this table are too far away to reach its center.
-- Approaching from either side must lead around to one of the long edges.
local tableRoom = S.level()
tableRoom.walls = {{x = 0, z = -7, w = 15, d = 2.4, h = 2.35}}
for _, side in {-1, 1} do
	tableRoom.waves = {{{x = 20 * side, z = -7}}}
	local encounter = Combat.new(tableRoom)
	assert(encounter:act("jump"))
	run(encounter, 0.5, forward)
	run(encounter, 5, flow)
	close(encounter.feet, 2.35)
	assert(encounter.loss == "strike" and S.only(encounter.enemies).aimPitch > 0.4)
end
print("Both approaches reach a player who stays on the binding table")

local room = S.level()
room.drops = {{ x = 0, z = -1, gun = "pistol" }}
room.panes = {{ x = 0, z = -2.8, w = 5, d = 0.08, h = 4.5 }}
local session = Director.new({room}, Combat, Replay)
local function input(dt, move, turn, actions)
	return session:step(dt, dt, 0, move, turn, 0, false, actions or {})
end
input(0, 0, 0, {"primary"})
input(0, 0, 0, {"grab", "jump"})
for _ = 1, 6 do input(0.2, 0, 0) end
local top = session.sim.renderEye
assert(session.sim.clock == 0 and session.sim.airborne)
for _ = 1, 40 do input(1 / 60, 0, math.pi / 20) end
close(session.sim.renderEye, top)
input(0, 0, 0, {"primary"})
local shot = S.only(session.sim.shots)
close(shot.y, top)
for _ = 1, 90 do input(1 / 60, -1, 0) end
assert(not session.sim.panes[1] and not session.sim.airborne)
local tape = session.tape
tape:begin()
local seen, last, peak = {}, 3.35, 0
while true do
	local frame, events, done = tape:sample(1 / 240)
	assert(math.abs(frame.renderEye - last) <= 17 / 240 + 1e-5, "jump cut in replay")
	last, peak = frame.renderEye, math.max(peak, frame.renderEye)
	for _, event in events do
		seen[event.kind] = (seen[event.kind] or 0) + 1
		if event.kind == "glass" then assert(event.y <= 4.5 and event.y >= 3) end
	end
	if done then break end
end
close(peak, top)
close(last, 3.35)
assert(seen.jump == 1 and seen.land == 1 and seen.glass == 1 and seen.fire == 1)
print("Airborne aim, a full turn, glass contact and a single landing survive replay")
