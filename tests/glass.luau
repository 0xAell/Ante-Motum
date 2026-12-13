-- The leading arm should break the pane, without bending a shot or
-- changing the player's speed. The crossing and the visible spring
-- both belong on the tape, including across a long impact hold.
local Combat=require("../src/shared/Combat")
local Replay=require("../src/shared/Replay")
local S=require("./support/Scenario")
local sample=require("./support/Frames")
local run={x=0,z=-1}
local still={x=0,z=0}
local slide={x=0,z=-1,low=true}
local ahead={x=0,y=0,z=-1}
local function start(blocked)
	local level=S.level()
	level.volley,level.item=true,sample(0,0)
	level.waves={{{x=30,z=31,gun="pistol"}}}
	level.panes={{x=0,z=-7.5,w=6,h=5,d=.08}}
	if blocked then level.walls={{x=0,z=-7,w=6,h=5,d=.2}} end
	return Combat.new(level)
end

local peak,contact
for _,hz in {20,30,60,120,144,240} do
	local s,tape=start(),Replay.new()
	local reference=start()
	reference.panes={}
	local breaks=0
	local function move(span,control)
		while span>1e-8 do
			local dt=math.min(span,1/hz)
			s:advance(dt,control)
			reference:advance(dt,control)
			local events=s:drainEvents()
			tape:record(s,0,0,dt,events)
			for _,e in events do
				if e.kind~="glass" then continue end
				breaks+=1
				S.close(e.z,-7.46)
				S.close(e.y,2.9)
				assert(e.crossing and e.dz<0 and s.z>-6.51)
				contact=contact or e.time
				S.close(e.time,contact)
			end
			span-=dt
		end
		S.close(s.worldTime,reference.worldTime)
		S.close(s.z,reference.z)
	end
	move(.49,run)
	assert(breaks==1 and s.handPose.brace>.76)
	peak=peak or s.handPose.brace
	S.close(s.handPose.brace,peak)
	assert(s:act("primary",ahead) and reference:act("primary",ahead))
	local ray=S.only(s.shots)
	assert(ray.dx==0 and ray.dy==0 and ray.dz==-1)
	move(.21,run)
	assert(s.handPose.brace<0 and breaks==1)
	move(.46,still)
	assert(s.handPose.brace==0)
	tape:begin()
	local pose
	while true do
		local frame,events,done=tape:sample(1/240)
		for _,e in events do if e.kind=="glass" then breaks-=1 end end
		if frame.handling.brace>.55 and not pose then
			assert(not frame.panes[1])
			pose=frame.handling.brace
			S.close(tape:sample(0).handling.brace,pose)
		end
		if done then break end
	end
	assert(breaks==0 and pose)
	tape:begin(.12)
	local _,events=tape:sample(0)
	assert(events[1].kind=="reset" and S.has(events[1].debris,"glass"))
	s:reset()
	assert(s.panes[1] and s.handling.brace==0)
end

do
	local s=start()
	S.run(s,.28,run)
	S.run(s,.4,slide)
	local crossed=false
	for _,e in s:drainEvents() do
		if e.kind=="glass" then
			assert(e.y<1.8 and e.crossing)
			crossed=true
		end
	end
	assert(crossed)
	s=start(true)
	S.run(s,1,run)
	assert(s.panes[1] and s.handPose.brace==0,"reached through solid cover")
	s=start()
	S.run(s,.49,{x=0,z=-1,aim={x=1,y=0,z=0}})
	assert(s.panes[1],"sidestep used forward reach")
	S.run(s,.1,run)
	assert(not s.panes[1])
	s=start()
	assert(s:act("primary",ahead))
	S.run(s,.45,{x=0,z=0,flow=true})
	assert(not s.panes[1] and s.handPose.brace==0)
	for _,e in s:drainEvents() do if e.kind=="glass" then assert(not e.crossing) end end
	s=start()
	S.run(s,.49,run)
	local t=s.worldTime
	for _=1,4 do s:advance(0,still,nil,nil,.2) end
	assert(s.handPose.brace==0 and t==s.worldTime)
end
print("Pane contact, cover, slide height, hand response, shot and replay verified at 20–240 Hz")
