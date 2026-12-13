local sample=require("./support/Frames")
-- Cadence follows the hand clock even while the encounter is stopped.
local Combat = require("../src/shared/Combat")
local Vault = require("../src/shared/Vault")
local Replay = require("../src/shared/Replay")
local Night = require("../src/shared/NightShift")
local S = require("./support/Scenario")

local ahead = {x=0,y=0,z=-1}
local idle = {x=0,z=0}
local function lane(id, targets)
	local level=S.level()
	level.item=sample(id,1)
	level.volley=true
	level.waves={targets or {{x=-40,z=35,gun="pistol"}}}
	return Combat.new(level)
end
local function frozen(sim,ticks,aim)
	sim:advance(0,{x=0,z=0,aim=aim},nil,nil,ticks/120)
end
local function shots(sim)
	local events={}
	for _,e in sim:drainEvents() do
		if e.kind=="fire" and not e.hostile then table.insert(events,e) end
	end
	return events
end

-- One tap, then release and turn twice. Interleave frames with no hand
-- progress. Aim is sampled on release and held rays cannot be redirected.
do
	local sim=lane(26)
	assert(sim:act("primary",ahead))
	frozen(sim,7)
	assert(sim.shotsFired==1 and sim.ammo==17)
	frozen(sim,1,{x=6,y=0,z=-8})
	frozen(sim,7)
	assert(sim.shotsFired==2 and sim.ammo==16)
	frozen(sim,0)
	frozen(sim,1,{x=-8,y=6,z=0})
	assert(sim.worldTime==0 and sim.ammo==15 and not sim.burst)
	local rays=shots(sim)
	assert(#rays==3)
	for j,r in rays do
		assert(r.series==rays[1].id and r.beat==j and r.cells==18-j and r.frame==6)
		assert(r.dx==sim.shots[r.id].dx and sim.shots[r.id].series==rays[1].id)
	end
	S.close(rays[1].dz,-1)
	S.close(rays[2].dx,.6)
	S.close(rays[3].dy,.6)
	S.close(rays[3].dx,-.8)
	frozen(sim,25)
	assert(not sim:act("primary",ahead))
	frozen(sim,1)
	assert(sim:act("primary",ahead))
	frozen(sim,16,{x=0,y=0,z=0})
	local second=shots(sim)
	assert(#second==3 and second[1].series~=rays[1].series and second[3].dz==-1)
end

-- Compare each hand deadline to a closed form, including deadlines that
-- land in the same rendered frame. Chorus and Tempo stack independently.
for _,id in {25,26,28} do
	for _,chorus in {true,false} do
		for _,hz in {5,20,30,60,120,144,240} do
			local sim=lane(id)
			local period=if id==28 then 40 else 42
			if chorus then
				period=math.round(period*.8)
				sim.chord=3
				sim.ammo=0
			end
			assert(sim:act("primary",ahead))
			local cycles=0
			for i=1,math.floor(2.4*hz) do
				sim:advance(0,idle,nil,ahead,1/hz)
				local at=math.floor(120*i/hz+1e-6)
				local count=math.floor(at/period)*3+math.min(3,math.floor((at%period)/8)+1)
				assert(sim.shotsFired==(if chorus then count else math.min(sim.capacity,count)))
				assert(sim.ammo==(if chorus then 0 else math.max(0,sim.capacity-count)))
				for _,e in shots(sim) do
					if e.cycle then cycles+=1 end
				end
			end
			assert(cycles==(if chorus then 0 else 1) and sim.worldTime==0)
		end
	end
end

for n=1,3 do
	local sim=lane(27)
	sim.ammo=n
	assert(sim:act("primary",ahead))
	frozen(sim,20)
	local fires=shots(sim)
	assert(#fires==n and sim.ammo==0 and not sim.burst and fires[n].cycle==sim.item.empty)
	for j=1,n-1 do assert(not fires[j].cycle) end
end

for _,action in {"noon","bank","prism","compose","equip","retry"} do
	local sim=lane(25)
	sim.charge=4
	assert(sim:act("primary",ahead))
	frozen(sim,5)
	if action=="equip" then sim:equip(sample(1,1),false) else assert(sim:act(action)) end
	frozen(sim,25)
	assert(not sim.burst and sim.shotsFired==(if action=="retry" then 0 else 1))
end

-- Fire in open space, then let the room catch up. The first pulse has a
-- longer flight. The three releases must survive in a single highlight.
for _,missing in {false,true} do
	local sim=lane(29,{{x=0,z=-25,gun="pistol"},{x=5,z=-8,gun="pistol"},{x=-5,z=-14,gun="pistol"}})
	local tape=Replay.new()
	local triads=0
	local function record(yaw)
		local events=sim:drainEvents()
		tape:record(sim,yaw,0,1/60,events)
		for _,e in events do
			if e.kind=="triad" then
				triads+=1
				local run=Night.new(0)
				run:resetRoom()
				run:record({e})
				assert(run.points==225 and run.last=="TRIAD")
			end
		end
	end
	record(0)
	assert(sim:act("primary",ahead))
	record(0)
	frozen(sim,8,{x=5,y=0,z=-8})
	record(.56)
	frozen(sim,8,{x=-5,y=if missing then 12 else 0,z=-14})
	record(-.56)
	for i=1,26 do
		sim:advance(1/60,{x=0,z=0,flow=true})
		record(-.56)
	end
	local hits=if missing then 2 else 3
	assert(sim.kills==hits and sim.precision.landed==hits)
	assert(sim.triads==triads and triads==(if missing then 0 else 1))
	assert(sim.overprint==not missing and Vault.bonus(sim)==not missing)
	tape:begin()
	local take=S.only(tape.takes)
	assert(take.series and not take.fan and #take.hits==hits and take.start==0)
	assert(take.hits[1].beat==2 and take.hits[hits].beat==1)
	if not missing then
		local v=Vault.new(4)
		sim.level.offers=v:offers(sim.level,1)
		sim.phase,sim.exitChoice="won",1
		assert(#v:bank(sim)==2 and not v:bank(sim))
	end
end

-- An Overprint through three aligned figures still supplies one beat.
do
	local sim=lane(25,{{x=0,z=-4,gun="pistol"},{x=0,z=-8,gun="pistol"},{x=0,z=-12,gun="pistol"}})
	sim.overprint=true
	assert(sim:act("primary",ahead))
	frozen(sim,16,{x=1,y=0,z=0})
	S.run(sim,.4,{x=0,z=0,flow=true})
	assert(sim.kills==3 and sim.triads==0 and sim.precision.landed==1)
end
print("Cadence tap, tracking, release order, late arrivals, rewards, cancels and replay passed at 5–240 Hz")
