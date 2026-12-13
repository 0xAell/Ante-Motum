--!strict
-- The sight housing follows a turn. The direction used for shots never
-- passes through this filter. Angular motion is sampled on the hand clock,
-- while travel is counted only when a foot actually covers ground.
local Handling = {}

-- Damping and angular frequency (per second), travel in studs, bank in
-- radians, and the reach of the stock when the player changes direction.
local feel = {
	[0]={24,21,.063,.066,1.00},  -- Origin
	{32,26,.048,.057,.77},       -- Spindle
	{18,16,.084,.053,1.19},      -- Meridian
	{25,25,.059,.087,.93},       -- Vesper
	{20,17,.078,.078,1.12},      -- Eclipse
	{29,32,.053,.107,.68},       -- Noon
	{26,20,.061,.061,.94},       -- Cadence
}

local function newPose()
	local function stride()
		return {phase=0,gait=0,roll=0,side=0,brake=0,lift=0,brace=0}
	end
	local function joint()
		return {before=0,now=0,speed=0}
	end
	return {before=stride(),current=stride(),visible={}::{[string]:number},
		lead=joint(),cruise=joint(),slide=joint()}
end

function Handling.new(yaw:number)
	return {
		pose=newPose(), yaw=yaw, pitch=0, sine=math.sin(yaw), cosine=math.cos(yaw),
		horizontal=0, vertical=0, dx=0, dy=0, age=1, mass=1,
		turn=0, tilt=0, bank=0, side=0, brake=0, forward=0, slip=0,
		gait=0, phase=0, slide=0, cruise=0, lead=0, lift=0, roll=0,
		brace=0, pressure=0,
	}
end
type State = typeof(Handling.new(0))
type Direction = {x:number, y:number, z:number}

-- Exact solution for a constant rate of turn over one input sample.
-- Retain velocity on reversal. Limiting the result after integration lets
-- a short, fast flick have the same weight on a high refresh display.
local function follow(x:number, v:number, target:number, a:number, w:number,
	c:number, s:number): (number,number)
	local gap=x-target
	local offset=target+c*gap+s*(v+a*gap)
	local velocity=c*v-s*(a*v+(a*a+w*w)*gap)
	if target==0 and math.abs(offset)+.04*math.abs(velocity)<.0005 then return 0,0 end
	return offset,velocity
end

function Handling.look(h:State, dt:number, dir:Direction?, frame:number)
	local r=feel[frame]
	h.mass=r[5]
	if dt<=0 then return end
	local yaw,pitch=h.yaw,h.pitch
	if dir then
		local horizontal=math.sqrt(dir.x*dir.x+dir.z*dir.z)
		if horizontal>.000001 then
			yaw=math.atan2(dir.x,-dir.z)
			pitch=math.atan2(dir.y,horizontal)
			h.sine,h.cosine=dir.x/horizontal,-dir.z/horizontal
		end
	end
	local turn=(yaw-h.yaw+math.pi)%(2*math.pi)-math.pi
	local tilt=pitch-h.pitch
	h.yaw,h.pitch=yaw,pitch
	if turn==0 and tilt==0 and h.horizontal==0 and h.vertical==0 and h.dx==0 and h.dy==0 then return end
	local a,w=r[1],r[2]
	local decay=math.exp(-a*dt)
	local c,s=decay*math.cos(w*dt),decay*math.sin(w*dt)/w
	h.horizontal,h.dx=follow(h.horizontal,h.dx,turn/dt,a,w,c,s)
	h.vertical,h.dy=follow(h.vertical,h.dy,tilt/dt,a,w,c,s)
	local u=math.tanh(.235*h.horizontal)
	h.turn,h.tilt,h.bank=r[3]*u,r[3]*.78*math.tanh(.245*h.vertical),r[4]*u
end

-- One update per 120 Hz movement tick, after collisions. The shoulder
-- changes speed before the stock catches up. Their separation gives the
-- small forward dip when braking and reverses when starting a new stride.
local function ease(x:number, goal:number, amount:number): number
	local y=x+(goal-x)*amount
	return if math.abs(y-goal)<.00005 then goal else y
end
local pace=1-math.exp(-14/120)
local rising=1-math.exp(-17/120)
local lean=1-math.exp(-13/120)
local slideRate=1-math.exp(-21/120)
local relax=1-math.exp(-7.8/120)
local raise=1-math.exp(-27/120)
local drift=1-math.exp(-11/120)
local catch=1-math.exp(-26/120)

-- A trigger press brings the wrist on line before the elbow has
-- returned from its swing. This also applies between two movement ticks.
function Handling.fire(h:State)
	h.age=0
	h.lead=h.cruise*.15
end

function Handling.move(h:State, vx:number, vz:number, speed:number, slide:number, airborne:boolean, height:number, ready:boolean)
	local stride=if airborne or slide>0 then 0 else math.min(1,speed/15)
	local forward=(vx*h.sine-vz*h.cosine)/15
	local side=(vx*h.cosine+vz*h.sine)/15
	-- One full left/right stride in about 0.58 s at speed. At low
	-- speed the same distance still covers the same part of a step.
	h.phase+=stride*(10.8/120)
	h.gait=ease(h.gait,stride,pace)
	h.slide=ease(h.slide,slide,slideRate)
	h.lift=ease(h.lift,if airborne then math.clamp(height/1.2,0,1) else 0,rising)
	h.roll=ease(h.roll,side*(.014+h.lift*.02)+h.slide*.052,lean)
	h.forward=ease(h.forward,forward,drift)
	h.slip=ease(h.slip,side,drift)
	h.side=ease(h.side,(1.45*side-.68*h.slip)*h.mass,catch)
	h.brake=ease(h.brake,(h.forward-forward)*h.mass,catch)
	local goal=if ready and h.age>.32 then math.clamp((forward-.4)/.6,0,1)*stride else 0
	h.cruise=ease(h.cruise,goal,if goal>h.cruise then relax else raise)
	h.lead=h.cruise*math.min(1,.15+3*h.age)
end

-- Input owns the aim and the firing deadline. Only the visible arms
-- have weight. Advance this spring on the 120 Hz hand clock, retaining
-- velocity on a reversal and the two poses around a render sample.
-- The stride still counts actual distance, including during a time stop.
local tick=1/120
local rate=79
local decay=math.exp(-rate*tick)
local function followGrip(joint:{before:number,now:number,speed:number},target:number)
	local gap=joint.now-target
	joint.before=joint.now
	if gap==0 and joint.speed==0 then return end
	local impulse=joint.speed+rate*gap
	local offset=(gap+impulse*tick)*decay
	local speed=(joint.speed-rate*impulse*tick)*decay
	if math.abs(offset)+math.abs(speed)*tick<.00003 then offset,speed=0,0 end
	joint.now,joint.speed=target+offset,speed
end

-- Side, gait and braking already ease towards their targets in move().
-- The extra weight belongs only to the longer sweeps across the screen.
local function copyStride(dst,h)
	dst.phase,dst.gait,dst.roll=h.phase,h.gait,h.roll
	dst.side,dst.brake,dst.lift=h.side,h.brake,h.lift
	dst.brace=h.brace
end

-- Absorb a pane with both wrists. Add momentum, never a position
-- change. Repeated contacts in one tick share a single pulse.
function Handling.brace(h:State,speed:number)
	local strength=math.clamp(speed/15,.29,1)
	h.pressure=math.max(h.pressure,47*strength*(1-math.min(1,h.brace)))
end

local pad,frequency=15,18
local envelope=math.exp(-pad*tick)
local c,s=envelope*math.cos(frequency*tick),envelope*math.sin(frequency*tick)/frequency
function Handling.stepPose(h:State)
	local p=h.pose
	if h.pressure~=0 or h.brace~=0 then
		h.brace,h.pressure=follow(h.brace,h.pressure,0,pad,frequency,c,s)
	end
	copyStride(p.before,p.current)
	copyStride(p.current,h)
	followGrip(p.lead,h.lead)
	followGrip(p.cruise,h.cruise)
	followGrip(p.slide,h.slide)
end

local function mix(a:number,b:number,t:number):number
	return a+(b-a)*t
end

-- This buffer belongs to the live hands. Handling.capture copies its
-- values, so seeking never has to warm a spring or share a live pose.
function Handling.sample(h:State,fraction:number)
	local p=h.pose
	local a,b,out=p.before,p.current,p.visible
	local t=math.clamp(fraction,0,1)
	out.turn,out.tilt,out.bank=h.turn,h.tilt,h.bank
	out.phase=mix(a.phase,b.phase,t)
	out.gait=mix(a.gait,b.gait,t)
	out.roll=mix(a.roll,b.roll,t)
	out.side=mix(a.side,b.side,t)
	out.brake=mix(a.brake,b.brake,t)
	out.lift=mix(a.lift,b.lift,t)
	out.brace=mix(a.brace,b.brace,t)
	out.lead=mix(p.lead.before,p.lead.now,t)
	out.cruise=mix(p.cruise.before,p.cruise.now,t)
	out.slide=mix(p.slide.before,p.slide.now,t)
	return out
end

function Handling.fold(h:State)
	h.side,h.brake,h.forward,h.slip=0,0,0,0
	h.slide,h.gait,h.cruise,h.lead,h.lift,h.roll=0,0,0,0,0,0
	h.brace,h.pressure=0,0
	h.pose=newPose()
	copyStride(h.pose.before,h)
	copyStride(h.pose.current,h)
	return Handling.sample(h,0)
end

-- A tape stores only the visible pose. Never share mutable spring state
-- with an older frame or integrate again at quarter playback speed.
local fields={"turn","tilt","bank","side","brake","gait","phase","slide","cruise","lead","lift","roll","brace"}
-- Use visible movement to keep a short follow-through on the tape
-- even when room time has stopped. Tiny idle changes need no new frame.
function Handling.moving(h:{[string]:number}, pose:{[string]:number}): boolean
	return math.abs(h.turn-pose.turn)>.0006 or math.abs(h.tilt-pose.tilt)>.0006
		or (h.turn==0 and pose.turn~=0) or (h.tilt==0 and pose.tilt~=0)
		or math.abs(h.side-pose.side)>.012 or math.abs(h.brake-pose.brake)>.012
		or math.abs(h.slide-pose.slide)>.004 or math.abs(h.gait-pose.gait)>.012
		or math.abs(h.lift-pose.lift)>.012 or math.abs(h.cruise-pose.cruise)>.003
		or math.abs(h.lead-pose.lead)>.002 or (h.lead==0 and pose.lead~=0)
		or (h.cruise==0 and pose.cruise~=0)
		or math.abs(h.brace-pose.brace)>.004 or (h.brace==0 and pose.brace~=0)
end

function Handling.capture(h:State)
	return {
		turn=h.turn, tilt=h.tilt, bank=h.bank, side=h.side, brake=h.brake, gait=h.gait,
		phase=h.phase, slide=h.slide, cruise=h.cruise, lead=h.lead, lift=h.lift,
		roll=h.roll, brace=h.brace,
	}
end
function Handling.blend(first:{[string]:number},last:{[string]:number},t:number)
	local pose={}
	for _,key in fields do
		local a=first[key]
		pose[key]=a+(last[key]-a)*t
	end
	return pose
end

return Handling
