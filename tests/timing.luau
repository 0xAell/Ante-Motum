-- The same gestures can land in one render, several renders, or a long frame.
local Combat = require("../src/shared/Combat")
local Director = require("../src/shared/Director")
local Levels = require("../src/shared/Levels")
local Replay = require("../src/shared/Replay")
local check = require("./support/Scenario")

local function opening(hz)
	local run = Director.new(Levels, Combat, Replay)
	local function step(dt, actions, walk, look)
		return run:step(dt, dt, walk or 0, 0, look or 0, 0, false, actions)
	end
	step(0, {"primary"})
	local sim, events = step(1 / hz, {"primary", "grab"})
	local kinds = {}
	for _, event in events do table.insert(kinds, event.kind) end
	assert(table.concat(kinds, ",") == "punch,stagger,grab")
	assert(sim.weapon == "pistol")
	step(0.2, {"primary"})
	assert(not run.pending and sim.shotsFired == 1 and sim.kills == 1)

	-- Reversing the first two presses picks up the loose pistol and queues
	-- a shot. Count the ticks from the pickup to the first legal shot.
	step(0, {"retry"})
	step(1 / hz, {"grab", "primary"})
	for _ = 2, hz / 2 do step(1 / hz, {}) end
	assert(sim.kills == 1 and sim.shotsFired == 1 and not run.pending)
	check.close(sim.worldTime, 8 / 120)
	step(0, {"retry"})
	step(0.2, {"grab", "primary"})
	assert(sim.kills == 1 and sim.shotsFired == 1 and not run.pending)
	check.close(sim.recovery, 0.24 - 14 / 120)

	-- Looking around during a sprint used to compress this entire turn
	-- into a single sample. Limit the recorded turn without delaying aim.
	step(0, {"retry"})
	for _ = 1, math.round(hz / 4) do step(1 / hz, {}, 1) end
	local angle = math.rad(140)
	step(1 / hz, {}, 1, angle)
	check.close(run.yaw, angle)
	local tape, last, time = run.tape, 0, sim.worldTime
	tape:begin()
	repeat
		local frame, _, done = tape:sample(1 / 240)
		assert(frame.yaw >= last - 1e-6 and frame.yaw - last <= 8 / 240 + 1e-6)
		last = frame.yaw
	until done
	check.close(last, angle)
	check.close(sim.worldTime, time)
end

for _, hz in {20, 30, 60, 144, 240} do opening(hz) end
print("Ordered presses, buffered attacks and moving turns passed at 20–240 Hz and through a 200 ms hitch")

-- Fire on the final tick of deceleration. The shot should still clear the hand.
local room = check.level()
room.drops = {{x = 0, z = -2, gun = "pistol", ammo = 3}}
local idle, forward = {x = 0, z = 0}, {x = 0, y = 0, z = -1}
local sim = Combat.new(room)
assert(sim:act("grab", forward))
sim:advance(0.1, idle)
sim:advance(0.1, {x = 1, z = 0})
sim:advance(0.075, idle)
assert(sim.speed > 0 and sim.speed < 1)
assert(sim:act("primary", forward))
sim:advance(0.25, idle)
local shot = check.only(sim.shots)
assert(sim.clock == 0 and shot.ox == sim.x and shot.oz == sim.z)
check.close(shot.oz - shot.z, 95 * 8 / 120)
check.run(sim, 0.5, idle)
check.close(shot.oz - shot.z, 95 * 8 / 120)
print("Braking on the trigger tick preserves the full shot and freezes it in flight")
