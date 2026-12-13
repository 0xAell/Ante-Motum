-- Each player runs a private encounter. The camera takes the place of an avatar.
local players = game:GetService("Players")
players.CharacterAutoLoads = false
if game.GameId == 0 or game:GetService("RunService"):IsStudio() then return end

-- This solo collection is client-earned, non-tradeable and has no leaderboard.
-- The only writable field is the sender's own bounded collection record.
local shared = game:GetService("ReplicatedStorage")
local Vault = require(shared:WaitForChild("AnteMotum"):WaitForChild("Vault"))
local remote = shared:WaitForChild("AnteMotumVault")
local store = game:GetService("DataStoreService"):GetDataStore("AnteMotumVault_v1")
local records = {}

local function notify(record, tag, data)
	if not record.closing then remote:FireClient(record.player, tag, data) end
end

-- Only a failed request can be retried. A malformed or newer save stays
-- read-only. Never write over it with a fresh profile. One worker owns
-- the retry schedule, even if a client sends repeated load requests.
local delays = {2, 6, 15, 45}
local function read(record)
	local ok, data = pcall(function() return store:GetAsync(record.key) end)
	if records[record.player] ~= record or record.closing then return end
	if not ok then
		record.attempt = math.min(#delays, record.attempt + 1)
		record.retryIn = delays[record.attempt]
		if record.attempt == 1 then notify(record, "offline") end
		return
	end
	if data ~= nil and not Vault.valid(data) then
		notify(record, "offline")
		return
	end
	-- A late load uses the usual client merge, including any progress or
	-- selection made while offline. That revision is then synced normally.
	record.saved = data or Vault.new(1):pack()
	notify(record, "loaded", record.saved)
end

local function load(player)
	local record = {
		player = player, key = "v1/" .. tostring(player.UserId), delayUntil = 0,
		closing = false, attempt = 0, retryIn = 0,
	}
	records[player] = record
	read(record)
end

local function flush(record)
	if record.busy or not record.pending then return end
	record.busy = true
	while record.pending do
		local data = record.pending
		record.pending = nil
		local ok, saved = pcall(function()
			return store:UpdateAsync(record.key, function(prior)
				local nextValue = Vault.new(1)
				if prior ~= nil and not nextValue:merge(prior, false) then return nil end
				nextValue:merge(data, true)
				return nextValue:pack()
			end)
		end)
		record.delayUntil = os.clock() + 10
		if ok and Vault.valid(saved) then
			record.saved = saved
			notify(record, "saved", saved)
		else
			record.pending = record.pending or data
			notify(record, "offline")
			break
		end
		if not record.closing then break end
	end
	record.busy = false
end

remote.OnServerEvent:Connect(function(player, tag, data)
	local record = records[player]
	if not record then
		if tag == "load" then load(player) end
		return
	end
	if record.closing or not record.saved or tag ~= "save" or not Vault.valid(data) then return end
	record.pending = data
end)

-- Coalesce rapid changes, including selections made while a write yields.
task.spawn(function()
	while task.wait(1) do
		for _, record in records do
			if record.closing then continue end
			if record.retryIn > 0 then
				record.retryIn -= 1
				if record.retryIn == 0 then task.spawn(read, record) end
			elseif record.pending and not record.busy and os.clock() >= record.delayUntil then
				task.spawn(flush, record)
			end
		end
	end
end)

local function close(record)
	if record.closing then return end
	record.closing = true
	while record.busy do task.wait(.1) end
	for attempt = 1, 3 do
		if not record.pending then break end
		if attempt > 1 then task.wait(attempt) end
		flush(record)
	end
	records[record.player] = nil
end

players.PlayerRemoving:Connect(function(player)
	if records[player] then close(records[player]) end
end)
game:BindToClose(function()
	for _, record in records do task.spawn(close, record) end
	while next(records) do task.wait(.1) end
end)
