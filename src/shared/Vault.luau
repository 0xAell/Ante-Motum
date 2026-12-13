-- A bounded collection. A frame controls the rhythm and active skill.
-- Six independent traits and three grades change how you build around it.
local Vault = {}
Vault.__index = Vault

Vault.frames = {
	{ name = "SPINDLE", ticks = 10, capacity = 27, refill = .88,
		ability = "Each third hit in a streak returns one cell." },
	{ name = "MERIDIAN", ticks = 20, capacity = 7, refill = .56,
		ability = "Precision hits pierce halos and deal 300 damage." },
	{ name = "VESPER", ticks = 14, capacity = 9, refill = .68,
		ability = "Faster Prism fans. Focus draws the three rays closer." },
	{ name = "ECLIPSE", ticks = 17, capacity = 7, refill = .61,
		ability = "Start each wave with a piercing Overprint." },
	{ name = "CADENCE", frame = 6, ticks = 42, capacity = 18, refill = .96,
		ability = "Pulse fires three shots. Hit all three to arm Overprint." },
}
Vault.traits = {
	{ name = "RESERVE", detail = "Carry two extra cells." },
	{ name = "ECHO", detail = "A precision finish returns two cells." },
	{ name = "RELAY", detail = "A rebound finish arms Overprint." },
	{ name = "TEMPO", detail = "Recover two ticks faster between shots." },
	{ name = "QUENCH", detail = "Precision finishes briefly stagger nearby figures." },
	{ name = "REFLUX", detail = "Recharge 25% faster, even when time is still." },
}
Vault.grades = {"RARE", "EPIC", "SOLAR"}
Vault.count = #Vault.frames * #Vault.traits

-- The first four columns occupy the original 24 save slots. Append
-- the new column in trait order. Frame 5 remains the Noon sidearm.
local original = 24
function Vault.slot(column, row)
	if column == 5 then return original + row end
	return (row-1)*4 + column
end

function Vault.location(id)
	if id==0 then return 0,1 end
	if id > original then return 5, id-original end
	return (id-1)%4+1, math.ceil(id/4)
end

-- Rows read left to right with Origin before slot one. A vertical
-- move stays on the same frame, wrapping through the Origin button.
function Vault:move(horizontal, vertical)
	local column, row = Vault.location(self.cursor)
	local width = #Vault.frames
	if vertical~=0 then
		local height = #Vault.traits
		if column==0 then
			column,row = self.lastColumn or 1,if vertical>0 then 0 else height+1
		end
		self.lastColumn=column
		row+=vertical
		self.cursor=if row<1 or row>height then 0 else Vault.slot(column,row)
		return
	end
	local index = ((row-1)*width + column + horizontal) % (self.count+1)
	self.cursor = if index==0 then 0 else Vault.slot((index-1)%width+1, math.ceil(index/width))
end

local function grade(marks)
	return if marks >= 7 then 3 elseif marks >= 3 then 2 elseif marks > 0 then 1 else 0
end

function Vault.item(id, marks)
	if id == 0 then
		return { id = 0, name = "ORIGIN", trait = "STANDARD", frame = 0, mod = 0, marks = 0,
			grade = 0, ticks = 15, capacity = 8, refill = .74, empty = .58,
			ability = "Four consecutive hits arm Overprint.", detail = "A seal also earns a bonus drop." }
	end
	local column, mod = Vault.location(id)
	local design, trait = Vault.frames[column], Vault.traits[mod]
	local rank = grade(marks)
	local factor = (if mod == 6 then .75 else 1) * (if rank == 3 then .82 else 1)
	return {
		id = id, name = design.name, trait = trait.name, frame = design.frame or column, mod = mod, marks = marks, grade = rank,
		ticks = design.ticks - (if mod == 4 then 2 else 0),
		capacity = design.capacity + (if mod == 1 then 2 else 0) + (if rank >= 2 then 1 else 0),
		refill = design.refill * factor, empty = design.refill * .78 * factor,
		ability = design.ability, detail = trait.detail,
	}
end

function Vault.new(seed)
	return setmetatable({
		seed = seed % 2147483646 + 1, marks = table.create(Vault.count, 0), selected = 0,
		cursor = 0, open = false, tracking = 0, progress = 0, clears = 0, revision = 0, status = "SESSION",
	}, Vault)
end

function Vault:get(id)
	return Vault.item(id, self.marks[id] or 0)
end

function Vault:current()
	return self:get(self.selected)
end

function Vault:owned()
	local count = 0
	for _, v in self.marks do if v > 0 then count += 1 end end
	return count
end

-- Both offers are fixed when the room starts. No roll on a retry or playback.
-- Plenty of room in a double for the largest product here.
function Vault:offers(level, index, seed)
	local n = ((seed or self.seed) + index * 3121 + (level.night or self.clears) * 997) % 2147483646 + 1
	local function nextInt(limit)
		n = n * 48271 % 2147483647
		return n % limit
	end
	local plan = { doors = {} }
	local chapter = level.night and level.night % 5 == 0
	local first = nextInt(#Vault.frames)
	local count = if level.gates then #level.gates else 1
	for i = 1, count do
		local risk = level.gates and level.gates[i].risk
		local column = if i == 1 then first else (first + 1 + nextInt(#Vault.frames-1)) % #Vault.frames
		local id = Vault.slot(column+1, nextInt(#Vault.traits)+1)
		local luck = nextInt(100)
		local rank = if chapter or luck < (if risk then 12 else 3) then 3
			elseif risk or level.risk or luck < 26 then 2 else 1
		plan.doors[i] = Vault.item(id, ({1, 3, 7})[rank])
	end
	-- Keep the bonus distinct from both displayed offers.
	local bonus = nextInt(Vault.count) + 1
	while bonus == plan.doors[1].id or (plan.doors[2] and bonus == plan.doors[2].id) do
		bonus = bonus % Vault.count + 1
	end
	plan.bonus = Vault.item(bonus, if level.risk or chapter then 3 else 1)
	return plan
end

function Vault.bonus(sim)
	return (sim.duets or 0)>0 or (sim.crowns or 0)>0 or (sim.triads or 0)>0 or (sim.bestFan or 0)>=2 or (sim.bestSweep or 0)>=2 or sim.chord==3 or sim.sealed or sim.banks > 0 or sim.criticals >= 2 or (sim.counters or 0)>0 or (sim.sunKills or 0)>0
end

-- Use the same grade for the exit sign and the item that is banked.
function Vault.bonusGrade(sim)
	local steps = (if sim.chord==3 then 1 else 0) + (if sim.bestFan==3 then 1 else 0)
		+ math.floor((sim.crowns or 0)/2) + (if (sim.duets or 0)>0 then 1 else 0)
	return math.min(3, sim.level.offers.bonus.grade + steps)
end

-- A duplicate contributes at least one mark. Upgrades happen at 3 and 7.
-- At cap the overflow goes to an owned, unfinished item of the same frame.
local function acquire(self, item, carryRank)
	local id = item.id
	local prior = self.marks[id]
	if prior == 7 then
		local column, row = Vault.location(id)
		for offset = 1, #Vault.traits - 1 do
			local other = Vault.slot(column, (row-1+offset)%#Vault.traits+1)
			if self.marks[other] > 0 and self.marks[other] < 7 then
				id = other
				break
			end
		end
	end
	local before = self.marks[id]
	self.marks[id] = math.min(7, math.max(before + 1, if carryRank or id == item.id then item.marks else 1))
	local result = self:get(id)
	result.note = if before == 0 then "NEW" elseif grade(before) < result.grade then "UPGRADED"
		elseif before == 7 then "MASTERED" else "+1 MARK"
	return result
end

-- A tracked pairing can be found deliberately even if neither gate
-- rolls it. Progress belongs to the next directed award, across targets.
function Vault:track(id)
	if not self.marks[id] or self.marks[id] == 7 then return false end
	self.tracking = if self.tracking == id then 0 else id
	self.revision += 1
	return true
end

function Vault:bank(sim)
	local offers = sim.level.offers
	if not offers or sim.phase ~= "won" or sim.paid then return nil end
	local reward = offers.doors[sim.exitChoice]
	if not reward then return nil end
	sim.paid = true
	self.clears += 1
	local drops = {acquire(self, reward)}
	if Vault.bonus(sim) then
		local bonus = offers.bonus
		-- The upgrade travels with the bonus, including a tracked drop.
		-- Keep the original preview intact if a trial or retry follows.
		local upgraded = Vault.bonusGrade(sim)>bonus.grade
		if upgraded then
			bonus = Vault.item(bonus.id,if Vault.bonusGrade(sim)==2 then 3 else 7)
		end
		if self.tracking ~= 0 and self.marks[self.tracking] < 7 then
			self.progress += 1
			if self.progress == 3 then
				bonus = Vault.item(self.tracking, bonus.marks)
				self.progress = 0
			end
		end
		local found = acquire(self, bonus, upgraded)
		found.crowns,found.duets = sim.crowns or 0,sim.duets or 0
		table.insert(drops, found)
	end
	if self.marks[self.tracking] == 7 then self.tracking = 0 end
	self.recent, self.cursor, self.age, self.prize = drops, drops[1].id, 0, #drops
	self.revision += 1
	return drops
end

-- Browsing a reward never equips it. Only the normal Vault confirmation
-- can change the player's loadout for the next room.
function Vault:inspectPrize(action: string): ()
	if action == "vault" then
		self.cursor = self.recent[self.prize].id
	else
		local index = if action == "throw" then 3 - self.prize elseif action == "drop1" then 1 else 2
		if self.recent[index] then self.prize = index end
	end
end

-- A player pins a different frame for the second grip. Origin (slot 0)
-- can be pinned too. A quick swap never rewrites the saved opening order.
function Vault:pair(id: number): boolean
	if id~=0 and (not self.marks[id] or self.marks[id]==0) then return false end
	if Vault.location(self.selected)==Vault.location(id) then return false end
	self.partner = if self.partner==id then nil else id
	self.revision += 1
	return true
end

function Vault:second()
	return if self.partner~=nil then self:get(self.partner) else nil
end

function Vault:equip(id)
	if id ~= 0 and (not self.marks[id] or self.marks[id] == 0) then return false end
	self.cursor = id
	if self.selected ~= id then
		if self.partner~=nil and Vault.location(self.partner)==Vault.location(id) then
			self.partner=self.selected
		end
		self.selected = id
		self.revision += 1
	end
	return true
end

-- Preserve the 24- and 30-slot records. Only a paired profile carries
-- the three-character suffix. Validate both slots against owned marks
-- before applying either side of a cloud merge.
function Vault:pack()
	local suffix=if self.partner~=nil then string.format("P%02d",self.partner) else ""
	return string.format("%02d%02d%d", self.selected,self.tracking,self.progress) .. table.concat(self.marks) .. suffix
end

local function owns(s:string,id:number,slots:number):boolean
	return id == 0 or (id <= slots and string.sub(s, 5 + id, 5 + id) ~= "0")
end

function Vault.valid(s)
	if type(s) ~= "string" then return false end
	local slots = #s-5
	local partner
	if slots==Vault.count+3 then
		if not string.match(s,"P%d%d$") then return false end
		slots=Vault.count
		partner=tonumber(string.sub(s,-2))
		s=string.sub(s,1,5+slots)
	end
	if slots~=original and slots~=Vault.count then return false end
	if not string.match(s, "^%d%d%d%d[0-2][0-7]+$") or tonumber(string.sub(s,3,4))>slots then return false end
	local id = tonumber(string.sub(s, 1, 2))
	if partner~=nil and (not owns(s,partner,slots) or Vault.location(partner)==Vault.location(id)) then return false end
	return owns(s,id,slots)
end

function Vault:merge(s, useSelection)
	if not Vault.valid(s) then return false end
	for i = 1, math.min(Vault.count,#s-5) do
		self.marks[i] = math.max(self.marks[i], tonumber(string.sub(s, 5 + i, 5 + i)))
	end
	if useSelection then
		self.selected = tonumber(string.sub(s, 1, 2))
		self.partner = if #s==Vault.count+8 then tonumber(string.sub(s,-2)) else nil
		self.tracking = tonumber(string.sub(s, 3, 4))
		self.progress = tonumber(string.sub(s,5,5))
		if not self.open then self.cursor = self.selected end
	end
	if self.marks[self.tracking] == 7 then self.tracking = 0 end
	return true
end

return Vault
