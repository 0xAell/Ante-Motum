-- One conductor for the entire shift. The score never restarts on room
-- changes and runs independently of the speed of the replay or player's aim.
local notes = require(script.Parent:WaitForChild("Arrangement"))
local ids = require(script.Parent:WaitForChild("Recordings"))
local Music = {}
Music.__index = Music
local cycle = 96

local function player(parent,bus,name,id)
	local sound=Instance.new("Sound")
	sound.Volume,sound.Name,sound.SoundGroup=0,name,bus
	if id then sound.SoundId="rbxassetid://"..id end
	sound.Parent=parent
	return sound
end

-- A smaller live performance of the same written parts is always available,
-- including when an uploaded stem is unavailable. These are source oscillations
-- for the envelopes below, independent of the spatial effects pool.
local instruments = {
	{"volume_slider.ogg", .006, .008, 1.36, 2.85}, -- keys
	{"volume_slider.ogg", .025, .32, 2.18, 2.2},
	{"volume_slider.ogg", .027, .25, 1.84, 1.65},
	{"volume_slider.ogg", .006, .009, .91, 2.27},
	{"volume_slider.ogg", .017, .027, .68, 1.85},
	{"volume_slider.ogg", .019, .013, .165, 1.95},
	{"action_jump_land.mp3", .037, .003, .195, 2.39, .63},
	{"action_jump_land.mp3", .048, .003, .112, 1.42, 1.31},
	{"impact_water.mp3", .107, .004, .088, .73, .95},
	{"action_get_up.mp3", .146, .002, .067, 2.3, 1.83},
}

local function perform(self,event,late)
	local layer,id,key = event[2],event[3],event[4]
	if self.levels[layer]<.002 or late>.1 then return end
	local spec=instruments[id]
	local rate=spec[6] or 440/390 * 2^((key-69)/12)
	local length=math.min(spec[4],.755/rate)
	if late>=length then return end
	local slot = self.pool[self.cursor%#self.pool+1]
	self.cursor=self.cursor%#self.pool+1
	local s=slot.sound
	s:Stop()
	s.SoundId="rbxasset://sounds/"..spec[1]
	s.PlaybackSpeed=rate
	s.TimePosition=spec[2]+late*rate
	slot.age,slot.attack,slot.length=late,spec[3],length
	slot.gain,slot.layer=event[5]*.001*spec[5],layer
	s.Volume=0
	s:Play()
end

local function chamber(self,dt,wrapped)
	for _,v in self.pool do
		if v.age then v.age+=dt end
	end
	local t=self.time
	-- Lightly anticipated notes can start just before the downbeat.
	-- Play the part of the previous bar crossed by this frame first.
	if wrapped then
		while self.index<=#notes do
			local e=notes[self.index]
			perform(self,e,t+cycle-e[1]/1000)
			self.index+=1
		end
		self.index=1
	end
	while self.index<=#notes and notes[self.index][1]<=t*1000 do
		local e=notes[self.index]
		perform(self,e,t-e[1]/1000)
		self.index+=1
	end
	for _,v in self.pool do
		if v.age then
			if v.age>=v.length then
				v.sound:Stop()
				v.age=nil
			else
				local rise=math.clamp((v.age+.004)/v.attack,0,1)
				v.sound.Volume=v.gain*self.levels[v.layer]*rise*(1-v.age/v.length)^1.57
			end
		end
	end
end

function Music.new(comfort)
	local folder=Instance.new("Folder")
	folder.Name="Two Punches, One Minute"
	folder.Parent=game:GetService("SoundService")
	local self=setmetatable({
		comfort=comfort, folder=folder, pool={}, stems={}, loads={}, index=1, cursor=0,
		time=0, starting=true, levels={0,0,0,0}, targets={0,0,0,0}, duck=0, check=0,
	},Music)
	comfort.music=self
	self.index=#notes+1
	while self.index>1 and notes[self.index-1][1]>=95980 do self.index-=1 end
	local pack=game:GetService("ReplicatedStorage"):FindFirstChild("OfficeRecordings")
	if pack and game:GetService("RunService"):IsStudio() then
		local preview=require(script.Parent:WaitForChild("Audition"))
		self.preview=preview.open(pack,folder)
	end
	for _,name in {"Room","Motion","Pressure","Window","Materials","Air"} do
		if ids[name]>0 then
			local s=player(folder,comfort.bus,name,ids[name])
			self.loads[name]=s
			if name~="Materials" and name~="Air" then
				s.Looped=true
				table.insert(self.stems,s)
			end
		end
	end
	for i=1,16 do
		local sound=player(folder,comfort.bus,"Part "..i)
		local eq=Instance.new("EqualizerSoundEffect")
		eq.HighGain,eq.MidGain,eq.LowGain=-11,-2,0
		eq.Parent=sound
		self.pool[i]={sound=sound}
	end
	return self
end

function Music:asset(name)
	local s=self.loads[name]
	if s and s.IsLoaded and s.TimeLength>=(if name=="Materials" then 81.9 else 11.9) then return s.SoundId end
	return nil
end

local function mute(self,paused)
	if paused==self.paused then return end
	self.paused=paused
	for _,v in self.pool do
		if v.age then
			if paused then v.sound:Pause() else v.sound:Resume() end
		end
	end
	if self.playing then
		for _,stem in self.stems do
			if paused then stem:Pause() else stem:Resume() end
		end
	end
end

-- Imported layers enter together. Stay on the live score if only some
-- have loaded. Correct audible drift against the first stem, never the frame rate.
local function recorded(self,dt)
	if #self.stems~=4 then return false end
	if not self.playing then
		for _,s in self.stems do
			if not s.IsLoaded or math.abs(s.TimeLength-cycle)>.12 then return false end
		end
		for _,v in self.pool do
			if v.age then
				v.sound:Stop()
				v.age=nil
			end
		end
		for _,s in self.stems do
			s.TimePosition=self.time
			s:Play()
		end
		self.playing=true
	end
	self.check+=dt
	local position=self.stems[1].TimePosition
	for i,s in self.stems do
		s.Volume=self.levels[i]
		if i>1 and self.check>=1 then
			local gap=(position-s.TimePosition+cycle/2)%cycle-cycle/2
			if math.abs(gap)>.045 then s.TimePosition=position end
		end
	end
	if self.check>=1 then self.check=0 end
	return true
end

function Music:update(run,frame,audio,dt,events)
	local mode=run.mode
	local paused=dt<=0 or run.vault.open or (mode=="replay" and run.paused)
	mute(self,paused)
	if paused then
		if self.preview then self.preview:pause() end
		return
	end
	local before=self.time
	self.time=(before+dt)%cycle
	local wrapped=self.time<before or self.starting
	self.starting=false
	local live=mode=="play" or mode=="replay"
	local moving=if live then math.clamp(frame.clock or 0,0,1) else 0
	if mode=="replay" then moving=math.max(.51,moving) end
	if frame.marks or (frame.winding or 0)>0 then moving=0 end
	local urgent=if run.level.cantor or run.level.curator then 1 else math.min(1,(frame.wave or 1)*.32)
	self.duck*=math.exp(-dt*5.4)
	for _,event in events do
		if event.kind=="kill" or event.kind=="chime" or event.kind=="dead" then self.duck=.39
		elseif event.kind=="fire" and not event.hostile then self.duck=math.max(.16,self.duck) end
	end
	local targets=self.targets
	local desk=mode=="concourse"
	local stop=if desk and run.shift then run.shift.concourse else nil
	local reply=stop and (stop.read or stop.final)
	targets[1]=if mode=="title" then .37 elseif desk then (if reply then .044 else .12)
		elseif mode=="results" then .077 elseif live then .157 else .235
	targets[2]=moving*.21
	targets[3]=moving*urgent*.22
	-- Crossfade to the clerk's answer at the second punch. Both lines
	-- follow the same harmony, even on a return in the middle of a bar.
	targets[4]=if desk then (if reply then .254 else .136) elseif mode=="results" then .274 else 0
	for i,level in self.levels do
		local goal=targets[i]*(1-self.duck)
		local speed=if i==4 or (i==1 and desk) then 1.65 elseif i==1 then 4.5 elseif goal<level then 7 else 3
		self.levels[i]=level+(goal-level)*(1-math.exp(-dt*speed))
	end
	if self.preview then
		if self.preview:render(self,audio) then return end
		self.preview:destroy()
		self.preview=nil
	end
	if not recorded(self,dt) then chamber(self,dt,wrapped) end
end

function Music:destroy()
	if self.preview then self.preview:destroy() end
	for _,v in self.pool do v.sound:Stop() end
	for _,s in self.stems do s:Stop() end
	self.folder:Destroy()
	self.comfort.music=nil
end

return Music
