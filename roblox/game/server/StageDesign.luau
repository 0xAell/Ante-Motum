-- Native Studio scenery. Each shop has its own shop fittings and circulation plan.
local Design = {}
local vec = Vector3.new
local frame = CFrame.new
local rotate = CFrame.Angles
local material = Enum.Material
local porcelain = Color3.fromRGB(228, 224, 201)
local graphite = Color3.fromRGB(50, 54, 57)
local aluminum = Color3.fromRGB(160, 170, 166)
local glaze = Color3.fromRGB(71, 102, 105)
local timber = Color3.fromRGB(170, 125, 79)

-- Pass true for trim, decals and props which should not interrupt movement or an aim ray.
local function block(parent, name, transform, width, height, depth, tint, surface, trim)
    local object = Instance.new("Part")
    object.Name = name
    object.Size = vec(width, height, depth)
    object.CFrame = transform
    object.Color = tint
    object.Material = surface or material.SmoothPlastic
    object.Anchored = true
    object.CanCollide = not trim
    object.CanQuery = not trim
    object.CanTouch = false
    object.TopSurface = Enum.SurfaceType.Smooth
    object.BottomSurface = Enum.SurfaceType.Smooth
    object.Parent = parent
    return object
end

local function cylinder(parent, name, transform, length, diameter, tint, surface, trim)
    local object = block(parent, name, transform, length, diameter, diameter, tint, surface, trim)
    object.Shape = Enum.PartType.Cylinder
    return object
end

local function label(object, wording, face, tint)
    local faceGui = Instance.new("SurfaceGui")
    faceGui.Face = face or Enum.NormalId.Front
    faceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
    faceGui.PixelsPerStud = 28
    faceGui.LightInfluence = 0.25
    faceGui.Parent = object
    local text = Instance.new("TextLabel")
    text.Size = UDim2.fromScale(0.94, 0.84)
    text.Position = UDim2.fromScale(0.03, 0.08)
    text.BackgroundTransparency = 1
    text.TextColor3 = tint or porcelain
    text.Font = Enum.Font.GothamBold
    text.TextScaled = true
    text.Text = wording
    text.Parent = faceGui
end

local function furniture(parent, name)
    local group = Instance.new("Model")
    group.Name = name
    group.Parent = parent
    return group
end

local function tableTop(parent, base, width, depth, height, surfaceColor)
    block(parent, "Worktop", base * frame(0, height - 0.25, 0), width, 0.5, depth, surfaceColor)
    for _, side in {-1, 1} do
        block(parent, "Trestle", base * frame(side * (width / 2 - 0.85), (height - 0.5) / 2, 0),
            0.75, height - 0.5, depth - 0.45, graphite, material.Metal)
    end
end

local function washer(parent, transform, accent)
    local body = furniture(parent, "Front-load washer")
    block(body, "Cabinet", transform * frame(0, 2.85, 0), 5.8, 5.7, 4.5, porcelain, material.Metal)
    local front = transform * frame(0, 2.6, -2.35) * rotate(0, math.pi / 2, 0)
    cylinder(body, "Steel door", front, 0.37, 3.85, aluminum, material.Metal, true)
    cylinder(body, "Drum glass", transform * frame(0, 2.6, -2.59) * rotate(0, math.pi / 2, 0),
        0.18, 3.16, glaze, material.Glass, true)
    block(body, "Control strip", transform * frame(0, 4.95, -2.3), 5.45, 0.52, 0.19, accent, nil, true)
    block(body, "Cycle window", transform * frame(1.7, 4.95, -2.43), 1.24, 0.25, 0.12, graphite, nil, true)
end

function Design.laundry(room, alternate, accent)
    for _, side in {-1, 1} do
        for _, z in {-13, -6.4, 0.2, 6.8} do
            washer(room, frame(side * 20.3, 0, z) * rotate(0, side * math.pi / 2, 0), accent)
        end
    end
    tableTop(room, frame(-6.8, 0, 0), 8, 4.2, 3.5, timber)
    tableTop(room, frame(7.6, 0, -9), 8.6, 4.2, 3.5, timber)
    local basket = frame(alternate and -9 or 15, 0, alternate and 10 or 13)
    block(room, "Linen cart", basket * frame(0, 2.05, 0), 5.8, 3.9, 3.8, accent, material.Metal)
    for i = -2, 2 do
        block(room, "Basket slat", basket * frame(i, 2.25, 1.95), 0.2, 2.7, 0.15, aluminum, material.Metal, true)
    end
    local sign = block(room, "Laundry fascia", frame(0, 10.3, -23.1), 25, 2.5, 0.35, accent, material.Metal, true)
    label(sign, "SPIN CYCLE   /   SELF SERVICE", Enum.NormalId.Back)
    if alternate then
        block(room, "Linen sorting partition", frame(0.5, 3.8, 5.5), 10.5, 7.6, 1.4, accent, material.Metal)
    end
end

local function copier(room, pos, yaw, accent)
    local t = frame(pos.X, 0, pos.Z) * rotate(0, yaw, 0)
    local unit = furniture(room, "Risograph station")
    block(unit, "Press base", t * frame(0, 2.4, 0), 7.8, 4.8, 5.5, porcelain)
    block(unit, "Feed housing", t * frame(1.2, 5.2, -0.3), 5.4, 1.6, 5.1, graphite)
    block(unit, "Scanner lid", t * frame(1.3, 6.2, 0.4), 4.7, 0.5, 3.9, accent, material.Metal)
    block(unit, "Output tray", t * frame(-3.1, 4.7, 0.1), 2.7, 0.3, 3.6, aluminum, material.Metal, true)
    for i = 1, 2 do
        block(unit, "Drawer pull", t * frame(0, i * 1.55, -2.81), 3.3, 0.18, 0.19, graphite, nil, true)
    end
end

function Design.copy(room, alternate, accent)
    copier(room, vec(-12, 0, 1), math.rad(90), accent)
    copier(room, vec(8, 0, -5), math.rad(-10), accent)
    copier(room, vec(16, 0, -15), math.rad(180), accent)
    tableTop(room, frame(21, 0, 7), 8, 5, 3.8, timber)
    local counter = frame(alternate and -9 or -19, 0, -12)
    block(room, "Bindery counter", counter * frame(0, 2.3, 0), 9, 4.6, 4.2, accent, material.Metal)
    block(room, "Bindery slab", counter * frame(0, 4.7, 0), 9.4, 0.3, 4.55, timber)
    for i = 0, 6 do
        local ink = ({accent, graphite, glaze})[(i % 3) + 1]
        local poster = block(room, "Ink sample", frame(-20 + i * 5.9, 9.8, -24.05), 4.6, 5.2, 0.25, ink, nil, true)
        label(poster, string.char(65 + i), Enum.NormalId.Back)
    end
    if alternate then
        block(room, "Mobile paper rack", frame(0.4, 3.7, 7), 3.5, 7.4, 10, graphite, material.Metal)
        for n = 1, 4 do
            block(room, "Stock tray", frame(-1.45, n * 1.5, 7), 0.26, 0.33, 8, porcelain, nil, true)
        end
    end
end

local function vessel(room, x, z, stand, radius, accent, tall)
    local pottery = furniture(room, "Glazed vessel")
    local t = frame(x, 0, z)
    block(pottery, "Plinth", t * frame(0, stand / 2, 0), radius * 2 + 1, stand, radius * 2 + 1, porcelain, material.Concrete)
    local layers = tall and {{1.5, 0.65}, {2.2, 1}, {1.7, 0.74}, {1.3, 0.45}}
        or {{0.7, 0.5}, {1, 0.85}, {0.9, 1}, {0.45, 0.96}}
    local y = stand
    for _, layer in layers do
        cylinder(pottery, "Thrown profile", t * frame(0, y + layer[1] / 2, 0) * rotate(0, 0, math.pi / 2),
            layer[1], layer[2] * radius * 2, accent, material.SmoothPlastic)
        y += layer[1]
    end
    local mouth = radius * 2 * layers[#layers][2]
    cylinder(pottery, "Vessel opening", t * frame(0, y + 0.02, 0) * rotate(0, 0, math.pi / 2),
        0.05, mouth * 0.73, graphite, nil, true)
end

function Design.ceramics(room, alternate, accent)
    vessel(room, -13, 5, 3.4, 2.9, accent, true)
    vessel(room, 2, -4, 2.6, 3.5, timber, false)
    vessel(room, 14, 3, 3.9, 2.4, glaze, true)
    vessel(room, -17, -13, 2.8, 2.6, glaze, false)
    vessel(room, 16, -17, 2.4, 3.1, accent, false)
    local location = alternate and frame(1, 0, 9) or frame(-22, 0, -3)
    block(room, "Exhibition screen", location * frame(0, 4.65, 0), alternate and 13 or 2.2, 9.3,
        alternate and 1.6 or 12, porcelain, material.Concrete)
    local frieze = block(room, "Gallery title", frame(0, 9.9, -27.05), 25, 3.4, 0.25, accent, nil, true)
    label(frieze, "SLIP CAST   /   GALLERY III", Enum.NormalId.Back)
end

local function freightPod(room, x, z, yaw, accent)
    local t = frame(x, 0, z) * rotate(0, yaw, 0)
    local pod = furniture(room, "Freight pod")
    block(pod, "Corrugated body", t * frame(0, 3.7, 0), 8.4, 7.4, 14, accent, material.Metal)
    for i = -5, 5, 2 do
        for _, side in {-1, 1} do
            block(pod, "Wall bead", t * frame(side * 4.27, 3.6, i), 0.25, 6.7, 0.29, aluminum, material.Metal, true)
        end
    end
    block(pod, "Door seam", t * frame(0, 3.7, 7.04), 0.2, 7.2, 0.15, graphite, nil, true)
end

function Design.freight(room, alternate, accent)
    freightPod(room, -18, -11, 0, accent)
    freightPod(room, 11, 7, math.pi / 2, glaze)
    freightPod(room, alternate and -3 or 17, -15, alternate and math.pi / 2 or 0, graphite)
    for i = -1, 1 do
        local x = -5 + i * 4.3
        block(room, "Pallet", frame(x, 0.5, 3), 4.1, 1, 4.1, timber, material.Wood)
        block(room, "Packed shipment", frame(x, 2.5, 3), 3.7, 3, 3.8, porcelain, material.Wood)
        block(room, "Packing strap", frame(x, 4.05, 3), 0.34, 0.12, 3.8, graphite, nil, true)
    end
    -- Rail hoist above the aisle stays well above jumping height.
    for _, x in {-21, 21} do
        block(room, "Gantry leg", frame(x, 6, 12), 1.4, 12, 1.4, accent, material.Metal)
    end
    block(room, "Gantry crane", frame(0, 12.5, 12), 45, 2, 1.6, accent, material.Metal)
    for i = -3, 3 do
        block(room, "Loading lane", frame(25, 0.045, i * 6), 0.38, 0.09, 3, porcelain, nil, true)
    end
    if alternate then
        freightPod(room, 14, -6, math.rad(90), accent)
    end
    local sign = block(room, "Dispatch sign", frame(2, 10.5, -28), 24, 3, 0.3, graphite, nil, true)
    label(sign, "MANIFEST   /   DISPATCH", Enum.NormalId.Back)
end

local function reel(room, atPoint, diameter, color)
    local t = atPoint * rotate(0, math.pi / 2, 0)
    cylinder(room, "Film spool", t, 0.77, diameter, graphite, material.Metal, true)
    cylinder(room, "Reel cheek", atPoint * frame(0, 0, 0.49) * rotate(0, math.pi / 2, 0), 0.22, diameter * 0.86, color, material.Metal, true)
    for i = 0, 3 do
        local a = i * math.pi / 2
        cylinder(room, "Spool aperture", atPoint * frame(diameter * 0.25 * math.sin(a), diameter * 0.25 * math.cos(a), 0.63)
            * rotate(0, math.pi / 2, 0), 0.07, diameter * 0.18, graphite, nil, true)
    end
end

function Design.film(room, alternate, accent)
    local workstation = frame(-13, 0, 5)
    tableTop(room, workstation, 10, 5, 4, timber)
    block(room, "Splicing deck", workstation * frame(0, 4.65, 0), 6.2, 1.1, 3.1, glaze, material.Metal)
    reel(room, workstation * frame(-2, 6.8, 0), 3.2, aluminum)
    reel(room, workstation * frame(2, 6.8, 0), 3.2, aluminum)
    local projector = frame(11, 0, -9)
    block(room, "Projector stand", projector * frame(0, 2.8, 0), 6, 5.6, 5.4, graphite, material.Metal)
    block(room, "Lamp housing", projector * frame(0, 6.4, 0), 4.7, 3.2, 3, accent, material.Metal)
    reel(room, projector * frame(-2.25, 8.8, 0), 4.8, aluminum)
    reel(room, projector * frame(2.25, 8.8, 0), 4.8, aluminum)
    tableTop(room, frame(-14, 0, -14), 12, 4.6, 4.3, porcelain)
    local t = frame(alternate and 1 or 18, 0, alternate and 6 or 8)
    block(room, "Light baffle", t * frame(0, 4.6, 0), 8.5, 9.2, 2.3, graphite, material.Metal)
    for i = 0, 3 do
        local contact = block(room, "Proof sheet", frame(-17 + i * 8.6, 9, -28), 7.3, 4.7, 0.25, graphite, nil, true)
        local graphic = block(room, "Enlargement", contact.CFrame * frame(0, 0, 0.16), 6.55, 3.7, 0.15,
            i % 2 == 0 and accent or glaze, nil, true)
        label(graphic, string.format("%02d", i + 1), Enum.NormalId.Back)
    end
    if alternate then
        block(room, "Rolling backdrop", frame(-15, 3.95, -2), 10.8, 7.9, 1.4, accent, material.Fabric)
    end
end

Design.block = block
Design.label = label
return Design
