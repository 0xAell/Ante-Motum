local sample=require("./support/Frames")
-- The red model is the only target. Sight, body sweep and replay must agree.
local Combat=require("../src/shared/Combat")
local Trace=require("../src/shared/Trace")
local Replay=require("../src/shared/Replay")
local Night=require("../src/shared/NightShift")
local Levels=require("../src/shared/Levels")
local Vault=require("../src/shared/Vault")
local S=require("./support/Scenario")
local flow={x=0,z=0,flow=true}
local still={x=0,z=0}
local height=2.68
local function lane(z)
	local map=S.level()
	map.volley=true
	map.waves={{{x=0,z=-z,gun="pistol",shell=true}}}
	return map
end
local function aim(s,x,y,z)
	local h=y-s.eye
	local length=math.sqrt(x*x+h*h+z*z)
	return {x=x/length,y=h/length,z=-z/length}
end
local function contact(s,dir)
	local _,kind,id=s:alignment(dir)
	if kind=="precision" then assert(id and s.enemies[id]) end
	return kind
end
local function find(events,name)
	for _,e in events do if e.kind==name then return e end end
	error(name)
end

for _,hz in {5,20,30,60,144,240} do
	for id=0,6 do
		local map=lane(11)
		map.panes={{x=0,z=-6,w=3,h=5,d=.08}}
		local s=Combat.new(map)
		if id==5 then
			assert(s:act("noon"))
			S.run(s,.2,still,hz)
		else
			s:equip(sample(if id==6 then 25 else id,1),true)
		end
		local dir=aim(s,0,height,11)
		assert(contact(s,dir)=="precision" and not contact(s,aim(s,1,height,11)))
		assert(s:act("primary",dir))
		local shot=S.only(s.shots)
		S.close(shot.dy,dir.y)
		local after=s.ammo
		S.run(s,.2,flow,hz)
		assert(s.criticals==1 and s.shells==0 and s.kills==1 and s.breaches==1)
		local events=s:drainEvents()
		assert(S.has(events,"glass") and not S.has(events,"shell"))
		local hit=find(events,"kill")
		assert(hit.breach and hit.critical and hit.damage>=300 and Trace.centered(hit.y))
		assert(hit.shotId==shot.id and hit.id==1)
		assert(not s.paid and Vault.bonus(s))
		if id==5 then assert(S.has(events,"sun"))
		elseif id~=6 then assert(s.ammo==after+1 and s.refill==0) end
		s:reset()
		assert(s.breaches==0 and not Vault.bonus(s))
	end
end

-- A miss in the gap, a low wall, a high wall and a regular shell break.
for _,h in {0,2.4,3.6,5.1} do
	local map=lane(12)
	if h>0 then map.walls={{x=0,z=-6,w=4,d=.18,h=h}} end
	local s=Combat.new(map)
	S.only(s.enemies).stagger=.4 -- isolate cover from the route around it
	local a=aim(s,0,height,12)
	assert((contact(s,a)=="precision")==(h<3))
	assert(contact(s,aim(s,0,4.34,12))==nil)
	assert(s:act("primary",a))
	S.run(s,.2,flow)
	assert(s.breaches==(if h<3 then 1 else 0))
end
do
	local s=Combat.new(lane(12))
	assert(s:act("primary",aim(s,0,3.35,12)))
	S.run(s,.18,flow)
	local hit=find(s:drainEvents(),"shell")
	assert(not Trace.centered(hit.y) and not hit.breach and s.breaches==0 and s.shells==1)
	assert(contact(s,aim(s,0,height,12))=="precision")
	assert(s:act("primary",aim(s,0,height,12)))
	S.run(s,.2,flow)
	assert(s.kills==1 and s.breaches==0)
end

-- The old overhead heights, their gap and a rising near miss all stay
-- empty on normal, armored and winged figures. No refund on a miss.
for _,boss in {"base","curator","cantor"} do
	for _,h in {4.34,4.68,5.26,6} do
		local map=lane(12)
		if boss=="curator" then map.curator=true elseif boss=="cantor" then map.cantor=1 end
		local s=Combat.new(map)
		local a=aim(s,0,h,12)
		local initial=S.only(s.enemies).armor
		assert(not contact(s,a) and s:act("primary",a))
		S.run(s,.25,flow)
		local e=S.only(s.enemies)
		assert(e.armor==initial and e.shell and s.kills==0 and s.breaches==0 and s.ammo<s.capacity)
	end
end

-- Solve motion in the target frame, including split steps. Hostile
-- flights, melee and a solid at the exact same point take priority.
do
	local s=Combat.new(lane(8))
	local target=S.only(s.enemies)
	target.lastX,target.lastZ,target.x=-1,-8,1
	local function trace(limit,from,span)
		return Trace.firstEnemy(s,0,height,-7-2*from,0,0,-2*span,limit,nil,nil,span,from)
	end
	local t,who=trace(1,0,1)
	assert(who==target and t>.1 and t<.5)
	local half,other=trace(1,0,.5)
	S.close(half*.5,t)
	assert(other==who)
	local cut=trace(1,.05,.95)
	S.close(.05+cut*.95,t)
	assert(not select(2,trace(t,0,1)))
	assert(not select(2,Trace.firstEnemy(s,0,height,-7,0,0,-2,1,nil,who.id,1,0)))
	assert(select(2,Trace.firstEnemy(s,1,height,-7,0,0,-2,1,1.22))==who)
end
do
	local map=lane(12)
	map.bounds.maxX=6
	local s=Combat.new(map)
	local ray=aim(s,12,height,12)
	assert(s:act("bank") and s:bankPath(ray).target==1)
	assert(s:act("primary",ray))
	S.run(s,.25,flow)
	assert(s.banks==1 and s.breaches==1 and find(s:drainEvents(),"kill").banked)
end

-- Piercing can cross two distinct bodies. Count both, credit the trigger once.
do
	local map=lane(18)
	table.insert(map.waves[1],{x=0,z=-20,gun="pistol",shell=true})
	local s=Combat.new(map)
	s.overprint=true
	local ray=aim(s,0,height,19)
	assert(s:alignment(ray)==2 and contact(s,ray)=="precision")
	assert(s:act("primary",ray))
	S.run(s,.3,flow)
	assert(s.breaches==2 and s.kills==2 and s.longestLine==2 and s.precision.landed==1)
end
for _,boss in {"curator","cantor"} do
	local map=lane(12)
	if boss=="curator" then map.curator=true else map.cantor=1 end
	local s=Combat.new(map)
	local a=aim(s,0,height,12)
	assert(contact(s,a)=="precision")
	assert(s:act("primary",a))
	S.run(s,.2,flow)
	local e=S.only(s.enemies)
	local hit=find(s:drainEvents(),"armor")
	assert(hit.breach and Trace.centered(hit.y))
	assert(s.breaches==1 and e.armor==300 and not e.shell and contact(s,a)=="precision")
end

-- The opening Breach is reachable on a single tap. Holding the tape at
-- the body impact never emits the score a second time.
do
	local s=Combat.new(Night.practice(Levels[1],1))
	local tape=Replay.new()
	local ray=aim(s,0,height,5.2)
	local pitch=math.asin(ray.y)
	tape:record(s,0,pitch,0,s:drainEvents())
	assert(s:act("primary",ray))
	for _=1,40 do
		s:advance(1/60,still)
		tape:record(s,0,pitch,1/60,s:drainEvents())
	end
	assert(s.clock==0 and s.breaches==1 and s.ammo==s.capacity)
	tape:begin()
	local best=tape.feature
	assert(best.breaches==1 and best.marks[1].breach and tape.marks[1].breach)
	local frame,events=tape:sample(tape.duration)
	local hit=find(events,"kill")
	assert(hit.breach and frame.breaches==1)
	local shift=Night.new(92)
	shift:resetRoom()
	shift:record(events)
	assert(shift.points==325 and shift.last=="BREACH")
	local _,quiet=tape:sample(0)
	assert(not next(quiet))
	s:reset()
	assert(frame.breaches==1 and hit.pose.z==9.8)
end

-- Two breaches improve the grade in the opening room. Four, a higher
-- initial grade or a second challenge can reach Solar but never exceed it.
for count=0,6 do
	for _,grade in {1,2} do
		local v=Vault.new(181)
		local s=Combat.new(lane(10))
		local plan={doors={{id=2,grade=1}},bonus={grade=grade}}
		s.level.offers=plan
		s.breaches=count
		s.exitChoice=1
		assert(not v:bank(s))
		s.phase="won"
		local loot=v:bank(s)
		assert(#loot==(if count==0 then 1 else 2))
		if loot[2] then
			assert(loot[2].gain==math.min(3,grade+math.floor(count/2)))
			assert(loot[2].gain==Vault.bonusGrade(s))
			assert(loot[2].breaches==count and not loot[1].breaches and not v:get(loot[2].id).breaches)
		end
		assert(plan.bonus.grade==grade and not v:bank(s))
	end
end
print("Breach contact, motion, bank, elite armor, replay, scoring and bonus grades passed at 5–240 Hz")
