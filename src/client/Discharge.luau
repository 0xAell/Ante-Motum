-- Sensor motion and discarded energy cells run on the same clock as the
-- hands. Neither can change the player's aim or advance the encounter.
local Discharge = {}
Discharge.__index = Discharge
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB

-- Initial speed, decay, oscillation and lateral response. The short return
-- past neutral happens sooner on the faster frames.
local responses = {
	[0]={34,25,30,.50}, {29,33,43,.72}, {44,18,21,.53}, {39,24,30,.43}, {43,21,24,.32}, {43,13,12.7,.48}, {30,28,36,.39},
}

-- Let the energy left in the metal outlast the flash. A second shot
-- before the plate returns catches it open and postpones the closing tick.
local release = { [0]=.162, .114, .207, .154, .187, .263, .135 }

-- A slower second response takes the weight after the hand moves.
-- Radians per second of pitch, damping, return speed and sideways ratio.
local shoulders = {
	[0]={.92,22,24,.22}, {.68,31,36,.31}, {1.42,18,19,.13},
	{1.05,22,24,.35}, {1.32,20,23,.18}, {1.78,14,14,.21}, {.84,24,28,.16},
}

-- Analytic underdamped motion. Splitting a frame does not change either
-- displacement or speed. Keep both when a second pulse arrives mid-return.
local function step(x, velocity, decay, rate, dt)
	if dt==0 or (x==0 and velocity==0) then return x,velocity end
	local a=rate*dt
	local fade=math.exp(-decay*dt)
	local c,s=math.cos(a)*fade,math.sin(a)*fade/rate
	local offset=x*c+(velocity+decay*x)*s
	local speed=velocity*c-(decay*velocity+(rate*rate+decay*decay)*x)*s
	if math.abs(offset)+math.abs(speed)<.0002 then return 0,0 end
	return offset,speed
end

-- A release used to move the wrist by a fixed angle in one frame.
-- Join its current velocity to a point just before the spring's crest.
-- A four millisecond lead makes the first frame responsive without
-- advancing the eye or depending on the display rate.
local lead=1/240
local function join(x,v,target,speed,span)
	local delta=target-x
	return {x,v*span,3*delta-(2*v+speed)*span,(v+speed)*span-2*delta}
end

local function sample(curve,u,span)
	return curve[1]+u*(curve[2]+u*(curve[3]+u*curve[4])),
		(curve[2]+u*(2*curve[3]+u*3*curve[4]))/span
end

function Discharge:handPose()
	local rise=self.rise
	if not rise or self.age>=rise.duration then return self.offset,self.roll,self.velocity,self.spin end
	local span=rise.duration+lead
	local u=(self.age+lead)/span
	local x,v=sample(rise.pitch,u,span)
	local roll,spin=sample(rise.roll,u,span)
	return x,roll,v,spin
end

local function catch(self,dt,x,roll,v,spin)
	local top,speed=step(self.offset,self.velocity,self.decay,self.frequency,dt)
	local turn,rate=step(self.roll,self.spin,self.decay*.9,self.frequency*1.05,dt)
	-- Immutable, so the same rise can be sampled by a Retake.
	self.rise={duration=dt,pitch=join(x,v,top,speed,dt+lead),roll=join(roll,spin,turn,rate,dt+lead)}
end

local function cell(parent)
	local model=Instance.new("Model")
	model.Name="Spent light"
	local function make(size,color)
		local p=Instance.new("Part")
		p.Name="Cell"
		p.Size,p.Color,p.Shape=size,color,Enum.PartType.Cylinder
		p.Anchored,p.CanCollide,p.CanQuery,p.CanTouch,p.CastShadow=true,false,false,false,false
		p.Material=Enum.Material.SmoothPlastic
		p.Transparency=1
		p.Parent=model
		return p
	end
	local core=make(V(.115,.032,.032),rgb(86,86,86))
	local seal=make(V(.023,.039,.039),rgb(38,38,38))
	local cap=make(V(.012,.046,.046),rgb(127,127,127))
	local light=make(V(.019,.034,.034),rgb(219,219,219))
	light.Material=Enum.Material.Neon
	model.Parent=parent
	return {core=core,seal=seal,cap=cap,light=light,parts={core,seal,cap,light}}
end

local function hide(slot)
	if slot.time then
		for _,v in slot.parts do v.Transparency=1 end
		slot.time=nil
	end
end

function Discharge.new(parent)
	local self=setmetatable({slots={cell(parent),cell(parent),cell(parent)}},Discharge)
	self:reset()
	return self
end

function Discharge:reparent(parent)
	for _,slot in self.slots do slot.core.Parent.Parent=parent end
end

-- Release the moving plate only when its case goes below the screen.
-- The shoulder and any ejected cells keep moving across the handoff.
function Discharge:seat()
	self.handoff,self.rise=nil,nil
	self.offset,self.velocity,self.roll,self.spin=0,0,0,0
	self.heat,self.hue,self.age=0,nil,1
	self.frame,self.energy,self.settled,self.sweep=nil,0,false,0
	self.keys=nil
end

function Discharge:reset()
	self:seat()
	self.index,self.collect=0,0
	self.decay,self.frequency=25,30
	self.pitch,self.pitchSpeed,self.yaw,self.yawSpeed=0,0,0,0
	self.rate=shoulders[0]
	self.winding,self.zenith=0,nil
	for _,slot in self.slots do hide(slot) end
end

-- One returning flash and one chord for near-simultaneous hits,
-- including a whole Prism fan. The trailing light can outlast recoil.
function Discharge:collectCell()
	if self.collect>.72 then return false end
	self.collect=1
	return true
end

function Discharge:advance(dt)
	if self.collect>0 then self.collect=math.max(0,self.collect-dt/.32) end
	local previous=self.age
	self.age=math.min(1,self.age+dt)
	if self.keys then
		for i,t in self.keys do self.keys[i]=if t+dt<.21 then t+dt else nil end
	end
	self.settled=false
	if self.energy>0 then
		local delay=release[self.frame]
		self.settled=previous<delay and self.age>=delay
		local since=self.age-delay
		-- Drive the moving lights and the return with the same hand time.
		self.energy*=math.exp(-dt*3.15)
		self.sweep=math.clamp(since/.158,0,1)
		if self.age>=.79 then self.energy,self.sweep=0,0 end
	end
	if self.heat>0 then
		self.heat *= math.exp(-dt*31)
		if self.heat<.009 then self.heat=0 end
	end
	self.offset,self.velocity=step(self.offset,self.velocity,self.decay,self.frequency,dt)
	self.roll,self.spin=step(self.roll,self.spin,self.decay*.9,self.frequency*1.05,dt)
	local r=self.rate
	self.pitch,self.pitchSpeed=step(self.pitch,self.pitchSpeed,r[2],r[3],dt)
	self.yaw,self.yawSpeed=step(self.yaw,self.yawSpeed,r[2],r[3]*1.18,dt)
	for _,slot in self.slots do
		if slot.time then slot.time+=dt end
	end
end

-- The look direction for gameplay never passes through this transform.
-- Render both the room and the grip from the displaced eye and reproject
-- the aim reference once, including when playing back at quarter speed.
function Discharge:camera(focus,amount)
	amount=amount or 1
	local weight=(1-.46*focus)*amount
	return A(math.clamp(self.pitch,-.008,.044)*weight,self.yaw*weight,-self.yaw*.48*amount)
end

function Discharge:triptych()
	local x,roll,v,spin=self:handPose()
	self.age=0
	self.heat,self.hue=1,rgb(255,193,63)
	self.energy,self.settled,self.sweep=0,false,0
	self.decay,self.frequency=20,22
	self.offset,self.velocity,self.spin=.21,43,13
	catch(self,.026,x,roll,v,spin)
end

function Discharge:launch(event,style,hue)
	-- A long render step can include both the catch and a buffered shot.
	if self.handoff then self:seat() end
	local x,roll,v,spin=self:handPose()
	self.heat,self.hue,self.age=1,hue or style.glow,0
	self.frame,self.settled,self.sweep=event.frame or 0,false,0
	local load=if event.overprint then .86 elseif self.frame==5 then 1 elseif self.frame==1 then .29 else .55
	self.energy=math.min(1,self.energy+load)
	if event.beat then
		self.keys=self.keys or {}
		self.keys[event.beat]=0
	end
	local r=responses[self.frame]
	local force=if event.overprint then 54 elseif event.gun=="prism" then 50
		elseif event.gun=="bank" then 44 else r[1]
	if event.beat and not event.overprint then force+=3*(event.beat-1) end
	if event.zenith then force=if event.zenith%2==0 then 48 else 36 end
	local heavy=event.zenith or event.overprint or event.gun=="prism" or event.gun=="bank"
	self.decay,self.frequency=if heavy then 21 else r[2],if heavy then 26 else r[3]
	-- The pulse itself is visible in this frame, even on a slow display.
	local side=if event.id%2==0 then -.68 else 1
	self.offset=math.clamp(self.offset+.005*force,-.13,.83)
	self.velocity=force*.83+math.clamp(self.velocity,-7,2)*.42
	self.spin=side*r[4]*force+.18*self.spin
	local rise=if heavy then .024 elseif self.frame==5 then .039 elseif self.frame==2 then .028 else .019
	catch(self,rise,x,roll,v,spin)
	local mass=shoulders[event.frame or 0]
	self.rate=mass
	local impulse=mass[1]*(if event.overprint then 1.34 elseif event.zenith then .74 else 1)
	local drift=math.sin(event.id*2.31+.38)
	self.pitchSpeed=impulse+.18*self.pitchSpeed
	self.yawSpeed=drift*mass[4]*impulse+.23*self.yawSpeed

	self.index=self.index%#self.slots+1
	local slot=self.slots[self.index]
	hide(slot)
	slot.time,slot.origin=0,nil
	slot.light.Color=style.glow
	slot.port=style.port
	local j=(event.id*17%29)/29
	slot.drift=V(6.8+.9*j,1.65+j*1.39,.87+.5*j)
	slot.turn=(if j<.5 then 1 else -1)*(20+14*j)
end

-- Only a Retake plays backwards. Keep a small client-side ring keyed
-- by the source frame, with no references to instances in the samples.
-- These survive Last Hit, which may be reviewed before taking the offer.
local fields = {"rise","offset","velocity","roll","spin","heat","hue","age","frame","energy","sweep",
	"handoff","index","collect","decay","frequency","pitch","pitchSpeed","yaw","yawSpeed","rate"}

function Discharge:record(cache, frame)
	if not frame or cache.last==frame then return end
	cache.last=frame
	if self.energy==0 and self.offset==0 and self.pitch==0 and self.collect==0 and self.heat==0 then return end
	local index = (cache.index or 0)%120+1
	local sample = cache[index] or {}
	if sample.at then cache[sample.at]=nil end
	sample.at,cache.index,cache[index],cache[frame]=frame,index,sample,sample
	for _,field in fields do sample[field]=self[field] end
	sample.keys=if self.keys then table.clone(self.keys) else nil
	for i,slot in self.slots do
		local cell=sample[i]
		if slot.time then
			cell=cell or {}
			cell.origin,cell.drift,cell.turn=slot.origin,slot.drift,slot.turn
			cell.time,cell.color=slot.time,slot.light.Color
			sample[i]=cell
		elseif cell then cell.time=nil end
	end
end

function Discharge:reverse(cache,tape)
	self:reset()
	local frame=tape.frames[tape.slot]
	local sample=cache and cache[frame]
	if not sample then return end
	for _,field in fields do self[field]=sample[field] end
	if sample.keys then self.keys=table.clone(sample.keys) end
	for i,slot in self.slots do
		local cell=sample[i]
		if cell and cell.time then
			slot.origin,slot.drift,slot.turn=cell.origin,cell.drift,cell.turn
			slot.time,slot.light.Color=cell.time,cell.color
		end
	end
	-- Solve the actual return spring between recorded hand poses. Never
	-- integrate it backwards or launch the same shot a second time.
	self:advance(math.max(0,tape.time+tape.frames[tape.head].t-frame.t))
	self.settled=false
end

function Discharge:render(camera,grip,visible)
	for _,slot in self.slots do
		local t=slot.time
		if not t then continue end
		if not visible or not grip or t>=.165 then
			hide(slot)
			continue
		end
		if not slot.origin then
			slot.origin=camera:PointToObjectSpace(grip*slot.port)
		end
		-- A tiny light capsule crosses the outer edge of the screen.
		-- The projection is local to the recorded view, including on replay.
		local age=math.max(0,t-.008)
		local center=slot.origin+slot.drift*age-V(0,23*age*age,0)
		local cf=camera*C(center)*A(1.1+age*27,1.32-age*15,age*slot.turn)
		slot.core.CFrame=cf
		slot.seal.CFrame=cf*C(-.053,0,0)
		slot.cap.CFrame=cf*C(-.068,0,0)
		slot.light.CFrame=cf*C(.034,0,0)
		local fade=math.clamp((t-.126)/.039,0,1)
		for _,v in slot.parts do v.Transparency=fade end
	end
end

return Discharge
