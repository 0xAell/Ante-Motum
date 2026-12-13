local Vault = require("../src/shared/Vault")
local Night = require("../src/shared/NightShift")
local Director = require("../src/shared/Director")
local Levels = require("../src/shared/Levels")
local Combat = require("../src/shared/Combat")
local Meter = require("../src/shared/Meter")
local Replay = require("../src/shared/Replay")
do
	local m=Meter.new()
	m:toggle()
	local function second(hz)
		for _=1,hz do m:sample(1/hz,os.clock()) end
	end
	-- Use exact binary fractions so the windows are exactly one second.
	second(32)
	assert(not m.lean and m.summary:find("P95 31.2") and m.summary:find("FULL"))
	second(32)
	assert(m.lean and m.summary:find("LIGHT"))
	for _=1,4 do second(64) end
	assert(m.lean)
	second(64)
	assert(not m.lean)
	m:toggle()
	assert(not m.visible)
end

-- No amount of opening, inspecting, retrying or visiting a replay
-- creates gear. A completed exit can pay out exactly once.
local function win(v, loot, bonus)
	local s = {phase="play", exitChoice=1, sealed=bonus, banks=0, criticals=0,
		level={offers={doors={loot},bonus=Vault.item(24,1)}}}
	assert(not v:bank(s))
	s.phase = "won"
	local drops = v:bank(s)
	local packed, revision = v:pack(), v.revision
	assert(not v:bank(s) and packed == v:pack() and revision == v.revision)
	return drops
end
do
	local v=Vault.new(14)
	local old="24022"..string.rep("123456",4)
	assert(v:merge(old,true) and v.selected==24 and v.tracking==2 and v.progress==2)
	assert(v:pack()==old.."000000" and not Vault.valid("25000"..old:sub(6)))
	assert(not Vault.valid("00250"..old:sub(6)))
	v.cursor=0
	for row=1,6 do
		for column=1,5 do
			v:move(1,0)
			local id=v.cursor
			assert(id==(if column==5 then row+24 else (row-1)*4+column))
			local item=v:get(id)
			assert(item.mod==row and item.frame==(if column==5 then 6 else column))
			v:move(0,1)
			assert(v.cursor==(if row==6 then 0 else Vault.slot(column,row+1)))
			v:move(0,-1)
			assert(v.cursor==id)
		end
	end
	v:move(1,0)
	assert(v.cursor==0)
	v:move(-1,0)
	assert(v.cursor==30)
	win(v,Vault.item(25,1),false)
	win(v,Vault.item(30,7),false)
	assert(win(v,Vault.item(30,1),false)[1].id==25 and v.marks[25]==2)
	assert(v:equip(30) and v:merge(old,false) and v.marks[30]==7 and v.selected==30)
end
do
	local v = Vault.new(92)
	assert(not v:equip(1) and not v:equip(31) and not v:track(0))
	assert(v:track(12) and not v:track(31))
	local rare = Vault.item(1,1)
	assert(win(v,rare,true)[1].note=="NEW")
	assert(win(v,rare,false)[1].note=="+1 MARK" and v.progress==1)
	assert(win(v,rare,true)[1].note=="UPGRADED" and v:get(1).capacity==30)
	assert(v:owned()==2 and v:get(1).grade==2 and v.tracking==12 and v.progress==2)
	local prior = v:pack()
	assert(#prior==35 and Vault.valid(prior))
	local copy = Vault.new(0)
	assert(copy:merge(prior,true) and copy:pack()==prior and copy.tracking==12 and copy.progress==2)
	local earned = win(v,rare,true)
	assert(earned[2].id==12 and v.progress==0 and v:equip(12))
	assert(v:merge(prior,false) and v:current().id==12 and v.marks[1]==4)
	assert(copy:merge(v:pack(),true) and copy:pack()==v:pack())
	assert(not Vault.valid(nil) and not Vault.valid({}))
	for _,s in {"", "x", prior.."1", prior:sub(2), "15"..prior:sub(3), "00310"..prior:sub(6),
		"00003"..prior:sub(6), string.rep("9",29), string.rep("0",28).."8", string.rep("a",29)} do
		local safe = v:pack()
		assert(not v:merge(s,true) and safe==v:pack(),s)
	end
	win(v,Vault.item(5,1),false)
	win(v,Vault.item(1,7),false)
	assert(win(v,rare,false)[1].id==5 and v.marks[5]==2 and v.marks[1]==7)
	assert(not v:track(1))
	for i=1,Vault.count do
		win(v,Vault.item(i,7),false)
		assert(v:get(i).grade==3 and v:equip(i))
		local item = v:current()
		assert(item.ticks>=8 and item.capacity<=(if item.frame==1 then 30 elseif item.frame==6 then 21 else 12) and item.empty<item.refill)
		assert(item.frame >= 1 and item.mod >= 1 and item.mod<=6)
	end
	assert(v:owned()==30 and v.tracking==0 and Vault.valid(v:pack()))
	assert(v:equip(0) and v:current().capacity==8)
end
do
	local v = Vault.new(0)
	local seen = {}
	local level = {gates={{risk=false},{risk=true}}}
	for n=1,1000 do
		level.night = n
		local a,b = v:offers(level,3,n),v:offers(level,3,n)
		assert(a.doors[1].frame~=a.doors[2].frame and a.doors[2].grade>=2)
		for i,item in a.doors do
			assert(item.id==b.doors[i].id and item.grade==b.doors[i].grade and a.bonus.id~=item.id)
			assert(n%5~=0 or item.grade==3)
			seen[item.id]=true
		end
	end
	for i=1,Vault.count do assert(seen[i]) end
end

do
	local v=Vault.new(845)
	local run=Director.new(Levels,Combat,Replay,Night,845)
	run:attachVault(v)
	local function step(actions)
		run:step(.1,.1,1,1,.25,0,true,actions,false,false,true)
	end
	step({"night"})
	local first = run.level.offers
	step({"primary"})
	local t,yaw,shots = run.sim.worldTime,run.yaw,run.sim.shotsFired
	step({"vault"})
	step({"slot:3","track","equip"})
	assert(v.tracking==3 and v.selected==0 and v.open)
	step({"night","right","fold","menu","primary"})
	assert(not v.open and run.sim.worldTime==t and run.yaw==yaw and run.sim.shotsFired==shots)
	step({"retry"})
	assert(run.level.offers==first and not v.recent)
	step({"menu"})
	step({"night"})
	assert(run.level.offers.doors[2].id==first.doors[2].id)
end
print("All 30 pairings, directed rewards, overflow, ranks, retries, pause and bounded saves verified")
