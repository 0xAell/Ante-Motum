-- Complete each room through the same input, transition and playback path as the client.
local Combat = require("../src/shared/Combat")
local Levels = require("../src/shared/Levels")
local Director = require("../src/shared/Director")
local Replay = require("../src/shared/Replay")

local pilot = require("./support/Pilot")

local function clear(index, hz, curve)
	local run = Director.new(Levels, Combat, Replay)
	local function input(dt, x, z, yaw, actions)
		local a, b = math.sin(yaw), math.cos(yaw)
		return run:step(dt, dt, x * b + z * a, -x * a + z * b, yaw - run.yaw, 0, false, actions)
	end
	for _ = 2, index do input(0, 0, 0, 0, { "right" }) end
	input(0, 0, 0, 0, { "primary" })
	local level, sim = run.level, run.sim
	if index ~= 3 then input(0, pilot(run, 0, hz, curve)) end
	local eventsSeen = {}
	for frame = 1, 35 * hz do
		local _, events = input(1 / hz, pilot(run, frame, hz, curve))
		for _, event in events do table.insert(eventsSeen, event.kind) end
		if run.mode ~= "play" then break end
	end
	local total = 0
	for _, wave in level.waves do total += #wave end
	assert(run.mode == "clear" and sim.kills == total, `{level.title} failed at {hz} Hz with {sim.kills} kills`)
	if level.scene == "bindery" then
		assert(table.find(eventsSeen, "jump") and table.find(eventsSeen, "land"))
	end
	local playback, elapsed = {}, 0
	while run.mode ~= "results" and elapsed < 50 do
		local frame, events = input(1 / hz, 0, 0, 0, {})
		if run.mode == "replay" or run.mode == "results" then
			for _, event in events do
				if event.kind ~= "reset" and event.kind ~= "grab" then table.insert(playback, event.kind) end
			end
			if run.mode == "results" then
				assert(frame.phase == "won" and frame.worldTime == sim.worldTime and frame.kills == total)
			end
		end
		elapsed += 1 / hz
	end
	assert(run.mode == "results" and run.best[index] == sim.worldTime)
	assert(playback[1] == "wave")
	table.remove(playback, 1)
	assert(table.concat(playback, ",") == table.concat(eventsSeen, ","), "Replay dropped or duplicated events")
	local tape, best, attempts = run.tape, run.best[index], run.attempts
	local function review(dt, action)
		return input(dt, 0, 0, 0, if action then {action} else {})
	end
	input(0, 0, 0, 0, { "watch" })
	assert(run.mode == "replay" and #tape.marks >= 2)
	review(0.1, "start")
	local _, quiet = review(0.15)
	assert(run.paused and tape.time == 0 and #quiet == 0)
	review(0.1, "watch")
	assert(run.slow and run.paused and tape.time == 0)
	review(0.1, "start")
	assert(not run.paused and math.abs(tape.time - 0.025) < 1e-6)
	local _, reset = review(0, "right")
	local first = tape.selected
	assert(reset[1].kind == "reset" and first)
	review(0, "right")
	assert(tape.selected == first % #tape.marks + 1)
	review(0, "left")
	local mark = tape.marks[first]
	assert(tape.selected == first and tape.time == math.max(0, mark.time - 0.34))
	review(0, "watch")
	local _, impact = review(mark.time - tape.time + 0.001)
	local reached = false
	for _, event in impact do
		if event.kind == mark.kind then reached = true end
	end
	assert(reached and run.sim == sim and run.attempts == attempts and run.best[index] == best)
	input(0, 0, 0, 0, { "primary" })
	assert(run.mode == "results" and not run.slow and not run.paused)
	input(0, 0, 0, 0, { "primary" })
	assert(run.index == index % #Levels + 1)
	assert(run.mode == (if index == #Levels then "title" else "play"))
	print(`{level.title} | {hz} Hz | {total} opponents | replay and advance verified`)
end

-- Play the same route at all three input rates.
for _, hz in { 30, 60, 144 } do
	clear(1, hz, 4.45)
	clear(2, hz, 1)
	clear(3, hz, 0.35)
	clear(4, hz, 0)
	clear(5, hz, 0)
	clear(6, hz, 0.85)
	clear(7, hz, 0)
end
