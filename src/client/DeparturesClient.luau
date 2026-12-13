-- Read only clock-out receipts issued during play. Loading Personnel,
-- changing a pin or replaying a case cannot fill extra seats.
local DeparturesClient = {}
DeparturesClient.__index = DeparturesClient

function DeparturesClient.new()
	local hosted = game.GameId and game.GameId > 0 and not game:GetService("RunService"):IsStudio()
	return setmetatable({
		storage = if hosted then game:GetService("ReplicatedStorage") else nil,
		personal = 0, sent = 0, nextReport = 0,
	}, DeparturesClient)
end

function DeparturesClient:update(vault)
	local receipt = vault.receipt
	if receipt ~= self.receipt then
		self.receipt = receipt
		local id = receipt and receipt.id
		if type(id) == "number" and id % 1 == 0 and id >= 1 and id <= 8 then
			self.personal = bit32.bor(self.personal, bit32.lshift(1, id - 1))
		end
	end
	if not self.storage then return self.personal end
	-- Never stall a frame or require a handshake. The two masks retain
	-- pending seats if the remote replicates after a player clocks out.
	local remote = self.remote or self.storage:FindFirstChild("AnteMotumDepartures")
	if not remote then return self.personal end
	self.remote = remote
	local seats = remote:GetAttribute("Seats")
	if type(seats) ~= "number" or seats % 1 ~= 0 or seats < 0 or seats > 255 then return self.personal end
	local pending = bit32.band(self.personal, bit32.bnot(bit32.bor(self.sent, seats)))
	if pending ~= 0 and os.clock() >= self.nextReport then
		local index = bit32.countrz(pending)
		self.sent = bit32.bor(self.sent, bit32.lshift(1, index))
		self.nextReport = os.clock() + 2
		remote:FireServer(index + 1)
	end
	return bit32.bor(self.personal, seats)
end

-- Each visitor gets to see the departure once. The view is rebuilt
-- whenever the player returns, so keep the clock with their ticket.
function DeparturesClient:atStop(mask, dt)
	if mask ~= 255 then return nil end
	self.elapsed = math.min(8, (self.elapsed or 0) + dt)
	self.departed = self.elapsed >= 6
	return self.elapsed
end

return DeparturesClient
