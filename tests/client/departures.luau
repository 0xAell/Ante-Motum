-- Run the packaged Last Bus scripts with one replicated attribute, two
-- independent players, a late joiner and the real Vault clock-out path.
local luau = require("@lune/luau")

return function(place, signal, scripts, loadModule)
	local storage = place:GetService("ReplicatedStorage")
	assert(storage.AnteMotumDepartures.ClassName == "RemoteEvent")
	local Vault = loadModule(storage.AnteMotum.Vault)
	local Card = loadModule(storage.AnteMotum.Timecard)
	local server = place:GetService("ServerScriptService").Departures
	local players = { PlayerRemoving = signal() }
	local now, seats, writes = 0, nil, 0
	local reports = signal()
	local remote = {OnServerEvent = reports}
	function remote:SetAttribute(name, value)
		assert(name == "Seats" and value >= 0 and value <= 255 and value % 1 == 0)
		assert(not seats or (value ~= seats and bit32.bor(seats, value) == value))
		seats, writes = value, writes + 1
	end
	local function boot(script, hosted, studio, replica)
		local services = {
			RunService = {IsStudio = function() return studio end},
			Players = players, ReplicatedStorage = replica,
		}
		local game = {GameId = hosted}
		function game:GetService(name)
			assert(name == "RunService" or (hosted and hosted > 0 and not studio))
			return assert(services[name], name)
		end
		local env = {game = game, os = {clock = function() return now end}}
		return luau.load(script.Source, {environment = env, debugName = script.Name})()
	end
	local function clockOut(v, id, floor)
		local level = {
			offers = {doors = {{id = 0, grade = 1}}}, case = Card.file(id),
			floor = floor or Card.length, punches = 0,
		}
		local sim = {level = level, phase = "won", exitChoice = 1, banks = 0, criticals = 0}
		assert(v:bank(sim) and not v:bank(sim))
	end
	local profile = Vault.new(1)
	profile.cards[2], profile.cards[8] = 0, Card.full
	for _, config in {{}, {0, false}, {123, true}} do
		boot(server, config[1], config[2])
		local bus = boot(scripts.DeparturesClient, config[1], config[2]).new()
		local v = Vault.new(1)
		assert(v:merge(profile:pack(), true) and bus:update(v) == 0)
		assert(bus:update({receipt = {id = 9}}) == 0)
		clockOut(v, 2)
		assert(bus:update(v) == 2)
		clockOut(v, 8)
		assert(bus:update(v) == 130 and writes == 0)
	end

	local function client()
		local user = {Parent = players, calls = 0}
		local replica = {}
		function replica:FindFirstChild(name)
			assert(name == "AnteMotumDepartures")
			return if user.missing then nil else self
		end
		function replica:GetAttribute(name)
			assert(name == "Seats")
			return seats
		end
		function replica:FireServer(id, ...)
			assert(select("#", ...) == 0 and type(id) == "number")
			user.calls += 1
			reports:fire(user, id)
		end
		return user, boot(scripts.DeparturesClient, 123, false, replica).new(), Vault.new(1)
	end
	local a, bus, v = client()
	a.missing = true
	assert(v:merge(profile:pack(), true) and bus:update(v) == 0)
	clockOut(v, 1, 4)
	assert(bus:update(v) == 0)
	clockOut(v, 1)
	assert(bus:update(v) == 1)
	a.missing = false
	clockOut(v, 8)
	assert(bus:update(v) == 129 and a.calls == 0)
	boot(server, 123, false, {WaitForChild = function(_, name)
		assert(name == "AnteMotumDepartures")
		return remote
	end})
	assert(seats == 0 and bus:update(v) == 129 and seats == 1)
	for _ = 1, 120 do assert(bus:update(v) == 129) end
	assert(a.calls == 1)
	now += 2
	assert(bus:update(v) == 129 and a.calls == 2 and seats == 129)
	clockOut(v, 1)
	now += 5
	assert(bus:update(v) == 129 and a.calls == 2)
	local b, other, second = client()
	assert(other:update(second) == 129 and b.calls == 0)
	clockOut(second, 3)
	assert(other:update(second) == 133 and b.calls == 1 and bus:update(v) == 133)
	for _, bad in {false, "2", {}, 0, -1, 9, .5, 0/0, math.huge} do
		now += 2
		reports:fire(b, bad)
		reports:fire(b, 2)
	end
	now += 2
	reports:fire(b, 2, "extra")
	now += 2
	for _ = 1, 100 do reports:fire(b, 3) end
	assert(seats == 133 and writes == 4)
	for _, user in {a, b} do
		players.PlayerRemoving:fire(user)
		user.Parent = nil
		now += 2
		reports:fire(user, 2)
	end
	local c, late, third = client()
	assert(late:update(third) == 133 and c.calls == 0)
	for id = 1, Card.size do
		now += 2
		clockOut(third, id)
		late:update(third)
	end
	assert(seats == 255 and late:update(third) == 255 and writes == 9 and c.calls == 5)
	assert(late:atStop(254, 1) == nil)
	assert(late:atStop(255, 2) == 2 and late:atStop(255, 0) == 2)
	assert(late:atStop(255, 6) == 8 and late:atStop(255, 1) == 8)
	local _, visitor, ticket = client()
	assert(visitor:atStop(visitor:update(ticket), 0) == 0)
	print("Last Bus | personal seats, delayed replication, late join, duplicate and malformed reports, eight seats")
end
