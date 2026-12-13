-- Stamping stores geometry, never a target or a hit. The extra round shares
-- the normal sweep through moving figures, glass and solid cover.
local Combat=require("../src/shared/Combat")
local S=require("./support/Scenario")
local Replay=require("../src/shared/Replay")
local ahead,right={x=0,y=0,z=-1},{x=1,y=0,z=0}
local flow,still={x=0,z=0,flow=true},{x=0,z=0}
local function lane(a,b)
	local room=S.level()
	room.carbon=true
	room.waves={{{x=0,z=-a,gun="pistol"},{x=b,z=0,gun="pistol"}}}
	return room
end

for _,hz in {5,20,30,60,144,240} do
	for _,far in {false,true} do
		local s=Combat.new(lane(if far then 13 else 5,if far then 5 else 13))
		s:drainEvents()
		assert(not s:act("fold") and not s:act("fold",{x=0,y=0,z=0}))
		assert(s:act("fold",ahead) and s.ammo==2 and s.weapon=="pistol" and s.shotsFired==0)
		local mark=s.imprint
		assert(table.isfrozen(mark) and mark.reach==50 and s.clock==0)
		local t=Replay.new()
		t:record(s,0,0,1/hz,s:drainEvents())
		assert(s:act("primary",right) and s.ammo==1)
		assert(not s:act("primary",right) and s.shotsFired==1)
		local shots,events=0,s:drainEvents()
		for _,shot in s.shots do
			shots+=1
			assert(if shot.carbon then shot.dz==-1 else shot.dx==1)
		end
		assert(shots==2 and S.has(events,"duplicate") and S.has(events,"fire"))
		t:record(s,0,0,1/hz,events)
		assert(s:act("fold",right) and s.ammo==1 and mark.dz==-1 and s.imprint.dx==1)
		local second=s.imprint
		S.run(s,.6,flow,hz)
		local after=s:drainEvents()
		assert(s.kills==2 and s.ammo==2 and s.copyPairs==1 and S.has(after,"carbonPair"))
		t:record(s,0,0,.6,after)
		assert(t.frames[t.head].imprint==mark and t.frames[t.tail].imprint==second)
		assert(t.frames[t.tail].copyPairs==1)
		s:reset()
		assert(not s.imprint and s.copyPairs==0 and s.issueWave==0 and s.weapon=="fists")
	end
end

do
	local room=lane(13,8)
	room.walls={{x=0,z=-4,w=3,h=5,d=.2}}
	local s=Combat.new(room)
	assert(s:act("fold",ahead))
	S.close(s.imprint.reach,3.9)
	S.run(s,.5,still)
	assert(s.worldTime==0 and s:act("primary",right))
	S.run(s,.35,flow)
	assert(s.kills==1 and s.ammo==1 and s.copyPairs==0)
	assert(s:act("primary",right))
	S.run(s,.35,flow)
	assert(s.ammo==0 and s:act("fold",ahead))
	assert(s.ammo==0)
	s:drainEvents()
	assert(s:act("primary",ahead) and not S.has(s:drainEvents(),"duplicate"))
	assert(s.kills==1 and s.shotsFired==2)
end

do
	local room=lane(9,8)
	room.panes={{x=0,z=-5,h=5,w=4,d=.12}}
	local s=Combat.new(room)
	assert(s:act("fold",ahead))
	s.weapon,s.ammo="prism",2
	s.x=1.2
	assert(s:act("primary",right))
	local copies,count=0,0
	for _,shot in s.shots do
		count+=1
		if shot.carbon then
			copies+=1
			assert(shot.x==0)
		else
			assert(shot.x==s.x)
		end
	end
	S.run(s,.4,flow)
	assert(count==4 and copies==1 and s.copyPairs==1 and S.has(s:drainEvents(),"glass"))
	room.carbon=nil
	local plain=Combat.new(room)
	assert(not plain:act("fold",ahead) and not plain.imprint)
end
print("Carbon | frozen aim, both arrival orders, one refund, wall, glass, dry fire, fan, replay and retry verified")
