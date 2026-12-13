-- The four leaves form the exact diamond tested by Gate. On contact,
-- the chosen mark folds into the player's hand. Every pose can also
-- be sampled from a paused recording without running a particle system.
local Gate=require(game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum"):WaitForChild("Gate"))
local Light={}
Light.__index=Light
local V,C,A=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local ink,paper=rgb(19,23,31),rgb(245,252,247)
local ice,amber,mint=rgb(82,217,255),rgb(255,174,42),rgb(95,255,185)
local square=A(0,0,math.pi/4)
local face=CFrame.fromMatrix(Vector3.zero,-Vector3.zAxis,Vector3.xAxis,-Vector3.yAxis)
local function ease(u)
	u=math.clamp(u,0,1)
	return u*u*(3-2*u)
end

function Light.new(parent,level)
	return setmetatable({parent=parent,level=level,doors=level.gates or {level.exit},
		pool={},wedges={},items={},frames={}},Light)
end

-- Recycle by shape. Switching doors and jumping through a replay
-- must not leave a shutter suspended in the next room.
local function add(self,name,cf,size,tint,hot,wedge,fade)
	local pool=if wedge then self.wedges else self.pool
	local n=pool.count+1
	pool.count=n
	local p=pool[n]
	if not p then
		p=Instance.new(if wedge then "WedgePart" else "Part")
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,false
		pool[n]=p
	end
	p.Name=name
	p.Material=if hot then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Transparency,p.Color,p.Size=fade or 0,tint,size
	local k=#self.items+1
	self.items[k],self.frames[k]=p,cf
	if not p.Parent then p.Parent=self.parent end
end

local function line(self,name,a,b,r,tint,hot,fade)
	local d=b-a
	local len=d.Magnitude
	if len<.005 then return end
	local up=if math.abs(d.Y)>.99*len then Vector3.xAxis else Vector3.yAxis
	add(self,name,CFrame.lookAt((a+b)*.5,b,up),V(r,r,len),tint,hot,false,fade)
end

local function half(self,base,radius,depth,tint,hot)
	add(self,"Petal",base*C(radius/2,radius/2,depth)*face,V(.062,radius,radius),tint,hot,true)
end

-- Each right triangle has its right angle at the hub. Two lighter
-- edges leave an opening roughly the size of the power diamond.
local function stamp(self,index,center,tint,t,selected,lit,bonus,finish,hand,lean)
	local radius=Gate.radius
	local into=ease((finish-.20)/.80)
	local lift=math.sin(math.pi*finish)
	local bloom=math.sin(math.pi*math.min(1,finish*1.35))
	local scale=1-.81*into
	local rise=V(0,1.42*lift,0)
	local origin=center:Lerp(hand,into)+rise
	-- Put the glowing center on the hit plane. Even from the side
	-- the point under the sight must be the one that earns Power.
	local frame=C(origin)*A(0,0,into*math.pi*.65)*C(0,0,-.258*(1-into))
	local bright=if lit then paper else tint
	local color=if bonus then mint else bright
	local tinge=if index==2 then rgb(91,53,18) else rgb(16,59,77)
	for i=1,4 do
		local quadrant=frame*A(0,0,i*math.pi/2)
		local gap=.01+.76*lift
		local wing=quadrant*C(gap,gap,-.19*lift)*A(1.73*into,-1.16*into,-.13*bloom)
		if finish>.15 and finish<.99 then
			-- Draw the short path of the incoming tip. The tail uses
			-- an earlier point on the same curve, even on a replay seek.
			local function tip(t)
				local u=ease((t-.20)/.8)
				local h=math.sin(math.pi*t)
				local pose=C(center:Lerp(hand,u)+V(0,1.42*h,0))*A(0,0,u*math.pi*.65+i*math.pi/2)
				return pose*V(.76*h,.76*h+.88*radius*(1-.81*u),-.19*h)
			end
			local lead=tip(finish)
			line(self,"Ribbon",lead,tip(finish-.12),.046,color,true,.15)
			if not lean then line(self,"Filament",tip(finish-.12),tip(finish-.19),.026,tint,true,.42) end
		end
		local r=radius*scale
		half(self,wing,r,0,ink,false)
		half(self,wing,r*.906,.067,if i%2==1 then tinge else ink,false)
		local rim=wing*C(r*.44,r*.44,.119)*square
		add(self,"Gate trim",rim,V(.08*scale,r*1.12,.045),bright,true)
		local tick=wing*C(r*.266,r*.266,.13)*square
		add(self,"Gate facet",tick,V(r*.188,r*.20,.054),if i%2==0 then color else paper,true)
		if not lean then
			local reach=1.19+.041*math.sin(t*4)-.108*(if selected then 1 else 0)+.54*bloom
			local notch=quadrant*C(0,reach*scale,.071)*A(0,0,-.53*into)
			add(self,"Registration",notch,V(.12,.28,.073)*scale,ink,false)
			add(self,"Tick",notch*C(0,.011,.059),V(.055,.164,.038)*scale,tint,true)
		end
	end
	local span=math.sqrt(2)*Gate.core*scale
	local gem=frame*C(0,0,.149)*square
	add(self,"Gate",gem,V(span,span,.084),if bonus then mint else paper,true)
	add(self,"Inset",gem*C(0,0,.062),V(span*.69,span*.69,.052),ink,false)
	add(self,"Seal light",gem*C(0,0,.109),V(span*.42,span*.42,.053),color,true)
	if finish>0 and finish<1 then
		-- A second impression expands on the panel while the inlay
		-- folds back. Keep its size independent of the approach angle.
		local r=radius+2.3*(1-(1-finish)^3)
		for i=1,4 do
			local p=C(center)*A(0,0,i*math.pi/2)*C(.5*r,.5*r,.29)*square
			add(self,"Impression",p,V(.076,r*(1.19-finish),.049),color,true,false,finish^1.7)
		end
	end
end

local function flight(self,shot,t,tint)
	local dir=V(shot.dx,shot.dy,shot.dz)
	local x=V(shot.x,shot.y,shot.z)
	local endPoint=x+dir*shot.length
	local start=if self.release==shot then self.start else x+dir*.6
	if (start-x):Dot(dir)>shot.length*.8 then start=x:Lerp(endPoint,.28) end
	local tail=math.clamp(t/shot.duration,0,1)
	local flash=math.clamp((t-shot.duration)/.114,0,1)
	local a,b=start:Lerp(endPoint,flash*flash),start:Lerp(endPoint,tail)
	local width=.046+.036*tail
	line(self,"Gate thread",a,b,width,ink,false,flash)
	line(self,"Gate light",a:Lerp(b,.42),b,width*1.34,tint,true,flash)
	if tail<1 then
		local basis=CFrame.lookAt(b,b+dir)*A(0,0,tail*math.pi*2)
		add(self,"Courier",basis,V(.155,.155,.52),paper,true)
		for i=1,4 do
			local p=basis*A(0,0,i*math.pi/2)*C(.15,0,.36)*A(0,.23,0)
			add(self,"Fin",p,V(.054,.066,.64),tint,true)
		end
	end
end

function Light:render(sim,now,hand,aimed,center,lean)
	local shot=sim.gateShot
	local open=shot~=nil or Gate.safe(sim,self.level)
	if not open and #self.items==0 then
		if self.shot then
			self.last,self.shot,self.hand=nil,nil,nil
			self.start,self.release=nil,nil
		end
		return
	end
	local key=if shot then shot.door else aimed
	if open and self.last==now and self.key==key and self.center==center and self.lean==lean
		and self.shot==shot and (not shot or self.hand==hand) then return end
	self.last,self.key,self.center,self.lean=if open then now else nil,key,center,lean
	self.shot,self.hand=shot,hand
	local blocks,wedges=self.pool.count or 0,self.wedges.count or 0
	self.pool.count,self.wedges.count=0,0
	table.clear(self.items)
	table.clear(self.frames)
	if open then
		for i,door in self.doors do
			local chosen=key==i
			local tint=if door.risk then amber else ice
			local finish=0
			if shot then
				if not chosen then continue end
				local age=now-shot.time
				finish=math.clamp((age-shot.duration)/Gate.returnTime,0,1)
				if finish>=.995 or sim.phase=="won" then continue end
				if age<shot.duration+.114 then flight(self,shot,age,tint) end
			end
			local power=if shot then shot.power else chosen and center and self.level.gatePower
			stamp(self,i,V(door.x,Gate.height,door.z),tint,now,chosen,chosen and not shot,power,finish,hand,lean)
		end
	end
	for i=self.pool.count+1,blocks do self.pool[i].Parent=nil end
	for i=self.wedges.count+1,wedges do self.wedges[i].Parent=nil end
	if #self.items>0 then workspace:BulkMoveTo(self.items,self.frames,Enum.BulkMoveMode.FireCFrameChanged) end
end

function Light:destroy()
	for _,pool in {self.pool,self.wedges} do
		for _,p in ipairs(pool) do p:Destroy() end
	end
end

return Light
