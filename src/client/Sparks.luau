-- Each bright line spans a short exposure along a ballistic arc. Launch
-- sparks follow the hands. Contact sparks belong to the room, so they
-- remain inspectable in a frozen volley and in single-frame replay cuts.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum")
local Flight = require(shared:WaitForChild("Flight"))
local Sparks = {}
Sparks.__index = Sparks

local V, rgb = Vector3.new, Color3.fromRGB
local fall = V(0, -.5*Flight.gravity, 0)
local cream, copper, yellow = rgb(255,242,192), rgb(251,86,24), rgb(255,174,42)
local mint, ice, red = rgb(64,254,191), rgb(49,193,252), rgb(219,21,8)
local limit, reduced = 64, 24

local function make()
	local p = Instance.new("Part")
	p.Name, p.Material = "Streak", Enum.Material.Neon
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true,false,false,false,false
	return {part=p}
end

function Sparks.new(level, parent)
	local group = Instance.new("Folder")
	group.Name, group.Parent = "Sparks", parent
	return setmetatable({level=level,group=group,active={},contacts={},pool={},moving={},frames={},now=0,budget=limit}, Sparks)
end

local function release(self, index)
	local slot = table.remove(self.active,index)
	slot.part.Parent = nil
	table.insert(self.pool,slot)
end

function Sparks:reset()
	for i=#self.active,1,-1 do release(self,i) end
	table.clear(self.contacts)
	table.clear(self.frames)
	table.clear(self.moving)
	self.now = 0
end

function Sparks:destroy()
	self:reset()
	for _,slot in self.pool do slot.part:Destroy() end
	table.clear(self.pool)
	self.group:Destroy()
end

function Sparks:advance(elapsed, lean)
	self.now += elapsed
	self.budget = if lean then reduced else limit
	while #self.active > self.budget do release(self,1) end
end

local function add(self, origin, speed, birth, lifetime, width, shutter, tint, launch)
	local stop = Flight.contact(self.level,origin.X,origin.Y,origin.Z,speed.X,speed.Y,speed.Z,width*.5)
	local life = math.min(lifetime,stop)
	if life <= .006 then return end
	if #self.active >= self.budget then release(self,1) end
	local slot = table.remove(self.pool) or make()
	slot.origin,slot.velocity,slot.born = origin,speed,birth
	slot.life,slot.width,slot.shutter,slot.launch = life,width,shutter,launch
	slot.part.Color,slot.part.Parent = tint,self.group
	slot.drawn,slot.cut = nil,self.cut
	table.insert(self.active,slot)
end

local function basis(normal)
	local up = if math.abs(normal.Y) > .99 then Vector3.zAxis else Vector3.yAxis
	local x = normal:Cross(up).Unit
	return x,x:Cross(normal)
end

-- Leave the center of the glass open. The tips start at different radii,
-- and a slightly longer jet alternates between the two sides of the frame.
function Sparks:launch(event, origin, direction, tint)
	local x,y = basis(direction)
	local wide = event.gun=="prism" or event.gun=="noon" or event.overprint
	local n = if self.budget == reduced then 2 elseif wide then 6 else 4
	local rng = Random.new(4321 + event.id*179)
	for i=1,n do
		local sign = if i%2==0 then 1 else -1
		local angle = rng:NextNumber(-.15,.61) - .19*math.floor((i-1)*.5)
		local side = x*(sign*math.cos(angle))+y*math.sin(angle)
		local jet = (if i<=2 then 1.16 else .81) * (if wide then 1.26 else 1)
		local velocity = side*(jet*rng:NextNumber(5.2,9.5))+direction*rng:NextNumber(3,8)
		local glow = if i%3==0 then cream else tint
		add(self,origin+side*.16,velocity,self.now-.009,rng:NextNumber(.067,.11),
			rng:NextNumber(.009,.015),.016,glow,true)
	end
end

local reactions = {signal=true, catch=true, chime=true, kill=true, armor=true, shell=true, bank=true, clash=true, impact=true}
-- A new shatter in front of a recent break gets the full red body but
-- fewer accent particles. Use the incoming direction and room time so
-- playback and scrubbing give the same result from another camera.
local function overlaps(self,event)
	local kind=event.kind
	if kind~="kill" and kind~="glass" and kind~="clash" and kind~="shell" and kind~="armor" then return false end
	local p=V(event.x,event.y,event.z)
	local axis=if event.dx then V(event.dx,event.dy,event.dz) else Vector3.zero
	if axis.Magnitude>.001 then axis=axis.Unit end
	local nearby=false
	for i=#self.contacts,1,-1 do
		local prior=self.contacts[i]
		local age=event.time-prior.time
		if age<0 or age>.225 then
			table.remove(self.contacts,i)
		else
			local d=prior.point-p
			local depth=d:Dot(axis)
			if math.abs(depth)<13 and (d-axis*depth).Magnitude<3.6 then nearby=true end
		end
	end
	if #self.contacts>=12 then table.remove(self.contacts,1) end
	table.insert(self.contacts,{point=p,time=event.time})
	return nearby and (kind=="kill" or kind=="armor" or kind=="shell")
end

function Sparks:contact(event, time)
	local kind = event.kind
	local crowded=overlaps(self,event)
	if not reactions[kind] or event.melee or time-event.time>.29 then return crowded end
	if kind=="impact" and (event.surface~="room" or event.hostile) then return end
	local wall = kind=="impact" or kind=="bank"
	local normal = if wall then V(event.nx,event.ny,event.nz) else -V(event.dx,event.dy,event.dz)
	if normal.Magnitude<.5 then return end
	normal=normal.Unit
	local x,y = basis(normal)
	local center = V(event.x,event.y,event.z)+normal*(if wall then .038 else .046)
	local flash = kind=="signal" or event.critical or event.counter or event.curator or event.broken
	local tint = if kind=="catch" then mint elseif kind=="signal" or event.counter or kind=="bank" or kind=="chime" then yellow
		elseif event.line then mint elseif kind=="clash" or event.returned then ice
		elseif wall then copper else red
	local rng = Random.new(1171+(event.id or 0)*89+math.floor(event.time*120))
	local phase = rng:NextNumber(0,math.pi)
	local n = if kind=="impact" then 5 elseif flash then 17 elseif wall then 9 else 11
	if crowded then n=3 end
	if self.budget==reduced then n=math.ceil(n*.45) end
	for i=1,n do
		local a = phase + (i+rng:NextNumber(-.32,.32))*2*math.pi/n
		local radial = x*math.cos(a)+y*math.sin(a)
		-- Glancing contacts stay close to the struck face. A body or
		-- shell sends some of the spray through its far side.
		local depth = if wall then rng:NextNumber(.12,.56) else rng:NextNumber(-.68,.83)
		local velocity = (radial+normal*depth)*rng:NextNumber(7,if flash then 23 else 16)
		local width = rng:NextNumber(.017,.039)
		local start = rng:NextNumber(.007,.029)
		local color = if crowded then red elseif i%4==0 then cream elseif i%3==0 and not event.line then copper else tint
		add(self,center,velocity,event.time-start,rng:NextNumber(.121,.273),
			width,rng:NextNumber(.019,.042),color,false)
	end
	return crowded
end

-- A low fan runs across the ground from the shoulder. Keep the
-- original contact time on a seek, even when the next sample is late.
function Sparks:floor(center,dir,birth,time)
	if time-birth>.235 then return end
	local origin=V(center.X,.073,center.Z)
	local across=Vector3.yAxis:Cross(dir)
	local n=if self.budget==reduced then 4 else 10
	local rng=Random.new(1319+math.floor(birth*120))
	for i=1,n do
		local side=if i%2==0 then -1 else 1
		local speed=across*(side*rng:NextNumber(4.4,11))+dir*rng:NextNumber(-5,9)
		local lift=Vector3.yAxis*rng:NextNumber(1.2,3.7)
		local tint=if i%5==0 then cream elseif i%3==0 then copper else red
		add(self,origin,speed+lift,birth,rng:NextNumber(.132,.235),.034,.034,tint,false)
	end
end

local function point(slot, t)
	return slot.origin + (slot.velocity + fall*t)*t
end

function Sparks:render(time)
	local moving, frames = self.moving, self.frames
	table.clear(moving)
	table.clear(frames)
	for i=#self.active,1,-1 do
		local slot = self.active[i]
		local clock = if slot.launch then self.now else time
		if clock==slot.drawn then continue end
		local t = math.max(.002,clock-slot.born)
		if slot.cut and clock<slot.cut then
			release(self,i)
			continue
		end
		if t>=slot.life then
			if slot.cut then slot.part.Transparency=1 else release(self,i) end
			continue
		end
		slot.drawn=clock
		local u=t/slot.life
		local head=point(slot,t)
		local tail=point(slot,math.max(0,t-slot.shutter*(1-.82*u)))
		local path=head-tail
		local length=path.Magnitude
		if length<.001 then
			release(self,i)
			continue
		end
		local mid=(head+tail)*.5
		local up=if math.abs(path.Y)>.995*length then Vector3.zAxis else Vector3.yAxis
		local w=slot.width*(1-.58*u)
		local p=slot.part
		p.Size=V(w,w,length)
		p.Transparency=.036+.964*u*u
		table.insert(moving,p)
		table.insert(frames,CFrame.lookAt(mid,head,up))
	end
	if #moving>0 then workspace:BulkMoveTo(moving,frames,Enum.BulkMoveMode.FireCFrameChanged) end
end

return Sparks
