-- The last half step after a hit. Work in room seconds and solve from
-- the copied start pose so paused time and replay seeks need no physics
-- history. This module only drives the visible shell.
local shared=game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum")
local Flight=require(shared:WaitForChild("Flight"))
local Fall={}
Fall.__index=Fall
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local up,flat=Vector3.yAxis,V(1,0,1)

local function ease(t)
	local s=math.clamp(t,0,1)
	return s*s*(3-2*s)
end

local function strideClear(start,dir,across)
	for _,suffix in {"L","R"} do
		local leg=start["Thigh"..suffix]
		local step=start["Foot"..suffix].Position-leg*V(0,.465,0)
		-- Never bring the hips down on top of a planted ankle. A
		-- stagger across the stride leaves room for the knee to bend.
		if step:Dot(dir)>.265 and math.abs(step:Dot(across))<.505 then return false end
	end
	return true
end

-- Sweep a shoulder-width corridor near the floor. Try the glancing
-- directions in pairs before letting a cramped figure break in place.
local function path(level,p,heading,side,start)
	for _,turn in {0,.39,-.39,.79,-.79,1.24,-1.24,1.6,-1.6,2.01,-2.01} do
		local dir=A(0,side*turn,0)*heading
		if not strideClear(start,dir,up:Cross(dir)) then continue end
		local distance=Flight.contact(level,p.X,.96,p.Z,dir.X*64,0,dir.Z*64,.61)*64
		if distance>2.73 then return dir end
	end
	return nil
end

function Fall.new(level,start,heading,side,high,strength)
	local p=start.Pelvis.Position
	local dir=path(level,p,heading,side,start)
	if not dir then return nil end
	local across=up:Cross(dir)
	if across:Dot(start.Chest.RightVector)<0 then across=-across end
	local delay=(if high then .141 else .104)/strength
	local distance=math.max(.1,p.Y-.364)
	local ground=delay+math.sqrt(2*distance/Flight.gravity)
	local contact=ground+.061
	local tight={}
	for _,sign in {-1,1} do
		local q=p+dir*1.27
		local sideDir=across*sign
		local space=Flight.contact(level,q.X,.91,q.Z,sideDir.X*64,0,sideDir.Z*64,.22)*64
		tight[sign]=space<1.86
	end
	local target=CFrame.fromMatrix(Vector3.zero,across,dir)*A(0,.126*side,0)
	return setmetatable({
		level=level,tight=tight,dir=dir,across=across,side=side,delay=delay,distance=distance,
		ground=ground,contact=contact,turn=target*start.Chest.Rotation:Inverse(),
	},Fall)
end

-- The hips land first. A short second arc follows that contact while
-- the rotating shoulder is still on its way down.
function Fall:motion(t,impulse)
	local age=math.max(0,t-self.delay)
	local sink=math.min(self.distance,.5*Flight.gravity*age^2)
	local bounce=math.clamp(t-self.ground,0,.128)
	local height=-sink+.5*Flight.gravity*bounce*(.128-bounce)
	local tilt=ease((t-.07)/(self.contact-.07))
	local shift=self.dir*(.21*impulse+.473*tilt)
	return height,shift,tilt
end

-- Project a joint onto the permitted side of a plane while keeping
-- the length of the link. Use the old tangent at a perpendicular hit.
local function trim(delta,normal,minimum,tangent)
	local d=delta:Dot(normal)
	if d>=minimum then return delta end
	local along=delta-normal*d
	if along.Magnitude<.0001 then
		along=tangent-normal*tangent:Dot(normal)
		if along.Magnitude<.0001 then along=normal:Cross(V(.57,.68,.46)) end
	end
	local n=math.min(minimum,delta.Magnitude)
	return along.Unit*math.sqrt(math.max(0,delta:Dot(delta)-n*n))+normal*n
end

-- Keep an elbow, knuckles and a trailing knee off the floor. Solid
-- cover clips a reach at the side of a bench, even during a long step.
local function reach(level,base,delta,pad,tangent)
	local function side(nx,nz,gap)
		local normal=V(nx,0,nz)
		if delta:Dot(normal)<gap then delta=trim(delta,normal,gap,tangent) end
	end
	local b=level.bounds
	side(1,0,b.minX+pad-base.X)
	side(-1,0,base.X-b.maxX+pad)
	side(0,1,b.minZ+pad-base.Z)
	side(0,-1,base.Z-b.maxZ+pad)
	for _,w in level.walls do
		local dx,dz=base.X-w.x,base.Z-w.z
		local ax,az=math.abs(dx)-.5*w.w,math.abs(dz)-.5*w.d
		if math.max(ax,az)>pad+.66 then continue end
		-- Start tucking before the elbow drops level with the top.
		-- Approaching a bench from above must not flip the hand from
		-- its far side to its near side on one frame.
		local space=pad-math.max(0,base.Y-w.h-pad-.486)
		if ax>0 or az>0 then
			if ax>az then side(math.sign(dx),0,space-ax)
			else side(0,math.sign(dz),space-az) end
		elseif base.Y>=w.h+pad then
			delta=trim(delta,up,w.h+pad-base.Y,tangent)
		end
	end
	return base+trim(delta,up,pad-base.Y,tangent)
end

-- Choose a fixed great-circle arc for each link at the end of the
-- initial flinch. Opposed directions otherwise produce a sudden flip
-- midway between the incoming swing and the bracing pose.
local function arc(frame,goal,tuck)
	local from=-frame.UpVector
	local dot=math.clamp(from:Dot(goal),-1,1)
	local tangent=goal-from*dot
	if tangent.Magnitude<.001 then tangent=frame.RightVector end
	-- Near a side wall, an arc straight through the wall normal
	-- leaves no tangent to slide along. Curve around that pole on
	-- the same side as the original swing.
	local bend
	if tuck then
		local normal=from:Cross(tangent.Unit)
		local axis=if math.abs(normal.X)<math.abs(normal.Z) then Vector3.xAxis else Vector3.zAxis
		local plane=normal:Dot(axis)
		local start,finish=from:Dot(axis),goal:Dot(axis)
		if math.abs(plane)<.44 and tangent:Dot(axis)*(start-dot*finish)>0 then
			local sign=if plane*(start+finish)>0 then -1 else 1
			bend=normal*(sign*(.52-math.abs(plane)))
		end
	end
	return {frame=frame,from=from,tangent=tangent.Unit,angle=math.acos(dot),bend=bend}
end

local function along(link,t)
	local a=t*link.angle
	local dir=link.from*math.cos(a)+link.tangent*math.sin(a)
	if link.bend then return (dir+link.bend*math.sin(t*math.pi)).Unit end
	return dir
end

local flinch=.066
function Fall:brace(pose)
	local sample=pose:sample(flinch)
	self.arms={}
	for _,side in {-1,1} do
		local suffix=if side==-1 then "L" else "R"
		local axis=self.across*side
		local lead,tuck=side==self.side,self.tight[side]
		local upper=(axis+self.dir*(if lead then .31 else -.65)-up*.24).Unit
		local lower=(axis*.61+self.dir*(if lead then .9 else -.69)-up*.14).Unit
		if tuck then
			upper=(axis*.086-self.dir-up*.205).Unit
			lower=(-axis*.025-self.dir-up*.085).Unit
		end
		local start=pose.start
		local a,b=start["UpperArm"..suffix],start["Forearm"..suffix]
		local top,bottom=sample["UpperArm"..suffix],sample["Forearm"..suffix]
		self.arms[side]={
			fromUpper=arc(a,-top.UpVector),fromLower=arc(b,-bottom.UpVector),
			fromPalm=b.Rotation:Inverse()*start["Hand"..suffix].Rotation,
			upper=arc(top,upper,tuck),lower=arc(bottom,lower,tuck),palm=bottom.Rotation:Inverse()*sample["Hand"..suffix].Rotation,
			span=if tuck then .286 else self.contact-flinch-(if lead then .055 else .013),
		}
	end
end

function Fall:arm(t,side,shoulder,top,bottom,hand)
	local anchor=self.arms and self.arms[side]
	local axis=self.across*side
	local upper,lower,palm
	if anchor and t<flinch then
		-- Start exactly in the inherited pose, even when a glove is
		-- already brushing a wall. Interpolate to the corrected pose.
		local u=ease(t/flinch)
		local elbow=shoulder+along(anchor.fromUpper,u)*.64
		local wrist=elbow+along(anchor.fromLower,u)*.65
		return elbow,wrist,anchor.fromPalm:Lerp(anchor.palm,u)
	elseif anchor then
		local settle=ease((t-flinch)/anchor.span)
		upper,lower=along(anchor.upper,settle),along(anchor.lower,settle)
		palm=anchor.palm
	else
		-- During brace(), take a single sample of the free swing.
		upper,lower=-top.UpVector,-bottom.UpVector
		palm=bottom.Rotation:Inverse()*hand.Rotation
	end
	local elbow=reach(self.level,shoulder,upper*.64,.174,axis)
	local wrist=reach(self.level,elbow,lower*.65,.167,axis)
	return elbow,wrist,palm
end

-- Parallel transport keeps the knee pole continuous when the hip
-- passes over a foot. Projecting a fixed vector can flip it by 180°.
local function transport(a,b,v)
	local axis=a:Cross(b)
	local tilt=axis:Cross(v)
	return v+tilt+axis:Cross(tilt)/(1+a:Dot(b))
end

function Fall:plant(chain,sign)
	local goal=chain.hip-self.dir*(.597+.16*sign*self.side)+self.across*(sign*.19)
	local slip=(goal-chain.ankle)*flat
	local a=chain.ankle
	local stop=Flight.contact(self.level,a.X,.93,a.Z,slip.X*64,0,slip.Z*64,.235)
	chain.slide=slip*math.min(1,stop*64)
	local aim=up*.83+self.across*(sign*.57)
	local twist=transport(-self.dir,chain.axis,aim.Unit)
	chain.bend=math.atan2(chain.axis:Dot(chain.forward:Cross(twist)),chain.forward:Dot(twist))
end

-- A knee stays on the circle defined by the two fixed-length bones.
-- Pick the nearer feasible bend when the original pole meets the floor.
function Fall:knee(chain,center,axis,radius,sign,turn)
	local swung=CFrame.fromAxisAngle(chain.axis,chain.bend*turn)*chain.forward
	local pole=transport(chain.axis,axis,swung)
	local vertical=up-axis*axis.Y
	local h=vertical.Magnitude
	if radius*h<.0001 or center.Y+radius*pole.Y>=.195 then return pole end
	local high=vertical/h
	local tangent=axis:Cross(high)
	local side=pole:Dot(tangent)
	if math.abs(side)<.0001 then side=self.across:Dot(tangent)*sign end
	local lift=math.clamp((.195-center.Y)/(radius*h),-1,1)
	return high*lift+tangent*((if side<0 then -1 else 1)*math.sqrt(1-lift*lift))
end

return Fall
