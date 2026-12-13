-- Reconstruct Noon and Prism from their world-time stamps. No camera shake, sound,
-- physics or new projectile on a seek. All rings share one bounded pool.
local World=game:GetService("Workspace")
local V,rgb=Vector3.new,Color3.fromRGB
local gold,amber,white=rgb(255,174,31),rgb(255,79,19),rgb(255,243,170)
local Sunburst={}
Sunburst.__index=Sunburst

function Sunburst.new(parent)
	return setmetatable({parent=parent,pool={},pieces={},frames={}},Sunburst)
end

local function stroke(self,a,b,width,color,alpha)
	local delta=b-a
	local size=delta.Magnitude
	if alpha<=.01 or size<.01 or #self.pieces>=self.limit then return end
	local i=#self.pieces+1
	local p=self.pool[i]
	if not p then
		p=Instance.new("Part")
		p.Name="Sunlight"
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
		p.Material=Enum.Material.Neon
		self.pool[i]=p
	end
	p.Transparency,p.Color=1-math.min(1,alpha),color
	p.Size=V(width,width,size)
	self.pieces[i],self.frames[i]=p,CFrame.lookAt(a+delta*.5,b,if math.abs(delta.Y)>.99*size then Vector3.xAxis else Vector3.yAxis)
	if not p.Parent then p.Parent=self.parent end
end

local function ring(self,sun,time,lean)
	local age=time-sun.birth
	if age<0 then return end
	local t=math.clamp((age-sun.delay)/sun.duration,0,1)
	local split=math.clamp(age/sun.delay,0,1)
	local fade=math.clamp((age-sun.delay-sun.duration)/sun.fade,0,1)
	local strength=(1-fade)^2
	local center=V(sun.x,sun.y,sun.z)
	local radius=.045*split+.955*t
	local charged=sun.zenith and sun.zenith%2==0
	local rimColor=if charged then rgb(69,224,255) else gold
	local jet=if charged then rgb(78,108,255) else amber
	local span=if lean then 2 else 1
	local rim=sun.rim
	-- The long spokes are separated by fine breaks. Break up the lower
	-- arc as it passes the camera, so the center of the room stays clear.
	for i=1,#rim,span do
		local p,q=rim[i],rim[(i-1+span)%#rim+1]
		local head=math.min(p.limit,radius)*sun.radius
		local ray=V(p.x,0,p.z)
		local edge=center+ray*head
		local lead=(i-1)%6==0
		local minor=i%3==1
		local h=(i*19%31)/31
		if p.limit>=radius and q.limit>=radius then
			local reach=center+V(q.x,0,q.z)*head
			local length=if minor then .62 else .93
			stroke(self,edge,edge:Lerp(reach,length),if lead then .045 else .023,
				if minor then white else rimColor,strength*(.88-.23*t))
		end
		local tail=math.max(0,(radius-.034-.06*h)*sun.radius)
		if head<=tail then continue end
		local inner=center+ray*tail
		if minor or not lean then
			stroke(self,inner,edge,if lead then .053 else .019,if minor then rimColor else jet,strength*.86)
		end
		if lead or (not lean and minor) then
			local slope=V(p.x,.52+h*1.5,p.z)
			local a=inner+V(0,.04+.12*h,0)
			local b=inner+slope*(.12+.28*h)*split
			stroke(self,a,b,.025,white,.89*strength)
			stroke(self,a,inner+V(-p.z,0,p.x)*.29,.018,jet,.79*strength)
		end
	end
	-- Hot flecks fly off in short ballistic arcs behind the leading edge.
	if lean then return end
	for j=1,12 do
		local p=rim[3*j-1]
		local rise=(j*17%13)/13
		local speed=6+12*rise
		local velocity=V(p.x*speed,4+rise*6,p.z*speed)
		local fire=math.max(0,age-.017*(j%4))
		local head=center+velocity*fire-V(0,fire^2*17,0)
		if fire>0 and fire*speed<p.limit*sun.radius then
			stroke(self,head,head+(velocity-V(0,34*fire,0))*.014,.022,if j%2==1 then white else gold,strength)
		end
	end
end

-- Each finishing ray traces a bowed line into one shared star.
-- All positions come from the first impact on that ray. Turning in
-- place or replaying a frame cannot move the legs of the constellation.
local violet,pearl=rgb(160,76,255),rgb(238,178,255)
local function join(self,arc,time,lean)
	local age=math.max(0,time-arc.time)
	local t=math.min(1,(age+.012)/.22)
	local fade=1-math.clamp((age-.235)/.25,0,1)^2
	local count=#arc.points
	local center=Vector3.zero
	for _,p in arc.points do center+=V(p.x,p.y,p.z) end
	center=center/count
	local peak=center+V(0,1.35+age*2,0)
	local depth=V(arc.points[1].x-center.X,0,arc.points[1].z-center.Z)
	local right=if depth.Magnitude<.01 then Vector3.xAxis else depth.Unit
	local up=Vector3.yAxis
	local bright=if count==3 then gold else pearl
	local samples=if lean then 4 else 8
	for _,p in arc.points do
		local origin=V(p.x,p.y,p.z)
		local start=origin
		for j=1,samples do
			local u=t*j/samples
			local b=origin:Lerp(peak,u)+up*(2.6*u*(1-u))
			local head=j==samples
			stroke(self,start,b,if head then .075 else .042,if head then bright else violet,fade)
			if not lean then
				local offset=up*(.14*(1-u))
				stroke(self,start+offset,b+offset,.017,pearl,fade*.74)
			end
			start=b
		end
	end
	if t<.64 then return end
	local r=(.14+.35*t)*fade
	for i=1,6 do
		local a=i*math.pi/3+age*1.8
		local d=up*math.cos(a)+right*math.sin(a)
		stroke(self,peak+d*.06,peak+d*r,.046,bright,fade)
		if not lean then
			local nextDir=up*math.cos(a+math.pi/3)+right*math.sin(a+math.pi/3)
			stroke(self,peak+d*r,peak+nextDir*r,.023,pearl,fade)
		end
	end
end

function Sunburst:update(suns,time,lean,arc)
	if arc and time-arc.time>=.485 then arc=nil end
	local count=if arc then 1 else 0
	if suns then for _ in suns do count+=1 end end
	local old=#self.pieces
	if count==0 and old==0 then return end
	if count==self.count and time==self.time and lean==self.lean and arc==self.arc then return end
	self.arc=arc
	self.count,self.time,self.lean=count,time,lean
	table.clear(self.pieces)
	table.clear(self.frames)
	if count>0 then
		local per=math.floor((if lean then 42 else 108)/count)
		local n=0
		if arc then
			n,self.limit=1,per
			join(self,arc,time,lean or count>1)
		end
		for _,sun in suns or {} do
			n+=1
			self.limit=n*per
			ring(self,sun,time,lean or count>1)
		end
	end
	for i=#self.pieces+1,old do self.pool[i].Parent=nil end
	if #self.pieces>0 then World:BulkMoveTo(self.pieces,self.frames,Enum.BulkMoveMode.FireCFrameChanged) end
end

function Sunburst:destroy()
	for _,p in self.pool do p:Destroy() end
	table.clear(self.pool)
end

return Sunburst
