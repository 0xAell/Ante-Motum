-- Drive multiple chapters via the same inputs as a player. Optional endurance:
-- luau tests/shift.luau -a endurance
-- luau tests/shift.luau -a paired
-- luau tests/shift.luau -a duet
-- luau tests/shift.luau -a gates   (same route and loadout, shoot visible gates)
local Gate = require("../src/shared/Gate")
local Combat = require("../src/shared/Combat")
local Levels = require("../src/shared/Levels")
local Night = require("../src/shared/NightShift")
local Director = require("../src/shared/Director")
local Replay = require("../src/shared/Replay")
local pilot = require("./support/Pilot")
local Vault = require("../src/shared/Vault")

local marathon = ... == "endurance"
local paired = ... == "paired"
local gates = ... == "gates"
local duet = ... == "duet" or gates
local exits, sends, bonuses = 0,0,0
local switches, combos = 0,0
local heavy,bursts,refills = 0,0,0
local hz = 60
local run = Director.new(Levels, Combat, Replay, Night, 845)
local vault = Vault.new(845)
run:attachVault(vault)
local function input(dt, x, z, yaw, actions, held, height)
	assert(not table.find(actions,"jump"),"Night Shift should clear on foot")
	local a, b = math.sin(yaw), math.cos(yaw)
	-- Center hits with either frame. Leave the existing level
	-- route untouched when testing primary-only endurance.
	local pitch = height or 0
	if (paired or duet) and held then
		local range = math.huge
		local sim = run.sim
		for _, e in sim.enemies do
			range = math.min(range,math.sqrt((e.x-sim.x)^2+(e.z-sim.z)^2))
		end
		-- Exercise both a plain break and a center break on armored runs.
		pitch = if sim.shotsFired%7==0 then 0 else math.atan2(-.55,math.max(2,range))
	end
	local _, events = run:step(dt, dt, x*b + z*a, -x*a + z*b, yaw-run.yaw, run.pitch-pitch, false, actions, false, held)
	for _, e in events do
		if e.kind=="fire" and e.gun=="noon" then heavy+=1 end
		if e.kind=="solar" then refills+=1 end
		assert(e.kind ~= "throw" and e.kind ~= "punch" and e.kind ~= "grab")
	end
end
local function tryDoor(door)
	local s=run.sim
	if s.gateShot then
		input(1/hz,0,0,run.yaw,{},false,run.pitch)
		return true
	end
	if s.phase~="exit" then return false end
	local g=s.level.gates[door]
	local x,y,z=g.x-s.x,Gate.height-s.eye,g.z-s.z
	local r=math.sqrt(x*x+y*y+z*z)
	if r==0 or Gate.aim(s,{x=x/r,y=y/r,z=z/r})~=door then return false end
	input(1/hz,0,0,math.atan2(x,-z),{"primary"},false,math.atan2(y,math.sqrt(x*x+z*z)))
	assert(s.gateShot and s.gateShot.door==door)
	return true
end
local function tap(k)
	input(0, 0, 0, 0, {k})
end
tap("night")
local function passDesk()
	if run.mode=="concourse" then
		assert(run.level.floor==1 or run.level.floor==4)
		input(1/60,0,0,0,{"retry"})
	end
end
passDesk()
local doors = {2, 1, 2, 1, 1, 2, 1, 2, 2, 1, 2, 1, 2, 1, 1, 1}
local total, kills, attempts, pages = 0, 0, 0, 0
local shots, direct, shells, clashes, armed, enemies = 0, 0, 0, 0, 0, 0
local rules, visited = {}, {}
local shift = run.shift
while pages < (if paired or duet then 100 else #doors) or (marathon and total < 3660) do
	local page = pages + 1
	local door = doors[pages % #doors + 1]
	assert(shift.number == page and run.mode == "play" and not visited[run.index])
	visited[run.index] = true
	rules[shift.ticket.rule] = true
	assert(run.level.gates[1].index ~= run.level.gates[2].index)
	assert(run.sim.item.id==0 and run.sim.partner.item.id==2)
	local success, bank, ticket = false, shift.score, shift.ticket
	for i = 0, 31 do
		local curve = i * 0.2
		if i > 0 then tap("retry") end
		assert(shift.score == bank and not shift.done and shift.points == 0 and shift.ticket == ticket)
		assert(run.level.volley and run.sim.weapon == "pulse" and run.sim.ammo == run.sim.capacity)
		attempts += 1
		if paired then tap("noon") end
		for frame = 1, 30 * hz do
			local s=run.sim
			if duet and s.partner and s.phase=="play" and s.draw==0 and s.leadFrame==s.item.frame
				and s.worldTime<s.leadUntil and s.leadPass==s.switches and s.partner.ammo>0 then
				tap("switch")
			end
			if paired and run.sim.phase=="play" and run.sim.solar==3 and run.sim.weapon~="noon" and run.sim.draw==0 then
				tap("noon")
			end
			if not gates or not tryDoor(door) then input(1/hz, pilot(run, frame, hz, curve, door)) end
			if paired then assert(run.sim.solar>=0 and run.sim.solar<=3) end
			if run.mode ~= "play" then break end
		end
		if run.mode ~= "turn" and run.mode ~= "clear" then continue end
		success = true
		assert(run.sim.exitChoice == door, string.format(
			"%s %d wanted %d took %d at %.1f %.1f, delta %.3f", run.level.title,
			page, door, run.sim.exitChoice, run.sim.x, run.sim.z, run.sim.worldTime - run.sim.exitTime))
		assert(shift.score == bank + shift.points and shift.score > bank)
		local room, nextIndex = run.sim, run.level.gates[door].index
		exits+=room.worldTime-room.exitTime
		if room.gateShot then
			sends+=1
			if room.gateShot.power then bonuses+=1 end
		end
		if duet then
			assert(room.partner and room.duets<=room.switches)
			switches+=room.switches
			combos+=room.duets
			if room.duets>0 then assert(vault.recent[2].duets==room.duets and vault.recent[2].gain>=2) end
		end
		local earned = room.level.offers.doors[door]
		assert(room.paid and vault.clears == page and vault.recent[1].id==earned.id and vault.recent[1].gain==earned.grade)
		assert(door ~= 2 or earned.grade >= 2)
		assert(page % 5 ~= 0 or (room.level.curator and earned.grade == 3))
		bursts += room.sunKills
		kills += room.kills
		shots += room.shotsFired
		direct += room.direct
		shells += room.shells
		clashes += room.clashes
		for _, wave in run.level.waves do
			for _, e in wave do
				if e.gun ~= "fists" then armed += 1 end
				enemies += 1
			end
		end
		total += room.worldTime
		local score = shift.score
		tap("retry")
		assert(shift.done and shift.score == score and run.sim == room)
		if page % 5 == 0 then
			assert(run.mode == "clear" and #run.level.waves == 4)
			input(0.5, 0, 0, 0, {})
			assert(run.mode == "replay")
			assert(run.feature and run.feature.finish-run.feature.start<=2.4 and not run.slow)
			tap("primary")
			assert(run.mode == "results")
			if page==5 then
				tap("watch")
				assert(run.mode=="replay" and not run.feature and run.tape.startTime==0)
				tap("primary")
				assert(run.mode=="results" and shift.score==score and vault.clears==page)
			end
			local code = shift:nextCode()
			tap("right")
			assert(shift:nextCode() ~= code)
			if page <= 15 or page % 10 == 0 then tap("left") end
			local saved = Night.load(shift:nextCode())
			tap("primary")
			assert(saved and saved.ticket.seed == shift.ticket.seed and saved.plate == shift.plate)
			assert(saved.number == shift.number and saved.score == 0 and saved.code == shift.code)
			local clone = saved:build(Levels)
			assert(clone.title == run.level.title and clone.contract == run.level.contract)
			assert(clone.seal.x == run.level.seal.x and clone.gates[1].seed == run.level.gates[1].seed)
			table.clear(visited)
		else
			assert(run.mode == "turn")
			input(0.25, 0, 0, 0, {})
		end
		passDesk()
		assert(run.index == nextIndex and run.mode == "play" and run.sim ~= room and vault.clears == page)
		assert(run.sim.charge==(if room.gateShot and room.gateShot.power then 1 else 0))
		assert(run.level.risk == (door == 2) and shift.score == score and shift.clears == page)
		break
	end
	assert(success, string.format("No clear on page %d (%s %s) at %.1f, %.1f",
		page, run.level.title, run.level.contract, run.sim.x, run.sim.z))
	pages += 1
	if marathon and pages % 50 == 0 then print("Clears", pages, "world seconds", total) end
end
if paired then
	assert(heavy>=pages*2 and bursts>0 and refills>0)
	print("Noon shots and charges across all attempts",heavy,refills,"Sunburst finishes on clears",bursts)
end
if duet then
	assert(vault.marks[0]>=Vault.solar and vault.marks[2]>=Vault.solar)
	assert(combos>0 and switches>pages)
	if gates then assert(sends>=75 and bonuses>=55) end
	print(string.format("%d gate shots | %d opening Power | %.2f seconds after clear (%.1f%%)",
		sends,bonuses,exits,100*exits/total))
	print("Origin and Meridian on clears",switches,"switches",combos,"Duets")
end
for _, rule in {"relay", "glass", "rush", "swift", "dry", "split"} do assert(rules[rule]) end
assert(armed > enemies * .8 and direct >= kills * .8 and shells > 0 and shots > kills and clashes > 0,
	string.format("%d/%d armed, %d/%d direct, %d shells, %d shots, %d clashes",armed,enemies,direct,kills,shells,shots,clashes))
print(string.format("%d shots | %d direct clears | %d shell breaks | %d interceptions | %d/%d ranged figures",
	shots, direct, shells, clashes, armed, enemies))
print(string.format("Night Shift | %d rooms | %d attempts | %d figures | %.2f cleared world seconds | %d points",
	pages, attempts, kills, total, shift.score))
