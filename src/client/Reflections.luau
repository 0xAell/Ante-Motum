-- A short streak in the waxed floor or on a counter gives the nearest
-- red flight a place in the room. The reflection follows the eye even
-- when the flight is frozen. No dynamic light or screen flash is needed.
local Trace=require(game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum"):WaitForChild("Trace"))
local Reflections={}
Reflections.__index=Reflections
local V=Vector3.new
local min,abs=math.min,math.abs
local hot,spent=Color3.fromRGB(255,62,33),Color3.fromRGB(255,163,66)
local warm=Color3.fromRGB(255,220,172)

local function clear(level,a,b)
	return Trace.solidAt(level,a.X,a.Y,a.Z,b.X-a.X,b.Y-a.Y,b.Z-a.Z)==math.huge
end

-- Intersect the line to the virtual image with the polished plane.
-- A cabinet can block either leg of the reflected path. Clip even the
-- soft outer edge to the top, including when viewed along a diagonal.
local function plane(level,eye,point,forward,h,cx,cz,w,d)
	if eye.Y<=h+.045 or point.Y<=h+.045 then return end
	local fraction=(eye.Y-h)/(eye.Y+point.Y-2*h)
	local x=eye.X+(point.X-eye.X)*fraction
	local z=eye.Z+(point.Z-eye.Z)*fraction
	local dx,dz=w*.5-abs(x-cx),d*.5-abs(z-cz)
	if min(dx,dz)<.075 then return end
	local center=V(x,h+.008,z)
	if not clear(level,eye,center) or not clear(level,point,center) then return end
	local width=min(.214,min(dx,dz)*.68)
	local span=min(1.31,(dx-width)/math.max(.001,abs(forward.X)),(dz-width)/math.max(.001,abs(forward.Z)))
	if span<.1 then return end
	return center,span,width
end

local function locate(level,eye,point,forward)
	for _,w in level.walls do
		local center,span,width=plane(level,eye,point,forward,w.h,w.x,w.z,w.w,w.d)
		if center then return center,span,width end
	end
	local b=level.bounds
	return plane(level,eye,point,forward,0,(b.minX+b.maxX)*.5,(b.minZ+b.maxZ)*.5,b.maxX-b.minX,b.maxZ-b.minZ)
end

local function create(parent)
	local p=Instance.new("Part")
	p.Name="Reflected light"
	p.Shape=Enum.PartType.Cylinder
	p.Material=Enum.Material.Neon
	p.Anchored,p.CanTouch,p.CanCollide,p.CanQuery=true,false,false,false
	p.CastShadow=false
	p.Parent=parent
	return p
end

function Reflections.new(parent,level)
	return setmetatable({parent=parent,level=level,bands={}},Reflections)
end

local function hide(self)
	for _,p in self.bands do p.Transparency=1 end
end

local layers={
	{1,1,.101},{.76,.63,.163},{.49,.39,.245},{.186,.183,.316},
}

function Reflections:render(shot,eye,lean,steady)
	local point=shot and shot.tip.Position
	local spentShot=shot and shot.evaded
	if self.point==point and self.eye==eye and self.lean==lean
		and self.spent==spentShot and self.steady==steady then return end
	self.point,self.eye,self.lean,self.spent,self.steady=point,eye,lean,spentShot,steady
	if not point or lean or steady then
		hide(self)
		return
	end
	local delta=point-eye
	local across=V(delta.X,0,delta.Z)
	local distance=across.Magnitude
	if distance<1.3 or distance>=19 then
		hide(self)
		return
	end
	local along=across/distance
	local center,span,width=locate(self.level,eye,point,along)
	if not center then
		hide(self)
		return
	end
	local strength=math.clamp(min((distance-1.3)*.41,(19-distance)*.24,shot.travel*.44,span*1.46),0,1)
	local tint=if spentShot then spent else hot
	local side=along:Cross(Vector3.yAxis)
	for i,curve in layers do
		local p=self.bands[i] or create(self.parent)
		self.bands[i]=p
		p.Size=V(.002,2*width*curve[2],2*span*curve[1])
		p.CFrame=CFrame.fromMatrix(center+V(0,.0025*i,0),Vector3.yAxis,side,along)
		p.Color=if i==4 then warm else tint
		p.Transparency=1-strength*curve[3]
	end
end
return Reflections
