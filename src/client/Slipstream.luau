-- A flight seen along its axis loses the whole red thread behind its
-- point. Carry two broken curls of light around the shell in world
-- space. Their phase is distance travelled, even on a backwards seek.
local Slipstream={}
Slipstream.__index=Slipstream
local V=Vector3.new
local rgb=Color3.fromRGB
local white,coral,wine=rgb(255,247,218),rgb(255,62,37),rgb(92,10,24)
local function smooth(u)
	u=math.clamp(u,0,1)
	return u*u*(3-2*u)
end

function Slipstream.new(parent)
	return setmetatable({parent=parent,slots={},moving={},frames={}},Slipstream)
end

-- Rank only the two nearby flights. A fan arriving at the same time
-- always selects the same rays, independent of table iteration order.
function Slipstream:begin()
	self.first,self.second=nil,nil
	self.nearest,self.next=19,19
end

function Slipstream:consider(shot,range,id)
	if range>=19 or range<.46 or shot.travel<.32 then return end
	if range<self.nearest or (range==self.nearest and self.first and id<self.first.id) then
		self.second,self.next=self.first,self.nearest
		self.first,self.nearest=shot,range
	elseif range<self.next or (range==self.next and self.second and id<self.second.id) then
		self.second,self.next=shot,range
	end
end

local function trace(slot,i)
	local p=slot[i]
	if p then return p end
	p=Instance.new("Part")
	p.Name="Wake"
	p.Anchored,p.CastShadow=true,false
	p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
	p.Material=if i%7==1 then Enum.Material.SmoothPlastic else Enum.Material.Neon
	p.Parent=slot.root
	slot[i]=p
	return p
end

local function draw(self,n,shot,distance,pixel,lean)
	local slot=self.slots[n]
	if not shot then
		if slot then slot.root.Parent=nil end
		return
	end
	if not slot then
		local root=Instance.new("Folder")
		root.Name="Slipstream"
		slot={root=root}
		self.slots[n]=slot
	end
	slot.root.Parent=self.parent
	local cf,travel=shot.axis,shot.travel
	local strength=smooth((19-distance)/9)*smooth((distance-.46)/1.3)*smooth((travel-.32)/1.52)
	local radius=.45*math.min(1,distance*.36)
	local width=math.clamp(pixel*distance*1.36,.009,.041)
	local phase=travel*.29+shot.id*2.4
	local tint=if shot.evaded then rgb(255,176,63) else coral
	-- A short pressure edge at the nose opens into a thin white slip.
	-- Keep the two free ends at different lengths and outside the core.
	local count=0
	for side=1,if lean then 1 else 2 do
		local span=math.min(if side==1 then 2.2 else 1.37,travel)
		local a=phase+side*math.pi
		local last
		for j=0,7 do
			local u=j/7
			local r=.214+radius*(.25+.75*math.sin(u*1.9))*(if side==1 then 1 else .86)
			local theta=a+u*(1.6-.65*u)*(if side==1 then 2.41 else 2.04)
			local point=cf*V(r*math.cos(theta),r*math.sin(theta),-.072+span*u*u)
			if last then
				count+=1
				local p=trace(slot,count)
				local start=if j==1 then wine elseif j<=4 then white else tint
				local thickness=width*(1.35-.97*u)
				local delta=point-last
				p.Size=V(thickness,thickness,delta.Magnitude+.004)
				p.Color=start
				p.Transparency=1-strength*(.83-.56*u)*(if j==1 then .48 else 1)
				local k=#self.moving+1
				self.moving[k]=p
				self.frames[k]=CFrame.lookAt((last+point)*.5,point,cf.LookVector)
			end
			last=point
		end
	end
	for i=count+1,#slot do slot[i].Transparency=1 end
end

function Slipstream:render(pixel,lean)
	draw(self,1,self.first,self.nearest,pixel,lean)
	draw(self,2,if lean then nil else self.second,self.next,pixel,false)
	if #self.moving>0 then
		workspace:BulkMoveTo(self.moving,self.frames,Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(self.frames)
		table.clear(self.moving)
	end
end

function Slipstream:destroy()
	for _,slot in self.slots do slot.root:Destroy() end
	table.clear(self.slots)
end
return Slipstream
