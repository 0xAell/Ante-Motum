-- The standalone place and Studio are deliberately session-only.
local Profile = {}
Profile.__index = Profile

function Profile.new(vault, applyItem)
	local self = setmetatable({vault = vault, sent = 0}, Profile)
	if not game.GameId or game.GameId == 0 or game:GetService("RunService"):IsStudio() then return self end
	local remote = game:GetService("ReplicatedStorage"):WaitForChild("AnteMotumVault")
	self.remote = remote
	vault.status = "LOADING"
	self.connection = remote.OnClientEvent:Connect(function(tag, data)
		if tag == "loaded" and not self.ready and vault:merge(data, vault.revision == 0) then
			self.ready = true
			vault.status = "CLOUD"
			applyItem()
			self:sync()
		elseif tag == "saved" and self.ready and vault:merge(data, false) then
			if data == vault:pack() then vault.status = "CLOUD" end
		elseif tag == "offline" then
			vault.status = "SESSION"
		end
	end)
	remote:FireServer("load")
	-- A slow load must never hold up the first encounter.
	task.delay(12, function()
		if self.connection and not self.ready then vault.status = "SESSION" end
	end)
	return self
end

function Profile:sync()
	local v = self.vault
	if not self.ready or self.sent == v.revision then return end
	self.sent, v.status = v.revision, "SAVING"
	self.remote:FireServer("save", v:pack())
end

function Profile:destroy()
	if self.connection then self.connection:Disconnect() end
	self.connection, self.ready = nil, false
end
return Profile
