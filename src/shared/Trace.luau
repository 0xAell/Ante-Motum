-- The sight, replay camera and moving shots all use this geometry.
local Trace = {}
local INF, EPS = math.huge, 1e-7
local PRECISION_Y = 3.47

-- A small suspended gem is separate from the body. The rim is decorative.
-- The client places the visible core at this center, independent of the
-- head's sway. Elite figures need room for wings and orbiting plates.
Trace.crownRadius = .205
function Trace.crownHeight(armored:boolean): number
	return if armored then 5.26 else 4.68
end

local function gemAt(e,x:number,y:number,z:number,vx:number,vy:number,vz:number): number
	local dy=y-Trace.crownHeight(e.armor~=nil)
	local r=Trace.crownRadius
	if math.min(dy,dy+vy)>r or math.max(dy,dy+vy)<-r then return INF end
	local dx,dz=x-e.x,z-e.z
	local gap=dx*dx+dy*dy+dz*dz-r*r
	if gap<=0 then return 0 end
	local along=-(dx*vx+dy*vy+dz*vz)
	if along<=0 then return INF end
	local disc=along*along-(vx*vx+vy*vy+vz*vz)*gap
	if disc<0 then return INF end
	local t=gap/(along+math.sqrt(disc))
	return if t<=1 then t else INF
end

-- Intervals on a finite segment. The nearest solid always wins a tie with a body.
local function slab(origin: number, delta: number, low: number, high: number): (number, number)
	if math.abs(delta) < EPS then
		if origin < low or origin > high then return INF, -INF end
		return -INF, INF
	end
	local a, b = (low - origin) / delta, (high - origin) / delta
	return math.min(a, b), math.max(a, b)
end

local function solidAt(level, x: number, y: number, z: number, vx: number, vy: number, vz: number)
	local b = level.bounds
	local _, endX = slab(x, vx, b.minX, b.maxX)
	local _, endZ = slab(z, vz, b.minZ, b.maxZ)
	local hit = math.min(endX, endZ)
	local axis = if endX <= endZ then 1 else 3
	if vy < 0 and -y / vy <= hit then hit, axis = -y / vy, 2 end
	for _, w in level.walls do
		local a, d = slab(x, vx, w.x - w.w / 2, w.x + w.w / 2)
		local b1, e = slab(z, vz, w.z - w.d / 2, w.z + w.d / 2)
		local c, f = slab(y, vy, 0, w.h)
		local enter, leave = math.max(0, a, b1, c), math.min(d, e, f)
		if enter <= leave and enter < hit then
			hit = enter
			axis = if a >= b1 and a >= c then 1 elseif b1 >= c then 3 else 2
		end
	end
	if hit < 0 or hit > 1 then return INF, 0, 0, 0 end
	if axis == 1 then return hit, -math.sign(vx), 0, 0 end
	if axis == 2 then return hit, 0, -math.sign(vy), 0 end
	return hit, 0, 0, -math.sign(vz)
end

-- The replay camera uses the same cover as a moving shot.
function Trace:clearView(a, b)
	return solidAt(self.level, a.X, a.Y, a.Z, b.X - a.X, b.Y - a.Y, b.Z - a.Z) == INF
end

local function bodyAt(x: number, y: number, z: number, vx: number, vy: number, vz: number, cx: number, cz: number,
	r: number, topY: number?, topChange: number?, baseY: number?, baseChange: number?): number
	local ox, oz = x - cx, z - cz
	local a = vx * vx + vz * vz
	local b = ox * vx + oz * vz
	local c = ox * ox + oz * oz - r * r
	local near, far = -INF, INF
	if a < EPS then
		if c > 0 then return INF end
	else
		local det = b * b - a * c
		if det < 0 then return INF end
		local root = math.sqrt(det)
		near, far = (-b - root) / a, (-b + root) / a
	end
	-- A jump moves both ends of the body. Ducking only moves the top.
	local bottom, under = slab(y, vy - (baseChange or 0), baseY or 0.15, INF)
	local first, last = slab(y, vy - (topChange or 0), -INF, topY or 4.14)
	local enter = math.max(0, bottom, first, near)
	return if enter <= math.min(1, under, last, far) then enter else INF
end

local function bypass(gun,frame,zenith,y)
	return gun=="triptych" or (zenith and zenith%2==0)
		or ((frame==2 or gun=="noon") and y>=PRECISION_Y)
end

-- A running figure is wider at the feet than one standing still. The head
-- follows the lean of the rig. A wide contact envelope is reserved for melee
-- and thrown objects, where a near graze should still count as a knock.
local function figureAt(e, x:number, y:number, z:number, vx:number, vy:number, vz:number, crowns:boolean?): (number,boolean)
	local lo, hi = math.min(y, y + vy), math.max(y, y + vy)
	local t = INF
	if lo <= 1.78 then
		t = bodyAt(x, y, z, vx, vy, vz, e.x, e.z, 0.58 + 0.24 * e.motion, 1.78, 0, 0.03)
	end
	if hi >= 1.62 and lo <= 3.4 then
		t = math.min(t, bodyAt(x, y, z, vx, vy, vz, e.x, e.z, 0.78, 3.4, 0, 1.62))
	end
	if hi >= 3.2 then
		local hit = math.clamp(e.stagger / 0.55, 0, 1)
		local flinch = math.clamp((e.stagger - 1.03) / 0.32, 0, 1)
		local lean = 0.19 + math.max(e.windup, e.recoil) * 0.2 - 0.28 * hit - 0.34 * flinch
		local cx, cz = e.x + math.sin(e.yaw) * lean, e.z - math.cos(e.yaw) * lean
		t = math.min(t, bodyAt(x, y, z, vx, vy, vz, cx, cz, 0.44, 4.09 - 0.12 * hit, 0, 3.2))
	end
	if crowns and e.halo then
		local at=gemAt(e,x,y,z,vx,vy,vz)
		if at<t then return at,true end
	end
	return t,false
end

-- Count only aligned silhouettes in the present pose. Glass is permeable.
-- This readout never turns the shot or predicts future movement.
function Trace:alignment(dir)
	if not self.level.volley or self.phase~="play" or self.marks then return 0,nil end
	local x, y, z = self.x, self.eye, self.z
	local vx, vy, vz = dir.x * 100, dir.y * 100, dir.z * 100
	local limit = solidAt(self.level, x, y, z, vx, vy, vz)
	local count,near,first,crown=0,limit,nil,false
	for _,e in self.enemies do
		local t,gem=figureAt(e,x,y,z,vx,vy,vz,true)
		if t<limit then count+=1 end
		if t<near then near,first,crown=t,e,gem end
	end
	if not first then return 0,nil end
	local height=y+near*vy
	local piercing=(self.overprint and self.weapon=="pulse") or (self.corona and self.weapon=="prism")
	local blocked=not crown and first.halo and not piercing and not bypass(self.weapon,self.item and self.item.frame,self.zenith,height)
	-- The outer-ray cue counts unique, exposed silhouettes only.
	local contact = if crown then "crown" elseif blocked then "halo" elseif height>=PRECISION_Y then "precision" else "body"
	return if piercing then count else 0, contact, if blocked then nil else first.id
end

local function firstEnemy(self, x: number, y: number, z: number, vx: number, vy: number, vz: number,
	maxT: number, radius: number?, owner: number?, fraction: number?, from: number?, crowns: boolean?)
	local selected, crown = nil, false
	for _, e in self.enemies do
		if e.id == owner then continue end
		-- Sweep in the moving figure's frame. Queries about the current
		-- pose omit the fraction and treat the figure as stationary.
		local dx = if fraction and e.lastX then e.x - e.lastX else 0
		local dz = if fraction and e.lastZ then e.z - e.lastZ else 0
		local t,gem
		if radius then
			t,gem=bodyAt(x,y,z,vx,vy,vz,e.x,e.z,radius),false
		else
			t,gem=figureAt(e, x + dx * (1 - (from or 0)), y, z + dz * (1 - (from or 0)),
				vx - dx * (fraction or 0), vy, vz - dz * (fraction or 0),crowns)
		end
		if t < maxT then maxT, selected, crown = t,e,gem end
	end
	return maxT, selected, crown
end

-- The guide and the moving pulse use the same corner tie-break and small
-- separation from a surface. The guide only knows the current poses.
local function reflect(dx, dy, dz, nx, ny, nz)
	local dot = 2 * (dx * nx + dy * ny + dz * nz)
	return dx - dot * nx, dy - dot * ny, dz - dot * nz
end

local OFFSET = 0.0001
function Trace:bankPath(dir)
	if self.weapon ~= "bank" or self.phase ~= "play" then return nil end
	local x, y, z = self.x, self.eye, self.z
	local vx, vy, vz = dir.x * 100, dir.y * 100, dir.z * 100
	local t, nx, ny, nz = solidAt(self.level, x, y, z, vx, vy, vz)
	if t == INF or firstEnemy(self, x, y, z, vx, vy, vz, t, nil,nil,nil,nil,self.level.volley) < t then return nil end
	x, y, z = x + vx*t + nx*OFFSET, y + vy*t + ny*OFFSET, z + vz*t + nz*OFFSET
	vx, vy, vz = reflect(vx, vy, vz, nx, ny, nz)
	local limit = math.min(1, (solidAt(self.level, x, y, z, vx, vy, vz)))
	local reach, e = firstEnemy(self, x, y, z, vx, vy, vz, limit, nil,nil,nil,nil,self.level.volley)
	return {x = x, y = y, z = z, ex = x + reach*vx, ey = y + reach*vy, ez = z + reach*vz,
		target = if e then e.id else nil}
end

Trace.slab, Trace.solidAt, Trace.bodyAt = slab, solidAt, bodyAt
Trace.firstEnemy, Trace.bypass, Trace.precisionY = firstEnemy, bypass, PRECISION_Y
Trace.reflect, Trace.offset = reflect, OFFSET
return Trace
