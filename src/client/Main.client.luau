local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local shared = ReplicatedStorage:WaitForChild("AnteMotum")
local Combat = require(shared:WaitForChild("Combat"))
local Level = require(shared:WaitForChild("Level"))
local Controls = require(script.Parent:WaitForChild("Controls"))
local Presentation = require(script.Parent:WaitForChild("Presentation"))

local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
local sim = Combat.new(Level)
local view = Presentation.new(Level, gui)
local started = false
local yaw, pitch = Level.spawn.yaw, 0
local actions = {}
local controls = Controls.new(gui, function(action)
	if not started then
		if action == "primary" or action == "start" then started = true end
		return
	end
	table.insert(actions, action)
end)

local STEP = "AnteMotumEncounter"
RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	if not camera then return end
	camera.CameraType = Enum.CameraType.Scriptable
	local move, look = controls:sample(dt, started)
	local canAdvance = started and controls:available()
	if canAdvance then
		yaw = (yaw + look.X) % (math.pi * 2)
		pitch = math.clamp(pitch - look.Y, -1.43, 1.43)
		local sine, cosine = math.sin(yaw), math.cos(yaw)
		for _, action in actions do
			if action == "retry" or (action == "primary" and (sim.phase == "won" or sim.phase == "dead")) then
				sim:reset()
				yaw, pitch = Level.spawn.yaw, 0
				sine, cosine = math.sin(yaw), math.cos(yaw)
				break
			elseif action ~= "start" then
				sim:act(action, { x = sine * math.cos(pitch), y = math.sin(pitch), z = -cosine * math.cos(pitch) })
			end
		end
		local step = view:simulationDelta(dt)
		sim:advance(step, { x = move.X * cosine - move.Y * sine, z = move.X * sine + move.Y * cosine })
	end
	table.clear(actions)
	view:render(sim, camera, yaw, pitch, dt, sim:drainEvents(), controls.device, started)
end)

-- The Roblox menu remains available even while the encounter owns the camera.
task.defer(function()
	for _, element in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Health, Enum.CoreGuiType.Chat } do
		pcall(function() StarterGui:SetCoreGuiEnabled(element, false) end)
	end
end)

script.Destroying:Connect(function()
	RunService:UnbindFromRenderStep(STEP)
	controls:destroy()
	view:destroy()
end)
