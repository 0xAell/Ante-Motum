-- Session preferences sit outside the simulation, the tape and the cloud save.
-- A single mix follows the player through the office and every room change.
local GuiService = game:GetService("GuiService")
local Comfort = {}
Comfort.__index = Comfort

local modes = {
	{ name = "ON", volume = .83, high = 0, threshold = -10, ratio = 2.5 },
	{ name = "SOFT", volume = .44, high = -6, threshold = -18, ratio = 4 },
	{ name = "OFF", volume = 0, high = -6, threshold = -18, ratio = 4 },
}

function Comfort:mix(index)
	local preset = modes[index]
	self.index, self.sound = index, preset.name
	self.tone.HighGain = preset.high
	self.compressor.Threshold, self.compressor.Ratio = preset.threshold, preset.ratio
	self.bus.Volume = preset.volume
end

function Comfort.new()
	local bus = Instance.new("SoundGroup")
	bus.Name = "Office of Hours"
	local tone = Instance.new("EqualizerSoundEffect")
	tone.LowGain, tone.MidGain, tone.Priority, tone.Parent = 0, 0, 1, bus
	local compressor = Instance.new("CompressorSoundEffect")
	compressor.Attack, compressor.Release, compressor.GainMakeup = .004, .16, 0
	compressor.Priority, compressor.Parent = 2, bus
	local reduced = GuiService.ReducedMotionEnabled == true
	local self = setmetatable({
		bus = bus, tone = tone, compressor = compressor, steady = reduced, system = reduced, voices = true,
	}, Comfort)
	self:mix(1)
	bus.Parent = game:GetService("SoundService")
	return self
end

-- A change in Roblox settings takes effect on the next frame. Leave a
-- local choice alone until the system value actually changes.
function Comfort:update()
	local reduced = GuiService.ReducedMotionEnabled == true
	if reduced ~= self.system then
		self.steady, self.system = reduced, reduced
	end
end

function Comfort:hasVoices()
	return self.music and self.music.speech:ready(self.music.preview~=nil)
end

-- A configured bank can finish loading after Gear closes. Let players
-- mute it before their first visit, even on a slow connection.
function Comfort:voiceState()
	if self:hasVoices() then return if self.voices then "ON" else "OFF" end
	local bank=self.music and self.music.speech.sound
	if bank and not bank.IsLoaded then return if self.voices then "LOADING" else "OFF" end
	return nil
end

function Comfort:change(action)
	if action == "soundMode" then
		self:mix(self.index % #modes + 1)
	elseif action == "motionMode" then
		self.steady = not self.steady
	elseif action == "voiceMode" and self:voiceState() then
		self.voices = not self.voices
	end
end

function Comfort:destroy()
	self.bus:Destroy()
end

return Comfort
