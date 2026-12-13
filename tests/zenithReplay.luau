local Combat=require("../src/shared/Combat")
local S=require("./support/Scenario")
local Replay=require("../src/shared/Replay")
local flow={x=0,z=0,flow=true}
local still={x=0,z=0}
local left,ahead={x=-1,y=0,z=0},{x=0,y=0,z=-1}

local function arena(targets: boolean?)
	local map=S.level()
	map.volley=true
	map.walls={{x=-4,z=-6,w=.48,d=5,h=8}}
	map.waves={if targets then {
		{x=0,z=-6,gun="pistol",shell=true},
		{x=7,z=-6,gun="pistol"},
		{x=-7,z=-6,gun="prism"},
	} else {{x=25,z=34,gun="pistol"}}}
	local sim=Combat.new(map)
	sim.charge=4
	for _,e in sim.enemies do e.cooldown=30 end
	return sim
end

-- On the second beat, a body hit carries a sun through a shell. It
-- reaches the exposed neighbor only and cannot fund another turn.
for _,second in {false,true} do
	local sim=arena(true)
	assert(sim:act("compose") and sim:act("noon"))
	S.run(sim,1.4,still)
	if second then
		assert(sim:act("primary",left))
		S.run(sim,.2,still)
	end
	assert(sim:act("primary",ahead))
	S.run(sim,.45,flow)
	assert(sim.charge==0 and sim.solar==2 and sim.criticals==0)
	if second then
		assert(sim.sunKills==1 and sim.kills==2 and sim.shells==0)
		assert(S.only(sim.enemies).x<0)
	else
		assert(sim.shells==1 and sim.kills==0)
	end
end

do
	local sim,tape=arena(),Replay.new()
	tape:record(sim,0,0,0,sim:drainEvents())
	assert(sim:act("compose") and sim:act("noon"))
	tape:record(sim,0,0,0,sim:drainEvents())
	for _=1,82 do
		sim:advance(1/60,flow)
		tape:record(sim,0,0,1/60,sim:drainEvents())
	end
	assert(sim:act("primary",left))
	tape:record(sim,0,0,0,sim:drainEvents())
	tape:begin()
	local first=tape:sample(0)
	assert(not first.zenith)
	local mid=tape:sample(.77)
	assert(mid.worldTime==0 and mid.zenith==6)
	S.close(mid.winding,.5,.01)
	local last,events=tape:sample(1)
	assert(last.winding==0 and last.zenith==5 and S.only(last.shots).zenith==1 and S.has(events,"fire"))
end
print("Zenith replay preserves the clock, winding fraction and first release")
