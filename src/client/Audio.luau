-- Short, locally packaged carriers. Voices share a fixed pool of spatial emitters.
local Audio = {}
Audio.__index = Audio

local carriers = {
	knock = { file = "action_jump_land.mp3", attack = 0.037, voices = 4 },
	crack = { file = "impact_explosion_03.mp3", attack = 0.043, voices = 3 },
	glass = { file = "volume_slider.ogg", attack = 0, voices = 5 },
}

function Audio.new(parent)
	local self = setmetatable({ banks = {}, cursor = {} }, Audio)
	for kind, sample in pairs(carriers) do
		local bank = {}
		self.banks[kind] = bank
		self.cursor[kind] = 0
		for _ = 1, sample.voices do
			local origin = Instance.new("Part")
			origin.Name = "AudioOrigin"
			origin.Size = Vector3.new(0.1, 0.1, 0.1)
			origin.Anchored = true
			origin.Transparency = 1
			origin.CanCollide = false
			origin.CanQuery = false
			origin.CanTouch = false
			origin.Parent = parent
			local sound = Instance.new("Sound")
			sound.Name = kind
			sound.SoundId = "rbxasset://sounds/" .. sample.file
			sound.RollOffMode = Enum.RollOffMode.InverseTapered
			sound.RollOffMinDistance = 7
			sound.RollOffMaxDistance = 80
			sound.Parent = origin
			table.insert(bank, { origin = origin, sound = sound, remaining = 0 })
		end
	end
	return self
end

function Audio:note(kind, position, pitch, gain, duration, bend)
	local bank = self.banks[kind]
	local index = self.cursor[kind] % #bank + 1
	self.cursor[kind] = index
	local voice = bank[index]
	voice.origin.Position = position
	voice.remaining = duration
	voice.duration = duration
	voice.pitch = pitch
	voice.bend = bend
	voice.gain = gain
	voice.sound:Stop()
	voice.sound.PlaybackSpeed = pitch
	voice.sound.Volume = gain
	voice.sound:Play()
	voice.sound.TimePosition = carriers[kind].attack
end

function Audio:update(dt)
	for _, bank in pairs(self.banks) do
		for _, voice in ipairs(bank) do
			if voice.remaining > 0 then
				voice.remaining = math.max(0, voice.remaining - dt)
				local envelope = voice.remaining / voice.duration
				if envelope == 0 then
					voice.sound:Stop()
				else
					voice.sound.Volume = voice.gain * envelope * envelope
					voice.sound.PlaybackSpeed = voice.pitch + voice.bend * (1 - envelope)
				end
			end
		end
	end
end

function Audio:reset()
	for _, bank in pairs(self.banks) do
		for _, voice in ipairs(bank) do
			voice.remaining = 0
			voice.sound:Stop()
		end
	end
end

return Audio
