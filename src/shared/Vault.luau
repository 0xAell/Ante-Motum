-- The room always starts with both guns. Their IDs are also the existing
-- frame IDs used by shots, optics, recordings and the first-person art.
local Card = if script then require(script.Parent:WaitForChild("Timecard")) else require("./Timecard")
local Vault = {}
Vault.__index = Vault
Vault.ids = {0,2}
Vault.grades = {"RARE","EPIC","SOLAR"}
Vault.epic, Vault.solar = 12, 36
local MAX = 99999
local models = {
	[0] = {name="ORIGIN", role="AUTO", ticks=15, capacity=8, refill=.74, empty=.58,
		ability="Hold fire for a steady stream. Four hits refill the cells. The next shot pierces."},
	[2] = {name="MERIDIAN", role="PRECISION", ticks=30, capacity=7, refill=.56, empty=.4368,
		ability="Center hits deal 300 damage. Focus to tighten the Prism fan."},
}

function Vault.item(id:number, marks:number)
	local m=assert(models[id],"unknown primary")
	local grade=if marks>=Vault.solar then 3 elseif marks>=Vault.epic then 2 else 1
	local speed=if grade==3 then .82 else 1
	return {
		id=id,frame=id,name=m.name,trait=m.role,marks=marks,grade=grade,
		ticks=m.ticks,capacity=m.capacity+(if grade>=2 then 1 else 0),
		refill=m.refill*speed,empty=m.empty*speed,ability=m.ability,
		detail=if grade==3 then "Solar   /   +1 cell and 18% shorter recharge"
			elseif grade==2 then "Epic   /   +1 cell. Faster recharge at 36 marks."
			else "At 12 marks, gain one extra cell.",
	}
end

function Vault.new(seed)
	return setmetatable({
		seed=seed%2147483646+1, marks={[0]=0,[2]=0}, selected=0,
		cards={}, pinned=0, cursor=0, open=false, clears=0, revision=0, status="SESSION",
	},Vault)
end

function Vault:get(id)
	return Vault.item(id,self.marks[id])
end

function Vault:current()
	return self:get(self.selected)
end

function Vault:second()
	return self:get(2-self.selected)
end

function Vault:move()
	self.cursor=2-self.cursor
end

-- Selecting a favorite changes the opening order, never ownership.
function Vault:equip(id)
	if not models[id] then return false end
	self.cursor=id
	if self.selected~=id then
		self.selected=id
		self.revision+=1
	end
	return true
end

-- Changing a pin never alters a running encounter, its tape or a Retake.
-- A zero mask is an owned card. A missing key is an empty file.
function Vault:pin(id:number):boolean
	if id~=0 and self.cards[id]==nil then return false end
	if self.pinned~=id then
		self.pinned=id
		self.revision+=1
	end
	return true
end

function Vault:pass()
	local mask=self.cards[self.pinned]
	if not mask then return nil end
	return {id=self.pinned,uses=if mask==Card.full then 2 else 1}
end

function Vault:collected():number
	local count=0
	for _ in self.cards do count+=1 end
	return count
end

local function clockOut(self,sim)
	local level=sim.level
	if not level.case or level.floor~=Card.length then return nil end
	local id=level.case.id
	local before=self.cards[id]
	local punches=if sim.sealed then Card.punch(level.punches,level.floor) else level.punches
	local mask=bit32.bor(before or 0,punches)
	self.cards[id]=mask
	return {id=id,prior=before,mask=mask,earned=punches}
end

-- A gate awards one to three marks. A bonus always advances the other
-- gun, even on a two-door route. No inventory actions between rooms.
function Vault:offers(level,index,seed)
	local n=((seed or self.seed)+index*3121+(level.night or self.clears)*997)%2147483646+1
	local function nextInt(limit)
		n=n*48271%2147483647
		return n%limit
	end
	local first=nextInt(2)*2
	local chapter=level.night and level.night%5==0
	local plan={doors={},bonus={grade=if level.risk or chapter then 2 else 1}}
	for i=1,if level.gates then #level.gates else 1 do
		local risk=level.gates and level.gates[i].risk
		local luck=nextInt(100)
		local grade=if chapter or luck<(if risk then 12 else 3) then 3
			elseif risk or level.risk or luck<26 then 2 else 1
		local id=if i==1 then first else 2-first
		plan.doors[i]={id=id,name=models[id].name,grade=grade}
	end
	return plan
end

function Vault.bonus(sim)
	return (sim.duets or 0)>0 or (sim.breaches or 0)>0 or (sim.triads or 0)>0 or (sim.bestFan or 0)>=2 or (sim.bestSweep or 0)>=2 or sim.chord==3 or sim.sealed or sim.banks > 0 or sim.criticals >= 2 or (sim.counters or 0)>0 or (sim.sunKills or 0)>0
end

-- Use the same grade for the exit sign and the item that is banked.
function Vault.bonusGrade(sim)
	local steps = (if sim.chord==3 then 1 else 0) + (if sim.bestFan==3 then 1 else 0)
		+ math.floor((sim.breaches or 0)/2) + (if (sim.duets or 0)>0 then 1 else 0)
	return math.min(3, sim.level.offers.bonus.grade + steps)
end

-- Preview only the guaranteed door award. A bonus goes to the other frame.
function Vault:forecast(door)
	local current=self.marks[door.id]
	local after=math.min(MAX,current+door.grade)
	local target=if current<Vault.epic then Vault.epic elseif current<Vault.solar then Vault.solar else nil
	local label=if not target then "SOLAR MAX"
		elseif after>=target then (if target==Vault.epic then "EPIC +1 CELL" else "SOLAR FASTER")
		else string.format("%s %d/%d",if target==Vault.epic then "EPIC" else "SOLAR",after,target)
	return after-current,label,target~=nil and after>=target
end

local function gain(self,id,amount)
	local before=self:get(id)
	self.marks[id]=math.min(MAX,before.marks+amount)
	local item=self:get(id)
	item.gain=item.marks-before.marks
	item.note=if item.grade>before.grade then "UPGRADED" else "MASTERY"
	return item
end

function Vault:bank(sim)
	if sim.paid or sim.phase~="won" then return nil end
	local offers=sim.level.offers
	local door=offers and offers.doors[sim.exitChoice]
	if not door then return nil end
	sim.paid=true
	self.receipt=clockOut(self,sim)
	self.clears+=1
	local drops={gain(self,door.id,door.grade)}
	if Vault.bonus(sim) then
		local bonus=gain(self,2-door.id,Vault.bonusGrade(sim))
		bonus.breaches,bonus.duets=sim.breaches or 0,sim.duets or 0
		drops[2]=bonus
	end
	self.recent,self.cursor,self.age,self.prize=drops,drops[1].id,0,#drops
	self.revision+=1
	return drops
end

function Vault:inspectPrize(action: string): ()
	if action == "vault" then
		self.cursor = self.recent[self.prize].id
	else
		local index = if action == "throw" then 3 - self.prize elseif action == "drop1" then 1 else 2
		if self.recent[index] then self.prize = index end
	end
end

-- Preserve the exact pre-mastery profile as a suffix on migrated records.
local function oldFrame(id:number):number
	if id==0 or id>24 then return 0 end
	return if id%2==0 then 2 else 0
end

local function legacy(s:string):boolean
	if #s~=29 and #s~=35 and #s~=38 then return false end
	local partner
	if #s==38 then
		if not s:match("P%d%d$") then return false end
		partner=tonumber(s:sub(-2))
		s=s:sub(1,35)
	end
	if not s:match("^%d%d%d%d[0-2][0-7]+$") then return false end
	local function owns(id)
		return id==0 or (id<=#s-5 and s:sub(id+5,id+5)~="0")
	end
	local function frame(id)
		return if id==0 then 0 elseif id>24 then 5 else (id-1)%4+1
	end
	local selected=tonumber(s:sub(1,2))
	return owns(selected) and tonumber(s:sub(3,4))<=#s-5
		and (partner==nil or (owns(partner) and frame(partner)~=frame(selected)))
end

-- D2 stays byte-for-byte stable until the first clock-out. D3 adds
-- one pin and eight two-digit fields. 00 means missing, 01..32
-- encode masks 0..31, so a card with no punches still survives a save.
local function prefix(s)
	return if s:sub(1,2)=="D3" then 14+Card.size*2 else 13
end

function Vault.valid(s)
	if type(s)~="string" or #s>14+Card.size*2+38 then return false end
	local tag=s:sub(1,2)
	if tag~="D2" and tag~="D3" then return legacy(s) end
	if not s:sub(3,13):match("^[02]%d%d%d%d%d%d%d%d%d%d$") then return false end
	local stop=prefix(s)
	if #s~=stop and not legacy(s:sub(stop+1)) then return false end
	if tag=="D2" then return true end
	if #s<stop or not s:sub(14,stop):match("^%d+$") then return false end
	local pin=tonumber(s:sub(14,14))
	if pin>Card.size then return false end
	for i=1,Card.size do
		local n=tonumber(s:sub(13+i*2,14+i*2))
		if n>Card.full+1 or (pin==i and n==0) then return false end
	end
	return true
end

function Vault:pack()
	local head=string.format("%d%05d%05d",self.selected,self.marks[0],self.marks[2])
	if not next(self.cards) then return "D2"..head..(self.legacy or "") end
	local chunks={"D3",head,tostring(self.pinned)}
	for i=1,Card.size do
		table.insert(chunks,string.format("%02d",(self.cards[i] or -1)+1))
	end
	return table.concat(chunks)..(self.legacy or "")
end

function Vault:merge(s,useSelection)
	if not Vault.valid(s) then return false end
	-- Cloud merges also invalidate the open drawer, without queueing another save.
	self.records=(self.records or 0)+1
	local selected, marks
	local tag=s:sub(1,2)
	if tag=="D2" or tag=="D3" then
		selected=tonumber(s:sub(3,3))
		marks={[0]=tonumber(s:sub(4,8)),[2]=tonumber(s:sub(9,13))}
		if tag=="D3" then
			for i=1,Card.size do
				local packed=tonumber(s:sub(13+i*2,14+i*2))
				if packed>0 then self.cards[i]=bit32.bor(self.cards[i] or 0,packed-1) end
			end
			if useSelection then self.pinned=tonumber(s:sub(14,14)) end
		end
		local stop=prefix(s)
		if #s>stop and not self.legacy then self.legacy=s:sub(stop+1) end
	else
		self.legacy=self.legacy or s
		selected=oldFrame(assert(tonumber(s:sub(1,2))))
		marks={[0]=0,[2]=0}
		local floor={[0]=0,[2]=0}
		for id=1,math.min(#s-5,30) do
			local key=oldFrame(id)
			local n=tonumber(s:sub(5+id,5+id))
			marks[key]+=n
			floor[key]=math.max(floor[key],if n==7 then Vault.solar elseif n>=3 then Vault.epic else 0)
		end
		for _,id in Vault.ids do marks[id]=math.max(marks[id],floor[id]) end
	end
	for _,id in Vault.ids do self.marks[id]=math.max(self.marks[id],marks[id]) end
	if useSelection then
		self.selected=selected
		if not self.open then self.cursor=selected end
	end
	return true
end

return Vault
