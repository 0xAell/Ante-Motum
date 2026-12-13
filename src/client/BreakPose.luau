-- A contact freezes the articulated pose. Only its nearest planes break
-- immediately. Everything else follows an absolute room-time curve until
-- the crack reaches it, then passes its momentum to the loose pieces.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum")
local Flight = require(shared:WaitForChild("Flight"))
local Fall = require(script.Parent:WaitForChild("Fall"))
local BreakPose = {}
BreakPose.__index = BreakPose
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local up, plane = Vector3.yAxis, V(1,0,1)
local leftRight = {"L","R"}

local function ease(t)
	local u = math.clamp(t, 0, 1)
	return u*u*(3-2*u)
end

local function rotate(origin, turn)
	return C(origin) * turn * C(-origin)
end

-- Shortest arc preserves the longitudinal roll of the scanned surface.
local function align(axis, target)
	local cross = axis:Cross(target)
	if cross.Magnitude < 1e-6 then return CFrame.identity end
	return CFrame.fromAxisAngle(cross.Unit, math.atan2(cross.Magnitude, axis:Dot(target)))
end

local function section(a, b, initial)
	local turn = align(initial.UpVector, (a-b).Unit)
	return C((a+b)*.5) * turn * initial.Rotation
end

local function leg(frames, suffix)
	local top, bottom, sole = frames["Thigh"..suffix], frames["Shin"..suffix], frames["Foot"..suffix]
	local hip = top * V(0,.465,0)
	local knee = top * V(0,-.465,0)
	local ankle = sole.Position
	local axis = (ankle-hip).Unit
	local bend = knee-hip
	return {
		hip=hip, ankle=ankle, axis=axis, upper=top, lower=bottom, sole=sole,
		a=(hip-knee).Magnitude, b=(knee-ankle).Magnitude,
		forward=(bend-axis*bend:Dot(axis)).Unit,
	}
end

local function solveLeg(out, suffix, chain, shift, landing, fall, t)
	local hip = chain.hip + shift
	local ankle = chain.ankle - up * landing
	local sign = if suffix=="L" then -1 else 1
	if fall and t>.398 then
		ankle+=chain.slide*ease((t-.398)/.298)
	end
	local span = ankle - hip
	local axis = span.Unit
	local distance = (chain.a^2-chain.b^2+span:Dot(span))/(2*span.Magnitude)
	local pole = chain.forward - axis * chain.forward:Dot(axis)
	local radius = math.sqrt(math.max(0,chain.a^2-distance^2))
	local center = hip + axis*distance
	if fall then
		pole=fall:knee(chain,center,axis,radius,sign,ease((t-.066)/.448))
	end
	local knee = center + pole.Unit*radius
	out["Thigh"..suffix] = section(hip, knee, chain.upper)
	out["Shin"..suffix] = section(knee, ankle, chain.lower)
	local foot = chain.sole
	if landing > 0 then
		local tilt = align(foot.UpVector, up)
		foot = C(ankle) * CFrame.identity:Lerp(tilt, landing/(chain.ankle.Y-.132)) * foot.Rotation
	end
	if fall and t>.398 then foot=C(ankle)*foot.Rotation end
	out["Foot"..suffix] = foot
end

function BreakPose.new(level, joints, event, strength)
	-- Copy values before the rig is recycled, even on a seek over several
	-- breaks in one frame. No live joint data is read during playback.
	local frames, nodes = {}, {}
	for name, group in joints do
		frames[name] = group.frame
		nodes[name] = {name=name, origin=group.frame, source=group.skin, pivot=group.pivot}
	end
	local center, impulse = V(event.x,event.y,event.z), V(event.dx,event.dy,event.dz)
	local flat = impulse*plane
	local heading = if flat.Magnitude > .001 then flat.Unit else (frames.Chest.LookVector*plane).Unit
	local wall = Flight.contact(level,event.pose.x,2.55,event.pose.z,heading.X*24,0,heading.Z*24,.48)
	local reach = math.clamp(wall*24/2.15,0,1)
	local twist = (center-frames.Chest.Position):Cross(heading).Y
	local side = if math.abs(twist) > .06 then math.sign(twist) else (if event.id%2==0 then -1 else 1)
	local self = setmetatable({
		start=frames, limbs={L=leg(frames,"L"), R=leg(frames,"R")},
		direction=heading, axis=up:Cross(heading), origin=frames.Pelvis.Position,
		hit=center, impulse=if impulse.Magnitude>.001 then impulse.Unit else heading, strength=strength,
		power=math.min(1.25,strength)*reach, side=side,
		turn=math.clamp(twist*1.29,-.47,.47)+.27*side,
		nodes=nodes, out={}, landing={},
	}, BreakPose)
	-- Keep one shoulder moving longer than the other. An overhead hit
	-- runs toward the feet, a low hit folds the legs first.
	local high, low = event.y >= 3.36, event.y < 1.85
	-- Overprint cuts through several figures at once. Preserve the fast
	-- disintegration there, and on a low break with no supporting leg.
	if not low and not event.line then
		self.fall=Fall.new(level,frames,heading,side,high,strength)
	end
	local function delay(name, seconds)
		local node = nodes[name]
		node.pose, node.delay = self, seconds/strength
	end
	delay("Head", if high then .143 else .204)
	delay("Neck", if high then .098 else .184)
	delay("Chest", if high then .224 elseif low then .21 else .188)
	delay("Pelvis", if low then .08 else .305)
	for i, suffix in leftRight do
		local extra = if i*2-3 == side then 0 else .049
		delay("UpperArm"..suffix, .226+extra)
		delay("Forearm"..suffix, .255+extra)
		delay("Hand"..suffix, .278+extra)
		delay("Thigh"..suffix, if low then .142+extra else .32+extra)
		delay("Shin"..suffix, if low then .204+extra else .36+extra)
		delay("Foot"..suffix, if low then .229+extra else .377+extra)
	end
	if self.fall then
		local contact=self.fall.contact
		self.fall:plant(self.limbs.L,-1)
		self.fall:plant(self.limbs.R,1)
		self.fall:brace(self)
		if not high then
			nodes.Head.delay=contact+.036
			nodes.Neck.delay=contact+.029
		end
		nodes.Chest.delay=contact
		nodes.Pelvis.delay=contact+.117
		for i,suffix in leftRight do
			local rest=if i*2-3==side then contact else contact+.055
			nodes["Hand"..suffix].delay=rest+.021
			nodes["Forearm"..suffix].delay=rest+.045
			nodes["UpperArm"..suffix].delay=rest+.07
			nodes["Thigh"..suffix].delay=rest+.123
			nodes["Shin"..suffix].delay=rest+.158
			nodes["Foot"..suffix].delay=rest+.185
		end
	end
	-- The partial shell is made of its own cut planes. The leading half
	-- comes away now, leaving the far half attached to the moving spine.
	local struck = if high then nodes.Head elseif low then nodes.Pelvis else nodes.Chest
	if low then
		for _, suffix in leftRight do
			for _, part in {"Thigh","Shin","Foot"} do
				local node = nodes[part..suffix]
				if (node.origin.Position-center).Magnitude < (struck.origin.Position-center).Magnitude then
					struck = node
				end
			end
		end
	end
	if low then struck.delay = math.min(struck.delay, .082/strength) end
	struck.source = nil
	struck.split = impulse + frames.Chest.RightVector * (side * .49)
	return self
end

-- Mate wedges are always on the same side of the cut.
function BreakPose:hold(name, point)
	local node = self.nodes[name]
	if node.split and (point-node.origin.Position):Dot(node.split) < -.011 then return nil end
	return node
end

-- A split reads as one opening silhouette. Opposing faces peel away
-- from the same cut, carrying a little of the original variation. A
-- broad, thick plate turns more slowly than a sliver of the same hull.
function BreakPose:scatter(point, node, velocity, spin, mass)
	local normal = self.impulse
	local offset = point-self.hit
	local radial = offset-normal*offset:Dot(normal)
	local outward = radial/math.max(.072,radial.Magnitude)
	local energy = self.strength/(1+.78*offset:Dot(offset))
	local light = 1-mass
	local turn = outward:Cross(normal)
	if not node or node.split then
		local pace = if node then .61 else 1
		local fan = normal*(3.1+5.4*energy) + outward*(2.9+4.4*energy) + up*1.72
		velocity = velocity*.44 + fan*(pace*(.44+.19*light))
		spin = spin*.33 + turn*(3.6+light*5.9)*pace
	elseif self.fall and node.delay>=self.fall.contact then
		-- At the second break the body has already reached the floor.
		-- The pieces skip out in the direction of the fall. Keep the
		-- large shapes together and let the small ones travel farther.
		local side = (point-self.origin):Dot(self.fall.across)
		local spread = self.fall.across*math.clamp(side*2,-1,1)
		local slide = self.fall.dir*(.65+light*.75) + spread*(1.25+light)
		velocity = velocity*.36 + slide + up*(.43+.84*light)
		spin = spin*.55 + slide:Cross(up)*(1.6+light)
	else
		velocity = velocity*.78 + outward*(.55+.86*light)
		spin = spin*.63 + turn*(1.8+2.1*light)
	end
	return velocity,spin
end

-- Short wedges cut obliquely through the figure. Only the exposed ends
-- catch light. The seam vanishes as soon as its surface parts.
function BreakPose:seams(debris, tint)
	local function line(name, offset, size, lead)
		debris:seam(self.nodes[name], offset, size, lead, tint)
	end
	line("Head", C(0,-.049,0)*A(.05,1.11,-.36), V(.4,.076,.56), .15)
	line("Neck", C(0,.075,0)*A(-.28,1.5,.21), V(.39,.07,.385), .135)
	line("Chest", C(.051,.11,-.131)*A(.03,1.4,.64*self.side), V(.324,.047,.628), .138)
	line("ThighL", C(.012,-.319,-.075)*A(.09,1.61,.255), V(.33,.056,.298), .23)
	line("ThighR", C(-.015,-.326,-.077)*A(.06,1.37,-.37), V(.34,.068,.306), .219)
end

function BreakPose:sample(t)
	if t <= 0 then return self.start end
	if self.time == t then return self.out end
	self.time = t
	local start, out = self.start, self.out
	local impulse = 1 - math.exp(-t*13)
	local drop = ease(t/.4)
	local lateral = self.direction * ((.35*impulse + .12*drop)*self.power)
	local height = -.49*drop
	local fall,tilt=self.fall,0
	if fall then height,lateral,tilt=fall:motion(t,impulse) end
	-- An airborne foot finishes its step. Hold the sole through the drop.
	-- Lower the hips if either chain would exceed its reach.
	for _, suffix in leftRight do
		local chain = self.limbs[suffix]
		local landing = if chain.ankle.Y > .133 then (chain.ankle.Y-.132)*ease(t/.25) else 0
		self.landing[suffix] = landing
		local span = (chain.hip + lateral - chain.ankle)*plane
		local rise = math.sqrt(math.max(0,(chain.a+chain.b-.002)^2-span:Dot(span)))
		height = math.min(height, chain.ankle.Y - landing + rise - chain.hip.Y)
	end
	local shift = lateral + up*height
	local swing = impulse * self.power
	local bend = CFrame.fromAxisAngle(self.axis, .62*swing)
	local turn = A(0, self.turn*impulse, 0)
	local spin=bend*turn*CFrame.fromAxisAngle(self.direction, self.side*.24*impulse)
	if fall then
		spin=spin:Lerp(fall.turn,tilt)
		-- Keep the spine inside the clear corridor even when the turn
		-- also rolls a shoulder. Take up the original lean gradually.
		local pitch=.30*impulse*(1-tilt)+math.pi*.5*tilt
		local target=up*math.cos(pitch)+fall.dir*math.sin(pitch)
		local axis=spin*start.Chest.UpVector
		spin=align(axis,axis:Lerp(target,ease(t/.181)).Unit)*spin
	end
	local torso = C(shift) * rotate(self.origin,spin)
	out.Pelvis = C(shift) * start.Pelvis
	out.Chest, out.Neck = torso * start.Chest, torso * start.Neck
	local trail = math.sin(math.min(t/.235,1)*math.pi)
	out.Head = torso * rotate(start.Neck.Position, CFrame.fromAxisAngle(self.axis, -.28*trail)) * start.Head
	local basis = start.Chest.Rotation
	for i, suffix in leftRight do
		local side = i*2-3
		local upper, lower, wrist = start["UpperArm"..suffix], start["Forearm"..suffix], start["Hand"..suffix]
		local shoulder, elbow = upper*V(0,.32,0), lower*V(0,.325,0)
		local a,b,h="UpperArm"..suffix,"Forearm"..suffix,"Hand"..suffix
		if not fall or not fall.arms then
			local lead = side == self.side
			local open = ease(t/(if lead then .166 else .32))
			local follow = ease((t-.031)/.25)
			local sweep = if lead then A(.60*open,-side*open*.52,side*open*1.88)
				else A(-.82*open,-side*open*.35,side*open*.38)
			local uncurl = if lead then A(-.73*follow,-side*.52*follow,side*.56*follow)
				else A(-1.1*follow,-side*.21*follow,side*.21*follow)
			local arm = torso * rotate(shoulder, basis*sweep*basis:Inverse())
			local forearm = arm * rotate(elbow, basis*uncurl*basis:Inverse())
			out[a] = arm * upper
			out[b] = forearm * lower
			out[h] = forearm * wrist * A(-.79*follow,0,side*.59*follow)
		end
		if fall then
			local base=torso*shoulder
			local mid,tip,palm=fall:arm(t,side,base,out[a],out[b],out[h])
			out[a]=section(base,mid,upper)
			out[b]=section(mid,tip,lower)
			out[h]=C(tip)*out[b].Rotation*palm
		end
		solveLeg(out, suffix, self.limbs[suffix], shift, self.landing[suffix],fall,t)
	end
	return out
end

-- Evaluate the handoff at the exact release time even across a hitch.
-- Copies of these two frames are shared by every facet of this joint.
function BreakPose:launch(node, relative)
	if not node.finish then
		node.before = self:sample(node.delay-1/120)[node.name]
		node.finish = self:sample(node.delay)[node.name]
	end
	local origin = node.finish * relative
	local velocity = (origin.Position - node.before*relative.Position)*120
	if velocity.Magnitude > 10 then velocity = velocity.Unit*10 end
	return origin, velocity
end

return BreakPose
