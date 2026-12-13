local Combat=require("../src/shared/Combat")
local Paper=require("../src/shared/Paper")
local Replay=require("../src/shared/Replay")
local Retake=require("../src/shared/Retake")
local Night=require("../src/shared/NightShift")
local Levels=require("../src/shared/Levels")
local S=require("./support/Scenario")
local idle={x=0,z=0}
local flow={x=0,z=0,flow=true}
local ahead={x=0,y=0,z=-1}

local function desk()
	local level=S.level()
	level.scene,level.volley="bindery",true
	level.walls={{x=0,z=-6,h=2.3,w=5,d=2.4}}
	level.waves={{{x=0,z=-14,gun="pistol"}}}
	level.panes={}
	return level
end

-- The moving round hangs above the counter. No change to its flight,
-- the scoring contacts or the time of the final hit is permitted.
local function run(hz,enabled)
	local level=desk()
	if not enabled then level.scene=nil end
	local s,tape=Combat.new(level),Replay.new()
	local run={sim=s,tape=tape,level=level}
	Retake.start(run)
	local function save()
		local events=s:drainEvents()
		Retake.capture(run,tape:record(s,0,0,1/hz,events))
		return events
	end
	save()
	local before=run.history[1]
	assert(s:act("primary",ahead))
	local count=0
	for _=1,math.round(hz*.4) do
		s:advance(1/hz,idle)
		for _,e in save() do if e.kind=="paper" then count+=1 end end
	end
	local id=s.papers[1]
	local time=s.worldTime
	assert(s.clock==0 and count==(if enabled then 1 else 0))
	if enabled then
		assert(s.paperLeft==0 and table.isfrozen(s.papers) and table.isfrozen(id))
		assert(not before.sim.papers[1] and not before.frame.papers[1])
		local stack=s.paperDesks[1]
		local path=Paper.path(level,stack,id,1)
		local initial={Paper.sample(stack,path,time)}
		S.run(s,2,idle,hz)
		for i,v in {Paper.sample(stack,path,s.worldTime)} do assert(initial[i]==v) end
	end
	assert(s.worldTime==time and s.kills==0)
	local hit
	for _=1,hz do
		s:advance(1/hz,flow)
		for _,e in save() do
			assert(e.kind~="paper")
			if e.kind=="kill" then hit=e.time end
		end
		if hit then break end
	end
	assert(hit and s.kills==1 and s.shotsFired==1)
	if not enabled then return hit end
	tape:begin()
	local after,events=tape:sample(tape.duration)
	assert(after.papers[1]==id and S.has(events,"paper"))
	local start,cues=tape:reverse(before,1,true)
	assert(not start.papers[1] and #cues==1 and cues[1].reverse)
	assert(not S.has(cues[1].debris,"paper"))
	tape:branch(before.slot)
	assert(not tape.frames[tape.tail].papers[1])
	s:reset()
	assert(s.paperLeft==1 and not next(s.papers))
	return hit,id.time
end

local stamp
for _,hz in {20,30,60,144,240} do
	local kill,trigger=run(hz,true)
	S.close(kill,run(hz,false))
	if stamp then S.close(trigger,stamp) end
	stamp=trigger
end

-- Scrub the interval around a release recorded at only five Hz.
do
	local sim,tape=Combat.new(desk()),Replay.new()
	tape:record(sim,0,0,0,sim:drainEvents())
	assert(sim:act("primary",ahead))
	sim:advance(.2,flow)
	tape:record(sim,0,0,.2,sim:drainEvents())
	tape:begin()
	local birth=sim.papers[1].time
	assert(not tape:sample(birth-.002).papers[1])
	assert(tape:sample(.004).papers[1]==sim.papers[1])
end

-- Short segments never reach a distant desk. A full segment can wake
-- it only after the intervening pane or cabinet is out of the way.
do
	local level=desk()
	level.panes={{x=-.45,z=-6,w=.1,d=4,h=5}}
	local sim=Combat.new(level)
	local q={x=.6,y=3.35,z=0,id=9,dx=0,dz=-1}
	local notes=0
	local function note() notes+=1 end
	Paper.sweep(sim,q,0,0,-12,note)
	assert(notes==0)
	sim.panes={}
	table.insert(level.walls,{x=-.45,z=-6,w=.1,d=4,h=5})
	Paper.sweep(sim,q,0,0,-12,note)
	assert(notes==0)
	table.remove(level.walls)
	Paper.sweep(sim,q,0,0,-2,note)
	assert(notes==0)
	Paper.sweep(sim,q,0,0,-12,note)
	Paper.sweep(sim,q,0,0,-12,note)
	assert(notes==1 and sim.papers[1].panes==0)
end

-- An actual inbound shot and a Bank reflected at a wall both move the
-- papers. The incoming example starts outside the contact radius.
do
	local s=Combat.new(desk())
	s.shots[22]={x=0,y=s.eye,z=-12,id=22,dx=0,dy=0,dz=1,hostile=true,enemyId=1}
	S.run(s,.22,flow)
	assert(s.paperLeft==0 and s.papers[1].time>0 and S.has(s:drainEvents(),"paper"))
	local bank=desk()
	bank.bounds.maxX=8
	bank.walls[1].z=-16
	bank.waves={{{x=-18,z=-30}}}
	s=Combat.new(bank)
	assert(s:act("bank") and s:act("primary",{x=1,y=0,z=-1}))
	S.run(s,.35,flow)
	local events=s:drainEvents()
	assert(S.has(events,"bank") and S.has(events,"paper"))
end

local count,fall=0,0
local function audit(level)
	local b=level.bounds
	local files=Paper.layout(level)
	assert(#files>0 and #files<=5,level.title)
	for _,p in files do
		local desk=level.walls[p.index]
		assert(desk.h==p.y and math.abs(p.x-desk.x)<desk.w/2-.67)
		for n=1,12 do
			local impulse={seed=n/13,side=math.sin(n),angle=n*math.pi/6,time=0,panes=255,hard=n%2==0}
			for i=1,Paper.count do
				local path=Paper.path(level,p,impulse,i)
				local top=0
				for j=0,32 do
					local x,y,z=Paper.sample(p,path,path.delay+path.duration*j/32)
					top=math.max(top,y)
					assert(y>0 and y<9)
					assert(x>b.minX+.63 and x<b.maxX-.63 and z>b.minZ+.63 and z<b.maxZ-.63)
					for _,w in level.walls do
						assert(y>w.h or math.abs(x-w.x)>w.w/2+.63 or math.abs(z-w.z)>w.d/2+.63,level.title)
					end
				end
				local _,y,_,pitch,_,roll,curl=Paper.sample(p,path,99)
				assert(top>p.y+.75 and y==path.base and pitch==0 and roll==0 and curl==0)
				if y<.1 then fall+=1 end
				count+=1
			end
		end
	end
end
for _,level in Levels do audit(level) end
for seed=1,8 do
	local shift=Night.new(seed*101)
	shift:resetRoom()
	for i=1,8 do
		local level=shift:build(Levels)
		audit(level)
		shift:bank({level=level,exitChoice=1+i%2})
		shift:advance()
	end
end
assert(fall>0)
print(`Loose forms | {count} sheet paths, {fall} floor landings, cover, bank, inbound, clocks and reverse verified`)
