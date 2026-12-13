local Combat=require("../src/shared/Combat")
local Replay=require("../src/shared/Replay")
local S=require("./support/Scenario")
local still,flow={x=0,z=0},{x=0,z=0,flow=true}
local left,ahead={x=-1,y=0,z=0},{x=0,y=0,z=-1}

local function arena(targets: boolean?)
	local map=S.level()
	map.volley=true
	map.walls={{x=-4,z=-6,w=.48,d=5,h=8}}
	map.waves={if targets then {
		{x=0,z=-6,gun="pistol",halo=true},
		{x=7,z=-6,gun="pistol"},
		{x=-7,z=-6,gun="prism"},
	} else {{x=25,z=34,gun="pistol"}}}
	local sim=Combat.new(map)
	sim.charge=4
	for _,e in sim.enemies do e.cooldown=30 end
	return sim
end

local function windFromEmpty(sim,hz)
	sim.solar=0
	assert(sim:act("bank") and sim:act("compose") and sim:act("noon"))
	assert(sim.zenith==6 and sim.charge==0 and sim.stowed=="bank" and not sim.marks)
	for _=1,hz do sim:advance(1/hz,flow,nil,left) end
	assert(sim.worldTime==0 and sim.shotsFired==0 and not sim:act("primary",left))
	assert(not sim:act("prism") and not sim:act("noon") and not sim:act("compose"))
	S.close(sim.winding,44/144)
	S.run(sim,44/120,flow,120)
end

for _,hz in {5,20,30,60,120,144,240} do
	local sim=arena()
	windFromEmpty(sim,hz)
	assert(sim.worldTime==0 and sim.winding==0 and sim:act("primary",left))
	for _=1,hz do sim:advance(1/hz,still,nil,left) end
	assert(sim.shotsFired==6 and sim.zenith==0 and sim.solar==0)
	local stage,last=-1,0
	for _,e in sim:drainEvents() do
		if e.kind=="wind" then
			stage+=1
			assert(e.stage==stage)
		elseif e.kind=="fire" then
			last+=1
			assert(stage==6 and e.zenith==last and e.cells==6-last)
		end
	end
	assert(last==6)
	sim:advance(.25,still,nil,left)
	assert(not sim.zenith and sim.weapon=="bank" and sim.shotsFired==6)
end

do
	local sim=arena()
	assert(sim:act("compose") and sim:act("primary",ahead))
	assert(not sim:act("noon") and sim.marks and #sim.marks==1 and sim.charge==4)
	assert(sim:act("compose") and sim:act("noon"))
	S.run(sim,.2,still)
	assert(sim:act("compose") and sim:act("noon"))
	S.run(sim,1,flow)
	sim:advance(.25,flow,nil,left)
	assert(sim.zenith==5 and sim.solar==2 and sim.shotsFired==1)
	S.close(sim.worldTime,.05)
	assert(sim:act("noon") and sim.weapon=="pulse" and sim.zenith==5)
	S.run(sim,.2,still)
	sim.charge=4
	assert(sim:act("compose") and not sim:act("noon"))
	assert(sim:act("compose"))
	assert(sim:act("noon") and sim.zenith==5 and sim.charge==4)
	S.run(sim,.2,still)
	for _=1,5 do
		assert(sim:act("primary",left))
		S.run(sim,.2,still)
	end
	assert(sim.weapon=="pulse" and sim.solar==2 and sim.charge==4 and not sim.zenith)
	S.run(sim,.2,still)
	assert(sim:act("compose") and sim:act("noon") and sim:act("retry"))
	assert(sim.winding==0 and not sim.zenith and not sim.stowed and sim.charge==0)
end

-- On the second beat, a body hit carries a sun through a halo. It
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
		assert(sim.sunKills==1 and sim.kills==2 and sim.halos==0)
		assert(S.only(sim.enemies).x<0)
	else
		assert(sim.halos==1 and sim.kills==0)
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

print("Zenith choice, hand ticks, three pairs, stow, halo, cover and replay passed")
