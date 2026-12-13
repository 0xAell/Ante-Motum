-- One solver for live contacts and the sight. This module only reads
-- the room. Combat owns the actual exchange and its rewards.
local Trace = if script then require(script.Parent:WaitForChild("Trace")) else require("./Trace")
local bodyAt,solidAt,firstEnemy=Trace.bodyAt,Trace.solidAt,Trace.firstEnemy
local EPS,INF=1e-7,math.huge
local BODY,HEADROOM=.93,.42
local OUTGOING_SPEED=95
local Crossing={body=BODY,headroom=HEADROOM,outgoing=OUTGOING_SPEED}

local function playerAt(self, shot, vx, vy, vz, fraction, from)
	local dx, dz = self.x - self.previousX, self.z - self.previousZ
	local eye, feet = self.eye - self.previousEye, self.feet - self.previousFeet
	return bodyAt(shot.x, shot.y, shot.z, vx - dx * fraction, vy, vz - dz * fraction,
		self.previousX + dx * from, self.previousZ + dz * from,
		BODY, self.previousEye + eye * from + HEADROOM, eye * fraction,
		self.previousFeet + feet * from + 0.15, feet * fraction)
end

-- The two vertical fronts travel in opposite directions. Solve in each
-- moving plane's frame, testing lateral position at the crossing rather
-- than at the end of the tick. All distances are in room time.
local function crossing(lane,radius:number,travel:number,x:number,z:number,vx:number,vz:number): (number,number)
	for sign=-1,1,2 do
		local dz=sign*travel-vz
		if math.abs(dz)<EPS then continue end
		local t=(z-lane.z-sign*radius)/dz
		if t>=-EPS and t<=1+EPS and math.abs(x+vx*t-lane.x)<=lane.half then
			return math.clamp(t,0,1),sign
		end
	end
	return INF,0
end

local function caught(self,s,vx:number,vy:number,vz:number,from:number,span:number,preview:number?): number
	local first=INF
	if not self.surges then return first end
	local dt=self.worldTime-self.previousTime
	local duration=preview or dt*span
	local start=if preview then self.worldTime else self.previousTime+from*dt
	for _,lane in self.surges do
		if not preview and lane.birth>=self.worldTime then continue end
		local age=start-lane.birth
		local t=crossing(lane,lane.speed*age,lane.speed*duration,s.x,s.z,vx,vz)
		if t<first and s.y+t*vy<=lane.y and (not preview or age+duration*t<=lane.duration) then first=t end
	end
	return first
end

-- Solve relative motion over one step. At full speed opposing shots can
-- pass through each other between two ticks even at 120 Hz.
type Shot = { id: number, x: number, y: number, z: number, dx: number, dy: number, dz: number, hostile: boolean, enemyId: number?, overprint: boolean?, zenith:number? }
local function meeting(a: Shot, b: Shot, outgoing: number, incoming: number): number?
	local x, y, z = a.x - b.x, a.y - b.y, a.z - b.z
	local vx = a.dx * outgoing - b.dx * incoming
	local vy = a.dy * outgoing - b.dy * incoming
	local vz = a.dz * outgoing - b.dz * incoming
	local approach = -(x * vx + y * vy + z * vz)
	if approach <= 0 then return nil end
	local gap = x*x + y*y + z*z - 0.27^2
	if gap <= 0 then return 0 end
	local discriminant = approach^2 - (vx*vx + vy*vy + vz*vz) * gap
	if discriminant < 0 then return nil end
	local t = gap / (approach + math.sqrt(discriminant))
	return if t <= 1 then t else nil
end

local function crossingPoint(self, a: Shot, b: Shot, da: number, db: number, fraction: number, from: number, preview: number?)
	local ax, ay, az = a.dx * da, a.dy * da, a.dz * da
	local bx, by, bz = b.dx * db, b.dy * db, b.dz * db
	local x, y, z = a.x + ax, a.y + ay, a.z + az
	local dx, dy, dz = b.x + bx - x, b.y + by - y, b.z + bz - z
	-- A body or wall reached first owns the impact. Also reject contact across thin cover.
	if solidAt(self.level, a.x, a.y, a.z, ax, ay, az) < INF
		or solidAt(self.level, b.x, b.y, b.z, bx, by, bz) < INF
		or solidAt(self.level, x, y, z, dx, dy, dz) < INF
		or playerAt(self, b, bx, by, bz, fraction, from) < INF
		or (self.surges and caught(self,b,bx,by,bz,from,fraction,preview)<INF)
		or (not a.overprint and firstEnemy(self, a.x, a.y, a.z, ax, ay, az, INF, nil, nil, fraction, from) < INF)
		or firstEnemy(self, b.x, b.y, b.z, bx, by, bz, INF, nil, b.enemyId, fraction, from) < INF then return end
	return x+dx*.5,y+dy*.5,z+dz*.5
end

-- A read-only sight check for the next direct ray. Use the same
-- continuous intersections as the tick, with the room in its current
-- pose. A change of stance or an intervening shot can change the result.
function Crossing:interception(dir)
	if not self.level.volley or self.phase~="play" or self.recovery>EPS or self.draw>0
		or self.winding>0 or self.marks or not next(self.shots) then return nil end
	local pulse=self.weapon=="pulse"
	if self.weapon=="noon" then
		if (self.zenith or self.solar)==0 then return nil end
	elseif self.ammo==0 and not (pulse and self.chord==3) then return nil end
	local ray: Shot? = nil
	local selected,soonest=nil,.26
	for _,b in self.shots do
		if not b.hostile then continue end
		if not ray then
			ray={x=self.x,y=self.eye,z=self.z,dx=dir.x,dy=dir.y,dz=dir.z,hostile=false,id=0,
				overprint=(pulse and self.overprint) or (self.weapon=="prism" and self.corona)}
		end
		local path=assert(ray)
		local t=meeting(path,b,OUTGOING_SPEED,self.incomingSpeed)
		if not t or t>soonest or (t==soonest and selected and selected.id<b.id) then continue end
		if not crossingPoint(self,path,b,OUTGOING_SPEED*t,self.incomingSpeed*t,0,1,t) then continue end
		-- A ray already in flight can reach this point ahead of us.
		local spoken=false
		for _,other in self.shots do
			if other.hostile then continue end
			local prior=meeting(other,b,OUTGOING_SPEED,self.incomingSpeed)
			if prior and prior<=t and crossingPoint(self,other,b,OUTGOING_SPEED*prior,self.incomingSpeed*prior,0,1,prior) then
				spoken=true
				break
			end
		end
		if not spoken then selected,soonest=b,t end
	end
	return selected
end

Crossing.playerAt,Crossing.sweep,Crossing.caught=playerAt,crossing,caught
Crossing.point=crossingPoint

type Contact = { a: Shot, b: Shot, t: number }
function Crossing:contacts(outgoing:number,incoming:number): {Contact}?
	local contacts: {Contact}? = nil
	for _, a in self.shots do
		if a.hostile then continue end
		for _, b in self.shots do
			if not b.hostile then continue end
			local t = meeting(a, b, outgoing, incoming)
			if t then
				local pairs: {Contact} = contacts or {}
				contacts = pairs
				table.insert(pairs, {a = a, b = b, t = t})
			end
		end
	end
	if not contacts then return nil end
	table.sort(contacts, function(a, b)
		if a.t ~= b.t then return a.t < b.t end
		if a.a.id ~= b.a.id then return a.a.id < b.a.id end
		return a.b.id < b.b.id
	end)
	return contacts
end

return Crossing
