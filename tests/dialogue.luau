-- Every cue is reachable hands-free after ringing once. Manual advances
-- and leaving a visit never spend an action in the next room.
local Shift=require("../src/shared/NightShift")
local Card=require("../src/shared/Timecard")
local Relief=require("../src/shared/Relief")

local function fresh(i)
	local shift=Shift.load(Shift.revisit(math.ceil(math.min(i,16)/2)))
	if i==17 then shift.number,shift.clears=41,40
	elseif i%2==0 then shift.number+=3 end
	local s=Relief.enter(shift)
	assert(s.page==1 and not s.bell and s.turn==0 and s.caption==s.lines[1])
	assert(not s:step(.05,0,0,0,0,{"bell"}))
	assert(not s.read and s.calls==0)
	assert(not s:step(.05,0,0,0,0,{"start"}))
	assert(s.read and s.signal==1 and not s.bell)
	assert(not s:step(s.response,0,0,0,0,{}))
	assert(s.page==2 and s.bell=="BELL" and s.caption==s.lines[2])
	assert(not s:step(.05,0,0,0,0,{"bell","bell"}))
	assert(s.turn==1 and s.calls==1)
	return s,shift
end
local lines,heard,unique=0,{},{}
for i=1,17 do
	local s,shift=fresh(i)
	local order={}
	local duration=0
	for j,part in s.exchange do
		lines+=1
		local role,caption=table.unpack(part)
		assert(s.caption==caption and s.turn==j)
		assert(not unique[caption] and utf8.len(caption)<=66)
		unique[caption]=true
		assert(s.talkFor>0 and s.nextAt>s.cueAt+s.talkFor)
		if type(role)=="number" then
			assert(s.kind~="arrival" and s.voice=="wire" and s.speaker==Card.file(role).name)
			heard[role]=true
		elseif role=="clerk" then
			assert(s.voice=="clerk" and s.speaker==s.file.name)
		else
			assert(role=="copy" and s.voice=="copy" and s.kind=="arrival")
			assert(s.speaker=="COPY "..s.file.desk)
		end
		duration=s.nextAt-s.bellAt
		order[j]=duration
		local a,b,c=s.caption,s.cue,s.time
		assert(not s:step(0,0,0,0,0,{"bell","primary"}))
		assert(s.caption==a and s.cue==b and s.time==c and Relief.enter(shift)==s)
		-- One press on the boundary advances exactly one line.
		s:step(s.nextAt-s.time+.00001,0,0,0,0,{"bell"})
		assert(s.cue==b+1)
	end
	assert(s.turn==0 and s.caption==s.lines[2] and s.talkFor==0 and s.bell=="BELL")
	assert((s.hiredAt~=nil)==(i==1))
	local hired=s.hiredAt
	for _=1,#s.exchange+1 do s:step(.04,0,0,0,0,{"bell"}) end
	assert(s.calls==2 and s.turn==0 and s.hiredAt==hired)
	assert(s:step(.02,0,0,0,0,{"bell","primary"}))
	assert(s.calls==2 and s.signal==1)
	for _,hz in {5,20,30,60,144,240} do
		local visit=fresh(i)
		local turn=1
		for _=1,math.ceil((duration+.3)*hz) do
			assert(not visit:step(1/hz,0,0,0,0,{}))
			if visit.turn~=turn then
				assert(math.abs(visit.cueAt-visit.bellAt-order[turn])<.000001)
				assert(visit.turn==turn+1 or (turn==#visit.exchange and visit.turn==0))
				turn=visit.turn
			end
		end
		assert(turn==0 and visit.calls==1 and not visit.nextAt and visit.signal==1)
		assert(visit.caption==visit.lines[2] and visit:step(.01,0,0,0,0,{"retry"}))
	end
end
assert(lines==52 and heard[1] and heard[7])
print("Staff line | 17 exchanges, 52 turns, copy and colleague identities, 5–240 Hz timing, pause, repeat and interrupts")
