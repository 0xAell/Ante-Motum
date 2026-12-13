local Combat = require("../src/shared/Combat")
local S = require("./support/Scenario")

local idle, flow = {x = 0, z = 0}, {x = 0, z = 0, flow = true}
local ahead, side = {x = 0, y = 0, z = -1}, {x = 1, y = 0, z = 0}
local function lane()
	local level = S.level()
	level.volley = true
	level.waves = {{{x = -30, z = 28}}}
	return level
end

-- A spread counts as one sound. A bench lower than the source leaves
-- that side open. Turning around exchanges the returns.
do
	local map=lane()
	map.bounds.maxX=23
	map.walls={{x=-4,z=0,w=2,d=3,h=5},{x=5,z=0,w=2,d=3,h=1.8}}
	for _,sign in {-1,1} do
		local sim=Combat.new(map)
		assert(sim:act("prism") and sim:act("primary",{x=0,y=.32,z=sign}))
		local n=0
		for _,e in sim:drainEvents() do
			if e.kind~="fire" then continue end
			n+=1
			if e.side then
				assert(not e.left and not e.right)
			else
				S.close(e.left,if sign<0 then 3 else 23)
				S.close(e.right,if sign<0 then 23 else 3)
			end
		end
		assert(n==3)
	end
end

-- Check the playable pair at all three grades. Neither a long update
-- nor an upgrade may change the time between the first few shots.
do
	local Vault = require("../src/shared/Vault")
	for _, id in Vault.ids do
		for _, marks in {0, Vault.epic, Vault.solar} do
			for _, hz in {5, 20, 30, 60, 120, 144, 240} do
				local map = lane()
				map.item, map.partner = Vault.item(id, marks), Vault.item(2-id, marks)
				local sim = Combat.new(map)
				assert(sim:act("primary", ahead))
				local t, period = 0, if id == 0 then 1/8 else 1/4
				while t < .8 - 1e-8 do
					local dt = math.min(.8-t, 1/hz)
					sim:advance(dt, idle, nil, ahead)
					t += dt
					assert(sim.shotsFired == 1 + math.floor((t+1e-8)/period))
				end
				local shots = sim.shotsFired
				assert(shots == (if id == 0 then 7 else 4))
				S.run(sim, 1, idle, hz)
				assert(sim.shotsFired == shots and sim.ammo == sim.capacity)
				assert(sim.partner.ammo == map.partner.capacity)
			end
		end
	end
end
print("Origin 8/s and Meridian 4/s hold their rhythm at every grade from 5 to 240 Hz")

-- No render-rate-dependent cooldown or free shot on release. A press can
-- stop on contact, while a continued hold advances the room between bursts.
local function burst(hz)
	local sim = Combat.new(lane())
	assert(sim:act("primary", ahead))
	for _ = 1, 2 * hz do sim:advance(1/hz, idle, nil, ahead) end
	local shots, refills = sim.shotsFired, sim.refills
	local ammo = sim.ammo
	S.run(sim, 0.3, idle, hz)
	local stopped = sim.worldTime
	S.run(sim, 1, idle, hz)
	assert(sim.shotsFired == shots and sim.worldTime == stopped and sim.ammo == 8)
	assert(not sim:act("throw", side) and not sim:act("grab", side))
	assert(not sim:grabTarget(ahead) and not sim:returnTarget(ahead))
	return shots, refills, ammo, stopped
end
local shots, refills, ammo, elapsed = burst(120)
assert(shots == 13 and refills == 1 and ammo == 3)
for _, hz in {5, 20, 30, 60, 144, 240} do
	local fired, cycles, left, time = burst(hz)
	assert(shots == fired and cycles == refills and left == ammo)
	S.close(time, elapsed)
end
print("Held Pulse, refill, release and a 200 ms hitch agreed from 5 to 240 Hz")

do
	local map = lane()
	map.waves = {{{x = 0, z = -4, gun = "pistol", shell = true}, {x = 0, z = -8, gun = "pistol", shell = true}}}
	local sim = Combat.new(map)
	for i = 1, 4 do
		assert(sim:act("primary", ahead))
		S.run(sim, 0.15, flow)
		assert(sim.precision.streak == i and sim.precision.landed == i)
	end
	assert(sim.kills == 2 and sim.ammo == 8 and S.has(sim:drainEvents(), "streak"))
	sim:reset()
	assert(sim.precision.best == 0 and sim.precision.flash == 0)
	map.waves[1][2] = {x = -30, z = 28}
	sim = Combat.new(map)
	sim:act("prism")
	assert(sim:act("primary", ahead))
	S.run(sim, 0.33, flow)
	assert(sim.shells == 1 and sim.kills == 1 and sim.precision.streak == 1)
	assert(sim:act("primary", side))
	S.run(sim, 0.6, flow)
	assert(sim.precision.streak == 0 and sim.precision.best == 1 and sim.precision.landed == 1)
end

do
	local map = lane()
	map.waves = {{{x = 0, z = -4, gun = "pistol", shell = true}}}
	local sim = Combat.new(map)
	assert(sim:act("primary", side))
	S.run(sim, 0.14, flow)
	assert(sim:act("primary", ahead))
	S.run(sim, 0.1, flow)
	assert(sim.shells == 1 and sim.precision.first == 1 and sim.precision.streak == 0)
	S.run(sim, 0.31, flow)
	assert(sim.precision.first == 3 and sim.precision.streak == 1 and not next(sim.precision.waiting))
end
print("Four-hit energy bonus, one credit per fan and out-of-order contacts verified")

do
	local sim = Combat.new(lane())
	assert(sim:act("prism") and sim:act("primary", ahead))
	local rays = 0
	for _, shot in sim.shots do
		assert(shot.gun == "prism")
		rays += 1
	end
	assert(rays == 3 and sim.ammo == 7)
	assert(sim:act("bank") and not sim:act("primary", ahead))
	assert(sim:act("bank") and sim.weapon == "pulse" and sim.ammo == 7)
	S.run(sim, 0.4, idle)
	assert(sim.clock == 0 and sim.shotsFired == 1)
	assert(sim:act("primary", side))
	assert(sim:act("retry") and sim.ammo == 8 and sim.refill == 0 and not next(sim.shots))
end

do
	local map = lane()
	map.waves = {{{x = 0, z = -5, gun = "pistol", shell = true}}}
	local sim = Combat.new(map)
	assert(sim:act("primary", ahead))
	S.run(sim, 0.28, idle)
	local e = S.only(sim.enemies)
	assert(not e.shell and e.stagger > 0 and sim.shells == 1 and sim.kills == 0)
	assert(sim:act("primary", ahead))
	S.run(sim, 0.18, idle)
	assert(sim.direct == 1 and sim.phase == "exit" and sim.shotsFired == 2)
	assert(not sim:act("primary", ahead))
	sim:reset()
	assert(S.only(sim.enemies).shell and sim.shells == 0)
end
