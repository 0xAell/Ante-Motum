-- The Meridian Observatory is an octagonal transit instrument built around a meridian line.
-- Only architecture blocks rays. Markings, luminous trim and the distant skyline are visual.
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local World = {}
local builtWorld
local v = Vector3.new
local at = CFrame.new
local tau = 2 * math.pi
local mat = Enum.Material
local ink = Color3.fromRGB(28, 45, 55)
local iron = Color3.fromRGB(62, 84, 92)
local deck = Color3.fromRGB(78, 97, 101)
local stone = Color3.fromRGB(179, 174, 149)
local ivory = Color3.fromRGB(243, 226, 181)
local bronze = Color3.fromRGB(169, 116, 65)
local amber = Color3.fromRGB(248, 176, 88)
local cyan = Color3.fromRGB(110, 232, 221)

local function group(parent, name)
    local model = Instance.new("Model")
    model.Name = name
    model.Parent = parent
    return model
end

local function part(parent, name, size, frame, color, material, solid, shape)
    local p = Instance.new("Part")
    p.Name = name
    p.Shape = shape or Enum.PartType.Block
    p.Size = size
    p.CFrame = frame
    p.Anchored = true
    p.CanCollide = solid == true
    p.CanTouch = solid == true
    p.CanQuery = solid == true
    p.CastShadow = solid == true or material ~= mat.Neon
    p.Material = material
    p.Color = color
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = parent
    return p
end

local function beam(parent, name, a, b, width, depth, color, material)
    local delta = b - a
    return part(parent, name, v(width, depth, delta.Magnitude), CFrame.lookAt((a + b) / 2, b), color, material)
end

local function dialFrame(angle, radius)
    local normal = v(math.sin(angle), 0, -math.cos(angle))
    return CFrame.lookAt(normal * radius, normal * (radius - 1))
end

local function floorRing(model, radius, width, tint, sides)
    local chord = 2 * radius * math.tan(math.pi / sides)
    for i = 1, sides do
        part(model, "Inlaid arc", v(chord + 0.06, 0.07, width),
            dialFrame(i * tau / sides, radius) * at(0, 0.08, 0), tint, mat.Metal)
    end
end

local function makeFloor(root)
    local floor = group(root, "Transit Floor")
    part(floor, "Foundation", v(4, 184, 184), at(0, -2, 0) * CFrame.Angles(0, 0, math.pi / 2),
        deck, mat.Concrete, true, Enum.PartType.Cylinder)
    floorRing(floor, 16, 0.42, bronze, 32)
    floorRing(floor, 56, 0.35, bronze, 32)
    for sector = 0, 7 do
        local angle = sector * tau / 8
        local lane = dialFrame(angle, 36)
        part(floor, "Meridian line", v(0.32, 0.07, 36), lane * at(0, 0.08, 0), stone, mat.SmoothPlastic)
        for tick = 1, 5 do
            local width = tick == 3 and 2.6 or 1.25
            part(floor, "Distance mark", v(width, 0.08, 0.22), lane * at(1.8, 0.1, tick * 6 - 18), bronze, mat.Metal)
        end
    end
    part(floor, "Azimuth medallion", v(0.14, 8, 8), at(0, 0.08, 0) * CFrame.Angles(0, 0, math.pi / 2),
        bronze, mat.Metal, false, Enum.PartType.Cylinder)
    part(floor, "Polar axis", v(1, 0.11, 9.5), at(0, 0.21, 0), ivory, mat.Neon)
    part(floor, "Equatorial axis", v(9.5, 0.11, 0.6), at(0, 0.21, 0), ivory, mat.Neon)
end

local function inscription(parent, name, frame, width, height)
    local plate = part(parent, "Wayfinding plate", v(width, height, 0.24), frame, ink, mat.Metal)
    local surface = Instance.new("SurfaceGui")
    surface.Face = Enum.NormalId.Front
    surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    surface.PixelsPerStud = 30
    surface.LightInfluence = 0.15
    surface.Parent = plate
    local text = Instance.new("TextLabel")
    text.Size = UDim2.fromScale(1, 1)
    text.BackgroundTransparency = 1
    text.Font = Enum.Font.GothamBold
    text.TextColor3 = ivory
    text.TextScaled = true
    text.Text = name
    text.Parent = surface
end

local function makeWalls(root)
    local piers = group(root, "Meridian Galleries")
    local width = 2 * 78 * math.tan(math.pi / 8) + 1
    local signs = {[0] = "N   /   TRANSIT", [2] = "E   /   PARALLAX", [4] = "S   /   ARRIVALS", [6] = "W   /   NADIR"}
    for sector = 0, 7 do
        local frame = dialFrame(sector * tau / 8, 78)
        -- The continuous sill keeps avatars inside the octagon even under the colonnade.
        part(piers, "Gallery sill", v(width, 11, 2.6), frame * at(0, 5.45, 0), iron, mat.Concrete, true)
        part(piers, "Bronze stringcourse", v(width, 0.5, 3.25), frame * at(0, 10.8, 0), bronze, mat.Metal)
        for side = -1, 1, 2 do
            local base = frame * at(side * width * 0.29, 0, -0.8)
            part(piers, "Limestone pier", v(4.2, 19, 4.8), base * at(0, 9.5, 0), stone, mat.Concrete, true)
            part(piers, "Pier shoe", v(5.6, 3.4, 5.8), base * at(0, 1.7, 0), ink, mat.Metal, true)
            part(piers, "Pier cap", v(5.3, 1.2, 5.5), base * at(0, 18.6, 0), bronze, mat.Metal, true)
            part(piers, "Pilaster lamp", v(0.38, 9, 0.27), base * at(0, 11.5, -2.5), cyan, mat.Neon)
        end
        part(piers, "Lintel", v(width * 0.68, 2.6, 4.6), frame * at(0, 19.8, -0.8), ink, mat.Metal, true)
        if signs[sector] then
            inscription(piers, signs[sector], frame * at(0, 7, -1.52), 16, 2.1)
        end
    end
end

local function makeCover(root)
    local field = group(root, "Instrument Plinths")
    -- Paired offset plinths interrupt long diagonals. Straight lanes remain along the four cardinal axes.
    for i = 0, 3 do
        local angle = math.pi / 4 + i * math.pi / 2
        local outer = dialFrame(angle, 46)
        part(field, "Archive cabinet", v(12, 8.8, 6.2), outer * at(0, 4.4, 0), ink, mat.Metal, true)
        part(field, "Archive crown", v(12.6, 0.75, 6.6), outer * at(0, 8.8, 0), bronze, mat.Metal, true)
        for rib = -1, 1 do
            part(field, "Ribbed front", v(2.15, 6.1, 0.3), outer * at(rib * 3.35, 4.45, -3.2), iron, mat.Metal)
        end
        part(field, "Index light", v(4.8, 0.22, 0.19), outer * at(0, 7.99, -3.22), cyan, mat.Neon)
        local inner = dialFrame(angle + math.rad(10), 27)
        part(field, "Survey bench", v(10, 4.1, 5.2), inner * at(0, 2.05, 0), stone, mat.Concrete, true)
        part(field, "Bench coping", v(10.5, 0.45, 5.55), inner * at(0, 4.16, 0), bronze, mat.Metal, true)
    end
end

local function makeTelescopeClock(root)
    local dial = group(root, "North Transit Clock")
    local origin = v(0, 37, -72)
    -- Cylinders in Roblox extend along local X. Turn the face toward the arrival deck.
    local face = at(origin) * CFrame.Angles(0, math.pi / 2, 0)
    part(dial, "Bezel", v(2.8, 34, 34), face, bronze, mat.Metal, true, Enum.PartType.Cylinder)
    part(dial, "Enamel face", v(1.2, 31.8, 31.8), face * at(-1.55, 0, 0), ink, mat.SmoothPlastic, true, Enum.PartType.Cylinder)
    for i = 0, 47 do
        local angle = i * tau / 48
        local major = i % 4 == 0
        local pointer = at(origin + v(0, 0, 2.3)) * CFrame.Angles(0, 0, -angle) * at(0, major and 13.3 or 14, 0)
        part(dial, "Graduation", v(major and 0.58 or 0.24, major and 3.1 or 1.35, 0.3), pointer,
            major and ivory or bronze, major and mat.Neon or mat.Metal)
    end
    for _, hand in ipairs({{math.rad(-37), 8.6, 1.28}, {math.rad(68), 12.7, 0.57}}) do
        local rotated = at(origin + v(0, 0, 2.85)) * CFrame.Angles(0, 0, hand[1])
        part(dial, "Transit pointer", v(hand[3], hand[2], 0.45), rotated * at(0, hand[2] / 2, 0), cyan, mat.Neon)
    end
    part(dial, "Spindle", v(1.3, 2.4, 2.4), at(origin + v(0, 0, 3)) * CFrame.Angles(0, math.pi / 2, 0),
        amber, mat.Metal, false, Enum.PartType.Cylinder)
    for _, sign in ipairs({-1, 1}) do
        beam(dial, "Instrument yoke", v(sign * 21, 0, -77), v(sign * 15, 36, -75.5), 2.9, 3.2, iron, mat.Metal)
        part(dial, "Bearing", v(4, 5.4, 5.4), at(origin + v(sign * 16.4, 0, 0)), bronze, mat.Metal, false, Enum.PartType.Cylinder)
    end
end

local function makeDistantArray(root)
    local skyline = group(root, "Outer Instrument Array")
    for i = 0, 17 do
        local angle = i * tau / 18 + 0.12
        local radius = 124 + (i * 17 % 47)
        local height = 22 + (i * 23 % 34)
        local frame = dialFrame(angle, radius)
        part(skyline, "Receiver tower", v(8, height, 8), frame * at(0, height / 2 - 6, 0), ink, mat.Metal)
        part(skyline, "Tower shoulder", v(10, 1.6, 10), frame * at(0, height - 7, 0), iron, mat.Metal)
        local apex = frame * at(0, height + 1.5, 0)
        part(skyline, "Antenna", v(1, 15, 1), apex, bronze, mat.Metal)
        part(skyline, "Signal lamp", v(1.35, 1, 1.35), apex * at(0, 7.5, 0), cyan, mat.Neon)
    end
end

local function lightObservatory()
    Lighting.ClockTime = 16.75
    Lighting.Brightness = 2.1
    Lighting.Ambient = Color3.fromRGB(100, 111, 127)
    Lighting.OutdoorAmbient = Color3.fromRGB(143, 151, 158)
    Lighting.EnvironmentDiffuseScale = 0.5
    Lighting.EnvironmentSpecularScale = 0.65
    if not Lighting:FindFirstChildOfClass("Atmosphere") then
        local air = Instance.new("Atmosphere")
        air.Name = "Meridian Haze"
        air.Density = 0.25
        air.Offset = 0.13
        air.Color = Color3.fromRGB(172, 198, 200)
        air.Decay = Color3.fromRGB(123, 143, 160)
        air.Haze = 0.9
        air.Parent = Lighting
    end
end

local playerSpawns = {v(0, 4, 56), v(-9, 4, 54), v(9, 4, 54), v(0, 4, 46)}
local modelName = "Meridian Observatory"

local function createObservatory()
    local root = Instance.new("Model")
    root.Name = modelName
    makeFloor(root)
    makeWalls(root)
    makeCover(root)
    makeTelescopeClock(root)
    makeDistantArray(root)

    for i, position in ipairs(playerSpawns) do
        local pad = Instance.new("SpawnLocation")
        pad.Name = "Arrival " .. i
        pad.Size = v(5, 0.2, 5)
        local foot = v(position.X, 0.11, position.Z)
        pad.CFrame = CFrame.lookAt(foot, v(0, foot.Y, 0))
        pad.Transparency = 1
        pad.Anchored = true
        pad.CanCollide = false
        pad.CanTouch = false
        pad.CanQuery = false
        pad.Neutral = true
        pad.Duration = 0
        pad.Parent = root
    end
    root.Parent = Workspace
    return root
end

function World.build()
    if builtWorld and builtWorld.model.Parent == Workspace then
        return builtWorld
    end
    local root = Workspace:FindFirstChild(modelName)
    if root then
        assert(root:IsA("Model"), "Meridian Observatory must be a Model")
    else
        root = createObservatory()
    end
    lightObservatory()
    local p = playerSpawns[1]
    builtWorld = {
        model = root,
        center = Vector3.zero,
        radius = 78,
        playerSpawn = CFrame.lookAt(p, v(0, p.Y, 0)),
        playerSpawns = playerSpawns,
        enemySpawns = {
            v(-15, 4, -57), v(15, 4, -57), v(-57, 4, -13), v(57, 4, -13),
            v(-47, 4, -45), v(47, 4, -45), v(-61, 4, 18), v(61, 4, 18),
        },
    }
    return builtWorld
end

return World
