-- Camera-local hard-surface silhouettes. Each hand and each carried object
-- has a separate pivot so a punch, throw or grab can change the grip.
local Hands = {}
Hands.__index = Hands

local ink = Color3.fromRGB(35, 41, 45)
local leather = Color3.fromRGB(91, 108, 110)
local knuckle = Color3.fromRGB(193, 211, 198)
local seam = Color3.fromRGB(249, 194, 94)
local stripe = Color3.fromRGB(125, 244, 193)

local function mesh(parent, shape, name, size, pose, tint, material)
	local p = Instance.new(if shape == "Wedge" then "WedgePart" else "Part")
	p.Name = name
	p.Size = size
	p.CFrame = pose
	p.Color = tint
	if tint == knuckle then p:SetAttribute("Finish",true) end
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanTouch, p.CanQuery, p.CanCollide, p.CastShadow = false, false, false, false
	p.Parent = parent
	return p
end

local function pivot(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	local origin = mesh(m, "Box", "Mount", Vector3.one * 0.05, CFrame.identity, ink)
	origin.Transparency = 1
	m.PrimaryPart, m.Parent = origin, parent
	return m
end

local function glove(parent, side)
	local m = pivot(parent, if side > 0 then "Right glove" else "Left glove")
	mesh(m, "Box", "Palm", Vector3.new(.24,.20,.29), CFrame.identity, leather)
	mesh(m, "Wedge", "Thumb", Vector3.new(.105,.15,.22), CFrame.new(-side*.15,-.02,-.025)*CFrame.Angles(0,side*.18,side*.22), ink)
	for n = 1, 4 do
		local x = (n-2.5)*.055
		local y = .071-math.abs(x)*.18
		local cf = CFrame.new(x,y,-.115+math.abs(x)*.38)
		mesh(m, "Wedge", "Finger plate", Vector3.new(.049,.087,.15), cf*CFrame.Angles(math.pi,0,0), knuckle)
		mesh(m, "Box", "Finger", Vector3.new(.045,.135,.083), cf*CFrame.new(0,-.07,-.058), ink)
	end
	mesh(m, "Box", "Cuff", Vector3.new(.285,.225,.13), CFrame.new(0,-.025,.16), ink)
	mesh(m, "Box", "Cuff seam", Vector3.new(.23,.014,.027), CFrame.new(0,.09,.16), seam)
	mesh(m, "Wedge", "Sleeve", Vector3.new(.30,.26,.65), CFrame.new(side*.047,-.077,.50)*CFrame.Angles(.08,side*.15,0), leather)
	return m
end

local function heldObject(parent, name)
	local m = pivot(parent, name)
	local function element(shape, label, size, x, y, z, color, roll)
		return mesh(m, shape, label, size, CFrame.new(x,y,z)*CFrame.Angles(0,0,roll or 0), color)
	end
	if name == "Prop" then
		element("Box", "Signal case", Vector3.new(.55,.38,.29),0,.13,-.12,knuckle,.14)
		element("Box", "Latch", Vector3.new(.31,.046,.034),0,.16,-.282,ink,.14)
		element("Box", "ID strip", Vector3.new(.13,.045,.037),.12,.04,-.282,seam,.14)
		return m
	end
	local length = if name == "Pistol" then .51 elseif name == "Auto" then .75 else .78
	local width = if name == "Scatter" then .285 else .175
	element("Box", "Grip", Vector3.new(.13,.27,.16),0,.02,.025,ink)
	element("Box", "Spine", Vector3.new(width,.17,length),0,.186,-length*.34,ink)
	element("Wedge", "Faceted housing", Vector3.new(width*.95,.105,length*.73),0,.296,-length*.37,leather)
	element("Box", "Top inlay", Vector3.new(width*.55,.025,length*.37),0,.303,-length*.36,knuckle)
	element("Box", "Back sight", Vector3.new(.072,.038,.055),0,.321,.025,seam)
	if name == "Auto" then
		for index=1,3 do
			element("Box", "Cooling band", Vector3.new(width+.018,.12,.028),0,.205,-.30-index*.061,knuckle)
		end
	elseif name == "Scatter" then
		for _,side in {-1,1} do
			element("Box","Front channel",Vector3.new(.09,.085,.37),side*.077,.201,-.57,leather)
		end
	else
		element("Box", "Side mark", Vector3.new(.012,.036,.115),width*.5,.192,-.16,stripe)
	end
	return m
end

function Hands.new()
	local holder=Instance.new("Model")
	holder.Name="Local hands"
	return setmetatable({
		holder=holder, left=glove(holder,-1), right=glove(holder,1), item=nil,
		weapon="Fists", attack=0, throw=0, reach=0, side=-1, clock=0, slide=0,
	},Hands)
end

function Hands:finish(color)
	self.color = color
	for _, item in self.holder:GetDescendants() do
		if item:IsA("BasePart") and item:GetAttribute("Finish") then item.Color = color or knuckle end
	end
end

function Hands:select(weapon)
	if self.weapon == weapon then return end
	self.weapon = weapon
	if self.item then self.item:Destroy(); self.item=nil end
	if weapon ~= "Fists" then self.item=heldObject(self.holder,weapon) end
	self:finish(self.color)
	self.reach = 1
end

function Hands:act(kind)
	if kind == "Punch" then self.side=-self.side; self.attack=1
	elseif kind == "Shot" or kind == "Dry" then self.attack=1
	elseif kind == "Throw" then self.throw=1
	elseif kind == "Grab" or kind == "Catch" then self.reach=1 end
end

function Hands:update(camera, dt, enabled, movement, sliding, weapon)
	local parent = if enabled then camera else nil
	if self.holder.Parent ~= parent then self.holder.Parent=parent end
	if not enabled then return end
	self:select(weapon)
	self.attack = math.max(0,self.attack-dt*5.4)
	self.throw = math.max(0,self.throw-dt*3.3)
	self.reach = math.max(0,self.reach-dt*3.0)
	self.slide += ((if sliding then 1 else 0)-self.slide)*(1-math.exp(-dt*14))
	self.clock += dt*(1.8+movement*7)
	local bob = math.sin(self.clock)*(.004+movement*.012)
	local sway = math.cos(self.clock*.5)*movement*.014
	local aspect = camera.ViewportSize.X / math.max(1,camera.ViewportSize.Y)
	local spread = math.clamp(aspect*.53,.29,.57)
	local grip = self.weapon~="Fists"
	local punch = math.sin(self.attack*math.pi)
	local toss = math.sin(self.throw*math.pi)
	local lower = self.reach*.11
	local kick = if grip then self.attack*.10 else 0
	local rightX=if grip then spread*.78 else spread
	local leftX=if grip and self.weapon~="Pistol" then rightX-.28 else -spread
	local rightZ=if not grip and self.side==1 then punch*.64 else 0
	local leftZ=if not grip and self.side==-1 then punch*.64 else 0
	local right=camera.CFrame*CFrame.new(rightX+sway-rightZ*.30,-.47+bob-lower+rightZ*.23-self.slide*.055,-.96+kick-rightZ-toss*.34)
		*CFrame.Angles(kick*.9+toss*.46,.08,-.12+self.slide*.20)
	local left=camera.CFrame*CFrame.new(leftX+sway+leftZ*.3,-.49-bob-lower+leftZ*.23,-.92-leftZ-(if grip and self.weapon~="Pistol" then .32 else 0))
		*CFrame.Angles(.03,-.09,.15)
	self.right:PivotTo(right)
	self.left:PivotTo(left)
	if self.item then self.item:PivotTo(right*CFrame.new(-.02,.025,-.10)) end
end

return Hands
