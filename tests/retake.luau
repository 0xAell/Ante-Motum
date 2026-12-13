local Combat = require("../src/shared/Combat")
local Director = require("../src/shared/Director")
local Levels = require("../src/shared/Levels")
local Replay = require("../src/shared/Replay")
local Night = require("../src/shared/NightShift")
local Vault = require("../src/shared/Vault")
local S = require("./support/Scenario")

local function room(index, hz, mode)
	local run = Director.new(Levels,Combat,Replay,Night,845)
	run:attachVault(Vault.new(run.seed))
	local dt = 1/hz
	local function step(action, flow, low, yaw, pitch, focus)
		return run:step(dt,dt,0,0,yaw or 0,-(pitch or 0),flow,if action then {action} else {},low,false,focus)
	end
	if mode=="night" then
		step("night")
		assert(run.mode=="concourse")
		step("retry")
	else
		if mode=="classic" then step("style") end
		for _=2,index do step("right") end
		step("start")
	end
	return run,step
end

local function lose(run,step,hz)
	for _=1,5*hz do
		step(nil,true)
		if run.mode=="dead" then return end
	end
	error("did not reach contact")
end

local function rewind(run,step)
	local before = run.sim.worldTime
	local mark = assert(run.retake).target
	local frame,events = step("fold")
	assert(run.mode=="rewind" and #events==1 and events[1].reverse)
	local prev = frame.worldTime
	for _=1,250 do
		if run.mode~="rewind" then break end
		frame,events = step(nil,true)
		assert(frame.worldTime<=prev+1e-6 and frame.worldTime>=mark.frame.worldTime-1e-6)
		if run.mode=="rewind" then assert(#events==0,"replayed an event backwards") end
		prev=frame.worldTime
	end
	assert(run.mode=="play" and run.waiting and run.rescued and not run.retake)
	assert(frame==run.sim and frame.phase=="play" and frame.worldTime<before)
	assert(#events==1 and events[1].kind=="reset" and events[1].resume)
	assert(run.tape.tail==mark.slot and not run.pending and not run.history)
	assert(frame.clock==0 and frame.renderTime==mark.frame.worldTime)
	return frame
end

-- The original incoming round should still be in flight. Stay on the
-- held input, look around and focus, then choose a different outcome.
for _,hz in {5,20,30,60,120,144,240} do
	local run,step=room(3,hz)
	lose(run,step,hz)
	local shot=run.sim.fatal.id
	local sim=rewind(run,step)
	local pos,time=sim.shots[shot].z,sim.worldTime
	for _=1,hz do step(nil,true,false,.22/hz,0,true) end
	assert(sim.zoom==1 and run.yaw>0 and sim.worldTime==time and sim.shots[shot].z==pos)
	assert(run.waiting and sim.shotsFired==0 and not sim.sustained)
	step()
	for _=1,hz do
		step(nil,true,true)
		if sim.closeCalls==1 then break end
	end
	assert(not run.waiting and sim.phase=="play" and sim.closeCalls==1 and sim.counterReady)
	run.tape:begin()
	local count=0
	while true do
		local _,events,done=run.tape:sample(.05)
		for _,e in events do
			assert(e.kind~="dead" and not e.resume and not e.reverse)
			if e.kind=="dodge" then
				count+=1
				assert(e.id==shot)
			end
		end
		if done then break end
	end
	assert(count==1)
end

-- Watch the whole loss, including the forced turn, before taking the
-- offer. A second hit sticks. Retry is available even during the cut.
do
	local run,step=room(2,60)
	lose(run,step,60)
	local target=run.retake.target
	step("watch")
	assert(run.review)
	for _=1,400 do
		if run.mode=="dead" then break end
		step()
	end
	assert(run.mode=="dead" and run.retake.target==target)
	local sim=rewind(run,step)
	assert(sim.item==run.level.item and sim.partner.item==run.level.partner)
	assert(sim.handPose==sim.handling.pose.visible and run.yaw==target.frame.yaw)
	step()
	lose(run,step,60)
	assert(not run.retake and run.attempts==1)
	step("fold")
	assert(run.mode=="dead")
	step("retry")
	lose(run,step,60)
	step("retake")
	assert(run.mode=="rewind")
	step("retry")
	assert(run.mode=="play" and run.attempts==3 and not run.waiting and not run.rescued)
	assert(run.sim.worldTime==0 and run.tape.duration==0)
	run,step=room(3,60,"classic")
	lose(run,step,60)
	assert(not run.retake and not run.history)
end

-- Spend the available Fold, rewind a precision finish and explicitly
-- restore the running chain. Playing the shot again can only pay once.
do
	local run,step=room(1,60,"night")
	local shift=run.shift
	local vault=run.vault:pack()
	local yaw=math.atan2(12,3)
	local pitch=math.atan2(.34,math.sqrt(153))
	step("fold",false,false,yaw,pitch)
	assert(run.sim.anchor)
	for _=1,75 do step(nil,true) end
	step("primary")
	lose(run,step,60)
	assert(shift.points==175 and run.sim.kills==1 and shift.losses==1)
	local sim=rewind(run,step)
	assert(sim.shotsFired==0 and sim.kills==0 and sim.ammo==sim.capacity and sim.criticals==0)
	assert(shift.points==0 and shift.last==nil and shift.chainTime==-10 and shift.multiplier==1 and shift.high==1)
	assert(shift.losses==1 and shift.lastGain==0 and sim.folds==0 and not sim.anchor and shift.score==0)
	step("primary")
	lose(run,step,60)
	assert(shift.points==175 and shift.losses==2 and sim.kills==1 and not run.retake)
	assert(run.vault:pack()==vault)
	step("retry")
	assert(shift.points==0 and run.sim.folds==1 and not run.sim.sealed)
	-- Spend the only Fold normally before the loss.
	step("fold")
	for _=1,16 do run:step(1/60,1/60,1,0,0,0,false,{}) end
	step("fold")
	assert(run.sim.folds==0 and not run.sim.anchor)
	lose(run,step,60)
	assert(not run.retake)
end

-- A saved fan has its own mutable state. All three rays in the fork
-- still settle the same group, even after the old future has resolved.
do
	local run,step=room(4,60)
	step("grab")
	for _=1,12 do step() end
	step("primary")
	for _=1,3 do step() end
	local point=run.history[run.history.index]
	local copy=point.sim
	local group=copy.precision.waiting[1]
	assert(group and group.left==3)
	for _,shot in copy.shots do assert(shot.group==group) end
	assert(copy.nodes==run.sim.nodes and copy.item==run.sim.item)
	assert(copy.handling~=run.sim.handling and copy.precision~=run.sim.precision)
	for _=1,16 do step(nil,true) end
	assert(group.left==3 and not group.hit and run.sim.kills==2 and copy.kills==0)
	S.run(copy,.28,{x=0,z=0,flow=true})
	assert(copy.kills==2 and copy.precision.streak==1 and copy.corona)
end

-- A spin during a planning pause must not play back at hundreds of
-- degrees per frame, or steal all the reverse motion from the room.
do
	local run,step=room(3,60)
	for _=1,84 do step(nil,true) end
	for _=1,125 do step(nil,false,false,math.pi/30) end
	lose(run,step,60)
	local frame=step("retake")
	assert(run.retake.bias)
	local ticks=0
	while run.mode=="rewind" do
		local pose=step()
		local turn=(pose.yaw or run.yaw)-frame.yaw
		assert(math.abs((turn+math.pi)%(2*math.pi)-math.pi)<.13)
		if frame.worldTime-pose.worldTime>.0001 then ticks+=1 end
		frame=pose
	end
	assert(ticks>=25 and run.waiting)
end

-- A clean exit after a Retake pays once. The surviving film must have
-- exactly one finish per figure and no trace of the erased outcome.
do
	local pilot=require("./support/Pilot")
	local run,step=room(3,60)
	lose(run,step,60)
	rewind(run,step)
	for frame=1,1500 do
		local x,z,yaw,actions,held=pilot(run,frame,60,0)
		local a,b=math.sin(yaw),math.cos(yaw)
		run:step(1/60,1/60,x*b+z*a,-x*a+z*b,yaw-run.yaw,0,false,actions,false,held)
		if run.mode~="play" then break end
	end
	assert(run.mode=="clear" and run.sim.paid and run.vault.clears==1)
	local saved=run.vault:pack()
	local seen,expected={},0
	for _,wave in run.level.waves do expected+=#wave end
	for _,frame in run.tape.frames do
		for _,e in frame.events do
			assert(e.kind~="dead")
			if e.kind=="kill" then
				assert(not seen[e.id])
				seen[e.id]=true
				expected-=1
			end
		end
	end
	assert(expected==0)
	for _=1,28 do step() end
	assert(run.mode=="replay" and run.tape.feature)
	step("skip")
	step("highlight")
	assert(run.feature)
	step("skip")
	assert(run.mode=="results" and run.vault.clears==1 and run.vault:pack()==saved)
end

-- Truncation must work across the tail of a full circular tape. A
-- subsequent recording must not skip a surviving frame at the head.
do
	local run,step=room(1,60)
	for _=1,2635 do step(nil,false,false,.12) end
	lose(run,step,60)
	local tape=run.tape
	assert(tape.head~=1 and run.retake.target.slot>tape.tail)
	local head=tape.frames[tape.head]
	rewind(run,step)
	assert(tape.frames[tape.head]==head)
	step(nil,false,false,.18)
	assert(tape.frames[tape.head]==head and tape.frames[tape.tail].t>head.t)
	tape:begin()
	for _,mark in tape.marks do assert(mark.kind~="dead") end
end

print("Retake | same shot, free look, dodge, single use, score, shared fan, full tape and Classic verified")
