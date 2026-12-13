local sample=require("./support/Frames")
local Combat=require("../src/shared/Combat")
local Replay=require("../src/shared/Replay")
local Levels=require("../src/shared/Levels")
local Night=require("../src/shared/NightShift")
local Vault=require("../src/shared/Vault")
local S=require("./support/Scenario")
local still={x=0,z=0}
local center,low={x=0,y=-.061,z=-1},{x=0,y=0,z=-1}
local function arena()
	local map=S.level()
	map.volley,map.cantor=true,1
	map.waves={{{x=0,z=-5,gun="prism"}}}
	local sim=Combat.new(map)
	S.only(sim.enemies).cooldown=10
	return sim
end

local function hit(sim,dir,hz)
	assert(sim:act("primary",dir))
	S.run(sim,.4,still,hz)
end

for _,hz in {5,20,30,60,120,144,240} do
	local sim=arena()
	local singer=S.only(sim.enemies)
	assert(singer.cantor and singer.armor==600)
	hit(sim,low,hz)
	assert(singer.armor==500 and sim.chord==0)
	local tape=Replay.new()
	tape:record(sim,0,0,0,sim:drainEvents())
	for i=1,3 do
		local before=sim.shotsFired
		hit(sim,if i==1 then low else center,hz)
		local events=sim:drainEvents()
		local count=0
		for _,e in events do
			if e.kind=="chime" then
				count+=1
				assert(e.tier==i and e.count==i and e.y<4.1 and e.y>2)
			end
		end
		assert(count==1 and S.has(events,"shed") and sim.chord==i and sim.shotsFired==before+1)
		if i<3 then assert(singer.armor==600-i*200 and not singer.enraged) end
		tape:record(sim,0,0,.4,events)
		local frozen=sim.worldTime
		S.run(sim,.4,still,hz)
		assert(sim.chord==i and sim.worldTime==frozen and not S.has(sim:drainEvents(),"chime"))
	end
	assert(sim.phase=="exit" and sim.kills==1 and sim.ammo==sim.capacity)
	assert(sim.shotsFired==4 and sim.precision.landed==4 and not sim:act("primary",center))
	tape:begin()
	assert(#tape.marks==3 and tape.feature and #tape.feature.hits==1)
	assert(tape.frames[tape.head].chord==0 and tape.frames[tape.tail].chord==3)
	local finish,events=tape:sample(2)
	assert(finish.chord==3 and S.has(events,"chime"))
	local _,quiet=tape:sample(0)
	assert(not next(quiet))
	sim:reset()
	assert(sim.chord==0 and S.only(sim.enemies).armor==600)
end

-- A spent Bank reserve does not mute Chorus. Its cadence follows the
-- equipped frame and stops accelerating at 15 pulses per second.
for _,hz in {5,30,60,144,240} do
	for _,id in {0,1,2,3,4,13,14,15,16} do
		local room=S.level()
		room.volley,room.item=true,sample(id,1)
		room.waves={{{x=-28,z=-37,gun="pistol"}}}
		local sim=Combat.new(room)
		S.only(sim.enemies).cooldown=20
		local interval=math.max(8,math.round(room.item.ticks*.8))
		sim.chord,sim.ammo=3,1
		assert(sim:act("bank") and sim:act("primary",low))
		assert(sim.ammo==0 and sim:act("bank") and sim.weapon=="pulse")
		S.run(sim,.225,still,60)
		assert(sim.ammo==0 and sim:act("primary",low))
		S.close(sim.recovery,interval/120)
		assert(sim.ammo==0 and sim:act("prism"))
		assert(not sim:act("primary",low))
		assert(sim:act("prism"))
		for _=1,hz*2 do sim:advance(1/hz,still,nil,low) end
		assert(sim.shotsFired==2+math.floor(240/interval))
		assert(sim.ammo==sim.capacity and sim.refill==0 and sim.chord==3)
		local count=0
		for _,event in sim:drainEvents() do
			if event.chorus then
				assert(event.chorus==(count+2)%3+1 and event.cells==sim.capacity and not event.cycle)
				count+=1
			end
		end
		assert(count==sim.shotsFired-1)
		sim:reset()
		assert(sim.chord==0 and sim:act("primary",low) and sim.ammo==sim.capacity-1)
	end
end

-- Fired into the same lane, overhead shots and shots stopped by
-- cover award nothing. A center hit through glass earns the first note.
do
	local sim=arena()
	hit(sim,{x=0,y=.5,z=-1},60)
	assert(sim.chord==0 and S.only(sim.enemies).armor==600)
	sim.level.walls={{x=0,z=-2.5,w=2,h=8,d=.08}}
	hit(sim,center,60)
	assert(sim.chord==0 and S.only(sim.enemies).armor==600)
	sim.level.walls={}
	sim.panes={{x=0,z=-2.5,w=2,h=8,d=.08}}
	hit(sim,center,60)
	assert(not next(sim.panes) and sim.chord==1 and S.only(sim.enemies).armor==400)
end

do
	local sim=arena()
	local vault=Vault.new(92)
	local base={grade=1}
	sim.level.offers={doors={{id=0,grade=1}},bonus=base}
	vault.marks[2]=10
	sim.phase,sim.exitChoice,sim.chord="won",1,2
	assert(not Vault.bonus(sim))
	sim.chord=3
	assert(Vault.bonus(sim))
	local drops=vault:bank(sim)
	assert(drops and #drops==2 and drops[2].id==2 and drops[2].gain==2 and drops[2].grade==2)
	assert(not vault:bank(sim) and base.grade==1 and vault.marks[2]==12)
	vault.marks[2]=36
	sim.paid=false
	sim.level.offers.bonus={grade=2}
	local overflow=vault:bank(sim)
	assert(overflow and overflow[2].id==2 and overflow[2].grade==3 and vault.marks[2]==39)
	local shift=Night.new(845)
	shift:resetRoom()
	shift:record({{kind="kill",cantor=true,time=.1},{kind="chime",count=1,time=.2},
		{kind="chime",count=2,time=.3},{kind="chime",count=3,time=.4}})
	assert(shift.last=="CHORUS" and shift.points==350+2*125+2*125+3*400)
	assert(Night.practice(Levels[2],2).cantor==1 and not Levels[2].cantor)
	for number=1,10 do
		shift.number=number
		for _,risk in {false,true} do
			shift.ticket.risk=risk
			local room=shift:build(Levels)
			local floor=(number-1)%Night.chapter+1
			local expected=floor==3 or (risk and (floor==2 or floor==4))
			assert(room.cantor==(if expected then 2 else nil))
			assert(not room.cantor or (room.waves[2][1] and not room.curator))
		end
	end
end
print("Cantor wing pairs, automatic notes from body hits, cover, glass, directed gear, score and replay passed at 5–240 Hz")
