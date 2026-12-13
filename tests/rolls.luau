local Vault = require("../src/shared/Vault")
local Combat = require("../src/shared/Combat")
local Replay = require("../src/shared/Replay")
local S = require("./support/Scenario")

local idle, flow = {x=0,z=0},{x=0,z=0,flow=true}
local ahead = {x=0,y=0,z=-1}
local function map(id, targets, marks)
	local m = S.level()
	m.volley = true
	m.item = Vault.item(id, marks or 1)
	m.waves = {targets or {{x=0,z=-8,gun="pistol"}}}
	return m
end

-- The last cell can launch multiple rays but has one recharge cue.
-- Playback must keep the emitter tint and the initial empty pose.
do
	local sim = Combat.new(map(1))
	sim.ammo = 1
	assert(sim:act("prism") and sim:act("primary", ahead))
	local events, cycles = sim:drainEvents(), 0
	for _, e in events do
		if e.kind=="fire" then assert((e.cells==0)==not e.side) end
		if e.cycle then
			cycles += 1
			S.close(e.cycle, sim.refillLength)
		end
	end
	assert(cycles == 1)
	local take = Replay.new()
	take:record(sim, 0, 0, 1/60, events)
	local snap = take.frames[take.tail]
	assert(snap.reload == 1 and next(snap.shots))
	for _, ray in snap.shots do assert(ray.frame == 1) end
end

-- A held Spindle with Tempo can spend 27 cells before the first
-- recharge. Keep the actual countdown and its final cue on every display.
for _,hz in {20,30,60,144,240} do
	local sim=Combat.new(map(13,{{x=-30,z=28}}))
	assert(sim.capacity==27 and sim:act("primary",ahead))
	for _=1,2*hz do sim:advance(1/hz,idle,nil,ahead) end
	assert(sim.shotsFired==27 and sim.refills==0 and sim.ammo==0)
	local n,cycles=0,0
	for _,event in sim:drainEvents() do
		if event.cells then
			n+=1
			assert(event.cells==27-n)
			if event.cycle then cycles+=1 end
		end
	end
	assert(n==27 and cycles==1)
	S.run(sim,1,idle,hz)
	assert(sim.ammo==27 and sim.refills==1)
end
print("Spindle held through all 27 Tempo pulses with one final recharge from 20 to 240 Hz")

-- Item changes never manufacture ammunition or modify a ray in flight.
do
	local sim=Combat.new(map(2,{{x=0,z=-15,gun="pistol",halo=true}}))
	assert(sim:act("primary",{x=0,y=.03,z=-1}))
	local before=sim.ammo
	sim:equip(Vault.item(1,7),false)
	assert(sim.ammo==before and sim.capacity==30 and S.only(sim.shots).frame==2)
	S.run(sim,.25,flow)
	assert(sim.criticals==1 and sim.halos==0 and sim.kills==1 and sim.charge==2)
	assert(sim.refill>0)
	local found = false
	for _,e in sim:drainEvents() do
		if e.kind=="kill" then found = e.critical and e.damage==300 end
	end
	assert(found)
end

do
	local sim = Combat.new(map(5))
	sim.ammo=4
	assert(sim:act("primary",{x=0,y=.05,z=-1}))
	S.run(sim,.15,flow)
	assert(sim.ammo==5 and sim.criticals==1)
	local cold = Combat.new(map(17,{{x=0,z=-8,gun="pistol"},{x=4,z=-8,gun="prism"}}))
	assert(cold:act("primary",{x=0,y=.05,z=-1}))
	S.run(cold,.15,flow)
	assert(S.only(cold.enemies).stagger>.2 and S.has(cold:drainEvents(),"quench"))
	local rush=Combat.new(map(13))
	assert(rush:act("primary",ahead))
	S.close(rush.recovery,8/120)
	local solar=Combat.new(map(21,nil,7))
	assert(solar:act("primary",ahead))
	S.close(solar.refill,.88*.75*.82)
	local eclipse=Combat.new(map(4))
	assert(eclipse.overprint and eclipse:act("primary",ahead) and not eclipse.overprint)
	eclipse:equip(Vault.item(4,7),false)
	assert(not eclipse.overprint)
end
do
	local mapBoss=map(2)
	mapBoss.curator=true
	local sim=Combat.new(mapBoss)
	for i=1,2 do
		assert(sim:act("primary",{x=0,y=.05,z=-1}))
		S.run(sim,.20,flow)
		if i==1 then
			local e=S.only(sim.enemies)
			assert(e.armor==300 and e.enraged and S.has(sim:drainEvents(),"armor"))
		end
	end
	assert(sim.kills==1 and sim.criticals==2 and sim.phase=="exit")
end
do
	local boss=map(4,{{x=0,z=-8,gun="prism",halo=true},{x=0,z=-18,gun="pistol"}})
	boss.curator=true
	local sim=Combat.new(boss)
	assert(sim:act("primary",ahead))
	S.run(sim,.25,flow)
	assert(sim.kills==0 and not next(sim.shots) and sim.longestLine==1)
	local curator=sim.enemies[1]
	assert(curator and curator.enraged and not curator.halo and curator.armor==300)
	S.run(sim,1.17,flow)
	local rays=0
	for _,e in sim:drainEvents() do
		if e.kind=="fire" and e.enemyId==curator.id then rays+=1 end
	end
	assert(rays==5)
end
print("Emitter cadence, moving projectiles, precision, armor breach, cooldown, stagger and refill verified")

for _,hz in {20,30,60,144,240} do
	local sim=Combat.new(map(3))
	sim.aiming=true
	S.run(sim,.25,idle,hz)
	S.close(sim.zoom,1)
	assert(sim.worldTime==0 and sim:act("prism") and sim:act("primary",ahead))
	local count=0
	for _,s in sim.shots do
		count+=1
		assert(math.abs(s.dx)<.053)
	end
	assert(count==3 and sim.ammo==10)
	sim.aiming=false
	S.run(sim,.25,idle,hz)
	S.close(sim.zoom,0)

	local trio=Combat.new(map(0,{{x=-3,z=-8,gun="pistol"},{x=0,z=-8,gun="pistol"},
		{x=3,z=-8,gun="pistol",halo=true},{x=0,z=-18,gun="prism"},{x=5,z=-16,gun="pistol"}}))
	assert(not trio:act("compose"))
	for _,d in {{x=0,y=.42,z=-8},{x=-3,y=.42,z=-8}} do
		assert(trio:act("primary",d))
		S.run(trio,.2,flow,hz)
	end
	assert(trio.charge==4 and trio.kills==2 and trio:act("compose"))
	local t, cells=trio.worldTime,trio.ammo
	assert(trio:act("primary",ahead) and trio:act("compose") and not trio.marks)
	assert(trio:act("compose") and not trio:act("jump") and not trio:act("bank"))
	local take=Replay.new()
	for i,d in {{x=3,y=0,z=-8},{x=0,y=0,z=-18},{x=5,y=0,z=-16}} do
		for _=1,hz do
			trio:advance(1/hz,{x=1,z=1,flow=true},ahead,ahead)
		end
		assert(trio.worldTime==t and trio.shotsFired==2 and trio.x==0 and trio.ammo==cells)
		assert(trio:act("primary",d))
		take:record(trio,0,0,1/hz,trio:drainEvents())
		if i<3 then assert(#trio.marks==i) end
	end
	assert(#take.frames[take.head].marks==1 and not take.frames[take.tail].marks)
	assert(not trio.marks and trio.triptychs==1 and trio.charge==0 and trio.shotsFired==5)
	S.run(trio,.25,flow,hz)
	assert(trio.kills==5 and trio.charge==0 and trio.phase=="exit")
end
print("Focus and Triptych hold time, cancel, preserve marks on tape and release three simultaneous shots at 20–240 Hz")
