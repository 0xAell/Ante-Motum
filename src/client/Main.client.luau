local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local shared = ReplicatedStorage:WaitForChild("AnteMotum")
local Combat = require(shared:WaitForChild("Combat"))
local Levels = require(shared:WaitForChild("Levels"))
local Director = require(shared:WaitForChild("Director"))
local Replay = require(shared:WaitForChild("Replay"))
local NightShift = require(shared:WaitForChild("NightShift"))
local Controls = require(script.Parent:WaitForChild("Controls"))
local Presentation = require(script.Parent:WaitForChild("Presentation"))

local Sentinel = require(script.Parent:WaitForChild("Sentinel"))
task.defer(Sentinel.prepare)

local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
local run = Director.new(Levels, Combat, Replay, NightShift, os.time())
local actions = {}
local function enqueue(action)
	table.insert(actions, action)
end
local controls = Controls.new(gui, enqueue)
local view = Presentation.new(run.level, gui, enqueue)
local stepName = "AnteMotumEncounter"

RunService:BindToRenderStep(stepName, Enum.RenderPriority.Camera.Value + 1, function(delta)
	local camera = workspace.CurrentCamera
	if not camera then return end
	camera.CameraType = Enum.CameraType.Scriptable
	local focused = controls:available()
	local dt = if focused then math.min(delta, 0.20) else 0
	local playing = run.mode == "play"
	local move, look, flow, low = controls:sample(dt, playing, run.level.volley)
	if not focused then table.clear(actions) end
	local oldLevel = run.level
	local frame, events = run:step(dt, view:simulationDelta(dt), move.X, move.Y, look.X, look.Y, flow,
		actions, low, controls.trigger ~= nil)
	table.clear(actions)
	if not playing or run.mode ~= "play" or run.age == 0 and run.sim.worldTime == 0 then controls.trigger = nil end
	-- Input can arrive between frames. Hand it to the new screen immediately.
	if playing ~= (run.mode == "play") then controls:setActive(run.mode == "play") end
	if oldLevel ~= run.level then
		view:destroy()
		view = Presentation.new(run.level, gui, enqueue)
	end
	view:render(frame, camera, frame.yaw or run.yaw, frame.pitch or run.pitch, dt, events, controls.device, run)
end)

task.defer(function()
	for _, element in { Enum.CoreGuiType.Backpack, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.Health, Enum.CoreGuiType.Chat } do
		pcall(function() StarterGui:SetCoreGuiEnabled(element, false) end)
	end
end)

script.Destroying:Connect(function()
	RunService:UnbindFromRenderStep(stepName)
	controls:destroy()
	view:destroy()
	Sentinel.clear()
end)
