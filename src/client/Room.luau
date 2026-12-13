-- The room uses bundled geometry. No asset requests during play.
local Lighting = game:GetService("Lighting")
local World = game:GetService("Workspace")
local Art = require(script.Parent:WaitForChild("Art"))
local Sentinel = require(script.Parent:WaitForChild("Sentinel"))
local skyline = require(script.Parent:WaitForChild("Skyline"))
local express = require(script.Parent:WaitForChild("Express"))

local Office = require(script.Parent:WaitForChild("Office"))
local Looseleaf = require(script.Parent:WaitForChild("Looseleaf"))
local Room = {}
local V = Vector3.new
local C = CFrame.new
local A = CFrame.Angles
local rgb = Color3.fromRGB
local paper, chalk, plaster = rgb(245, 245, 240), rgb(223, 224, 220), rgb(197, 200, 197)
local concrete, ash, ink = rgb(167, 172, 170), rgb(110, 115, 114), rgb(31, 33, 34)
local steel = rgb(69, 73, 74)
local red, ruby = rgb(229, 25, 33), rgb(190, 12, 26)

local function model(parent, name)
	local item = Instance.new("Model")
	item.Name = name
	item.Parent = parent
	return item
end

local function part(parent, name, size, frame, color, className, material)
	local item = Instance.new(className or "Part")
	item.Name = name
	item.Size = size
	item.CFrame = frame
	item.Color = color
	item.Material = material or Enum.Material.SmoothPlastic
	item.Anchored = true
	item.CanCollide = false
	item.CanTouch = false
	item.CanQuery = false
	item.TopSurface = Enum.SurfaceType.Smooth
	item.BottomSurface = Enum.SurfaceType.Smooth
	item.Parent = parent
	return item
end

local function surface(host, side)
	local wall = Instance.new("SurfaceGui")
	wall.Name = "Printed surface"
	wall.Face = side
	wall.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	wall.PixelsPerStud = 48
	wall.LightInfluence = 0.25
	wall.MaxDistance = 100
	wall.Parent = host
	return wall
end

local function letter(host, text, color)
	local sign = surface(host, Enum.NormalId.Back)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = color
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextXAlignment=Enum.TextXAlignment.Center
	label.Parent = sign
	return label
end

local function paneModel(parent, pane)
	local root = model(parent, "Safety glass")
	local face = C(pane.x, pane.h / 2, pane.z) * A(0, if pane.d > pane.w then math.pi / 2 else 0, 0)
	local width = math.max(pane.w, pane.d)
	local glass = part(root, "Pane", V(width, pane.h, 0.055), face, rgb(151, 213, 229))
	glass.Transparency = 0.79
	glass.CastShadow = false
	for _, side in { -1, 1 } do
		part(root, "Bevel", V(0.045, pane.h, 0.065), face * C(side * (width / 2 - 0.02), 0, 0), concrete)
		part(root, "Etching", V(width, 0.026, 0.067), face * C(0, 0.22 + side * 0.08, 0), paper)
	end
	for i = 1, math.floor(width / 0.45) - 1 do
		part(root, "Frit", V(0.12, 0.1, 0.068), face * C(-width / 2 + i * 0.45, 0.22, 0), paper)
	end
	return root
end

-- Registration marks close around the exact next entrance on the room clock.
local function arrival(room)
	local root = model(room, "Registration")
	local pieces, frames = {}, {}
	for i = 1, 4 do
		local tick = part(root, "Corner", V(0.08, 0.025, 0.64), C(), ruby)
		local stroke = part(root, "Stroke", V(0.054, if i % 2 == 1 then 3.3 else 2.25, 0.054),
			C(), red, nil, Enum.Material.Neon)
		tick.CastShadow, stroke.CastShadow = false, false
		pieces[i], pieces[i + 4] = tick, stroke
	end
	local mark = { model = root }
	function mark:pose(x, z, remaining)
		local t = remaining * remaining
		for i = 1, 4 do
			local base = C(x, 0, z) * A(0, i * math.pi / 2 + remaining * 0.4, 0)
			frames[i] = base * C(0.17, 0.026, -0.68 - t * 0.39)
			frames[i + 4] = base * C(0, 2.03, -0.18 - 0.42 * t) * A(0.10 + t * 0.17, 0, 0.085)
			pieces[i + 4].Transparency = 0.1 + 0.58 * remaining
		end
		World:BulkMoveTo(pieces, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	return mark
end

local gold, frost = rgb(255, 168, 37), rgb(86, 219, 249)
local neon = Enum.Material.Neon

local function tokens(room, seat)
	local seal, mark = model(room, "Seal"), model(room, "Fold mark")
	seal.WorldPivot, mark.WorldPivot = C(), C()
	for i = 0, 3 do
		local facing = A(0, i * math.pi / 2, 0)
		for _, side in {-1, 1} do
			local color = if (side == 1) == (i % 2 == 0) then gold else rgb(171, 81, 17)
			Art.triangle(facing * V(-0.38, 0, 0.38), facing * V(0.38, 0, 0.38), V(0, side * 0.76, 0),
				function(size, frame) part(seal, "Seal facet", size, frame, color, "WedgePart") end)
			part(mark, "Fold corner", V(0.5, 0.055, 0.092), facing * C(side * 0.59, 0.05, 0.81), frost, nil, neon)
		end
		part(seal, "Gold seam", V(0.81, 0.08, 0.08), facing * C(0, 0, 0.38), rgb(255, 224, 127), nil, neon)
		part(mark, "Return vane", V(0.062, 0.83, 0.062), facing * C(0.8, 0.41, 0.8), frost, nil, neon)
		part(mark, "Return tip", V(0.13, 0.13, 0.13), facing * C(0.8, 0.9, 0.8) * A(0, 0, math.pi/4), ink)
	end
	for i = 0, 11 do
		local slot = C(seat.x, seat.y + 0.023, seat.z) * A(0, math.pi * i / 6, 0) * C(0, 0, 0.78)
		part(room, "Seal setting", V(0.32, 0.024, 0.07), slot, steel)
	end
	local hidden = C(0, -24, 0)
	local glass
	local grains = {}
	return function(sim)
		if not glass and Sentinel.decorated then
			seal:ClearAllChildren()
			glass = Sentinel.ornament("Hourglass")
			glass.Size *= .72
			glass.Parent = seal
			for i = 1, 4 do
				grains[i] = part(seal, "Sand", V(.054, .079, .054), hidden, rgb(255, 202, 61), nil, neon)
			end
		end
		local t = sim.renderTime or sim.worldTime
		local frame = C(seat.x, seat.y + (if glass then .9 else 1.067) + math.sin(3 * t) * .047, seat.z) * A(0, 2.1 * t, 0)
		local pose = if sim.sealed or sim.exitTime then hidden else frame
		if glass then
			-- Turn at the end of a pour. Gravity reverses in the local frame
			-- after each turn, so the grains always fall toward the floor.
			local cycle = t / 3.4
			local turn = math.clamp((cycle % 1 - .82) / .18, 0, 1)
			local angle = math.pi * (math.floor(cycle) % 2 + turn^2 * (3 - 2 * turn))
			glass.CFrame = pose * A(0, 0, angle)
			local gravity = if math.cos(angle) > 0 then -1 else 1
			for i, grain in grains do
				local y = gravity * ((t * 1.9 + i / 4) % 1) * .425
				grain.CFrame = glass.CFrame * C(0, y, 0)
				grain.Transparency = math.sin(math.pi * turn)^2
			end
		else
			seal:PivotTo(pose)
		end
		local a = sim.anchor
		mark:PivotTo(if a then C(a.x, a.y, a.z) * A(0, math.pi / 4, 0) else hidden)
	end
end

-- Each reward is a suspended crystal on the door's clock. Moving
-- through it claims the pictured item at the very same threshold.
local function beacon(room, exit, offer)
	local palette = {rgb(74,207,255), rgb(183,107,255), rgb(255,175,39)}
	local tint = palette[offer.grade]
	local reward = model(room, "Cache")
	local beam = part(reward,"Column",V(.048,3.36,.048),C(),tint,"Part",Enum.Material.Neon)
	beam.Transparency = .28
	local core = part(reward,"Heart",V(.47,.47,.47),C(),paper,"Part",Enum.Material.Neon)
	local facets = {}
	for i = 1, 6 do
		local wing = part(reward,"Shard",V(.088,.65,.33),C(),if i%2 == 0 then tint else ink,"WedgePart",
			if i%2 == 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic)
		wing.CastShadow = false
		facets[i] = wing
	end
	beam.CastShadow, core.CastShadow = false,false
	local visible = true
	return function(open,t,time)
		if open == nil then reward:Destroy() return end
		if visible ~= open then
			visible = open
			reward.Parent = if open then room else nil
		end
		if not open then return end
		local height = .42 + 1.7*t*(2-t) + .144 * math.sin(time*4)
		local base = C(exit.x,.02,exit.z)
		local center = base * C(0,height,0) * A(0,time*2.2,0)
		beam.CFrame = base * C(0,1.70,0)
		core.CFrame = center * A(.785,0,.785)
		for i,facet in facets do
			local up = if i%2 == 1 then 1 else -1
			facet.CFrame = center * A(0,i*math.pi/3,0)*C(.433,.115*up,0)*A(up*.58,0,up*.18)
		end
	end
end

local function gate(room, b, exit, title, offer)
	local syncLoot = offer and beacon(room,exit,offer)
	local gateX, gateZ = exit.x, b.minZ + 0.12
	local stripe = if exit.risk then gold else frost
	local reveal = C(gateX, 3.375, gateZ)
	part(room, "Airlock reveal", V(6.25, 6.75, 0.25), reveal, ink)
	local leaves, centers = {}, {}
	for idx, side in {-1, 1} do
		local center = C(gateX + side * 1.41, 3.19, gateZ + 0.18)
		centers[idx] = center
		leaves[idx] = part(room, "Sliding leaf", V(2.79, 6.38, 0.2), center, concrete)
		if exit.label then
			part(room, "Route rail", V(0.10, 6.65, 0.14), reveal * C(side * 3.1, 0, 0.13), stripe, nil, neon)
			for i = 1, 3 do
				part(room, "Inlay", V(1.1, 0.022, 0.12), C(gateX + side * 0.49, 0.01, exit.z + i * 0.55)
					* A(0, -side * 0.47, 0), stripe, nil, neon)
			end
		end
	end
	local titlePanel = part(room, "Department lettering", V(10, 0.98, 0.1), C(gateX, 8.18, gateZ + .39), paper)
	local nameLabel = letter(titlePanel, string.upper(exit.title or title), ink)
	local exitPanel = part(room, "Exit signal", V(if exit.label then 6.3 else 2.3, 0.56, 0.15), C(gateX, 7.02, gateZ + 0.34), ink)
	local caption = if exit.label then string.upper(exit.label) .. (if exit.risk then "   2X" else "") else "EXIT"
	local exitLabel = letter(exitPanel, caption, if exit.label then stripe else paper)
	local apron = part(room, "Exit threshold", V(5.8, 0.02, 1.1), C(gateX, 0.005, exit.z), plaster)
	local active, aperture = false, 0
	local relief
	local function emblem(t)
		local lift = t * t * (3 - 2 * t)
		return C(gateX, 9.49 + .18 * lift, gateZ + .57 + lift * .33)
			* A(.12 - .27 * math.sin(t * math.pi), 0, 0)
	end
	return {
		destroy = syncLoot,
		signs = function(visible, fade)
			nameLabel.Visible, exitLabel.Visible = visible and fade<1, visible and fade<1
			nameLabel.TextTransparency, exitLabel.TextTransparency = fade, fade
			titlePanel.Transparency = if visible then 0 else 1
			exitPanel.Transparency = titlePanel.Transparency
			if relief then relief.Transparency = titlePanel.Transparency end
		end,
		sync = function(open, t, time)
			if syncLoot then syncLoot(open,t,time) end
			if exit.label and not relief and Sentinel.decorated then
				relief = Sentinel.ornament(if exit.risk then "Scarab" else "Swift")
				relief.Transparency = titlePanel.Transparency
				relief.CFrame = emblem(t)
				relief.Parent = room
			end
			if t ~= aperture then
				if relief then relief.CFrame = emblem(t) end
				aperture = t
				local distance = 2.86 * t * (2 - t)
				leaves[1].CFrame = centers[1] * C(-distance, 0, 0)
				leaves[2].CFrame = centers[2] * C(distance, 0, 0)
			end
			if active ~= open then
				active = open
				apron.Color = if open then (if exit.label then stripe else red) else plaster
				exitPanel.Color = if open and not exit.label then ruby else ink
			end
		end,
	}
end

local function shadows(room)
	local active, spare = {}, {}
	local rotation = A(0,0,math.pi/2)
	local sizes, density = {.36,.52,.74,1.08,1.46}, {.167,.097,.059,.037,.022}
	local function sole(root)
		local layers = {}
		for i, size in sizes do
			local item = part(root, "Contact", V(.002,size,size), C(), rgb(43,63,78))
			item.CastShadow, item.Shape = false, Enum.PartType.Cylinder
			layers[i] = item
		end
		return layers
	end
	local function create()
		local root = model(room, "Foot shadows")
		return {model=root, left=sole(root), right=sole(root)}
	end
	local function fade(layers, factor)
		local lift = math.max(0, layers.point.Y-.132)
		for i, alpha in density do
			layers[i].Transparency = 1 - alpha*factor/(1+lift*14/i)
		end
	end
	local function place(layers, foot, x)
		local p = foot * V(0,0,-.14)
		if layers.point == p then return end
		layers.point = p
		for i=1,#sizes do
			-- Move the broadest part of the shadow in toward the hips.
			local offset = (x-p.X)*(i-1)*.09
			layers[i].CFrame = C(p.X+offset,.011-i*.0017,p.Z+.021*i) * rotation
		end
		fade(layers, 1)
	end
	local function contact(shade, age)
		local motion=shade.motion
		local landing=motion.fall.contact
		local sample=motion:sample(math.min(landing+.146,age))
		local x=(sample.FootL.Position.X+sample.FootR.Position.X)*.5
		place(shade.left,sample.FootL,x)
		place(shade.right,sample.FootR,x)
		local torso=sample.Chest.Position
		if torso.Y>1.55 then return end
		if not shade.body then
			shade.body={}
			for i=1,3 do
				local p=part(shade.model,"Body shadow",V(.002,.62+.46*i,1.41+.52*i),C(),rgb(42,60,75))
				p.CastShadow,p.Shape=false,Enum.PartType.Cylinder
				shade.body[i]=p
			end
		end
		local center=torso:Lerp(sample.Pelvis.Position,.31)
		local opacity=math.clamp((1.55-torso.Y)/1.19,0,1)^2*math.clamp(1-(age-landing)/.34,0,1)
		local across=motion.fall.across
		for i,p in shade.body do
			p.CFrame=CFrame.fromMatrix(V(center.X,.013-i*.002,center.Z),Vector3.yAxis,across)
			p.Transparency=1-opacity*.175/i
		end
	end
	local function pose(id, left, right, start, motion, birth)
		local shade = active[id]
		if not shade then
			shade = table.remove(spare) or create()
			shade.model.Parent = room
			active[id] = shade
		end
		local x = (left.Position.X+right.Position.X)*.5
		place(shade.left, left, x)
		place(shade.right, right, x)
		shade.start = start
		shade.motion,shade.birth=motion,birth
	end
	local function sync(time)
		for id, shade in active do
			if not time or (shade.start and time >= shade.start+.21) then
				if shade.body then for _,p in shade.body do p.Transparency=1 end end
				shade.motion,shade.birth=nil,nil
				active[id] = nil
				shade.model.Parent = nil
				shade.left.point, shade.right.point = nil, nil
				table.insert(spare, shade)
			elseif shade.start then
				if shade.motion then contact(shade,math.max(0,time-shade.birth)) end
				if time>=shade.start then
					local rate = 1 - (time-shade.start)/.21
					fade(shade.left, rate)
					fade(shade.right, rate)
				end
			end
		end
	end
	return pose, sync, function()
		for _, shade in spare do shade.model:Destroy() end
	end
end

function Room.build(level, parent)
	local room = model(parent, level.title)
	local b = level.bounds
	local scene = level.scene
	local old = { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
		ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness,
		ExposureCompensation = Lighting.ExposureCompensation,
		FogColor = Lighting.FogColor, FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd }
	local archive,board=scene=="bindery",scene=="eclipse"
	local outside=scene=="lightwell" or scene=="skyline" or scene=="express"
	Lighting.FogColor = if archive then rgb(255,242,186) elseif board then rgb(191,202,182) else rgb(218,240,251)
	Lighting.FogStart = if outside then 19 else 10
	Lighting.FogEnd = if outside then 158 elseif archive then 74 else 105
	Lighting.Ambient = if archive then rgb(195,176,137) elseif board then rgb(141,155,147) else rgb(174,185,189)
	Lighting.OutdoorAmbient = rgb(200,214,222)
	Lighting.ClockTime = if outside then 15.4 else 13.5
	Lighting.Brightness = if board then 1.61 else 2.04
	Lighting.ExposureCompensation = if outside then .03 elseif board then .04 else .12
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "Skylight"
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.18, 18, 0.93
	bloom.Parent = Lighting
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "Office light"
	grade.Contrast = if board then .071 else .049
	grade.Saturation = .052
	grade.TintColor = if archive then rgb(255,247,219) elseif board then rgb(255,247,231) else rgb(249,253,255)
	grade.Parent = Lighting
	local clock=Office.build(room,level,part,letter,model)
	local fly,clearMotion
	if scene=="skyline" then
		fly=skyline(room,level,part)
	elseif scene=="express" then
		fly,clearMotion=express(room,level,part)
	end
	local gates = {}
	for i, exit in level.gates or {level.exit} do
		table.insert(gates, gate(room, b, exit, level.title, level.offers and level.offers.doors[i]))
	end
	local syncTokens = level.seal and tokens(room, level.seal)
	local poseShadow, syncShadows, clearShadows = shadows(room)
	local env = { model = room, shadow = poseShadow, resetShadows = syncShadows, forms = Looseleaf.new(level,room,part) }
	local panes, marks = {}, {}
	function env:signs(visible,fade)
		for _, door in gates do door.signs(visible,fade or 0) end
	end
	function env:sync(sim,lean)
		syncShadows(sim.renderTime or sim.worldTime)
		clock(sim.renderTime or sim.worldTime,sim)
		if fly then fly(sim.renderTime or sim.worldTime,sim,lean) end
		-- Derive the opening from the same clock as the figures and glass.
		-- Seeking a recording, pausing and retrying restore the exact door pose.
		local open = sim.exitTime ~= nil
		local t = if open then math.clamp(((sim.renderTime or sim.worldTime) - sim.exitTime) / 0.38, 0, 1) else 0
		if sim.phase == "won" then t = 1 end
		for _, door in gates do door.sync(open, t, sim.renderTime or sim.worldTime) end
		if syncTokens then syncTokens(sim) end
		-- Seeking can go directly from one wave warning to a shorter one.
		local count = if sim.arrivals then #sim.arrivals else 0
		for i = #marks, count + 1, -1 do
			marks[i].model:Destroy()
			marks[i] = nil
		end
		if sim.arrivals then
			for i, entry in sim.arrivals do
				if not marks[i] then marks[i] = arrival(room) end
				marks[i]:pose(entry.x, entry.z, sim.waveDelay)
			end
		end
		for id, pane in panes do
			if not sim.panes[id] then pane:Destroy() panes[id] = nil end
		end
		for id, pane in sim.panes do
			if not panes[id] then panes[id] = paneModel(room, pane) end
		end
	end
	function env:destroy()
		if clearMotion then clearMotion() end
		clearShadows()
		for _, door in gates do if door.destroy then door.destroy() end end
		room:Destroy()
		bloom:Destroy()
		grade:Destroy()
		for property, value in pairs(old) do Lighting[property] = value end
	end
	return env
end


return Room
