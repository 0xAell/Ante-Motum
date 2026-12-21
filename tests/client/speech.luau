-- The real game modules loaded out of the Rojo place, with a stand-in for
-- a moderated sound. Test both sides of a voice bank without Studio access.
local r=require("@lune/roblox")
return function(scripts,shared,loadModule)
	local Book=loadModule(shared.Voicebook)
	local Shift=loadModule(shared.NightShift)
	local Relief=loadModule(shared.Relief)
	local Gestures=loadModule(scripts.Gestures)
	local comfort=loadModule(scripts.Comfort).new()
	local music=loadModule(scripts.Music).new(comfort)
	local shift=Shift.load(Shift.revisit(1))
	local visit=Relief.enter(shift)
	local run={mode="concourse",shift=shift,age=0,level={},vault={}}
	local sound={TimeLength=Book.seconds,TimePosition=0,plays=0}
	function sound:Play()
		assert(not self.playing and self.PlaybackRegionsEnabled)
		self.playing=true
		self.plays+=1
	end
	function sound:Stop()
		assert(self.playing)
		self.playing=false
	end
	local speech=music.speech
	speech.sound=sound
	local function step(dt)
		music:update(run,{},nil,dt or 1/60,{})
	end
	local function advance(dt,action)
		visit:step(dt,0,0,0,0,if action then {action} else {})
		step(dt)
	end
	step()
	assert(not sound.playing and music.dialogue==0)
	sound.IsLoaded=true
	sound.TimeLength+=1
	step()
	assert(not sound.playing)
	sound.TimeLength=Book.seconds
	step()
	assert(sound.playing and speech.clip==visit.take and sound.plays==1)
	assert(sound.PlaybackRegion.Min==0 and math.abs(sound.PlaybackRegion.Max-visit.talkFor)<.001)
	advance(.34)
	assert(sound.plays==1 and music.dialogue>.38)
	local at=visit.time
	step(0)
	assert(not sound.playing)
	step()
	assert(sound.playing and math.abs(sound.TimePosition-at)<.001)
	run.mode="title"
	step()
	assert(not sound.playing)
	run.mode="concourse"
	step()
	assert(math.abs(sound.TimePosition-at)<.001)
	advance(.01,"start")
	advance(visit.response-.05)
	assert(sound.Volume<.45)
	advance(.05+.0001)
	assert(visit.take==speech.clip and visit.page==2)
	advance(.01,"bell")
	assert(visit.turn==1 and speech.clip.path=="copy")
	assert(math.abs(sound.TimePosition-speech.clip.at/1000)<.001)
	local original,copy=Gestures.new(),Gestures.new()
	local peak,glance,nod=0,0,0
	for i=1,50 do
		advance(.02)
		Gestures.sample(original,visit,1,false,.02)
		Gestures.sample(copy,visit,1,true,.02)
		assert(original.mouth==0)
		if i<=5 then assert(copy.mouth==0) end
		peak=math.max(peak,copy.mouth)
		glance=math.max(glance,original.eyeX)
		nod=math.max(nod,original.nod)
		assert(copy.nod==0)
	end
	assert(peak>.42 and glance>.018 and nod>.026)
	local frozen=original.eyeX
	Gestures.sample(original,visit,1,false,0)
	assert(original.eyeX==frozen)
	advance(.01,"bell")
	assert(speech.clip.path=="clerk")
	comfort:change("voiceMode")
	step()
	assert(not sound.playing and visit.caption and comfort.bus.Volume>0)
	comfort:change("voiceMode")
	advance(.01,"bell")
	assert(sound.playing and visit.turn==3)
	advance(.01,"bell")
	assert(not sound.playing and not speech.clip and visit.caption==visit.lines[2])
	advance(.01,"bell")
	assert(sound.playing and visit.turn==1)
	-- A short outage followed by a hitch must not drop us midway
	-- into a word, even if the recording loads during the hitch.
	sound.IsLoaded=false
	advance(.03)
	sound.IsLoaded=true
	advance(.15)
	assert(not sound.playing)
	advance(.01,"bell")
	assert(sound.playing and visit.turn==2)
	sound.IsLoaded=false
	advance(.42)
	sound.IsLoaded=true
	advance(.15)
	assert(not sound.playing)
	advance(.01,"bell")
	assert(sound.playing and visit.turn==3)
	advance(.01,"bell")
	comfort:change("voiceMode")
	advance(.01,"bell")
	assert(not sound.playing and visit.turn==1 and visit.caption)
	advance(.3)
	comfort:change("voiceMode")
	step()
	assert(not sound.playing and visit.caption)
	advance(.01,"bell")
	assert(sound.playing and visit.turn==2)
	visit.z=-7.6
	advance(.05)
	assert(sound.Volume>0 and sound.Volume<.2)
	visit.z=-6
	advance(.05)
	assert(sound.Volume>.8)
	run.mode="play"
	step()
	assert(not sound.playing)
	run.mode,shift.options,shift.number="results",{1,2},5
	step()
	assert(sound.playing and speech.clip.path=="home")
	run.vault.open=true
	step()
	assert(not sound.playing)
	run.vault.open=false
	step()
	assert(sound.playing)
	comfort:mix(3)
	step()
	assert(not sound.playing)
	comfort:mix(2)
	run.age=8
	step()
	assert(not sound.playing)
	run.age,shift.number=0,45
	step()
	assert(not sound.playing)
	music:destroy()
	comfort:destroy()
	print("Voices | loaded regions, interruptions, staff lip movement, silent Back, captions only, narrator, mute and overtime")
end
