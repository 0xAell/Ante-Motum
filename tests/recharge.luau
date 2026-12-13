local sample=require("./support/Frames")
local Combat=require("../src/shared/Combat")
local Trace=require("../src/shared/Trace")
local Replay=require("../src/shared/Replay")
local S=require("./support/Scenario")
local still,flow={x=0,z=0},{x=0,z=0,flow=true}
local forward={x=0,y=0,z=-1}
local function make(frame,depth)
	local map=S.level()
	map.volley=true
	map.item=sample(frame,1)
	map.partner=sample(2-frame,1)
	map.waves={{{x=0,z=-depth,gun="pistol",halo=true},{x=11,z=-6,gun="pistol"}}}
	local s=Combat.new(map)
	s.ammo=1
	s:drainEvents()
	return s
end

local function crown(s,depth)
	local height=Trace.crownHeight(false)-s.eye
	local length=math.sqrt(height*height+depth*depth)
	return {x=0,y=height/length,z=-depth/length}
end

for _,id in {0,2} do
	-- At 240 Hz, even samples between two hand deadlines must move.
	local s=make(id,8)
	assert(s:act("primary",{x=1,y=0,z=0}))
	local length=s.refillLength
	for tick=1,math.floor(length*240)-2 do
		s:advance(0,still,nil,nil,1/240)
		S.close(Combat.rechargePose(s),1-tick/(240*length))
	end
	assert(s.ammo==0 and s.worldTime==0)
	s:advance(0,still,forward,nil,4/240)
	assert(s.shotsFired==2 and s.ammo==s.capacity-1 and Combat.rechargePose(s)==0)

	-- A near Crown reverses the reach. A distant one finishes the
	-- return. Both pay immediately, including during a held trigger.
	for _,d in {18,30} do
		local t=make(id,d)
		local tape=Replay.new()
		assert(t:act("primary",crown(t,d)))
		local function capture(dt)
			t:advance(dt,flow)
			tape:record(t,0,0,dt,t:drainEvents())
		end
		repeat capture(1/120) until t.ammo>0 or t.worldTime>.45
		assert(t.crowns==1 and t.ammo==1 and t.recall)
		local start=Combat.rechargePose(t)
		S.close(start,t.recall.from)
		local backwards=d==18
		assert(t.recall.target==(if backwards then 1 else 0))
		local initial=tape.frames[tape.tail].t
		capture(1/60)
		local finish=Combat.rechargePose(t)
		assert((finish>start)==backwards)
		local middle=.5*(initial+tape.frames[tape.tail].t)
		tape:begin()
		local pose=tape:sample(middle)
		S.close(pose.reload,.5*(start+finish))
		local again=tape:sample(0)
		S.close(again.reload,pose.reload)
		assert(t:act("primary",forward))
		assert(t.ammo==0 and t.shotsFired==2 and t.refill==t.refillLength)
		S.close(Combat.rechargePose(t),finish)
		local previousPose=finish
		local begin=tape.frames[tape.tail].t
		for _=1,48 do
			capture(1/240)
			local current=Combat.rechargePose(t)
			local delta=math.abs(current-previousPose)
			assert(math.min(delta,1-delta)<.042,"jump while spending a refund")
			previousPose=current
		end
		assert(not t.recall)
		S.close(previousPose,t.refill/t.refillLength)
		tape:begin()
		previousPose=tape:sample(begin).reload
		for _=1,96 do
			local now=tape:sample(1/480)
			local delta=math.abs(now.reload-previousPose)
			assert(math.min(delta,1-delta)<.03,"replay crossed the entire cell")
			previousPose=now.reload
		end

		-- A switch during that same feedback frame carries the exact
		-- departing pose but the incoming frame starts clean.
		local other=make(id,d)
		assert(other:act("primary",crown(other,d)))
		repeat other:advance(1/120,flow) until other.ammo>0
		assert(other.recall)
		local amount=Combat.rechargePose(other)
		assert(other:act("switch"))
		assert(not other.recall and Combat.rechargePose(other)==0)
		S.close(other.exchange.reload,amount)
		local previous=other.exchange
		S.run(other,.4,still,120)
		S.close(previous.reload,amount)
	end
end
print("Cell motion between deadlines, both refund paths, immediate follow-up, swaps and replay verified")
