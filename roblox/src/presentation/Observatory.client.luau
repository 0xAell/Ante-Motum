-- The escapement and the player's timepiece share a seven-step musical cycle.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local session = ReplicatedStorage:WaitForChild("AnteMotumSession")
local feedback = session:WaitForChild("Feedback")
local player = Players.LocalPlayer
local bus = Instance.new("SoundGroup")
bus.Name = "ObservatoryAudio"
bus.Volume = 0.72
bus.Parent = SoundService

-- Use short sounds included in the Roblox client so a new place needs no asset grants.
local function voices(name, file, count)
	local pool = {}
	for i = 1, count do
		local sound = Instance.new("Sound")
		sound.Name = name
		sound.SoundId = "rbxasset://sounds/" .. file
		sound.SoundGroup = bus
		sound.Parent = bus
		pool[i] = sound
	end
	local nextVoice = 1
	return function(pitch, volume)
		local sound = pool[nextVoice]
		nextVoice = nextVoice % count + 1
		sound:Stop()
		sound.PlaybackSpeed = pitch
		sound.Volume = volume
		sound:Play()
	end
end

local chime = voices("Resonator", "volume_slider.ogg", 9)
local thump = voices("Escapement", "action_jump_land.mp3", 4)
local pulse = voices("PhaseDischarge", "action_jump.mp3", 4)
local pitches = { 0.50, 0.75, 0.63, 0.94, 0.75, 1.12, 0.84 }
local step = 0
local beat = 0

RunService.Heartbeat:Connect(function(dt)
	if session:GetAttribute("Phase") ~= "Active" then
		beat = 0
		step = 0
		return
	end
	local speed = math.clamp(session:GetAttribute("Clock") or 0, 0, 1)
	beat += dt * (0.55 + 2.7 * speed)
	if beat < 1 then return end
	beat %= 1
	step = step % #pitches + 1
	if step == 1 or step == 4 then
		thump(0.65 + speed * 0.3, 0.11)
	end
	chime(pitches[step], 0.045 + speed * 0.055)
end)

session:GetAttributeChangedSignal("Phase"):Connect(function()
	local phase = session:GetAttribute("Phase")
	if phase == "Briefing" or phase == "Victory" then
		local notes = if phase == "Victory" then {0.75, 0.94, 1.12, 1.5} else {0.75, 1.12}
		for i, note in ipairs(notes) do
			task.delay((i - 1) * 0.14, chime, note, 0.30)
		end
	elseif phase == "Defeat" then
		chime(0.63, 0.28)
		task.delay(0.23, chime, 0.42, 0.22)
	end
end)

feedback.OnClientEvent:Connect(function(kind, position)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local distance = if root and typeof(position) == "Vector3" then (position - root.Position).Magnitude else 0
	local level = 1 / (1 + distance / 45)
	if kind == "Pulse" then
		pulse(1.7, 0.23)
	elseif kind == "Parry" then
		chime(0.67, 0.36)
		task.delay(0.07, chime, 1.34, 0.22)
	elseif kind == "Charge" then
		chime(1.0, 0.25)
		task.delay(0.1, chime, 1.5, 0.24)
	elseif kind == "Hit" then
		chime(1.65, 0.24 * level)
	elseif kind == "Down" then
		chime(0.84, 0.36 * level)
		task.delay(0.08, chime, 1.26, 0.24 * level)
	elseif kind == "Hurt" then
		thump(0.48, 0.64)
	end
end)
