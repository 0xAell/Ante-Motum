-- All geometry is built from local Roblox primitives. No asset requests during play.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local World = game:GetService("Workspace")

local Art = {}
local V = Vector3.new
local C = CFrame.new
local A = CFrame.Angles
local rgb = Color3.fromRGB
local paper, chalk, plaster = rgb(245, 245, 240), rgb(223, 224, 220), rgb(197, 200, 197)
local concrete, ash, ink = rgb(167, 172, 170), rgb(110, 115, 114), rgb(31, 33, 34)
local black, steel = rgb(17, 18, 19), rgb(69, 73, 74)
local red, ruby, oxblood = rgb(229, 25, 33), rgb(190, 12, 26), rgb(147, 10, 24)
local flare = rgb(251, 45, 48)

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

local function cover(room, wall)
	local x, z, w, d, h = wall.x, wall.z, wall.w, wall.d, wall.h
	part(room, "Recessed foot", V(w - 0.20, 0.22, d - 0.20), C(x, 0.11, z), steel)
	if wall.finish == "folios" then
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

function Art.build(level, parent)
	local room = model(parent, level.title)
	local b = level.bounds
	local width, depth = b.maxX - b.minX, b.maxZ - b.minZ
	local cx, cz = (b.minX + b.maxX) / 2, (b.minZ + b.maxZ) / 2
	local roof = 11.2
	local old = { Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
		ClockTime = Lighting.ClockTime, Brightness = Lighting.Brightness,
		ExposureCompensation = Lighting.ExposureCompensation }
	Lighting.Ambient = rgb(135, 133, 134)
	Lighting.OutdoorAmbient = rgb(175, 178, 179)
	Lighting.ClockTime = 13.6
	Lighting.Brightness = 1.75
	Lighting.ExposureCompensation = 0.02

	part(room, "Ground", V(width + 2, 0.4, depth + 2), C(cx, -0.21, cz), chalk)
	for x = b.minX + 4, b.maxX - 1, 8 do
		part(room, "Stone joint", V(0.035, 0.015, depth), C(x, -0.007, cz), concrete)
	end
	for z = b.minZ + 4, b.maxZ - 1, 8 do
		part(room, "Stone joint", V(width, 0.015, 0.035), C(cx, -0.007, z), concrete)
	end
	for _, side in ipairs({ -1, 1 }) do
		local wallX = cx + side * (width + 0.55) / 2
		part(room, "Gallery wall", V(0.55, roof, depth + 1), C(wallX, roof / 2, cz), chalk)
		part(room, "Skirting", V(0.08, 0.28, depth), C(wallX - side * 0.29, 0.14, cz), concrete)
		for z = b.minZ + 4, b.maxZ - 1, 8 do
			part(room, "Wall return", V(0.48, roof, 0.36),
				C(wallX - side * 0.18, roof / 2, z), plaster)
		end
		impression(room, wallX - side * 0.34, side < 0 and 8.8 or -3.0, side < 0 and 1 or 2)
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
	-- The open strip throws daylight between the opaque roof bays.
	for _, side in ipairs({ -1, 1 }) do
		local bay = (width - 6.0) / 2
		part(room, "Roof bay", V(bay, 0.4, depth),
			C(cx + side * (3 + bay / 2), roof + 0.22, cz), plaster)
	end
	for z = b.minZ + 2, b.maxZ, 7 do
		part(room, "Concrete crossbeam", V(width, 0.54, 0.24), C(cx, roof - 0.23, z), plaster)
	end
	for _, wall in ipairs(level.walls) do cover(room, wall) end

	local gateX, gateZ = level.exit.x, b.minZ + 0.12
	part(room, "Airlock reveal", V(6.25, 6.75, 0.25), C(gateX, 3.375, gateZ), ink)
	local leaves = {}
	local centers = {}
	for idx, side in ipairs({ -1, 1 }) do
		local center = C(gateX + side * 1.41, 3.19, gateZ + 0.18)
		centers[idx] = center
		leaves[idx] = part(room, "Sliding leaf", V(2.79, 6.38, 0.2), center, concrete)
	end
	local titlePanel = part(room, "Gallery lettering", V(10.0, 0.98, 0.1), C(gateX, 8.3, gateZ), paper)
	letter(titlePanel, string.upper(level.title), ink)
	local exitPanel = part(room, "Exit signal", V(2.3, 0.56, 0.15), C(gateX, 7.02, gateZ + 0.12), ink)
	local exitLabel = letter(exitPanel, "EXIT", paper)
	local apron = part(room, "Exit threshold", V(5.8, 0.02, 1.1), C(gateX, 0.005, level.exit.z), plaster)
	local env = { model = room }
	local active = false
	local motions = {}
	function env:exit(open)
		if active == open then return end
		active = open
		for _, motion in ipairs(motions) do motion:Cancel() end
		table.clear(motions)
		for idx, side in ipairs({ -1, 1 }) do
			local offset = open and side * 2.86 or 0
			local motion = TweenService:Create(leaves[idx], TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ CFrame = centers[idx] * C(offset, 0, 0) })
			motion:Play()
			table.insert(motions, motion)
		end
		apron.Color = open and red or plaster
		exitPanel.Color = open and ruby or ink
		exitLabel.TextColor3 = paper
	end
	function env:destroy()
		for _, motion in ipairs(motions) do motion:Cancel() end
		room:Destroy()
		for property, value in pairs(old) do Lighting[property] = value end
	end
	return env
end

-- Bone-local geometry is cached once. All visible pieces of an actor move in one engine call.
local function puppet(parent, name, castsShadow)
	local root = model(parent, name)
	local pieces, offsets, worldFrames = {}, {}, {}
	local function bone()
		return {}
	end
	local function add(group, name_, size, offset, color, className)
		local item = part(root, name_, size, offset, color, className)
		item.CastShadow = castsShadow
		local i = #pieces + 1
		pieces[i], offsets[i], worldFrames[i] = item, offset, offset
		table.insert(group, i)
		return item
	end
	local function place(group, frame)
		for _, i in ipairs(group) do worldFrames[i] = frame * offsets[i] end
	end
	local function commit()
		World:BulkMoveTo(pieces, worldFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	return root, bone, add, place, commit
end

-- Split along the altitude of the longest edge. Two native solid wedges make a flat triangular facet.
local function facet(add, group, a, b, c, color)
	local ab, bc, ca = (a - b).Magnitude, (b - c).Magnitude, (c - a).Magnitude
	if ab >= bc and ab >= ca then
		a, b, c = c, a, b
	elseif ca >= ab and ca >= bc then
		a, b, c = b, c, a
	end
	local along = (c - b).Unit
	local foot = b + along * (a - b):Dot(along)
	local rise = a - foot
	if rise.Magnitude < 0.003 then return end
	local up = rise.Unit
	for _, tip in ipairs({ b, c }) do
		local run = foot - tip
		if run.Magnitude > 0.012 then
			local back = run.Unit
			local edge = CFrame.fromMatrix((tip + a) / 2, up:Cross(back), up, back)
			add(group, "Cut plane", V(0.016, rise.Magnitude, run.Magnitude), edge, color, "WedgePart")
		end
	end
end

local function ring(rx, y, front, back)
	return {
		V(-rx * 0.65, y, -front), V(rx * 0.65, y, -front), V(rx, y, -front * 0.03),
		V(rx * 0.68, y, back), V(-rx * 0.68, y, back), V(-rx, y, -front * 0.03),
	}
end

local function crystal(add, group, top, bottom, crown, base)
	local shades = { red, ruby, oxblood, ruby, ruby, red }
	for i = 1, #top do
		local j = i % #top + 1
		facet(add, group, top[i], top[j], bottom[i], shades[i])
		facet(add, group, bottom[i], top[j], bottom[j], i == 1 and flare or shades[i])
		facet(add, group, top[i], crown, top[j], i <= 2 and flare or red)
		facet(add, group, bottom[i], bottom[j], base, i <= 2 and ruby or oxblood)
	end
end

-- A tapered prism with a three-plane front. Its length runs along the local Y axis.
local function limb(add, group, name, length, topWidth, bottomWidth, depth, color, shadow)
	local thin = math.min(topWidth, bottomWidth)
	local delta = (math.max(topWidth, bottomWidth) - thin) / 2
	add(group, name, V(thin, length, depth), C(), color)
	if delta < 0.001 then return end
	local back = topWidth > bottomWidth and Vector3.yAxis or -Vector3.yAxis
	for _, side in ipairs({ -1, 1 }) do
		local up = Vector3.xAxis * side
		local center = V(side * (thin + delta) / 2, 0, 0)
		add(group, name, V(depth, delta, length),
			CFrame.fromMatrix(center, up:Cross(back), up, back), side == 1 and shadow or color, "WedgePart")
	end
end

local function firearm(add, group)
	add(group, "Grip", V(0.19, 0.36, 0.23), C(0, 0.015, 0.005) * A(-0.19, 0, 0), black)
	add(group, "Receiver", V(0.245, 0.16, 0.71), C(0, 0.196, -0.205), ink)
	add(group, "Slide", V(0.24, 0.17, 0.83), C(0, 0.325, -0.232), steel)
	add(group, "Top rib", V(0.19, 0.035, 0.73), C(0, 0.417, -0.233), ink)
	local muzzle = add(group, "Barrel face", V(0.13, 0.10, 0.024), C(0, 0.322, -0.654), black)
	add(group, "Blade sight", V(0.055, 0.065, 0.062), C(0, 0.454, -0.57), black)
	add(group, "Rear sight", V(0.14, 0.055, 0.05), C(0, 0.455, 0.07), black)
	add(group, "Guard bow", V(0.082, 0.045, 0.28), C(0, 0.008, -0.216), ink)
	add(group, "Guard return", V(0.082, 0.15, 0.045), C(0, 0.080, -0.344) * A(-0.12, 0, 0), ink)
	return muzzle
end

function Art.gun(parent)
	local root = model(parent, "Sidearm")
	firearm(function(_, name, size, frame, color)
		return part(root, name, size, frame, color)
	end, nil)
	root.WorldPivot = CFrame.identity
	return root
end

local function segment(a, b)
	local up = (a - b).Unit
	local right = up:Cross(Vector3.zAxis)
	if right.Magnitude < 0.02 then right = up:Cross(Vector3.xAxis) end
	right = right.Unit
	return CFrame.fromMatrix((a + b) / 2, right, up, right:Cross(up))
end

function Art.enemy(parent)
	local root, bone, add, place, commit = puppet(parent, "Impression", true)
	local pelvis, chest, head, neck, weapon = bone(), bone(), bone(), bone(), bone()
	limb(add, pelvis, "Hips", 0.44, 0.70, 0.55, 0.43, ruby, oxblood)
	crystal(add, chest, ring(0.56, 0.32, 0.255, 0.21), ring(0.305, -0.54, 0.17, 0.17),
		V(0, 0.53, -0.015), V(0, -0.67, 0))
	add(neck, "Neck", V(0.20, 0.26, 0.21), C(), ruby)
	crystal(add, head, ring(0.307, 0.15, 0.275, 0.19), ring(0.226, -0.19, 0.24, 0.16),
		V(-0.04, 0.33, 0.03), V(0, -0.31, -0.105))
	local arms, legs = {}, {}
	for _, side in ipairs({ -1, 1 }) do
		local upper, lower, hand = bone(), bone(), bone()
		limb(add, upper, "Upper arm", 0.60, 0.335, 0.205, 0.30, red, ruby)
		limb(add, lower, "Forearm", 0.60, 0.255, 0.160, 0.245, red, ruby)
		add(hand, "Palm", V(0.215, 0.245, 0.25), A(-0.16, 0, -side * 0.16), ruby)
		arms[side] = { upper, lower, hand }
		local thigh, shin, foot = bone(), bone(), bone()
		limb(add, thigh, "Thigh", 0.93, 0.43, 0.27, 0.40, ruby, oxblood)
		limb(add, shin, "Shin", 0.85, 0.285, 0.19, 0.29, red, ruby)
		add(foot, "Heel", V(0.255, 0.255, 0.38), C(0, 0, -0.09), ruby)
		add(foot, "Toe", V(0.25, 0.18, 0.25), C(0, -0.032, -0.28) * A(-0.10, 0, 0), oxblood)
		legs[side] = { thigh, shin, foot }
	end
	local muzzle = firearm(add, weapon)
	local actor = { model = root }
	function actor:pose(x, z, yaw, stride, windup, stagger, gun)
		local walk = math.sin(stride or 0)
		local tell, hit = math.clamp(windup or 0, 0, 1), math.clamp(stagger or 0, 0, 1)
		local armed = gun == "pistol"
		local floor = C(x, 0, z) * A(0, -yaw, 0)
		local bob = -0.065 * walk * walk
		local lean = A(-0.05 - 0.08 * tell + 0.28 * hit, 0, 0.07 * hit)
		local body = floor * C(0, 1.94 + bob, 0) * lean * C(0, -1.94, 0)
		place(pelvis, body * C(0, 1.93, 0))
		place(chest, body * C(0, 2.76, 0))
		place(neck, body * C(0, 3.32, -0.008))
		place(head, body * C(0, 3.69, -0.055) * A(0.06 - hit * 0.28, 0.03 * walk, hit * 0.18))

		for _, side in ipairs({ -1, 1 }) do
			local step = side * walk
			local hip = V(side * 0.23, 1.85 + bob, 0)
			local knee = V(side * 0.265, 0.97 - math.max(step, 0) * 0.09, -0.12 - step * 0.255)
			local ankle = V(side * 0.29, 0.18 + math.max(step, 0) * 0.12, 0.065 - step * 0.31)
			local leg = legs[side]
			place(leg[1], floor * segment(hip, knee))
			place(leg[2], floor * segment(knee, ankle))
			place(leg[3], floor * C(ankle) * A(0.10 * step, -side * 0.10, 0))

			local shoulder = V(side * 0.48, 3.08, 0)
			local elbow, wrist
			if armed then
				elbow = V(side * (side == 1 and 0.52 or 0.39), 2.72 + tell * 0.11, -0.35)
				wrist = V(side == 1 and 0.23 or 0.045, 2.81 + tell * 0.25, -0.81)
			else
				local lead = side == 1 and tell or -0.22 * tell
				elbow = V(side * 0.61, 2.58 + 0.20 * lead, -0.18 - 0.21 * lead + step * 0.08)
				wrist = V(side * (0.43 - 0.17 * lead), 2.87 + 0.15 * lead, -0.61 - 0.41 * lead + step * 0.10)
			end
			local arm = arms[side]
			place(arm[1], body * segment(shoulder, elbow))
			place(arm[2], body * segment(elbow, wrist))
			place(arm[3], body * C(wrist))
			if side == 1 then
				-- Fists and disarmed actors keep the cached mesh below the floor.
				place(weapon, armed and body * C(wrist + V(0, 0.045, -0.08)) or floor * C(0, -12, 0))
			end
		end
		commit()
	end
	function actor:muzzle() return muzzle.Position end
	function actor:destroy() root:Destroy() end
	return actor
end

function Art.hands(parent)
	local root, bone, add, place, commit = puppet(parent, "First person", false)
	local weapon = bone()
	local muzzle = firearm(add, weapon)
	local arms = {}
	local glove = rgb(209, 211, 207)
	for _, side in ipairs({ -1, 1 }) do
		local forearm, palm = bone(), bone()
		limb(add, forearm, "Sleeve", 0.68, 0.285, 0.185, 0.25, plaster, concrete)
		add(palm, "Cuff", V(0.25, 0.21, 0.19), C(0, -0.015, 0.17), ink)
		add(palm, "Hand", V(0.245, 0.225, 0.28), C(), glove)
		add(palm, "Knuckles", V(0.242, 0.16, 0.135), C(0, 0.024, -0.126) * A(-0.28, 0, 0), chalk)
		add(palm, "Thumb", V(0.087, 0.12, 0.19),
			C(-side * 0.119, -0.012, -0.025) * A(-0.18, side * 0.27, 0), plaster)
		arms[side] = { forearm, palm }
	end
	local rig = { model = root }
	function rig:pose(cameraCFrame, equipped, kick, punch, grab, time)
		kick = math.clamp(kick or 0, 0, 1)
		punch = math.clamp(punch or 0, 0, 1)
		grab = math.clamp(grab or 0, 0, 1)
		local t = time or 0
		local armed = equipped == "pistol"
		local drift = V(0.006 * math.sin(t * 1.25), 0.008 * math.cos(t * 1.46), 0)
		local camera = cameraCFrame * C(drift)
		for _, side in ipairs({ -1, 1 }) do
			local wrist
			if side == 1 and armed then
				wrist = V(0.49, -0.60 + kick * 0.12, -0.91 + kick * 0.17)
			elseif side == 1 then
				wrist = V(0.45 - punch * 0.35, -0.50 + punch * 0.32, -0.82 - punch * 0.70)
			else
				local rest = armed and V(-0.18, -0.76, -0.74) or V(-0.44, -0.52, -0.83)
				wrist = rest:Lerp(V(-0.13, -0.27, -1.42), grab) + V(0, -0.04 * punch, 0)
			end
			local elbow = V(side * 0.67, -1.01 + (side == 1 and kick * 0.05 or 0), -0.15)
			local hand = camera * C(wrist) * A(-0.10 + (side == 1 and kick * 0.34 or 0),
				side * 0.14, side * (armed and -0.12 or -0.22))
			local arm = arms[side]
			-- Forearms meet the cuff even at the end of a full extension.
			local cuff = wrist + V(0, -0.016, 0.14)
			local base = cuff + (elbow - cuff).Unit * 0.63
			place(arm[1], camera * segment(base, cuff))
			place(arm[2], hand)
		end
		if armed then
			place(weapon, camera * C(0.49, -0.61 + kick * 0.12, -0.90 + kick * 0.17)
				* A(0.015 + kick * 0.36, 0.125, -0.045))
		else
			place(weapon, camera * C(0, -20, 1))
		end
		commit()
	end
	function rig:muzzle() return muzzle.Position end
	function rig:destroy() root:Destroy() end
	return rig
end

return Art
