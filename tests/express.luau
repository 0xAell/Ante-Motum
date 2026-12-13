-- An opening in Whiteout from trigger to two separated contacts, using
-- the same simulation and tape as the client. Steps include partial frames.
local Combat=require("../src/shared/Combat")
local Levels=require("../src/shared/Levels")
local Shift=require("../src/shared/NightShift")
local Replay=require("../src/shared/Replay")
local Vault=require("../src/shared/Vault")
local level=Shift.practice(Levels[7],7)
local still,flow={x=0,z=0},{x=0,z=0,flow=true}

local function start(room)
	local s=Combat.new(room or level)
	local lamp=assert(s.signal)
	local dx,dy,dz=lamp.x-s.x,lamp.y-s.eye,lamp.z-s.z
	local m=math.sqrt(dx^2+dy^2+dz^2)
	assert(s:act("primary",{x=dx/m,y=dy/m,z=dz/m}))
	return s
end

for _,hz in {5,20,30,60,120,144,240} do
	local s=start()
	local tape=Replay.new()
	local events={}
	local function step(dt,input)
		while dt>1e-8 do
			local time=math.min(dt,1/hz)
			s:advance(time,input)
			local batch=s:drainEvents()
			tape:record(s,0,0,time,batch)
			for _,e in batch do events[e.kind]=(events[e.kind] or 0)+1 end
			dt-=time
		end
	end
	step(.5,still)
	assert(s.signal and s.kills==0 and math.abs(s.worldTime-8/120)<1e-6)
	step(.2,flow)
	local id,lane=next(s.surges)
	assert(not s.signal and s.kills==1 and lane and math.abs(lane.birth-11/120)<1e-6)
	local time=s.worldTime
	step(.35,still)
	assert(s.worldTime==time and s.bestSweep==1 and not Vault.bonus(s))
	local recorded=tape.frames[tape.tail]
	assert(recorded.surges[id]==lane)
	step(.5,flow)
	assert(s.kills==2 and s.overprint and s.bestSweep==2 and Vault.bonus(s))
	assert(s.precision.landed==1 and s.charge==2 and s.caught==0)
	assert(s.panes[1] and not s.panes[2] and s.panes[3] and not s.panes[4])
	assert(events.signal==1 and events.glass==2 and events.sweep==1)
	step(.51,flow)
	assert(not next(s.surges) and not next(s.surgeHits))
	s:reset()
	assert(s.signal and not next(s.surges) and s.bestSweep==0 and recorded.surges[id]==lane)
	tape:begin()
	assert(tape.marks[1].kind=="signal" and tape:sample(0).signal)
	assert(tape:highlight() and #tape.feature.hits==2)
	for _,hit in tape.feature.hits do assert(hit.shotId==id) end
end

do
	local blocked=table.clone(level)
	blocked.walls=table.clone(level.walls)
	table.insert(blocked.walls,{x=-3.1,z=14.75,w=3,d=.25,h=8})
	local s=start(blocked)
	s:advance(.2,flow)
	assert(s.signal and not next(s.surges) and s.kills==0)
end

do
	local s=start()
	s.enemies[1].armor=600
	s:advance(.12,flow)
	local _,lane=next(s.surges)
	local function add(id,side,x,y)
		s.shots[id]={id=id,x=lane.x+x,y=y,z=lane.z+side*3,dx=0,dy=0,dz=-side,
			gun="pistol",hostile=true,enemyId=123}
	end
	add(900,-1,1,3)
	add(901,1,1,3)
	add(902,-1,1,5.7)
	add(903,1,-4.1,3)
	s.ammo=3
	s:advance(.06,flow)
	assert(s.caught==2 and s.ammo==5 and not s.shots[900] and not s.shots[901])
	assert(s.shots[902] and s.shots[903])
	s:advance(.18,flow)
	assert(s.enemies[1].armor==400 and s.bestSweep==1)
end

local run=Shift.new(845)
run:resetRoom()
run:record({{kind="kill",gun="signal",time=.2}})
assert(run.last=="SWEEP" and run.points==225)
local sides={}
for _,chapter in {2,499,1000} do
	for _,seed in {0,1,4095} do
		run.number=(chapter-1)*Shift.chapter
		run.next={index=8,rule="dry",seed=seed}
		run.options,run.choice={1,2,3,4},4
		local saved=assert(Shift.load(run:nextCode()))
		local map=saved:build(Levels)
		assert(map.scene=="express" and saved.ticket.seed==seed and saved:chapterNumber()==chapter)
		local s=Combat.new(map)
		sides[math.sign(s.signal.x)]=true
		for _,spot in map.signals do
			for _,w in map.walls do assert(math.abs(w.x-spot.x)-w.w*.5>s.signal.half) end
		end
	end
end
assert(sides[-1] and sides[1])
print("Whiteout | both tracks, shield, panes, catches, frozen fronts, replay and route codes at 5–240 Hz")
