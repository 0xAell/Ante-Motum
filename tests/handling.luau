local sample=require("./support/Frames")
-- Aim is immediate. Weapon movement follows the turn on the hand clock
-- and the distance travelled on the movement clock.
local Handling=require("../src/shared/Handling")
local Combat=require("../src/shared/Combat")
local Replay=require("../src/shared/Replay")
local S=require("./support/Scenario")

local function aim(yaw,pitch)
	return {x=math.sin(yaw)*math.cos(pitch),y=math.sin(pitch),z=-math.cos(yaw)*math.cos(pitch)}
end
local function same(a,b)
	for k,v in a do S.close(b[k],v,.00001) end
end

local travel={}
for id=0,6 do
	local reference={}
	for _,hz in {5,20,30,60,120,240} do
		local start=math.pi-.08
		local h=Handling.new(start)
		Handling.look(h,0,aim(0,1),id)
		assert(h.yaw==start and h.turn==0)
		local n=hz/5
		for leg=1,2 do
			for i=1,n do
				local t=if leg==1 then i/n else 1-1.5*i/n
				Handling.look(h,1/hz,aim(start+t*.32,t*.168),id)
				assert(math.abs(h.turn)<.085 and math.abs(h.bank)<.108)
			end
			local sign=if leg==1 then 1 else -1
			assert(sign*h.turn>.01 and sign*h.tilt>0 and sign*h.bank>.01)
			if leg==1 then travel[id]=h.turn end
			if hz==5 then reference[leg]=Handling.capture(h) else same(reference[leg],Handling.capture(h)) end
		end
		for _=1,hz do Handling.look(h,1/hz,nil,id) end
		assert(h.turn==0 and h.tilt==0 and h.bank==0)
	end
end
assert(travel[1]<travel[0] and travel[0]<travel[2])

local function lane()
	local level=S.level()
	level.volley=true
	level.item=sample(1,1)
	level.waves={{{x=29,z=35,gun="pistol"}}}
	return Combat.new(level)
end
local run={x=0,z=-1}
local duck={x=0,z=-1,low=true}
local reference
for _,hz in {20,30,60,120,240} do
	local sim=lane()
	local h=sim.handling
	S.run(sim,.5,run,hz)
	S.close(h.phase,-sim.z*.72)
	assert(h.cruise>.94 and h.gait>.99)
	if reference then same(reference,Handling.capture(h)) else reference=Handling.capture(h) end
	local phase=h.phase
	S.run(sim,.1,duck,hz)
	assert(h.phase==phase and h.slide>.5 and h.cruise<.09)
end
do
	local sim=lane()
	local h=sim.handling
	S.run(sim,.4,run)
	assert(sim:act("jump"))
	local phase=h.phase
	S.run(sim,.2,run)
	assert(h.phase==phase and h.lift>.7)
end
do
	local sim=lane()
	sim.level.bounds.minZ=-3
	S.run(sim,.45,run)
	local phase=sim.handling.phase
	S.run(sim,.2,run)
	assert(phase>0 and sim.handling.phase==phase)
end
do
	local sim=lane()
	local h=sim.handling
	local dir=aim(.4,.17)
	S.run(sim,.4,run)
	local phase,time=h.phase,sim.worldTime
	sim:advance(0,{x=0,z=0,aim=dir},nil,nil,.08)
	assert(h.turn>.01 and sim:act("primary",dir))
	assert(h.cruise>.8 and h.lead<h.cruise*.2)
	local shot=S.only(sim.shots)
	S.close(shot.dx,dir.x)
	S.close(shot.dy,dir.y)
	S.close(shot.dz,dir.z)
	local z=shot.z
	sim:advance(0,run,nil,nil,.2)
	assert(h.phase==phase and sim.worldTime==time and shot.z==z and math.abs(h.turn)<.001)
	S.run(sim,.1,run)
	assert(h.cruise<.08 and h.phase>phase)
end
do
	-- Noon is carried upright. The wrist must come down even if the
	-- trigger falls between two fixed steps on a high refresh display.
	local sim=lane()
	assert(sim:act("noon"))
	S.run(sim,.65,run)
	local h=sim.handling
	assert(h.lead>.9 and h.lead==h.cruise)
	local before=h.cruise
	assert(sim:act("primary",aim(0,0)))
	assert(h.cruise==before and h.lead<=.15 and S.only(sim.shots).frame==5)
end
do
	local sim,tape=lane(),Replay.new()
	sim.folds=1
	assert(sim:act("fold"))
	tape:record(sim,0,0,0,sim:drainEvents())
	for i=1,36 do
		local yaw=.01*i
		sim:advance(1/60,{x=0,z=-1,aim=aim(yaw,0),low=i>28})
		tape:record(sim,yaw,0,1/60,sim:drainEvents())
	end
	local last=tape.frames[tape.tail]
	assert(last.handling.turn>0 and last.handling.slide>.5)
	assert(sim:act("fold"))
	tape:record(sim,.36,0,1/60,sim:drainEvents())
	local reset=Handling.capture(sim.handling)
	assert(reset.phase==last.handling.phase and reset.slide==0 and reset.gait==0 and reset.side==0)
	S.run(sim,.1,run)
	tape:begin()
	local t=last.t*.61
	local direct=tape:sample(t).handling
	assert(direct.phase>0 and direct.phase<last.handling.phase and direct.cruise>.7)
	same(direct,tape:sample(0).handling)
	tape:begin()
	for _=1,100 do tape:sample(t/100) end
	same(direct,tape:sample(0).handling)
	same(last.handling,tape:sample((last.t+tape.duration)/2-t).handling)
	same(reset,tape:sample(1).handling)
end
-- A short turn and its return fit below the usual 0.105 radian tape
-- threshold. Capture both without filling the tape with the idle tail.
for _,hz in {20,60,120,240} do
	local sim,tape=lane(),Replay.new()
	tape:record(sim,0,0,0,sim:drainEvents())
	local function step(yaw)
		sim:advance(1/hz,{x=0,z=0,aim=aim(yaw,0)})
		tape:record(sim,yaw,0,1/hz,sim:drainEvents())
	end
	for i=1,hz/10 do step(i*.8/hz) end
	for _=1,hz do step(.08) end
	local duration=tape.duration
	assert(sim.worldTime==0 and duration>.05 and duration<.55 and tape.tail<30)
	for _=1,hz do step(.08) end
	assert(tape.duration==duration)
	tape:begin()
	assert(tape:sample(.045).handling.turn>.001)
	assert(tape:sample(1).handling.turn==0)
end
-- Sample the same run, shot and slide on different display clocks.
-- In particular, the two 240 Hz samples around a movement deadline
-- should be different even when there is no camera turn.
do
	local poses={}
	local function advanceFor(sim,span,intent,hz)
		local frames=math.floor(span*hz)
		for _=1,frames do sim:advance(1/hz,intent) end
		if span>frames/hz then sim:advance(span-frames/hz,intent) end
	end
	for _,hz in {20,30,60,120,144,240} do
		local sim=lane()
		S.run(sim,.5,run,hz)
		local before=Handling.capture(sim.handPose)
		poses.run=poses.run or before
		same(poses.run,before)
		assert(before.lead>.9 and sim:act("primary",aim(0,0)))
		assert(sim.shotsFired==1 and sim.handPose.lead==before.lead)
		advanceFor(sim,.1,run,hz)
		assert(sim.handPose.lead<.065)
		poses.fire=poses.fire or Handling.capture(sim.handPose)
		same(poses.fire,sim.handPose)
		advanceFor(sim,.15,duck,hz)
		poses.slide=poses.slide or Handling.capture(sim.handPose)
		same(poses.slide,sim.handPose)
	end

	local sim=lane()
	S.run(sim,.25,run,240)
	local tape=Replay.new()
	local phase=sim.handPose.phase
	for i=1,60 do
		sim:advance(1/240,run)
		local step=sim.handPose.phase-phase
		assert(step>.044 and step<.046,"stride held or skipped between ticks")
		phase=sim.handPose.phase
		if i==17 then tape:record(sim,0,0,1/240,sim:drainEvents()) end
	end
	local recorded=tape.frames[tape.tail].handling
	assert(recorded~=sim.handPose and recorded.phase<phase)
	S.close(phase-recorded.phase,43*.045)
	assert(sim:act("primary",aim(0,0)))
	local last=sim.handPose.lead
	for _=1,24 do
		sim:advance(1/240,run)
		local lead=sim.handPose.lead
		assert(last-lead<.12 and lead<=last+.003,"wrist popped on a running shot")
		last=lead
	end
	assert(last<.065)
	sim:advance(0,run)
	S.close(sim.handPose.lead,last)
end
assert(not Combat.new(S.level()).handling)
print("Continuous grip through running shots, slides and fractional strides verified at 20–240 Hz")
print("Seven handling profiles at 5–240 Hz, planted strides, instant aim, hold, slow replay and Fold verified")
