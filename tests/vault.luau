local Vault = require("../src/shared/Vault")
for _,id in Vault.ids do
	for grade=1,3 do
		for _,start in {0,8,9,10,11,12,32,33,34,35,36,99998,99999} do
			local vault=Vault.new(1)
			vault.marks[id]=start
			local door={id=id,grade=grade}
			local gain,label,upgrade=vault:forecast(door)
			assert(vault.marks[id]==start and not vault.recent)
			local drops=vault:bank({phase="won",level={offers={doors={door}}},exitChoice=1,banks=0,criticals=0})
			assert(drops and drops[1].gain==gain and upgrade==(drops[1].note=="UPGRADED"))
			if start<12 and not upgrade then assert(label=="EPIC "..drops[1].marks.."/12") end
			if start>=12 and start<36 and not upgrade then assert(label=="SOLAR "..drops[1].marks.."/36") end
		end
	end
end
local Meter = require("../src/shared/Meter")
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

local function grant(v,id,xp,duet)
	local s={phase="play",exitChoice=1,duets=duet and 1 or 0,banks=0,criticals=0,
		level={offers={doors={{id=id,grade=xp}},bonus={grade=1}}}}
	assert(not v:bank(s))
	s.phase="won"
	local drops=v:bank(s)
	local packed,revision=v:pack(),v.revision
	assert(not v:bank(s) and packed==v:pack() and revision==v.revision)
	return drops
end
do
	local v=Vault.new(92)
	assert(v:current().id==0 and v:second().id==2 and #v:pack()==13)
	assert(not v:equip(1) and not v:equip(3) and not v:equip(30))
	for _,id in Vault.ids do
		assert(v:equip(id) and v:current().id==id and v:second().id==2-id)
		local fresh=v:get(id)
		assert(fresh.grade==1)
		for total=1,40 do
			local check=grant(v,id,1,false)
			local item=v:get(id)
			assert(#check==1 and check[1].marks==total and check[1].gain==1)
			assert(item.capacity==fresh.capacity+(if total>=12 then 1 else 0))
			assert(item.refill==fresh.refill*(if total>=36 then .82 else 1))
			assert((check[1].note=="UPGRADED")==(total==12 or total==36))
		end
	end
	local both=grant(v,0,3,true)
	assert(#both==2 and both[2].duets==1 and both[2].gain==2 and both[2].id==2)
	local copy=Vault.new(1)
	assert(copy:merge(v:pack(),true) and copy:pack()==v:pack() and copy.selected==2)
	v.marks[0]=99998
	assert(grant(v,0,3,false)[1].gain==1 and Vault.valid(v:pack()))
	assert(copy:merge(v:pack(),false) and copy.marks[0]==99999)
end

-- Every old opening order and partner can be read. A saved mastery
-- record preserves the original bytes and applies each mark just once.
for _,n in {24,30} do
	local function frame(id)
		return if id==0 then 0 elseif id>24 then 5 else (id-1)%4+1
	end
	for i=0,n do
		for j=-1,if n==24 then -1 else 30 do
			local old=string.format("%02d%02d2",i,n)..string.rep("1",n)..(if j<0 then "" else string.format("P%02d",j))
			local v=Vault.new(9)
			local ok=j<0 or frame(i)~=frame(j)
			assert(Vault.valid(old)==ok and v:merge(old,true)==ok)
			if not ok then continue end
			assert(v.selected==(if i>0 and i<=24 and i%2==0 then 2 else 0))
			assert(v.marks[0]+v.marks[2]==n)
			local saved=v:pack()
			assert(saved:sub(14)==old and Vault.valid(saved) and v:merge(saved,true) and saved==v:pack())
			assert(v:merge(old,false) and saved==v:pack())
		end
	end
end
local source="02000".."37"..string.rep("0",28).."P01"
local v=Vault.new(1)
assert(v:merge(source,true) and v.marks[0]==12 and v.marks[2]==36)
assert(v:current().grade==3 and v:second().grade==2)
local saved=v:pack()
for _,bad in {"",{},false,"D21"..string.rep("0",10),"D22"..string.rep("9",11),saved.."0",
	"01000"..string.rep("0",24),"00312"..string.rep("1",30),"00003"..string.rep("0",30),
	string.rep("0",35).."P01",string.rep("0",35).."P00",string.rep("8",35),source:sub(1,35).."P31"} do
	assert(not Vault.valid(bad) and not v:merge(bad,true) and saved==v:pack())
end
assert(not Vault.valid(nil))
for n=1,300 do
	local level={gates={{},{risk=true}},night=n}
	local a,b=v:offers(level,1,845),v:offers(level,1,845)
	assert(a.doors[1].id+a.doors[2].id==2 and a.doors[2].grade>=2)
	for i,item in a.doors do
		assert(item.id==b.doors[i].id and item.grade==b.doors[i].grade)
		assert(n%5~=0 or item.grade==3)
	end
end
print("Two fixed primaries, both mastery tracks, every legacy order, bounded merges and single payouts verified")
