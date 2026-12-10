-- Encounter positions are measured from the floor.
local Lighting = game:GetService("Lighting")
local Design = require(script.Parent.StageDesign)
local buildPart = Design.block
local Stages = {}

local function point(x, z) return Vector3.new(x, 0, z) end
local function kit(x, z, weapon) return {position = point(x, z), weapon = weapon} end

local rooms = {
    {
        title = "Spin Cycle", brief = "Punch the guard ahead, catch the pistol in midair, and fire down the aisle.",
        make = Design.laundry, accent = Color3.fromRGB(52, 132, 119), dimensions = point(48, 48),
        start = point(0, 18), exit = 12, proExit = -12,
        enemies = {kit(1, 12.7, "Pistol"), kit(-12, -10, "Pistol"), kit(11, -17, "Fists")},
        professional = {kit(2, 12, "Fists"), kit(14, 2, "Pistol"), kit(-11, -9, "Scatter"), kit(0, -18, "Pistol")},
        drops = {kit(-2, 15.3, "Pistol"), kit(12, -4, "Prop")},
        proDrops = {kit(-2, 15.3, "Prop"), kit(6, 0, "Pistol")},
        waypoints = {point(0, 12), point(11, 4), point(-13, -3), point(1, -12), point(11, -17)},
        reserve = {point(13, 11), point(-14, -15)},
    },
    {
        title = "Carbon Copy", brief = "Someone printed a second manifest. Cross the bindery to collect it.",
        make = Design.copy, accent = Color3.fromRGB(106, 98, 153), dimensions = point(60, 50),
        start = point(-16, 19), exit = 2, proExit = 21,
        enemies = {kit(-15, 10, "Fists"), kit(3, 0, "Pistol"), kit(20, -5, "Pistol"), kit(-5, -17, "Fists")},
        professional = {kit(-9, 13, "Fists"), kit(11, 10, "Pistol"), kit(-20, -1, "Scatter"), kit(-1, -16, "Auto")},
        drops = {kit(-12, 17, "Pistol"), kit(15, 6, "Prop"), kit(-21, -4, "Scatter")},
        proDrops = {kit(-12, 17, "Pistol"), kit(16, 5, "Prop")},
        waypoints = {point(-17, 11), point(-5, 5), point(7, 13), point(1, -8), point(19, -2), point(-3, -18)},
        reserve = {point(22, 15), point(-19, -18)},
    },
    {
        title = "Slip Cast", brief = "A firing slip names the night courier. Find the north gallery exit.",
        make = Design.ceramics, accent = Color3.fromRGB(169, 94, 66), dimensions = point(58, 56),
        start = point(10, 21), exit = -7, proExit = 18,
        enemies = {kit(6, 12, "Fists"), kit(-5, -2, "Pistol"), kit(-19, -6, "Scatter"), kit(9, -17, "Pistol")},
        professional = {kit(14, 12, "Fists"), kit(-6, 17, "Scatter"), kit(19, -7, "Pistol"), kit(-6, -19, "Auto"), kit(-18, -3, "Pistol")},
        drops = {kit(7, 18, "Scatter"), kit(20, -2, "Prop"), kit(-6, -9, "Pistol")},
        proDrops = {kit(7, 18, "Pistol"), kit(-5, -7, "Prop")},
        waypoints = {point(10, 14), point(-7, 13), point(6, 4), point(-7, -6), point(8, -15), point(-9, -19)},
        reserve = {point(-20, 12), point(21, -8)},
    },
    {
        title = "Manifest", brief = "The shipment is leaving. Follow the loading aisle to dispatch.",
        make = Design.freight, accent = Color3.fromRGB(180, 128, 56), dimensions = point(72, 58),
        start = point(-19, 22), exit = -6, proExit = 24,
        enemies = {kit(-12, 13, "Pistol"), kit(-28, -4, "Scatter"), kit(5, -5, "Pistol"), kit(25, -11, "Auto")},
        professional = {kit(-9, 17, "Scatter"), kit(-25, 4, "Pistol"), kit(20, 18, "Auto"), kit(3, -6, "Scatter"), kit(23, -18, "Auto")},
        drops = {kit(-15, 20, "Auto"), kit(-25, -7, "Prop"), kit(23, 2, "Scatter")},
        proDrops = {kit(-15, 20, "Pistol"), kit(2, -2, "Scatter"), kit(-27, -1, "Prop")},
        waypoints = {point(-21, 16), point(-14, 8), point(-5, 13), point(-10, -4), point(3, -6), point(23, -13)},
        reserve = {point(-28, -17), point(26, 14)},
    },
    {
        title = "Contact Sheet", brief = "The last reel is already running. Reach the projection booth.",
        make = Design.film, accent = Color3.fromRGB(140, 82, 102), dimensions = point(58, 58),
        start = point(0, 22), exit = 0, proExit = -19,
        enemies = {kit(-7, 13, "Fists"), kit(9, 5, "Pistol"), kit(-21, -3, "Scatter"), kit(-3, -12, "Auto"), kit(19, -14, "Pistol")},
        professional = {kit(5, 15, "Scatter"), kit(-8, 13, "Fists"), kit(12, -1, "Auto"), kit(-22, -6, "Pistol"), kit(2, -15, "Auto"), kit(19, -17, "Pistol")},
        drops = {kit(2.5, 18, "Auto"), kit(-8, -3, "Prop"), kit(16, -4, "Pistol")},
        proDrops = {kit(-3, 18, "Scatter"), kit(9, 4, "Prop"), kit(-21, -10, "Pistol")},
        waypoints = {point(-5, 15), point(10, 11), point(-5, 3), point(4, -7), point(-4, -15), point(20, -10)},
        reserve = {point(-21, 12), point(20, -19)},
    },
}
Stages.count = #rooms

local concrete = Color3.fromRGB(195, 190, 172)
local stone = Color3.fromRGB(216, 212, 192)
local ash = Color3.fromRGB(113, 121, 118)
local black = Color3.fromRGB(54, 61, 61)
local glass = Color3.fromRGB(168, 212, 211)
local sun = Color3.fromRGB(249, 229, 172)
local cf = CFrame.new
local mat = Enum.Material

local function architecture(room, plan, exitX, index)
    local sx, sz = plan.dimensions.X, plan.dimensions.Z
    local left, back = -sx / 2, -sz / 2
    local h = 13
    local floor = buildPart(room, "Terrazzo floor", cf(0, -1, 0), sx, 2, sz, concrete, mat.Concrete)
    floor.CanTouch = true
    buildPart(room, "South wall", cf(0, h / 2, -back), sx, h, 1, stone, mat.Concrete)
    buildPart(room, "North wall", cf(0, h / 2, back), sx, h, 1, stone, mat.Concrete)
    buildPart(room, "Service wall", cf(left, h / 2, 0), 1, h, sz, stone, mat.Concrete)
    -- The long curtain wall admits daylight from the loading court.
    buildPart(room, "Window sill", cf(-left, 1.4, 0), 1.3, 2.8, sz, ash, mat.Concrete)
    local pane = buildPart(room, "Street glazing", cf(-left, 7.5, 0), 0.55, 9.5, sz, glass, mat.Glass)
    pane.Transparency = 0.7
    pane.CastShadow = false
    buildPart(room, "Window header", cf(-left, 12.65, 0), 1.6, 1.3, sz, stone, mat.Concrete)
    for n = 1, 5 do
        local z = back + sz * n / 6
        buildPart(room, "Window mullion", cf(-left, 7.4, z), 1.4, 10, 0.62, black, mat.Metal)
    end
    -- Rectangular roof lights and deep lintels produce changing hard and soft shadow at eye level.
    for n = 0, 3 do
        local z = back + 4 + n * (sz - 8) / 3
        buildPart(room, "Sawtooth lintel", cf(0, 13.85, z), sx + 0.8, 1.6, 1.8, ash, mat.Concrete)
        buildPart(room, "Roof panel", cf(-sx * 0.2, 14.85, z), sx * 0.52, 0.5, 4.7, stone, mat.Concrete)
        buildPart(room, "Ceiling strip", cf(-sx * 0.19, 12.94, z), sx * 0.38, 0.16, 0.42, sun, mat.Neon, true)
    end
    -- Expansion joints keep the scale legible at speed, without adding collision seams.
    for x = left + 8, -left - 2, 8 do
        buildPart(room, "Floor joint", cf(x, 0.025, 0), 0.07, 0.04, sz - 1, ash, nil, true)
    end
    for z = back + 8, -back - 2, 8 do
        buildPart(room, "Floor joint", cf(0, 0.025, z), sx - 1, 0.04, 0.07, ash, nil, true)
    end
    for n = 0, 3 do
        local z = back + 3 + n * 13
        local height = 8 + ((n * 3 + index) % 8)
        local x = -left + 34 + n * 3
        buildPart(room, "Courtyard rooftop", cf(x, height / 2 - 3, z), 11 + index, height, 9, ash, mat.Concrete, true)
        buildPart(room, "Rooftop parapet", cf(x, height - 2.8, z), 12 + index, 0.55, 10, stone, mat.Concrete, true)
    end
    local doorZ = back + 1.1
    local marker = buildPart(room, "Exit", cf(exitX, 4.25, doorZ), 6, 8.5, 0.6, plan.accent, mat.Neon, true)
    marker.CanTouch = true
    marker.Transparency = 1
    for _, side in {-1, 1} do
        buildPart(room, "Exit jamb", cf(exitX + side * 3.25, 4.35, doorZ), 0.45, 8.7, 0.68, black, mat.Metal)
    end
    buildPart(room, "Exit lintel", cf(exitX, 8.65, doorZ), 6.9, 0.65, 0.68, black, mat.Metal)
    local plaque = buildPart(room, "Exit sign", cf(exitX, 9.5, doorZ + 0.15), 6, 1, 0.3, black, mat.Metal, true)
    Design.label(plaque, "EXIT", Enum.NormalId.Back, sun)
    return marker
end

local function copyEntries(source)
    local result = {}
    for _, entry in source do
        table.insert(result, {position = entry.position, weapon = entry.weapon})
    end
    return result
end

function Stages.build(index, mode, wave)
    local ordinal = (index - 1) % #rooms + 1
    local plan = rooms[ordinal]
    local kind = string.lower(mode or "story")
    local endless = kind == "endless"
    local professional = kind == "professional" or kind == "pro"
    local alternate = professional or (endless and (wave or 1) > #rooms)
    local model = Instance.new("Model")
    model.Name = plan.title
    local exit = architecture(model, plan, alternate and plan.proExit or plan.exit, ordinal)
    plan.make(model, alternate, plan.accent)
    local enemies = copyEntries(alternate and plan.professional or plan.enemies)
    if endless and (wave or 1) >= 3 then
        local count = if (wave or 1) >= 8 then #plan.reserve else 1
        for i = 1, count do
            table.insert(enemies, {position = plan.reserve[i], weapon = if i == 1 then "Pistol" else "Scatter"})
        end
    end
    model:SetAttribute("StageIndex", ordinal)
    model:SetAttribute("StageTitle", plan.title)
    Lighting.ClockTime = 14.0 + ordinal * 0.32
    Lighting.Brightness = 2.15
    Lighting.Ambient = Color3.fromRGB(119, 122, 117)
    Lighting.OutdoorAmbient = Color3.fromRGB(151, 156, 149)
    model.Parent = workspace
    return {
        model = model, title = plan.title, brief = plan.brief,
        spawn = cf(plan.start + Vector3.new(0, 3.5, 0)), exit = exit,
        enemies = enemies, drops = copyEntries(alternate and plan.proDrops or plan.drops),
        waypoints = table.clone(plan.waypoints),
    }
end

return Stages
