local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local net = game:GetService("ReplicatedStorage"):WaitForChild("Ante")
local finishes = require(net.Finishes)
local kits = require(net.Kits)
local Squad = require(script.Parent.Squad)

local Collection = {}
local records, byId = {}, {}
for _, item in finishes do byId[item.id] = item end
local kitsById = {}
for _, kit in kits do kitsById[kit.id] = kit end
-- Local files and Studio playtests keep their own inventory in memory.
local store = if game.GameId > 0 and not RunService:IsStudio() then DataStoreService:GetDataStore("AnteFinishes1") else nil

local function profile(value)
	local p = if type(value) == "table" then value else {}
	p.credits = tonumber(p.credits) or 0
	p.rewardDay = tonumber(p.rewardDay) or -1
	p.owned = if type(p.owned) == "table" then p.owned else {}
	p.owned.Paper = true
	p.kits = if type(p.kits) == "table" then p.kits else {}
	p.kits.Striker = true
	p.kit = if p.kits[p.kit] and kitsById[p.kit] then p.kit else "Striker"
	p.selected = if p.owned[p.selected] and byId[p.selected] then p.selected else "Paper"
	p.receipts = if type(p.receipts) == "table" then p.receipts else {}
	return p
end

local function apply(p, op)
	if op.kind == "earn" then
		p.credits += op.amount
	elseif op.kind == "daily" then
		if op.day > p.rewardDay then
			p.rewardDay = op.day
			p.credits += 3
		end
	elseif op.kind == "kit" then
		if not p.kits[op.id] and p.credits >= op.amount then
			p.credits -= op.amount
			p.kits[op.id] = true
		end
		if p.kits[op.id] then p.kit = op.id end
	elseif op.kind == "buy" then
		if not p.owned[op.id] and p.credits >= op.amount then
			p.credits -= op.amount
			p.owned[op.id] = true
		end
		if p.owned[op.id] then p.selected = op.id end
	elseif p.owned[op.id] then
		p.selected = op.id
	end
end

local function display(player, p)
	player:SetAttribute("Credits", p.credits)
	player:SetAttribute("LastClaimDay", p.rewardDay)
	player:SetAttribute("Kit", p.kit)
	for _, kit in kits do player:SetAttribute("OwnsKit" .. kit.id, p.kits[kit.id] == true) end
	player:SetAttribute("Finish", p.selected)
	player:SetAttribute("FinishColor", byId[p.selected].color)
	for _, item in finishes do
		player:SetAttribute("Owns" .. item.id, p.owned[item.id] == true)
	end
	Squad.recolor(player.Character, byId[p.selected].color)
end

-- Reapply unacknowledged operations to the current store value. A repeated
-- UpdateAsync after a lost response charges or rewards each operation once.
local function flush(player, record)
	if not store or record.busy or (#record.queue == 0 and record.loaded) then return end
	record.busy = true
	local batch = table.clone(record.queue)
	local session = record.session
	local cutoff = os.time() - 7 * 86400
	local ok, saved = pcall(function()
		return store:UpdateAsync(tostring(player.UserId), function(value)
			local p = profile(value)
			for id, mark in p.receipts do
				if mark.time < cutoff then p.receipts[id] = nil end
			end
			local seq = if p.receipts[session] then p.receipts[session].seq else 0
			for _, op in batch do
				if op.seq > seq then
					apply(p, op)
					seq = op.seq
				end
			end
			p.receipts[session] = {seq = seq, time = os.time()}
			return p
		end)
	end)
	if ok and saved then
		record.loaded = true
		local combined = profile(saved)
		for _ = 1, #batch do table.remove(record.queue, 1) end
		for _, op in record.queue do apply(combined, op) end
		record.data = combined
		if player.Parent == Players then display(player, combined) end
	end
	record.busy = false
	if player.Parent ~= Players and #record.queue == 0 then records[player] = nil end
end

function Collection.join(player)
	local record = {data = profile(nil), seq = 0, queue = {}, loaded = false, session = HttpService:GenerateGUID(false)}
	records[player] = record
	display(player, record.data)
	if store then task.spawn(flush, player, record) end
end

local function change(player, op)
	local record = records[player]
	if not record then return end
	record.seq += 1
	op.seq = record.seq
	apply(record.data, op)
	if store then table.insert(record.queue, op) end
	display(player, record.data)
end

function Collection.reward(player, credits)
	change(player, {kind = "earn", amount = credits})
end

function Collection.leave(player)
	local record = records[player]
	if not record then return end
	if store and #record.queue > 0 then task.spawn(flush, player, record) else records[player] = nil end
end

net.Locker.OnServerEvent:Connect(function(player, action, id)
	local record = records[player]
	local phase = workspace:GetAttribute("Phase")
	if not record or (phase ~= "Menu" and phase ~= "Victory" and phase ~= "Defeat") then return end
	if os.clock() - (record.last or -1) < 0.25 then return end
	record.last = os.clock()
	local p = record.data
	if action == "DailyReward" then
		local day = math.floor(os.time()/86400)
		if p.rewardDay < day then change(player, {kind = "daily", day = day}) end
	elseif action == "Case" and p.credits >= 3 then
		local available = {}
		for _, item in finishes do
			if not p.owned[item.id] then table.insert(available, item) end
		end
		if #available > 0 then
			change(player, {kind = "buy", amount = 3, id = available[math.random(#available)].id})
		end
	elseif action == "Kit" and typeof(id) == "string" and kitsById[id] then
		local cost = kitsById[id].price
		if p.kits[id] or p.credits >= cost then change(player, {kind = "kit", id = id, amount = cost}) end
	elseif action == "Finish" and typeof(id) == "string" and byId[id] then
		if p.owned[id] then change(player, {kind = "equip", id = id})
		elseif p.credits >= byId[id].price then change(player, {kind = "buy", id = id, amount = byId[id].price}) end
	end
end)

if store then
	task.spawn(function()
		while task.wait(25) do
			for player, record in records do task.spawn(flush, player, record) end
		end
	end)
	game:BindToClose(function()
		local deadline = os.clock() + 24
		repeat
			local pending = false
			for player, record in records do
				if #record.queue > 0 then
					pending = true
					task.spawn(flush, player, record)
				end
			end
			if not pending then return end
			task.wait(1.5)
		until os.clock() >= deadline
	end)
end

return Collection
