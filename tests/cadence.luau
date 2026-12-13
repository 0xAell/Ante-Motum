-- Hit pauses are fractional lengths of real time. A held Pulse and a
-- sight lift keep the same beat while all room actors wait.
local Combat = require("../src/shared/Combat")
local Vault = require("../src/shared/Vault")
local S = require("./support/Scenario")
local ahead = {x=0, y=0, z=-1}
local flow = {x=0,z=0,flow=true}

local function lane(id)
	local level = S.level()
	level.volley, level.item = true, Vault.item(id or 13,1)
	level.waves = {{{x=-32,z=31,gun="pistol"}}}
	return Combat.new(level)
end

local holds = {{.096,.022},{.237,.047},{.377,.030},{.485,.065},{.666,.04},{.896,.022}}
local function moving(a,b)
	local t = b-a
	for _,pause in holds do
		t -= math.max(0, math.min(b,pause[1]+pause[2])-math.max(a,pause[1]))
	end
	return math.max(0,t)
end
for _,hz in {5,20,30,60,120,144,240} do
	for _,id in {0,1,2,3,4,13} do
		local paused, regular = lane(id), lane(id)
		for _,sim in {paused,regular} do
			assert(sim:act("primary",ahead))
			sim.aiming = true
		end
		for i=1,hz do
			local frame = 1/hz
			local delta = moving((i-1)/hz, i/hz)
			paused:advance(delta,flow,nil,ahead,frame)
			regular:advance(frame,flow,nil,ahead)
			assert(paused.shotsFired == regular.shotsFired and paused.ammo == regular.ammo)
			S.close(paused.recovery,regular.recovery)
			S.close(paused.refill,regular.refill)
			S.close(paused.zoom,regular.zoom)
			S.close(paused.worldTime,math.floor(moving(0,i/hz)*120+1e-6)/120)
		end
		if id == 13 then assert(paused.shotsFired==16) end
	end
end

-- A buffered tap becomes a real (still motionless) flight on the first
-- legal tick. A screen pause advances neither clock and cannot repeat it.
local test=lane()
assert(test:act("primary",ahead))
test:advance(.05,flow)
test.aiming=true
local before=test.worldTime
local pending=test:advance(0,flow,ahead,nil,.045)
assert(not pending and test.shotsFired==2 and test.zoom>0)
local nearest=math.huge
for _,shot in test.shots do nearest=math.min(nearest,math.abs(shot.z)) end
assert(nearest==0 and test.worldTime==before)
local recovery,aim=test.recovery,test.zoom
for _=1,20 do test:advance(0,flow,nil,ahead,0) end
assert(test.recovery==recovery and test.zoom==aim and test.shotsFired==2)
test:advance(.1,flow)
assert(test.shotsFired==2 and test.worldTime>before)
test:reset()
assert(test.accumulator==0 and test.handRemainder==0)

print("Hits hold the room without delaying focus, reloads, queued taps or sustained fire at 5–240 Hz")
