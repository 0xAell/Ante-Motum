local sample=require("./support/Frames")
local Combat=require("../src/shared/Combat")
local Vault=require("../src/shared/Vault")
local Night=require("../src/shared/NightShift")
local Replay=require("../src/shared/Replay")
local S=require("./support/Scenario")
local ahead,center={x=0,y=0,z=-1},{x=0,y=-.058,z=-1}
local still,flow={x=0,z=0},{x=0,z=0,flow=true}

local function arena()
	local map=S.level()
	map.volley=true
	map.walls={{x=-4,z=-6,w=.48,d=5,h=8}}
	map.panes={{x=3,z=-6,w=.2,d=4,h=6},{x=-6,z=-6,w=.2,d=4,h=6},{x=0,z=-10,w=4,d=.2,h=6}}
	map.waves={{
		{x=0,z=-6,gun="pistol",shell=true},
		{x=8,z=-6,gun="prism",shell=true},
		{x=-7,z=-6,gun="pistol"},
		{x=0,z=-24,gun="pistol"},
	}}
	map.item=sample(13,1)
	return Combat.new(map)
end

-- A recorded turn can fill the old half-second ending while the
-- target is still upright. Also exercise wraparound at the tape head.
do
	local sim=arena()
	local tape=Replay.new()
	for i=1,2697 do
		sim.worldTime=i/30
		tape:record(sim,0,0,1/30,{})
	end
	local birth=sim.worldTime
	tape:record(sim,0,0,0,{{kind="kill",shotId=7,pose={},y=3.6}})
	for i=1,16 do tape:record(sim,.13*i,0,1/30,{}) end
	for i=1,72 do
		sim.worldTime=birth+i/60
		tape:record(sim,.13*16,0,1/60,{})
	end
	tape:begin()
	local take=assert(tape.feature)
	assert(tape.head>1 and take.finish-take.marks[1].time>1.03 and take.finish<tape.duration)
	local last=tape:sample(take.finish)
	assert(last.worldTime>=birth+.799 and last.worldTime<=birth+.82)
end

for _,hz in {5,20,30,60,120,144,240} do
	local sim=arena()
	assert(sim:act("bank") and sim:act("noon"))
	assert(sim.stowed=="bank" and sim.draw==1 and not sim:act("primary",center))
	S.run(sim,.4,still,hz)
	assert(sim.worldTime==0 and sim.draw==0 and sim:act("primary",center))
	assert(sim.solar==1 and sim.ammo==27 and sim.weapon=="noon")
	S.run(sim,.6,still,hz)
	S.close(sim.worldTime,17/120)
	assert(sim.clock==0 and sim.kills==1 and sim.criticals==1 and sim.sunKills==0)
	local sun=S.only(sim.suns)
	assert(sun.rim[18].limit<.5 and sun.rim[36].limit==1)
	local events=sim:drainEvents()
	assert(S.has(events,"sun") and not S.has(events,"shell"))
	local tape=Replay.new()
	tape:record(sim,0,0,1,events)
	assert(sim:act("noon") and sim.weapon=="bank")
	sim:equip(sample(2,1),false)
	S.run(sim,1,still,hz)
	assert(sim.kills==1 and S.only(sim.suns)==sun and sim.solar==1 and sim.ammo==9)
	S.run(sim,.4,flow,hz)
	assert(sim.kills==2 and sim.sunKills==1 and sim.criticals==1 and Vault.bonus(sim))
	assert(not sim.panes[1] and sim.panes[2] and not sim.panes[3])
	assert(not next(sim.suns) and not next(sim.swept) and sim.solar==1)
	local deaths=sim:drainEvents()
	tape:record(sim,0,0,.4,deaths)
	tape:begin()
	assert(tape.feature.sunburst and #tape.feature.hits==2)
	local old=tape:sample(0)
	assert(old.solar==1 and old.weapon=="noon" and S.only(old.suns)==sun)
	local latest=tape:sample(2)
	assert(latest.weapon=="bank" and not latest.suns)
	sim:reset()
	assert(sim.solar==2 and sim.sunKills==0 and not sim.stowed and not next(sim.suns))
end

do
	local sim=arena()
	assert(sim:act("noon"))
	S.run(sim,.2,still)
	assert(sim:act("primary",ahead))
	assert(sim:act("noon") and sim.weapon=="pulse")
	S.run(sim,.22,still)
	assert(not sim:act("primary",ahead) and sim.shells==1 and not next(sim.suns))
	S.run(sim,.19,still)
	assert(sim:act("primary",center))
	S.run(sim,.2,still)
	assert(sim.kills==1 and sim.solar==2)
	assert(sim:act("noon"))
	S.run(sim,.19,still)
	local dir={x=0,y=.79,z=-1}
	assert(sim:act("primary",dir) and sim.solar==1)
	S.run(sim,.4,still)
	assert(sim:act("primary",dir) and sim.solar==0)
	local shots=sim.shotsFired
	for _=1,2 do sim:advance(.23,still,nil,dir) end
	assert(sim.weapon=="pulse" and sim.shotsFired==shots and not sim.stowed)
	assert(sim.draw>0)
	S.run(sim,.2,still)
	assert(not sim:act("noon") and sim.weapon=="pulse" and S.has(sim:drainEvents(),"emptySun"))
end

-- Fire into the Curator, then wait while the front crosses its source.
-- It never damages the primary victim twice and secondary hits do not chain.
do
	local sim=arena()
	for _,e in sim.enemies do
		if e.x==0 and e.z==-6 or e.x==8 then e.armor=600 end
	end
	sim.overprint,sim.counterReady=true,true
	sim.charge=4
	assert(sim:act("noon") and not sim:act("compose"))
	S.run(sim,.2,still)
	assert(sim:act("primary",center))
	S.run(sim,.47,flow)
	assert(sim.counterReady and sim.overprint and sim.kills==0 and sim.criticals==1)
	local n=0
	for _,e in sim.enemies do
		if e.armor then
			n+=1
			assert(e.armor==(if e.x>4 then 400 else 300))
		end
	end
	assert(n==2 and not next(sim.suns))
end

do
	local run=Night.new(845)
	run:resetRoom()
	run:record({{kind="kill",gun="noon",time=0,critical=true},{kind="kill",gun="sunburst",time=.2}})
	assert(run.points==175+2*240 and run.last=="SUNBURST")
end

print("Noon swaps, cover, glass, charge economy, frozen impact, armor, rewards and playback pass at 5–240 Hz")
