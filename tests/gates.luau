local Gate=require("../src/shared/Gate")
local Combat=require("../src/shared/Combat")
local Director=require("../src/shared/Director")
local Replay=require("../src/shared/Replay")
local Night=require("../src/shared/NightShift")
local Levels=require("../src/shared/Levels")
local Vault=require("../src/shared/Vault")
local Scenario=require("./support/Scenario")
local still={x=0,z=0}

local function setup()
	local level=Scenario.level()
	level.exit={x=0,z=-32}
	level.volley=true
	level.panes={{x=0,z=-12,w=4,d=.08,h=5},{x=0,z=-38,w=4,d=.08,h=5}}
	local s=Combat.new(level)
	s:drainEvents()
	return s
end
local function toward(s,g,dx:number?,dy:number?)
	local x,y,z=g.x-s.x+(dx or 0),Gate.height-s.eye+(dy or 0),g.z-s.z
	local length=math.sqrt(x*x+y*y+z*z)
	return {x=x/length,y=y/length,z=z/length}
end

do
	local s=setup()
	local g=s.level.exit
	local dir=toward(s,g)
	assert(not s:sendGate({x=0,y=0,z=0}))
	assert(not s:sendGate({x=0,y=0,z=1}))
	local _,core=Gate.aim(s,toward(s,g,.19,-.16))
	assert(core)
	local rim,bonus=Gate.aim(s,toward(s,g,-.18,.18))
	assert(rim==1 and bonus==false)
	assert(Gate.aim(s,toward(s,g,-.58,.5))==1)
	assert(not Gate.aim(s,toward(s,g,.6,.5)))
	-- The middle is behind a narrow pillar. Only the outer edge is visible.
	s.level.walls={{x=0,z=-16,w=.4,h=8,d=.5}}
	assert(not s:sendGate(dir) and Gate.aim(s,toward(s,g,.94,0))==1)
	s.level.walls={}
	s.shots[1]={hostile=true}
	assert(not s:sendGate(dir))
	s.shots={}
	local note={x=0,y=(s.eye+Gate.height)/2,z=-16,ox=0,oy=4,oz=-16,birth=-1}
	s.chimes[1]=note
	assert(not s:sendGate(dir),"a chime in front of a gate must still be playable")
	s.chimes={}
	s.level.volley=false
	assert(not s:sendGate(dir))
	s.level.volley=true
	s.phase="play"
	assert(not s:sendGate(dir))
	s.phase="exit"
	s.ammo=0
	assert(not s:sendGate(dir))
	s.ammo=2
	s.recovery=.04
	assert(not s:sendGate(dir))
	s.recovery=0
	s.draw=.1
	assert(not s:sendGate(dir))
	s.draw=0
	s.winding=.4
	assert(not s:sendGate(dir))
	s.winding=0
	s.marks={}
	assert(not s:sendGate(dir))
	s.marks=nil
	s:advance(.2,still,dir,dir)
	assert(not s.gateShot and not s.exitChoice)
	assert(s:sendGate(dir))
	assert(not s:sendGate(dir) and not s:act("switch"))
	Scenario.run(s,.05,still)
	assert(s.panes[1] and s.panes[2])
	Scenario.run(s,.15,still)
	assert(not s.panes[1] and s.panes[2] and s.phase=="exit")
	assert(s:act("retry") and not s.gateShot and s.panes[1] and s.phase=="exit")
end

-- Firing at the diamond never spends the last cell or changes the
-- precision chain. Check both glass and contact ordering on coarse frames.
local cases=0
for _,fps in {20,30,60,120,144,240} do
	for _,weapon in {"pulse","bank","prism","noon"} do
		local s=setup()
		s.weapon=weapon
		s.ammo,s.solar,s.zoom,s.aiming=1,1,1,true
		s.overprint,s.corona=true,true
		local dir=toward(s,s.level.exit)
		assert(s:sendGate(dir))
		local shot=s.gateShot
		assert(shot.center and not shot.power)
		Scenario.run(s,.85,still,fps)
		assert(s.phase=="won" and s.exitChoice==1 and s.zoom==0)
		assert(s.overprint and s.corona and s.ammo==1 and s.solar==1)
		assert(s.shotsFired==0 and s.precision.first==1)
		local actual={}
		for _,e in s:drainEvents() do
			if e.kind=="dispatch" or e.kind=="glass" or e.kind=="unlock" or e.kind=="won" then
				table.insert(actual,e.kind)
			end
		end
		assert(table.concat(actual,",")=="dispatch,glass,unlock,won")
		local elapsed=s.worldTime-shot.time
		assert(elapsed>=shot.duration+Gate.returnTime-1e-7 and elapsed<shot.duration+Gate.returnTime+1/120)
		cases+=1
	end
end

-- Drive the actual press path. Clear and resume five rooms, including
-- a risk door, an outer hit and the chapter boundary. Simulate the
-- empty floor here. The packed input test clears the fight itself.
local run=Director.new(Levels,Combat,Replay,Night,845)
local vault=Vault.new(845)
run:attachVault(vault)
local function press(action:string?,dt:number?,held:boolean?)
	return run:step(dt or 0,dt or 0,0,0,0,0,false,if action then {action} else {},false,held)
end
press("night")
assert(run.mode=="concourse")
press("retry",1/60)
for floor=1,5 do
	local s=run.sim
	assert(s.charge==(if floor==2 or floor==4 or floor==5 then 1 else 0))
	local index=if floor%2==0 then 2 else 1
	local gate=s.level.gates[index]
	s.phase,s.exitTime,s.enemies="exit",s.worldTime,{}
	s.x,s.z=gate.x,gate.z+3.1
	local aim=toward(s,gate,if floor==2 then .79 else 0)
	run.yaw,run.pitch=math.atan2(aim.x,-aim.z),math.asin(aim.y)
	local before,number=vault.clears,run.shift.clears
	press(nil,.18,true)
	assert(run.mode=="play" and not s.gateShot and s.phase=="exit")
	press("primary",.02,true)
	local shot=s.gateShot
	assert(shot and shot.door==index and not s.paid)
	assert(shot.power==(floor~=2 and floor~=5))
	press("primary",.18,true)
	assert(run.mode=="play" and not s.paid)
	press(nil,.18,true)
	assert(s.gateShot==shot and s.paid and s.exitChoice==index)
	local receipt=vault.recent[1]
	assert(receipt.id==s.level.offers.doors[index].id and receipt.gain==s.level.offers.doors[index].grade)
	local score=run.shift.score
	press("retry")
	assert(run.sim==s and run.shift.score==score and vault.clears==before+1 and run.shift.clears==number+1)
	if floor==5 then
		assert(run.mode=="clear")
		press(nil,.2)
		press(nil,.2)
		press(nil,.03)
		assert(run.mode=="replay")
		local seen=false
		for _=1,200 do
			local f=press(nil,1/60)
			if f.gateShot==shot and f.phase=="exit" then seen=true end
			if run.mode=="results" then break end
		end
		assert(seen and run.mode=="results" and vault.clears==before+1)
		press("start")
	else
		assert(run.mode=="turn")
		press(nil,.28)
	end
	if run.mode=="concourse" then press("retry",1/60) end
	assert(run.mode=="play" and run.level.title==gate.title and not run.sim.gateShot)
	local earned=run.sim.charge
	press("retry")
	assert(run.sim.charge==earned and not run.sim.gateShot)
	press("menu")
	press("night")
	assert(run.sim.charge==earned and run.shift.clears==number+1)
end
assert(run.shift.number==6 and run.sim.charge==0)
print("Gate |",cases,"timed exits, fresh press, cover, chimes, glass, rewards, resume, final replay and next chapter verified")
