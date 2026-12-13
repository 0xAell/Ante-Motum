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

Navigation.clearPath, Navigation.makeGraph = clearPath, makeGraph
return Navigation
