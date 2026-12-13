local Trace = if script then require(script.Parent:WaitForChild("Trace")) else require("./Trace")
local Crossing = if script then require(script.Parent:WaitForChild("Crossing")) else require("./Crossing")
local slab, BODY, INF = Trace.slab, Crossing.body, math.huge
local Navigation = {}

local function length(x: number, z: number): number
	return math.sqrt(x * x + z * z)
end

-- Navigation uses the same cover as collision. Corners form a small static graph.
local function clearPath(level, x: number, z: number, tx: number, tz: number): boolean
	local dx, dz = tx - x, tz - z
	local lengthSquared = dx * dx + dz * dz
	-- Touching a surface is valid. The swept body is a rounded rectangle
	-- around the block, so a player against a face or corner is still reachable.
	local r = BODY - 1e-5
	for _, w in level.walls do
		local hw, hd = w.w / 2, w.d / 2
		local lowX, highX, lowZ, highZ = w.x - hw, w.x + hw, w.z - hd, w.z + hd
		local a, b = slab(x, dx, lowX - r, highX + r)
		local c, d = slab(z, dz, lowZ - r, highZ + r)
		local enter, leave = math.max(0, a, c), math.min(1, b, d)
		if enter > leave then continue end
		local startX, startZ = x + dx * enter, z + dz * enter
		local endX, endZ = x + dx * leave, z + dz * leave
		-- A clear segment inside the expanded box can pass through only one corner.
		local cx = if startX < lowX then lowX else highX
		local cz = if startZ < lowZ then lowZ else highZ
		if math.abs(startX - w.x) <= hw or math.abs(startZ - w.z) <= hd then return false end
		if (startX - cx) * (endX - cx) <= 0 or (startZ - cz) * (endZ - cz) <= 0 then return false end
		local t = if lengthSquared == 0 then 0 else math.clamp(((cx - x) * dx + (cz - z) * dz) / lengthSquared, enter, leave)
		if (x + t * dx - cx)^2 + (z + t * dz - cz)^2 < r * r then return false end
	end
	return true
end

local function makeGraph(level)
	local nodes = {}
	local b = level.bounds
	for _, w in level.walls do
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				local x = w.x + sx * (w.w / 2 + BODY + 0.16)
				local z = w.z + sz * (w.d / 2 + BODY + 0.16)
				if x > b.minX + BODY and x < b.maxX - BODY and z > b.minZ + BODY and z < b.maxZ - BODY
					and clearPath(level, x, z, x, z) then
					table.insert(nodes, {x = x, z = z, links = {}})
				end
			end
		end
	end
	for i, a in nodes do
		for j = i + 1, #nodes do
			local dest = nodes[j]
			if clearPath(level, a.x, a.z, dest.x, dest.z) then
				local cost = length(dest.x - a.x, dest.z - a.z)
				a.links[j], dest.links[i] = cost, cost
			end
		end
	end
	return nodes
end

-- Return the next visible corner on the shortest available route.
type Point = { x: number, z: number }
function Navigation:waypoint(e: Point, target: Point): (number, number)
	if clearPath(self.level, e.x, e.z, target.x, target.z) then return target.x, target.z end
	local costs, first, visited = {}, {}, {}
	for i, n in self.nodes do
		if clearPath(self.level, e.x, e.z, n.x, n.z) then
			costs[i], first[i] = length(n.x - e.x, n.z - e.z), i
		end
	end
	local best, result = INF, nil
	while true do
		local nearest, distance = nil, best
		for i, cost in costs do
			if not visited[i] and cost < distance then nearest, distance = i, cost end
		end
		if not nearest then break end
		visited[nearest] = true
		local n = self.nodes[nearest]
		local full = distance + length(n.x - target.x, n.z - target.z)
		if full < best and clearPath(self.level, n.x, n.z, target.x, target.z) then
			best, result = full, self.nodes[first[nearest]]
		end
		for i, step in n.links do
			if not visited[i] and distance + step < (costs[i] or INF) then
				costs[i], first[i] = distance + step, first[nearest]
			end
		end
	end
	if result then return result.x, result.z end
	return e.x, e.z
end

local SPACING, EPS = 1.65, 1e-7
-- Use the same circular footprint for standing on a block as for brushing
-- its corners. Touching only the side of a bench gives no support.
local function support(level, x, z, feet)
	local height, block = 0, nil
	if feet > 0 then
		for _, w in level.walls do
			if w.h <= height or w.h > feet + EPS then continue end
			local dx = math.max(0, math.abs(x - w.x) - w.w / 2)
			local dz = math.max(0, math.abs(z - w.z) - w.d / 2)
			if dx^2 + dz^2 < BODY^2 - EPS then height, block = w.h, w end
		end
	end
	return height, block
end

-- Clip one axis against the circular profile of each obstacle corner.
local function moveAxis(level, a, b, delta, radius, alongX, feet)
	if math.abs(delta) < EPS then return a end
	local bounds = level.bounds
	local low, high = bounds.minZ, bounds.maxZ
	if alongX then low, high = bounds.minX, bounds.maxX end
	local target = math.clamp(a + delta, low + radius, high - radius)
	for _, w in level.walls do
		if w.h <= feet + EPS then continue end
		local ca, cb, ha, hb = w.z, w.x, w.d / 2, w.w / 2
		if alongX then ca, cb, ha, hb = w.x, w.z, w.w / 2, w.d / 2 end
		local gap = math.max(0, math.abs(b - cb) - hb)
		if gap < radius then
			local reach = ha + math.sqrt(radius * radius - gap * gap)
			if delta > 0 and a <= ca - reach + EPS then
				target = math.min(target, ca - reach)
			elseif delta < 0 and a >= ca + reach - EPS then
				target = math.max(target, ca + reach)
			end
		end
	end
	return target
end

local function clipBody(a, b, target, body, horizontal)
	local ca, cb = body.z, body.x
	if horizontal then ca, cb = body.x, body.z end
	local gap = math.abs(b - cb)
	if gap >= SPACING then return target end
	local reach = math.sqrt(SPACING^2 - gap^2)
	if target > a and a <= ca - reach + EPS then return math.min(target, ca - reach) end
	if target < a and a >= ca + reach - EPS then return math.max(target, ca + reach) end
	return target
end

local function axisStep(self, actor, a, b, delta, horizontal, feet)
	local target = moveAxis(self.level, a, b, delta, BODY, horizontal, feet)
	if actor ~= self then target = clipBody(a, b, target, self, horizontal) end
	for _, other in self.enemies do
		if other ~= actor then target = clipBody(a, b, target, other, horizontal) end
	end
	return target
end

-- At a rounded corner, clipping X and Z independently can cancel both
-- components. Find the point of contact, keep the tangent part of the
-- remaining step and move the outward axis first to clear the corner.
local function move(self, actor, dx, dz)
	local x, z = actor.x, actor.z
	local level, r, feet = self.level, BODY, actor.feet or 0
	local distance2 = dx * dx + dz * dz
	if distance2 < EPS^2 then return x, z end
	for _, wall in level.walls do
		if wall.h <= feet + EPS then continue end
		local sx, sz = x - wall.x, z - wall.z
		local gx, gz = math.abs(sx) - wall.w / 2, math.abs(sz) - wall.d / 2
		if gx <= 0 or gz <= 0 or gx > r + math.abs(dx) or gz > r + math.abs(dz) then continue end
		gx, gz = math.sign(sx) * gx, math.sign(sz) * gz
		local dot = gx * dx + gz * dz
		if dot < 0 then
			local gap = gx * gx + gz * gz - r * r
			local disc = dot * dot - distance2 * gap
			if disc > 0 then
				local t = math.max(0, gap / (math.sqrt(disc) - dot))
				if t < 1 then
					local nx, nz = (gx + dx * t) / r, (gz + dz * t) / r
					local inward = (1 - t) * (nx * dx + nz * dz)
					dx, dz = dx - inward * nx, dz - inward * nz
				end
			end
		end
		if gx * dx < 0 and gz * dz > 0 then
			local nextZ = axisStep(self, actor, z, x, dz, false, feet)
			return axisStep(self, actor, x, nextZ, dx, true, feet), nextZ
		end
		break
	end
	local nextX = axisStep(self, actor, x, z, dx, true, feet)
	return nextX, axisStep(self, actor, z, nextX, dz, false, feet)
end

Navigation.support, Navigation.move, Navigation.spacing = support, move, SPACING
Navigation.clearPath, Navigation.makeGraph = clearPath, makeGraph
return Navigation
