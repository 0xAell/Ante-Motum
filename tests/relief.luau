local Relief=require("../src/shared/Relief")
local Card=require("../src/shared/Timecard")
local Shift=require("../src/shared/NightShift")
local Combat=require("../src/shared/Combat")
local Director=require("../src/shared/Director")
local Levels=require("../src/shared/Levels")
local Replay=require("../src/shared/Replay")
local Vault=require("../src/shared/Vault")

local function line(run,dt,actions,x,z)
	return run:step(dt,dt,x or 0,z or 0,0,0,false,actions or {},false,false)
end
local function command(run,name)
	line(run,1/60,{name})
end
local function load(id)
	local run=Director.new(Levels,Combat,Replay,Shift,845)
	run:attachVault(Vault.new(run.seed))
	command(run,"watch")
	for d in Shift.revisit(id):gmatch(".") do command(run,d) end
	command(run,"load")
	assert(run.mode=="concourse")
	return run
end
local variants={}
for id=1,Card.size do
	local run=load(id)
	local case=run.shift.concourse
	assert(case.kind=="arrival" and case.file==Card.file(id) and not case.read)
	assert(not variants[case.title])
	variants[case.title]=true
	local seed,score,sim=run.shift.code,run.shift.score,run.sim
	local sig=run.vault:pack()
	for _=1,91 do line(run,.1) end
	assert(run.sim==sim and sim.worldTime==0 and run.tape.tail==0)
	assert(run.history.index==0 and not run.retake and run.vault:pack()==sig)
	assert(not run.vault.open)
	command(run,"primary")
	assert(case.signal==1 and case.read and case.elapsed==0 and sim.shotsFired==0)
	line(run,.1)
	command(run,"menu")
	assert(run.mode=="title" and run.savedShift.concourse==case)
	command(run,"night")
	assert(run.mode=="concourse" and run.shift.concourse==case and case.elapsed==.1)
	command(run,"start")
	assert(run.mode=="play" and run.sim.worldTime==0 and run.sim.shotsFired==0 and run.tape.tail==1)
	assert(not run.shift.concourse and run.shift.score==score and run.shift.code==seed)
	command(run,"retry")
	assert(run.mode=="play" and run.sim.worldTime==0)
	command(run,"menu")
	command(run,"night")
	assert(run.mode=="play" and run.vault:pack()==sig)
	for _,platform in {false,true} do
		for _,hz in {5,20,30,60,144,240} do
			local shift=Shift.load(Shift.revisit(id))
			if platform then shift.number+=3 end
			local visit=Relief.enter(shift)
			assert(visit.platform==platform)
			for _,msg in visit.lines do assert(utf8.len(msg)<=84,msg) end
			for _=1,3*hz do
				assert(not visit:step(1/hz,1,-1,0,0,{}))
			end
			assert(visit.read and visit.signal==1 and visit.z>=-5.95 and visit.x<=5.7)
			local x,t=visit.x,visit.time
			assert(not visit:step(0,1,1,3,3,{}))
			assert(visit.x==x and visit.time==t and visit.yaw==0)
			local fresh=if platform then Shift.load(Shift.revisit(id)) else Shift.new(307)
			if platform then fresh.number+=3 end
			local walk=Relief.enter(fresh)
			for i=1,5*hz do
				if walk:step(1/hz,0,-1,0,0,{}) then
					assert(i/hz>=2.9 and i/hz<=3.4)
					break
				end
			end
			assert(walk.signal==1 and walk.z<=-7.84 and walk.elapsed>.6)
		end
	end
end

-- The ninth code alone never grants the ending. It is the crossing
-- out of Ada's own fifth room that earns the empty platform.
local run=load(8)
local function transition()
	local s=run.sim
	s.enemies,s.shots={},{}
	s.phase,s.exitTime,s.exitChoice="won",s.worldTime,1
	line(run,1/60)
	if run.mode=="turn" then
		line(run,.25)
	else
		assert(run.mode=="clear")
		line(run,.5)
		if run.mode=="replay" then command(run,"primary") end
		assert(run.mode=="results")
		command(run,"start")
	end
end
for i=1,5 do
	if i==1 or i==4 then
		assert(run.mode=="concourse")
		command(run,"retry")
	end
	assert(run.mode=="play" and run.level.floor==i and run.level.case.id==8)
	transition()
end
assert(run.mode=="concourse" and run.shift.concourse.final and run.shift.clears==5)
assert(Relief.enter(Shift.load(run.shift.code))==nil)
command(run,"primary")
command(run,"primary")
assert(run.mode=="play" and run.level.case.id==1 and run.shift.number==41)
for i=42,150 do assert(not Relief.stop(i,i-1)) end
print("Relief | 16 visits at six tick rates, silent tape, fresh press, menu resume, earned departure and overtime")
