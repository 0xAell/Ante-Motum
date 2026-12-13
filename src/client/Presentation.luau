local Room = require(script.Parent:WaitForChild("Room"))
local Sentinel = require(script.Parent:WaitForChild("Sentinel"))
local Shell = require(script.Parent:WaitForChild("EmitterShell"))
local Discharge = require(script.Parent:WaitForChild("Discharge"))
local Inspection = require(script.Parent:WaitForChild("Inspection"))
local Shoulder = require(script.Parent:WaitForChild("Shoulder"))
local Foreground = require(script.Parent:WaitForChild("Foreground"))
local Carapace = require(script.Parent:WaitForChild("Carapace"))
local Cantor = require(script.Parent:WaitForChild("Cantor"))
local Sunburst = require(script.Parent:WaitForChild("Sunburst"))
local Art = require(script.Parent:WaitForChild("Art"))
local Audio = require(script.Parent:WaitForChild("Audio"))
local Fragments = require(script.Parent:WaitForChild("Fragments"))
local Glass = require(script.Parent:WaitForChild("Glass"))
local Slipstream = require(script.Parent:WaitForChild("Slipstream"))
local Reflections = require(script.Parent:WaitForChild("Reflections"))
local Interception = require(script.Parent:WaitForChild("Interception"))
local Gate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum"):WaitForChild("Gate"))
local GateLight = require(script.Parent:WaitForChild("GateLight"))
local Flash = require(script.Parent:WaitForChild("Flash"))
local Sparks = require(script.Parent:WaitForChild("Sparks"))
local BreakPose = require(script.Parent:WaitForChild("BreakPose"))
local Angle = require(script.Parent:WaitForChild("Angle"))
local Hud = require(script.Parent:WaitForChild("Hud"))

local halfView = math.tan(math.rad(76/2))
local Presentation = {}
Presentation.__index = Presentation

local ink = Color3.fromRGB(22, 23, 22)
local vermilion = Color3.fromRGB(253, 20, 9)
local scarlet = Color3.fromRGB(255, 53, 29)
local ivory = Color3.fromRGB(255, 237, 197)
local ice = Color3.fromRGB(112, 224, 255)
local mint = Color3.fromRGB(80, 255, 201)
local violet = Color3.fromRGB(171, 87, 255)
local lilac = Color3.fromRGB(237, 184, 255)
local azur = Color3.fromRGB(64,224,255)
local teal = Color3.fromRGB(7, 143, 128)
local amber = Color3.fromRGB(255, 171, 54)
local glass = {
	Color3.fromRGB(147, 9, 19), Color3.fromRGB(204, 21, 30),
	Color3.fromRGB(237, 44, 36), Color3.fromRGB(255, 82, 57),
}
local stone = { Color3.fromRGB(79, 81, 79), Color3.fromRGB(173, 171, 164), ivory }

local function part(parent, class, name, color, size)
	local object = Instance.new(class)
	object.Name = name
	object.Color = color
	object.Material = Enum.Material.SmoothPlastic
	object.Size = size
	object.Anchored = true
	object.CanCollide = false
	object.CanQuery = false
	object.CanTouch = false
	object.CastShadow = false
	object.Parent = parent
	return object
end

local function look(position, dir)
	local up = if math.abs(dir.Y) > 0.995 then Vector3.zAxis else Vector3.yAxis
	return CFrame.lookAt(position, position + dir, up)
end

local function randomVector(rng, spread)
	return Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * spread
end

-- Keep dismantled figures and fragments out of Workspace. The next wave, retry
-- or replay can reattach them without rebuilding hundreds of instances at once.
local function formFor(gun)
	return if gun == "prism" then "prism" elseif gun == "fists" then "runner" else "sidearm"
end

local function takeRig(self, gun)
	local form = formFor(gun)
	local rig = table.remove(self.rigs[form]) or Art.enemy(self.folder, gun)
	rig.model.Parent = self.folder
	return { rig = rig, form = form }
end

local function releaseRig(self, actor)
	actor.rig.model.Parent = nil
	table.insert(self.rigs[actor.form], actor.rig)
end

local function releaseShot(self, shot)
	if shot.threads then
		local set=shot.threads
		shot.threads=nil
		set.root.Parent=nil
		if #self.threadPool<3 then table.insert(self.threadPool,set) else set.root:Destroy() end
	end
	if shot.closeUp then
		shot.parts[1].Color,shot.parts[1].Material=ivory,Enum.Material.Neon
		shot.parts[2].Color=ivory
		shot.closeUp=nil
	end
	local pool = self.roundPool[shot.hostile]
	if #pool >= 24 then
		shot.folder:Destroy()
		return
	end
	shot.folder.Parent = nil
	table.insert(pool, shot)
end

local function clearRigs(self)
	for _, actor in self.actors do actor.rig:destroy() end
	table.clear(self.actors)
	for _, pool in self.rigs do
		for _, rig in pool do rig:destroy() end
		table.clear(pool)
	end
end

local function removeActors(self)
	for _, actor in pairs(self.actors) do releaseRig(self, actor) end
	for _, shot in pairs(self.shots) do releaseShot(self, shot) end
	for _, gun in pairs(self.drops) do gun:Destroy() end
	table.clear(self.actors)
	table.clear(self.shots)
	table.clear(self.drops)
	table.clear(self.launches)
end

-- Impact and launch flashes share a strict budget even during a
-- multi-hit replay. Only the first facet of each burst emits light.
local function retireFlare(self, flare)
	flare.part.Parent = nil
	flare.mount,flare.jet=nil,nil
	table.insert(if flare.light then self.litPool else self.flatPool, flare)
end

local function obtainFlare(self, lit)
	if #self.flares >= 96 then return nil end
	if self.steady or (lit and self.lean and self.lightCount-#self.litPool >= 2) then lit=false end
	local pool = if lit then self.litPool else self.flatPool
	local flare = table.remove(pool)
	if flare then return flare end
	if lit and self.lightCount >= 6 then return obtainFlare(self, false) end
	if self.flareCount >= 96 then return nil end
	local face = part(nil, "WedgePart", "Flare", ivory, Vector3.one)
	face.Material = Enum.Material.Neon
	self.flareCount += 1
	flare = {part = face}
	if lit then
		self.lightCount += 1
		flare.light = Instance.new("PointLight")
		flare.light.Parent = face
	end
	return flare
end

local function reset(self,keepAngle)
	if keepAngle then
		-- Adjacent frames share the cast and loose props. Let syncScene
		-- reconcile their IDs rather than rebuilding the entire floor.
		for _,actor in self.actors do actor.preview=true end
		for id,shot in self.shots do
			releaseShot(self,shot)
			self.shots[id]=nil
		end
		table.clear(self.launches)
	else
		removeActors(self)
	end
	self.debris:reset()
	if self.cantor then table.clear(self.cantor.opening) end
	self.sparks:reset()
	self.interception:reset()
	self.sunburst:update(nil,0,false)
	self.world.resetShadows()
	for _, flare in self.flares do retireFlare(self, flare) end
	self.fx:ClearAllChildren()
	table.clear(self.flares)
	table.clear(self.releases)
	table.clear(self.wakes)
	self.audio:reset()
	if self.discharge then self.discharge:reset() end
	self.kick, self.kickVelocity, self.twist = 0, 0, 0
	self.reaction, self.coolHit, self.connected = 0, false, false
	self.lineCount, self.lineAge = 0, 0
	self.punch, self.grab, self.hit, self.flash, self.stop = 0, 0, 0, 0, 0
	self.time = -1
	if not keepAngle then self.angle, self.taking = nil, nil end
	self.handFrame = nil
	self.walk = 0
	self.breathTime,self.breathWeight,self.sinceRelease=0,0,1
	self.fold = 0
	self.gait = 0
	self.slide = 0
	self.lift, self.landing, self.weight = 0, 1, 0
	self.inspection,self.inspectRequested=nil,nil
	self.muzzleLocal, self.grip = nil, nil
	self.zooming,self.aligned=false,false
	self.offHand, self.roll, self.lagX, self.lagY = false, 0, 0, 0
	self.lastYaw, self.lastPitch, self.stride = nil, nil, 0
	self.pickup = nil
	self.rng = Random.new(407)
end

function Presentation.new(level, guiParent, enqueue, comfort)
	local folder = Instance.new("Folder")
	folder.Name = "AnteMotumScene"
	folder.Parent = workspace
	local fx = Instance.new("Folder")
	fx.Name = "Fragments"
	fx.Parent = folder
	local self = setmetatable({
		folder = folder, fx = fx, level = level, world = Room.build(level, folder), hands = Art.hands(folder, if level.volley then (if level.item then level.item.frame else 0) else nil),
		hud = Hud.new(level, guiParent, enqueue), audio = Audio.new(folder,comfort), rng = Random.new(407),
		actors = {}, shots = {}, drops = {}, flares = {}, wakes = {}, launches = {},
		detailed = Sentinel.ready, decorated = Sentinel.decorated,
		rigs = {sidearm = {}, prism = {}, runner = {}},
		releases = {}, litPool = {}, flatPool = {}, flareCount = 0, lightCount = 0,
		roundPool = {[true] = {}, [false] = {}}, threadPool = {},
	}, Presentation)
	if level.volley then
		self.gateLight = GateLight.new(folder,level)
		self.discharge = Discharge.new(folder)
		self.foreground = Foreground.new(level,guiParent,folder)
	end
	self.sparks = Sparks.new(level,folder)
	self.interception = Interception.new(level,folder)
	self.slipstream = Slipstream.new(folder)
	self.reflections = Reflections.new(folder,level)
	self.debris = Fragments.new(level, fx, self.audio, self.sparks)
	self.sunburst = Sunburst.new(folder)
	if level.cantor then self.cantor = Cantor.new(folder) end
	self.audio.skyline = level.scene == "skyline"
	self.audio.express = level.scene == "express"
	reset(self)
	return self
end

function Presentation:simulationDelta(dt)
	local held = math.min(self.stop, dt)
	self.stop -= held
	return dt - held
end

local function shard(self, position, velocity, size, color, life, rotation)
	if not rotation then
		local angle = randomVector(self.rng, math.pi)
		rotation = CFrame.Angles(angle.X, angle.Y, angle.Z)
	end
	self.debris:add(CFrame.new(position) * rotation, size, color, velocity, randomVector(self.rng, 8), life)
end

local function impact(self, event, colors, amount)
	local origin = Vector3.new(event.x, event.y, event.z)
	local back = -Vector3.new(event.dx or 0, event.dy or 0, event.dz or 0)
	for _ = 1, amount do
		local size = self.rng:NextNumber(0.09, 0.24)
		local v = randomVector(self.rng, 4.5) + back * 2.8 + Vector3.new(0, 2.5, 0)
		shard(self, origin, v, Vector3.new(size * 0.6, size, size * 1.5),
			colors[self.rng:NextInteger(1, #colors)], self.rng:NextNumber(0.36, 0.70))
	end
end

-- The wake stops at each contact and never extends back to the eye.
-- Hold it on the room clock so a frozen shot still shows its path.
local function wake(self, event, basis)
	if not event.wake or event.wake < 0.1 then return end
	if #self.wakes >= 12 then assert(table.remove(self.wakes, 1)).part:Destroy() end
	local item = part(self.fx, "Part", "Afterlight", teal, Vector3.one)
	table.insert(self.wakes, {part = item, born = event.time, basis = basis, span = event.wake})
end

local function expose(self, time)
	for i = #self.wakes, 1, -1 do
		local trail = self.wakes[i]
		local t = math.max(0, time - trail.born) / 0.38
		if (time < trail.born and self.reversing) or (t >= 1 and not self.reversing) then
			trail.part:Destroy()
			table.remove(self.wakes, i)
		else
			t = math.min(1,t)
			local span = trail.span * (1 - 0.58*t*t)
			local thickness = 0.018 + 0.034 * (1 - t)
			trail.part.Size = Vector3.new(thickness, thickness, span)
			trail.part.CFrame = trail.basis * CFrame.new(0, 0, span / 2)
			trail.part.Transparency = 0.22 + 0.78*t
		end
	end
end

-- The break travels out from the actual contact. Plates near it separate
-- first. The far side is still carried by the turning, folding figure.
local function shatter(self, event, crowded)
	local pose, debris = event.pose, self.debris
	local actor = self.actors[event.id]
	local borrowed = not actor or actor.form ~= formFor(pose.gun)
	if borrowed then actor = takeRig(self, pose.gun) end
	local rig = actor.rig
	rig:pose(pose.x, pose.z, pose.yaw, pose.stride, pose.windup, pose.stagger,
		pose.gun, pose.recoil, pose.aimPitch, pose.motion, true, pose.shuffle)
	local center = Vector3.new(event.x, event.y, event.z)
	local direction = Vector3.new(event.dx, event.dy, event.dz)
	local basis = look(center, direction)
	wake(self, event, basis)
	-- Local randomness makes a replay jump independent of earlier breaks.
	local rng = Random.new(3151 + event.id * 97)
	local power = if event.line then 1.38 elseif event.returned then 1.32 elseif event.melee then 1.13 else 1
	local response = BreakPose.new(self.level, rig.joints, event, power)
	local fade = if response.fall then response.fall.contact+.135 else .265/power
	self.world.shadow(event.id, response.start.FootL, response.start.FootR, event.time+fade,
		if response.fall then response else nil, event.time)
	local face = 0
	rig:fracture(function(cf, size, color, mate, otherSize, name)
		local point = if mate then cf.Position:Lerp(mate.Position, 0.5) else cf * Vector3.new(0,-size.Y/6,size.Z/6)
		local held = response:hold(name, point)
		local offset = point - center
		local distance = offset.Magnitude
		local charge = 1 / (1 + 0.78 * distance * distance)
		local radial = offset - direction * offset:Dot(direction)
		local side = radial / math.max(0.32, radial.Magnitude)
		local push = direction * (2 + 9 * charge) + side * (1.1 + 4.3 * charge)
		local velocity = push * power + randomVector(rng, 1.4 + charge * 4.6) + Vector3.yAxis * (1.4 + 3.4 * charge)
		local spin = randomVector(rng, 5 + charge * 12)
		debris.born = if held then event.time else event.time - .005 - charge * .012
		if held then velocity *= .66 end
		local fragment = debris:add(cf, size, color, velocity, spin, rng:NextNumber(1.45, 2.2), nil, false, held, response)
		if mate then debris:join(fragment, mate, otherSize, color) end
		face += 1
		if not crowded and ((not held and charge > .46 and face % 7 == 1) or (held and face % 19 == 1)) then
			fragment.glowAt = if held then held.delay else 0
			fragment.tint, fragment.hot = color, if event.line then mint elseif event.returned then ice else scarlet
		end
	end)
	if borrowed then releaseRig(self, actor) end
	debris.born = event.time
	if not crowded then response:seams(debris, if event.line then mint elseif event.returned then ice else ivory) end
	-- Throw red splinters across the impact plane before time arrests.
	debris.born = event.time - 0.033
	local phase = rng:NextNumber(0, math.pi)
	local count=if crowded then 6 elseif self.lean then 12 else 18
	for i = 1, count do
		local theta = phase + (i + rng:NextNumber(-0.31, 0.31)) * 2 * math.pi / count
		local tangent = basis.RightVector * math.cos(theta) + basis.UpVector * math.sin(theta)
		local heading = (tangent - direction * rng:NextNumber(-0.55, 0.85)).Unit
		local width = rng:NextNumber(0.023, 0.067)
		local length = rng:NextNumber(0.055, 0.238)
		local color = if i%7==0 then ivory elseif i%3==0 then scarlet else glass[1+i%4]
		local frame = look(center, heading) * CFrame.Angles(0, 0, theta)
		debris:add(frame, Vector3.new(width, width * 1.65, length), color,
			heading * rng:NextNumber(4.3, 14.8) * power, randomVector(rng, 9), rng:NextNumber(0.21, 0.45))
	end
end

-- Chip a dark impression into the hit plane. Keep its wedges in the same
-- bounded pool as flying debris so retries and replays clear both together.
local function chip(self, event, position)
	local normal = Vector3.new(event.nx, event.ny, event.nz)
	local incoming = Vector3.new(event.dx, event.dy, event.dz)
	local glance = incoming - normal * normal:Dot(incoming)
	local basis = look(position, normal)
	local across, up = basis.RightVector, basis.UpVector
	local rng = Random.new(983 + event.id * 53)
	local center = position + normal * 0.018
	local spin = rng:NextNumber(0, math.pi * 2)
	for i = 1, 4 do
		local angle = spin + i * math.pi / 2
		local tangent = across * math.cos(angle) + up * math.sin(angle)
		local side = normal:Cross(tangent)
		local width = rng:NextNumber(0.10, 0.16)
		local length = rng:NextNumber(0.13, 0.3) * (1 + 0.6 * glance:Dot(tangent))
		local cf = CFrame.fromMatrix(center + tangent * (length * 0.38) + normal * (i * 0.002), normal, side, -tangent)
		self.debris:add(cf, Vector3.new(0.015, width, length), if i == 3 then stone[1] else ink,
			Vector3.zero, Vector3.zero, 5, 0.08, true)
	end
	for i = 1, 9 do
		local theta = spin + i * math.pi * 2 / 9
		local tangent = across * math.cos(theta) + up * math.sin(theta)
		local velocity = normal * rng:NextNumber(2.4, 5.1) + tangent * rng:NextNumber(1.5, 6.1) + glance * 6
		local size = rng:NextNumber(0.04, 0.13)
		local color = if i % 3 == 0 then ivory else stone[rng:NextInteger(1, 2)]
		self.debris:add(look(center + velocity * 0.018, velocity.Unit), Vector3.new(size, size, size * 2.3),
			color, velocity, randomVector(rng, 8), rng:NextNumber(0.3, 0.65))
	end
end

local function breakGlass(self, event)
	Glass.breakAt(self.debris,self.level.panes[event.id],event)
end

local function newShot(self, hostile)
	local cached = table.remove(self.roundPool[hostile])
	if cached then
		cached.folder.Parent = self.folder
		return cached
	end
	local holder = Instance.new("Folder")
	holder.Name = if hostile then "IncomingRound" else "Round"
	holder.Parent = self.folder
	local parts, offsets, frames = {}, {}, {}
	local function piece(name, class, size, frame, color, glow)
		local item = part(holder, class, name, color, size)
		if glow then item.Material = Enum.Material.Neon end
		table.insert(parts, item)
		table.insert(offsets, frame)
		return item
	end
	-- A diamond silhouette and four differently lit facets keep a point
	-- legible even when the entire length of its trail is hidden behind it.
	local diamond = CFrame.Angles(0, 0, math.pi / 4)
	local hot = if hostile then scarlet else ivory
	local slender = (self.level.volley or self.level.carbon) and not hostile
	if slender then
		-- Needle and collar share the tip's projected width up close.
		piece("Core","Part",Vector3.new(.05,.05,.45),CFrame.new(0,0,.058)*diamond,ivory,true)
		piece("Edge","Part",Vector3.new(.066,.066,.23),CFrame.new(0,0,-.272)*diamond,hot,true)
	else
		if hostile then
			-- Dark facets behind the illuminated band give the shell
			-- a silhouette against the sky from both ends of its flight.
			piece("Core","Part",Vector3.new(.248,.248,.149),CFrame.new(0,0,-.071)*diamond,ink)
			piece("Rim","Part",Vector3.new(.295,.295,.015),CFrame.new(0,0,-.01)*diamond,ivory,true)
			piece("Bevel","Part",Vector3.new(.314,.314,.012),CFrame.new(0,0,.004)*diamond,ink)
			piece("Ember","Part",Vector3.new(.212,.212,.033),CFrame.new(0,0,.014)*diamond,glass[4],true)
			local function corner(i)
				local angle=math.pi*.5*i
				return Vector3.new(.167*math.sin(angle),.167*math.cos(angle),.029)
			end
			for i=1,4 do
				local shade=ink:Lerp(glass[1],if i%2==0 then .24 else .065)
				Art.triangle(corner(i),corner(i-1),Vector3.new(0,0,.364),function(size,cf)
					piece("Shell","WedgePart",size,cf,shade)
				end)
			end
		else
			piece("Core","Part",Vector3.new(.17,.17,.43),CFrame.new(0,0,.058)*diamond,ink)
		end
		local width = .203
		piece("Edge", "Part", Vector3.new(width, width, 0.052), CFrame.new(0, 0, -0.17) * diamond, hot, true)
		local apex = Vector3.new(0, 0, if hostile then -.393 else -.42)
		local function rim(i)
			local angle = math.pi * 0.5 * i
			local r=.14
			return Vector3.new(math.sin(angle) * r, math.cos(angle) * r, -.192)
		end
		for i = 1, 4 do
			local color = if hostile then glass[i] else stone[1 + i % 3]
			Art.triangle(rim(i-1), rim(i), apex, function(size, cf)
				piece("Point", "WedgePart", size, cf, color)
			end)
		end
	end
	local point = if hostile then .062 else .049
	local tip = piece("Tip", "Part", Vector3.new(point, point, if hostile then point else .075),
		CFrame.new(0, 0, -0.391) * diamond, if hostile then ivory else hot, true)
	if hostile then tip.Shape=Enum.PartType.Ball end
	local trail = part(holder, "Part", "Trace", if hostile then scarlet else ink, Vector3.new(0.105, 0.105, 1))
	trail.Transparency = if hostile then 0.18 else 0.40
	local tail = part(holder, "Part", "FineTrace", if hostile then scarlet else ink, Vector3.new(0.045, 0.045, 1))
	local thread = part(holder, "Part", "Thread", tail.Color, Vector3.new(0.024, 0.024, 1))
	if slender then
		trail.Material,tail.Material,thread.Material=Enum.Material.Neon,Enum.Material.Neon,Enum.Material.Neon
	end
	return { folder = holder, parts = parts, offsets = offsets, frames = frames, tip = tip, hostile = hostile, slender = slender,
		trail = trail, tail = tail, thread = thread }
end

local function streak(item, a, b, width, opacity)
	local span = a - b
	if span.Magnitude < 0.012 then
		item.Transparency = 1
		return
	end
	item.Size = Vector3.new(width, width, span.Magnitude)
	item.CFrame = look((a + b) * 0.5, span.Unit)
	item.Transparency = opacity
end

-- Two thin paths turn around countershots and paired Sunbursts. Phase comes from
-- distance travelled, so a pause or a replay seek cannot wind them up.
-- Pool the threads separately from ordinary rounds.
local function braid(self, shot, point, cf, distance, zenith, scale)
	local threads=shot.threads
	if not threads then
		threads=table.remove(self.threadPool) or {root=Instance.new("Folder")}
		threads.root.Name="Counter trail"
		threads.root.Parent=shot.folder
		shot.threads=threads
	end
	local segments=if self.lean then 7 else 12
	local reach=math.min(11,distance)
	for side=0,1 do
		local last=point(.16)
		for i=1,segments do
			local k=side*segments+i
			local beam=threads[k]
			if not beam then
				beam=part(threads.root,"Part","Filament",amber,Vector3.one)
				beam.Material=Enum.Material.Neon
				threads[k]=beam
			end
			beam.Color=if side==0 then amber elseif zenith then azur else mint
			local u=i/segments
			local d=reach*u
			local phase=d*1.06-distance*.29+side*math.pi
			local radius=.205*math.sin(math.pi*u)^.65*math.clamp((distance-d)/2,0,1)*scale
			local nextPoint=point(d)+(cf.RightVector*math.cos(phase)+cf.UpVector*math.sin(phase))*radius
			streak(beam,last,nextPoint,(.047-.031*u)*scale,.11+.51*u)
			last=nextPoint
		end
	end
	for i=2*segments+1,#threads do threads[i].Transparency=1 end
end

-- Sample the actual path from the hand into the sight line. The thin
-- end stops at the launch point, even on the first 120 Hz tick.
local function poseShot(self, shot, round, actual, eye, pixel)
	local dir = Vector3.new(round.dx, round.dy, round.dz)
	if round.banked or (self.reversing and round.ox) then
		shot.start, shot.offset = Vector3.new(round.ox, round.oy, round.oz), Vector3.zero
	end
	local distance = (actual - shot.start).Magnitude
	-- In a side view the two tips should touch before the shells open.
	-- Center the illustrated noses on the recorded separation at contact.
	if self.crossing then
		distance=math.max(0,distance-.276)
		shot.offset=Vector3.zero
	end
	local function point(behind)
		local d = math.max(0, distance - behind)
		local t = math.max(0, 1 - d / math.max(4.5,shot.offset.Magnitude * 1.72))
		return shot.start + dir * d + shot.offset * (t * t * (3 - 2 * t))
	end
	local cf = look(point(0), dir)
	for i, offset in shot.offsets do shot.frames[i] = cf * offset end
	workspace:BulkMoveTo(shot.parts, shot.frames, Enum.BulkMoveMode.FireCFrameChanged)
	if round.hostile then
		-- Draw the entire flight. For the first few studs the line
		-- follows the animated hand, then settles onto the recorded
		-- ray so it can be reconstructed even after the figure falls.
		shot.axis,shot.travel,shot.id,shot.evaded=cf,distance,round.id,round.evaded
		local near=point(.236)
		local blend=math.clamp((distance-1.65)/3.35,0,1)
		local origin=point(distance):Lerp(shot.start+dir*1.46,blend*blend*(3-2*blend))
		local length=math.max(.01,(origin-near).Magnitude)
		local shoulder=near:Lerp(origin,math.min(1,1.55/length))
		local waist=near:Lerp(origin,math.min(1,5.6/length))
		local tint=if round.evaded then amber else vermilion
		shot.trail.Color,shot.tail.Color,shot.thread.Color=tint,tint,tint
		local fade=if round.evaded then .26 else 0
		streak(shot.trail,near,shoulder,.108,.015+fade)
		streak(shot.tail,shoulder,waist,.071,.07+fade)
		streak(shot.thread,waist,origin,.047,.13+fade)
		return
	end
	-- A wide trail just off the lens used to look like a solid sheet.
	-- Preserve its actual path. Limit the diameter at the near end of
	-- each segment independently as the head gathers distance.
	local reach = if round.gun == "noon" then 12 elseif round.gun == "triptych" then 14 elseif round.overprint then 20 else 5.75
	-- A copy originates at the old eye position. Keep its tail off
	-- the lens when turning in place or crossing the stamped line.
	if round.carbon then
		local close=math.max(0,1.18-(shot.start-eye).Magnitude)
		reach=math.clamp(distance-close,.21,reach)
	end
	local a,b,c,d=point(.21),point(math.max(.21,reach*.33)),point(math.max(.21,reach*.68)),point(reach)
	local strong=round.carbon or round.overprint or round.gun=="triptych" or round.gun=="noon"
	local first,middle,endWidth=1,1,1
	if shot.slender and self.crossing then
		-- In the external replay, the outgoing thread is often
		-- exactly the colour of the wall. Keep a dark spine visible.
		shot.closeUp=true
		shot.parts[1].Size=Vector3.new(.102,.102,.45)
		shot.parts[1].Material,shot.parts[1].Color=Enum.Material.SmoothPlastic,ink
		shot.parts[2].Size=Vector3.new(.077,.077,.23)
		shot.parts[2].Color=if strong then mint else amber
		shot.tip.Size=Vector3.new(.047,.047,.075)
	elseif shot.slender then
		local pixels=if strong then 5.4 else 3.65
		local diameter=if strong then .138 else .095
		local scale=pixel*pixels/diameter
		local da,db,dc,dd=(a-eye).Magnitude,(b-eye).Magnitude,(c-eye).Magnitude,(d-eye).Magnitude
		first=math.clamp(math.min(da,db)*scale,.065,1)
		middle=math.clamp(math.min(db,dc)*scale,.065,1)
		endWidth=math.clamp(math.min(dc,dd)*scale,.065,1)
		local size=math.clamp(da*pixel*(pixels+1.5),.008,.063)
		shot.parts[1].Size=Vector3.new(size*.8,size*.8,.45)
		shot.parts[2].Size=Vector3.new(size,size,.23)
		shot.tip.Size=Vector3.new(size*.77,size*.77,.075)
	end
	local color = if round.carbon then teal elseif round.corona then violet elseif round.zenith then azur elseif round.gun == "triptych" then amber elseif round.overprint then teal elseif round.evaded or round.chorus then amber elseif round.gun == "bank" then amber
		elseif round.beat==3 then amber elseif round.frame then Shell.style(round.frame).glow
		elseif round.returned or round.gun == "pulse" then Color3.fromRGB(34, 164, 205) else ink
	shot.trail.Color, shot.tail.Color, shot.thread.Color = color, color, color
	if strong then
		if round.counter or (round.zenith and round.zenith%2==0) then braid(self,shot,point,cf,distance,round.zenith,math.sqrt(first)) end
		local light = if round.carbon then mint elseif round.corona then lilac elseif round.zenith and round.zenith%2==0 then azur elseif round.overprint and not round.counter then mint else amber
		shot.tip.Color, shot.trail.Color = light, light
		streak(shot.trail, a, b, 0.138*first, 0.06)
		streak(shot.tail, b, c, 0.092*middle, 0.19)
		streak(shot.thread, c, d, 0.046*endWidth, 0.39)
		return
	end
	shot.tip.Color = ivory
	if shot.closeUp then
		shot.trail.Color,shot.tail.Color=amber,ivory
		streak(shot.trail,a,b,.064,.03)
		streak(shot.tail,b,c,.041,.22)
		streak(shot.thread,c,d,.026,.4)
		return
	end
	streak(shot.trail, a, b, 0.095*first, 0.33)
	streak(shot.tail, b, c, 0.048*middle, 0.49)
	streak(shot.thread, c, d, 0.024*endWidth, 0.66)
end

-- Only the reflected leg is drawn. It starts at the crosshair and
-- terminates at the next surface or the current silhouette of a figure.
local function bankGuide(self, path)
	if not path then
		if self.guide then self.guide.Parent = nil end
		return
	end
	if not self.guide then
		local group = Instance.new("Folder")
		group.Name = "Bank guide"
		self.guide = group
		self.line = part(group, "Part", "Reflection", amber, Vector3.one)
		self.corner = part(group, "Part", "Turn", amber, Vector3.one * 0.135)
		self.endMark = part(group, "Part", "Contact", ink, Vector3.one * 0.16)
		self.corner.Material, self.endMark.Material = Enum.Material.Neon, Enum.Material.Neon
	end
	self.guide.Parent = self.folder
	local a, b = Vector3.new(path.x, path.y, path.z), Vector3.new(path.ex, path.ey, path.ez)
	self.line.Color = if path.target then ice else amber
	self.endMark.Color = self.line.Color
	self.corner.CFrame = CFrame.new(a) * CFrame.Angles(0.7, 0.7, 0.7)
	self.endMark.CFrame = CFrame.new(b) * CFrame.Angles(0.7, 0.7, 0.7)
	streak(self.line, a, b, 0.038, if path.target then 0.08 else 0.38)
end

-- Light decays in display time. Fragments below it keep the encounter's clock.
local function burst(self, position, direction, color, radius, duration, rays)
	local basis = look(position, direction)
	local seed = self.rng:NextNumber(0,2*math.pi)
	local lit = false
	local function blade(size, cf, tint)
		local flare = obtainFlare(self, not lit)
		lit = true
		if not flare then return end
		local face = flare.part
		face.Color, face.Size, face.CFrame = tint, size, cf
		face.Transparency = if self.steady then .54 else .12
		if flare.light then
			flare.light.Color, flare.light.Range, flare.light.Brightness = color, 5 * radius, 1.24
		end
		flare.duration, flare.remaining = duration, duration
		face.Parent = self.fx
		table.insert(self.flares, flare)
	end
	for i = 1, if rays then 8 else 4 do
		local angle = seed + i * math.pi / (if rays then 4 else 2)
		if rays then
			local hot = i % 2 == 1
			local side = basis.RightVector * math.cos(angle) + basis.UpVector * math.sin(angle)
			local width = direction:Cross(side) * radius * (if hot then 0.14 else 0.072)
			local reach = if hot then 0.48 else 0.84 + 0.17 * math.sin(i * 9.7)
			local tip = position + side * (radius * reach) + direction * radius * (if hot then 0.38 else 0.22)
			Art.triangle(position - width, position + width, tip, function(size, cf)
				blade(size, cf, if hot then color else rays)
			end)
		else
			local size = Vector3.new(0.067, radius * 0.23, radius * (if i % 2 == 0 then 0.90 else 0.56))
			blade(size, basis * CFrame.Angles(0, 0, angle) * CFrame.Angles(0.43, 0, 0) * CFrame.new(0, 0, -size.Z / 2), color)
		end
	end
end

local function collide(self, event, position)
	self.interception:split(event,self.debris)
	-- A brief local reflection on the contact frame. The shards and
	-- wave stay suspended when the light has already gone out.
	local size=math.clamp(event.travel*.061,.088,.43)
	burst(self,position,Vector3.new(event.dx,event.dy,event.dz),ice,size,.071)
	self.hit, self.coolHit, self.stop = 0.14, true, math.max(self.stop, 0.04)
	self.audio:intercept(position,event)
end

local spectrum = {[0]=Color3.fromRGB(255,166,92), mint, amber, Color3.fromRGB(189,145,255), Color3.fromRGB(255,121,68), Color3.fromRGB(255,150,25), Color3.fromRGB(118,232,255)}
local function lightFor(event)
	if event.corona then return lilac end
	if event.zenith and event.zenith%2==0 then return azur end
	if event.counter or event.chorus or event.gun=="bank" then return amber end
	if event.overprint then return mint end
	return if event.beat==3 then amber else spectrum[event.frame or 0]
end

local function fire(self, event, mount)
	local direction = Vector3.new(event.dx, event.dy, event.dz)
	local position = Vector3.new(event.x, event.y, event.z)
	local aligned = look(position, direction)
	local offset = if event.hostile then Vector3.new(0.23, -0.10, -1.56)
		else self.muzzleLocal or Vector3.new(0.40, -0.29, -1.50)
	local actor = self.actors[event.enemyId]
	local muzzle = mount or (if actor then actor.rig:muzzle() else aligned:PointToWorldSpace(offset))
	if event.kind=="dispatch" then
		local light=if event.power then mint elseif event.door==2 then amber else ice
		self.gateLight.start,self.gateLight.release=muzzle,event
		self.audio:release(muzzle,event)
		self.audio:note("ring",muzzle,1.62,.29,event.duration,1.06)
		if mount then Flash.emit(self,event,mount,light,obtainFlare) end
		self.sparks:launch(event,muzzle+direction*.09,direction,light)
		return
	end
	-- A collision within one recorded tick can interpolate a new
	-- shot into existence just before its release event arrives.
	local prior=self.shots[event.id]
	if prior then releaseShot(self,prior) end
	local shot = newShot(self, event.hostile)
	shot.start, shot.offset = position, muzzle - position
	self.shots[event.id] = shot
	if event.side then return end
	if self.crossing and not event.hostile then
		-- The player is outside this close-up. Leave the release in
		-- the recording instead of lighting an invisible pair of hands.
		self.audio:release(position,event)
		return
	end
	if event.gun == "triptych" then
		burst(self,muzzle + direction * .17,direction,ivory,.37,.05,amber)
		return
	end
	if self.level.volley and not event.hostile then
		local light=lightFor(event)
		self.audio:reflections(position,direction,event)
		if event.chorus then
			local note=if event.chorus==1 then 1.72 elseif event.chorus==2 then 2.15 else 2.58
			self.audio:note("ring",muzzle,note,.25,.19,-.041,.032)
		end
		self.sparks:launch(event,muzzle+direction*.09,direction,light)
	end
	if not event.hostile then self.audio:release(muzzle,event) end
	local split = event.gun == "prism"
	local focus = event.focus or 0
	local scale = 1 - .62*focus
	if event.overprint then
		if event.corona then
			self.audio:note("tone",muzzle,.79,.42,.38,.63)
			self.audio:note("glass",muzzle,2.1,.31,.26,.38,.043)
		end
		if event.counter then self.audio:note("ring",muzzle,1.19,.31,.27,1.63) end
		if mount then Flash.emit(self,event,mount,lightFor(event),obtainFlare)
		else burst(self,muzzle,direction,ivory,.52*scale,.061,lightFor(event)) end
		return
	end
	if event.gun == "noon" then
		local sun=event.zenith and event.zenith%2==0
		if mount then Flash.emit(self,event,mount,lightFor(event),obtainFlare)
		else burst(self,muzzle,direction,ivory,.63*scale,.069,if sun then azur else spectrum[5]) end
		if event.zenith then
			self.audio:note("tone",muzzle,1.09*2^(event.zenith/6),.36,.27,-.24,.018)
			if sun then self.audio:note("air",muzzle,2.43,.34,.245,-1.48) end
		end
		return
	end
	local edge = if event.hostile then scarlet elseif event.chorus or event.beat==3 then amber elseif split or event.gun == "pulse" then spectrum[event.frame] or ice else amber
	if mount then Flash.emit(self,event,mount,edge,obtainFlare)
	else burst(self, muzzle + direction * 0.19, direction, ivory, if event.hostile then .84 elseif split then .62*scale else .49*scale, if event.hostile then .062 else .047, edge) end
	if not event.hostile then
		if not self.level.volley then self.kickVelocity = if split then 66 else 48 end
		return
	end
	self.audio:note("crack", muzzle, 1.25, .50, .15, -.29)
	self.audio:note("grit", muzzle, 1.49, 0.17, 0.086, -0.18)
	self.audio:note("glass", muzzle, 2.25, 0.17, 0.046, -0.65)
end

local function process(self, event, time)
	local kind = event.kind
	if kind == "reset" then
		reset(self,event.still)
		self.reversing = event.reverse
		if event.debris then
			for _, prior in event.debris do
				if event.reverse then self.debris.cut, self.sparks.cut = prior.time, prior.time end
				local crowded=self.sparks:contact(prior, if event.reverse then math.max(prior.time,time-event.lead) else time)
				self.debris.born = prior.time
				if prior.kind=="shell" or prior.breach then Carapace.release(self.debris,prior) end
				if prior.kind == "kill" then shatter(self, prior, crowded)
				elseif prior.kind == "clash" then self.interception:split(prior,self.debris)
				elseif prior.kind == "glass" then breakGlass(self, prior)
				elseif prior.kind == "shed" or prior.kind == "chime" then Cantor.breakApart(self.debris,prior)
				elseif prior.kind == "impact" then chip(self, prior, Vector3.new(prior.x, prior.y, prior.z)) end
			end
			self.debris.cut, self.sparks.cut = nil, nil
		end
		return
	end
	local crowded=self.sparks:contact(event,time)
	if event.kind=="shell" or event.breach then Carapace.release(self.debris,event) end
	local position = Vector3.new(event.x, event.y, event.z)
	if event.breach and self.discharge and self.discharge:collectCell() then
		self.audio:breach(position)
		self.stop=math.max(self.stop,.047)
	end
	if kind=="unlock" then
		local light=if event.power then mint elseif event.door==2 then amber else ice
		burst(self,position,Vector3.zAxis,light,1.15,.12,ivory)
		if event.power and self.discharge then self.discharge:collectCell() end
		self.audio:note("bloom",position,1.37,.67,.31,-.32)
		self.audio:note("air",position,.91,.65,.21,1.67)
		if event.power then self.audio:note("ring",position,2.18,.64,.19,.65,.041) end
	elseif kind == "fire" or kind=="dispatch" then
		if not event.hostile and not event.side then self.sinceRelease=0 end
		if self.discharge and not event.hostile and event.gun~="triptych" then
			-- Recoil is needed to pose the arms. Wait for that pose to
			-- position the light, sound and the start of every ray.
			if not event.side then
				self.discharge:launch(event,Shell.style(event.frame or 0),lightFor(event))
				if event.cycle then self.audio:cycle(position,event.cycle,event.frame) end
			end
			table.insert(self.releases,event)
		else
			fire(self, event)
		end
	elseif kind == "full" then
		self.audio:note("tone",position,1.52,.31,.3,.17)
		self.audio:note("ring",position,3.04,.23,.21,-.09,.091)
	elseif kind == "compose" then
		self.audio:note("glass",position,1.5*2^(event.index/4),.24,.22,.22)
		self.audio:note("knock",position,2.27,.17,.07,-.65)
	elseif kind == "wind" then
		self.audio:windingCue(position,event.stage)
		if event.stage==5 then self.flash=math.max(self.flash,.082) end
	elseif kind == "cancel" then
		self.audio:note("tone",position,1.73,.27,.2,-.84)
	elseif kind == "triptych" then
		self.discharge:triptych()
		self.flash = math.max(self.flash,.066)
		self.audio:note("crack",position,.92,.64,.31,-.24)
		self.audio:note("knock",position,.84,.52,.24,-.32)
		self.audio:note("air",position,2.38,.34,.33,-1.63)
		self.audio:note("tone",position,.91,.37,.44,-.18,.122)
		self.audio:note("knock",position,.64,.26,.29,-.25,.133)
		for i=1,3 do self.audio:note("ring",position,1.65 * 2^(i/4),.28,.25,-.6,i*.029) end
	elseif kind == "swap" then
		self.discharge.handoff=if event.ticks then Shoulder.pass else Shoulder.quickPass
		if event.ticks then
			if Sentinel.decorated then Shell.request(event.frame) end
			self.audio:exchange(position,event.frame,event.ticks)
			return
		end
		local noon = event.gun == "noon"
		if noon and Sentinel.decorated then Shell.request(5) end
		self.audio:note("cloth",position,if noon then 1.31 else 1.07,.21,.152,-.23)
		self.audio:note("knock",position,if noon then 1.54 else 1.82,.25,.092,-.19,.076)
		self.audio:note("click",position,if noon then 2.31 else 1.69,.26,.077,-.31,.126)
	elseif kind == "solar" then
		self.audio:note("ring",position,2.02+.27*event.cells,.18,.149,.15,.08)
	elseif kind == "sun" then
		self.audio:note("crack",position,.85,.64,.29,-.36)
		self.audio:note("air",position,2.3,.26,.39,-1.38)
		self.audio:note("tone",position,.52,.31,.36,.93,.029)
		self.audio:note("ring",position,2.11,.21,.26,-.23,.103)
	elseif kind == "pattern" then
		self.grab = 0.6
		self.audio:note("ring", position, if event.gun == "bank" then 1.4 elseif event.gun == "prism" then 2 else 2.6, 0.18, 0.13, -0.26)
	elseif kind == "charged" then
		self.audio:note("glass", position, 2.82, 0.105, 0.12, -0.42)
	elseif kind == "fan" then
		local triple = #event.points==3
		local root = if triple then 2.68 else 1.79
		self.audio:note("glass",position,root,.47,.34,.07,.04)
		self.audio:note("tone",position,root*.5,.46,.39,.14,.062)
		self.audio:note("ring",position,root*1.5,.42,.39,.09,.112)
		self.stop = math.max(self.stop,if triple then .077 else .052)
	elseif kind=="duet" then
		self.audio:duet(position,event.first,event.second)
	elseif kind=="triad" then
		self.audio:note("ring",position,1.68,.34,.27,.2)
		self.audio:note("ring",position,2.12,.35,.27,.16,.067)
		self.audio:note("ring",position,2.52,.38,.34,.11,.134)
	elseif kind == "prime" then
		self.audio:note("ring", position, 1.35, 0.21, 0.24, 0.72, 0.12)
	elseif kind == "streak" then
		self.audio:note("ring", position, 1.88, 0.3, 0.16, 0.05)
		self.audio:note("ring", position, 2.82, 0.25, 0.18, 0.09, 0.065)
	elseif kind == "bank" then
		burst(self, position, Vector3.new(event.nx, event.ny, event.nz), amber, 0.55, 0.078, ivory)
		self.audio:note("ring", position, 3.42, 0.40, 0.21, -0.25)
	elseif kind=="signal" then
		burst(self,position,-Vector3.new(event.dx,event.dy,event.dz),amber,.89,.105,mint)
		self.audio:note("knock",position,.78,.56,.21,-.16)
		self.audio:note("ring",position,1.34,.55,.38,.15)
		self.audio:note("ring",position,2.01,.35,.29,-.03,.065)
		self.audio:note("air",position,.82,.51,.61,.93)
		self.hit,self.coolHit=.105,true
	elseif kind=="catch" then
		burst(self,position,-Vector3.new(event.dx,event.dy,event.dz),mint,.53,.09,amber)
		self.audio:note("glass",position,2.74,.49,.17,-.23)
	elseif kind=="sweep" then
		self.audio:note("tone",position,1.41,.46,.37,.04)
		self.audio:note("ring",position,2.83,.38,.24,-.18,.052)
	elseif kind == "shell" then
		local back = -Vector3.new(event.dx, event.dy, event.dz)
		if not crowded then
			burst(self, position, back, scarlet, 0.64, 0.08, ivory)
			impact(self, event, {scarlet, ivory, scarlet}, 6)
		end
		self.audio:note("glass", position, 2.17, 0.47, 0.16, -0.23)
		self.audio:note("ring", position, 1.94, 0.33, 0.27, -0.46)
		if not event.hostile then self.hit, self.coolHit = 0.09, true end
	elseif kind == "shed" then
		Cantor.breakApart(self.debris,event)
		self.audio:note("knock",position,.83,.38,.192,-.28)
		self.audio:note("ring",position,.92*2^(event.tier/4),.52,.32,-.03,.025)
	elseif kind == "chime" then
		Cantor.breakApart(self.debris,event)
		self.cantor.opening[event.count]=0
		local chord=event.count==3
		local pitch=if chord then 3.44 elseif event.count==2 then 2.58 else 1.72
		burst(self,position,-Vector3.new(event.dx,event.dy,event.dz),ivory,if chord then 1.22 else .62,.069,amber)
		self.audio:note("tone",position,pitch*.25,.56,.425,-.02)
		self.audio:note("glass",position,pitch,.61,.43,-.02)
		if chord then
			self.audio:note("ring",position,2.15,.46,.48,.025,.057)
			self.audio:note("ring",position,2.58,.44,.58,.022,.106)
		end
		self.hit,self.coolHit = .117,true
		self.stop=math.max(self.stop,if chord then .054 else .024)
	elseif kind == "armor" then
		local back = -Vector3.new(event.dx, event.dy, event.dz)
		if not crowded then
			burst(self, position, back, ivory, if event.broken then 1.05 else .4, .052, amber)
			impact(self, event, {scarlet, glass[2], ivory}, if event.broken then 9 else 4)
		end
		if not event.hostile then
			self.hit, self.coolHit = .105, true
			if event.broken then self.stop = math.max(self.stop, .046) end
		end
		self.audio:note("knock", position, .82, .45, .14, -.34)
		self.audio:note("ring", position, if event.critical then 3.1 else 1.77, .34, .13, -.61)
		if event.broken then self.audio:fracture(position, true) end
	elseif kind == "quench" then
		for i = 1, 12 do
			local phi = i * math.pi / 6
			local out = Vector3.new(math.cos(phi), -.07, math.sin(phi))
			shard(self, position + out, out * 26, Vector3.new(.09,.072,1.1), mint, .32, look(Vector3.zero, out))
		end
		self.audio:note("air", position, 2.82, .38, .35, -1.9)
		self.audio:note("tone", position, .92, .33, .44, .25)
	elseif kind == "clash" then
		collide(self, event, position)
	elseif kind == "glass" then
		breakGlass(self, event)
		self.audio:breakPane(position,event.crossing)
	elseif kind == "ready" then
		self.audio:note("glass", position, if event.gun == "prism" then 0.76 else 1.15, 0.16, 0.31, 0.56)
	elseif kind == "lock" then
		self.audio:note("ring", position, 2.95, 0.21, 0.115, -0.35)
	elseif kind == "spent" then
		self.audio:note("grit", position, 1.92, 0.24, 0.13, -0.56)
	elseif kind == "paper" then
		self.audio:note("paper",position,1.68+.066*event.id,.33,.131,-.69)
		self.audio:note("paper",position,1.12,.27,.187,.28,.062)
	elseif kind == "flutter" then
		self.audio:note("paper",position,1.19+.081*(event.id%4),.136,.147,-.29,.018)
	elseif kind == "timecard" then
		self.audio:note("click",position,1.71,.36,.09,.18)
		self.audio:note("ring",position,1.88,.3,.24,.12,.042)
		self.audio:note("ring",position,2.82,.25,.32,.14,.118)
	elseif kind == "seal" then
		burst(self, position, Vector3.yAxis, amber, 0.88, 0.13, ivory)
		if event.stamped then
			self.audio:note("knock",position,1.18,.53,.128,-.71)
			self.audio:note("click",position,1.48,.45,.108,.16,.055)
		end
		self.audio:note("ring", position, 1.5, 0.38, 0.28, 0.14)
		self.audio:note("ring", position, 2.25, 0.29, 0.36, 0.22, 0.074)
	elseif kind == "mark" or kind == "unmark" then
		self.audio:note("ring", position, if kind == "mark" then 1.62 else 1.17, 0.24, 0.18, 0.16)
	elseif kind == "fold" then
		self.fold, self.landing, self.lastPitch, self.lastYaw = 1, 1, nil, nil
		local origin = Vector3.new(event.from.x, event.from.y, event.from.z)
		burst(self, origin, (position - origin).Unit, ice, 1.2, 0.20, ivory)
		self.audio:note("air", position, 1.7, 0.48, 0.19, -1.06)
		self.audio:note("ring", position, 2.4, 0.21, 0.26, -0.4, 0.04)
	elseif kind == "dodge" then
		self.audio:dodge(position, event.overhead, event.underfoot)
	elseif kind == "whizz" then
		self.audio:note("air", position, if event.overhead then 2.45 else 1.86, 0.41, 0.25, -1.1)
		if event.overhead then self.audio:note("ring", position, 2.64, 0.17, 0.19, -1.6) end
		if event.underfoot then self.audio:note("ring", position, 1.14, 0.2, 0.21, 1.4) end
	elseif kind == "jump" then
		self.audio:note("grit", position, 1.24, 0.32, 0.13, -0.38)
		self.audio:note("air", position, 0.82, 0.21, 0.36, 0.56)
	elseif kind == "land" then
		self.landing, self.weight = 0, math.clamp(event.speed / 17, 0, 1)
		self.audio:note("knock", position, 0.86, 0.28 * self.weight, 0.21, -0.31)
		self.audio:note("grit", position, 1.15, 0.30 * self.weight, 0.16, -0.42, 0.013)
	elseif kind == "slide" then
		self.audio:note("grit", position, 0.73, 0.31, 0.48, -0.28)
		self.audio:note("air", position, 0.86, 0.27, 0.44, -0.45)
	elseif kind == "return" then
		local old = self.shots[event.id]
		if old then releaseShot(self, old) end
		local shot = newShot(self, false)
		shot.start, shot.offset = position, Vector3.zero
		self.shots[event.id] = shot
		self.offHand, self.connected, self.punch, self.hit, self.stop = true, true, 1, 0.13, 0.045
		self.reaction, self.coolHit = 0.066, true
		burst(self, position, Vector3.new(event.dx, event.dy, event.dz), ice, 0.86, 0.07)
		impact(self, event, stone, 9)
		self.audio:note("crack", position, 1.9, 0.45, 0.2, -0.7)
		self.audio:note("glass", position, 1.2, 0.48, 0.3, 1.1)
	elseif kind == "impact" then
		if event.surface == "room" then
			chip(self, event, position)
			burst(self, position, Vector3.new(event.nx, event.ny, event.nz), ivory, 0.47, 0.044)
			self.audio:note("knock", position, 2.08, 0.22, 0.078, -0.34)
			self.audio:note("grit", position, 1.7, 0.27, 0.18, -0.55)
		end
	elseif kind == "kill" then
		shatter(self, event, crowded)
		local back = -Vector3.new(event.dx, event.dy, event.dz)
		local edge = if event.corona then lilac elseif event.counter then amber elseif event.line then mint elseif event.crossfire or event.banked then amber elseif event.returned then ice else scarlet
		if not crowded then
			burst(self, position, back, ivory, if event.melee then 0.47 else 0.72, 0.062, edge)
		end
		if event.crossfire then
			self.audio:note("ring", position, 1.78, 0.28, 0.23, 0.6)
		else
			self.hit, self.stop = 0.15, math.max(self.stop, if self.level.volley and not event.banked then 0.022 else 0.035)
			self.coolHit = event.returned == true or event.banked == true or event.line ~= nil
			self.flash = math.max(self.flash, 0.10)
			if event.critical and not event.breach then
				self.audio:note("tone", position, 2.53, .43, .17, .24, .008)
				if not crowded then impact(self, event, {scarlet, glass[2], glass[3]}, 5) end
			end
			if event.curator then
				if not crowded then impact(self, event, {amber, ink, amber}, 7) end
				self.stop = math.max(self.stop, .065)
				self.audio:note("crack", position, .71, .66, .34, -.28)
			end
			if event.line then
				self.lineCount, self.lineAge = event.line, 0.62
				self.stop = math.max(self.stop, if event.line >= 2 then 0.047 else 0.03)
				self.audio:note("tone", position, 1.12 * 2^(math.min(event.line - 1, 4) * 0.33), 0.43, 0.34, -0.045)
			end
		end
		self.audio:note("knock", position, 1.65, 0.47, 0.095, -0.4)
		self.audio:note("glass", position, 1.42, .50, .22, -.48)
		self.audio:note("glass", position, 2.12, .24, .13, -.8, .045)
		self.audio:fracture(position, false)
	elseif kind=="stamp" then
		if event.issued then self.grab=.61 end
		self.audio:note("latch",position,1.02,.39,.12,-.28)
		self.audio:note("paper",position,1.6,.35,.18,-.05,.035)
	elseif kind=="duplicate" then
		self.audio:note("air",position,1.84,.35,.19,-.05,.036)
	elseif kind=="carbonPair" then
		self.audio:note("ring",position,1.54,.46,.24,-.21)
		self.audio:note("ring",position,2.31,.4,.22,-.1,.066)
	elseif kind == "punch" then
		self.offHand = not self.offHand
		self.punch, self.connected = 1, event.hit
		if event.hit then self.stop, self.reaction = math.max(self.stop, 0.022), 0.085 end
		self.audio:note("knock", position, if event.hit then 0.76 else 1.65, if event.hit then 0.64 else 0.20, 0.12, -0.16)
	elseif kind == "stagger" then
		self.hit, self.coolHit = 0.085, false
		impact(self, event, glass, 5)
		self.audio:note("glass", position, 1.8, 0.24, 0.12, -0.5)
	elseif kind == "grab" or kind == "throw" then
		if kind == "throw" then
			self.launches[event.id] = self.grip
			self.connected = false
			self.offHand, self.punch, self.grab = false, 0.84, 0
			self.audio:note("air", position, 1.74, 0.36, 0.22, -0.83)
		else
			self.grab = 1
		end
		if kind == "grab" and self.drops[event.id] then
			if self.pickup then self.pickup.model:Destroy() end
			local model = self.drops[event.id]
			self.drops[event.id] = nil
			model.Parent = self.fx
			self.pickup = { model = model, start = model:GetPivot(), age = 0 }
		end
		self.audio:note("knock", position, 2.4, 0.27, 0.10, -0.5)
		self.audio:note("glass", position, if kind == "grab" then 1.8 else 2.2, 0.15, 0.085, -0.24)
	elseif kind == "dry" then
		self.kickVelocity = 2
		self.audio:note("glass", position, 2.85, 0.13, 0.042, -0.76)
	elseif kind == "dead" then
		self.flash = 0.22
		self.audio:note("knock", position, 0.62, 0.65, 0.36, -0.31)
		self.audio:note("bloom", position, 1.05, .54, .52, -.76)
		self.audio:note("tone", position, .67, .17, .43, -.37, .042)
	elseif kind == "exit" or kind == "won" or (kind == "wave" and event.wave > 1) then
		self.audio:note("glass", position, if kind == "wave" then 0.93 else 1.2, 0.36, 0.26, 0.18)
	end
end

local function syncScene(self, sim)
	self.world:sync(sim,self.lean)
	-- Use the camera's substep for the rest of the world, including fast-moving rounds.
	-- Replay frames have already been interpolated on the recording timeline.
	local alpha = sim.blend or 1
	local function blend(before, current)
		if before == nil or alpha == 1 then return current end
		return before + (current - before) * alpha
	end
	local function position(v)
		return Vector3.new(blend(v.lastX, v.x), blend(v.lastY, v.y), blend(v.lastZ, v.z))
	end
	for id, actor in pairs(self.actors) do
		if not sim.enemies[id] then
			releaseRig(self, actor)
			self.actors[id] = nil
		end
	end
	for id, enemy in pairs(sim.enemies) do
		local actor = self.actors[id]
		-- Losing the last round changes the threat, including when seeking a tape.
		if actor and actor.form ~= formFor(enemy.gun) then
			releaseRig(self, actor)
			actor = nil
		end
		if not actor then
			actor = takeRig(self, enemy.gun)
			self.actors[id] = actor
		end
		local x, z = blend(enemy.lastX, enemy.x), blend(enemy.lastZ, enemy.z)
		local stride = blend(enemy.lastStride, enemy.stride)
		local motion = blend(enemy.lastMotion, enemy.motion)
		local shuffle = if enemy.shuffle == 0 then 0 else blend(enemy.lastShuffle, enemy.shuffle)
		local yaw = blend(enemy.lastYaw, enemy.yaw)
		-- Follow the same substep as the feet. Keep discrete contacts,
		-- lock glints and releases on the simulation event frame.
		local windup=if enemy.lastWindup and enemy.windup>enemy.lastWindup
			then blend(enemy.lastWindup,enemy.windup) else enemy.windup
		if enemy.windup>=.75 then windup=math.max(.75,windup) end
		local recoil=math.max(enemy.recoil,blend(enemy.lastRecoil,enemy.recoil))
		local stagger=math.max(enemy.stagger,blend(enemy.lastStagger,enemy.stagger))
		local aimPitch=blend(enemy.lastPitch,enemy.aimPitch)
		if actor.preview or actor.x ~= x or actor.z ~= z or actor.yaw ~= yaw or actor.stride ~= stride or actor.motion ~= motion
			or actor.shuffle ~= shuffle or actor.shell ~= enemy.shell or enemy.armor or actor.armor
			or actor.windup ~= windup or actor.stagger ~= stagger or actor.gun ~= enemy.gun
			or actor.recoil ~= recoil or actor.aimPitch ~= aimPitch then
			actor.rig:pose(x, z, yaw, stride, windup, stagger, enemy.gun,
				recoil, aimPitch, motion, false, shuffle, enemy.shell, nil, nil, if enemy.cantor then nil else enemy.armor,
				sim.renderTime or sim.worldTime, enemy.ringTime, enemy.ringSide, enemy.cantor)
			local joints = actor.rig.joints
			self.world.shadow(id, joints.FootL.frame, joints.FootR.frame)
			actor.armor = enemy.armor
			actor.preview = false
			actor.shuffle, actor.shell = shuffle, enemy.shell
			actor.x, actor.z, actor.yaw, actor.stride, actor.motion = x, z, yaw, stride, motion
			actor.windup, actor.stagger, actor.gun = windup, stagger, enemy.gun
			actor.recoil, actor.aimPitch = recoil, aimPitch
		end
	end
	for id, gun in pairs(self.drops) do
		if not sim.drops[id] then
			gun:Destroy()
			self.drops[id] = nil
		end
	end
	for id in self.launches do
		if not sim.drops[id] then self.launches[id] = nil end
	end
	for id, drop in pairs(sim.drops) do
		local gun = self.drops[id]
		if not gun then
			gun = Art.gun(self.folder, drop.gun)
			self.drops[id] = gun
		end
		-- On its side at rest. The simulated angle supplies rotation in flight.
		local spin = blend(drop.lastSpin, drop.spin)
		local frame = CFrame.new(position(drop)) * CFrame.Angles(spin, 1.1 + spin * 0.4, math.pi / 2)
		local launch = self.launches[id]
		if launch then
			local t = math.min(1, spin / 0.43)
			if drop.thrown and t < 1 then
				frame = launch:Lerp(frame, t * (2 - t))
			else
				self.launches[id] = nil
			end
		end
		gun:PivotTo(frame)
	end
	return position
end

-- Two offset edges leave the center of the body clear when facing
-- the recorded direction. Clip the line against actual room geometry.
-- Build this set once. Restamps and replay seeks only change transforms.
local function stamp(self, mark)
	if self.stamped==mark then return end
	self.stamped=mark
	if not self.guides then self.guides={} end
	for i=1,10 do
		local bar=self.guides[i]
		if not bar then
			bar=part(self.folder,"Part","Carbon line",if i%2==0 then teal else mint,Vector3.one)
			bar.Material=Enum.Material.Neon
			self.guides[i]=bar
		end
		bar.Transparency=1
		if not mark then continue end
		local p=Vector3.new(mark.x,mark.y,mark.z)
		local dir=Vector3.new(mark.dx,mark.dy,mark.dz)
		local cf=look(p,dir)
		local side=if i%2==0 then -1 else 1
		if i<=2 then
			bar.Size=Vector3.new(.058,.014,.95)
			bar.CFrame=CFrame.new(mark.x,.019,mark.z)*cf.Rotation*CFrame.Angles(-math.asin(math.clamp(dir.Y,-1,1)),0,0)*CFrame.new(.32*side,0,0)
			bar.Transparency=.09
			continue
		end
		local index=math.floor((i-3)*.5)
		local start=1.24+index*1.36
		local span=math.min(.76,mark.reach-start-.025)
		if span<.035 then continue end
		bar.CFrame=cf*CFrame.new(.056*side,0,-start-span*.5)
		bar.Size=Vector3.new(.012,.012,span)
		bar.Transparency=.38+index*.11
	end
end

local function syncFlights(self, sim, eye, position, camera)
	local pixel=math.tan(math.rad(camera.FieldOfView*.5))/360
	for id, shot in pairs(self.shots) do
		if not sim.shots[id] then
			releaseShot(self, shot)
			self.shots[id] = nil
		end
	end
	self.slipstream:begin()
	local distance,near,closing,chosen=12,nil,0,nil
	for id, round in pairs(sim.shots) do
		local shot = self.shots[id]
		local actual = position(round)
		if not shot then
			shot = newShot(self, round.hostile)
			shot.start = if round.ox then Vector3.new(round.ox, round.oy, round.oz) else actual
			shot.offset = Vector3.zero
			self.shots[id] = shot
		end
		poseShot(self, shot, round, actual, camera.CFrame.Position, pixel)
		if round.hostile then
			local delta=eye-actual
			local d=delta.Magnitude
			if not self.crossing then self.slipstream:consider(shot,d,id) end
			if d<distance or (d==distance and chosen and id<chosen) then
				near,distance,chosen=actual,d,id
				closing=delta:Dot(Vector3.new(round.dx,round.dy,round.dz))/math.max(.5,d)
			end
		end
	end
	self.slipstream:render(pixel,self.lean)
	self.near,self.nearDistance,self.closing=near,distance,closing
end

function Presentation:render(sim, camera, yaw, pitch, dt, events, device, run)
	-- An asynchronous bake can complete while the clock is frozen. Refresh
	-- pooled and visible rigs together, without resetting the encounter.
	if self.detailed ~= Sentinel.ready or self.decorated ~= Sentinel.decorated then
		clearRigs(self)
		self.detailed, self.decorated = Sentinel.ready, Sentinel.decorated
		self.time = -1
	end
	-- Only the catalogue can change when covered. Pause audio once,
	-- keep the current pose and avoid moving every part underneath it.
	if run.vault and run.vault.open then
		self.inspection,self.inspectRequested=nil,nil
		self.audio:update(0,0,1)
		self.hud.collection:update(sim,camera,device,run,0,events)
		return
	end
	local steady = run.comfort and run.comfort.steady or false
	self.steady = steady
	local playing = run.mode == "play"
	self.crossing=run.feature and run.feature.clash
	local focus = run.combat.focus(sim)
	local replaying = run.mode == "replay"
	local elapsed = math.clamp(if replaying then run.playbackDelta else dt, 0, 0.25)
	local speed = if replaying and dt > 0 then elapsed / dt else 1
	self.audio:update(elapsed, if playing then (if sim.marks or (sim.winding or 0)>0 then 0 else sim.clock) elseif replaying then 1 else 0, speed)
	self.sinceRelease=math.min(1,self.sinceRelease+elapsed)
	self.punch = math.max(0, self.punch - elapsed * 5.9)
	self.grab = math.max(0, self.grab - elapsed * 4.9)
	self.hit = math.max(0, self.hit - elapsed)
	self.lineAge = math.max(0, self.lineAge - elapsed)
	self.landing = math.min(1, self.landing + elapsed)
	self.reaction *= math.exp(-elapsed * 24)
	self.fold *= math.exp(-elapsed * 19)
	self.flash *= math.exp(-elapsed * 15)
	if self.discharge then
		self.discharge:advance(elapsed)
	else
		-- Carbon retains its critical spring.
		local frequency = 26
		local tangent = self.kickVelocity + frequency * self.kick
		local decay = math.exp(-frequency * elapsed)
		self.kick = (self.kick + tangent * elapsed) * decay
		self.kickVelocity = (self.kickVelocity - frequency * tangent * elapsed) * decay
		if math.abs(self.kick) + math.abs(self.kickVelocity) < .0002 then self.kick, self.kickVelocity = 0,0 end
	end
	for i = #self.flares, 1, -1 do
		local flare = self.flares[i]
		flare.remaining -= elapsed
		if flare.remaining <= 0 then
			retireFlare(self, flare)
			table.remove(self.flares, i)
		else
			local remaining = flare.remaining / flare.duration
			flare.part.Transparency = 1 - remaining * (if steady then .46 else .88)
			if flare.light then flare.light.Brightness = if steady then 0 else 1.24 * remaining * remaining end
		end
	end
	-- Use absolute world time for both the live pose and a sampled tape.
	local renderTime = sim.renderTime or sim.worldTime
	local cut = events[1]
	self.debris:warm()
	self.sparks:advance(elapsed, self.lean)
	local unfolding=self.cantor and self.cantor:advance(elapsed)
	for _, event in events do
		self.debris.born = event.time or renderTime
		process(self, event, renderTime)
	end
	self.sunburst:update(sim.suns,renderTime,self.lean,sim.constellation)
	local draw=sim.handDraw or sim.draw or 0
	if self.discharge then
		if self.reversing or (cut and cut.resume) then
			self.discharge:reverse(self.responses,run.tape)
		end
		if self.discharge.handoff and 1-draw>=self.discharge.handoff then self.discharge:seat() end
		self.kick,self.twist=self.discharge:handPose()
	end
	local title = run.mode == "title"
	local eye = Vector3.new(sim.renderX, sim.renderEye, sim.renderZ)
	local position, origin = nil, eye
	if cut and cut.reverse then self.audio:rewind(eye, run.retake.length) end
	if cut and cut.resume then self.audio:resumeTake(eye, sim) end
	local trimChanged = (self.cantor and self.cantor.lean ~= self.lean) or self.handSteady~=steady
	local refresh = self.time ~= renderTime or #events > 0 or (self.wasTitle and not title) or trimChanged
	if refresh then
		expose(self, renderTime)
		self.interception:render(renderTime,self.lean,self.reversing)
		position=syncScene(self, sim)
		if self.cantor and not title then self.cantor:update(sim,self.actors,renderTime,self.lean) end
	end
	self.time = renderTime
	if self.discharge then
		if self.discharge.settled then self.audio:afterglow(eye,self.discharge.frame,self.discharge.energy) end
		local lifting,locked=focus>.001,focus>.92
		if elapsed>0 and (playing or replaying) and not (events[1] and events[1].kind=="reset") then
			local frame = if sim.weapon=="noon" then 5 elseif sim.item then sim.item.frame else 0
			if lifting~=self.zooming then self.audio:focus(eye,lifting,frame) end
			if locked and not self.aligned then self.audio:aligned(eye,frame) end
		end
		self.zooming,self.aligned=lifting,locked
	end
	local drops = run.vault and run.vault.recent
	if drops and not replaying and self.award ~= drops and run.vault.age < .36 then
		self.award = drops
		-- The next room owns the chime so the transition cannot cut it off.
		if run.mode ~= "turn" then self.audio:award(eye, drops[1].gain, drops[2] ~= nil) end
	end
	local horizontal = math.cos(pitch)
	local dir = Vector3.new(math.sin(yaw) * horizontal, math.sin(pitch), -math.cos(yaw) * horizontal)
	local aspect = camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)
	local handWidth = math.clamp(aspect, 0.49, 1)
	local winding=sim.handWind or sim.winding or 0
	local handling=sim.handPose or sim.handling
	if handling then
		self.gait,self.slide,self.walk=handling.gait,handling.slide,handling.phase
		self.lift,self.roll=handling.lift,handling.roll
		-- Seeking restores the phase silently, even midway through a run.
		if events[1] and events[1].kind=="reset" then self.stride=math.floor(self.walk/math.pi) end
	else
		local stride=if sim.slide>0 or sim.airborne then 0 else math.clamp(sim.speed/15,0,1)
		self.gait+=(stride-self.gait)*(1-math.exp(-elapsed*14))
		self.slide+=(sim.slide-self.slide)*(1-math.exp(-elapsed*21))
		local air = if sim.airborne then math.min(1, sim.feet / 1.2) else 0
		self.lift += (air - self.lift) * (1 - math.exp(-elapsed * 17))
	end
	local t = self.landing / 0.051
	local dip = self.weight * t * math.exp(1 - t)
	-- Keep gate lettering out of the sight as the glass comes up.
	local fade=math.min(1,focus*2)
	if self.wasTitle~=title or self.signFade~=fade then
		self.world:signs(not title,fade)
		self.wasTitle,self.signFade=title,fade
	end
	local power=run.combat.magnification(sim)
	local view, gripView
	if title then
		-- Frame the first figure against the room. Portrait layouts put the title below the subject.
		local entry, spawn = self.level.waves[1][1], self.level.spawn
		local portrait = aspect < 0.92
		local winged = self.level.cantor==1
		local orbit = ({0.47, if winged then -.47 else -0.36, 0.69, -0.53, 0.43, -0.55, 0.53})[run.index] + (if steady then 0 else .061 * math.sin(run.age * .40))
		-- Only the foreground figure tracks the menu camera. Invalidate
		-- that pose so Enter restores the frozen simulation immediately.
		for _, actor in self.actors do
			if actor.z == entry.z and actor.x == entry.x then
				actor.rig:pose(entry.x, entry.z, actor.yaw, 0, 0, 0, actor.gun,
					0, 0, 0, false, 0, actor.shell, if steady then 0 else run.age, orbit)
				actor.preview = true
				break
			end
		end
		local toSpawn = math.atan2(spawn.x - entry.x, spawn.z - entry.z)
		local radius = (if portrait then 5.2 else 4.29) + (if steady then 0 else math.exp(-run.age * 2) * .36)
		-- The press has a glazed partition four studs from the first mask.
		-- Move the lens inside it and widen the angle to keep the same framing.
		local distance = if self.level.scene == "press" then math.min(radius, 3.84) else radius
		local zoom = if self.level.scene == "press" then 1.05 * radius / distance else 1
		-- Allow the top pair to clear the Vault control as the Cantor turns.
		if winged then zoom *= if portrait then 1.12 else 1.24
		end
		local center = Vector3.new(entry.x, if portrait then 1.37 elseif winged then 2.55 else 2.13, entry.z)
		eye = Vector3.new(entry.x + math.sin(toSpawn + orbit) * distance, 2.73, entry.z + math.cos(toSpawn + orbit) * distance)
		view = CFrame.lookAt(eye, center)
		if not portrait then view *= CFrame.Angles(0, math.atan(math.min(2.8, aspect) * .23 * zoom), 0) end
		camera.FieldOfView = math.deg(2 * math.atan(math.tan(math.rad(32)) * zoom))
	else
		-- Last Hit can look over the player's shoulder. Keep the recorded
		-- hands pointing at the original target as the camera turns away.
		local aimYaw, aimPitch = sim.aimYaw or yaw, sim.aimPitch or pitch
		if not handling then
			local turn = if self.lastYaw then (aimYaw - self.lastYaw + math.pi) % (2 * math.pi) - math.pi else 0
			local tilt = if self.lastPitch then aimPitch - self.lastPitch else 0
			local decayLag = math.exp(-elapsed * 16)
			self.lagX = math.clamp(self.lagX * decayLag + turn * 0.16, -0.05, 0.05)
			self.lagY = math.clamp(self.lagY * decayLag + tilt * 0.14, -0.035, 0.035)
			self.lastYaw, self.lastPitch = aimYaw, aimPitch
			local strafe = ((sim.vx or 0) * math.cos(yaw) + (sim.vz or 0) * math.sin(yaw)) / 15
			local bank = strafe * (0.014 + self.lift * 0.02) + self.slide * 0.052
			self.roll += (bank - self.roll) * (1 - math.exp(-elapsed * 13))
		end
		-- Unwind the same camera and wrist arcs on the way back. Keep
		-- the eye above the floor even on a crouched impact.
		local fall = if run.mode == "dead" then 1 - math.exp(-run.age * 6)
			elseif self.reversing then run.retake.fall * (1-run.retake.progress)^2 else 0
		local side = if fall>0 and math.sin(run.impactAngle)<-.12 then -1 else 1
		-- Player movement and focus always own the eye. Only the smaller
		-- secondary motion is optional, including during a replay or Retake.
		if not steady then
			eye += dir * (.62*self.reaction) - Vector3.new(0, math.min(.88,eye.Y*.42) * fall + .088*dip, 0)
		end
		local roll = if steady then CFrame.identity else CFrame.Angles(0, 0,
			(-self.kick * .007 - self.roll * .74) * (1 - .87 * focus) + fall * .103 * side)
		view = look(eye, dir) * roll
		gripView = if sim.aimYaw then CFrame.new(eye) * CFrame.Angles(0, -aimYaw, 0) * CFrame.Angles(aimPitch, 0, 0) * roll else view
		if fall>0 then
			local sink = fall * fall * (3-2*fall)
			local flex = 4*fall*(1-fall)
			gripView *= CFrame.new(side*(.23*sink-.082*flex),-.72*sink+.039*flex,.111*flex)
				* CFrame.Angles(-.31*sink+.11*flex,side*.14*sink,side*(-.46*sink-.08*flex))
		end
		if not steady and self.discharge and not sim.aimYaw and (playing or replaying or run.mode=="dead" or self.reversing) and not run.feature then
			view *= self.discharge:camera(focus,.69)
		end
		local field=if power==1 then 76 else math.deg(2*math.atan(halfView/power))
		field += (76-field)*fall*fall*(3-2*fall)
		if not steady then
			if self.reversing then field+=2.4*math.sin(math.pi*run.retake.progress)^2 end
			local travel = self.kick*.82 + self.gait*.86 + self.slide*1.79 + self.lift*1.14
			field += math.min(2.8,travel)*(1-.8*focus) - run.focus*4 + self.fold*3.55
		end
		camera.FieldOfView = field
	end
	if run.feature then
		if self.taking~=run.feature or self.angleAspect~=aspect then
			self.taking,self.angleAspect=run.feature,aspect
			self.angle = Angle.plan(run.sim, run.feature, aspect)
		end
		if self.angle then
			view, camera.FieldOfView = Angle.compose(self.angle,run.sim,run.still,run.tape.time,steady)
			eye, gripView = view.Position, CFrame.new(0, -30, 0)
		end
	end
	if title and self.cantor then self.cantor:update(sim,self.actors,run.age,self.lean) end
	if refresh then
		self.debris:render(renderTime, self.reversing or (events[1] and events[1].kind == "reset"),eye)
	elseif run.feature and eye~=self.lastLens then
		self.debris:relight(renderTime,eye)
	end
	self.lastLens=eye
	if self.level.carbon then stamp(self,if sim.phase=="play" then sim.imprint else nil) end
	camera.CFrame = view
	self.world.forms:render(sim,view.Position,self.lean,view.LookVector)
	camera.Focus = view * CFrame.new(0, 0, -12)
	if (playing or replaying) and not run.waiting and elapsed > 0 then
		self.audio:score(eye, sim.worldTime, run.index)
		if not handling and sim.slide<=0 and not sim.airborne then self.walk+=sim.speed*elapsed*.90 end
		if math.floor(self.walk / math.pi) > self.stride then
			self.stride = math.floor(self.walk / math.pi)
			if handling then
				local frame=if sim.weapon=="noon" then 5 elseif sim.item then sim.item.frame else 0
				self.audio:stride(eye,view.RightVector,self.stride,handling.gait,handling.cruise,frame)
			else
				self.audio:note("knock", eye, 0.83 + (self.stride % 2) * 0.09, 0.12, 0.115, -0.21)
			end
		end
	end
	local rise = self.lift * sim.vy / 17
	-- A connecting hand should peak during the impact hold. A miss or
	-- throw gets the full arc before the hand comes back to rest.
	local punch = math.sin(self.punch * math.pi * (if self.connected then 0.60 else 0.83))
	local grab = math.sin(self.grab * math.pi * 0.78)
	local held = sim.weapon
	if title then gripView = CFrame.new(0, -30, 0) end
	if self.pickup then
		local pickup = self.pickup
		pickup.age += elapsed
		local progress = math.min(1, pickup.age / 0.11)
		local target = gripView * CFrame.new(0.45 * handWidth, -0.54, -0.89)
		pickup.model:PivotTo(pickup.start:Lerp(target, 1 - (1 - progress)^2))
		if progress == 1 or sim.weapon == "fists" or self.kickVelocity > 20 or self.kick > 0.25 then
			pickup.model:Destroy()
			self.pickup = nil
		else
			held = "fists"
		end
	end
	-- Keep the visible case and both wrists on the same side of a
	-- handoff. The running poses of Noon and the primaries are different.
	local motion,previous,transfer=nil,nil,0
	if sim.exchange then
		local lower
		motion,lower,transfer=Shoulder.exchange(draw,handWidth,power,sim.exchange.frame,sim.item.frame)
		if lower then previous,held=sim.exchange,sim.exchange.weapon end
	elseif draw>0 then
		motion,transfer=Shoulder.quick(draw,handWidth)
		if 1-draw<Shoulder.quickPass then held=if sim.weapon=="noon" then sim.stowed or "pulse" else "noon" end
	end
	local noon=held=="noon"
	local hands
	if handling then
		local pivot=if motion then gripView*motion else gripView
		hands=pivot*Shoulder.pose(handling,focus,power,handWidth,noon,rise,self.lift,dip,steady)
	else
		local sway=CFrame.new(math.sin(self.walk)*.028*self.gait-self.lagX,math.cos(self.walk*2)*.018*self.gait-self.lagY,0)
		if steady then sway=CFrame.identity:Lerp(sway,.24) end
		hands=gripView*sway*CFrame.new(0,-.085*rise-.075*dip,.055*self.lift)*CFrame.Angles(-.04*rise,0,-.053*self.lift)
	end
	-- A held shot leaves only the player's breathing in motion. Let it
	-- settle before sight alignment and never add it to the recorded tape.
	if playing and not steady then
		-- The first impulse is anchored to the last displayed pose. Do
		-- not count the time before that impulse as part of its release.
		local step=if self.sinceRelease==0 then 0 else elapsed
		self.breathTime+=step
		local rest=self.sinceRelease>.28 and sim.clock==0 and not sim.airborne and not sim.marks and winding==0
			and not self.inspection and not self.inspectRequested and not self.lean
		local target=if rest then 1 else 0
		self.breathWeight+=(target-self.breathWeight)*(1-math.exp(-step*(if rest then 5 else 12)))
		local weight=self.breathWeight*(1-focus)^3*(1-draw)^2
		if weight>.001 then hands*=Shoulder.breath(self.breathTime,weight,handWidth) end
	else
		self.breathWeight=0
	end
	local chorus = held=="pulse" and sim.chord==3
	if self.discharge then
		self.discharge.chorus=chorus
		self.discharge.winding=winding
		self.discharge.zenith=if noon then sim.zenith else nil
	end
	local ammo = if noon then sim.zenith or sim.solar elseif chorus then sim.capacity else sim.ammo
	local reload = if noon or chorus then 0 else run.combat.rechargePose(sim)
	local design = if noon then 5 elseif self.level.volley then (if sim.item then sim.item.frame else 0)
		elseif self.level.carbon and held~="fists" then (if held=="prism" then 0 else 2) else nil
	if previous then
		design=previous.frame
		reload=if noon or chorus then 0 else previous.reload
		ammo=if chorus then previous.capacity else previous.ammo
	end
	if design and Sentinel.decorated and not title then Shell.request(design) end
	-- Only the visible model is in the scene. A pair can keep two
	-- stowed grips warm, including Noon. Retain just one in light mode.
	local rack=self.rack
	local limit=if not self.lean and (sim.partner or sim.exchange or sim.paired) then 2 else 1
	if self.hands.frame ~= design or (design and self.hands.template ~= Shell.get(design)) then
		local old=self.hands
		if not rack then
			rack={}
			self.rack=rack
		end
		local found
		for i,model in rack do
			if model.frame~=design then continue end
			table.remove(rack,i)
			if model.template==Shell.get(design) then found=model else model:destroy() end
			break
		end
		if old.frame~=design then
			old.model.Parent=nil
			table.insert(rack,old)
		else
			old:destroy()
		end
		self.hands=found or Art.hands(self.folder,design)
		if found then found.model.Parent=self.folder end
		self.handFrame=nil
	end
	if rack then
		while #rack>limit do assert(table.remove(rack,1)):destroy() end
	end
	local shownItem=if previous then previous.item else sim.item
	self.hands.grade=if shownItem and not noon then shownItem.grade else nil
	local viewing=self.inspection
	if viewing or self.inspectRequested then
		viewing=if playing then Inspection.step(viewing,self.inspectRequested,sim,camera,elapsed,self.audio,design) else nil
		self.inspection,self.inspectRequested=viewing,nil
	end
	local front
	if self.foreground then
		local shown=not title and not run.feature and not sim.aimYaw
		if hands~=self.handFrame or renderTime~=self.poseTime or focus~=self.handFocus or self.frontShown~=shown
			or self.frontFov~=camera.FieldOfView or #events>0 or self.wasInspecting~=(viewing~=nil) then
			front=self.foreground:bind(camera,hands,focus,sim.enemies,shown,self.hands,self.discharge,viewing~=nil)
			self.frontShown,self.frontFov=shown,camera.FieldOfView
		else
			front=self.handWorld
		end
	end
	local primed = if held=="prism" then sim.corona else sim.overprint
	if viewing or self.wasInspecting or self.handWind~=winding or self.handZenith~=sim.zenith or front~=self.handWorld or trimChanged or unfolding or hands ~= self.handFrame or held ~= self.held or self.kick ~= self.handKick or self.twist ~= self.handTwist or punch ~= self.lastPunch
		or grab ~= self.lastGrab or renderTime ~= self.poseTime or handWidth ~= self.handWidth
		or self.lift ~= self.handLift or self.handChord ~= sim.chord or self.handCharge ~= sim.charge or self.handCounter ~= sim.counterReady or ammo ~= self.handAmmo or primed ~= self.primed
		or self.discharge and (self.handHeat ~= self.discharge.heat or self.handEnergy ~= self.discharge.energy or self.handCollect ~= self.discharge.collect)
		or focus ~= self.handFocus or sim.item ~= self.heldItem or reload ~= self.handReload then
		-- Keep the grip, both wrists and the dial on the same reduced arc.
		local impulse = if steady then .56 else 1
		local kick = self.kick*impulse
		self.handSteady=steady
		self.grip = self.hands:pose(hands, held, kick, punch, grab, renderTime, self.offHand, handWidth, self.lift,
			ammo, primed, focus, reload, self.twist*impulse, sim.counterReady and held=="pulse", sim.charge, self.discharge,
			gripView, if handling then math.max(handling.cruise,handling.slide)*(1-focus)*(1-transfer) else 0, transfer, viewing)
		self.wasInspecting=viewing~=nil
		if self.cantor then
			local mount=if held=="pulse" then self.grip else nil
			self.cantor:attune(mount,Shell.style(design),sim.chord,focus,kick,self.discharge.heat,front)
		end
		self.handWind,self.handZenith=winding,sim.zenith
		self.handChord,self.handWorld=sim.chord,front
		self.handHeat=self.discharge and self.discharge.heat
		self.handEnergy=self.discharge and self.discharge.energy
		self.handCollect=self.discharge and self.discharge.collect
		self.handCharge=sim.charge
		self.handTwist,self.handCounter=self.twist,sim.counterReady
		self.muzzleLocal = if held ~= "fists" then gripView:PointToObjectSpace(self.hands:muzzle()) else nil
		self.handFrame,self.held,self.handKick,self.lastPunch,self.lastGrab=hands,held,self.kick,punch,grab
		self.poseTime,self.handWidth,self.handLift,self.handAmmo,self.primed=renderTime,handWidth,self.lift,ammo,primed
		self.handFocus,self.heldItem,self.handReload=focus,sim.item,reload
	end
	self.audio:turn(sim,self.hands.cellPoint)
	if self.discharge then
		self.discharge:render(gripView, self.grip, playing or self.reversing or (replaying and not run.feature))
		if playing and run.history then
			if not self.responses or self.responses.tape~=run.tape then self.responses={tape=run.tape} end
			self.discharge:record(self.responses,run.tape.frames[run.tape.tail])
		elseif not run.retake then
			self.responses=nil
		end
	end
	-- The shot leaves the current pose, even during a slide, a sudden
	-- reversal or a change of lens. Follow only the short-lived flash.
	-- Sparks and trails are already travelling in world space.
	local mount=if (#self.releases>0 or #self.flares>0) and handling and not run.feature
		and not sim.aimYaw and (playing or replaying)
		then self.hands:muzzle() else nil
	for _,event in self.releases do
		fire(self,event,if design==event.frame then mount else nil)
	end
	table.clear(self.releases)
	if mount and self.grip then Flash.update(self.flares,mount,camera,dir,self.grip,steady) end
	-- The lens can still be moving while the room is stopped.
	if position then self.flightPosition=position end
	if position or ((self.flightFov~=camera.FieldOfView or self.flightLean~=self.lean
		or (run.feature and eye~=self.flightEye)) and next(sim.shots) and self.flightPosition) then
		syncFlights(self,sim,origin,self.flightPosition,camera)
		self.flightFov,self.flightLean,self.flightEye=camera.FieldOfView,self.lean,eye
	end
	self.sparks:render(renderTime)
	self.reflections:render(self.slipstream.first,view.Position,self.lean,steady)
	self.world.forms:light(if steady or self.lean then nil else self.slipstream.first)
	self.audio:flyby(elapsed,self.near,self.nearDistance,self.closing)
	local aim = { x = dir.X, y = dir.Y, z = dir.Z }
	bankGuide(self, if playing and not sim.marks and sim.weapon == "bank" then sim:bankPath(aim) else nil)
	local target = if playing then sim:grabTarget(aim) else nil
	local counter = playing and sim:returnTarget(aim)
	local strike = playing and sim.weapon == "fists" and sim.recovery == 0 and sim:strikeTarget(aim)
	local count,contact=0,nil
	if self.gateLight then
		local door,center
		if playing and sim.phase=="exit" then door,center=Gate.aim(sim,aim) end
		self.hud.gate,self.hud.gateCenter=door,center
		local palm=if sim.gateShot and not run.feature then self.hands:muzzle() else eye
		self.gateLight:render(sim,renderTime,palm,door,center,self.lean)
	end
	if self.discharge and playing then
		local targetId
		count,contact,targetId=sim:alignment(aim)
		if sim:interception(aim) then
			-- A regular ray stops here. A piercing one can continue
			-- through the next formation, so keep its line count.
			contact="intercept"
			if not (sim.corona and sim.weapon=="prism") then targetId=nil end
		end
		self.hud:align(camera,dir,sim,aim,counter,targetId)
	end
	local exposure = if steady or (run.paused and run.still) then 0 else math.min(.09,self.flash*.38)
	self.hud:update(sim, camera, device, run, self.hit, exposure, target, counter, strike, self.coolHit,
		self.shots, count, if self.lineAge > 0 then self.lineCount else 0, elapsed, events, contact, viewing~=nil and not viewing.release)
end

function Presentation:destroy()
	self.audio:reset()
	removeActors(self)
	if self.guide then self.guide:Destroy() end
	for _, set in self.threadPool do set.root:Destroy() end
	for _, pool in self.roundPool do
		for _, shot in pool do shot.folder:Destroy() end
	end
	clearRigs(self)
	for _, pool in {self.litPool, self.flatPool} do
		for _, flare in pool do flare.part:Destroy() end
	end
	self.sparks:destroy()
	self.interception:destroy()
	self.slipstream:destroy()
	if self.gateLight then self.gateLight:destroy() end
	self.sunburst:destroy()
	if self.cantor then self.cantor:destroy() end
	if self.rack then for _,rig in self.rack do rig:destroy() end end
	self.debris:destroy()
	self.hands:destroy()
	if self.foreground then self.foreground:destroy() end
	self.world:destroy()
	self.hud:destroy()
	self.folder:Destroy()
end

return Presentation
