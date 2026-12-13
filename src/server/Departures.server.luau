-- The last bus is scenery. Anonymous client reports can light at most
-- eight seats for this server. Never read this mask for progression.
if not game.GameId or game.GameId == 0 or game:GetService("RunService"):IsStudio() then return end

local players = game:GetService("Players")
local remote = game:GetService("ReplicatedStorage"):WaitForChild("AnteMotumDepartures")
local seats = 0
local nextReport = {}
players.PlayerRemoving:Connect(function(player)
	nextReport[player] = nil
end)

remote.OnServerEvent:Connect(function(player, id, ...)
	if seats == 255 or player.Parent ~= players then return end
	local now = os.clock()
	if now < (nextReport[player] or 0) then return end
	nextReport[player] = now + 1
	if select("#", ...) ~= 0 or type(id) ~= "number" or id % 1 ~= 0 or id < 1 or id > 8 then return end
	local updated = bit32.bor(seats, bit32.lshift(1, id - 1))
	if updated == seats then return end
	seats = updated
	remote:SetAttribute("Seats", seats)
end)

-- The first replicated value also signals that the listener is ready.
remote:SetAttribute("Seats", seats)
