-- One conductor for the entire shift. The score never restarts on room
-- changes and runs independently of the speed of the replay or player's aim.
local notes = require(script.Parent:WaitForChild("Arrangement"))
local departments = require(script.Parent:WaitForChild("Departments"))
local ids = require(script.Parent:WaitForChild("Recordings"))
local Speech = require(script.Parent:WaitForChild("Speech"))
local Music = {}
Music.__index = Music
local cycle = 96
local indexByScene = {}
for i,entry in departments.locations do indexByScene[entry[3]]=4+i end
local balances = departments.balances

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

local longest=0
for _,spec in instruments do longest=math.max(longest,spec[4]) end

local function perform(self,event,late)
	local layer,id,key = event[2],event[3],event[4]
	-- Skip stale percussion. Sustained notes can still join in time
	-- by seeking into the sample and its decay together.
	if self.levels[layer]<.002 or (late>.1 and id>=7) then return end
	if (layer<=4 and self.playing) or self.tracking[layer] then return end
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

local function pickup(part)
	local i=#part+1
	while i>1 and part[i-1][1]>=cycle*1000-20 do i-=1 end
	return i
end

-- Each score has its own cursor. No restart or scan through earlier bars
-- when the player steps through a door in the middle of a phrase.
local function advance(self,part,index,wrapped)
	local t=self.time
	if wrapped then
		for j=index,#part do
			local e=part[j]
			perform(self,e,t+cycle-e[1]/1000)
		end
		index=1
	end
	while index<=#part and part[index][1]<=t*1000 do
		local e=part[index]
		perform(self,e,t-e[1]/1000)
		index+=1
	end
	return index
end

-- Rebuild only sounding notes when an imported part goes missing.
-- The cursor always points at the next event, even across the loop seam.
local function restore(self,elapsed)
	local index=self.index-1
	local now=elapsed
	for _=1,#notes do
		if index==0 then
			index=#notes
			now+=cycle
		end
		local e=notes[index]
		local age=now-e[1]/1000
		if age>longest then break end
		if e[3]<7 then perform(self,e,age) end
		index-=1
	end
end

local function chamber(self,dt,wrapped,recover)
	for _,v in self.pool do
		if v.age then v.age+=dt end
	end
	if recover then restore(self,recover) end
	self.index=advance(self,notes,self.index,wrapped)
	self.partIndex=advance(self,departments.parts,self.partIndex,wrapped)
	for _,v in self.pool do
		if v.age then
			if v.age>=v.length or self.tracking[v.layer] then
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
		comfort=comfort, folder=folder, pool={}, stems={}, loads={}, cursor=0,
		index=pickup(notes), partIndex=pickup(departments.parts), rooms={}, tracking={},
		time=0, starting=true, levels=table.create(4+#departments.locations,0),
		targets=table.create(4+#departments.locations,0), duck=0, dialogue=0, check=0, roomCheck=0,
	},Music)
	comfort.music=self
	self.speech=Speech.new(if ids.Voices>0 then player(folder,comfort.bus,"Voices",ids.Voices) else nil)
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
	for i,entry in departments.locations do
		local name,slot,scene=entry[1],entry[2],entry[3]
		if ids[name]>0 then
			local s=player(folder,comfort.bus,scene,ids[name])
			local section=NumberRange.new(slot*cycle,(slot+1)*cycle)
			s.PlaybackRegionsEnabled=true
			s.PlaybackRegion,s.LoopRegion=section,section
			s.Looped=true
			self.rooms[4+i]=s
		end
	end
	-- Fallback only. The mastered parts carry their own continuous ambience.
	local air=player(folder,comfort.bus,"Office air")
	air.Looped=true
	local filter=Instance.new("EqualizerSoundEffect")
	filter.MidGain,filter.HighGain,filter.Parent=-6,-18,air
	self.air=air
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
	for layer in self.tracking do
		if paused then self.rooms[layer]:Pause() else self.rooms[layer]:Resume() end
	end
	if self.airOn then
		if paused then self.air:Pause() else self.air:Resume() end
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
	for _,s in self.stems do
		if not s.IsLoaded or math.abs(s.TimeLength-cycle)>.12 then
			if self.playing then
				for _,part in self.stems do part:Stop() end
				self.playing=false
			end
			return false
		end
	end
	if not self.playing then
		for _,v in self.pool do
			if v.age and v.layer<=4 then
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

-- Only the current floor and a departing tail may sound. Playback and
-- loop bounds both isolate each 96-second performance inside its bank.
local function roomScore(self,dt)
	self.roomCheck+=dt
	local position=if self.playing then self.stems[1].TimePosition%cycle else self.time
	local fallback,speed=0,.7
	for i,location in departments.locations do
		local index=i+4
		local level,s=self.levels[index],self.rooms[index]
		local ready=level>.0002 and s and s.IsLoaded and math.abs(s.TimeLength-4*cycle)<.15
		if ready then
			local start=location[2]*cycle
			s.Volume=level
			if not self.tracking[index] then
				s.TimePosition=start+position
				s:Play()
				self.tracking[index]=true
			elseif self.roomCheck>=1 then
				local gap=(position-(s.TimePosition-start)+cycle/2)%cycle-cycle/2
				if math.abs(gap)>.045 then s.TimePosition=start+position end
			end
		else
			if self.tracking[index] then
				s:Stop()
				self.tracking[index]=nil
			end
			if level>fallback then fallback,speed=level,location[4] end
		end
	end
	if self.roomCheck>=1 then self.roomCheck=0 end
	local air=self.air
	if fallback>.0002 then
		if not self.airOn then
			local source=self:asset("Air")
			air.SoundId=source or "rbxasset://sounds/action_falling.ogg"
			self.airGain=if source then .12 else .61
			air.PlaybackSpeed=speed
			air:Play()
			self.airOn=true
		end
		air.Volume=fallback*self.airGain
		air.PlaybackSpeed+=(speed-air.PlaybackSpeed)*(1-math.exp(-dt*1.8))
	elseif self.airOn then
		air:Stop()
		self.airOn=nil
	end
end

function Music:update(run,frame,audio,dt,events)
	local mode=run.mode
	-- Only the active room can stretch a material's decay. The booth
	-- and the replay viewer have their own clocks.
	if audio then audio.inPlay=mode=="play" end
	-- A still is an active camera. Let the score settle into the
	-- department's quiet part while the film and its cues stay stopped.
	local framing=mode=="replay" and run.paused and run.still~=nil
	local paused=dt<=0 or run.vault.open or (mode=="replay" and run.paused and not framing)
	mute(self,paused)
	if paused then
		self.speech:stop()
		if self.preview then self.preview:pause() end
		return
	end
	local speaking=self.speech:update(run,self.preview~=nil,self.comfort.voices~=false and self.comfort.sound~="OFF")
	-- Lower the score under speech without changing the rhythm or the desk sounds.
	local depth=if speaking then .46 else 0
	self.dialogue+=(depth-self.dialogue)*(1-math.exp(-dt*(if speaking then 15 else 3.2)))
	local before=self.time
	self.time=(before+dt)%cycle
	local wrapped=self.time<before or self.starting
	self.starting=false
	local live=mode=="play" or mode=="replay"
	local moving=if live then math.clamp(frame.clock or 0,0,1) else 0
	if mode=="replay" then moving=if framing then 0 else math.max(.51,moving) end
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
	local room=if live then indexByScene[run.level.scene] else nil
	for i,balance in balances do
		targets[i+4]=if room==i+4 then balance*(1-.23*moving) else 0
	end
	if room then targets[1]=.079+.022*moving end
	targets[2]=moving*.21
	targets[3]=moving*urgent*.22
	-- Crossfade to the clerk's answer at the second punch. Both lines
	-- follow the same harmony, even on a return in the middle of a bar.
	targets[4]=if desk then (if reply then .254 else .136) elseif mode=="results" then .274 else 0
	for i,level in self.levels do
		local goal=targets[i]*(1-self.duck)*(1-self.dialogue)
		local speed=if i>4 then (if goal>level then 3.9 else 3.1) elseif i==4 or (i==1 and desk) then 1.65 elseif i==1 then 4.5 elseif goal<level then 7 else 3
		self.levels[i]=level+(goal-level)*(1-math.exp(-dt*speed))
	end
	if self.preview then
		if self.preview:render(self,if framing then nil else audio) then return end
		self.preview:destroy()
		self.preview=nil
	end
	local wasPlaying=self.playing
	recorded(self,dt)
	roomScore(self,dt)
	chamber(self,dt,wrapped,if wasPlaying and not self.playing then before+dt else nil)
end

function Music:destroy()
	self.speech:stop()
	if self.preview then self.preview:destroy() end
	for _,v in self.pool do v.sound:Stop() end
	for _,s in self.stems do s:Stop() end
	for _,s in self.rooms do s:Stop() end
	self.air:Stop()
	self.folder:Destroy()
	self.comfort.music=nil
end

return Music
