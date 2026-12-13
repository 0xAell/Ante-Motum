-- Short, locally packaged carriers. Voices share a fixed pool of spatial emitters.
local Audio = {}
Audio.__index = Audio

local carriers = {
	click = { file = "action_footsteps_plastic.mp3", attack = 1.228, voices = 3, gain = 3.8, bands = {-9, 4, 6} },
	cloth = { file = "action_get_up.mp3", attack = .106, voices = 1, gain = 3.3, bands = {-8, 0, 1} },
	knock = { file = "action_jump_land.mp3", attack = 0.037, voices = 4, gain = 2.6, bands = {5, 2, -5} },
	reflection = { file = "impact_explosion_03.mp3", attack = .731, voices = 6, gain = 1.5, bands = {3,-3,-14} },
	edge = { file = "impact_explosion_03.mp3", attack = .213, voices = 2, gain = 1.08, bands = {-32, 4, 9} },
	wash = { file = "impact_explosion_03.mp3", attack = .452, voices = 3, gain = 1.03, bands = {-7, 3, 5} },
	crack = { file = "impact_explosion_03.mp3", attack = 0.043, voices = 3, gain = 0.72, bands = {0, -1, -3} },
	glass = { file = "volume_slider.ogg", attack = 0, voices = 5, gain = 0.95, bands = {-12, -2, 3} },
	grit = { file = "impact_water.mp3", attack = 0.073, voices = 3, gain = 0.76, bands = {-22, -6, 2} },
	ring = { file = "volume_slider.ogg", attack = 0.025, voices = 8, gain = 1.1, bands = {-20, 0, 3} },
	air = { file = "action_falling.ogg", attack = 1.15, voices = 3, gain = 6.5, bands = {0, 6, 4} },
	tone = { file = "volume_slider.ogg", attack = 0.015, voices = 3, gain = 1.1, bands = {2, -2, -14} },
}

local function filter(sound, bands)
	local eq = Instance.new("EqualizerSoundEffect")
	eq.LowGain, eq.MidGain, eq.HighGain = bands[1], bands[2], bands[3]
	eq.Parent = sound
end

function Audio.new(parent)
	local self = setmetatable({ banks = {}, cursor = {}, rate = 1, paused = {} }, Audio)
	-- One continuous, non-spatial layer follows the room's clock, even during Flow.
	local wind = Instance.new("Sound")
	wind.Name = "ClockWind"
	wind.Looped = true
	wind.SoundId = "rbxasset://sounds/" .. carriers.air.file
	wind.Volume = 0
	filter(wind, {3, -1, -8})
	wind.Parent = parent
	self.wind, self.pressure = wind, 0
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
			filter(sound, sample.bands)
			sound.Parent = origin
			table.insert(bank, { origin = origin, sound = sound, remaining = 0 })
		end
	end
	return self
end

local function volume(voice, envelope)
	local ramp=if voice.soft then math.min(1, (1-envelope)*12) else 1
	return voice.gain * envelope * envelope * ramp
end

local function soundVoice(voice, offset, rate)
	local envelope = math.max(0, 1 - offset / voice.duration)
	voice.remaining = voice.duration * envelope
	if envelope == 0 then return end
	local sound = voice.sound
	sound.PlaybackSpeed = (voice.pitch + voice.bend * (1 - envelope)) * rate
	sound.Volume = volume(voice,envelope)
	sound:Play()
	sound.TimePosition = voice.start + offset * voice.pitch
end

function Audio:note(kind, position, pitch, gain, duration, bend, delay)
	gain *= carriers[kind].gain
	local bank = self.banks[kind]
	local index = self.cursor[kind] % #bank + 1
	self.cursor[kind] = index
	local voice = bank[index]
	voice.origin.Position = position
	voice.remaining, voice.delay = 0, delay or 0
	voice.duration = duration
	voice.soft = kind=="reflection" or kind=="wash"
	voice.start = carriers[kind].attack
	if kind=="edge" or kind=="wash" then voice.start+=.047*(index-1) end
	voice.pitch = pitch
	voice.bend = bend
	voice.gain = gain
	voice.sound:Stop()
	if voice.delay == 0 then soundVoice(voice, 0, self.rate) end
end

-- The transient, low body, escaping air and pitched tail are separate
-- voices. Frame identity stays audible when the light is off-screen.
local registers = {
	[0] = {1.92, 1.22, 3.05, .11},
	{2.26, 1.42, 3.61, .085},
	{1.23, .78, 1.83, .19},
	{1.76, 1.04, 2.42, .14},
	{1.38, .86, 2.07, .17},
	{1.016, .68, 1.61, .265},
}

-- Two quiet returns from the sides of the room. Use a softer region of
-- the sample, decorrelate left and right, and leave the center dry.
function Audio:reflections(position, direction, event)
	if not event.left or not event.right then return end
	local side = Vector3.new(-direction.Z,0,direction.X)
	side = if side.Magnitude<.001 then Vector3.xAxis else side.Unit
	local frame = event.frame or 0
	local duration = if event.overprint then .362 else registers[frame][4]*1.74
	local level = if event.overprint then .163 elseif frame==5 then .182 elseif frame==1 then .079 else .115
	-- Three pairs rotate through the pool. Limit the longest tail on
	-- the fastest roll so it fades out before a pair is needed again.
	local window = if frame==1 then .185 elseif frame==3 then .28 elseif frame==0 then .35 else .60
	local pitch = .86+registers[frame][2]*.37
	for sign=-1,1,2 do
		local distance = if sign<0 then event.left else event.right
		local width = math.min(7,distance)
		local delay = .014 + distance*.0021 + (if sign>0 then .007 else 0)
		local tail = math.min(window-delay,duration+math.min(.07,distance*.0021))
		local gain = level/(1+.021*distance)
		self:note("reflection",position+side*(sign*width),pitch+.089*sign,gain,tail,-.36,delay)
	end
end

-- Score the movement from actual hand ticks. A pause suspends each
-- sound and a silent seek never schedules the rest of the phrase.
function Audio:windingCue(position,stage)
	if stage==0 then
		self:note("cloth",position,.82,.32,.29,.32)
		self:note("tone",position,.79,.26,.36,.49)
	elseif stage==1 then
		self:note("knock",position,1.26,.46,.16,-.42)
		self:note("air",position,1.55,.27,.47,.93)
		self:note("ring",position,1.35,.24,.26,.68)
	elseif stage<=4 then
		local k=({1.61,2.03,2.42})[stage-1]
		self:note("click",position,k,.48,.092,-.36)
		self:note("ring",position,k,.34,.31,-.035,.017)
		self:note("tone",position,k*.5,.39,.32,-.026,.021)
	elseif stage==5 then
		self:note("knock",position,.7,.54,.23,-.26)
		self:note("glass",position,2.06,.38,.28,-.81,.012)
		self:note("air",position,2.35,.33,.31,-1.5,.01)
	else
		self:note("click",position,1.86,.36,.1,-.57)
		self:note("ring",position,3.22,.25,.36,-.09,.021)
	end
end

function Audio:focus(position, enter, frame)
	-- Match the weight of the lift to the voice of the equipped frame.
	local weight = registers[frame][2] / registers[0][2]
	self:note("cloth",position,(if enter then 1.19 else .89)*math.sqrt(weight),.14,.155,-.24)
end

function Audio:aligned(position, frame)
	local r = registers[frame]
	self:note("click",position,.64 + .53*r[1],.26,.064,-.27)
	-- A short glass overtone settles on the two magnified towers.
	if frame==2 or frame==4 then
		self:note("glass",position,r[3],.105,.119,-.13)
	end
end

function Audio:release(position, frame, bank, focused, id, cells)
	local r = registers[frame or 0]
	-- Vary the texture slightly without advancing the simulation RNG. A
	-- replay of the same shot always gets the same tuning and return tick.
	local pitch = 1 + (((id or 0)*13)%11-5)*.006
	local tail = if bank then 1.78 else r[3]
	-- A short bright front, a slower low note and a wide textured decay.
	-- Leave space between successive strikes even on a 15 Hz Spindle.
	local rate=if bank then 1.43 else r[1]
	local duration=r[4]
	local tap=if frame==1 then .18 elseif frame==5 then .33 else .258
	self:note("edge",position,(2.14+rate*.88)*pitch,tap,math.min(.076,duration*.6),-1.36)
	self:note("crack",position,rate*.78*pitch,.46,duration*1.17,-.34)
	self:note("wash",position,(.81+rate*.25)*pitch,if frame==1 then .132 else .21,
		math.min(.41,duration*1.86),-.31,math.min(.054,duration*.27))
	self:note("knock", position, r[2]*pitch, if focused then .37 else .3, r[4] * .94, -.32)
	self:note("ring", position, tail*pitch, .091, r[4] * 1.2, -.28, .012)
	local low=cells and cells<=2
	self:note("click",position,(if low then 2.7 else 1.52)*pitch,if low then .36 else .225,.073,-.29,r[4]*.31)
	if low and cells>0 then
		self:note("click",position,if cells==1 then 3.14 else 2.62,.29,.059,-.53,r[4]*.64)
	end
	self:note("glass", position, 1.8+r[2], if focused then .115 else .085, .054, -.72, r[4]*.49)
	self:note("air", position, 2.57, if frame == 1 then .064 else .098, r[4] * 1.46, -1.24, .029)
	if frame == 5 then
		self:note("grit",position,1.84,.32,.112,-.58,.014)
		self:note("tone",position,.78,.31,.265,-.535,.036)
		self:note("knock",position,1.76,.21,.092,-.4,.124)
	elseif frame == 2 or frame == 4 then
		self:note("grit", position, 1.38, .176, .076, -.46, .055)
	elseif frame == 3 then
		self:note("tone", position, tail * .75, .17, .12, .14, .032)
	end
end

-- Tie the arrival of the upper note to the passing side. A long freeze
-- before the crossing cannot play the accent early.
function Audio:dodge(position, over, under)
	local pitch=if over then 2.34 elseif under then 1.38 else 1.82
	self:note("air",position,3.1,.33,.21,-1.9)
	self:note("glass",position,pitch,.25,.15,-.41)
	self:note("ring",position,pitch*1.5,.35,.36,.15,.041)
	self:note("tone",position,.87,.22,.18,.65,.083)
end

-- Use the same position on the dial as the hand animation. An instant
-- refill, a frozen hand or a replay cut cannot leave a delayed latch.
function Audio:cycle(position,duration,frame)
	self.dial={position=position,duration=duration,frame=frame or 0,progress=0}
end

function Audio:turn(sim)
	local dial=self.dial
	if not dial then return end
	if sim.ammo~=0 or sim.chord==3 or sim.weapon=="noon" then self.dial=nil return end
	local progress=1-(sim.reload or sim.refill/dial.duration)
	local prev=dial.progress
	if progress<=prev then return end
	dial.progress=progress
	local frame,p=dial.frame,dial.position
	local r=registers[frame]
	if prev<.13 and progress>=.13 then
		self:note("grit",p,1.12+.41*r[1],.24,.13,-.81)
		self:note("air",p,.87+.17*r[2],.43,dial.duration*.58,.49*r[2])
		self:note("cloth",p,.68,.215,dial.duration*.47,.68)
	end
	if prev<.38 and progress>=.38 then
		if frame==1 then
			self:note("click",p,2.48,.24,.073,-.37)
		elseif frame==2 then
			self:note("ring",p,1.86,.28,.22,-.05)
		elseif frame==3 then
			self:note("ring",p,2.06,.22,.24,.17)
			self:note("glass",p,3.09,.16,.22,.26)
		elseif frame==4 then
			self:note("air",p,1.42,.32,dial.duration*.43,1.34)
		else
			self:note("click",p,1.61,.21,.084,-.37)
		end
	end
	if frame==1 and prev<.515 and progress>=.515 then self:note("click",p,3.16,.29,.061,-.48) end
	if prev<.78 and progress>=.78 then self:note("knock",p,r[2]*1.14,.33,.105,-.48) end
	if progress>=.83 then
		self:note("glass",p,r[3]*1.05,.135,.092,-.31)
		self:note("click",p,1.56*r[2],.36,.107,-.58)
		self.dial=nil
	end
end

function Audio:award(position, grade, bonus)
	self:note("glass", position, 2.83, .17, .11, -.6)
	self:note("tone", position, .86, .38, .37, .036)
	self:note("ring", position, 1.72, .24, .27, .08, .048)
	self:note("ring", position, 2.15, .27, .33, .048, .104)
	if grade >= 2 then self:note("ring", position, 2.58, .24, .37, .02, .162) end
	if grade == 3 or bonus then self:note("ring", position, 3.44, .195, .53, -.075, .221) end
end

-- Start with a broad crackle, then separate the small falling pieces in space and time.
-- The pool owns the delayed notes so none can spill into the next attempt.
function Audio:fracture(position, pane)
	local scale = if pane then 1 else 0.65
	self:note("grit", position, if pane then 1.4 else 1.88, 0.52 * scale, 0.26, -0.65)
	self:note("ring", position + Vector3.new(0.42, 0, 0), 3.75, 0.27 * scale, 0.15, -0.36, 0.045)
	self:note("ring", position - Vector3.new(0.83, 0.3, 0), 2.55, 0.24 * scale, 0.16, -0.12, 0.082)
	self:note("ring", position + Vector3.new(1.1, -0.6, 0), 3.12, 0.16 * scale, 0.15, 0.20, 0.148)
	if pane then self:note("ring", position, 1.92, 0.13, 0.19, -0.22, 0.24) end
end

-- The second crack belongs to the room clock. Hold it through an
-- arbitrarily long freeze and only play it as the shell separates.
function Audio:separate(position, grounded)
	if grounded then
		self:note("knock",position,.62,.49,.219,-.32)
		self:note("grit",position,1.23,.24,.166,-.34,.036)
		self:note("ring",position+Vector3.new(.8,0,-.3),2.36,.14,.15,-.29,.086)
	else
		self:note("knock", position, 1.45, .15, .106, -.38)
	end
	self:note("grit", position, 2.29, .38, .17, -.59)
	self:note("ring", position, 3.22, .23, .14, -.46, .017)
end

-- One spatial accent for the loudest landing in a short cluster.
function Audio:land(position, speed)
	local gain = math.min(0.15, 0.008 * speed)
	self:note("ring", position, 2.95 - 0.032 * speed, gain, 0.13, -0.32)
	self:note("knock", position, 1.84, gain * 0.45, 0.082, -0.23)
end

local function suspend(self, sound)
	if not sound.Playing then return end
	sound:Pause()
	table.insert(self.paused, sound)
end

function Audio:update(dt, clock, rate)
	if dt <= 0 then
		if not self.frozen then
			suspend(self, self.wind)
			for _, bank in self.banks do
				for _, voice in bank do suspend(self, voice.sound) end
			end
			self.frozen = true
		end
		self.wind.Volume = 0
		return
	end
	if self.frozen then
		for _, sound in self.paused do sound:Resume() end
		table.clear(self.paused)
		self.frozen = false
	end
	self.rate = rate
	local pressure = self.pressure + (clock - self.pressure) * (1 - math.exp(-dt * 15))
	if pressure < 0.002 then
		if self.pressure > 0 then self.wind:Stop() end
		pressure = 0
	elseif self.pressure == 0 then
		self.wind:Play()
	end
	self.pressure = pressure
	self.wind.Volume = pressure * 0.9
	self.wind.PlaybackSpeed = (0.34 + pressure * 0.64) * rate
	for _, bank in pairs(self.banks) do
		for _, voice in ipairs(bank) do
			if voice.delay and voice.delay > 0 then
				voice.delay -= dt
				if voice.delay <= 0 then soundVoice(voice, -voice.delay, rate) end
			elseif voice.remaining > 0 then
				voice.remaining = math.max(0, voice.remaining - dt)
				local envelope = voice.remaining / voice.duration
				if envelope == 0 then
					voice.sound:Stop()
				else
					voice.sound.Volume = volume(voice,envelope)
					voice.sound.PlaybackSpeed = (voice.pitch + voice.bend * (1 - envelope)) * rate
				end
			end
		end
	end
end

-- The note progression lives on the simulation clock. Holding still lets the last note decay.
local score = {
	{ 0, 7, 12, 3, 0, 10, 7, 3 },
	{ 0, 0, 3, 7, -5, 5, 3, 7 },
	{ 12, 7, 3, 14, 7, 10, 5, 3 },
	{ 0, 3, 7, 10, 12, 10, 7, 2 },
	{ 12, 7, 0, 2, 3, 10, 7, -5 },
	{ 0, 3, 7, 14, 10, 7, 15, 12 },
	{ -5, 2, 7, 9, 0, 7, 14, 9 },
	{ 2, 9, 14, 17, 5, 9, 12, 9 },
}

function Audio:score(position, time, room, wave)
	if self.express then room = 8 elseif self.skyline then room = 7 end
	local beat = math.floor(time * (1.65 + room * 0.14))
	if beat == self.beat then return end
	self.beat = beat
	if self.express then
		-- Pairs of wheels crossing each expansion joint. The wind
		-- and wheel rhythm stop advancing with the rest of the car.
		local joint=if beat%2==0 then -1 else 1
		local seat=position+Vector3.new(3*joint,-1,1)
		self:note("knock",seat,.89,.105,.13,-.21)
		self:note("knock",seat,1.05,.075,.084,-.23,.073)
	end
	local notes = score[room]
	local pitch = 0.36 * 2 ^ (notes[beat % #notes + 1] / 12)
	local accent = beat % 4 == 0
	if wave >= 2 or beat % 2 == 0 then
		self:note("tone", position, pitch, if accent then 0.22 else 0.105, 0.81, -0.024)
	end
	if accent or wave == 3 then
		self:note("knock", position, 0.43, if accent then 0.18 else 0.09, 0.24, -0.16)
	end
end

function Audio:reset()
	self.dial=nil
	self.beat = nil
	table.clear(self.paused)
	self.frozen = false
	self.pressure = 0
	self.wind:Stop()
	self.wind.Volume = 0
	for _, bank in pairs(self.banks) do
		for _, voice in ipairs(bank) do
			voice.remaining, voice.delay = 0, 0
			voice.sound:Stop()
		end
	end
end

return Audio
