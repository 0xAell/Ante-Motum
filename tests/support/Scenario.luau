-- Common input driver and assertions for the small deterministic rooms.
local Combat = require("../../src/shared/Combat")

local function level()
	return {
		spawn = {x = 0, z = 0, yaw = 0},
		bounds = {minX = -50, maxX = 50, minZ = -50, maxZ = 50},
		walls = {}, drops = {}, waves = {}, exit = {x = 45, z = -45},
	}
end

type Simulation = typeof(Combat.new(level()))
type Motion = {x: number, z: number, flow: boolean?, low: boolean?}
local function run(sim: Simulation, seconds: number, move: Motion, fps: number?)
	fps = fps or 60
	for _ = 1, math.round(seconds * fps) do sim:advance(1 / fps, move) end
end

local function close(actual: number, expected: number, tolerance: number?)
	assert(math.abs(actual - expected) <= (tolerance or 1e-6), `expected {expected}, got {actual}`)
end

local function only<T>(collection: {[number]: T}): T
	local key, item = next(collection)
	assert(item and next(collection, key) == nil, "expected exactly one item")
	return item
end

local function has(events, kind)
	for _, e in events do
		if e.kind == kind then return true end
	end
	return false
end

return { level = level, run = run, close = close, only = only, has = has }
