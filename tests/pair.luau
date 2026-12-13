local sample=require("./support/Frames")
-- Exercise an actual second grip, its saved opening order and timing.
local Combat=require("../src/shared/Combat")
local Vault=require("../src/shared/Vault")
local Replay=require("../src/shared/Replay")
local Night=require("../src/shared/NightShift")
local S=require("./support/Scenario")

local still,flow={x=0,z=0},{x=0,z=0,flow=true}
local left,right={x=-4,y=-.65,z=-8},{x=4,y=-.65,z=-8}
local high={x=0,y=1,z=-1}
local function arena(a,b)
	local m=S.level()
	m.volley=true
	m.item=sample(a,1)
	if b then m.partner=sample(b,1) end
	m.waves={{{x=-4,z=-8,gun="pistol"},{x=4,z=-8,gun="pistol"},{x=0,z=-36,gun="prism"}}}
	m.offers={doors={{id=0,grade=1}},bonus={grade=1}}
	return Combat.new(m)
end

-- The old roll and the incoming roll have independent recharge clocks.
-- Switching cannot discard recovery or cause a second burst on a held input.
local slots={0,1,2,3,4,25}
local ticks={[0]=26,22,32,25,29,20,27}
for _,i in slots do
	for _,j in slots do
		if i==j then continue end
		local s=arena(i,j)
		local a,b=s.item,s.partner.item
		assert(s:act("prism") and s:act("primary",high))
		local before=s.ammo
		local recovery=s.recovery
		assert(s:act("switch") and s.item==b and s.partner.item==a)
		assert(s.weapon=="pulse" and s.ammo==b.capacity and s.partner.ammo==before)
		assert(s.partner.pattern=="prism" and not s:act("switch") and not s:act("noon"))
		assert(s.draw==1 and s.recovery>=recovery and not s:act("bank"))
		for k=1,8 do
			s:advance(0,still,nil,nil,1/240)
			S.close(s.handDraw,1-k*.5/ticks[b.frame])
		end
		S.run(s,(ticks[b.frame]-5)/120,still,120)
		assert(s.draw>0 and s.exchange.weapon=="prism" and not s:act("primary",high))
		s:advance(1/120,still)
		assert(s.draw==0 and not s.exchange and not s.handDraw and s:act("switch"))
		assert(s.item==a and s.ammo==before and s.weapon=="prism" and s.partner.item==b)
		S.run(s,1,still)
		assert(s.ammo==s.capacity and s.partner.ammo==b.capacity and s.shotsFired==1)
		s:reset()
		assert(s.weapon=="pulse" and s.item==a and s.partner.item==b and s.switches==0)
	end
end

-- Aim during a frozen exchange. A buffered tap follows the last aim.
-- Its frame and firing deadline are independent of render frequency.
for _,hz in {5,20,30,60,90,120,144,240} do
	local s=arena(2,0)
	s.aiming=true
	S.run(s,.4,still,120)
	local before=Combat.magnification(s)
	assert(s:act("switch") and Combat.magnification(s)==before)
	local elapsed=0
	while elapsed<.15-1e-8 do
		local dt=math.min(.15-elapsed,1/hz)
		s:advance(0,still,nil,nil,dt)
		elapsed+=dt
	end
	assert(s.worldTime==0 and s.draw>0 and s.ammo==8)
	local queued=true
	while elapsed<.25-1e-8 do
		local dt=math.min(.25-elapsed,1/hz)
		queued=s:advance(0,still,if queued then right else nil,nil,dt)
		elapsed+=dt
	end
	local shot=S.only(s.shots)
	assert(not queued and shot.dx>0 and shot.frame==0 and s.shotsFired==1)
	assert(s.draw==0 and s.ammo==7 and s.partner.ammo==s.partner.capacity)
	S.close(Combat.magnification(s),1.52)
end

-- Late refunds belong to the gun that released the flight.
do
	local s=arena(6,1)
	s.partner.ammo=3
	s.ammo=2
	assert(s:act("primary",left) and s:act("switch"))
	S.run(s,.3,flow)
	assert(s.kills==1 and s.ammo==3 and s.partner.ammo==3 and s.leadFrame==2)
	assert(s:act("bank") and s:act("noon"))
	S.run(s,.18,still)
	assert(s.weapon=="noon" and s.stowed=="bank")
	local reserve=s.solar
	assert(s:act("switch") and s.exchange.frame==5 and s.partner.pattern=="bank")
	assert(s.solar==reserve and s.weapon=="pulse" and not s.stowed)
end

-- While a Cadence burst is pending, the draw stops the two unreleased
-- pulses but honors the recovery. A vault edit can't manufacture cells.
do
	local s=arena(25,2)
	assert(s:act("primary",high) and s.burst and s:act("switch"))
	S.run(s,.27,still,120)
	assert(not s.burst and s.shotsFired==1 and not s:act("primary",left))
	local old=s.partner.ammo
	local nextItem=s.item
	s:equip(s.partner.item,false,s.item)
	assert(s.ammo==old and s.partner.item==nextItem)
	s:equip(s.item,false,sample(3,1))
	assert(s.partner.ammo==0 and s.partner.refill>0 and s.ammo==old)
	S.run(s,1,still)
	assert(s.partner.ammo==s.partner.capacity)
	s.charge=4
	assert(s:act("compose") and not s:act("switch"))
	assert(s:act("noon") and not s:act("switch"))
	assert(not arena(0,nil):act("switch"))
end

-- The first finish opens a one-room-second window. The sight can turn
-- or pause for planning, but real movement can exhaust that window.
for _,expire in {false,true} do
	local s=arena(0,2)
	local tape=Replay.new()
	local shift=Night.new(12)
	shift:resetRoom()
	local function frame(intent)
		s:advance(1/120,intent)
		local events=s:drainEvents()
		shift:record(events)
		tape:record(s,0,0,1/120,events)
	end
	frame(still)
	assert(s:act("primary",left))
	for _=1,24 do frame(flow) end
	assert(s.kills==1 and s.leadFrame==0 and s.duets==0)
	local deadline=s.leadUntil
	for _,enemy in s.enemies do enemy.stagger=8 end
	for _=1,240 do frame(if expire then flow else still) end
	assert((s.worldTime>deadline)==expire and s:act("switch"))
	for _=1,33 do frame(still) end
	assert(s:act("primary",right))
	for _=1,23 do frame(flow) end
	assert(s.kills==2 and s.duets==(if expire then 0 else 1))
	assert(s.overprint==not expire)
	assert(Vault.bonusGrade(s)==(if expire then 1 else 2))
	if expire then continue end
	assert(shift.last=="DUET" and shift.lastGain==250*shift.multiplier)
	tape:begin()
	assert(tape.feature.duet and tape.feature.marks[1].duet)
	local _,events=tape:sample(tape.duration)
	assert(S.has(events,"duet"))
	local draw
	for _,f in tape.frames do
		if f.exchange then
			draw=f
			break
		end
	end
	assert(draw.exchange.frame==0 and draw.item.frame==2)
	tape:begin()
	local midway=tape:sample(draw.t-tape.frames[tape.head].t+15.5/120)
	assert(midway.paired and midway.exchange.item.frame==0 and midway.item.frame==2)
	S.close(midway.draw,draw.draw-15.5/32)
	local v=Vault.new(42)
	v.marks[2]=10
	s.phase,s.exitChoice="won",1
	local reward=assert(v:bank(s))
	assert(reward[2].id==2 and reward[2].duets==1 and reward[2].grade==2 and not v:bank(s))
	s:reset()
	assert(draw.exchange.frame==0 and s.duets==0 and not s.leadFrame)
end

-- Fire the longer line first, trade while it hangs, then take the
-- near figure. The two precision finishes arrive in reverse order.
do
	local s=arena(0,2)
	assert(s:act("primary",{x=0,y=-.65,z=-36}))
	S.run(s,.17,still)
	assert(s.kills==0 and s:act("switch"))
	S.run(s,.3,still)
	assert(s:act("primary",left))
	S.run(s,.16,flow)
	assert(s.kills==1 and s.leadFrame==2 and s.duets==0)
	S.run(s,.32,flow)
	assert(s.kills==2 and s.duets==1 and s.overprint)
end

print("30 timing fixtures, fixed pair, frozen switches, late returns, Duet, reward and seek timing passed at 5–240 Hz")
