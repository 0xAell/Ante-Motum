local Vault = require("../src/shared/Vault")
local Night = require("../src/shared/NightShift")
local Director = require("../src/shared/Director")
local Levels = require("../src/shared/Levels")
local Combat = require("../src/shared/Combat")
local Replay = require("../src/shared/Replay")
local pilot = require("./support/Pilot")

local run = Director.new(Levels, Combat, Replay, Night, 845)
local vault = Vault.new(845)
run:attachVault(vault)
local function step(...)
	run:step(1/60, 1/60, 0, 0, 0, 0, false, {...})
end

-- Borrowing an item must not mutate real rolls, a saved Night Shift,
-- attempts, best times or the Pulse / Classic choice.
vault.marks[5], vault.marks[24] = 3, 7
assert(vault:equip(5) and vault:track(2))
vault.progress = 2
run:applyItem()
step("night")
step("retry")
step("menu")
local saved, attempts = run.savedShift, run.attempts
local record, revision = vault:pack(), vault.revision
assert(saved and attempts == 2)
run.best[1] = 64
step("vault")
for id = 0, Vault.count do
	step("slot:"..id, "rotate")
	if id > 0 and vault.marks[id] == 0 then
		step("equip")
		assert(vault.open and vault.selected == 5)
	end
	step("watch", "primary")
	local item = run.trial
	assert(item and run.mode == "play" and not vault.open and not run.level.offers)
	assert(item.id == id and item.grade == (if id == 0 then 0 elseif id == 24 then 3 elseif id == 5 then 2 else 1))
	assert(run.sim.shotsFired == 0 and run.sim.ammo == item.capacity)
	run:applyItem()
	step("primary")
	assert(run.sim.shotsFired == 1 and run.sim.item == item)
	step("retry")
	assert(run.sim.item == item and run.sim.ammo == item.capacity and run.attempts == 2)
	step(if id%2==0 then "menu" else "vault", "primary")
	assert(run.mode == "title" and not run.trial and vault.open and vault.cursor == id)
	assert(run.savedShift == saved and run.attempts == attempts and run.level.item.id == 5)
	assert(not run.practice[1].item and run.level.offers and vault:pack() == record)
end

-- Finish a real room, play it back and return to the same locked slot.
step("slot:13", "trial")
for i = 0,20 do
	if i > 0 then step("retry") end
	for frame = 1, 1500 do
		local x,z,yaw,actions,held = pilot(run,frame,60,i*.2)
		local a,b = math.sin(yaw), math.cos(yaw)
		run:step(1/60,1/60,x*b+z*a,-x*a+z*b,yaw-run.yaw,0,false,actions,false,held)
		if run.mode ~= "play" then break end
	end
	if run.mode == "clear" then break end
end
assert(run.mode == "clear" and run.sim.shotsFired > 0 and not run.sim.paid)
for _=1,30 do step() end
assert(run.mode == "replay")
step("skip")
assert(run.mode == "results")
step("start")
assert(run.mode == "title" and vault.open and vault.cursor == 13 and not run.trial)
assert(run.best[1] == 64 and vault:pack() == record and vault.revision == revision)
assert(vault.clears == 0 and not vault.recent and saved == run.savedShift)
step("vault")
step("style")
step("right")
step("vault")
step("trial")
assert(run.level.volley and run.index == 2)
step("menu")
assert(run.classic and run.index == 2 and not run.level.volley)
step("vault")
step("night")
assert(run.shift == saved)
step("vault")
step("trial", "watch")
assert(vault.open and not run.trial)
step("vault")
assert(run.sim.item.id == 5)
print("All 25 trial slots, real clear, retry, playback, Classic and suspended Night Shift remain isolated")
