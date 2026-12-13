local Vault = require("../src/shared/Vault")
local Night = require("../src/shared/NightShift")
local Director = require("../src/shared/Director")
local Levels = require("../src/shared/Levels")
local Combat = require("../src/shared/Combat")
local Meter = require("../src/shared/Meter")
local Replay = require("../src/shared/Replay")
local S = require("./support/Scenario")
do
	local m=Meter.new()
	m:toggle()
	local function second(hz)
		for _=1,hz do m:sample(1/hz,os.clock()) end
	end
	-- Use exact binary fractions so the windows are exactly one second.
	second(32)
	assert(not m.lean and m.summary:find("P95 31.2") and m.summary:find("FULL"))
	second(32)
	assert(m.lean and m.summary:find("LIGHT"))
	for _=1,4 do second(64) end
	assert(m.lean)
	second(64)
	assert(not m.lean)
	m:toggle()
	assert(not m.visible)
end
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

-- No amount of opening, inspecting, retrying or visiting a replay
-- creates gear. A completed exit can pay out exactly once.
local function win(v, loot, bonus)
	local s = {phase="play", exitChoice=1, sealed=bonus, banks=0, criticals=0,
		level={offers={doors={loot},bonus=Vault.item(24,1)}}}
	assert(not v:bank(s))
	s.phase = "won"
	local drops = v:bank(s)
	local packed, revision = v:pack(), v.revision
	assert(not v:bank(s) and packed == v:pack() and revision == v.revision)
	return drops
end
do
	local v=Vault.new(14)
	local old="24022"..string.rep("123456",4)
	assert(v:merge(old,true) and v.selected==24 and v.tracking==2 and v.progress==2)
	assert(v:pack()==old.."000000" and not Vault.valid("25000"..old:sub(6)))
	assert(not Vault.valid("00250"..old:sub(6)))
	v.cursor=0
	for row=1,6 do
		for column=1,5 do
			v:move(1,0)
			local id=v.cursor
			assert(id==(if column==5 then row+24 else (row-1)*4+column))
			local item=v:get(id)
			assert(item.mod==row and item.frame==(if column==5 then 6 else column))
			v:move(0,1)
			assert(v.cursor==(if row==6 then 0 else Vault.slot(column,row+1)))
			v:move(0,-1)
			assert(v.cursor==id)
		end
	end
	v:move(1,0)
	assert(v.cursor==0)
	v:move(-1,0)
	assert(v.cursor==30)
	win(v,Vault.item(25,1),false)
	win(v,Vault.item(30,7),false)
	assert(win(v,Vault.item(30,1),false)[1].id==25 and v.marks[25]==2)
	assert(v:equip(30) and v:merge(old,false) and v.marks[30]==7 and v.selected==30)
end
do
	local v = Vault.new(92)
	assert(not v:equip(1) and not v:equip(31) and not v:track(0))
	assert(v:track(12) and not v:track(31))
	local rare = Vault.item(1,1)
	assert(win(v,rare,true)[1].note=="NEW")
	assert(win(v,rare,false)[1].note=="+1 MARK" and v.progress==1)
	assert(win(v,rare,true)[1].note=="UPGRADED" and v:get(1).capacity==30)
	assert(v:owned()==2 and v:get(1).grade==2 and v.tracking==12 and v.progress==2)
	local prior = v:pack()
	assert(#prior==35 and Vault.valid(prior))
	local copy = Vault.new(0)
	assert(copy:merge(prior,true) and copy:pack()==prior and copy.tracking==12 and copy.progress==2)
	local earned = win(v,rare,true)
	assert(earned[2].id==12 and v.progress==0 and v:equip(12))
	assert(v:merge(prior,false) and v:current().id==12 and v.marks[1]==4)
	assert(copy:merge(v:pack(),true) and copy:pack()==v:pack())
	assert(not Vault.valid(nil) and not Vault.valid({}))
	for _,s in {"", "x", prior.."1", prior:sub(2), "15"..prior:sub(3), "00310"..prior:sub(6),
		"00003"..prior:sub(6), string.rep("9",29), string.rep("0",28).."8", string.rep("a",29)} do
		local safe = v:pack()
		assert(not v:merge(s,true) and safe==v:pack(),s)
	end
	win(v,Vault.item(5,1),false)
	win(v,Vault.item(1,7),false)
	assert(win(v,rare,false)[1].id==5 and v.marks[5]==2 and v.marks[1]==7)
	assert(not v:track(1))
	for i=1,Vault.count do
		win(v,Vault.item(i,7),false)
		assert(v:get(i).grade==3 and v:equip(i))
		local item = v:current()
		assert(item.ticks>=8 and item.capacity<=(if item.frame==1 then 30 elseif item.frame==6 then 21 else 12) and item.empty<item.refill)
		assert(item.frame >= 1 and item.mod >= 1 and item.mod<=6)
	end
	assert(v:owned()==30 and v.tracking==0 and Vault.valid(v:pack()))
	assert(v:equip(0) and v:current().capacity==8)
end
do
	local v = Vault.new(0)
	local seen = {}
	local level = {gates={{risk=false},{risk=true}}}
	for n=1,1000 do
		level.night = n
		local a,b = v:offers(level,3,n),v:offers(level,3,n)
		assert(a.doors[1].frame~=a.doors[2].frame and a.doors[2].grade>=2)
		for i,item in a.doors do
			assert(item.id==b.doors[i].id and item.grade==b.doors[i].grade and a.bonus.id~=item.id)
			assert(n%5~=0 or item.grade==3)
			seen[item.id]=true
		end
	end
	for i=1,Vault.count do assert(seen[i]) end
end

do
	local v=Vault.new(845)
	local run=Director.new(Levels,Combat,Replay,Night,845)
	run:attachVault(v)
	local function step(actions)
		run:step(.1,.1,1,1,.25,0,true,actions,false,false,true)
	end
	step({"night"})
	local first = run.level.offers
	step({"primary"})
	local t,yaw,shots = run.sim.worldTime,run.yaw,run.sim.shotsFired
	step({"vault"})
	step({"slot:3","track","equip"})
	assert(v.tracking==3 and v.selected==0 and v.open)
	step({"night","right","fold","menu","primary"})
	assert(not v.open and run.sim.worldTime==t and run.yaw==yaw and run.sim.shotsFired==shots)
	step({"retry"})
	assert(run.level.offers==first and not v.recent)
	step({"menu"})
	step({"night"})
	assert(run.level.offers.doors[2].id==first.doors[2].id)
end
print("All 30 pairings, directed rewards, overflow, ranks, retries, pause and bounded saves verified")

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
