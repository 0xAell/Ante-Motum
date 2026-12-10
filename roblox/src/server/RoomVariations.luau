-- Three instruments occupy the meridian line in turn. The final coordinate of
-- each route is its transfer gate, on the far side of the instrument.
local Lighting = game:GetService("Lighting")
local RoomVariations = {}
local v = Vector3.new
local brass = Color3.fromRGB(179, 126, 72)
local enamel = Color3.fromRGB(32, 53, 65)
local parchment = Color3.fromRGB(226, 215, 179)
local configurations = {
	{
		name = "Receiving Hall", tint = Color3.fromRGB(102, 226, 207), hour = 15.8,
		spawn = v(0, 4, 56), exit = v(0, 2.8, -62),
		targets = {v(-15,4,-54), v(15,4,-54), v(-56,4,-9), v(54,4,-14), v(-44,4,-43), v(45,4,-46), v(-59,4,18), v(58,4,19)},
	},
	{
		name = "Parallax Vault", tint = Color3.fromRGB(251, 182, 88), hour = 17.25,
		spawn = v(57, 4, 0), exit = v(-61, 2.8, 0),
		targets = {v(-48,4,34), v(-48,4,-36), v(-51,4,-9), v(-12,4,-56), v(-9,4,54), v(-42,4,45), v(13,4,57), v(14,4,-55)},
	},
	{
		name = "Bell Chamber", tint = Color3.fromRGB(201, 163, 248), hour = 14.1,
		spawn = v(-56, 4, 0), exit = v(61, 2.8, 0),
		targets = {v(46,4,-35), v(45,4,34), v(51,4,-9), v(10,4,-57), v(10,4,56), v(31,4,-48), v(-13,4,58), v(-16,4,-58)},
	},
}

local function piece(root, name, size, cf, color, material, solid, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size, p.CFrame = size, cf
	p.Color, p.Material = color, material
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = solid, solid, false
	p.CastShadow = material ~= Enum.Material.Neon
	p.Parent = root
	return p
end

local function makeReceivingHall(root, tint)
	-- Broken rows of copper dispatch benches protect the approach to the north gate.
	for _, side in {-1, 1} do
		local cf = CFrame.new(side * 14, 0, side * 7) * CFrame.Angles(0, side * 0.18, 0)
		piece(root, "Sorter bench", v(6, 5.2, 15), cf * CFrame.new(0,2.6,0), enamel, Enum.Material.Metal, true)
		piece(root, "Ledger rail", v(6.3,0.28,15.3), cf * CFrame.new(0,5.3,0), brass, Enum.Material.Metal, true)
		for i = -1,1 do
			piece(root, "Porcelain insulator", v(1.3,1,1.3), cf * CFrame.new(0,5.9,i*4), tint, Enum.Material.Neon, false)
		end
	end
end

local function makeParallaxVault(root, tint)
	-- Angled sighting fins create alternating firing lanes across the east-west axis.
	for _, side in {-1,1} do
		for _, row in {-1,1} do
			local cf = CFrame.new(side * 16, 0, row * 13) * CFrame.Angles(0, side * row * 0.55, 0)
			piece(root, "Prism bed", v(4.5,1.4,12), cf * CFrame.new(0,0.7,0), brass, Enum.Material.Metal, true)
			piece(root, "Optical fin", v(1.8,8,11), cf * CFrame.new(0,4.8,0), parchment, Enum.Material.Marble, true)
			piece(root, "Optical edge", v(1.9,0.25,11.1), cf * CFrame.new(0,8.9,0), tint, Enum.Material.Neon, false)
		end
	end
end

local function makeBellChamber(root, tint)
	-- A raised resonance bell leaves the centre traversable. Its four low
	-- counterweights make short cover on the route to the east gate.
	for i = 0,3 do
		local a = math.pi * 0.5 * i
		local cf = CFrame.Angles(0,a,0) * CFrame.new(0,0,-16)
		piece(root, "Counterweight", v(9,3.7,4.4), cf * CFrame.new(0,1.85,0), enamel, Enum.Material.Metal, true)
		piece(root, "Striking strip", v(9.1,0.25,4.45), cf * CFrame.new(0,3.76,0), tint, Enum.Material.Neon, false)
	end
	for i,d in {15,12.6,10.5,8.2} do
		local cf = CFrame.new(0,16+i*1.25,0) * CFrame.Angles(0,0,math.pi/2)
		piece(root, "Tuned bronze", v(1.25,d,d), cf, brass, Enum.Material.Metal, true, Enum.PartType.Cylinder)
	end
	piece(root,"Clapper",v(3.2,3.2,3.2),CFrame.new(0,15.8,0),tint,Enum.Material.Neon,false,Enum.PartType.Ball)
end

local builders = {makeReceivingHall, makeParallaxVault, makeBellChamber}

function RoomVariations.apply(arena, wave)
	if arena.room then arena.room:Destroy() end
	local i = (wave - 1) % #configurations + 1
	local spec = configurations[i]
	local room = Instance.new("Model")
	room.Name = spec.name
	arena.room = room
	arena.roomName = spec.name
	arena.enemySpawns = spec.targets
	local sideways = spec.spawn.Unit:Cross(Vector3.yAxis)
	arena.playerSpawns = {spec.spawn, spec.spawn + 7 * sideways, spec.spawn - 7 * sideways, spec.spawn - v(spec.spawn.X,0,spec.spawn.Z).Unit * 7}
	arena.exitPosition = spec.exit
	builders[i](room, spec.tint)

	local base = CFrame.lookAt(v(spec.exit.X,0,spec.exit.Z), Vector3.zero)
	for _, side in {-1,1} do
		piece(room,"Gatepost",v(1.8,11,2.2),base*CFrame.new(side*5.9,5.5,0),brass,Enum.Material.Metal,true)
	end
	piece(room,"Transfer arch",v(13.6,1.25,2.2),base*CFrame.new(0,11.1,0),enamel,Enum.Material.Metal,true)
	local threshold = piece(room,"Threshold",v(10,0.18,6),base*CFrame.new(0,0.16,0),enamel,Enum.Material.Metal,false)
	arena.threshold = threshold
	room.Parent = arena.model
	Lighting.ClockTime = spec.hour
	return spec.name
end

function RoomVariations.openExit(arena)
	local threshold = arena.threshold
	threshold.Color = Color3.fromRGB(110,255,223)
	threshold.Material = Enum.Material.Neon
	local sign = Instance.new("BillboardGui")
	sign.Name = "ReturnSignal"
	sign.Size = UDim2.fromOffset(176,48)
	sign.StudsOffsetWorldSpace = v(0,11,0)
	sign.AlwaysOnTop = true
	sign.MaxDistance = 230
	sign.Adornee = threshold
	sign.Parent = threshold
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1,1)
	text.Text = "TRANSFER GATE"
	text.TextColor3 = threshold.Color
	text.BackgroundColor3 = enamel
	text.BackgroundTransparency = 0.15
	text.TextSize = 17
	text.Font = Enum.Font.GothamBold
	text.Parent = sign
end

return RoomVariations
