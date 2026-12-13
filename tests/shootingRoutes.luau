local Combat = require("../src/shared/Combat")
local Levels = require("../src/shared/Levels")
local Director = require("../src/shared/Director")
local Night = require("../src/shared/NightShift")
local Replay = require("../src/shared/Replay")
local pilot = require("./support/Pilot")

local Vault = require("../src/shared/Vault")

local function route(index, hz, id)
	local run = Director.new(Levels, Combat, Replay, Night, 845)
	local vault=Vault.new(845)
	assert(vault:equip(id))
	run:attachVault(vault)
	local function input(dt, x, z, yaw, actions, held)
		local a, b = math.sin(yaw), math.cos(yaw)
		return run:step(dt, dt, x*b + z*a, -x*a + z*b, yaw-run.yaw, 0, false, actions, false, held)
	end
	for _ = 2, index do input(0,0,0,0,{"right"}) end
	input(0,0,0,0,{"primary"})
	for i = 0, 20 do
		if i > 0 then input(0,0,0,0,{"retry"}) end
		assert(run.sim.item.id==id and run.sim.partner.item.id==2-id)
		assert(run.level.volley and run.sim.weapon == "pulse" and not next(run.sim.drops))
		for frame = 1, 25 * hz do
			local _, events = input(1/hz, pilot(run, frame, hz, i * 0.2))
			for _, e in events do assert(e.kind ~= "throw" and e.kind ~= "punch") end
			if run.mode ~= "play" then break end
		end
		if run.mode == "clear" then
			assert(run.sim.shotsFired >= run.sim.direct and run.best[index])
			input(0,0,0,0,{"menu"})
			input(0,0,0,0,{"style"})
			assert(run.classic and not run.best[index] and run.sim.weapon == "fists")
			input(0,0,0,0,{"style"})
			assert(run.best[index])
			return
		end
	end
	error(string.format("Shooting clear failed in %s at %d Hz", run.level.title, hz))
end
for _, hz in {30, 60, 144} do
	for _,id in Vault.ids do
		for i=1,#Levels do route(i,hz,id) end
	end
end
print("All seven Pulse rooms cleared independently with Origin and Meridian at 30, 60 and 144 Hz. Classic records stay separate")
