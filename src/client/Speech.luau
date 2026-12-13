-- One speaker at a time. The visit clock belongs to the captions and the faces,
-- never to combat, audio buffering or the playback speed of the last replay.
local shared=game:GetService("ReplicatedStorage"):WaitForChild("AnteMotum")
local Book=require(shared:WaitForChild("Voicebook"))
local Card=require(shared:WaitForChild("Timecard"))
local Speech={}
Speech.__index=Speech

function Speech.new(sound)
	return setmetatable({sound=sound, gain=.84},Speech)
end

function Speech:ready(preview)
	local sound=self.sound
	return preview or (sound and sound.IsLoaded and math.abs(sound.TimeLength-Book.seconds)<.15)
end

local function current(run)
	local shift=run.shift
	if not shift then return end
	if run.mode=="concourse" then
		local stop=shift.concourse
		if stop and stop.take then
			local leaving=stop.page==1 and stop.read
			local fade=if leaving then math.clamp((stop.response-stop.elapsed)/.115,0,1) else 1
			-- Walking through the lift can end any sentence. Fade over
			-- the final 1.2 studs, leaving the full level at the desk.
			fade=math.min(fade,math.clamp((stop.z+7.84)/1.2,0,1))
			return stop.take,stop.time-stop.cueAt,fade
		end
	elseif run.mode=="results" and shift.options and shift.number<=Card.length*Card.size then
		local file=Card.file(shift:chapterNumber())
		return Book.lines[file.home],run.age,1
	end
	return
end

function Speech:stop()
	if not self.clip then return end
	if self.live then self.sound:Stop() end
	self.live,self.clip,self.cursor=nil,nil,nil
end

function Speech:update(run,preview,enabled)
	local cue,age,fade=current(run)
	local sound=self.sound
	local ready=cue and self:ready(preview)
	-- If the bank arrives halfway through a sentence, wait for the next one.
	-- A deliberate pause/resume with a loaded recording can seek as usual.
	if self.missed~=cue then self.missed=nil end
	-- A single long frame may span both the grace period and the
	-- download finishing. Remember whether this line began in silence.
	if cue and self.waiting==cue and age>.12 then self.missed=cue end
	self.waiting=if cue and (not ready or not enabled) then cue else nil
	if self.waiting and age>.12 then self.missed=cue end
	if not enabled or not cue or self.missed or not ready or age>=cue.ms/1000 then
		self:stop()
		return false
	end
	self.gain=.84*fade
	local offset=cue.at/1000+age
	-- A return from the title seeks to the frozen sentence. Back clears
	-- the take entirely. A stalled render can never spill into the next cue.
	if cue~=self.clip or self.live~=(not preview) then
		self:stop()
		self.clip,self.live=cue,not preview
		self.limit=(cue.at+cue.ms)/1000
		if preview then
			self.cursor=math.round(offset*48000)
		else
			sound.PlaybackRegionsEnabled=true
			sound.PlaybackRegion=NumberRange.new(cue.at/1000,self.limit)
			sound.Volume=self.gain
			sound.TimePosition=offset
			sound:Play()
		end
	elseif preview then
		if math.abs(self.cursor/48000-offset)>.095 then self.cursor=math.round(offset*48000) end
	else
		if math.abs(sound.TimePosition-offset)>.12 then sound.TimePosition=offset end
		if math.abs(sound.Volume-self.gain)>.0001 then sound.Volume=self.gain end
	end
	return true
end

return Speech
