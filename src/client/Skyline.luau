-- A glass-sided freight lift. All moving pieces are sampled from room
-- time, including the loose leaves and the hands of the station clock.
local Passage=require(script.Parent:WaitForChild("Passage"))
local District=require(script.Parent:WaitForChild("District"))
local World = game:GetService("Workspace")
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local ivory, ink, slate = rgb(250, 246, 231), rgb(32, 38, 46), rgb(81, 99, 109)
local blue, sun = rgb(10, 74, 197), rgb(255, 236, 168)
local neon = Enum.Material.Neon
local tau = 2 * math.pi

local function skyline(room, level, part)
	local b = level.bounds
	local cage = Instance.new("Model")
	cage.Name, cage.Parent = "Freight lift", room
	local city = Instance.new("Model")
	city.Name, city.Parent = "City", room
	local moving, poses = {}, {}
	local function animate(item)
		table.insert(moving, item)
		return #moving
	end
	local function exterior(name, size, cf, color, material)
		local item = part(city, name, size, cf, color, nil, material)
		item.CastShadow = false
		return item
	end

	local function add(name,cf,x,y,z,color,material)
		return exterior(name,V(x,y,z),cf,color,material)
	end
	District.sky(add,C(),160,rgb(10,62,187),rgb(155,207,255))

	-- Stagger the rooflines on both sides of the clock tower. Each
	-- elevation has a light face, a return and a stepped penthouse.
	for i = 0, 26 do
		local angle = i * tau / 27 - 0.015
		local near = i % 2 == 0
		local distance = if near then 44 + (i * 11) % 16 else 78 + (i * 19) % 33
		local w, d = 9 + (i * 7) % 9, 10 + (i * 3) % 7
		local h = (if near then 5 else 14) + (i * 23) % (if near then 15 else 32)
		if i == 1 or i == 2 then h = 7 end
		local basis = C(-math.sin(angle) * distance, h, -math.cos(angle) * distance) * A(0, angle + .12 + (i % 3) * .09, 0)
		local lit = if near then rgb(245, 247, 252) else rgb(213, 229, 249)
		local side = if near then rgb(33,65,113) else rgb(87,132,182)
		exterior("Tower", V(w, h + 74, d), basis * C(0, -(h + 74)/2, 0), lit)
		exterior("North face", V(w * 0.92, h + 72, 0.12), basis * C(0, -(h + 72)/2, d/2), side)
		exterior("Penthouse", V(w * 0.74, 3.6, d * 0.69), basis * C(0, 1.8, 0), lit)
		if near then
			for j = 1, 5 do
				exterior("Spandrel", V(w+.13,.77,d+.22), basis * C(0,-j*3.73,0),lit)
			end
			exterior("Core",V(w*.18,35,.45),basis*C(w*.27,-16.3,d/2+.115),if i%4==2 then lit else blue)
			exterior("Beacon", V(0.2, 6.8, 0.2), basis * C(w * 0.2, 6.6, -2), slate)
			exterior("Lantern", V(w * 0.74 + 0.07, 0.52, d * 0.69 + 0.07), basis * C(0, 2.9, 0), sun, neon)
		end
	end

	-- The same suspended dial seen through the windows of Reception.
	local dial = C(-13, 48, -93) * A(0, .13, 0)
	local dialPose,hour,minute=District.tower(add,dial,18.4,ivory)
	hour.Name,minute.Name="Hour","Minute hand"
	local short,long=animate(hour),animate(minute)

	for _, side in {-1, 1} do
		local across = side * 15
		local endZ = if side > 0 then b.maxZ else b.minZ
		for _, endWall in {true, false} do
			local base = if endWall then C(0, 0, endZ) else C(across, 0, -1.5) * A(0, math.pi/2, 0)
			local span = if endWall then 30 else 49
			if endWall and side<0 then
				-- Keep every rail, pane and mullion outside both openings.
				Passage.bays(level,function(x,w)
					local bay=base*C(x,0,0)
					part(cage,"Sill",V(w,.28,.29),bay*C(0,.14,0),ink)
					part(cage,"Rail",V(w,.135,.17),bay*C(0,1.7,0),slate)
					part(cage,"Cap",V(w,.032,.175),bay*C(0,1.78,0),blue)
					local glass=part(cage,"Glazing",V(w,6.165,.054),bay*C(0,3.32,0),rgb(179,222,236))
					glass.Transparency,glass.CastShadow=.92,false
					if w>=6 then part(cage,"Mullion",V(.085,12.4,.12),bay*C(0,6.41,0),ivory) end
				end)
				local glass=part(cage,"Glazing",V(span,6.223,.054),base*C(0,9.51,0),rgb(179,222,236))
				glass.Transparency,glass.CastShadow=.92,false
				part(cage,"Canopy",V(span,.36,.39),base*C(0,12.7,0),slate)
				continue
			end
			part(cage, "Sill", V(span, 0.28, 0.29), base * C(0, 0.14, 0), ink)
			part(cage, "Rail", V(span, 0.135, 0.17), base * C(0, 1.7, 0), slate)
			part(cage, "Cap", V(span, 0.032, 0.175), base * C(0, 1.78, 0), blue)
			part(cage, "Canopy", V(span, 0.36, 0.39), base * C(0, 12.7, 0), slate)
			local window = part(cage, "Glazing", V(span, 12.4, 0.054), base * C(0, 6.45, 0), rgb(179, 222, 236))
			window.Transparency, window.CastShadow = 0.92, false
			for i = 1, 5 do
				local x = (i / 6 - 0.5) * span
				part(cage, "Mullion", V(0.085, 12.4, 0.12), base * C(x, 6.41, 0), ivory)
				part(cage, "Stanchion", V(0.145, 1.63, 0.15), base * C(x, 0.87, 0), slate)
			end
		end
		for _, z in {b.minZ, -1.5, b.maxZ} do
			local post = C(across, 0, z)
			part(cage, "Upright", V(0.43, 13.8, 0.61), post * C(0, 6.9, 0), ink)
			part(cage, "Line", V(0.05, 11.2, 0.062), post * C(-side * 0.232, 7.1, 0), sun, nil, neon)
			if z ~= -1.5 then
				part(cage, "Knee", V(0.26, 4.9, 0.46), post * C(-side * 1.79, 11.1, 0) * A(0, 0, side * math.pi/4), slate)
			end
			for _, offset in {-0.36, 0.36} do
				exterior("Hoist rope", V(0.15, 295, 0.15), post * C(side * 0.6, 0, offset), slate)
			end
		end
		part(cage, "Deck stripe", V(0.16, 0.02, 48.6), C(side * 14.35, 0.01, -1.5), blue)
	end
	for _, z in {b.minZ, b.maxZ} do
		part(cage, "Gantry", V(30, 0.65, 0.62), C(0, 12.76, z), ink)
		part(cage, "Tube", V(23, 0.09, 0.15), C(0, 12.39, z), ivory, nil, neon)
	end
	-- The moving steel bridges pass outside the lift. Recycle complete
	-- bays beyond either end of the shaft. The horizon stays in place.
	local spans = {}
	for _, side in {-1, 1} do
		for _, z in {-40.5, 37.5} do
			exterior("Guide rail", V(1.12, 236, 1.1), C(side * 18.7, 0, z), slate)
		end
		for i = 0, 9 do
			local base = C(side * 18.7, i * 19.2 - 84 + side * 4.3, -1.5)
			local beam = animate(exterior("Passing girder", V(1, 1.22, 78), base, slate))
			local edge = animate(exterior("Passing light", V(1.08, 0.125, 78), base, sun, neon))
			local strut = animate(exterior("Cross brace", V(0.46, 0.46, 32), base, rgb(145, 168, 175)))
			table.insert(spans, {base = base, beam = beam, edge = edge, strut = strut, side = side})
		end
	end
	for i = 1, 4 do
		local x = if level.mirror then -4 else 4
		local base = C(x, 0.012, 19) * A(0, tau*(i + 0.5)/4, 0)
		part(cage, "Registration diamond", V(1.21, 0.02, 0.098), base * C(0, 0, 0.605), blue)
	end
	local pages = {}
	for i = 1, 22 do
		local tint = if i % 4 == 0 then rgb(247, 205, 129) else ivory
		local sheet = animate(exterior("Flysheet", V(1.38, 0.032, 0.96), C(), tint))
		local fold = animate(exterior("Fold", V(0.45, 0.032, 0.96), C(), tint))
		table.insert(pages, {sheet = sheet, fold = fold})
	end
	local previous,closed
	return function(t,sim)
		local exit=if not level.case or level.floor==5 then sim.exitTime else nil
		if previous==t and closed==exit then return end
		previous,closed=t,exit
		local seconds=District.seconds(t,exit)
		poses[short],poses[long]=dialPose(seconds)
		for _, span in spans do
			local y = (span.base.Y - t * 8 + 96) % 192 - 96
			local cf = C(span.base.X, y, span.base.Z)
			poses[span.beam], poses[span.edge] = cf, cf * C(0, 0.41, 0)
			poses[span.strut] = cf * C(0, 9.6, 0) * A(span.side * 0.644, 0, 0)
		end
		for i, page in pages do
			local p = i*17.24 + t*1.4
			local y = (i*11.2 + t*2.14) % 24 - 6
			local fade = math.clamp((math.abs(y - 6) - 9.5) / 2.5, 0, 1)
			moving[page.sheet].Transparency, moving[page.fold].Transparency = fade, fade
			local cf = C((if i%2 == 0 then 1 else -1) * (20.6 + 3*math.cos(p)), y, (i*13)%47-25 + 2*math.sin(p))
				* A(0.6 * math.sin(p), p, 0.42 + 0.92 * math.sin(2*p))
			poses[page.sheet] = cf
			poses[page.fold] = cf * C(0.69, 0, 0) * A(0, 0, -0.49 + math.sin(3*p)*0.32) * C(0.225, 0, 0)
		end
		World:BulkMoveTo(moving, poses, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return skyline
