-- The custom reel and the built-in fallback share the same event pool.
-- Give the leading transient to the player's hands. A dense cluster of
-- high notes or fragments shares a softer, separate part of the mix.
local Cues = require(script.Parent:WaitForChild("Cues"))
local Audio = {}
Audio.__index = Audio

local carriers = {
	click = { file = "action_jump_land.mp3", attack = .041, voices = 3, gain = 1.97, bands = {-7, 1, -1} },
	paper = { file = "action_get_up.mp3", attack = .134762, voices = 4, gain = 2.5, bands = {-24, 2, 3} },
	cloth = { file = "action_get_up.mp3", attack = .106, voices = 1, gain = 3.3, bands = {-8, 0, 1} },
	knock = { file = "action_jump_land.mp3", attack = .037, voices = 4, gain = 2.35, bands = {3, 1, -6} },
	-- Player attacks have their own voices. A multi-hit shatter or
	-- several enemies firing together cannot take a shot's tail away.
	body = { file = "impact_explosion_03.mp3", attack = .047914, voices = 3, gain = .51, bands = {0,0,-5} },
	edge = { file = "impact_explosion_03.mp3", attack = .064218, voices = 3, gain = .53, bands = {-30,1,2} },
	wash = { file = "impact_water.mp3", attack = .058345, voices = 4, gain = .61, bands = {-20,-3,1}, swell = .026 },
	latch = { file = "action_jump_land.mp3", attack = .058, voices = 3, gain = 2.13, bands = {-9,2,0} },
	reflection = { file = "impact_explosion_03.mp3", attack = .842, voices = 6, gain = 1.1, bands = {-7,0,-3}, swell = .038 },
	bloom = { file = "impact_explosion_03.mp3", attack = .944, voices = 3, gain = .81, bands = {-9,0,-2}, swell = .079 },
	strike = { file = "action_jump.mp3", attack = .087347, voices = 2, gain = 1.92, bands = {-14,-4,2} },
	stream = { file = "action_falling.ogg", voices = 1, bands = {-9,3,0} },
	-- World sounds, hand motions and musical cues.
	crack = { file = "impact_explosion_03.mp3", attack = .047914, voices = 3, gain = .51, bands = {-2,-2,-3} },
	glass = { file = "volume_slider.ogg", attack = .006, voices = 4, gain = .30, bands = {-14,-2,0} },
	grit = { file = "impact_water.mp3", attack = .060249, voices = 4, gain = .54, bands = {-20,-4,0} },
	ring = { file = "volume_slider.ogg", attack = .032604, voices = 7, gain = .36, bands = {-16,-4,-2} },
	air = { file = "action_falling.ogg", attack = 1.15, voices = 3, gain = 5.8, bands = {0, 4, 0} },
	tone = { file = "volume_slider.ogg", attack = .015188, voices = 3, gain = .42, bands = {1, -4, -12} },
}

-- The four cuts keep the variation tied to shot ID across replay.
local edgeCuts = {0, .012313, .025941, .037596}
-- Weight simultaneous voices by family. A very short memory covers
-- contacts split across adjacent render frames as well as same-frame fans.
local density = {knock=.36, grit=.75, glass=.5, crack=.82, ring=.39,
	click=.42, latch=.26, air=.31, strike=.43, body=.54, edge=.72, wash=.4}

local function filter(sound, bands)
	local eq = Instance.new("EqualizerSoundEffect")
	eq.LowGain, eq.MidGain, eq.HighGain = bands[1], bands[2], bands[3]
	eq.Parent = sound
	return eq
end

function Audio.new(parent,comfort)
	local self = setmetatable({ banks = {}, cursor = {}, takes = {}, music = comfort and comfort.music, recent = {}, rate = 1, paused = {} }, Audio)
	-- One continuous, non-spatial layer follows the room's clock, even during Flow.
	local wind = Instance.new("Sound")
	if comfort then wind.SoundGroup = comfort.bus end
	wind.Name = "ClockWind"
	wind.Looped = true
	wind.SoundId = "rbxasset://sounds/" .. carriers.air.file
	wind.Volume = 0
	filter(wind, {3, -1, -8})
	wind.Parent = parent
	self.wind, self.pressure, self.stream = wind, 0, 0
	self.diffuse, self.windLevel = 0, 0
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
			if comfort then sound.SoundGroup = comfort.bus end
			sound.Name = kind
			sound.Looped = kind=="stream"
			sound.SoundId = "rbxasset://sounds/" .. sample.file
			sound.RollOffMode = Enum.RollOffMode.InverseTapered
			sound.RollOffMinDistance = 7
			sound.RollOffMaxDistance = 80
			local eq=filter(sound, sample.bands)
			sound.Parent = origin
			table.insert(bank, { origin = origin, sound = sound, eq = eq, kind = kind, remaining = 0 })
		end
	end
	return self
end

-- The recordings carry the decay of a tiled room. Give the tail space to
-- die away and keep pitched confirmations in tune as their voices fade.
local linger = {glass=1.85, grit=1.69, ring=1.8, tone=1.52, crack=1.79,
	wash=1.42, reflection=1.3, edge=1.19, latch=1.42, knock=1.26, paper=1.21}
-- Preserve the first 24 ms of contact. Only the loose material then
-- slows with the office. Integrate the changing rate so a hitch, or
-- the end of a scheduled delay, consumes the same amount of the tail.
local function materialTime(voice,age,dt,target)
	local from=voice.materialRate
	if not from or from==target then return dt*(from or 1) end
	local dry=math.clamp(.024-age,0,dt)
	local wet=dt-dry
	local k=if target<from then 21 else 12
	local change=(target-from)*(1-math.exp(-wet*k))
	voice.materialRate=from+change
	return dry+target*wet-change/k
end

local function volume(voice, envelope)
	local ramp = if voice.swell then math.min(1,(1-envelope)*voice.duration/voice.swell) else 1
	local fade = if voice.swell then envelope * (1.36 - .36*envelope) else envelope * envelope
	-- A longer decay should spread the same energy over more time.
	return voice.gain * fade * ramp * (if voice.materialRate then math.sqrt(voice.materialRate) else 1)
end

local function soundVoice(self, voice, offset, rate)
	local envelope = math.max(0, 1 - offset / voice.duration)
	voice.remaining = voice.duration * envelope
	if envelope == 0 then return end
	-- Count notes when they actually sound. A chord scheduled on one
	-- frame can ring out across several beats without ducking itself.
	local kind = voice.kind
	local weight = density[kind]
	if weight then
		local count = self.recent[kind] or 0
		voice.gain /= 1 + weight * count
		self.recent[kind] = math.min(6, count + 1)
	end
	local sound = voice.sound
	sound.PlaybackSpeed = (voice.pitch + voice.bend * (1 - envelope)) * rate * (voice.materialRate or 1)
	sound.Volume = volume(voice,envelope)
	local start = voice.start + offset * (voice.pitch + .5 * voice.bend * (1 - envelope))
	if voice.preview then
		voice.at,voice.prevL,voice.prevR=start,nil,nil
	else
		sound.TimePosition=start
		sound:Play()
	end
end

function Audio:note(kind, position, pitch, gain, duration, bend, delay, variation)
	if self.frozen then return end
	local sample = carriers[kind]
	local bank = self.banks[kind]
	local index = self.cursor[kind] % #bank + 1
	self.cursor[kind] = index
	local voice = bank[index]
	voice.origin.Position = position
	voice.remaining, voice.delay = 0, delay or 0
	voice.duration = duration
	voice.materialRate = if kind=="paper" then 1 else nil
	voice.swell = sample.swell
	local sound = voice.sound
	sound:Stop()
	local music = self.music
	local asset = music and music:asset("Materials")
	voice.preview = music and music.preview or nil
	if voice.preview or asset then
		local cue = Cues[kind]
		local take = self.takes[kind] or 0
		self.takes[kind] = (take+1)%cue[2]
		local slot = cue[1]+take
		voice.duration *= linger[kind] or 1
		if kind=="ring" or kind=="tone" then bend*=.31 end
		voice.start = 2*slot+.04
		pitch, bend, gain = pitch*cue[3], bend*cue[3], gain*cue[4]
		if not voice.preview then
			-- A frame hitch must never play the next effect on the reel.
			if sound.SoundId~=asset then sound.SoundId=asset end
			voice.imported=true
			voice.eq.Enabled=false
			sound.PlaybackRegionsEnabled=true
			sound.PlaybackRegion=NumberRange.new(2*slot,2*slot+1.96)
		end
	else
		if voice.imported then
			voice.eq.Enabled=true
			sound.PlaybackRegionsEnabled=false
			sound.SoundId="rbxasset://sounds/"..sample.file
			voice.imported=nil
		end
		voice.start = sample.attack + (variation or 0)
		gain *= sample.gain
	end
	voice.pitch = math.max(.06,pitch)
	voice.bend = math.max(.06 - voice.pitch,bend)
	voice.gain = gain
	if voice.delay == 0 then soundVoice(self, voice, 0, self.rate) end
	return voice
end

-- Select the actual pieces in flight. The same sound bank also plays
-- short acknowledgements and hand movements which must stay in tune.
local function loose(self,...)
	local voice=self:note(...)
	if voice then voice.materialRate=1 end
end

-- The hand, sight and shot all use the same register. The longest
-- layer is the diffuse wake, which can overlap the next attack.
local registers = {
	[0] = { speed=1.36, weight=1.22, key=3.05, tail=.342, attack=2.47 }, -- Origin
	{ speed=2.08, weight=1.42, key=3.61, tail=.22, attack=3.94 }, -- Spindle
	{ speed=1.04, weight=.78, key=1.83, tail=.53, attack=3.96 }, -- Meridian
	{ speed=1.51, weight=1.04, key=2.42, tail=.35, attack=3.42 }, -- Vesper
	{ speed=1.15, weight=.86, key=2.07, tail=.384, attack=1.93 }, -- Eclipse
	{ speed=.73, weight=.68, key=1.61, tail=.61, attack=2.96 }, -- Noon
	{ speed=1.61, weight=1.16, key=2.74, tail=.251, attack=3.05 }, -- Cadence
}

-- Two quiet returns from the sides of the room. Use a softer region of
-- the sample, decorrelate left and right, and leave the center dry.
function Audio:reflections(position, direction, event)
	if not event.left or not event.right then return end
	local side = Vector3.new(-direction.Z,0,direction.X)
	side = if side.Magnitude<.001 then Vector3.xAxis else side.Unit
	local frame = if event.gun=="noon" then 5 else event.frame or 0
	local duration = registers[frame].tail + (if event.overprint then .12 else .048)
	local level = if event.overprint then .179 elseif frame==5 then .186 elseif frame==1 then .104 else .133
	-- Three pairs rotate through the pool. Limit the longest tail on
	-- the fastest roll so it fades out before a pair is needed again.
	local window = if frame==6 then .27 elseif frame==1 then .185 elseif frame==3 then .28 elseif frame==0 then .35 elseif frame==4 then .36 elseif frame==2 then .435 else .68
	local pitch = 1.05+registers[frame].weight*.53
	for sign=-1,1,2 do
		local distance = if sign<0 then event.left else event.right
		local width = math.min(7,distance)
		local delay = .014 + distance*.0021 + (if sign>0 then .007 else 0)
		local tail = math.min(window-delay,duration+math.min(.07,distance*.0021))
		local gain = level/(1+.021*distance)
		self:note("reflection",position+side*(sign*width),pitch+.089*sign,gain,tail,-.48,delay,.12*(1+sign))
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

-- A planted heel sounds on the floor. A softer tap follows at wrist
-- height only when the player is carrying a loose frame at a run.
function Audio:stride(eye,right,index,gait,carry,frame)
	local side=if index%2==0 then 1 else -1
	local foot=eye+right*(.63*side)-Vector3.yAxis*(.65+1.15*gait)
	local level=.05+.15*gait
	self:note("knock",foot,.91+.065*side,level,.139,-.31)
	self:note("grit",foot,1.76-.19*side,.29*level,.107,-.53,.026)
	if carry>.42 then
		local pitch=registers[frame].weight
		self:note("click",eye-right*(side*.36),.76+.47*pitch,.084*carry,.092,-.24,.059)
	end
end

-- The case crosses the lower edge at 39%. Center the second contact
-- on the palm closing. Shorter draws compress the sounds with the pose.
function Audio:exchange(position, frame, ticks)
	self.dial=nil
	local r=registers[frame]
	local t=ticks/120
	self:note("cloth",position,.49+.39*r.speed,.23,t*.75,-.32)
	self:note("latch",position,1.53*r.weight,.21,.073,-.45,t*.18,.012)
	self:note("knock",position,.82+.41*r.speed,.32,.11,-.38,t*.69)
	self:note("click",position,.73*r.key,.28,.076,-.21,t*.81,.008)
	self:note("ring",position,r.key,.115,.118,-.07,t*.87)
end

-- Resolve the two signature pitches in the order the hits landed.
function Audio:duet(position,first,second)
	local a,b=registers[first].key,registers[second].key
	self:note("glass",position,a*.69,.37,.26,-.13,.046)
	self:note("tone",position,b*.62,.43,.35,.08,.115)
	self:note("ring",position,math.sqrt(a*b),.38,.41,.19,.168)
end

function Audio:focus(position, enter, frame)
	-- Match the weight of the lift to the voice of the equipped frame.
	local weight = registers[frame].weight / registers[0].weight
	self:note("cloth",position,(if enter then 1.19 else .89)*math.sqrt(weight),.14,.155,-.24)
end

function Audio:aligned(position, frame)
	local r = registers[frame]
	self:note("click",position,.42 + .43*r.speed,.165,.096,-.27)
	self:note("knock",position,.7+.28*r.weight,.155,.14,-.34)
	-- A short glass overtone settles on the two magnified towers.
	if frame==2 or frame==4 then
		self:note("glass",position,r.key,.105,.119,-.13)
	end
end

-- One voice per layer per trigger, including the common ray of a fan.
-- Variation comes from the shot id so a tape sounds the same after a cut.
function Audio:release(position, event)
	local frame = if event.gun=="noon" then 5 else event.frame or 0
	local r = registers[frame]
	local id = event.id or 0
	local pitch = 1 + (id*13%11-5)*.007
	if event.beat then pitch*=1.083^(event.beat-2) end
	local fan = event.gun=="prism"
	local power = event.overprint
	local fast = frame==1 or frame==6
	local heavy = frame==5
	local focus = (event.focus or 0)>.6
	local tail = r.tail
	local speed = r.speed*pitch*(if power then .81 else 1)
	local edge = r.attack*pitch
	local level = if power then .75 elseif fast then .46 elseif heavy then .81 else .58
	self:note("body",position,speed,level,tail*.73,-speed*.39)
	self:note("edge",position,edge,if fast then .34 else .46,tail*.61,-edge*.47,nil,edgeCuts[id%4+1])
	self:note("wash",position,(if fan then 1.68 else .85+r.speed*.48)*pitch,
		if fan then .39 elseif fast then .18 else .27,tail,if frame==3 then 1.06 else -.63,.013,.01*(id%3))

	-- Bring the moving plate forward in the mix while focused.
	-- The last two cells lift the return and add a second tap.
	local low = event.cells and event.cells<=2
	local tick = (if low then 2.32 else .57+r.weight*.65)*pitch
	local delay = tail*.26
	self:note("latch",position,tick,if low then .38 elseif focus then .32 else .26,.087,-.28,delay)
	if low and event.cells>0 then
		self:note("latch",position,if event.cells==1 then 2.76 else 2.31,.25,.067,-.53,delay+.043)
	end
	if heavy then
		self:note("tone",position,.43,.73,.51,-.24,.059)
		self:note("knock",position,.67,.52,.245,-.31,.019)
		self:note("grit",position,1.18,.24,.26,-.37,.108)
		self:note("latch",position,1.02,.25,.13,-.45,.228)
	elseif frame==2 then
		self:note("glass",position,3.19,.37,.23,-1.69,.069)
		self:note("cloth",position,.83,.64,.355,.86,.085)
	elseif frame==3 then
		self:note("ring",position,.91,.75,.24,1.74,.046)
	elseif frame==4 then
		self:note("knock",position,.87,.7,.178,-.4,.056)
		self:note("grit",position,.87,.47,.21,-.36,.102)
	elseif frame==6 then
		local key=event.beat or 2
		self:note("strike",position,1.32*1.14^key,.34,.091,-.49)
		if key==3 then self:note("ring",position,2.06,.34,.154,-.84,.024) end
	elseif fast then
		self:note("click",position,2.38,.29,.053,-.54)
	end
	if power then
		self:note("crack",position,.79,.34,.266,-.25,.042)
		self:note("air",position,2.3,.37,.42,-1.4)
	elseif event.gun=="bank" then
		self:note("ring",position,1.73,.42,.22,1.86,.036)
	elseif fan then
		self:note("air",position,2.8,.41,.32,-1.26)
	end
end

-- One return at the end of a string. The firing hand owns the tick,
-- while the sound of the room decays behind it even with time stopped.
function Audio:afterglow(position, frame, energy)
	local r=registers[frame]
	local level=.42+energy
	local speed=.61+.51*r.weight
	local length=.46+.64*r.tail
	self:note("bloom",position,speed,.172*level,length,-.29)
	self:note("strike",position,.45+.46*r.attack,.29*level,.12,-.24)
	self:note("cloth",position,.92*r.weight,.47*level,.23,.22,.036)
	self:note("latch",position,speed,.23*level,.115,-.4,.058)
	self:note("grit",position,1.26*r.weight,.16*level,.237,-.43,.027,.085)
end

-- A dry collision and two short, separated notes make the midair split
-- distinct from a figure breaking. Keep one chord for a whole fan.
function Audio:intercept(position,event)
	if self.lastClash and math.abs(event.time-self.lastClash)<.047 then return end
	self.lastClash=event.time
	local note=if event.piercing then 1.46 else 1.17
	self:note("knock",position,.96,.34,.125,-.31)
	self:note("glass",position,2.38,.47,.22,-.89)
	self:note("crack",position,1.67,.31,.139,-.41)
	self:note("ring",position,note*2,.35,.198,.071,.029)
	self:note("tone",position,note*3,.28,.247,-.14,.074)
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

function Audio:turn(sim,cell)
	local dial=self.dial
	if not dial then return end
	if sim.ammo~=0 or sim.chord==3 or sim.weapon=="noon" then
		self.dial=nil
		return
	end
	local progress=1-(sim.cycle or sim.reload or (sim.refill-(sim.handRemainder or 0))/dial.duration)
	local prev=dial.progress
	if progress<=prev then return end
	dial.progress=progress
	local frame,p=dial.frame,cell or dial.position
	local r=registers[frame]
	if prev<.13 and progress>=.13 then
		self:note("grit",p,1.12+.41*r.speed,.24,.13,-.81)
		self:note("air",p,.87+.17*r.weight,.43,dial.duration*.58,.49*r.weight)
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
		elseif frame==6 then
			for i=0,2 do self:note("latch",p,1.34*1.18^i,.41,.084,-.33,i/15) end
		elseif frame==4 then
			self:note("air",p,1.42,.32,dial.duration*.43,1.34)
		else
			self:note("click",p,1.61,.21,.084,-.37)
		end
	end
	-- A brief rise from the moving cell. Trigger on the crossing rather
	-- than scheduling ahead, so a refund or a paused hand stays quiet.
	if cell and prev<.505 and progress>=.505 and progress<.78 then
		self:note("tone",cell,r.key*.88,.092,.153,.21)
		self:note("ring",cell,r.key*1.13,.136,.128,.18)
	end
	if frame==1 and prev<.515 and progress>=.515 then self:note("click",p,3.16,.29,.061,-.48) end
	if prev<.78 and progress>=.78 then self:note("knock",p,r.weight*1.14,.33,.105,-.48) end
	if progress>=.83 then
		self:note("glass",p,r.key*1.05,.135,.092,-.31)
		self:note("click",p,1.56*r.weight,.36,.107,-.58)
		self.dial=nil
	end
end

-- The rise follows the length of the discarded section. The latch is
-- driven by reaching the branch, so stopping the clock cannot fire it.
function Audio:rewind(position, duration)
	self:note("air",position,.59,.43,duration,2.88)
	self:note("bloom",position,.63,.42,duration,1.59)
	self:note("tone",position,.42,.24,duration,.48)
	for i=0,4 do
		local pitch = .82 * 2^(i*.39)
		self:note("ring",position,pitch,.19+i*.031,.128,.21,duration*(1-(1-i/5)^.67))
	end
end

function Audio:resumeTake(position, sim)
	self:note("latch",position,1.57,.44,.084,-.67)
	self:note("glass",position,1.68,.31,.21,.15)
	self:note("ring",position,3.36,.16,.39,-.04,.026)
	-- Restore the moving cell without replaying any earlier beats.
	if sim.ammo==0 and sim.refill>0 and sim.weapon~="noon" then
		local progress=1-(sim.refill-sim.handRemainder)/sim.refillLength
		if progress<.83 then
			self:cycle(position,sim.refillLength,sim.item and sim.item.frame)
			self.dial.progress=progress
		end
	end
end

function Audio:award(position, grade, bonus)
	self:note("glass", position, 2.83, .17, .11, -.6)
	self:note("tone", position, .86, .46, .37, .036)
	self:note("ring", position, 1.72, .28, .27, .08, .048)
	self:note("ring", position, 2.15, .32, .33, .048, .104)
	if grade >= 2 then self:note("ring", position, 2.58, .28, .37, .02, .162) end
	if grade == 3 or bonus then self:note("ring", position, 3.44, .215, .53, -.075, .221) end
end

-- Start with a broad crackle, then separate the small falling pieces in space and time.
-- The pool owns the delayed notes so none can spill into the next attempt.
-- A short strike with a rising fifth and octave. Keep the notes on
-- separate voices from the break itself so the tail stays audible.
function Audio:breach(position)
	self:note("strike",position,2.21,.37,.109,-.71)
	self:note("tone",position,1.44,.50,.24,-.08,.009)
	self:note("ring",position,2.16,.52,.34,.09,.046)
	self:note("tone",position,2.88,.41,.39,.16,.098)
end

-- Initial puncture and falling glass are separate cues. Only the first
-- belongs to display time. A long held frame keeps the cascade waiting.
function Audio:breakPane(position,crossing)
	self:note("crack",position,if crossing then 1.43 else 2.38,.31,.121,-.62)
	self:note("ring",position,3.83,.29,.17,-.43)
	loose(self,"grit",position,2.14,.48,.146,-.68,.009)
	if crossing then self:note("cloth",position,.91,.53,.207,-.12) end
end

function Audio:spill(position)
	loose(self,"glass",position+Vector3.new(-.58,-.65,0),1.37,.46,.44,-.09,.038)
	loose(self,"glass",position+Vector3.new(.94,-.9,0),.93,.29,.41,-.14,.135)
	loose(self,"grit",position,1.23,.51,.284,-.76)
	self:note("ring",position,3.04,.19,.15,.32,.021)
	loose(self,"grit",position,.87,.32,.32,-.29,.057,.047)
	self:note("ring",position,2.47,.19,.192,-.23,.109)
end

function Audio:fracture(position, pane)
	local scale = if pane then 1 else 0.78
	loose(self,"grit", position, if pane then 1.38 else 2.34, .67*scale, .29, -.93)
	loose(self,"grit", position + Vector3.new(-.6,.13,0), .94, .26*scale, .31, -.34, .042, .04)
	self:note("ring", position + Vector3.new(0.42, 0, 0), 3.75, 0.27 * scale, 0.15, -0.36, 0.045)
	self:note("click", position - Vector3.new(.83, .3, 0), 2.28, .29*scale, .12, -.63, .082)
	self:note("ring", position + Vector3.new(1.1, -0.6, 0), 3.12, 0.16 * scale, 0.15, 0.20, 0.148)
	if pane then
		loose(self,"glass",position+Vector3.new(-.87,-.5,0),1.23,.42,.53,-.085,.024)
		self:note("ring",position,1.92,0.13,0.19,-0.22,0.24)
	end
end

-- The second crack belongs to the room clock. Hold it through an
-- arbitrarily long freeze and only play it as the shell separates.
function Audio:separate(position, grounded)
	if grounded then
		self:note("knock",position,.62,.49,.219,-.32)
		loose(self,"grit",position,1.23,.24,.166,-.34,.036)
		self:note("ring",position+Vector3.new(.8,0,-.3),2.36,.14,.15,-.29,.086)
	else
		self:note("knock", position, 1.45, .15, .106, -.38)
	end
	loose(self,"grit", position, 2.29, .38, .17, -.59)
	self:note("ring", position, 3.22, .23, .14, -.46, .017)
end

-- One spatial accent for the loudest landing in a short cluster.
function Audio:land(position, speed)
	local gain = math.min(0.12, 0.007 * speed)
	self:note("click", position, 2.95 - .032*speed, gain, .091, -.32)
	self:note("knock", position, 1.84, gain * 0.45, 0.082, -0.23)
end

-- One moving air layer for the nearest red streak. The closest approach
-- bends the pitch down, even when the streak passes outside the sights.
function Audio:flyby(dt, position, distance, closing)
	if dt<=0 then return end
	local v=self.banks.stream[1]
	local sound=v.sound
	local proximity=if position then math.max(0,1-distance/12) else 0
	local target=proximity*self.pressure
	local gain=self.stream+(target-self.stream)*(1-math.exp(-dt*23))
	if gain<.002 and target==0 then
		if self.stream>0 then sound:Stop() end
		self.stream=0
		return
	end
	if position then
		v.origin.Position=position
		local nextBend=math.clamp(closing,-1,1)
		self.bend=if self.stream==0 then nextBend else self.bend+(nextBend-self.bend)*(1-math.exp(-dt*27))
	end
	if self.stream==0 then
		local wind=self.music and self.music:asset("Air")
		self.customStream=wind or (self.music and self.music.preview)
		if wind then sound.SoundId=wind end
	end
	sound.Volume=(if self.customStream then .224 else 3.3)*gain
	sound.PlaybackSpeed=(.47+self.pressure*(1.86+.91*self.bend))*self.rate
	if self.stream==0 and not (self.music and self.music.preview) then sound:Play() end
	self.stream=gain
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
	local decay = math.exp(-dt*21)
	for kind,count in self.recent do
		self.recent[kind] = if count*decay>.001 then count*decay else nil
	end
	local pressure = self.pressure + (clock - self.pressure) * (1 - math.exp(-dt * 15))
	if pressure<.002 then pressure=0 end
	-- Wind in the room dies away less quickly than air passing the ear.
	-- Reuse one continuous loop, even when the player taps movement.
	self.diffuse+= (clock-self.diffuse)*(1-math.exp(-dt*5.5))
	local level=if self.inPlay then .69*pressure+.31*self.diffuse else pressure
	if level < .002 then
		if self.windLevel > 0 then self.wind:Stop() end
		level = 0
	elseif self.windLevel == 0 then
		local wind=self.music and self.music:asset("Air")
		self.customWind=wind or (self.music and self.music.preview)
		if wind then self.wind.SoundId=wind end
		if not (self.music and self.music.preview) then self.wind:Play() end
	end
	self.pressure,self.windLevel = pressure,level
	self.wind.Volume = level * (if self.customWind then .048 else .78)
	self.wind.PlaybackSpeed = (0.34 + level * 0.64) * rate
	local target=if self.inPlay then .34+.66*clock else 1
	for _, bank in pairs(self.banks) do
		for _, voice in ipairs(bank) do
			if voice.delay and voice.delay > 0 then
				voice.delay -= dt
				if voice.delay <= 0 then soundVoice(self, voice, materialTime(voice,0,-voice.delay,target), rate) end
			elseif voice.remaining > 0 then
				local consumed=materialTime(voice,voice.duration-voice.remaining,dt,target)
				voice.remaining = math.max(0, voice.remaining - consumed)
				local envelope = voice.remaining / voice.duration
				if envelope == 0 then
					voice.sound:Stop()
				else
					voice.sound.Volume = volume(voice,envelope)
					voice.sound.PlaybackSpeed = (voice.pitch + voice.bend * (1 - envelope)) * rate * (voice.materialRate or 1)
				end
			end
		end
	end
end

-- The physical clock and wheels stop with the office. The music
-- follows its own conductor through focus, restarts and room changes.
function Audio:score(position, time, room)
	if self.express then room = 8 elseif self.skyline then room = 7 end
	local second=math.floor(time)
	if self.second~=second then
		if self.second and second==self.second+1 and not self.express then
			self:note("click",position,if second%2==0 then 1.42 else 1.16,.061,.071,-.18)
		end
		self.second=second
	end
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
end

function Audio:reset()
	self.second=nil
	self.lastClash=nil
	self.dial=nil
	self.beat = nil
	table.clear(self.paused)
	self.frozen = false
	self.pressure,self.stream,self.bend=0,0,0
	self.diffuse,self.windLevel=0,0
	table.clear(self.recent)
	table.clear(self.takes)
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
