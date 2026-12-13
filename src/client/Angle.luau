-- Frame a shot from beside its actual flight. Choose a short, continuous
-- camera track once per playback. No raycasts against decorative geometry.
local Angle = {}
local V, up = Vector3.new, Vector3.yAxis

local function inside(level, eye)
	local b = level.bounds
	if eye.X < b.minX + 0.85 or eye.X > b.maxX - 0.85
		or eye.Z < b.minZ + 0.85 or eye.Z > b.maxZ - 0.85 then return false end
	for _, wall in level.walls do
		if eye.Y < wall.h + 0.48 and math.abs(eye.X - wall.x) < wall.w * 0.5 + 0.48
			and math.abs(eye.Z - wall.z) < wall.d * 0.5 + 0.48 then return false end
	end
	return true
end

local function frame(shot)
	local pose = shot.pose
	return V(pose.x,2.28,pose.z)
end

-- Circle a single split from its leading edge through the opening cloud.
-- Test the entire move once when selecting a take. A straight track is
-- safer for long lines or when neither side of a corner has enough room.
local function orbit(plan, u)
	local radial = plan.eye - plan.target
	local turn = CFrame.Angles(0, u * plan.arc, 0)
	local dolly = (1 - 4 * u * u)
	return plan.target + turn:VectorToWorldSpace(radial) * (1 - .065*dolly) + up*(.46*u)
end

local function fits(sim, plan, aspect)
	local previous
	local tan = math.tan(math.rad(plan.fov * .5))
	local heights={-2.1,0,1.22,2.1}
	for i = 0, 16 do
		local eye = orbit(plan, i/16 - .5)
		if not inside(sim.level, eye) or previous and not sim:clearView(previous, eye) then return false end
		local view = CFrame.lookAt(eye, plan.target)
		for _, height in heights do
			local point = plan.target + up * height
			local p = view:PointToObjectSpace(point)
			local half = -p.Z * tan
			if math.abs(p.Y) > .78*half or 1.24 > .9*half*aspect or not sim:clearView(eye, point) then
				return false
			end
		end
		previous = eye
	end
	return true
end

-- Start beside the red flight, then move around its broken nose.
-- Test the sweep as well as the sight line. A narrow aisle can use a
-- shorter arc, an elevated view or a fixed position instead.
local function interception(sim,take,aspect)
	local shot=take.clash
	local center=V(shot.x,shot.y,shot.z)
	local forward=V(shot.dx-shot.incomingX,0,shot.dz-shot.incomingZ)
	forward=if forward.Magnitude>.01 then forward.Unit else -Vector3.zAxis
	local side=forward:Cross(up)
	local width=math.clamp(aspect,.43,1)
	local scale=math.clamp(shot.travel/6,.63,1)
	local function fitsArc(plan)
		local prior
		for i=0,16 do
			local eye=orbit(plan,i/16-.5)
			if eye.Y<.48 or not inside(sim.level,eye) or not sim:clearView(eye,center) then return false end
			if prior and not sim:clearView(prior,eye) then return false end
			prior=eye
		end
		return true
	end
	local plan={take=take,aspect=aspect,target=center}
	for _,arc in {1.46,.92,.39,0} do
		for _,rise in {.69,1.97,-.56} do
			for _,radius in {3.98*scale/width,3.3,2.35,1.48} do
				plan.fov=math.clamp(math.deg(2*math.atan(2.13*scale/(width*radius))),35,93)
				for _,yaw in {-.74,.37,-1.16,1.13} do
					for sign=-1,1,2 do
						plan.eye=center+side*(radius*math.cos(yaw)*sign)+forward*(radius*math.sin(yaw))+up*rise
						plan.arc=-sign*arc
						if fitsArc(plan) then return plan end
					end
				end
			end
		end
	end
	return nil
end

-- The most tightly framed track that sees the whole line wins. Head and
-- torso visibility outweigh camera height, lens and preferred direction.
function Angle.plan(sim, take, aspect)
	if take.clash then return interception(sim,take,aspect) end
	local hits = take.hits
	local first, last = frame(hits[1]), frame(hits[#hits])
	local center = (first + last) * 0.5
	local wide = take.sunburst or take.fan or take.series
	if wide then
		-- A burst or fan can reach in any direction. Fit its entire footprint and
		-- aim across its longest chord, regardless of contact order.
		local low,high = first,first
		local longest = (first-last).Magnitude
		for i,hit in hits do
			local p = frame(hit)
			low,high = low:Min(p),high:Max(p)
			for j=1,i-1 do
				local q = frame(hits[j])
				local d = (p-q).Magnitude
				if d>longest then first,last,longest=q,p,d end
			end
		end
		center = (low+high)*.5
	end
	local axis = last - first
	local length = axis.Magnitude
	if length < 0.05 then axis = V(hits[1].dx, 0, hits[1].dz) end
	axis = if axis.Magnitude < 0.05 then -Vector3.zAxis else axis.Unit
	local side = axis:Cross(up)
	local track = math.clamp(length * 0.126, 1.15, 2.67)
	local lead = if wide then 0 else math.min(0.66, length * 0.046)
	local best, bestCost = nil, math.huge
	local projected = {}
	local function try(radius, alpha, height, pan)
		local normal = side * math.cos(alpha) + axis * math.sin(alpha)
		local walk = (axis * math.cos(alpha) - side * math.sin(alpha)) * (pan * track)
		local mid = center + normal * radius + up * height
		local a, b = mid - walk * 0.5, mid + walk * 0.5
		if not inside(sim.level, a) or not inside(sim.level, mid) or not inside(sim.level, b)
			or not sim:clearView(a, b) then return end
		local cost = math.abs(math.sin(alpha) + 0.21) * (if length > 1 then 7 else 3)
			+ math.abs(height - (if wide then 4 else .72)) * (if wide then 2.8 else .47) + (if pan == 0 then 5 else 0)
		local tangent, separation = 0, math.huge
		for _, delta in {-0.5, 0, 0.5} do
			local eye = mid + walk * delta
			local view = CFrame.lookAt(eye, center + axis * (delta * lead))
			for index, hit in hits do
				local point = frame(hit)
				if not sim:clearView(eye, point) then cost += 150 end
				if not sim:clearView(eye, point + up * 1.22) then cost += 80 end
				if not sim:clearView(eye, point - up * 1.4) then cost += 6 end
				local p = view:PointToObjectSpace(point)
				if p.Z >= -1 then return end
				local x = p.X / -p.Z
				-- Impact order need not match the spacing on screen.
				for i=1,index-1 do separation=math.min(separation,math.abs(x-projected[i])) end
				projected[index]=x
				tangent = math.max(tangent, (math.abs(p.X) + 1.4) / (-p.Z * 0.86 * aspect),
					(math.abs(p.Y) + 2.67) / (-p.Z * 0.76))
			end
		end
		local angle = math.deg(2 * math.atan(tangent))
		local fov = math.clamp(angle, 36, 89)
		cost += math.abs(angle - fov) * 1.9 + math.abs(angle - 55) * 0.13
		if take.fan or take.series then cost += math.max(0,.56-separation/tangent)*57
		elseif #hits > 1 then cost += math.max(0, 0.42 - separation / tangent) * 32 end
		if cost < bestCost then
			bestCost = cost
			best = {eye = mid, walk = walk, target = center, lead = axis * lead, fov = fov}
		end
	end
	local ideal = math.max(6.6, (length/2 + 1.6) / (0.52 * aspect))
	for _, radius in {ideal, ideal*0.77, ideal*1.24, 7.2, 4.8} do
		for _, degree in {-16, 196, 0, 180, -38, 218, 34, 146, -62, 242, 62, 118} do
			for _, rise in {0.94, 3.98, -0.59} do
				try(radius, math.rad(degree), rise, 1)
			end
		end
	end
	-- On a phone the ideal broadside distance may be far outside the
	-- building. Look along the flight from above and offset the lens to
	-- keep the overlapping figures separated in depth.
	if #hits > 1 and (aspect < 1 or bestCost > 24) then
		for _, padding in {10.3, 7.2, 4.5, 14.1} do
			for _, degree in {-71, 251, -80, 260, 71, 109, 80, 100, -58, 238, 58, 122} do
				try(length * 0.5 + padding, math.rad(degree), 4.17, 0.58)
			end
		end
	end
	-- A narrow aisle may admit only a stationary camera.
	if not best or bestCost >= 80 then
		for n = 1, 12 do try(3.8, math.pi * n / 6, 4.19, 0) end
	end
	if not best then return nil end
	best.take, best.aspect = take, aspect
	if #hits == 1 then
		local start = best.eye
		-- Move the whole arc toward the shooter to clear the edge of a
		-- column before shortening it. Preserve the best linear fallback.
		local sign = if side:Dot(start - center) < 0 then -1 else 1
		for _, arc in {1.23, .78, .46} do
			best.arc = arc * sign
			for _, offset in {0, .34, .72, -.53} do
				local turn = CFrame.Angles(0, -sign * offset, 0)
				best.eye = center + turn:VectorToWorldSpace(start - center)
				if fits(sim, best, aspect) then return best end
			end
		end
		best.eye, best.arc = start, nil
	end
	return best
end

function Angle.sample(plan, time, steady)
	local take = plan.take
	local t = math.clamp((time - take.start) / math.max(0.001, take.finish - take.start), 0, 1)
	if take.clash then
		-- Give the orbit more of its sweep near the slowed frames.
		-- Evaluate on the tape, so scrubbing and pausing agree.
		local function sweep(at)
			local d=at-take.impact
			return d+.156*math.atan(d/.042)
		end
		local start=sweep(take.start)
		t=math.clamp((sweep(time)-start)/math.max(.001,sweep(take.finish)-start),0,1)
	end
	local u = if steady then 0 else t * t * (3 - 2 * t) - 0.5
	if plan.arc then return CFrame.lookAt(orbit(plan, u), plan.target), plan.fov end
	return CFrame.lookAt(plan.eye + plan.walk * u, plan.target + plan.lead * u), plan.fov
end

-- Rotate the chosen shot about the center of the lens. A player can
-- wind a still backwards without changing that framing. Stay inside
-- the room, on the same side of cover, with every subject in frame.
local function clear(sim,plan,view,previous,fov)
	local eye=view.Position
	if eye.Y<.42 or not inside(sim.level,eye) or not sim:clearView(previous,eye) then return false end
	if plan.take.clash then return sim:clearView(eye,plan.target) end
	local tangent=math.tan(math.rad(fov*.5))
	for _,hit in plan.take.hits do
		local p=frame(hit)
		if not sim:clearView(eye,p) or not sim:clearView(eye,p+up*1.16) then return false end
		for _,dy in {-1.97,1.93} do
			local q=view:PointToObjectSpace(p+up*dy)
			local half=-q.Z*tangent
			if math.abs(q.Y)>.94*half or math.abs(q.X)+.58>.96*half*plan.aspect then return false end
		end
	end
	return true
end

function Angle.compose(plan,sim,still,time,steady)
	if not still then return Angle.sample(plan,time,steady) end
	local turn=still.turn
	still.turn=0
	if turn~=0 and not still.anchor then still.anchor=time end
	if not still.anchor then return Angle.sample(plan,time,steady) end
	if plan~=still.plan then
		still.plan=plan
		still.view,still.fov=Angle.sample(plan,still.anchor,steady)
		local base=still.view
		still.pivot=base.Position+base.LookVector*(plan.target-base.Position):Dot(base.LookVector)
		still.bearing=0
		still.base=base
	end
	-- Small sweeps rather than a single endpoint test. An abrupt swipe
	-- cannot cut through a pillar, even when its endpoint is clear.
	turn=math.clamp(turn,-math.pi,math.pi)
	if math.abs(turn)>1e-6 then
		local pivot=still.pivot
		local steps=math.ceil(math.abs(turn)/.032)
		local stride=turn/steps
		for _=1,steps do
			local theta=still.bearing+stride
			local pose=CFrame.new(pivot)*CFrame.Angles(0,theta,0)*CFrame.new(-pivot)*still.base
			if not clear(sim,plan,pose,still.view.Position,still.fov) then break end
			still.bearing,still.view=theta,pose
		end
	end
	return still.view,still.fov
end

return Angle
