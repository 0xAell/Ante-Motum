local Flight = require("../src/shared/Flight")
local Replay = require("../src/shared/Replay")
local Combat = require("../src/shared/Combat")
local Scenario = require("./support/Scenario")
local room, close = Scenario.level(), Scenario.close

-- Floor, perimeter and a fast crossing of a very thin upright panel.
local t, nx, ny, nz = Flight.contact(room, 0, 5, 0, 2, 0, 0, 0.1)
close(t, math.sqrt(2 * 4.9 / Flight.gravity))
assert(nx == 0 and ny == 1 and nz == 0)
t, nx, ny, nz = Flight.contact(room, 48, 2, 0, 12, 0, 0, 0.2)
close(t, 0.15)
assert(nx == -1 and ny == 0 and nz == 0)
room.walls = {{x = 1, z = 3, w = 4, d = 0.04, h = 5}}
t, nx, ny, nz = Flight.contact(room, 0, 2, 0, 0, 0, 30, 0.08)
close(t, 2.9 / 30)
assert(nx == 0 and ny == 0 and nz == -1)

-- Approach from above. Only the middle trajectory lands on the bench.
room.walls = {{x = 0, z = -4, w = 4, d = 4, h = 2}}
local floor = math.sqrt(2 * 4 / Flight.gravity)
for _, vz in {-2, -9, -30} do
	t, nx, ny, nz = Flight.contact(room, 0, 4.05, 0, 0, 0, vz, 0.05)
	close(t, if vz == -9 then math.sqrt(4 / Flight.gravity) else floor)
	assert(nx == 0 and ny == 1 and nz == 0)
end
print("Debris contacts the floor, perimeter, thin faces and bench tops in flight order")

-- An impact occurs before the review window. Its pose must survive the
-- intervening turn, without a second hit event, until it ages out in room time.
room = Scenario.level()
room.waves = {{{x = 0, z = -4}}}
local game = Combat.new(room)
local tape = Replay.new()
local forward = { x = 0, y = 0, z = -1 }
tape:record(game, 0, 0, 0, game:drainEvents())
assert(game:act("primary", forward))
local events = game:drainEvents()
local hit
for _, event in events do
	if event.kind == "kill" then hit = event end
end
assert(hit and hit.time == 0 and hit.pose and hit.pose.z == -4 and hit.pose.gun == "fists")
tape:record(game, 0, 0, 0.1, events)
for i = 1, 120 do tape:record(game, i * 0.2, 0, 1 / 60, {}) end
assert(tape.duration > 2.2)
tape:begin(0.45)
local _, reset = tape:sample(0)
assert(#reset == 1 and reset[1].kind == "reset" and reset[1].debris[1] == hit)
local _, during = tape:sample(0.1)
assert(#during == 0)
for _ = 1, 180 do
	game:advance(1 / 60, { x = 0, z = 0, flow = true })
	tape:record(game, 24, 0, 1 / 60, {})
end
tape:begin(0.45)
local _, late = tape:sample(0)
assert(#late == 1 and #late[1].debris == 0)
print("Recent breaks survive replay cuts and expire with elapsed world time")
