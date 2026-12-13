-- Geometry and the retargeted Sentinel shells are bundled with the place.
local Crown = require(script.Parent:WaitForChild("Crown"))
local Gait = require(script.Parent:WaitForChild("Gait"))
local Sentinel = require(script.Parent:WaitForChild("Sentinel"))
local Shell = require(script.Parent:WaitForChild("EmitterShell"))
local Sleeve = require(script.Parent:WaitForChild("Sleeve"))
local SupportHand = require(script.Parent:WaitForChild("SupportHand"))
local Zenith = require(script.Parent:WaitForChild("Zenith"))
local Viewmodel = require(script.Parent:WaitForChild("Viewmodel"))
local World = game:GetService("Workspace")

local Art = {}
local V = Vector3.new
local C = CFrame.new
local A = CFrame.Angles
local rgb = Color3.fromRGB
local chalk, plaster = rgb(223, 224, 220), rgb(197, 200, 197)
local concrete, ink = rgb(167, 172, 170), rgb(31, 33, 34)
local black, steel = rgb(17, 18, 19), rgb(69, 73, 74)
local red, ruby, oxblood = rgb(250, 24, 28), rgb(212, 9, 29), rgb(142, 5, 28)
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

-- Bone-local geometry is cached once. All visible pieces of an actor move in one engine call.
local function puppet(parent, name, castsShadow)
	local root = model(parent, name)
	local pieces, offsets, worldFrames = {}, {}, {}
	local function bone()
		return {}
	end
	local function bind(group, item, offset)
		item.CastShadow = castsShadow
		item.Parent = root
		local i = #pieces + 1
		pieces[i], offsets[i], worldFrames[i] = item, offset, offset
		table.insert(group, i)
		return item
	end
	local function add(group, name_, size, offset, color, className)
		return bind(group, part(nil, name_, size, offset, color, className), offset)
	end
	local function place(group, frame, alternate)
		group.frame = frame
		if alternate then
			for j,i in ipairs(group) do worldFrames[i] = frame * alternate[j] end
			return
		end
		for _, i in ipairs(group) do worldFrames[i] = frame * offsets[i] end
	end
	local function commit(display,space)
		if not display then
			local world=space or World
			world:BulkMoveTo(pieces, worldFrames, Enum.BulkMoveMode.FireCFrameChanged)
			return
		end
		-- Viewport parts live outside Workspace. Bake the pose once and
		-- discard attachments that the live rig parks outside the scene.
		for i,p in pieces do
			local cf = display * worldFrames[i]
			if cf.Position.Magnitude > 10 then p:Destroy() else p.CFrame = cf end
		end
	end
	return root, bone, add, place, commit, bind
end

-- Split along the altitude of the longest edge. Two native solid wedges make a flat triangular facet.
function Art.triangle(a, b, c, emit)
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
			emit(V(0.016, rise.Magnitude, run.Magnitude), edge)
		end
	end
end

-- Cache the actual decimated fracture planes once, independent of detail level.
local function shell(name)
	local faces = {}
	Sentinel.shell(name, function(a, b, c, color)
		local face = {color = color}
		Art.triangle(a, b, c, function(size, cf)
			table.insert(face, {size = size, cf = cf})
		end)
		if face[1] then table.insert(faces, face) end
	end)
	return faces
end

local headFaces, chestFaces = shell("Head"), shell("Chest")
local function surface(add, group)
	for _, face in group.faces do
		for _, wedge in ipairs(face) do
			add(group, "Cut plane", wedge.size, wedge.cf, face.color, "WedgePart")
		end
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

local function firearm(add,group)
	local black,ink,steel,chalk=Shell.shade(13),Shell.shade(24),Shell.shade(46),Shell.shade(155)
	add(group, "Grip", V(0.19, 0.36, 0.23), C(0, 0.015, 0.005) * A(-0.19, 0, 0), black)
	add(group, "Receiver", V(0.245, 0.16, 0.71), C(0, 0.196, -0.205), ink)
	add(group, "Slide", V(0.24, 0.17, 0.83), C(0, 0.325, -0.232), steel)
	add(group, "Top rib", V(0.19, 0.035, 0.73), C(0, 0.417, -0.233), ink)
	add(group, "Heel plate", V(0.224, 0.134, 0.025), C(0, 0.324, 0.192), black)
	for _, side in { -1, 1 } do
		add(group, "Index", V(0.024, 0.021, 0.025), C(side * 0.065, 0.455, 0.116), chalk)
		add(group, "Bevel", V(0.043, 0.045, 0.81), C(side * 0.095, 0.399, -0.233) * A(0, 0, 0.785), steel)
		for i = 1, 4 do
			add(group, "Cut", V(0.012, 0.104, 0.021), C(side * 0.12, 0.32, 0.153 - i * 0.045) * A(-0.27, 0, 0), ink)
		end
	end
	local muzzle = add(group, "Barrel face", V(0.13, 0.10, 0.024), C(0, 0.322, -0.654), black)
	add(group, "Blade sight", V(0.055, 0.065, 0.062), C(0, 0.454, -0.57), black)
	add(group, "Rear sight", V(0.14, 0.055, 0.05), C(0, 0.455, 0.07), black)
	add(group, "Guard bow", V(0.082, 0.045, 0.28), C(0, 0.008, -0.216), ink)
	add(group, "Guard return", V(0.082, 0.15, 0.045), C(0, 0.080, -0.344) * A(-0.12, 0, 0), ink)
	return muzzle
end

-- Compact variants for Classic pickups and distant actors. The three
-- stepped cuts distinguish the fan silhouette without a glowing skin.
local function prism(add,group)
	local tip=firearm(add,group)
	add(group,"Shield",V(.263,.204,.371),C(0,.292,-.432),Shell.shade(23))
	for side=-1,1,2 do
		for j=0,2 do
			add(group,"Facet",V(.012,.125,.041),C(.132*side,.296,-.361-.082*j)*A(-.31,0,0),Shell.shade(52))
		end
	end
	return tip
end

function Art.gun(parent, kind)
	local root = model(parent, if kind == "prism" then "Prism" else "Sidearm")
	local build = if kind == "prism" then prism else firearm
	build(function(_, name, size, frame, color, className)
		return part(root, name, size, frame, color, className)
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

-- Phase follows distance along the floor. The grounded foot travels back
-- exactly as fast as the hips move forward. Only the swinging foot lifts.
local strideLength, thighLength, shinLength = 3.2, 0.93, 0.85
local function footfall(phase, side, motion, shuffle, running)
	-- Each half of the lateral move is a lead step followed by a close.
	-- Subtract the hips' displacement to keep the other foot on the floor.
	if shuffle ~= 0 then
		local phase, direction = (math.abs(shuffle) * 2) % 1, math.sign(shuffle)
		local swing = math.clamp(phase * 2 - (if side == direction then 0 else 1), 0, 1)
		local shift = 1.30 * direction * (swing * swing * (3 - 2 * swing) - phase)
		local lift = math.sin(math.pi * swing)^2
		return V(side * 0.335 + shift, 0.132 + lift * 0.215, 0.04 - side * 0.20), -0.31 * lift
	end
	if side == -1 then phase = (phase + .5) % 1 end
	local swing = math.max(0, phase * 2 - 1)
	local lift, toe = Gait.swing(swing, running, motion)
	local z = strideLength * (phase - 0.25 - swing * swing * (3 - 2 * swing))
	local rest = 0.04 - side * 0.20
	local x = side * (0.335 - 0.09 * motion)
	return V(x, 0.132 + lift, rest + (z - rest) * motion), toe
end

local function hipLimit(ankle, side, sway)
	local reach = thighLength + shinLength - 0.025
	return ankle.Y + math.sqrt(reach^2 - ankle.Z^2 - (ankle.X - sway - side * 0.23)^2)
end

-- Project the bend direction onto the plane perpendicular to the limb.
-- Both bone lengths stay constant while the hands and feet follow a pose.
local function joint(base, tip, upper, lower, bend)
	local span = tip - base
	local along = (upper^2 - lower^2 + span:Dot(span)) / (2 * span.Magnitude)
	local axis = span.Unit
	local pole = bend - axis * axis:Dot(bend)
	if pole.Magnitude < 0.001 then pole = axis:Cross(Vector3.zAxis) end
	return base + axis * along + pole.Unit * math.sqrt(math.max(0, upper^2 - along^2))
end

local upperLength, lowerLength = 0.64, 0.65

-- Forearms can pass straight through the forward axis. Project the body's
-- right vector onto the cross section so the radial ridge doesn't flip.
local function armSegment(a, b)
	local up = (a - b).Unit
	local right = Vector3.xAxis - up * up.X
	if right.Magnitude < 0.001 then right = Vector3.zAxis end
	right = right.Unit
	return CFrame.fromMatrix((a + b) / 2, right, up, right:Cross(up))
end

-- Share the silhouette cuts between the lightweight version and the first
-- frame of a shatter. Each tip follows its own trajectory after contact.
local function crest(prismatic, emit)
	for side = -1, 1 do
		if side == 0 and not prismatic then continue end
		if prismatic then
			local h = if side == 0 then .37 else .29
			local cf = C(side * .231, .19 + h / 2, if side == 0 then -.1 else -.045) * A(.22, 0, -side * .46)
			emit(cf, V(.08, h, .17), ink, "Prism fin")
			emit(cf * C(0, .15 * h, .035), V(.088, .054, .111), rgb(81, 211, 243), "Prism tip")
		else
			local cf = C(side * .17, .376, .025) * A(.32, 0, -side * .12)
			emit(cf, V(.136, .354, .176), ruby, "Jackal ear")
			emit(cf * C(0, .103, .05), V(.10, .164, .088), black, "Jackal tip")
		end
	end
end

function Art.enemy(parent, kind)
	local root, bone, add, place, commit, bind = puppet(parent, "Impression", true)
	local pelvis, chest, head, neck, weapon = bone(), bone(), bone(), bone(), bone()
	local halo = bone()
	Crown.attach(add,halo)
	head.faces, chest.faces = headFaces, chestFaces
	local arms, legs = {}, {}
	local groups = { Pelvis = pelvis, Chest = chest, Head = head, Neck = neck }
	for _, side in {-1, 1} do
		local suffix = if side == -1 then "L" else "R"
		local arm, leg = {bone(), bone(), bone()}, {bone(), bone(), bone()}
		arms[side], legs[side] = arm, leg
		groups["UpperArm" .. suffix], groups["Forearm" .. suffix], groups["Hand" .. suffix] = arm[1], arm[2], arm[3]
		groups["Thigh" .. suffix], groups["Shin" .. suffix], groups["Foot" .. suffix] = leg[1], leg[2], leg[3]
	end
	local mask = if kind == "prism" then "PrismMask" elseif kind == "fists" then "JackalMask" else nil
	if Sentinel.ready then
		Sentinel.attach(groups, function(group, item, offset)
			-- Keep the exact colored surface and its true pivot for the
			-- moment between a contact and the release of this section.
			group.skin, group.pivot = item, offset
			bind(group, item, offset)
		end, mask)
	else
		surface(add, head)
		surface(add, chest)
		add(head, "Visor", V(0.234, 0.037, 0.033), C(-0.042, -0.029, -0.213) * A(0, 0.29, -0.39), black)
		limb(add, pelvis, "Hips", 0.44, 0.70, 0.55, 0.43, ruby, oxblood)
		add(pelvis, "Waist", V(0.52, 0.31, 0.36), C(0, 0.23, 0.005) * A(0, 0.09, -0.04), oxblood)
		add(pelvis, "Front fold", V(0.46, 0.32, 0.22), C(0, 0.12, -0.12) * A(0.21, 0, 0.19), ruby, "WedgePart")
		add(neck, "Neck", V(0.25, 0.28, 0.26), C() * A(0.06, 0.11, 0), ruby)
		add(neck, "Collar", V(0.4, 0.17, 0.31), C(0, -0.104, 0.01), oxblood, "WedgePart")
		for _, side in {-1, 1} do
			local upper, lower, hand = table.unpack(arms[side])
			local thigh, shin, foot = table.unpack(legs[side])
			limb(add, upper, "Upper arm", upperLength, 0.335, 0.205, 0.30, red, ruby)
			add(upper, "Deltoid", V(0.27, 0.36, 0.29), C(0, 0.12, -0.054) * A(0.21, 0.06, side * 0.18), flare, "WedgePart")
			limb(add, lower, "Forearm", lowerLength, 0.255, 0.160, 0.245, red, ruby)
			add(lower, "Elbow", V(0.24, 0.22, 0.23), C(0, 0.24, 0.018) * A(0.76, 0.12, 0), ruby)
			add(hand, "Palm", V(0.215, 0.245, 0.25), A(-0.16, 0, -side * 0.16), ruby)
			add(hand, "Knuckles", V(0.23, 0.145, 0.13), C(0, 0.035, -0.104) * A(-0.25, 0, -side * 0.16), flare)
			add(hand, "Fold", V(0.095, 0.14, 0.14), C(-side * 0.089, -0.014, -0.05) * A(0.37, 0, -side * 0.28), oxblood)
			limb(add, thigh, "Thigh", thighLength, 0.43, 0.27, 0.40, ruby, oxblood)
			limb(add, shin, "Shin", shinLength, 0.285, 0.19, 0.29, red, ruby)
			add(thigh, "Thigh fold", V(0.24, 0.69, 0.17), C(side * 0.047, 0.055, -0.146) * A(0, side * 0.27, -side * 0.16), red, "WedgePart")
			add(shin, "Knee", V(0.274, 0.29, 0.23), C(0, 0.36, -0.075) * A(-0.66, -side * 0.17, 0), oxblood)
			add(shin, "Greave", V(0.155, 0.67, 0.13), C(side * 0.03, -0.04, -0.12) * A(-0.06, 0, -side * 0.06), ruby, "WedgePart")
			add(foot, "Heel", V(0.255, 0.255, 0.38), C(0, 0, -0.09), ruby)
			add(foot, "Toe", V(0.25, 0.18, 0.25), C(0, -0.032, -0.28) * A(0.065, 0, 0), oxblood)
		end
	end
	-- Keep the threat silhouettes visible even without mesh access.
	if mask and not Sentinel.decorated then
		crest(kind == "prism", function(frame, size, tint, name)
			local item = add(head, name, size, frame, tint, "WedgePart")
			if name == "Prism tip" then item.Material = Enum.Material.Neon end
		end)
	end
	local muzzle = if kind == "prism" then prism(add, weapon) else firearm(add, weapon)
	local signal = bone()
	local glint = add(signal, "Charge", V(0.08, 0.08, 0.08), C(), rgb(255, 207, 124))
	glint.Material = Enum.Material.Neon
	glint.CastShadow = false
	local rays = {}
	for i = 1, 4 do
		local offset = A(0, 0, math.pi * (0.25 + 0.5 * i)) * C(0, 0.235, 0)
		local ray = add(signal, "Focus", V(0.052, 0.235, 0.052), offset, rgb(255, 171, 54))
		ray.Material, ray.CastShadow = Enum.Material.Neon, false
		table.insert(rays, ray)
	end
	-- Six independent facets orbit the Curator. Only the actor that
	-- actually carries the armor ever allocates these parts.
	local coronet
	local function armorPose(floor, hp, t, bob)
		if not hp and not coronet then return end
		if not coronet then
			coronet = {}
			for i = 1, 6 do
				local group = bone()
				local color = if i % 2 == 0 then rgb(240, 171, 49) else rgb(255, 209, 115)
				local blade = add(group, "Diadem", V(.225,.7,.21), C(), color, "WedgePart")
				local rail = add(group, "Obsidian", V(.19,.74,.09), C(0,0,.08), oxblood)
				local line = add(group, "Flare edge", V(.046,.62,.034), C(0,.02,-.088), chalk)
				blade.CastShadow, rail.CastShadow, line.CastShadow = false, false, false
				line.Material = Enum.Material.Neon
				coronet[i] = group
			end
		end
		for i, group in coronet do
			if not hp or i > math.ceil(hp / 100) then
				place(group, C(0,-24,0))
			else
				local broken = hp <= 300
				local orbit = (i - 1) * math.pi / (if broken then 1.5 else 3) + t * (if broken then -3.4 else 1.2)
				local height = (if broken then 3.08 else 4.58) + bob + .1 * math.sin(orbit * 2.5)
				local radius = if broken then 1.23 else .64
				place(group, floor * C(0,height,0) * A(0,orbit,0) * C(0,0,radius)
					* A(if broken then 1.3 else .44, .3, -.31))
			end
		end
	end
	for name, group in groups do group.name = name end
	local actor = { model = root, joints = groups }
	function actor:pose(x, z, yaw, stride, windup, stagger, gun, recoil, aimPitch, motion, sampleOnly, shuffle, shield, displayTime, bearing, armor, worldTime, ringTime, ringSide, cantor)
		shuffle = shuffle or 0
		local running = gun == "fists"
		local stridePhase = (stride / strideLength + .17) % 1
		local left, leftPitch = footfall(stridePhase, -1, motion, shuffle, running)
		local right, rightPitch = footfall(stridePhase, 1, motion, shuffle, running)
		local dip, sway, turn, tilt, forward = Gait.body(stridePhase, running, if shuffle == 0 then motion else 0)
		-- A five-second breathing and tracking loop belongs to the title only.
		-- Gameplay and replays never depend on elapsed display time.
		local breath, glance = 0, 0
		if displayTime then
			local phase = displayTime * (2 * math.pi / 5)
			breath = math.sin(phase * 2) * 0.5 + math.sin(phase) * 0.5
			local t = math.clamp(1.5 - 1.67 * math.cos(phase), 0, 1)
			glance = t * t * (3 - 2 * t)
		end
		local scan = (bearing or 0) * glance
		-- In play, a flinch can hang halfway through its follow-through.
		local kick = recoil * recoil
		local tell = math.max(windup, recoil)
		local hit = math.clamp(stagger / 0.55, 0, 1)
		local flinch = math.clamp((stagger - 1.03) / 0.32, 0, 1)
		local armed = not running
		local aim = if armed then aimPitch * tell else 0
		local gaze = math.clamp(aimPitch, -0.58, 0.82) * (1 - hit)
		local floor = C(x, 0, z) * A(0, -yaw, 0)
		local charge = math.max(0, (windup - 0.28) / 0.72)
		if not armed then charge *= math.clamp((1 - windup) / 0.24, 0, 1) end
		local locked = armed and windup >= 0.75
		for _, ray in rays do ray.Transparency = if locked then 0 else 1 end
		glint.Color = if locked then rgb(255, 250, 218) else rgb(255, 207, 124)
		glint.Transparency = if locked then 0 else 1 - charge
		local radius = 0.045 + charge * 0.16
		glint.Size = V(radius * 1.1, radius, radius)
		local bob = 0.018 * breath + dip - 0.08 * tell - 0.12 * hit + 0.06 * flinch
		bob = math.min(bob, hipLimit(left, -1, sway) - 1.85, hipLimit(right, 1, sway) - 1.85)
		-- The shoulder pulls back before the hand comes through. Drive both
		-- from charge so stopping time holds the whole figure in one pose.
		local reach = math.max(0, 2 * tell - 1)
		reach = reach * reach * (3 - 2 * reach)
		local draw = math.sin(math.pi * math.min(tell, 0.5))^2 * (1 - reach)
		-- Counterbalance the planted leg, then settle into the locked pose.
		local transfer = (1 - tell) * (1 - hit)
		local twist = if armed then -0.18 else -0.52 * draw + 0.39 * reach
		twist += turn * transfer + 0.22 * scan
		local roll = 0.12 * hit - 0.11 * math.sin(shuffle * math.pi) + tilt * transfer
		-- A sharp shoulder reaction unfolds on the room clock. The pelvis
		-- stays over the planted feet while alternating impacts roll the chest.
		local age = if ringTime then math.max(0,worldTime-ringTime) else 1
		local response = if age<.23 then math.sin(math.pi*age/.23)*math.exp(-age*10) else 0
		twist += response * (ringSide or 1)*.44
		roll -= response * (ringSide or 1)*.22
		local lean = A(-0.08 - forward * transfer + 0.023 * breath - 0.12 * tell
			+ 0.16 * hit + 0.19 * flinch + 0.08 * kick + .39*response, twist + flinch * 0.19, roll)
		local body = floor * C(sway, 1.94 + bob, 0) * lean * C(0, -1.94, 0)
		place(halo, if shield then Crown.pose(floor,armor~=nil or cantor==true) else C(0,-25,0))
		place(pelvis, body * C(0, 1.93, 0))
		place(chest, body * C(0, 2.76, 0))
		place(neck, body * C(0, 3.32, -0.008))
		-- Pivot at the base of the mask. Counter-rotate through a sidestep,
		-- tuck the chin as the shoulders rise and let the head trail a flinch.
		local nod = 0.075 + gaze - hit * 0.28 + tell * 0.086 + 0.11 * flinch + 0.06 * kick
			- 0.15 * glance - 0.036 * breath + forward * transfer * .79
		place(head, body * C(0, 3.48, -0.019) * A(nod, -twist + scan + 0.12 * turn * transfer, hit * 0.18 - roll * 0.6)
			* C(0, 0.21, -0.036))

		for _, side in ipairs({ -1, 1 }) do
			local hip = V(side * 0.23 + sway, 1.85 + bob, 0)
			local ankle = if side == 1 then right else left
			local toe = if side == 1 then rightPitch else leftPitch
			local knee = joint(hip, ankle, thighLength, shinLength, -Vector3.zAxis)
			local leg = legs[side]
			place(leg[1], floor * segment(hip, knee))
			place(leg[2], floor * segment(knee, ankle))
			place(leg[3], floor * C(ankle) * A(toe, -side * 0.10, 0))

			local shoulder = V(side * 0.48, 3.08, 0)
			local wrist
			if armed then
				local support = if side == -1 then 1 else 0
				wrist = V(0.14 - 0.26 * support, 2.77 + tell * 0.27 + kick * 0.12 - 0.04 * support + 0.073 * glance,
					-0.78 + kick * 0.14 - 0.09 * support)
				wrist = shoulder + A(aim, 0, 0) * (wrist - shoulder)
			else
				local swing = side * turn * transfer
				local rest = V(side * (0.43 + 0.39 * hit),
					2.87 - 0.62 * hit + 0.20 * flinch + swing * .54,
					-0.61 + side * .042 - swing * .94 + 0.51 * hit)
				local guard = if side == 1 then V(0.76, 3.30, -0.27) else V(-0.19, 3.29, -0.8)
				local finish = if side == 1 then V(0.54, 3.62, -1.14) else V(-0.48, 3.36, -0.49)
				wrist = rest * (1 - draw - reach) + guard * draw + finish * reach
				wrist = shoulder + A(gaze * reach, 0, 0) * (wrist - shoulder)
			end
			local elbow = joint(shoulder, wrist, upperLength, lowerLength, V(side * 0.64, -1, 0.38))
			local arm = arms[side]
			place(arm[1], body * armSegment(shoulder, elbow))
			place(arm[2], body * armSegment(elbow, wrist))
			local curl = if armed then 1.38 + aim + kick * 0.24 else 0.82 + reach * 0.57 - hit * 0.59
			place(arm[3], body * C(wrist) * A(curl, -side * 0.12, side * 0.08))
			if side == 1 then
				-- Fists and disarmed actors keep the cached mesh below the floor.
				local held = body * C(wrist + V(0, 0.045, -0.08)) * A(0.09 + tell * 0.11 + 0.27 * kick + aim, -twist, 0)
				place(weapon, armed and held or floor * C(0, -12, 0))
				local tip = if armed then V(0, 0.315, -0.71) else V(0, 0, -0.12)
				place(signal, held * C(tip) * A(0, 0, if locked then 0 else charge * math.pi))
			end
		end
		armorPose(floor, armor, worldTime or 0, bob)
		if not sampleOnly then commit() end
	end
	function actor:fracture(emit)
		-- Use the same fracture hulls in both detail levels, sampled at contact.
		for _, group in {head, chest} do
			for _, face in group.faces do
				local a, b = face[1], face[2]
				local thickness = if group == head then 0.055 else 0.082
				emit(group.frame * a.cf, V(thickness, a.size.Y, a.size.Z), face.color,
					b and group.frame * b.cf, b and V(thickness, b.size.Y, b.size.Z), group.name)
			end
		end
		if mask then
			crest(kind == "prism", function(frame, size, color)
				emit(head.frame * frame, size, color, nil, nil, "Head")
			end)
		end
		-- Complementary diagonal cuts fill the volume of each limb.
		local function split(group, width, height, depth, offset)
			local cf = group.frame * (offset or C()) * A(0, math.pi / 2, 0)
			local size = V(depth, height, width)
			emit(cf, size, red, nil, nil, group.name)
			emit(cf * A(math.pi, 0, 0), size, ruby, nil, nil, group.name)
		end
		split(neck, 0.25, 0.28, 0.26)
		split(pelvis, 0.63, 0.59, 0.41, C(0, 0.08, 0))
		for _, side in {-1, 1} do
			local arm, leg = arms[side], legs[side]
			split(arm[1], 0.3, upperLength, 0.3)
			split(arm[2], 0.22, lowerLength, 0.235)
			split(arm[3], 0.24, 0.24, 0.3)
			split(leg[1], 0.36, thighLength, 0.38)
			split(leg[2], 0.24, shinLength, 0.3)
			split(leg[3], 0.25, 0.24, 0.53, C(0, -0.019, -0.14))
		end
	end
	function actor:muzzle() return muzzle.Position end
	function actor:destroy() root:Destroy() end
	return actor
end

function Art.exhibit(parent, item)
	local root,bone,add,place,commit,bind = puppet(parent,"Exhibit",false)
	local rig = Viewmodel.new(item.frame,bone,add,bind,place)
	local aim = rig:pose(CFrame.identity,"pulse",0,1,0,0,0,0,item.capacity,item.frame==4,false,0,nil,nil)
	commit(aim:Inverse())
	return root
end

-- Monochrome padded cuff. Values match the rubber on both silhouettes.
local function gauntlet(add,forearm)
	for i=-2,2 do
		local f=A(0,.77*i,0)*C(0,-.608,.139)*A(.097,0,0)
		add(forearm,"Cuff panel",V(.101,.188,.025),f,Shell.shade(31))
		add(forearm,"Stitch",V(.069,.014,.012),f*C(0,.06,.014),Shell.shade(45))
	end
end

-- Hand space follows the slant of the held prop. Each fingertip
-- overlaps its knuckle around the curved face, including at full flex.
local rightCuff=C(.014,-.011,.104)
local function gripHand(frame,palm,bone,add,place)
	local black,cloth,guard,seam=Shell.shade(14),Shell.shade(31),Shell.shade(44),Shell.shade(61)
	local rifle=frame==0
	local width=if frame==5 then .107 else .088
	local depth=if rifle then .096 else .122
	local function cap(group,name,size,pose,color)
		local p=add(group,name,size,pose*A(0,0,math.pi/2),color)
		p.Shape=Enum.PartType.Cylinder
	end
	-- The wrist reference sits behind the padded side of the palm.
	local center=C(-.057,0,-.046)
	cap(palm,"Cuff",V(.245,.221,.235),rightCuff,black)
	add(palm,"Palm",V(.103,.263,depth*1.96),center*C(width+.037,0,.002),cloth)
	add(palm,"Plate",V(.028,.189,depth*1.37),center*C(width+.09,.006,.01)*A(.07,0,-.07),guard)
	add(palm,"Seam",V(.011,.147,.02),center*C(width+.105,.006,.036)*A(.07,0,-.07),seam)
	cap(palm,"Heel",V(.246,.205,.155),center*C(.019,-.005,depth+.024),cloth)

	local tips=bone()
	for i=1,4 do
		local y=.063*(i-2.5)
		local fit=math.abs(2.4-i)*.009
		local h=if i==1 then .052 else .055
		cap(palm,"Knuckle",V(h,.102,.094),center*C(width+.026,y,-depth+.016),black)
		add(palm,"Digit",V(2*width+.039,h,.077),center*C(.009,y,-depth-.025)*A(0,.025,.012*i),cloth)
		cap(tips,"Pad",V(h,.088,.155-fit),C(-width-.024,y,-depth+.029+fit)*A(0,.27,0),if i==4 then guard else cloth)
	end
	local thumb=bone()
	add(thumb,"Thumb",V(.092,.091,.228),C(0,0,-.061)*A(.12,.16,0),cloth)
	add(thumb,"Thumb pad",V(.075,.083,.11),C(-.012,.013,-.187)*A(-.17,-.19,0),black)
	add(thumb,"Seam",V(.011,.052,.105),C(-.051,.007,-.074)*A(.12,.16,0),guard)
	return function(hand,pressure,flex)
		local cf=hand*center
		place(tips,cf*C(.007*pressure-.006*flex,0,.009*pressure-.012*flex))
		local base=cf*C(-width-.043,.108,depth+.02)
		place(thumb,base*A(.09*pressure+.206*flex,.068*flex,0))
	end
end

function Art.hands(parent, frame)
	local root,bone,add,place,commit,bind = puppet(parent,"First person",false)
	local emitter,weapon,fan,muzzle,prismTip
	if frame~=nil then
		emitter=Viewmodel.new(frame,bone,add,bind,place)
	else
		weapon,fan=bone(),bone()
		muzzle,prismTip=firearm(add,weapon),prism(add,fan)
	end
	local currentMuzzle=muzzle
	local arms={}
	local black,ink,steel,glove,concrete=Shell.shade(14),Shell.shade(23),Shell.shade(44),Shell.shade(31),Shell.shade(58)
	for _, side in ipairs({ -1, 1 }) do
		if frame==5 and side<0 then continue end
		local forearm, palm = bone(), bone()
		if emitter then
			local armor=Shell.style(frame)
			local liner=add(forearm,"Sleeve",V(1.79,.218,.218),A(0,0,math.pi/2),black)
			liner.Shape=Enum.PartType.Cylinder
			-- Extend only the cloth behind the elbow. The cuff and plates
			-- remain rigid, even when a tall viewport pulls the prop away.
			local sleeve=add(forearm,"Sleeve",V(3.72,.353,.353),C(0,1.81,0)*A(0,0,math.pi/2),glove)
			sleeve.Shape=Enum.PartType.Cylinder
			for j=1,3 do
				local w=.221+.033*j
				local f=C(0,-.845+j*.145,0)*A(-.12,0,0)
				local guard=add(forearm,"Wrist",V(.137,w,w*1.09),f*A(0,0,math.pi/2),if j==2 then steel elseif j==1 then armor.paint else ink)
				guard.Shape=Enum.PartType.Cylinder
				local seam=add(forearm,"Ring",V(.021,w+.009,w*1.09+.009),f*C(0,-.062,0)*A(0,0,math.pi/2),if j==2 then armor.trim else black)
				seam.Shape=Enum.PartType.Cylinder
			end
			for j=1,3 do
				local w=.31+j*.021
				local f=C(0,-.235+.15*(j-1),0)*A(-.16,0,math.pi/2)
				local plate=add(forearm,"Gauntlet",V(.159,w,w),f,if j==1 then armor.paint elseif j==2 then black else glove)
				plate.Shape=Enum.PartType.Cylinder
			end
			local rib=C(.011, -.20, .173)*A(.085,math.pi,0)
			add(forearm,"Inset",V(.112,.468,.036),rib,ink)
			add(forearm,"Inlay",V(.065,.366,.007),rib*C(0,0,-.019),armor.paint)
			add(forearm,"Seam",V(.018,.223,.009),rib*C(-.012,-.031,-.021),armor.trim)
		else
			limb(add,forearm,"Sleeve",1.05,.33,.192,.235,plaster,concrete)
		end
		if emitter and side<0 then
			local close=SupportHand.new(Shell.style(frame),emitter.shell~=nil,palm,bone,add,place,frame==0)
			arms[side]={forearm,palm,close}
			continue
		end
		if emitter then
			if frame==5 then gauntlet(add,forearm) end
			arms[side]={forearm,palm,gripHand(frame,palm,bone,add,place)}
			continue
		end
		add(palm, "Cuff", V(0.213, 0.181, 0.147), C(0, -0.015, 0.17) * A(0.15, 0, 0), ink)
		add(palm, "Ribbon", V(0.215, 0.187, 0.023), C(0, -0.021, 0.21) * A(0.15, 0, 0), steel)
		add(palm, "Palm", V(0.24, 0.194, 0.267), C(), glove)
		add(palm, "Plate", V(0.198, 0.039, 0.222), C(0.008 * side, 0.093, -0.007) * A(-0.08, 0, 0), steel, "WedgePart")
		for i = 1, 3 do
			add(palm, "Stitch", V(0.015, 0.012, 0.08), C(side * (0.055 - i * 0.036), 0.103, 0.01) * A(0.11, side * 0.25, 0), concrete)
		end
		for finger = 1, 4 do
			local offset = (finger - 2.5) * 0.061
			local length = 0.11 - math.abs(finger - 2) * 0.012
			add(palm, "Knuckle", V(0.058, 0.169, length), C(side * offset, 0.014, -0.131) * A(-0.30, 0, -side * 0.07), ink)
		end
		add(palm, "Thumb", V(0.088, 0.119, 0.181),
			C(-side * 0.115, -0.009, -0.05) * A(-0.35, side * 0.27, 0), black)
		arms[side] = { forearm, palm }
	end
	local rig = {model=root,frame=frame,template=emitter and emitter.shell}
	function rig:pose(cameraCFrame,equipped,kick,punch,grab,time,offHand,width,lift,ammo,primed,focus,reload,roll,counter,charge,discharge,torso,carry,transfer,viewing)
		kick = math.clamp(kick or 0, if emitter then -.13 else 0, 1)
		punch = math.clamp(punch or 0, 0, 1)
		grab = math.clamp(grab or 0, 0, 1)
		local t = time or 0
		local armed = equipped ~= "fists"
		local drift = V(.006*math.sin(t*1.25),.008*math.cos(t*1.46),0)
		local camera = cameraCFrame * C(drift * (1-focus))
		local hold = V(.49*width,-.61+kick*.12,-.90+kick*.17)
		local pitch = .015+kick*.36
		local held,left,right
		if emitter then
			held,left,right=emitter:pose(camera,equipped,focus,width,kick,roll,grab,reload,ammo,primed,counter,charge,discharge,viewing)
			self.cellPoint=emitter.cellPoint
			currentMuzzle=emitter.tip
		else
			held=camera*C(hold)*A(pitch,.125*width,-.045)
			local hidden=C(0,-25,0)
			place(weapon,if equipped=="pistol" then held else hidden)
			place(fan,if equipped=="prism" then held else hidden)
			currentMuzzle=if equipped=="prism" then prismTip else muzzle
		end
		if emitter and transfer then transfer*=1-emitter.reach end
		for _,side in {-1,1} do
			if not arms[side] then continue end
			local hand
			if emitter then
				hand=if side<0 then left else right
				if side<0 and transfer and transfer>0 then
					-- Let go with the fingers before the elbow follows the
					-- case down. The palm catches the new grip from below.
					hand*=C(-.105*transfer,-.218*transfer,.168*transfer)*A(-.47*transfer,.29*transfer,-.31*transfer)
				end
			else
				local wrist
				if side==1 and armed then
					wrist=hold+V(.02,.01,-.01)
				else
					local lead=if offHand then -1 else 1
					local extension=if lead==side then punch else 0
					local rest=if armed then V(-.42,-.86,-.7) else V(side*.495,-.51+.022*side,-.89+side*.038)
					if side<0 then rest=rest:Lerp(V(-.59,-.32,-1.02),lift or 0) end
					wrist=rest:Lerp(V(side*.105,-.095,-1.58),extension)
					if side<0 then wrist=wrist:Lerp(V(-.13,-.27,-1.42),grab) end
					wrist=V(wrist.X*width,wrist.Y,wrist.Z)
				end
				hand=camera*C(wrist)*A((if armed then -.10 else .32)+(if side==1 then pitch else 0),
					side*(if armed then .14 else .38),side*(if armed then -.12 else -.68))
			end
			local elbow=if emitter and side<0 then V(-.567*width,-1.18,-.274)
				else V(side*.67*width,-1.01+(if side==1 then kick*.05 else 0),-.15)
			if viewing then
				local spread=viewing.weight*(1-width)
				elbow+=V(side*1.24*spread,0,0)
			end
			if carry and carry>0 and side<0 and emitter then
				-- The wrist turns with the case. Lead with the elbow below
				-- the left shoulder so it does not cross the other arm.
				local shoulder=torso*V(-.66*width,-1.44,-.38)
				elbow=elbow:Lerp(camera:PointToObjectSpace(shoulder),carry*(1-emitter.reach))
			end
			local arm = arms[side]
			if emitter then
				local localHand=camera:ToObjectSpace(hand)
				local cuff=localHand*(if side<0 then SupportHand.cuff.Position else rightCuff.Position)
				local sleeve=Sleeve.at(cuff,elbow,localHand.RightVector)
				place(arm[1],camera*sleeve*C(0,.895,0))
			else
				local cuff=camera:PointToObjectSpace(hand*V(0,-.016,.14))
				place(arm[1],camera*segment(cuff+(elbow-cuff).Unit*1.02,cuff))
			end
			place(arm[2], hand)
			if side==1 and arm[3] then
				arm[3](hand,math.max(0,kick),if viewing then viewing.weight*viewing.flex else 0)
			elseif arm[3] then
				local open=transfer or 0
				arm[3](hand,math.max(open,emitter.reach),emitter.grasp*(1-open),emitter.reach)
			end
		end
		commit(nil,self.world)
		if frame==5 and discharge and discharge.zenith then
			if not self.dial then self.dial=Zenith.new(root,puppet) end
			self.dial:pose(camera,emitter.hub,width,discharge,self.world,focus)
		elseif self.dial then
			self.dial:hide()
		end
		return if armed then held else nil
	end
	function rig:muzzle() return currentMuzzle.Position end
	function rig:destroy()
		if self.dial then self.dial:destroy() end
		root:Destroy()
	end
	return rig
end

return Art
