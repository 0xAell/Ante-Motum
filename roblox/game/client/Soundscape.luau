local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")

local Soundscape = {}
-- The engine bell's attack centers near G4. The falling loop supplies broadband
-- air. Short amplitude envelopes, pitch sweeps and note offsets define each cue.
local carriers = {
	tone = "rbxasset://sounds/volume_slider.ogg",
	air = "rbxasset://sounds/action_falling.ogg",
}

local function note(delay, hz, endHz, duration, gain)
	return {source="tone", delay=delay, pitch=hz/392, last=endHz/392, length=duration, gain=gain}
end
local function air(delay, speed, endSpeed, duration, gain)
	return {source="air", delay=delay, pitch=speed, last=endSpeed, length=duration, gain=gain}
end

local patches = {
	Pistol = {note(0,236,58,.105,.58), note(0,1370,540,.036,.25), air(.012,2.8,.8,.075,.72)},
	Auto = {note(0,276,110,.075,.38), air(0,3.2,1.2,.045,.65), note(.018,958,600,.037,.17)},
	Scatter = {note(0,181,54,.16,.63), air(0,3.4,.7,.13,.94), note(.022,520,135,.094,.28)},
	Punch = {note(0,185,63,.10,.43), air(.003,1.2,2.6,.08,.67)},
	Throw = {air(0,.74,3.4,.15,.77), note(.024,430,910,.075,.13)},
	Intercept = {note(0,1180,1020,.040,.29), note(.048,1575,1530,.059,.25)},
	Dry = {note(0,870,670,.023,.21), note(.042,600,460,.032,.14)},
	Grab = {note(0,466,466,.07,.26), note(.045,698,698,.10,.30)},
	Catch = {note(0,587,587,.08,.3), note(.033,880,880,.10,.32), note(.078,1175,1175,.14,.26)},
	Disarm = {note(0,830,1050,.052,.26), air(.01,2.1,1.2,.065,.44), note(.057,623,466,.09,.33)},
	Stagger = {note(0,580,315,.055,.37), note(.039,237,158,.081,.30)},
	Shatter = {air(0,3.7,.8,.13,.78), note(.004,1536,913,.051,.35), note(.030,1117,692,.073,.29),
		note(.072,862,504,.084,.23), note(.115,535,331,.10,.18)},
	Slide = {air(0,2.8,.72,.21,.69), note(.012,201,86,.13,.16)},
	Down = {note(0,392,196,.18,.34), note(.068,294,98,.26,.31)},
	Clear = {note(0,392,392,.17,.28), note(.084,523,523,.20,.30), note(.156,784,784,.27,.26)},
	Windup = {note(0,330,466,.11,.19), note(.092,466,623,.10,.14)},
}

local LIMIT=22
local pool={}
local randomized=Random.new()
local lastAir={}
local function channel(now)
	for _,v in pool do
		if not v.patch then return v end
	end
	if #pool >= LIMIT then
		local oldest
		for _,v in pool do
			if v.finish-now<.046 and (not oldest or v.finish<oldest.finish) then oldest=v end
		end
		return oldest
	end
	local point=Instance.new("Attachment")
	point.Name="Field sound point"
	point.Parent=workspace.Terrain
	local s=Instance.new("Sound")
	s.Name="Field voice"
	s.RollOffMinDistance=5
	s.RollOffMaxDistance=70
	local filter=Instance.new("EqualizerSoundEffect")
	filter.Parent=s
	s.Parent=SoundService
	local v={sound=s,filter=filter,point=point}
	table.insert(pool,v)
	return v
end

function Soundscape.play(kind,position,localEvent,detail)
	local name=if kind=="Shot" then (detail or "Pistol") else kind
	local patch=patches[name]
	if not patch then return end
	local now=os.clock()
	if not localEvent then
		if typeof(position)~="Vector3" then return end
		local cam=workspace.CurrentCamera
		if cam and (cam.CFrame.Position-position).Magnitude>74 then return end
		if now-(lastAir[name] or -10)<.034 then return end
		lastAir[name]=now
	end
	for _,voice in patch do
		local v=channel(now)
		if not v then continue end
		local sound=v.sound
		sound:Stop()
		v.patch=voice
		v.start=now+voice.delay
		v.finish=v.start+voice.length
		v.started=false
		v.variation=randomized:NextNumber(.985,1.015)
		v.gain=voice.gain*(if localEvent then 1 else .87)
		v.filter.HighGain=if voice.source=="air" then 8 else -3
		v.filter.LowGain=if voice.source=="air" then -8 else 2
		v.filter.MidGain=if voice.source=="air" then 3 else 0
		if not localEvent then v.point.WorldPosition=position end
		sound.Parent=if localEvent then SoundService else v.point
		if sound.SoundId~=carriers[voice.source] then sound.SoundId=carriers[voice.source] end
	end
end

RunService.Heartbeat:Connect(function()
	local now=os.clock()
	for _,v in pool do
		local e=v.patch
		if not e or now<v.start then continue end
		if now>=v.finish then
			v.sound:Stop()
			v.patch=nil
			continue
		end
		local t=(now-v.start)/e.length
		local attack=math.min(1,.35+(now-v.start)*155)
		local release=(1-t)^1.4
		v.sound.Volume=v.gain*attack*release
		v.sound.PlaybackSpeed=e.pitch*(e.last/e.pitch)^t*v.variation
		if not v.started then
			v.started=true
			v.sound:Play()
			v.sound.TimePosition=if e.source=="tone" then .006 else 3.18
		end
	end
end)
return Soundscape
