--!strict
-- World-time contacts for the visual debris. Between contacts, horizontal
-- velocity is constant and height follows a parabola. Solve once per arc.
local Flight = { gravity = 28 }
local infinity = math.huge

local function window(x:number, vx:number, low:number, high:number):(number,number)
	if math.abs(vx) < 1e-7 then
		if x < low or x > high then return infinity, -infinity end
		return -infinity, infinity
	end
	local a, b = (low - x) / vx, (high - x) / vx
	return math.min(a, b), math.max(a, b)
end

local function descending(height:number, speed:number): number
	local d = speed * speed + 2 * Flight.gravity * height
	if d < 0 then return infinity end
	return (speed + math.sqrt(d)) / Flight.gravity
end

local function edge(x:number, v:number, low:number, high:number): number
	if v > 0 then return (high - x) / v end
	if v < 0 then return (low - x) / v end
	return infinity
end

-- Return time and outward normal. The same room rectangles stop the
-- encounter and the debris, including the tops of the low benches.
type Room = {
	bounds:{minX:number, maxX:number, minZ:number, maxZ:number},
	walls:{{x:number, y:number?, z:number, w:number, d:number, h:number}},
}
function Flight.contact(room:Room, x:number, y:number, z:number, vx:number, vy:number, vz:number, radius:number): (number,number,number,number)
	local b = room.bounds
	local hit = descending(math.max(0, y - radius), vy)
	local nx, ny, nz = 0, 1, 0
	local endX = edge(x, vx, b.minX + radius, b.maxX - radius)
	local endZ = edge(z, vz, b.minZ + radius, b.maxZ - radius)
	if endX < hit then hit, nx, ny = math.max(0, endX), -math.sign(vx), 0 end
	if endZ < hit then hit, nx, ny, nz = math.max(0, endZ), 0, 0, -math.sign(vz) end
	for _, wall in room.walls do
		local w, d = wall.w * 0.5 + radius, wall.d * 0.5 + radius
		local x0, x1 = window(x - wall.x, vx, -w, w)
		if x0 > hit or x1 < 0 then continue end
		local z0, z1 = window(z - wall.z, vz, -d, d)
		local entry, leave = math.max(x0, z0), math.min(x1, z1)
		if entry > leave or entry >= hit or leave < 0 then continue end
		local above = y - radius - wall.h
		if entry >= 0 and above + entry * (vy - 0.5 * Flight.gravity * entry) <= 0 then
			hit, ny = entry, 0
			nx, nz = if x0 >= z0 then -math.sign(vx) else 0, if z0 > x0 then -math.sign(vz) else 0
		else
			local top = descending(above, vy)
			if top >= math.max(entry, 0) and top <= leave and top < hit then
				hit, nx, ny, nz = top, 0, 1, 0
			end
		end
	end
	return hit, nx, ny, nz
end

return Flight
