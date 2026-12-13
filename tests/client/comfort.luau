-- The studio-free harness can check the routes, envelopes and camera,
-- including the exact frames at which a sound is started or paused.
local roblox = require("@lune/roblox")
local C,V,V2 = roblox.CFrame,roblox.Vector3,roblox.Vector2
local device,key = roblox.Enum.UserInputType,roblox.Enum.KeyCode
local Comfort = {}

function Comfort.routed(scene, bus)
	local voices=0
	for _,child in scene:GetDescendants() do
		if child:IsA("Sound") then
			assert(child.SoundGroup==bus,child.Name.." bypassed the player's mix")
			local eq=child:FindFirstChildOfClass("EqualizerSoundEffect")
			assert(eq and eq.HighGain<=3)
			voices+=1
		end
	end
	assert(voices>40 and bus.Parent and bus.Parent:IsA("SoundService"))
end

function Comfort.gear(session, camera, services, hud, tap, press, switch, tick)
	local size,save=camera.ViewportSize,session.vault:pack()
	local c=session.comfort
	local home=c.bus.Volume
	assert(c.sound=="ON" and not c.steady and home>0 and home<1)
	assert(c.compressor.GainMakeup==0 and c.compressor.Threshold<0)
	services.GuiService.ReducedMotionEnabled=true
	tick()
	local fixed=camera.CFrame
	tick(18)
	assert(c.steady and camera.CFrame==fixed)
	services.GuiService.ReducedMotionEnabled=false
	tick(3)
	assert(not c.steady and camera.CFrame~=fixed)

	switch(device.Keyboard)
	press(key.G) tick()
	assert(hud("voiceMode").Text=="CAPTIONS ONLY")
	press(key.L) tick()
	assert(c.voices and not c:hasVoices())
	c.music.speech.sound={IsLoaded=false}
	tick()
	assert(hud("voiceMode").Text=="L   VOICES LOADING")
	press(key.L) tick()
	assert(not c.voices and hud("voiceMode").Text=="L   VOICES   /   OFF")
	c.music.speech.sound=nil
	c.music.speech.ready=function() return true end
	tick()
	assert(not c.voices and hud("voiceMode").Text=="L   VOICES   /   OFF")
	press(key.L) tick()
	press(key.J) press(key.K) press(key.L) tick()
	assert(not c.voices and hud("voiceMode").Text=="L   VOICES   /   OFF")
	assert(session.vault.open and c.steady and hud("motionMode").Text:find("J   MOTION   /   STEADY"))
	assert(c.sound=="SOFT" and c.bus.Volume<home*.6 and c.bus.Volume>0)
	assert(c.tone.HighGain<0 and c.compressor.Ratio>=3)
	switch(device.Gamepad1)
	press(key.ButtonR1) press(key.ButtonL2) press(key.ButtonR3) tick()
	assert(c.voices and hud("voiceMode").Text=="R3   VOICES   /   ON")
	assert(not c.steady and c.bus.Volume==0 and hud("soundMode").Text:find("LT   SOUND   /   OFF"))
	assert(hud("motionMode").Text:find("RB   MOTION   /   FULL"))
	switch(device.Touch)
	for _,s in {V2.new(568,320),V2.new(390,844),size} do
		camera.ViewportSize=s
		tick()
		local l,r,files=hud("motionMode"),hud("soundMode"),hud("cards")
		assert(l.Position.X.Offset+l.Size.X.Offset<=r.Position.X.Offset)
		local voices=hud("voiceMode")
		assert(r.Position.X.Offset+r.Size.X.Offset<=voices.Position.X.Offset and voices.Text=="VOICES   /   ON")
		assert(voices.Position.X.Offset+voices.Size.X.Offset<=files.Size.X.Offset)
		assert(r.Position.Y.Offset+r.Size.Y.Offset<files.Position.Y.Offset)
		assert(l.Text=="MOTION   /   FULL" and r.Text=="SOUND   /   OFF")
	end
	tap("soundMode")
	tap("voiceMode")
	assert(not c.voices and c.sound=="ON")
	tap("voiceMode")
	assert(c.bus.Volume==home and c.tone.HighGain==0)
	tap("motionMode") tap("soundMode")
	tap("vault")
	c.music.speech.ready=nil
	switch(device.Keyboard) tick()
	assert(session.mode=="title" and not session.vault.open and session.frontDesk)
	assert(session.vault:pack()==save and c.steady and c.sound=="SOFT")
	print("Roblox reduced motion, three Gear controls, three input methods and session isolation verified")
end

function Comfort.mix(scripts,loadModule)
	local root=roblox.Instance.new("Folder")
	local audio=loadModule(scripts.Audio).new(root)
	local function ring(delay)
		audio:note("ring",V.zero,2,.5,.25,-.1,delay)
		return audio.banks.ring[audio.cursor.ring]
	end
	local first=ring()
	local initial=first.sound.Volume
	local second,third=ring(),ring()
	assert(initial>second.sound.Volume and second.sound.Volume>third.sound.Volume)
	assert(third.sound.Volume>0 and first.sound.TimePosition>0)
	local delayed=ring(.19)
	assert(not delayed.sound.Playing)
	audio:update(0,0,1)
	local before=audio.cursor.ring
	ring()
	assert(audio.cursor.ring==before and not first.sound.Playing)
	audio:update(.19,0,1)
	assert(delayed.sound.Playing and delayed.sound.Volume>initial*.93)
	audio:reset()
	assert(not next(audio.recent) and not delayed.sound.Playing and ring().sound.Volume==initial)
	audio:reset()
	for _,hz in {30,60,120,240} do
		-- Variations must age by elapsed time, including through slow replay.
		ring()
		for _=1,hz/10 do audio:update(1/hz,1,.25) end
		local nextNote=ring()
		assert(math.abs(nextNote.sound.Volume/initial-1/(1+.39*math.exp(-2.1)))<.0001)
		assert(nextNote.sound.PlaybackSpeed==.5)
		audio:reset()
	end
	-- The first impact is present. A long held trigger settles into
	-- a slightly quieter level and recovers between phrases.
	local function trigger(id)
		audio:release(V.zero,{id=id,gun="pulse",frame=0,cells=6})
		return audio.banks.body[audio.cursor.body].sound.Volume
	end
	local opening=trigger(1)
	for i=2,20 do
		audio:update(1/15,1,1)
		local held=trigger(i)
		assert(held<opening*.91 and held>opening*.75)
	end
	audio:update(.5,1,1)
	assert(trigger(21)==opening)
	audio:reset()
	local track=loadModule(scripts.Angle)
	local take={start=1,finish=1.8}
	local plan={take=take,eye=V.new(0,3,0),target=V.new(0,3,-4),walk=V.xAxis,lead=V.xAxis,fov=64}
	assert(track.sample(plan,1,true)==track.sample(plan,1.8,true))
	assert(track.sample(plan,1)~=track.sample(plan,1.8))
	local model=loadModule(scripts.Discharge).new(root)
	model:launch({id=2,gun="pulse",frame=0},{glow=roblox.Color3.new(1,1,1),port=V.zero})
	model:advance(1/60)
	local base,soft=model:camera(0),model:camera(0,.69)
	assert(soft~=C.identity and math.abs(soft.LookVector.Y/base.LookVector.Y-.69)<.001)
	root:Destroy()
	print("Layered glass, delayed recovery, pause, 30–240 Hz mix, softer impulse and fixed replay verified")
end

return Comfort
