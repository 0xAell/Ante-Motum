local shared = game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum")
local Flight = require(shared:WaitForChild("Flight"))
local Glass = require(script.Parent:WaitForChild("Glass"))

local Fragments = {}
Fragments.__index = Fragments
local V = Vector3.new
local down = V(0, -Flight.gravity, 0)
local cap = 320
local up=Vector3.yAxis

local function wedge()
	local part = Instance.new("WedgePart")
	part.Name = "Splinter"
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CastShadow, part.CanCollide, part.CanQuery, part.CanTouch = false, false, false, false
	return part
end

function Fragments.new(level, folder, audio, sparks)
	return setmetatable({
		level = level, folder = folder, audio = audio, sparks = sparks, lastSound = -1,
		active = {}, spare = {}, moving = {}, frames = {}, count = 0, limit = cap,
		skins = {}, surfaces = 0,
	}, Fragments)
end

-- During the first fraction of a break a section can still be intact.
-- Reuse the actual surface until its planes part. On low memory the same
-- planes trace the pose directly. At most two figures' worth of extra
-- surfaces are visible, and no new mesh data is allocated.
local function retain(self, f, node)
	if not node.refs then
		node.refs = 0
		local source = node.source
		if source and self.surfaces < 32 and self.limit == cap then
			local key = source.Name
			local pool = self.skins[key]
			if not pool then
				pool = {}
				self.skins[key] = pool
			end
			local skin = table.remove(pool) or source:Clone()
			skin.Name = "Held " .. key
			skin.CFrame = node.origin * node.pivot
			skin.Parent = self.folder
			node.surface, node.pool = skin, pool
			self.surfaces += 1
		end
		node.source = nil
	end
	node.refs += 1
	f.node, f.relative = node, node.origin:ToObjectSpace(f.origin)
	f.start = node.delay
	-- Relative age controls both the mesh handoff and the analytic flight.
	if node.surface then f.part.Transparency = 1 end
end

local function detach(self, f)
	local node = f.node
	if not node then return end
	f.node, f.relative = nil, nil
	node.refs -= 1
	if node.refs == 0 and node.surface then
		local skin = node.surface
		self.surfaces -= 1
		node.surface = nil
		skin.Parent = nil
		if #node.pool < 2 then table.insert(node.pool, skin) else skin:Destroy() end
	end
end

local function release(self, i)
	local last = #self.active
	local f = self.active[i]
	detach(self, f)
	if f.seam then f.part.Material = Enum.Material.SmoothPlastic end
	self.active[i] = self.active[last]
	self.active[last] = nil
	f.part.Parent = nil
	table.insert(self.spare, f.part)
	if f.edge then
		f.edge.Parent = nil
		f.edge.Material = Enum.Material.SmoothPlastic
		table.insert(self.spare, f.edge)
	end
	if f.mate then
		f.mate.Parent = nil
		table.insert(self.spare, f.mate)
	end
end

function Fragments:reset()
	for i = #self.active, 1, -1 do release(self, i) end
	table.clear(self.moving)
	table.clear(self.frames)
	self.lastSound, self.cut = -1, nil
end

function Fragments:destroy()
	self:reset()
	for _, part in self.spare do part:Destroy() end
	for _, pool in self.skins do
		for _, part in pool do part:Destroy() end
	end
end

-- Spread the cost of the first break over the opening frames.
function Fragments:warm()
	for _ = 1, math.min(8, 148 - self.count) do
		table.insert(self.spare, wedge())
		self.count += 1
	end
end

-- In a single flight three figures and two windows can break in a
-- quarter second. Reuse dust and small transparent shards first. Large
-- red planes survive across impacts without increasing the part budget.
local function priority(born, size, opacity, fixed)
	if fixed then return born end
	local area = size.Y * size.Z
	if opacity > 0.4 then return born + 0.07 + math.min(0.5, area * 0.25) end
	return born + 0.08 + math.min(0.68, area * 2.65) + math.min(0.16, size.X * 0.52)
end

local function acquire(self, cf, size, color, opacity, joining)
	while self.count - #self.spare >= self.limit do
		local oldest, first = 0, math.huge
		for i, f in self.active do
			if f ~= joining and f.priority < first then
				oldest, first = i, f.priority
			end
		end
		release(self, oldest)
	end
	local part = table.remove(self.spare)
	if not part then
		part = wedge()
		self.count += 1
	end
	part.CFrame, part.Size = cf, size
	part.Color, part.Transparency = color, opacity
	part.Parent = self.folder
	return part
end

local function arc(self, f)
	local p, v = f.origin.Position, f.velocity
	local dt, x, y, z = Flight.contact(self.level, p.X, p.Y, p.Z, v.X, v.Y, v.Z, f.radius)
	f.contact, f.normal = dt, V(x, y, z)
	if f.ruby then
		f.deck = if y>0 then math.max(0,p.Y+(v.Y-.5*Flight.gravity*dt)*dt-f.radius) else 0
	end
end

function Fragments:add(cf, size, color, velocity, spin, life, opacity, fixed, node, response)
	local speed = spin.Magnitude
	local f = {
		part = acquire(self, cf, size, color, opacity or 0),
		origin = cf, velocity = velocity, opacity = opacity or 0,
		speed = speed, axis = if speed > 0 then spin.Unit else Vector3.yAxis,
		radius = math.min(0.14, size.X * 0.5), born = self.born,
		life = life, start = 0, bounces = 0, fixed = fixed, cut = self.cut,
		priority = priority(self.born, size, opacity or 0, fixed),
		response = response,
	}
	if node then retain(self, f, node)
	elseif not fixed and not response then arc(self, f) end
	table.insert(self.active, f)
	return f
end

-- A triangular face often needs two Roblox wedges. Use one transform
-- and one flight for the pair so the diagonal never opens in midair.
function Fragments:join(f, cf, size, color)
	f.mate = acquire(self, cf, size, color, f.opacity, f)
	f.priority = math.max(f.priority, priority(f.born, size, f.opacity, f.fixed))
	if f.node and f.node.surface then f.mate.Transparency = 1 end
	f.offset = f.origin:ToObjectSpace(cf)
end

-- The two halves from Art.triangle share an altitude. Measure the
-- complete triangle before starting its flight. A spin about the first
-- wedge's center used to make long faces orbit their smaller half.
local function cast(self,f)
	local size = f.part.Size
	local h, w, depth = size.Y, size.Z, size.X*.5
	local run = w + (if f.mate then f.mate.Size.Z else 0)
	local center = V(0,-h/6,(run-w*.5)/3)
	local a = V(0,-h*.5,-w*.5)-center
	local b = a+V(0,h,w)
	local c = a+V(0,0,run)
	local mass = math.clamp(h*run*depth*14,0,1)
	local cf = f.origin*CFrame.new(center)
	local spin = cf:VectorToWorldSpace(f.axis*f.speed)
	f.velocity, spin = f.response:scatter(cf.Position,f.node,f.velocity,spin,mass)
	f.speed=spin.Magnitude
	if f.speed>.0001 then f.axis=cf:VectorToObjectSpace(spin.Unit) end
	f.ruby={
		a=a,b=b,c=c,depth=depth,first=CFrame.new(-center),tint=f.part.Color,
		radius=math.max(a.Magnitude,b.Magnitude,c.Magnitude)+depth,
	}
	f.response,f.origin=nil,cf
	if f.node then
		f.relative=f.node.origin:ToObjectSpace(cf)
	else
		arc(self,f)
	end
end

local ceiling=V(-.43,.8,.415).Unit
local rim=Color3.fromRGB(255,88,59)
local shadow=Color3.fromRGB(99,0,20)

-- Let the leading tip find the floor or benchtop as a face rolls
-- onto its broad side. Both wedges share the same contact and light.
local function ruby(f,cf,age)
	local face=f.ruby
	local floor=f.deck or 0
	if cf.Position.Y<floor+face.radius then
		local axis=cf:VectorToObjectSpace(up)
		local low=math.min(axis:Dot(face.a),axis:Dot(face.b),axis:Dot(face.c))-math.abs(axis.X)*face.depth
		local raise=floor-cf.Position.Y-low
		if raise>0 then cf+=up*raise end
	end
	-- A small warm reflection travels across a turning face. Sample
	-- the ceiling in world space so a held moment stays completely still.
	local light=math.abs(ceiling:Dot(cf.RightVector))
	local turn=math.clamp((age-face.release)/.077,0,1)
	local shine=math.round((light^10*.41-(1-light)^2*.42)*turn*48)
	local heat=if f.hot then math.clamp(1-(age-(f.glowAt or 0)-.03)/.135,0,1) else 0
	if face.shine~=shine or face.heat~=heat then
		local tint=face.tint:Lerp(if shine>0 then rim else shadow,math.abs(shine)/48)
		if heat>0 then tint=tint:Lerp(f.hot,heat) end
		f.part.Color=tint
		if f.mate then f.mate.Color=tint end
		face.shine,face.heat=shine,heat
	end
	return cf*face.first
end

-- A pane uses the same hard budget as red debris. Keeping the bevel
-- and both half faces together prevents isolated lines after eviction.
function Fragments:facet(sheet, pieces, pivot, velocity, spin, life, tint)
	local a,b=pieces[1],pieces[2]
	local f=self:add(pivot,a.size,tint,velocity,pivot:VectorToObjectSpace(spin),life,.79)
	local line=sheet.line
	f.sheet,f.start=sheet,sheet.delay
	sheet.first=pivot:ToObjectSpace(a.cf)
	sheet.radius=math.max(sheet.a.Magnitude,sheet.b.Magnitude,sheet.c.Magnitude)
	if b then
		f.mate=acquire(self,b.cf,b.size,tint,.79,f)
		f.offset=a.cf:ToObjectSpace(b.cf)
	end
	-- Under pressure, favor high contrast edges. Let clear faces go
	-- before they can displace the red silhouettes behind them.
	local area=(sheet.a-sheet.b):Cross(sheet.c-sheet.b).Magnitude*.5
	f.priority=f.born+.04+math.min(.16,area*.11)+.51*math.abs(sheet.tone*2-1)^5
	line.localFrame=pivot:ToObjectSpace(line.frame)
	f.edge=acquire(self,line.frame,V(.03,.03,line.length),tint,1,f)
	f.edge.Material=Enum.Material.Neon
end

function Fragments:seam(node, offset, size, lead, color)
	-- Reuse the wedge pool and the already solved frame. A seam has no
	-- flight of its own and must stay visible even over an intact skin.
	local guide = {pose=node.pose, origin=node.origin, name=node.name, delay=node.delay}
	local f = self:add(node.origin*offset, size, color, Vector3.zero, Vector3.zero, node.delay, 0, false, guide)
	f.seam = math.min(lead, node.delay)
	f.part.Material = Enum.Material.Neon
end

local function sample(f, t)
	local shift = (f.velocity + down * (0.5 * t)) * t
	return (f.origin + shift) * CFrame.fromAxisAngle(f.axis, f.speed * t)
end

local function bounce(self, f, age)
	local frame = sample(f, f.contact)
	local v, n = f.velocity + down * f.contact, f.normal
	local speed = -v:Dot(n)
	f.start += f.contact
	if n.Y > 0 and f.bounces == 0 and speed > 6 and age > 0.07 and speed > self.loudest then
		self.loudest, self.point = speed, frame.Position
	end
	if n.Y > 0 and (speed < 3 or f.bounces >= 1) then
		local side = frame.UpVector * V(1, 0, 1)
		if side.Magnitude < 0.01 then side = Vector3.xAxis end
		-- The broad face settles flat, with thickness along the normal.
		local height = f.part.Size.X * 0.5 - f.radius
		local right = if frame.RightVector:Dot(n) < 0 then -n else n
		if f.sheet or f.ruby then
			f.floor=frame.Position.Y-f.radius
			-- Rotate through the shortest arc when the tip catches.
			local face=frame.RightVector
			local axis=face:Cross(right)
			local tilt=if axis.Magnitude<.00001 then CFrame.identity
				else CFrame.fromAxisAngle(axis.Unit,math.atan2(axis.Magnitude,face:Dot(right)))
			f.flat=tilt*frame.Rotation+frame.Position
			if f.ruby then f.deck=f.floor end
		else
			f.flat = CFrame.fromMatrix(frame.Position + n * height, right, side.Unit)
		end
		f.origin, f.contact = frame, math.huge
		return
	end
	f.bounces += 1
	f.origin = frame + n * 0.002
	f.velocity = (v + n * speed) * 0.62 + n * (speed * 0.32)
	-- A piece trapped in a narrow gap should still fall to the floor.
	if f.bounces >= 5 then f.velocity = Vector3.yAxis * f.velocity.Y end
	f.speed *= 0.53
	arc(self, f)
end

local function stage(self, part, cf)
	table.insert(self.moving, part)
	table.insert(self.frames, cf)
end

-- During a Retake remember just the contacts crossed by a shard. This
-- is allocated only on the backwards pass, never per live frame.
local function remember(f)
	f.before = {start=f.start, origin=f.origin, velocity=f.velocity, speed=f.speed, deck=f.deck, before=f.before}
end

local function reverse(f, age)
	while f.before and age < f.start do
		local a = f.before
		f.origin, f.velocity, f.start, f.speed = a.origin, a.velocity, a.start, a.speed
		f.deck = a.deck
		f.flat, f.floor, f.before = nil, nil, a.before
		f.contact, f.fixed = math.huge, false
	end
	if f.flat or f.bounces>0 then f.fixed = false end
end

-- Keep a released skin until the pieces meet again. A late fragment
-- can be invisible at the start and re-enter its flight as we scrub.
local function visible(f, shown)
	local alpha = if shown then f.opacity else 1
	f.part.Transparency = alpha
	if f.mate then f.mate.Transparency = alpha end
	if f.edge and not shown then f.edge.Transparency = 1 end
end

local function held(self, f, age, time)
	local node = f.node
	if age < node.delay then
		if f.cut then
			if node.surface then node.surface.Parent = self.folder end
			visible(f, not node.surface)
		end
		if f.seam then
			f.part.Transparency = math.clamp((node.delay-age)/f.seam*2.8-1.86,.06,1)
		end
		if node.surface then
			if node.drawn ~= time then
				local cf = node.pose:sample(age)[node.name]
				stage(self, node.surface, cf * node.pivot)
				node.drawn = time
			end
		else
			local cf = node.pose:sample(age)[node.name] * f.relative
			if f.ruby then
				cf*=f.ruby.first
				if f.cut and f.ruby.shine then
					f.ruby.shine=nil
					f.part.Color=f.ruby.tint
					if f.mate then f.mate.Color=f.ruby.tint end
				end
			end
			stage(self, f.part, cf)
			if f.mate then stage(self, f.mate, cf * f.offset) end
		end
		return true
	end
	if f.launched then return false end
	local origin, speed = node.pose:launch(node, f.relative)
	if node.name=="Chest" and not node.released then
		node.released=true
		local fall=node.pose.fall
		local point=node.finish.Position
		if fall and self.sparks and not f.cut then
			self.sparks:floor(point,fall.dir,f.born+node.delay,time)
		end
		-- Several falls can land on a single frame. Use the heavier
		-- contact for the one audible accent.
		if not self.split or (fall and not self.grounded) then
			self.split,self.grounded=point,fall~=nil
		end
	end
	if origin.Position.Y<f.radius then
		origin+=Vector3.yAxis*(f.radius-origin.Position.Y)
	end
	f.origin, f.velocity = origin, f.velocity + speed * .77
	f.part.Transparency = f.opacity
	if f.mate then f.mate.Transparency = f.opacity end
	if f.cut then
		f.launched = true
		if node.surface then node.surface.Parent = nil end
	else
		detach(self, f)
	end
	arc(self, f)
	return false
end

-- Stationary glass still catches a different strip of light when the
-- viewer moves. The pose and sound of every piece stay untouched.
function Fragments:relight(time,eye)
	for _,f in self.active do
		if f.sheet and f.sheet.heldPivot then
			Glass.draw(f,f.sheet.heldPivot,math.max(0,time-f.born),eye)
		end
	end
end

function Fragments:render(time, silent, eye)
	table.clear(self.moving)
	table.clear(self.frames)
	self.loudest, self.split, self.grounded = 0, nil, false
	for i = #self.active, 1, -1 do
		local f = self.active[i]
		local age = math.max(0, time - f.born)
		if f.cut then
			if time < f.cut then
				release(self, i)
				continue
			end
			if age >= f.life then
				if f.node and f.node.surface then f.node.surface.Parent = nil end
				visible(f, false)
				continue
			end
			if not f.sheet then visible(f, true) end
			reverse(f, age)
		elseif age >= f.life then
			release(self, i)
			continue
		end
		-- Spread the work over the release times. Most of the figure
		-- is still intact on the first (and busiest) frame of a hit.
		if f.response and (not f.node or age>=f.node.delay) then
			cast(self,f)
			f.ruby.release=f.start
		end
		if f.node and held(self, f, age, time) then continue end
		-- Both halves of a hot edge cool together, even after a replay seek.
		if f.hot and not f.ruby then
			local t = math.clamp((age - (f.glowAt or 0) - 0.03) / 0.135, 0, 1)
			f.part.Color = f.hot:Lerp(f.tint, t)
			if f.mate then f.mate.Color = f.part.Color end
			if t == 1 and not f.cut then f.hot = nil end
		end
		if not f.fixed or f.sheet then
			local resting=f.fixed
			while age >= f.start + f.contact do
				if f.cut then remember(f) end
				bounce(self, f, age)
			end
			local elapsed = age - f.start
			local cf
			if elapsed < 0 then
				cf = f.origin
			elseif f.flat then
				local t = math.min(1, elapsed / (if f.sheet then .119 else .068))
				cf = f.origin:Lerp(f.flat, t * (2 - t))
				f.fixed = t >= 1
			else
				cf = sample(f, elapsed)
			end
			if f.ruby then
				cf=ruby(f,cf,age)
			elseif f.sheet then
				local cue=f.sheet.cue
				if not cue.heard and age>=cue.time then
					cue.heard=true
					if not silent then self.audio:spill(cue.point) end
				end
				local edge
				f.sheet.heldPivot=cf
				cf,edge=Glass.draw(f,cf,age,eye)
				if resting then continue end
				stage(self,f.edge,edge)
			end
			stage(self, f.part, cf)
			if f.mate then stage(self, f.mate, cf * f.offset) end
		end
		if not f.sheet and age > f.life * 0.72 then
			local fade = f.opacity + (1 - f.opacity) * (age / f.life - 0.72) / 0.28
			f.part.Transparency = fade
			if f.mate then f.mate.Transparency = fade end
		end
	end
	if #self.moving > 0 then
		workspace:BulkMoveTo(self.moving, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	if self.split and not silent then self.audio:separate(self.split,self.grounded) end
	if not silent and self.loudest > 0 and time - self.lastSound > 0.095 then
		self.lastSound = time
		self.audio:land(self.point, self.loudest)
	end
end

return Fragments
