-- Run with Studio's RunScript task against a freshly built local place.
local source = game:GetService("ServerScriptService").AnteMotum
local World = require(source.World)
local rooms = require(source.RoomVariations)
local bakedMap = workspace:FindFirstChild("Meridian Observatory")
assert(bakedMap, "The editable observatory is missing from the place")

local arena = World.build()
assert(arena.model == bakedMap and World.build().model == bakedMap, "Runtime duplicated the map")
local params = OverlapParams.new()
params.RespectCanCollide = true
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = {arena.model}
local clearance = Vector3.new(6, 5, 6)
local previousRoom

for wave = 1, 6 do
	local mission = rooms.apply(arena, wave)
	assert(not previousRoom or previousRoom.Parent == nil, "Previous mission geometry survived the transition")
	previousRoom = arena.room
	for _, slots in {arena.playerSpawns, arena.enemySpawns} do
		for _, position in slots do
			local hits = workspace:GetPartBoundsInBox(CFrame.new(position), clearance, params)
			assert(#hits == 0, string.format("%s has an obstructed spawn at %s", mission, tostring(position)))
		end
	end
	rooms.openExit(arena)
	assert(arena.threshold.ReturnSignal.Enabled, "The transfer gate needs a visible marker")
end

print("Ante Motum layout checks passed")
