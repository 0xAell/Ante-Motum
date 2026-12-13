local Card = require("../src/shared/Timecard")
local Combat = require("../src/shared/Combat")
local Shift = require("../src/shared/NightShift")
local Levels = require("../src/shared/Levels")
local S = require("./support/Scenario")
local Navigation = require("../src/shared/Navigation")

-- Walk each link of the collision graph to each threshold. A destructible
-- pane is passable on foot. Even a low counter must be walked around.
local function walk(sim,door)
	local p = sim.level.spawn
	for _=1,#sim.nodes+1 do
		local x,z=sim:waypoint(p,door)
		assert(x~=p.x or z~=p.z,sim.level.title.." has no walking route")
		assert(Navigation.clearPath(sim.level,p.x,p.z,x,z))
		if x==door.x and z==door.z then return end
		p={x=x,z=z}
	end
	error(sim.level.title.." walking route looped")
end

-- The last hit of a floor still counts, and a retry restores both the
-- objective and the previous Fold balance. Neither shot needs movement.
for _, hz in {30,60,144,240} do
	local level = S.level()
	level.volley,level.night = true,1
	level.job = Card.job(1,Shift.new(8).ticket)
	level.seal = {x=28, y=2.15, z=-21}
	level.waves = {{{x=0,z=-7},{x=0,z=-14}}}
	local sim = Combat.new(level)
	for i=1,2 do
		assert(sim:act("primary",{x=0,y=-.65/(i*7),z=-1}))
		S.run(sim,.32,{x=0,z=0,flow=true},hz)
		assert(sim.kills==i and Card.count(level.job,sim)==i)
		assert(sim.sealed==(i==2) and sim.folds==i and sim.feet==0)
		assert(S.has(sim:drainEvents(),"seal")==(i==2))
	end
	assert(sim.phase=="exit" and sim.x==0 and sim.z==0)
	S.run(sim,.4,{x=0,z=0,flow=true},hz)
	assert(sim.folds==2 and not S.has(sim:drainEvents(),"seal"))
	sim:reset()
	assert(not sim.sealed and sim.folds==1 and Card.count(level.job,sim)==0)
end

-- The published route is playable from the keypad with a fresh score.
do
	local shift=assert(Shift.load("0001522509"))
	shift:resetRoom()
	for floor,name in {"Payroll","Atrium","Shuttle","Boardroom","Copy Room"} do
		local level=shift:build(Levels)
		assert(level.case.name=="MARA VALE" and level.title==name and level.floor==floor)
		shift:bank({level=level,exitChoice=if floor%2==1 then 1 else 2,sealed=floor==1 or floor==2 or floor==4})
		if floor==5 then
			assert(shift.chapterSeals==3 and shift.options[3]==5)
			shift.choice=3
		end
		shift:advance()
	end
	local nextFile=shift:build(Levels)
	assert(nextFile.case.name=="IVO CHEN" and Combat.new(nextFile).overprint)
end

-- Preview and destination must agree across both door colours, including
-- the chapter boundary where the next seed is shortened for the keypad.
local stats,files,rooms={},{},{}
for seed=0,15 do
	local shift=Shift.new(seed*219)
	shift:resetRoom()
	local promised
	for chapter=1,9 do
		local file=Card.file(chapter)
		files[file.name]=true
		local punches=if seed%2==0 then 3 else 2
		for floor=1,Shift.chapter do
			local level=shift:build(Levels)
			rooms[level.title]=true
			assert(level.floor==floor and level.case==file and #level.notice<=27)
			assert(level.overtime==(chapter>Card.size))
			if level.overtime then
				assert(level.notice:find(if floor==Card.length then file.pass.title else "OVERTIME",1,true))
			else
				assert(level.notice==(file.notes[floor] or "CLOCK OUT   /   "..file.name))
			end
			if promised then assert(level.job==promised) end
			if floor==3 then assert(level.cantor and level.job.stat=="chord") end
			local job=level.job
			stats[job.stat]=true
			local sim=Combat.new(level)
			for _,gate in level.gates do walk(sim,gate) end
			assert(Card.count(job,sim)==0)
			if job.stat=="streak" then sim.precision.best=job.target else sim[job.stat]=job.target end
			local count=0
			local function emit(_,event,x,_,z,data)
				assert(event=="seal" and data.stamped and x==level.seal.x and z==level.seal.z)
				count+=1
			end
			local folds=sim.folds
			Card.stamp(sim,emit)
			Card.stamp(sim,emit)
			assert(count==1 and sim.folds==folds+1)
			local side=1+(seed+chapter+floor)%2
			promised=level.gates[side].job
			local result={level=level,exitChoice=side,sealed=floor<=punches,weapon="pulse",gateShot={power=true}}
			shift:bank(result)
			shift:bank(result)
			assert(shift.chapterSeals==math.min(floor,punches))
			if floor<Shift.chapter then
				shift:advance()
				if shift.plate==6 then assert(Combat.new(shift:build(Levels)).charge==3) end
			end
		end
		assert(#shift.options==punches)
		for i,id in shift.options do
			shift.choice=i
			local restored=assert(Shift.load(shift:nextCode()))
			assert(restored.plate==id and restored.score==0 and restored.chapterSeals==0)
			local stage=restored:build(Levels)
			assert(stage.job==promised and stage.case==Card.file(chapter+1))
			if i==3 then
				assert(id==Card.benefit(chapter+1))
				local sim=Combat.new(stage)
				if id==5 then assert(sim.overprint)
				elseif id==6 then assert(sim.charge==2)
				else assert(id==7 and sim.corona) end
			else assert(id>=1 and id<=4) end
		end
		shift:advance()
		assert(shift.chapterSeals==0 and shift.seals==chapter*punches)
	end
end
local function count(t)
	local n=0
	for _ in t do n+=1 end
	return n
end
assert(count(stats)==8 and count(files)==8 and count(rooms)==8)
print("Office of Hours | 720 route previews, 1440 walking routes, eight files and tasks, all rare benefits and final-shot stamps at 30–240 Hz")
