-- Compare the eased clock-out across refresh rates, including a complete
-- pass over both sides of the ramp in a single step.
local Still=require("../src/shared/Still")
local Replay=require("../src/shared/Replay")
local Combat=require("../src/shared/Combat")
local Levels=require("../src/shared/Levels")
local Director=require("../src/shared/Director")

for _,take in {
	{start=.1,impact=.36,finish=1.21},
	{start=11.4,impact=11.56,finish=12.15,clash=true},
	{start=2.7,impact=4.88,finish=5.02},
} do
	local ramp=assert(Still.ramp(take))
	local finish=Still.display(ramp,take.finish)
	assert(finish-take.start<=2.4+1e-7)
	for _,hz in {5,15,30,60,120,144,240} do
		local time,wall=take.start,take.start
		while wall<finish do
			local dt=math.min(1/hz,finish-wall)
			local d=Still.advance(ramp,time,dt)
			assert(d>0 and d<=dt+1e-7)
			time+=d
			wall+=dt
			assert(math.abs(Still.display(ramp,time)-wall)<1e-5)
		end
		assert(math.abs(time-take.finish)<1e-5)
	end
	assert(Still.advance(ramp,take.impact,0)==0)
	assert(math.abs(Still.advance(ramp,take.start,finish-take.start)-(take.finish-take.start))<1e-6)
end
assert(not Still.ramp({start=2,impact=2.1,finish=4.4}))

-- The ring wraps mid-flight. Keep a break exactly on the first retained
-- frame, a long planning pause after the next and two simultaneous marks.
local tape=Replay.new()
local sim=Combat.new(Levels[4])
local function record(n,events)
	sim.worldTime=n/60
	tape:record(sim,0,0,1/60,events)
end
local function hit(n,shot)
	return {kind="kill",time=n/60,shotId=shot,pose={x=1,z=1}}
end
for i=0,2700 do record(i,if i==1 then {hit(i,1)} else {}) end
assert(tape.head==2 and tape.tail==1)
tape:begin()
local before=tape:progress()
local moment=tape:opening(tape.feature)
assert(math.abs(moment-.095)<1e-5 and tape:progress()==before)
local first,events=tape:still(0)
assert(first.worldTime==1/60 and #events==1 and events[1].still and #events[1].debris==1)
local later,quiet=tape:still(moment)
assert(later.worldTime>first.worldTime and #quiet==1 and #quiet[1].debris==1)
local _,after=tape:sample(.02)
assert(#after==0)

tape=Replay.new()
for i=1,90 do
	local e={}
	if i==5 then table.insert(e,hit(i,1))
	elseif i==23 then table.insert(e,hit(i,2))
	elseif i==35 then
		table.insert(e,hit(i,2))
		table.insert(e,hit(i,3))
	end
	record(i,e)
end
tape:begin()
local target=tape.takes[2]
local second=target.marks[2].time
tape:still(second+.01)
local near,mark=tape:nearest()
assert(near==target and mark==second)
local at=tape:opening(near,mark)
assert(math.abs(at-second-.095)<1e-5)
local _,loaded=tape:still(at)
assert(#loaded==1 and #loaded[1].debris==4)
local _,earlier=tape:still(second-.01)
assert(#earlier[1].debris==2)
local _,crossing=tape:sample(.02)
assert(#crossing==2 and crossing[1].kind=="kill" and crossing[2].kind=="kill")
local _,nextFrame=tape:sample(.01)
assert(#nextFrame==0)
local run={feature=near,tape=tape}
Still.select(run,near,mark)
assert(run.paused and run.still.pending==at)
Still.adjust(run,1,-.14)
Still.select(run,near)
assert(run.still.pending==at and run.still.turn==0 and not run.still.anchor)
Still.adjust(run,1,.007)
Still.adjust(run,0,-1/60)
assert(math.abs(run.still.pending-at+1/60)<1e-6 and run.still.turn==1)
Still.adjust(run,0,8)
assert(run.still.pending==near.finish)
Still.adjust(run,0,-8)
assert(run.still.pending==near.start)
Still.resume(run)
assert(not run.paused and run.still.anchor==at)
Still.pause(run)
assert(run.paused and not run.still.pending)
-- Move directly between stills, including wrap and the second contact
-- of a pair. Only the selected pose should arrive on the render step.
local viewer=Director.new(Levels,Combat,Replay)
viewer.tape,viewer.mode=tape,"replay"
tape:still(second+.01)
local function selectShot(action,index,contact)
	local _,cues=viewer:step(1/60,0,0,0,0,0,false,{action})
	local take=tape.takes[index]
	assert(viewer.paused and viewer.feature==take and not tape.selected)
	assert(tape.time==tape:opening(take,contact) and #cues==1 and cues[1].still)
end
selectShot("fold",2,second)
selectShot("fold",2,second)
selectShot("previous",1)
selectShot("previous",3)
selectShot("next",1)
selectShot("next",2)
selectShot("right",3)
selectShot("left",2)
-- A player stopped for a long look. Freeze near the first break even
-- if the usual fragment separation would take us past the next event.
tape=Replay.new()
for i=1,80 do record(math.min(11,i),if i==10 then {hit(i,5)} else {{kind="turn"}}) end
tape:begin()
assert(math.abs(tape:opening(tape.feature)-tape.feature.impact-.28)<1e-6)
print("Still | silent seeks in both directions, wrap, closest impact, frozen turns and clock-out timing at 5-240 Hz")
