-- Drive the real windup and shot, stop to read the approach and move at
-- the start of the warning. The counter must be a normal simulated flight.
local Combat = require("../src/shared/Combat")
local Night = require("../src/shared/NightShift")
local Vault = require("../src/shared/Vault")
local Replay = require("../src/shared/Replay")
local S = require("./support/Scenario")
local idle, flow = {x=0,z=0}, {x=0,z=0,flow=true}
local low, right = {x=0,z=0,flow=true,low=true}, {x=1,z=0,flow=true}

local function lane(hz, kind)
	local level=S.level()
	level.volley,level.night=true,1
	level.waves={{{x=0,z=-18,gun=kind or "pistol",shell=true}}}
	local sim=Combat.new(level)
	for _=1,2*hz do
		sim:advance(1/hz,flow)
		for _,s in sim.shots do
			if s.danger then return sim,s end
		end
	end
	error("No warning")
end

local function example(hz,method)
	local sim,s=lane(hz)
	local t=sim.worldTime
	local z=s.z
	assert(sim:threat(s) and z < -8.8)
	sim:drainEvents()
	S.run(sim,2,idle,hz)
	S.close(s.z,z)
	S.close(sim.worldTime,t)
	assert(not sim.counterReady and not sim.overprint and sim.closeCalls==0)
	if method=="duck" then
		S.run(sim,.5,low,hz)
	elseif method=="step" then
		S.run(sim,.15,right,hz)
		S.run(sim,.35,flow,hz)
	else
		assert(sim:act("jump"))
		S.run(sim,.5,flow,hz)
	end
	local events=sim:drainEvents()
	local n=0
	for _,e in events do
		if e.kind~="dodge" then continue end
		assert(e.gap>0 and e.gap<=1.45 and e.id==s.id)
		assert(e.overhead==(method=="duck") and e.underfoot==(method=="jump"))
		n+=1
	end
	assert(n==1 and sim.phase=="play" and sim.closeCalls==1)
	assert(sim.counterReady and sim.overprint and sim.charge==1)
	assert(not Vault.bonus(sim))
	if method~="step" then return end

	-- Wait for the first lateral step to finish before lining up the return.
	S.run(sim,.4,flow,hz)
	local tape=Replay.new()
	tape:record(sim,0,0,.1,events)
	local e=S.only(sim.enemies)
	local aim={x=e.x-sim.x, y=0, z=e.z-sim.z}
	assert(sim:act("primary",aim))
	local pulse
	for _,shot in sim.shots do if not shot.hostile then pulse=shot end end
	assert(pulse.counter and pulse.overprint and not sim.overprint and not sim.counterReady)
	tape:record(sim,0,0,.01,sim:drainEvents())
	S.run(sim,.3,idle,hz)
	assert(sim.kills==0 and sim.clock==0)
	local stop=pulse.z
	S.run(sim,.3,idle,hz)
	assert(stop==pulse.z)
	for _=1,hz do
		sim:advance(1/hz,flow)
		local batch=sim:drainEvents()
		tape:record(sim,0,0,1/hz,batch)
		if sim.kills==1 then
			local hit
			for _,event in batch do if event.kind=="kill" then hit=event end end
			assert(hit.counter and hit.line==1 and not hit.critical and not hit.crossfire)
			local shift=Night.new(8)
			shift:resetRoom()
			shift:record(batch)
			assert(shift.last=="COUNTER" and shift.points==275)
			break
		end
	end
	assert(sim.counters==1 and sim.kills==1 and sim.criticals==0 and sim.shells==0)
	assert(Vault.bonus(sim))
	tape:begin()
	assert(tape.feature and tape.feature.hits[1].counter and tape.feature.counter)
	assert(#tape.takes==1 and tape.takes[1]==tape.feature and tape.feature.marks[1].counter)
	assert(tape.marks[1].kind=="dodge" and tape.marks[#tape.marks].counter)
	sim:reset()
	assert(not sim.counterReady and sim.counters==0 and sim.closeCalls==0)
end

for _,hz in {20,30,60,120,144,240} do
	for _,method in {"jump","duck","step"} do example(hz,method) end
end
print("Late jumps, ducks and sidesteps earn one counter and a flight through a shell at 20–240 Hz")

do
	local sim=lane(120)
	S.run(sim,.55,flow)
	assert(sim.phase=="dead" and sim.closeCalls==0 and not sim.overprint)
	sim=lane(120)
	S.run(sim,.55,right)
	assert(sim.phase=="play" and sim.closeCalls==0)
	sim=lane(120)
	sim.anchor={x=1.6,z=0,y=0}
	assert(sim:act("fold"))
	S.run(sim,.55,flow)
	assert(sim.closeCalls==0 and not sim.overprint)
end

-- A miss aimed off to one side, a graze behind cover and a shot
-- intercepted before reaching the player are never successful dodges.
do
	local sim,s=lane(120)
	s.x,s.danger=1.25,nil
	S.run(sim,.6,flow)
	assert(sim.closeCalls==0 and S.has(sim:drainEvents(),"whizz"))
	sim,s=lane(120)
	table.insert(sim.level.walls,{x=0,z=-3,h=6,w=2,d=.03})
	S.run(sim,.5,low)
	assert(not sim.shots[s.id] and sim.closeCalls==0)
	sim,s=lane(120)
	assert(sim:act("primary",{x=0,y=0,z=-1}))
	S.run(sim,.5,flow)
	assert(sim.clashes==1 and sim.closeCalls==0 and sim.overprint and not sim.counterReady)
end

-- Leave a fraction of a second between the closest point and the safe
-- side. A pass cannot pay if another ray from the fan ends the attempt.
do
	local sim,s=lane(120,"prism")
	local group=s.volley
	local count=0
	for _,other in sim.shots do
		assert(other.volley==group)
		count+=1
	end
	assert(count==3)
	S.run(sim,.55,low)
	assert(sim.closeCalls==1 and group.spent and sim.charge==1)
	sim,s=lane(120)
	for _=1,60 do
		sim:advance(1/120,low)
		if s.near then break end
	end
	assert(s.near and not sim.counterReady)
	sim.shots[1000]={id=1000,x=0,y=1,z=-1,dx=0,dy=0,dz=1,gun="pistol",hostile=true}
	S.run(sim,.1,low)
	assert(sim.phase=="dead" and sim.closeCalls==0)
end
print("Blocked, harmless, intercepted, lethal, Fold and shared-fan cases cannot pay twice")
