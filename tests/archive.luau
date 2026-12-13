local Card=require("../src/shared/Timecard")
local Shift=require("../src/shared/NightShift")
local Levels=require("../src/shared/Levels")
local Vault=require("../src/shared/Vault")
local Combat=require("../src/shared/Combat")
local Director=require("../src/shared/Director")
local Replay=require("../src/shared/Replay")
local Trace=require("../src/shared/Trace")
local S=require("./support/Scenario")

-- Play through the real shift ledger in Director order. No partial
-- chapter, imported code or repeat gate can put a stamp in Personnel.
local function finish(v,id:number,mask:number)
	local shift=assert(Shift.load(Shift.revisit(id)))
	shift:resetRoom()
	local prior=v.cards[id]
	local expected=bit32.bor(prior or 0,mask)
	assert(shift.score==0 and shift.punches==0 and shift:chapterNumber()==id)
	for i=1,5 do
		local level=shift:build(Levels)
		assert(level.punches==bit32.band(mask,2^(i-1)-1) and level.case.id==id)
		level.offers=v:offers(level,i,shift.ticket.seed)
		local sim={level=level,phase="won",exitChoice=1,sealed=Card.has(mask,i),banks=0,criticals=0}
		assert(v:bank(sim))
		assert(not v:bank(sim))
		shift:bank(sim)
		if i<5 then
			assert(not v.receipt and v.cards[id]==prior)
		else
			assert(v.receipt.id==id and v.receipt.prior==prior and v.receipt.earned==mask)
			assert(v.receipt.mask==expected)
		end
		shift:advance()
	end
	assert(shift.punches==0 and shift.chapterSeals==0)
end

do
	local v=Vault.new(845)
	local legacy=string.rep("0",29)
	assert(v:merge(legacy,true))
	local d2=v:pack()
	assert(d2:sub(1,2)=="D2" and not v:pass() and not v:pin(1))
	finish(v,1,0)
	assert(v:collected()==1 and v:pin(1) and v:pass().uses==1)
	local first=v:pack()
	assert(first:sub(1,2)=="D3" and #first==59 and first:sub(31)==legacy)
	local other=Vault.new(1)
	assert(other:merge(first,true) and other.cards[1]==0 and other.pinned==1)
	for _,bad in {first:sub(1,13).."9"..first:sub(15),first:sub(1,14).."33"..first:sub(17),
		first:sub(1,13).."2"..first:sub(15),first:sub(1,14).."00"..first:sub(17),
		first:sub(1,28),first:sub(1,29).."!",first.."0"} do
		assert(not other:merge(bad,true) and other:pack()==first)
	end
	finish(v,1,1)
	finish(v,1,4)
	finish(other,1,26)
	assert(other:pin(0) and v:merge(other:pack(),false))
	assert(v.cards[1]==31 and v:pass().uses==2 and v.pinned==1)
	assert(v:merge(d2,true) and v:pass().uses==2)
	for i=2,8 do finish(v,i,i) end
	assert(v:collected()==8 and v:pin(8))
	assert(other:merge(v:pack(),true) and other:pack()==v:pack() and other.pinned==8)
	assert(not Card.matches(1,{kind="kill",critical=true,crossfire=true}))
	assert(not Card.matches(4,{kind="halo",hostile=true}))
end

-- Switching the selected card is an inventory edit. The current
-- charge count and the simulation's equipped copy must never change.
do
	local v=Vault.new(845)
	local run=Director.new(Levels,Combat,Replay,Shift,845)
	run:attachVault(v)
	local function send(...)
		return run:step(1/60,1/60,0,0,0,0,false,{...})
	end
	v.cards[1],v.cards[3]=0,Card.full
	assert(v:pin(1))
	send("start")
	assert(not run.level.pass and run.sim.passLeft==0)
	send("menu")
	send("night")
	assert(run.mode=="concourse")
	send("retry")
	assert(run.level.pass.id==1 and run.sim.passLeft==1)
	run.sim.passLeft=0
	send("vault")
	send("watch","3","load","primary")
	assert(v.pinned==3 and not v.open and run.sim.passLeft==0 and run.level.pass.id==1 and run.sim.shotsFired==0)
	send("retry")
	assert(run.level.pass.id==3 and run.sim.passLeft==2)
	send("menu")
	local saved=run.savedShift
	send("vault")
	send("cards","revisit")
	assert(run.codeInput==Shift.revisit(3) and run.savedShift==saved)
	send("menu")
	assert(run.savedShift==saved and not run.codeInput)
end

local flow={x=0,z=0,flow=true}
local ahead={x=0,y=0,z=-1}
local function lane(id)
	local level=S.level()
	level.volley,level.night=true,1
	level.waves={{{x=0,z=-8,gun="pistol",halo=id==3 or id==4}}}
	level.pass={id=id,uses=1}
	return level
end

local function trigger(id,hz)
	local map=lane(id)
	local dir=ahead
	if id==1 then
		dir={x=0,y=.38,z=-8}
	elseif id==2 then
		map.bounds.maxX=8
		map.waves={{{x=0,z=-16,halo=true}}}
		dir={x=1,y=0,z=-1}
	elseif id==5 then
		map.waves={{{x=17,z=-23}}}
	elseif id==6 then
		local v=Vault.new(1)
		map.item,map.partner=v:current(),v:second()
		map.waves={{{x=-4,z=-8},{x=4,z=-8},{x=0,z=-36}}}
		dir={x=4,y=.38,z=-8}
	elseif id==7 then
		map.waves={{{x=0,z=-18,gun="pistol",halo=true}}}
	elseif id==8 then
		map=Shift.practice(Levels[4],4)
		map.pass={id=id,uses=1}
	end
	local s=Combat.new(map)
	local tape=Replay.new()
	tape:record(s,0,0,1/hz,s:drainEvents())
	for _,e in s.enemies do if id~=7 then e.stagger=2 end end
	if id==2 then assert(s:act("bank"))
	elseif id==3 then dir={x=0,y=Trace.crownHeight(false)-s.eye,z=-8}
	elseif id==5 then s.shots[99]={id=99,x=0,y=s.eye,z=-9,dx=0,dy=0,dz=1,hostile=true}
	elseif id==6 then
		assert(s:act("primary",{x=-4,y=.38,z=-8}))
		S.run(s,.21,flow,hz)
		assert(s:act("switch"))
		S.run(s,.35,{x=0,z=0},hz)
	elseif id==7 then
		for _=1,2*hz do
			s:advance(1/hz,flow)
			if next(s.shots) and S.only(s.shots).danger then break end
		end
		S.run(s,.5,{x=0,z=0,flow=true,low=true},hz)
	elseif id==8 then assert(s:act("prism")) end
	if id~=7 then
		assert(s:act("primary",dir))
		S.run(s,.4,flow,hz)
	end
	local events=s:drainEvents()
	local count=0
	for _,e in events do
		if e.kind=="timecard" then
			count+=1
			assert(e.id==id and e.left==0)
		end
	end
	assert(count==1 and s.passLeft==0 and s.passWave==1,`card {id} at {hz} Hz`)
	if id==1 or id==8 then assert(s.overprint)
	elseif id==2 or id==7 then assert(s.corona)
	elseif id==3 or id==6 then assert(S.has(events,"sun"))
	elseif id==4 then assert(s.folds==2)
	elseif id==5 then assert(s.charge==4) end
	tape:record(s,0,0,1/hz,events)
	tape:begin()
	local frame,seen=tape:sample(tape.duration)
	assert(frame.passLeft==0 and frame.passWave==1 and S.has(seen,"timecard"))
	s:reset()
	assert(s.passLeft==1 and s.passWave==0)
end

for _,hz in {20,30,60,144,240} do
	for id=1,8 do trigger(id,hz) end
	-- Gold grants a second use only after a change of wave.
	local m=lane(1)
	m.waves={{{x=-4,z=-8},{x=4,z=-8}},{{x=0,z=-8}}}
	m.pass.uses=2
	local s=Combat.new(m)
	for _,x in {-4,4,0} do
		if x==0 then
			S.run(s,.96,flow,hz)
			assert(s.wave==2)
		end
		for _,e in s.enemies do e.stagger=2 end
		assert(s:act("primary",{x=x,y=.38,z=-8}))
		S.run(s,.32,flow,hz)
		assert(S.has(s:drainEvents(),"timecard")==(x~=4))
	end
	assert(s.passLeft==0 and s.passWave==2)
	local full=Combat.new(lane(5))
	full.charge=4
	full.shots[99]={id=99,x=0,y=full.eye,z=-5,dx=0,dy=0,dz=1,hostile=true}
	assert(full:act("primary",ahead))
	S.run(full,.3,flow,hz)
	assert(full.clashes==1 and full.passLeft==1)
end
print("Eight timecards, cross-device stamps, gold waves, replay, pin isolation and all eight benefits at 20–240 Hz")
