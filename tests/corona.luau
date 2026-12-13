local sample=require("./support/Frames")
local Combat = require("../src/shared/Combat")
local Night = require("../src/shared/NightShift")
local Levels = require("../src/shared/Levels")
local Replay = require("../src/shared/Replay")
local Vault = require("../src/shared/Vault")
local S = require("./support/Scenario")
local still,flow = {x=0,z=0}, {x=0,z=0,flow=true}
local ahead = {x=0,y=0,z=-1}

-- Take both flanks with one open fan. Put away the charge, finish
-- the center in Pulse, then meet the second formation as it arrives.
local function opening(hz, id)
	local room = Night.practice(Levels[4],4)
	room.item = sample(id,1)
	local sim = Combat.new(room)
	local tape = Replay.new()
	local scored = {}
	local function step(t, input)
		for _=1,math.round(t*hz) do
			sim:advance(1/hz,input)
			local events = sim:drainEvents()
			tape:record(sim,0,0,1/hz,events)
			for _,e in events do
				if e.kind=="fan" then table.insert(scored,e) end
			end
		end
	end
	step(.1,still)
	assert(sim:act("prism") and sim:act("primary",ahead))
	step(.4,still)
	assert(sim.kills==0 and sim.clock==0)
	local first = sim.worldTime
	step(.2,still)
	assert(first==sim.worldTime)
	step(.1,flow)
	assert(sim.kills==2 and sim.shells==1 and sim.corona and sim.bestFan==2)
	assert(sim.shotsFired==1 and sim.precision.landed==1)
	assert(Vault.bonus(sim) and sim.overprint==(id==4))
	assert(sim:act("prism") and sim:act("primary",ahead))
	step(.2,flow)
	assert(sim.kills==3 and sim.corona)
	step(.2,still)
	assert(sim.wave==1)
	-- Walking right up to the altar gives the other frames an
	-- angle on the same three masks that a focused Meridian can take.
	if id==2 or id==3 then
		step(.5,flow)
	else
		step(1.2,{x=0,z=-1})
	end
	sim.aiming=true
	step(.35,still)
	assert(sim.wave==2 and sim.corona)
	local _,blocked = sim:alignment(ahead)
	assert(blocked==(if id==4 then "body" else "shell"))
	assert(sim:act("prism"))
	for side=-1,1 do
		local ray={}
		sim:fanRay(ahead,side,ray)
		local n,contact=sim:alignment(ray)
		assert(n==1 and contact=="body", `{id} at z={sim.z} side {side} saw {n} with {contact}`)
	end
	local cells=sim.ammo
	assert(sim:act("primary",ahead))
	assert(sim.ammo==cells-1 and not sim.corona)
	local n=0
	for _,shot in sim.shots do
		assert(shot.corona and shot.overprint)
		n+=1
	end
	assert(n==3)
	step(.4,still)
	if id==2 or id==3 then
		assert(sim.clock==0 and sim.kills==3 and sim.bestFan==2)
	end
	step(.35,flow)
	assert(sim.kills==6 and sim.bestFan==3 and not sim.corona)
	assert(sim.shells==1 and sim.precision.landed==3 and sim.shotsFired==3)
	assert(#scored==3 and #scored[1].points==2 and #scored[2].points==2 and #scored[3].points==3)
	assert(scored[1].fan~=scored[2].fan and scored[2].fan==scored[3].fan)
	tape:begin()
	assert(#tape.takes==3 and #tape.takes[1].hits==2 and tape.takes[1].fan)
	assert(#tape.feature.hits==3 and tape.feature.corona and tape.feature.fan)
	local armed,fired=false,false
	for _,sample in tape.frames do
		if sample.corona then armed=true end
		for _,shot in sample.shots do
			if shot.corona then fired=true end
		end
	end
	assert(armed and fired)
	assert(tape:highlight())
	local final=tape:sample(tape.duration)
	assert(final.bestFan==3 and not final.corona)
	sim:reset()
	assert(not sim.corona and sim.bestFan==0 and not Vault.bonus(sim))
end
for _,hz in {20,30,60,90,120,144,240} do
	for id=0,4 do opening(hz,id) end
end
print("Boardroom opened with two rays, swapped to Pulse and swept three shells on all five frames at 20–240 Hz")

-- Repeated hits along one line, separate fans and broken shells
-- must not count as distinct finishing rays within a single fan.
local function rows(shell)
	local lane=S.level()
	lane.volley=true
	lane.waves={{{x=0,z=-10,gun="pistol",shell=shell},{x=0,z=-17,gun="prism",shell=shell}}}
	local sim=Combat.new(lane)
	assert(sim:act("prism"))
	return sim
end
for _,powered in {false,true} do
	local sim=rows(powered)
	sim.corona=powered
	assert(sim:act("primary",ahead))
	S.run(sim,.36,flow)
	if not powered then
		assert(sim.kills==1 and sim:act("primary",ahead))
		S.run(sim,.36,flow)
	else
		assert(sim.longestLine==2)
	end
	assert(sim.kills==2 and sim.bestFan==1 and not sim.corona)
	assert(not Vault.bonus(sim) and not S.has(sim:drainEvents(),"fan"))
end
do
	local sim=rows(true)
	sim.corona=true
	sim.level.walls={{x=0,z=-13,w=3,d=.3,h=6}}
	sim.overprint,sim.counterReady=true,true
	assert(sim:act("noon"))
	S.run(sim,.3,still)
	assert(sim.corona and sim:act("noon"))
	S.run(sim,.3,still)
	assert(sim.weapon=="prism" and sim:act("primary",ahead))
	S.run(sim,.3,flow)
	assert(sim.kills==1 and sim.bestFan==1 and not sim.corona and sim.overprint and sim.counterReady)
end
do
	local sim=Combat.new(Night.practice(Levels[4],4))
	for _,e in sim.enemies do e.shell=true end
	assert(sim:act("prism") and sim:act("primary",ahead))
	S.run(sim,.33,flow)
	assert(sim.shells==3 and sim.kills==0 and sim.bestFan==0 and not sim.corona)
	assert(sim:act("primary",ahead))
	S.run(sim,.33,flow)
	assert(sim.bestFan==3 and sim.corona)
	local counts=0
	for _,e in sim:drainEvents() do
		if e.kind=="fan" then
			counts+=1
			assert(#e.points==counts+1)
			local route=Night.new(4)
			route:resetRoom()
			route:record({e})
			assert(route.points==(if counts==1 then 180 else 360))
		end
	end
	assert(counts==2)
end

-- Check the actual chapter generator as well as practice. Amber Shell
-- still protects the first pair, while Prisms keeps every spread.
for _,rule in {"relay","dry","split","swift","glass","rush"} do
	local shift=Night.new(845)
	shift.number=2
	shift.ticket.index,shift.ticket.rule=4,rule
	shift.ticket.risk=rule=="dry" or rule=="split" or rule=="swift"
	local level=shift:build(Levels)
	assert(level.scene=="eclipse" and #level.waves[2]==5)
	assert((level.cantor==2)==shift.ticket.risk)
	if rule=="split" then
		for _,wave in level.waves do
			for _,e in wave do assert(e.gun=="prism") end
		end
	end
	local sim=Combat.new(level)
	assert(sim:act("prism") and sim:act("primary",ahead))
	S.run(sim,.36,flow)
	if rule=="dry" then
		assert(sim.shells==3 and not sim.corona)
		assert(sim:act("primary",ahead))
		S.run(sim,.36,flow)
		assert(sim.bestFan==3 and sim.corona)
	else
		assert(sim.kills==2 and sim.bestFan==2 and sim.corona)
	end
end
assert(Levels[4].waves[1][2].x==-14.4 and #Levels[4].waves[2]==4)

-- Across every grade and both upgrade sources the exit text, tracked
-- rolls and banked grade agree. A trial can't pay and a replay can't pay twice.
for _,marks in {1,2,3} do
	for fan=1,3 do
		for _,chord in {0,3} do
			local sim=rows(false)
			local vault=Vault.new(3)
			sim.phase,sim.exitChoice,sim.bestFan,sim.chord="won",1,fan,chord
			assert(not vault:bank(sim))
			local bonus={grade=marks}
			sim.level.offers={doors={{id=0,grade=1}},bonus=bonus}
			local grade=math.min(3,bonus.grade+(if chord==3 then 1 else 0)+(if fan==3 then 1 else 0))
			assert(Vault.bonusGrade(sim)==grade)
			local drops=vault:bank(sim)
			if fan==1 and chord==0 then
				assert(#drops==1 and vault.marks[2]==0)
			else
				assert(#drops==2 and drops[2].id==2 and drops[2].gain==grade and vault.marks[2]==grade)
			end
			assert(not vault:bank(sim) and vault.clears==1 and sim.level.offers.bonus.grade==marks)
		end
	end
end
print("Multi-ray score, independent charges, cover, single flights, mastery and capped double upgrades passed")
