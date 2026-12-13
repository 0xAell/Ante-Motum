-- The room uses bundled geometry. No asset requests during play.
local Lighting = game:GetService("Lighting")
local World = game:GetService("Workspace")
local Art = require(script.Parent:WaitForChild("Art"))
local Sentinel = require(script.Parent:WaitForChild("Sentinel"))
local skyline = require(script.Parent:WaitForChild("Skyline"))
local express = require(script.Parent:WaitForChild("Express"))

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
	wall.LightInfluence = 0.65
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
	label.Parent = sign
	return label
end

local function patch(sheet, x, y, w, h, color, rotation, round)
	local shape = Instance.new("Frame")
	shape.AnchorPoint = Vector2.new(0.5, 0.5)
	shape.Position = UDim2.fromScale(x, y)
	shape.Size = UDim2.fromScale(w, h)
	shape.BorderSizePixel = 0
	shape.BackgroundColor3 = color
	shape.Rotation = rotation or 0
	if round then
		local curve = Instance.new("UICorner")
		curve.CornerRadius = UDim.new(1, 0)
		curve.Parent = shape
	end
	shape.Parent = sheet
end

-- Two coordinated relief prints on opposite side walls. The unprinted stock is the mat.
local function impression(room, wallX, z, variant)
	local stock = part(room, "Relief print", V(4.75, 6.8, 0.10),
		C(wallX, 5.75, z) * A(0, wallX > 0 and math.pi / 2 or -math.pi / 2, 0), paper)
	local sheet = surface(stock, Enum.NormalId.Front)
	if variant == 1 then
		patch(sheet, 0.48, 0.41, 0.69, 0.48, ink, 0, true)
		patch(sheet, 0.57, 0.37, 0.46, 0.32, paper, 0, true)
		for i = 0, 4 do
			patch(sheet, 0.48 + i * 0.025, 0.59 + i * 0.043, 0.57 - i * 0.065, 0.019, steel)
		end
	else
		for i = 0, 5 do
			patch(sheet, 0.34 + i * 0.062, 0.42 + i * 0.026, 0.075, 0.55 - i * 0.022, ink, -18)
		end
		patch(sheet, 0.49, 0.73, 0.58, 0.014, ash)
	end
end

local function cylinder(parent, name, diameter, depth, frame, color, material)
	local item = part(parent, name, V(depth, diameter, diameter), frame * A(0, math.pi / 2, 0), color, "Part", material)
	item.Shape = Enum.PartType.Cylinder
	return item
end

local function press(room, x, z, w, d, h)
	part(room, "Inking bed", V(w, h * 0.28, d), C(x, h * 0.14, z), plaster)
	local diameter = math.min(h * 0.67, d * 0.94)
	local axle = C(x, h * 0.3 + diameter / 2, z) * A(0, math.pi / 2, 0)
	cylinder(room, "Porcelain drum", diameter, w - 0.24, axle, paper)
	for _, sign in { -1, 1 } do
		local pivot = axle * C(0, 0, sign * (w / 2 - 0.065))
		cylinder(room, "Rim", diameter, 0.13, pivot, steel)
		cylinder(room, "Recess", diameter * 0.89, 0.145, pivot, plaster)
		cylinder(room, "Spindle", diameter * 0.34, 0.17, pivot, ink)
	end
	part(room, "Paper feed", V(w, 0.12, d), C(x, h - 0.06, z), paper)
	part(room, "Feed slot", V(w * 0.86, 0.06, 0.14), C(x, h, z + 0.4), ash)
end

local function relief(room, b)
	-- Suspended concertina folds in the opening gallery.
	for i = 0, 10 do
		local side = if i % 2 == 0 then 1 else -1
		local angle = side * 0.55
		local y = 8.9 + math.sin(i * 0.6) * 0.48
		local cf = C((i - 5) * 1.83, y, -1.5 + (i - 5) * 0.36) * A(0, -0.19, angle)
		part(room, "Signature", V(2.22, 0.085, 4.5), cf, if side == 1 then paper else plaster)
		part(room, "Fold", V(2.22, 0.088, 0.09), cf * C(0, 0, 2.22), steel)
		part(room, "Suspension", V(0.025, 4.3, 0.025), cf * C(0, 0, -1.4) * A(0, 0, -angle) * C(0, 2.15, 0), ash)
	end
	for _, x in { b.minX + 0.5, b.maxX - 0.5 } do
		for z = b.minZ + 5, b.maxZ - 3, 8 do
			part(room, "Track", V(0.045, 0.08, 5.8), C(x, 7.8, z), paper, nil, Enum.Material.Neon)
		end
	end
end

local function mill(room, b, roof, motions)
	for _, side in { -1, 1 } do
		local x = side * (b.maxX - 0.53)
		part(room, "Belt rail", V(0.75, 0.47, b.maxZ - b.minZ), C(x, 6, -6), steel)
		for z = -23, 13, 12 do
			local center = C(x, 10.1, z) * A(0, math.pi / 2, 0)
			cylinder(room, "Wheel", 4.7, 0.5, center, concrete)
			cylinder(room, "Rim", 4.24, 0.54, center, ink)
			local rotor = model(room, "Feed wheel")
			rotor.WorldPivot = center
			for i = 0, 3 do
				part(rotor, "Spoke", V(0.18, 4.22, 0.62), center * A(0, 0, i * math.pi / 4), chalk)
			end
			cylinder(rotor, "Hub", 1.13, 0.78, center, paper)
			table.insert(motions, { model = rotor, frame = center, speed = side * 1.2 })
		end
	end
	for i = 1, 5 do
		local x = -10.8 + (i - 1) * 5.4
		for j = 1, 8 do
			local sign = if (i + j) % 2 == 1 then 1 else -1
			local cf = C(x, roof - 2.3, b.minZ + j * 6 - 3) * A(sign * 0.29, 0, 0)
			part(room, "Uncut web", V(3.3, 0.05, 6.26), cf, if sign == 1 then paper else concrete)
			part(room, "Registration stripe", V(0.1, 0.06, 6.24), cf * C(1.53, 0, 0), ash)
		end
	end
end

local function atrium(room, b, roof)
	for _, side in { -1, 1 } do
		local x = side * (b.maxX - 0.32)
		for z = b.minZ + 1, b.maxZ - 1, 3.1 do
			part(room, "Daylight", V(0.12, roof - 2.4, 2.8), C(x, roof / 2 + 0.6, z),
				rgb(217, 240, 255), nil, Enum.Material.Neon)
			part(room, "Fin", V(0.64, roof, 0.24), C(x - side * 0.29, roof / 2, z + 1.36) * A(0, side * 0.43, 0), plaster)
		end
	end
	for z = b.minZ + 2, b.maxZ - 1, 5.8 do
		for _, side in { -1, 1 } do
			local cf = C(side * 11.8, roof - 1.9, z) * A(0, 0, -side * 0.20)
			part(room, "Truss", V(24.25, 0.48, 0.52), cf, paper)
			part(room, "Reveal", V(24.25, 0.035, 0.35), cf * C(0, -0.24, 0), ash)
		end
	end
	for _, x in { -18.9, -9, 9, 18.9 } do
		part(room, "Window strip", V(0.19, 0.01, 37.95), C(x, -0.004, 0), paper, nil, Enum.Material.Neon)
	end
end

local function orrery(room, b, roof, motions)
	local gold, dawn = rgb(251,189,89), rgb(255,231,171)
	local violet, ivory = rgb(180,107,255), rgb(245,190,255)
	local slate, brass = rgb(38,43,56), rgb(170,128,84)
	local neon = Enum.Material.Neon
	local accents = {}
	local function light(p)
		p.CastShadow = false
		table.insert(accents, p)
	end
	-- The lowest point on the tilted outer orbit stays above the
	-- highest jump. The core faces the approach along the central aisle.
	local center = C(0,12.4,-9)*A(.326,0,0)
	local core = part(room, "Umbra", V(4.88,4.88,4.88), center, ink)
	core.Shape = Enum.PartType.Ball
	light(cylinder(room,"Solar rim",5.32,.15,center*C(0,0,-.33),gold,neon))
	cylinder(room,"Photosphere",5.02,.18,center*C(0,0,-.21),dawn,neon)
	for i, radius in {3.27,4.83,6.55} do
		local ring = model(room, "Orbit")
		local frame = center * (if i==1 then C() elseif i==2 then A(0,0,.49)*A(1.12,0,0) else A(0,0,-.32)*A(-1.37,0,0))
		ring.WorldPivot = frame
		local count = if i==1 then 36 else 40
		for j = 0, count - 2 do
			local cf = frame * A(0,0,j*2*math.pi/count) * C(0,radius,0)
			local color = if j<=4 then gold elseif i==2 then slate else brass
			local edge=part(ring,"Arc",V(2*radius*math.tan(math.pi/count)+.006,.084,.09),cf,color,nil,if j<=4 then neon else nil)
			if j<=4 then light(edge) end
			if i==1 and j%3==0 then
				local long=j%9==0
				part(ring,"Minute",V(if long then .13 else .065,if long then .93 else .37,.06),
					cf*C(0,if long then .64 else .37,0),slate)
			end
		end
		local bead=part(ring,"Satellite",V(.61,.61,.61),frame*C(0,radius,0),dawn,nil,neon)
		bead.Shape=Enum.PartType.Ball
		table.insert(motions, {model=ring,frame=frame,speed=if i==2 then -.65 else 1.2/i})
	end
	-- Light filters through the gap between successive blades.
	for side = -1,1,2 do
		for z = b.minZ+2,b.maxZ,4 do
			local cf=C(side*(b.maxX-.4),roof/2,z)
			part(room,"Basalt",V(.68,roof,3.57),cf,if z%8==2 then ink else slate)
			part(room,"Light joint",V(.15,roof*.79,.08),cf*C(-side*.33,.23,1.69),dawn,nil,neon)
		end
		for i=1,4 do
			local cf=C(side*(6.3+2.9*i),roof-1.06,b.minZ+1.2)
			part(room,"Vault rib",V(.21,6.9,.35),cf*A(0,0,-side*.44),slate)
		end
		-- A matched waxing and waning moon pressed into the entrance
		-- blocks. All the relief stays within their collision margin.
		local face=C(side*5,2.53,10.512)
		for _,x in {-1.73,1.73} do
			part(room,"Rebate",V(.055,3.83,.018),face*C(x,-.32,0),slate)
		end
		part(room,"Meridian",V(.025,3.8,.019),face*C(0,-.33,.006),brass)
		cylinder(room,"Die",2.01,.025,face*C(0,0,.014),ink)
		cylinder(room,"Rim",1.76,.022,face*C(0,0,.033),brass)
		cylinder(room,"Recess",1.715,.02,face*C(0,0,.053),slate)
		light(cylinder(room,"Crescent",1.13,.018,face*C(0,0,.068),gold,neon))
		cylinder(room,"Shadow",1.10,.018,face*C(side*.198,.071,.084),slate)
		for j=1,3 do
			local d=if j==2 then .167 else .097
			local cf=face*C(0,-1.07-j*.284,.045)*A(0,0,math.pi/4)
			light(part(room,"Star",V(d,d,.022),cf,gold,nil,neon))
		end
		for _,z in {6.3,3.12} do
			local cf=C(side*1.31,.008,z)*A(0,side*.77,0)
			part(room,"Approach",V(.09,.016,.85),cf,brass)
		end
	end
	for i=0,47 do
		local cf=C(0,0,-1)*A(0,i*math.pi/24,0)*C(0,-.002,7.95)
		part(room,"Inlay",V(.065,.014,if i%4==0 then 1.5 else .48),cf,steel)
	end
	local last
	return function(_,sim)
		local hue = if sim.corona then violet elseif sim.bestFan==3 then ivory else gold
		if hue==last then return end
		for _,p in accents do p.Color=hue end
		last=hue
	end
end

-- A flock of folded sheets runs on the room clock. All the wing panels
-- share their crease with the body and move in one batch.
local function flock(room)
	local root = model(room, "Paper swifts")
	local birds, parts, frames = {}, {}, {}
	local ochre = rgb(192, 133, 67)
	for i = 1, 9 do
		local scale = 0.87 + 0.13 * (i % 4)
		local bird = { body = {}, port = {}, starboard = {} }
		local function fold(group, a, b, c, tint)
			Art.triangle(a * scale, b * scale, c * scale, function(size, cf)
				local item = part(root, "Fold", size, cf, tint, "WedgePart")
				table.insert(parts, item)
				table.insert(group, { index = #parts, offset = cf })
			end)
		end
		local nose, chest = V(0, 0, -1.28), V(0, -0.27, 0.16)
		local front, back = V(0, 0, -0.83), V(0, 0, 0.58)
		for side = -1, 1, 2 do
			local wing = if side < 0 then bird.port else bird.starboard
			local tip, elbow = V(side * 1.96, 0.21, 0.84), V(side * 0.94, -0.09, 0.28)
			local edge = V(side * 0.23, -0.09, 0.24)
			fold(bird.body, front, back, edge, steel)
			fold(bird.body, nose, front, edge, paper)
			fold(bird.body, nose, edge, chest, ochre)
			fold(bird.body, edge, chest, V(side * 0.57, 0.12, 1.33), steel)
			fold(wing, front, tip, elbow, paper)
			fold(wing, front, elbow, back, ash)
			fold(wing, elbow, tip, V(side * 0.99, 0.02, 0.78), chalk)
		end
		table.insert(birds, bird)
	end
	local function pose(group, frame)
		for _, facet in group do frames[facet.index] = frame * facet.offset end
	end
	return function(time)
		for i, bird in birds do
			local phase = time * 0.41 + i * 2 * math.pi / #birds
			local beat = time * 5.5 + i * 1.71
			local radius = 7.5 + 1.4 * (i % 3)
			local x, z = radius * math.cos(phase), 16.8 * math.sin(phase)
			local height = 9.1 + 0.42 * (i % 3) + 0.16 * math.cos(beat)
			local tangent = V(-radius * math.sin(phase), 0, 16.8 * math.cos(phase))
			local here = V(x, height, z - 2)
			local body = CFrame.lookAt(here, here + tangent) * A(0, 0, 0.16)
			local lift = 0.12 + 0.41 * math.sin(beat)
			pose(bird.body, body)
			pose(bird.port, body * A(0, 0, -lift))
			pose(bird.starboard, body * A(0, 0, lift))
		end
		World:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function bindery(room, bounds)
	local gold = rgb(196, 148, 81)
	for side = -1, 1, 2 do
		local edge = side * (bounds.maxX - 0.16)
		-- Broad windows with a folded reveal. Thin floor lines lead to each aisle.
		for z = bounds.minZ + 3, bounds.maxZ - 2, 6 do
			local pane = part(room, "Morning light", V(0.10, 10.8, 5.4), C(edge, 7.2, z),
				rgb(255, 244, 215), nil, Enum.Material.Neon)
			pane.CastShadow = false
			part(room, "Sill", V(0.43, 0.18, 5.48), C(edge, 1.76, z), paper)
			part(room, "Window crease", V(0.46, 11.1, 0.13), C(edge, 7.2, z - 2.76) * A(0, side * 0.6, 0), ash)
			-- The ceiling folds open along the central skylight.
			local frame = C(side * 9.8, 13.35, z) * A(0, 0, -side * 0.25)
			part(room, "Canopy", V(13.9, 0.19, 5.8), frame, paper)
			part(room, "Rafter", V(14.05, 0.72, 0.31), frame * C(0, -0.33, -2.92), concrete)
			part(room, "Gilt edge", V(14, 0.05, 0.32), frame * C(0, -0.71, -2.92), gold)
		end
		for i = 1, 2 do
			local x = side * (8 + i * 0.2)
			part(room, "Aisle", V(0.055, 0.016, 47), C(x, 0, -2), gold)
		end
	end
	return flock(room)
end

local function bindingTable(room, x, z, w, d, h)
	local gold = rgb(207, 164, 92)
	part(room, "Case", V(w - 0.22, h - 0.43, d - 0.22), C(x, h / 2, z), steel)
	part(room, "Linen top", V(w, 0.2, d), C(x, h - 0.1, z), paper)
	for side = -1, 1, 2 do
		local face = C(x, 0, z) * A(0, if side == -1 then math.pi else 0, 0) * C(0, 0, d / 2 - 0.06)
		part(room, "Spine", V(w - 0.35, h - 0.72, 0.14), face * C(0, h / 2, 0), plaster)
		for _, f in {-0.42, -0.32, 0.32, 0.42} do
			part(room, "Band", V(0.16, h - 0.51, 0.17), face * C(w * f, h / 2, 0), gold)
		end
		for sign = -1, 1, 2 do
			part(room, "Lift", V(0.94, 0.11, 0.06),
				face * C(0.405 * sign, h / 2, 0.09) * A(0, 0, -0.52 * sign), ink)
		end
	end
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

local function cover(room, wall)
	local x, z, w, d, h = wall.x, wall.z, wall.w, wall.d, wall.h
	-- The floor sits at -.01. Layer the two contact bands below its
	-- expansion joints, without painting over the edge of the cover.
	for i, margin in {.56,.19} do
		local band = part(room, "Contact band", V(w+margin,.002,d+margin), C(x,-.011+i*.003,z), steel)
		band.CastShadow = false
		band.Transparency = if i==1 then .91 else .835
	end
	part(room, "Recessed foot", V(w - 0.20, 0.22, d - 0.20), C(x, 0.11, z), steel)
	if wall.finish == "case" then
		local rise = h - 0.22
		local center = C(x, h / 2 + 0.11, z)
		part(room, "Type case", V(w - 0.09, rise - 0.25, d - 0.09), center, chalk)
		for _, side in {-1, 1} do
			part(room, "Skid", V(w, 0.126, d), center * C(0, side * (rise / 2 - 0.063), 0), if side == 1 then paper else steel)
			part(room, "Strap", V(0.12, rise + 0.02, d + 0.02), center * C(side * w * 0.32, 0, 0), ash)
			for _, face in {-1, 1} do
				part(room, "Buckle", V(0.23, 0.35, 0.05), center * C(side * w * 0.32, -rise * 0.23, face * d/2), ink)
				part(room, "Tab", V(0.182, 0.063, 0.06), center * C(side * w * 0.32, -rise * 0.25, face * d/2), rgb(239, 173, 80))
			end
		end
		for i = 1, 3 do
			part(room, "Signature", V(w - 0.08, 0.028, d - 0.08), center * C(0, rise * (0.09 + i * 0.066), 0), concrete)
		end
	elseif wall.finish == "bed" then
		part(room, "Tension bed", V(w - 0.16, h - 0.4, d - 0.16), C(x, h / 2, z), concrete)
		part(room, "Worktop", V(w, 0.2, d), C(x, h - 0.10, z), paper)
		for side = -1, 1, 2 do
			part(room, "Tension bar", V(0.1, h - 0.36, d), C(x + side * (w / 2 - 0.19), h/2, z), steel)
			part(room, "Bed line", V(w - 0.7, 0.045, 0.03), C(x, h - 0.25, z + side * (d / 2 - 0.08)), rgb(222, 159, 64))
		end
	elseif wall.finish == "spool" then
		part(room, "Heddle frame", V(w, h - 0.22, d), C(x, (h + 0.22) / 2, z), ash)
		for i = 0, 9 do
			local edge = C(x, 0.34 + i * (h - 0.42) / 9, z)
			part(room, "Thread", V(w + 0.035, 0.18, d + 0.035), edge, if i == 6 then rgb(246, 176, 67) else plaster)
		end
	elseif wall.finish == "binding" then
		bindingTable(room, x, z, w, d, h)
	elseif wall.finish == "press" then
		press(room, x, z, w, d, h)
	elseif wall.finish == "bench" then
		part(room, "Seat", V(w, 0.35, d), C(x, h - 0.175, z), paper)
		part(room, "Slab", V(w - 0.45, h - 0.53, d - 0.45), C(x, h / 2 - 0.09, z), concrete)
		for n = 1, 9 do
			part(room, "Slat", V(0.028, 0.36, d + 0.01), C(x - w / 2 + w * n / 10, h - 0.175, z), ash)
		end
	elseif wall.finish == "obelisk" then
		-- Meet the cap at its underside. Overlapping side faces flicker during strafes.
		part(room, "Basalt block", V(w, h - 0.42, d), C(x, h / 2 + 0.01, z), steel)
		part(room, "Gilt line", V(w + 0.01, 0.045, d + 0.01), C(x, h - 0.3, z), rgb(235, 195, 120), nil, Enum.Material.Neon)
		part(room, "Top", V(w, 0.2, d), C(x, h - 0.1, z), ink)
	elseif wall.finish == "folios" then
		-- Monumental trimmed folios, with dark spacers caught between the signatures.
		local layers = 5
		local rise = (h - 0.22) / layers
		part(room, "Binding", V(w - 0.24, h - 0.22, d - 0.24), C(x, (h + 0.22) / 2, z), ash)
		for i = 1, layers do
			local inset = (i % 3) * 0.055
			part(room, "Cut stock", V(w - inset, rise - 0.057, d - inset),
				C(x + inset / 2, 0.22 + rise * (i - 0.5), z - inset / 2),
				i % 2 == 0 and chalk or paper)
		end
	elseif wall.finish == "cabinet" then
		part(room, "Type cabinet", V(w, h - 0.22, d), C(x, (h + 0.22) / 2, z), concrete)
		for i = 1, 4 do
			local y = 0.35 + (i - 0.5) * (h - 0.5) / 4
			part(room, "Type drawer", V(w - 0.18, (h - 0.65) / 4, 0.08),
				C(x, y, z + d / 2), chalk)
			part(room, "Drawer pull", V(0.65, 0.08, 0.09), C(x, y + 0.07, z + d / 2 + 0.05), steel)
		end
	else
		part(room, "Cast plinth", V(w - 0.10, h - 0.34, d - 0.10), C(x, (h - 0.34) / 2 + 0.22, z), plaster)
		part(room, "Honed cap", V(w, 0.12, d), C(x, h - 0.06, z), paper)
	end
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

-- In the Loom, an overhead shuttle passes between two sets of heddles.
-- The rising and falling threads always meet at the ends of each span.
local function loom(room, b)
	local moving, frames, ribbons = {}, {}, {}
	local function mobile(item)
		table.insert(moving, item)
		return #moving
	end
	for _, x in {-18.65, 18.65} do
		for i = -4, 4 do
			local base = C(x, 7.6, -2 + i * 5)
			part(room, "Loom bay", V(0.3, 13.7, 4.65), base, if i % 2 == 0 then paper else plaster)
			part(room, "Light well", V(0.42, 11.4, 0.35), base * C(0, 0, 2.1), paper, nil, neon)
		end
	end
	for _, z in {-21, -10, 1, 12} do
		part(room, "Lintel", V(37.5, 0.48, 0.48), C(0, 12.15, z), steel)
		for _, x in {-13, -7, 7, 13} do
			part(room, "Suspension", V(0.09, 3.6, 0.09), C(x, 13.85, z), ash)
		end
	end
	for i = -6, 6 do
		local x = i * 2.75
		local color = if i == 0 then gold elseif math.abs(i) == 1 then steel elseif i % 2 == 0 then paper else concrete
		for j = 0, 2 do
			local z = -21 + j * 11
			local wide = if i == 0 then 0.5 else 1.58
			local size = V(wide, 0.092, math.sqrt(5.5^2 + 2.45^2))
			local pair = {}
			for side = 1, 2 do
				pair[side] = mobile(part(room, "Ribbon", size, C(), color, nil, if i == 0 then neon else nil))
			end
			table.insert(ribbons, {x = x, z = z, side = if (i + j) % 2 == 0 then 1 else -1, pair = pair})
		end
	end
	local shuttle = mobile(part(room, "Shuttle", V(5.4, 0.38, 0.52), C(), ink))
	local light = mobile(part(room, "Shuttle thread", V(4.8, 0.055, 0.54), C(), gold, nil, neon))
	local previous
	return function(t)
		if previous == t then return end
		previous = t
		local lift = 2.45 * math.sin(t * 1.8 + 0.9)
		local span = math.sqrt(5.5^2 + lift^2)
		local angle = math.atan2(lift, 5.5)
		for _, strip in ribbons do
			local y = 12.15 + strip.side * lift * 0.5
			for j, index in strip.pair do
				local p = moving[index]
				p.Size = V(p.Size.X, p.Size.Y, span)
				local sign = if j == 1 then -1 else 1
				frames[index] = C(strip.x, y, strip.z + 5.5 + sign * 2.75) * A(sign * angle * strip.side, 0, 0)
			end
		end
		frames[shuttle] = C(14 * math.sin(t * 1.8), 9.2, -4.5)
		frames[light] = frames[shuttle] * C(0, -0.191, 0)
		World:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- A levitating faceted seal and a low, hollow mark leave the sightline open.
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
			glass.Parent = seal
			for i = 1, 4 do
				grains[i] = part(seal, "Sand", V(.054, .079, .054), hidden, rgb(255, 202, 61), nil, neon)
			end
		end
		local t = sim.renderTime or sim.worldTime
		local frame = C(seat.x, seat.y + 1.32 + math.sin(3 * t) * 0.11, seat.z) * A(0, 2.1 * t, 0)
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
				local y = gravity * ((t * 1.9 + i / 4) % 1) * .59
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
	local titlePanel = part(room, "Gallery lettering", V(10, 0.98, 0.1), C(gateX, 8.3, gateZ + .18), paper)
	local nameLabel = letter(titlePanel, string.upper(exit.title or title), ink)
	local exitPanel = part(room, "Exit signal", V(if exit.label then 6.3 else 2.3, 0.56, 0.15), C(gateX, 7.02, gateZ + 0.12), ink)
	local caption = if exit.label then string.upper(exit.label) .. (if exit.risk then "   2X" else "") else "EXIT"
	local exitLabel = letter(exitPanel, caption, if exit.label then stripe else paper)
	local apron = part(room, "Exit threshold", V(5.8, 0.02, 1.1), C(gateX, 0.005, exit.z), plaster)
	local active, aperture = false, 0
	local relief
	local function emblem(t)
		local lift = t * t * (3 - 2 * t)
		return C(gateX, 9.79 + .26 * lift, gateZ + .57 + lift * .33)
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

local function interior(room, b, width, depth, cx, cz, roof, scene)
	for _, side in ipairs({ -1, 1 }) do
		local wallX = cx + side * (width + 0.55) / 2
		part(room, "Gallery wall", V(0.55, roof, depth + 1), C(wallX, roof / 2, cz), chalk)
		part(room, "Skirting", V(0.08, 0.28, depth), C(wallX - side * 0.29, 0.14, cz), concrete)
		for z = b.minZ + 4, b.maxZ - 1, 8 do
			part(room, "Wall return", V(0.48, roof, 0.36),
				C(wallX - side * 0.18, roof / 2, z), plaster)
		end
		if scene == "gallery" then
			impression(room, wallX - side * 0.34, side < 0 and 8.8 or -3.0, side < 0 and 1 or 2)
		end
	end
	part(room, "Intake wall", V(width, roof, 0.55), C(cx, roof / 2, b.maxZ + 0.28), plaster)
	part(room, "North wall", V(width, roof, 0.55), C(cx, roof / 2, b.minZ - 0.28), paper)
	for _, side in ipairs({ -1, 1 }) do
		-- A high band of clerestory glass behind shallow mullions.
		local wingX = cx + side * (width * 0.33)
		part(room, "Clerestory frame", V(8.1, 2.3, 0.15), C(wingX, 8.45, b.minZ + 0.08), concrete)
		local glass = part(room, "Frosted clerestory", V(7.9, 2.12, 0.17),
			C(wingX, 8.45, b.minZ + 0.10), paper, nil, Enum.Material.Neon)
		glass.CastShadow = false
		for i = -1, 1 do
			part(room, "Glazing bar", V(0.12, 2.15, 0.12), C(wingX + i * 1.97, 8.45, b.minZ + 0.2), plaster)
		end
	end
	if scene=="eclipse" then
		for z=b.minZ+3,b.maxZ-1,6 do
			for side=-1,1,2 do
				local cf=C(side*12.1,roof+.6,z)*A(0,0,-side*.22)
				part(room,"Clerestory vault",V(17,.26,4.35),cf,plaster)
				part(room,"Seam",V(17,.27,.12),cf*C(0,-.012,2.17),steel)
			end
		end
		return
	end
	-- The open strip throws daylight between the opaque roof bays.
	for _, side in ipairs({ -1, 1 }) do
		local bay = (width - 6.0) / 2
		part(room, "Roof bay", V(bay, 0.4, depth),
			C(cx + side * (3 + bay / 2), roof + 0.22, cz), plaster)
	end
	for z = b.minZ + 2, b.maxZ, 7 do
		part(room, "Concrete crossbeam", V(width, 0.54, 0.24), C(cx, roof - 0.23, z), plaster)
	end
end

-- Anchor figures in diffuse daylight. A lifted foot loses the darkest
-- center first. Follow the soles through a slide, then spread a
-- softer shadow under the back as the shoulders approach the floor.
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
	local width, depth = b.maxX - b.minX, b.maxZ - b.minZ
	local cx, cz = (b.minX + b.maxX) / 2, (b.minZ + b.maxZ) / 2
	local scene = level.scene
	local roof = ({ gallery = 11.2, press = 13.5, lightwell = 15, eclipse = 20.4, bindery = 15.8, loom = 15.8 })[scene]
	local motions = {}
	local old = { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
		ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness,
		ExposureCompensation = Lighting.ExposureCompensation,
		FogColor = Lighting.FogColor, FogStart = Lighting.FogStart, FogEnd = Lighting.FogEnd }
	-- Keep nearby red glass saturated. Distant structural lines recede
	-- into daylight, with extra range in the open city and dark orrery.
	local dark, city, train = scene == "eclipse", scene == "skyline", scene=="express"
	Lighting.FogColor = if dark then rgb(207,218,232) elseif train then rgb(167,202,221) else rgb(222,244,249)
	Lighting.FogStart = if dark or city or train then 13 else 5
	Lighting.FogEnd = if dark then 127 elseif city then 149 elseif train then 174 else 91
	Lighting.Ambient = if dark then rgb(134,139,153) elseif train then rgb(163,171,186) else rgb(180,186,191)
	Lighting.OutdoorAmbient = rgb(203,211,218)
	Lighting.ClockTime = if scene == "lightwell" then 14.3 else 12.6
	Lighting.Brightness = if dark then 1.75 else 2.0
	Lighting.ExposureCompensation = if train then -.085 elseif dark then 0.02 else 0.18
	local bloom = Instance.new("BloomEffect")
	bloom.Name = "Skylight"
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.18, 18, 0.93
	bloom.Parent = Lighting
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "Print stock"
	grade.Contrast = if dark then .075 else .055
	grade.Saturation = 0.06
	grade.TintColor = if scene == "press" then rgb(255, 247, 232) else rgb(248, 251, 255)
	grade.Parent = Lighting

	part(room, "Ground", V(width + 2, 0.4, depth + 2), C(cx, -0.21, cz), if dark then chalk else rgb(235,238,236))
	for x = b.minX + 4, b.maxX - 1, 8 do
		part(room, "Stone joint", V(0.035, 0.015, depth), C(x, -0.007, cz), concrete)
	end
	for z = b.minZ + 4, b.maxZ - 1, 8 do
		part(room, "Stone joint", V(width, 0.015, 0.035), C(cx, -0.007, z), concrete)
	end
	if not city and not train then interior(room, b, width, depth, cx, cz, roof, scene) end
	for _, wall in ipairs(level.walls) do cover(room, wall) end
	local fly,clearMotion
	if scene == "gallery" then
		relief(room, b)
	elseif scene == "press" then
		mill(room, b, roof, motions)
	elseif scene == "lightwell" then
		atrium(room, b, roof)
	elseif scene == "eclipse" then
		fly = orrery(room, b, roof, motions)
	elseif scene == "bindery" then
		fly = bindery(room, b)
	elseif scene == "loom" then
		fly = loom(room, b)
	elseif scene == "skyline" then
		fly = skyline(room, level, part)
	elseif train then
		fly,clearMotion=express(room,level,part)
	end

	local gates = {}
	for i, exit in level.gates or {level.exit} do
		table.insert(gates, gate(room, b, exit, level.title, level.offers and level.offers.doors[i]))
	end
	local syncTokens = level.seal and tokens(room, level.seal)
	local poseShadow, syncShadows, clearShadows = shadows(room)
	local env = { model = room, shadow = poseShadow, resetShadows = syncShadows }
	local panes, marks = {}, {}
	function env:signs(visible,fade)
		for _, door in gates do door.signs(visible,fade or 0) end
	end
	function env:sync(sim,lean)
		syncShadows(sim.renderTime or sim.worldTime)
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
		for _, motion in motions do
			motion.model:PivotTo(motion.frame * A(0, 0, motion.speed * (sim.renderTime or sim.worldTime)))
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
