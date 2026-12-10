-- Native pieces for the black-glass equipment and split-face ceramic attendants.
local Art = {}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local coal = Color3.fromRGB(24, 27, 32)
local slate = Color3.fromRGB(53, 61, 63)
local seam = Color3.fromRGB(216, 179, 114)
local vermilion = Color3.fromRGB(195, 48, 49)
local candle = Color3.fromRGB(237, 92, 76)
local bloodstone = Color3.fromRGB(137, 41, 54)

function Art.piece(parent, name, size, cf, color, material, shape)
	local p = Instance.new(if shape == "wedge" then "WedgePart" else "Part")
	p.Name, p.Size, p.CFrame, p.Color = name, size, cf, color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape == "ball" then p.Shape = Enum.PartType.Ball end
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

function Art.equipment(parent, name, cf)
	local model = Instance.new("Model")
	model.Name = name
	local size = if name == "Scatter" then 2.25 elseif name == "Auto" then 1.8 else 1.02
	local main
	if name == "Prop" then
		main = Art.piece(model, "Porcelain weight", V(1.1, 1.25, 1.1), C(), slate)
		Art.piece(model, "Cap", V(0.96, 0.14, 0.96), C(0, 0.68, 0), seam)
		Art.piece(model, "Face", V(0.72, 0.83, 0.04), C(0, 0, -0.56), coal)
	else
		main = Art.piece(model, "Receiver", V(if name == "Scatter" then 0.58 else 0.34, 0.31, size), C(), coal, Enum.Material.Metal)
		Art.piece(model, "Palm", V(0.30, 0.65, 0.36), C(0,-0.31,size*0.24) * A(-0.16,0,0), slate)
		Art.piece(model, "Sight bead", V(0.11,0.10,0.16), C(0,0.2,-size*0.4), seam)
		if name == "Auto" then
			Art.piece(model, "Counterweight", V(0.42,0.49,0.70), C(0,-0.06,0.97), slate)
			Art.piece(model, "Index", V(0.33,0.43,0.32), C(0,-0.33,-0.18), coal)
		elseif name == "Scatter" then
			Art.piece(model, "Sleeve", V(0.63,0.43,0.81), C(0,-0.02,-0.47), slate)
			Art.piece(model, "Heel", V(0.49,0.49,0.71), C(0,-0.10,1.15), coal)
		else
			Art.piece(model, "Back plate", V(0.37,0.23,0.25), C(0,0.03,0.43), slate)
		end
	end
	model.PrimaryPart = main
	model:PivotTo(cf)
	model.Parent = parent
	return model
end

function Art.inHand(character, gear)
	local palm = character and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	if not palm or not palm:IsA("BasePart") or gear == "Fists" then return end
	local item = Art.equipment(character, gear, palm.CFrame * C(0,-0.32,-0.40) * A(-math.pi/2,0,0))
	item.Name = "AnteEquipment"
	for _, piece in item:GetChildren() do
		piece.Anchored = false
		piece.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1 = palm, piece
		weld.Parent = piece
	end
	return item
end

local function limb(model, name, size, color)
	return Art.piece(model, name, size, C(), color, Enum.Material.SmoothPlastic)
end

function Art.attendant(parent, gear)
	local m = Instance.new("Model")
	m.Name = "Glass Attendant"
	local rig = {
		m = m,
		chest = limb(m,"Tapered breastplate",V(1.85,1.58,0.86),vermilion),
		head = Art.piece(m, "Split mask",V(0.91,1.12,0.90),C(), candle, nil,"wedge"),
		crest = Art.piece(m, "Porcelain brow",V(0.99,0.46,0.91),C(),vermilion),
		belt = limb(m,"Waist",V(1.19,0.58,0.70),bloodstone),
		arms = {},
		legs = {},
		facets = {},
	}
	for index, side in {-1,1} do
		rig.arms[index] = {limb(m,"Shoulder plate",V(0.57,0.93,0.60),vermilion),limb(m,"Forearm",V(0.41,0.91,0.48),candle)}
		rig.legs[index] = {limb(m,"Thigh",V(0.60,1.02,0.68),vermilion),limb(m,"Shin",V(0.43,0.89,0.51),bloodstone)}
	end
	local function facet(body, name, size, offset, color)
		local plane = Art.piece(m, name, size, C(), color, Enum.Material.SmoothPlastic, "wedge")
		table.insert(rig.facets, {plane = plane, body = body, offset = offset})
	end
	for i, side in {-1, 1} do
		facet(rig.chest, "Split breast facet", V(0.91,1.48,0.30),
			C(side*0.43,0.02,-0.49) * A(0,side*0.16,side*0.12), if i==1 then candle else bloodstone)
		facet(rig.head, "Temple cut", V(0.38,0.75,0.57),
			C(side*0.43,0.10,0.12) * A(0,side*0.24,side*0.18), vermilion)
		facet(rig.arms[i][1], "Shoulder bevel", V(0.65,0.55,0.61),
			C(side*0.07,0.31,-0.04) * A(0,side*0.1,side*0.22), candle)
		facet(rig.legs[i][2], "Shin bevel", V(0.43,0.81,0.27),
			C(0,0,-0.28) * A(0,side*0.20,0), vermilion)
	end
	rig.hit = Art.piece(m,"Silhouette",V(2.65,5.55,1.65),C(),vermilion)
	rig.hit.Transparency,rig.hit.CanQuery = 1,true
	m.PrimaryPart = rig.hit
	m.Parent = parent
	if gear ~= "Fists" then rig.item = Art.equipment(m,gear,C()) end
	return rig
end

function Art.pose(r, foot, forward, walk, stride, stagger, charging)
	local down = math.min(stagger, 1)
	local base = CFrame.lookAt(foot, foot + forward)
	local lift = math.abs(math.sin(walk)) * 0.1 * stride
	local core = base * C(0,3.24+lift,0) * A(-down*0.29,0,down*0.17)
	r.hit.CFrame = base * C(0,2.75,0)
	r.chest.CFrame = core * A(0,0.09,0)
	r.belt.CFrame = core * C(0,-1.0,0)
	r.head.CFrame = core * C(0,1.32,-0.08) * A(0,math.pi,0)
	r.crest.CFrame = core * C(0,1.68,-0.04) * A(0,-0.09,0)
	r.crest.Color = if charging then Color3.fromRGB(255,161,117) else vermilion
	for i,side in {-1,1} do
		local swing = math.sin(walk) * side * 0.47 * stride
		local arm = core * C(side*1.13,0.53,0) * A(swing*0.4 + (if r.item then 0.9 else 0.20) - down,0,side*0.14)
		local lower = arm * C(0,-0.89,0) * A(0.52,0,-side*0.21)
		r.arms[i][1].CFrame = arm * C(0,-0.44,0)
		r.arms[i][2].CFrame = lower * C(0,-0.41,0)
		if i == 2 and r.item then
			r.item:PivotTo(CFrame.lookAt((lower * C(0,-0.87,-0.2)).Position,(lower * C(0,-0.87,-0.2)).Position+forward))
		end
		local hip = core * C(side*0.37,-1.12,0) * A(-swing,0,0)
		r.legs[i][1].CFrame = hip * C(0,-0.51,0)
		r.legs[i][2].CFrame = hip * C(0,-1.43,0.03) * A(math.max(swing,0)*0.4,0,0)
	end
	for _,facet in r.facets do facet.plane.CFrame = facet.body.CFrame * facet.offset end
end

return Art
