local fixture=require("./support/Frames")
-- The lens and trigger follow the hand clock even when a shot stops
-- time. Check projected size rather than interpolating angles in degrees.
local Combat = require("../src/shared/Combat")
local Director = require("../src/shared/Director")
local Replay = require("../src/shared/Replay")
local S = require("./support/Scenario")
local still={x=0,z=0}
local ahead={x=0,y=0,z=-1}
local function lane(id, rank)
	local level=S.level()
	level.volley=true
	level.waves={{{x=-31,z=33,gun="pistol"}}}
	level.item=fixture(id,rank or 1)
	return level
end

local function driver(id)
	local run=Director.new({lane(id)},Combat,Replay)
	local function step(t,actions,turn,held)
		return run:step(t,0,0,0,turn or 0,0,false,actions or {},false,held,true)
	end
	step(0,{"start"})
	return run,step
end

local hzList={5,20,30,60,90,120,144,240}
local rise={[0]=24,14,26,18,22,18,20}
local fall={[0]=18,12,22,14,18,14,16}
local power={[0]=1.52,1.43,2.59,1.56,1.78,1.70,1.88}
for id=0,6 do
	for _,hz in hzList do
		local run,step=driver(if id==5 then 0 elseif id==6 then 25 else id)
		local sim=run.sim
		if id==5 then
			assert(sim:act("noon"))
			sim:advance(.2,still)
		end
		local prior=0
		local samples={}
		for i=1,math.ceil(hz*.25) do
			local before=Combat.magnification(sim)
			local previous=run.yaw
			step(1/hz,{},.003)
			S.close((run.yaw-previous)*before,.003)
			local u=math.min(1,i/hz*120/rise[id])
			S.close(sim.zoom,u)
			if prior<1 then assert(sim.zoom>prior) end
			prior=sim.zoom
			S.close(Combat.magnification(sim),1+(power[id]-1)*u*u*(3-2*u))
			if hz>=30 and u<1 then table.insert(samples,sim.zoom) end
		end
		assert(sim.zoom==1 and sim.worldTime==0)
		if #samples>0 then
			run.tape:begin()
			for _,wanted in samples do
				local sample=run.tape:sample(1/hz)
				S.close(sample.zoom,wanted)
			end
		end
		sim.aiming=false
		for i=1,math.ceil(hz*.2) do
			sim:advance(0,still,nil,nil,1/hz)
			S.close(sim.zoom,math.max(0,1-i/hz*120/fall[id]))
		end
		assert(sim.zoom==0 and sim.worldTime==0)
	end
end

-- Holding the button through both swaps blends the optical powers.
-- Switching early and changing direction cannot leave a stale scale.
do
	local sim=Combat.new(lane(2))
	sim.aiming=true
	sim:advance(.25,still)
	for _,target in {5,2} do
		local prev=Combat.magnification(sim)
		assert(sim:act("noon"))
		S.close(Combat.magnification(sim),prev)
		for i=1,20 do
			sim:advance(1/120,still)
			local now=Combat.magnification(sim)
			assert(math.abs(now-prev)<.07 and (now-prev)*(power[target]-prev)>=0)
			prev=now
		end
		S.close(prev,power[target])
	end
	sim.aiming=false
	sim:advance(10/120,still)
	local u=sim.zoom
	sim.aiming=true
	sim:advance(1/120,still)
	S.close(sim.zoom,u+1/26)
	assert(sim.worldTime==0)
end

-- Interrupted lifts keep the same deadlines and optics on every display.
-- A second interruption can arrive before the first turn has finished.
for _,id in {0,2,5} do
	local function runTurns(hz)
		local s=Combat.new(lane(if id==5 then 0 else id))
		if id==5 then
			assert(s:act("noon"))
			s:advance(.25,still)
		end
		local tape=Replay.new()
		tape:record(s,0,0,0,{})
		local result={}
		for i,length in {.08,.03,.02,.04,.031,.009,.23,.055,.025,.19} do
			s.aiming=i%2==1
			local left=length
			while left>1e-8 do
				local dt=math.min(left,1/hz)
				s:advance(0,still,nil,nil,dt)
				left-=dt
				local f=Combat.focus(s)
				assert(f>=0 and f<=1)
				S.close(Combat.magnification(s),1+(power[id]-1)*f)
				if i<=6 then
					assert(tape:record(s,0,0,dt,{}))
					table.insert(result,{f=f,t=tape.duration,zoom=s.zoom,last=left<1e-8})
				end
			end
		end
		assert(s.worldTime==0 and s.zoom==0 and not s.handFocus and not s.focusCurve)
		tape:begin()
		local prev=0
		local turns={}
		for _,point in result do
			local frame=tape:sample(point.t-prev)
			S.close(Combat.focus(frame),point.f)
			S.close(frame.zoom,point.zoom)
			if point.last then table.insert(turns,point.f) end
			prev=point.t
		end
		return turns
	end
	local base=runTurns(240)
	for _,hz in hzList do
		for i,f in runTurns(hz) do S.close(f,base[i]) end
	end
end
print("Quick focus reversals agree live and on tape at 5–240 Hz")

-- The field opens for the dial turn and is back on the sight at
-- the first possible shot, including the fastest Solar Reflux items.
for id=0,30 do
	for _,rank in {1,7} do
		local sim=Combat.new(lane(id,rank))
		sim.aiming=true
		sim:advance(.25,still)
		sim.ammo=1
		assert(sim:act("primary",ahead))
		local ticks=math.ceil(sim.refill*120)
		local lowest,prior=1,1
		for k=1,ticks do
			sim:advance(0,still,nil,ahead,1/120)
			if k/ticks<.6 then assert(sim.zoom<=prior) else assert(sim.zoom>=prior) end
			lowest=math.min(lowest,sim.zoom)
			prior=sim.zoom
		end
		assert(lowest==0 and sim.zoom==1 and sim.shotsFired==2 and sim.worldTime==0)
	end
end
print("All seven powers, sub-tick motion, swaps, replay and 62 empty returns verified")

-- The last 100 ms accepts one tap. Earlier taps expire. Switching
-- cancels the queued action, and the final aim is read at release.
for _,hz in hzList do
	for _,mode in {"early","single","hold","swap","switch","retry"} do
		local run,step=driver(0)
		local sim=run.sim
		sim.ammo=1
		step(.2,{"primary"})
		step(.2)
		step(if mode=="early" then .075 else 10/120)
		step(0,{"primary","primary"})
		assert(run.pending==(mode~="early"))
		if mode=="swap" then step(0,{"noon"})
		elseif mode=="switch" then step(0,{"grab"})
		elseif mode=="retry" then step(0,{"retry"}) end
		local saved=sim.shotsFired
		local dt=1/hz
		local count=0
		repeat
			local _,events=step(dt,{},.016,mode=="hold")
			for _,event in events do
				if event.kind=="fire" then
					count+=1
					S.close(event.dx,math.sin(run.yaw))
				end
			end
		until sim.ammo>0
		assert(not run.pending)
		local expected=if mode=="single" or mode=="hold" then 1 else 0
		assert(count==expected and sim.shotsFired==saved+expected)
		step(.2)
		assert(sim.shotsFired==saved+expected)
	end
end
print("Final recharge taps, early input, cancellation and single release verified at 5–240 Hz")

-- One fan through glass. The other two directions come from the same
-- projection as the moving sight and must hit the indicated figures.
for _,ticks in {0,6,12,18} do
	local u=ticks/18
	local gap=math.tan(.145-.093*u)*19
	for _,cover in {false,true} do
		local room=lane(3)
		room.waves={{{x=-gap,z=-19,gun="pistol",shell=true},{x=gap,z=-19,gun="pistol"}}}
		room.panes={{x=0,z=-3,w=7,h=5,d=.06}}
		if cover then room.walls={{x=gap*.6,z=-11,w=.4,h=6,d=.1}} end
		local sim=Combat.new(room)
		assert(sim:act("prism"))
		sim.aiming=true
		sim:advance(ticks/120,still)
		local pitch=if cover then 0 else -.031
		local aim={x=0,y=math.sin(pitch),z=-math.cos(pitch)}
		local rays={}
		for side=-1,1,2 do
			local ray={}
			sim:fanRay(aim,side,ray)
			local _,contact=sim:alignment(ray)
			assert(contact==(if not cover then "precision" elseif side<0 then "shell" else nil))
			rays[side]=ray
		end
		assert(sim.worldTime==0 and sim:act("primary",aim))
		for _,shot in sim.shots do
			local ray=rays[math.sign(shot.dx)] or aim
			S.close(shot.dx,ray.x)
			S.close(shot.dy,ray.y)
			S.close(shot.dz,ray.z)
		end
		S.run(sim,.25,{x=0,z=0,flow=true})
		assert(sim.shells==(if cover then 1 else 0) and sim.criticals==(if cover then 0 else 2) and sim.breaches==(if cover then 0 else 1))
	end
end
print("Both Vesper marks matched shell, precision, glass and cover through four focus positions")
