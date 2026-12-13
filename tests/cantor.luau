local Combat=require("../src/shared/Combat")
local Replay=require("../src/shared/Replay")
local Levels=require("../src/shared/Levels")
local Night=require("../src/shared/NightShift")
local Vault=require("../src/shared/Vault")
local S=require("./support/Scenario")
local still,flow={x=0,z=0},{x=0,z=0,flow=true}
local high,low={x=0,y=.061,z=-1},{x=0,y=0,z=-1}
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
	assert(singer.armor==500 and not next(sim.chimes))
	hit(sim,low,hz)
	local first=S.only(sim.chimes)
	assert(singer.armor==400 and first.tier==1 and not singer.enraged and sim.chord==0)
	local x,y,z=Combat.chimePosition(first,sim.worldTime)
	assert(y<first.y and x>first.x and z==first.z)
	local frozen=sim.worldTime
	S.run(sim,1,still,hz)
	assert(sim.worldTime==frozen and S.only(sim.chimes)==first)
	-- A precision hit takes a full pair and never enables the Curator's fan.
	hit(sim,high,hz)
	assert(singer.armor==200 and not singer.enraged and not singer.halo)
	hit(sim,high,hz)
	assert(sim.phase=="exit" and sim.kills==1 and sim.chimes[3] and sim.chimes[2])
	local log=sim:drainEvents()
	local count=0
	for _,e in log do
		if e.kind=="shed" then
			count+=1
			assert(e.tier==count)
		end
		if e.kind=="kill" then assert(e.cantor and not e.curator) end
	end
	assert(count==3 and sim.overprint)
	local tape=Replay.new()
	tape:record(sim,0,0,1,log)
	sim.solar=1
	-- All three can still be played in any order before crossing the exit.
	S.run(sim,.4,flow,hz)
	for i,k in {2,3,1} do
		local note=sim.chimes[k]
		local dir={x=note.x,y=note.y-sim.eye,z=note.z}
		assert(sim:act("primary",dir))
		S.run(sim,.4,flow,hz)
		local events=sim:drainEvents()
		assert(sim.chord==i and not sim.chimes[k] and S.has(events,"chime"))
		assert(sim.solar==2 and (i~=2 or sim.overprint))
		tape:record(sim,0,0,.4,events)
	end
	assert(sim.ammo==sim.capacity and not next(sim.chimes) and not sim:act("primary",high))
	assert(sim.precision.landed==7 and sim.charge==2)
	tape:begin()
	local a=tape:sample(0)
	assert(a.chord==0 and a.chimes[1]==first and a.chimes[3])
	local b=tape:sample(10)
	assert(b.chord==3 and not b.chimes)
	assert(#tape.marks==4 and tape.marks[4].kind=="chime")
	assert(tape:jump(-1))
	local cut,cues=tape:sample(0)
	assert(cut.chord==1 and cut.chimes[1] and not cut.chimes[2] and cut.chimes[3])
	assert(tape:jump(1))
	cut,cues=tape:sample(0)
	assert(cut.chord==2 and cut.chimes[1] and not cut.chimes[2] and not cut.chimes[3])
	assert(#cues==1 and cues[1].kind=="reset" and S.has(cues[1].debris,"chime"))
	local finish,notes=tape:sample(1)
	assert(finish.chord==3 and S.has(notes,"chime"))
	sim:reset()
	assert(sim.chord==0 and not next(sim.chimes) and not sim.chimeOrigin)
end

-- A shot can meet a chime in the rising part of its arc. The test
-- predicts contact from the room clock instead of waiting for the apex.
for _,hz in {5,30,60,144,240} do
	local sim=arena()
	hit(sim,high,hz)
	local n=S.only(sim.chimes)
	local x,y,z=Combat.chimePosition(n,sim.worldTime+.05)
	assert(math.abs(x-n.x)>.25)
	hit(sim,{x=x,y=y-sim.eye,z=z},hz)
	assert(sim.chord==1 and not next(sim.chimes) and sim.worldTime-n.birth<.224)
end

-- A spent Bank reserve does not mute Chorus. Its cadence follows the
-- equipped frame and stops accelerating at 15 pulses per second.
for _,hz in {5,30,60,144,240} do
	for _,id in {0,1,2,3,4,13,14,15,16} do
		local room=S.level()
		room.volley,room.item=true,Vault.item(id,1)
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

-- A screen gives way on contact. A solid wall and a shot arriving from
-- the other side cannot claim the same chime through the wall.
do
	local sim=arena()
	hit(sim,high,60)
	S.run(sim,.3,flow)
	local n=S.only(sim.chimes)
	local dir={x=n.x,y=n.y-sim.eye,z=n.z}
	sim.level.walls={{x=-1.35,z=-2.5,w=1.5,h=8,d=.08}}
	hit(sim,dir,60)
	assert(sim.chord==0 and sim.chimes[1])
	sim.panes,sim.level.walls=sim.level.walls,{}
	sim.shots[190]={id=190,x=n.x,y=n.y,z=n.z-2,dx=0,dy=0,dz=1,hostile=true}
	S.run(sim,.2,flow)
	assert(sim.chord==0)
	hit(sim,dir,60)
	S.run(sim,.2,flow)
	assert(not next(sim.panes) and sim.chord==1 and not sim.chimes[1])
end

do
	local sim=arena()
	local vault=Vault.new(92)
	local base=Vault.item(6,1)
	sim.level.offers={doors={Vault.item(4,1)},bonus=base}
	assert(vault:track(7))
	vault.progress=2
	sim.phase,sim.exitChoice,sim.chord="won",1,2
	assert(not Vault.bonus(sim))
	sim.chord=3
	assert(Vault.bonus(sim))
	local drops=vault:bank(sim)
	assert(drops and #drops==2 and drops[2].id==7 and drops[2].grade==2 and vault.progress==0)
	assert(not vault:bank(sim) and base.grade==1 and base.marks==1)
	-- At mastery the same upgrade goes to the next owned pairing.
	vault.marks[6],vault.marks[10]=7,1
	sim.paid=false
	sim.level.offers.bonus=Vault.item(6,3)
	local overflow=vault:bank(sim)
	assert(overflow and overflow[2].id==10 and overflow[2].grade==3 and vault.marks[10]==7)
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
print("Cantor wing pairs, suspended chimes, cover, glass, directed gear, score and replay passed at 5–240 Hz")
