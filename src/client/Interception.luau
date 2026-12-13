-- Intersections leave two things behind. The four red faces and their
-- casing fall with the glass. A much shorter wave opens between the
-- flights. Both are sampled on the room clock, including during Retake.
local shared=game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum")
local Trace=require(shared:WaitForChild("Trace"))
local Art=require(script.Parent:WaitForChild("Art"))
local Interception={}
Interception.__index=Interception
local V,rgb=Vector3.new,Color3.fromRGB
local ice,white,ink=rgb(62,224,255),rgb(241,255,255),rgb(20,23,33)
local ruby={rgb(147,9,19),rgb(204,21,30),rgb(237,44,36),rgb(255,82,57)}
local duration=.248
local function basis(dir)
	local right=dir:Cross(if math.abs(dir.Y)>.995 then Vector3.zAxis else Vector3.yAxis).Unit
	return right,right:Cross(dir)
end

function Interception.new(level,folder)
	return setmetatable({level=level,folder=folder,active={},pool={},parts={},frames={}},Interception)
end

-- Keep both triangles of each original panel together as it peels
-- off. The angle of the collision determines the direction of the split.
local function crack(debris,center,incoming,outgoing,id,scale)
	local x,y=basis(incoming)
	local base=center-incoming*.102
	local tip=center+incoming*.126
	local function rim(i)
		local t=math.pi*.5*i
		return x*math.sin(t)+y*math.cos(t)
	end
	for i=1,4 do
		local a,b=rim(i-1),rim(i)
		local radial=(a+b).Unit
		local tangent=radial:Cross(incoming)
		local k=math.sin(i*4.3+id*1.39)
		local speed=(radial*(7+2.5*k)+tangent*1.16)*scale+outgoing*2.4
		local spin=tangent*(14+4*k)+incoming*6
		local face
		Art.triangle(base+a*.14,base+b*.14,tip,function(size,cf)
			if not face then
				face=debris:add(cf,size,ruby[i],speed,cf:VectorToObjectSpace(spin),.57)
				face.tint,face.hot=ruby[i],ruby[5-i]:Lerp(white,.41)
			else
				debris:join(face,cf,size,ruby[i])
			end
		end)
		local back=base+radial*.093-incoming*.14
		local cf=CFrame.fromMatrix(back,-tangent,radial,-incoming)
		local shell=debris:add(cf,V(.062,.098,.293),ink,(radial*(5-1.5*k)-tangent*1.3)*scale-incoming*2.5,
			V(-12,3,k*19),.51)
		shell.tint,shell.hot=ink,ice
	end
end

function Interception:split(event,debris)
	local center=V(event.x,event.y,event.z)
	local outgoing=V(event.dx,event.dy,event.dz)
	local incoming=if event.incomingX then V(event.incomingX,event.incomingY,event.incomingZ) else -outgoing
	local normal=outgoing-incoming
	normal=if normal.Magnitude<.01 then outgoing else normal.Unit
	local side,up=basis(normal)
	local scale=math.clamp((event.travel or 8)*.148,.32,1)
	local id=event.id or 1
	crack(debris,center,incoming,outgoing,id,scale)
	local spokes={}
	-- Clip the pressure front once against solid walls. A close block
	-- should cut out a sector rather than receive a second hit effect.
	for i=1,24 do
		local t=i*math.pi/12+id*2.39996
		local bend=.074*math.cos(3*t)
		local radial=(side*math.cos(t)+up*math.sin(t)+normal*bend)*1.84*scale
		local limit=Trace.solidAt(self.level,center.X,center.Y,center.Z,radial.X,radial.Y,radial.Z)
		spokes[i]={ray=radial,limit=limit}
	end
	if #self.active>=4 then table.remove(self.active,1) end
	table.insert(self.active,{center=center,birth=event.time,spokes=spokes,scale=scale,piercing=event.piercing})
end

local function line(self,a,b,color,width,strength)
	local length=(a-b).Magnitude
	if length<.006 or strength<.015 or #self.parts>=self.limit then return end
	local i=#self.parts+1
	local p=self.pool[i]
	if not p then
		p=Instance.new("Part")
		p.Name,p.Material="Clash",Enum.Material.Neon
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
		self.pool[i]=p
	end
	p.Color,p.Transparency=color,1-strength
	p.Size=V(width,width,length)
	local mid=(a+b)*.5
	local up=if math.abs(a.Y-b.Y)>.99*length then Vector3.zAxis else Vector3.yAxis
	self.parts[i],self.frames[i]=p,CFrame.lookAt(mid,b,up)
	if not p.Parent then p.Parent=self.folder end
end

local function wave(self,contact,t,step)
	local spokes,center=contact.spokes,contact.center
	local reach=.11+.89*(1-(1-t)^2.46)
	local opacity=(1-t)^1.45
	local width=contact.scale*(1-.56*t)
	local shift=if contact.piercing then 3 else 0
	for i=1,24,step do
		local a,b=spokes[i],spokes[(i-1+step)%24+1]
		if reach>=math.min(a.limit,b.limit) then continue end
		local p,q=center+a.ray*reach,center+b.ray*reach
		local bright=(i+shift)%3==1
		local gap=if bright then .29 else .059+t*.29
		local endPoint=q:Lerp(p,gap)
		line(self,p,endPoint,if bright then white else ice,width*(if bright then .046 else .028),opacity)
		if bright then
			local trail=math.min(.16,reach*.54)
			line(self,p,center+a.ray*(reach-trail),ice,width*.027,opacity*.9)
		elseif step==1 and i%2==0 then
			-- A dark, staggered edge stays legible against white glass.
			line(self,p-a.ray*.032,endPoint-a.ray*.032,ink,.017*width,opacity*.69)
		end
	end
end

function Interception:render(time,lean,reverse)
	if #self.active==0 and #self.parts==0 then return end
	local count=#self.parts
	table.clear(self.frames)
	table.clear(self.parts)
	self.limit=if lean then 24 else 56
	for i=#self.active,1,-1 do
		local contact=self.active[i]
		local t=(time-contact.birth)/duration
		if t<1 and (t>=0 or not reverse) then
			wave(self,contact,math.max(0,t),if lean then 2 else 1)
		elseif (t>=1 and not reverse) or (t<0 and reverse) then
			table.remove(self.active,i)
		end
	end
	for i=#self.parts+1,count do self.pool[i].Parent=nil end
	if #self.parts>0 then workspace:BulkMoveTo(self.parts,self.frames,Enum.BulkMoveMode.FireCFrameChanged) end
end

function Interception:reset()
	for _,p in self.parts do p.Parent=nil end
	table.clear(self.active)
	table.clear(self.parts)
	table.clear(self.frames)
end

function Interception:destroy()
	self:reset()
	for _,p in self.pool do p:Destroy() end
	table.clear(self.pool)
end

return Interception
