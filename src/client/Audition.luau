--!native
-- Optional local Studio edition only. Published places never need a sample
-- buffer or an AudioStreamWriter. Use the same events, envelopes and score
-- levels as the regular client. Each loop caches two pages. The shared cue
-- reel caches up to 7.9 MB to avoid thrashing during overlapping effects.
local locations = require(script.Parent:WaitForChild("Departments")).locations
local Encoding = game:GetService("EncodingService")
local Audition = {}
Audition.__index = Audition
local rate, page, block = 48000, 24000, 256
local read = buffer.readi16
local function track(pack,name,offset)
	return {first=offset or 0,folder=assert(pack:FindFirstChild(name)),cache={},keep=name=="Materials"}
end

local function data(track,index)
	local item=track.cache[index]
	if not item then
		local value=assert(track.folder:FindFirstChild(tostring(index)),"Missing audio page")
		item=Encoding:Base64Decode(buffer.fromstring(value.Value))
		local old=track.oldest
		if old and not track.keep then track.cache[old]=nil end
		track.oldest,track.current=track.current,index
		track.cache[index]=item
	end
	return item
end

function Audition.new(pack)
	local layers={track(pack,"Room"),track(pack,"Motion"),track(pack,"Pressure"),track(pack,"Window")}
	for i,entry in locations do
		layers[4+i]=track(pack,entry[1],entry[2]*96*rate/page)
	end
	return setmetatable({
		layers=layers,
		materials=track(pack,"Materials"), wind=track(pack,"Air"), voices=track(pack,"Voices"),
		left=buffer.create(4*block),right=buffer.create(4*block),
		scratchL=table.create(block,0),scratchR=table.create(block,0),
		gains=table.create(#layers,0),cursor=0,lowL=0,lowR=0,stalled=0,
	},Audition)
end

local function addBed(self,index,target)
	local track=self.layers[index]
	local stride=if index>=4 then 2 else 4
	local p=self.cursor
	local g=self.gains[index]
	if g<.00001 and target<.00001 then return end
	local change=(target-g)/block
	local left,right=self.scratchL,self.scratchR
	local last,pcm=-1,nil
	for i=1,block do
		local j=p//page
		if j~=last then
			pcm=data(track,track.first+j)
			last=j
		end
		local start=(p%page)*stride
		g+=change
		left[i]+=g*read(pcm,start)
		right[i]+=g*read(pcm,start+stride-2)
		p+=1
		if p>=96*rate then p=0 end
	end
	self.gains[index]=target
end

local function addPoint(self,track,state,sound,point,eye,looped)
	local gain=sound.Volume
	if gain<=.000001 and looped then return end
	local pan=0
	if point then
		local d=eye:PointToObjectSpace(point)
		local range=d.Magnitude
		pan=math.clamp(d.X/math.max(2,range),-.83,.83)
		gain*=math.min(1,7/math.max(1,range))*math.clamp((80-range)/55,0,1)
	end
	local a,b=gain*math.sqrt(1-pan),gain*math.sqrt(1+pan)
	local left,right=self.scratchL,self.scratchR
	local at=(state.at or 0)*rate
	local speed=sound.PlaybackSpeed
	local stop=if looped then 12*rate else (state.start+1.88)*rate
	local last,pcm=-1,nil
	local l,r=state.prevL or a,state.prevR or b
	local dl,dr=(a-l)/block,(b-r)/block
	for i=1,block do
		if at>=stop then
			if not looped then break end
			at-=stop
		end
		local pos=math.floor(at)
		local j=pos//page
		if j~=last then
			pcm=data(track,j)
			last=j
		end
		local offset=(pos%page)*2
		local x=read(pcm,offset)
		if offset<page*2-2 then x+=(read(pcm,offset+2)-x)*(at-pos) end
		l+=dl
		r+=dr
		left[i]+=x*l
		right[i]+=x*r
		at+=speed
	end
	state.prevL,state.prevR,state.at=a,b,at/rate
end

-- A dry centre keeps speech clear on one speaker. Never read the next
-- line's page when a 256-frame block straddles the end of the current cue.
local function addSpeech(self,speech)
	if not speech or not speech.cursor then return end
	local p=speech.cursor
	local left,right=self.scratchL,self.scratchR
	local n=math.min(block,math.round(speech.limit*rate)-p)
	local last,pcm=-1,nil
	for i=1,n do
		local j=p//page
		if last~=j then
			pcm=data(self.voices,j)
			last=j
		end
		local sample=read(pcm,(p%page)*2)*speech.gain
		left[i]+=sample
		right[i]+=sample
		p+=1
	end
	speech.cursor=p
end

local function saturate(x)
	return .998*x/math.sqrt(1+x*x)
end

function Audition:mix(music,audio,eye)
	local left,right=self.scratchL,self.scratchR
	for i=1,block do left[i],right[i]=0,0 end
	for i=1,#self.layers do addBed(self,i,music.levels[i] or 0) end
	addSpeech(self,music.speech)
	if audio then
		if self.owner~=audio then
			self.owner,self.air,self.pass=audio,{},{}
		end
		addPoint(self,self.wind,self.air,audio.wind,nil,eye,true)
		if audio.stream>0 then
			local stream=audio.banks.stream[1]
			addPoint(self,self.wind,self.pass,stream.sound,stream.origin.Position,eye,true)
		end
		for _,bank in audio.banks do
			for _,v in bank do
				if v.remaining>0 and v.preview and v.at then
					addPoint(self,self.materials,v,v.sound,v.origin.Position,eye,false)
				end
			end
		end
	end
	local volume=music.comfort.bus.Volume/32768
	local soft=music.comfort.sound=="SOFT"
	local l,r=self.lowL,self.lowR
	for i=1,block do
		local a,b=left[i]*volume,right[i]*volume
		if soft then
			a=l+.41*(a-l)
			b=r+.41*(b-r)
		end
		l,r=a,b
		buffer.writef32(self.left,(i-1)*4,saturate(a))
		buffer.writef32(self.right,(i-1)*4,saturate(b))
	end
	self.lowL,self.lowR=l,r
	self.cursor=(self.cursor+block)%(96*rate)
	return self.left,self.right
end

function Audition.open(pack,folder)
	local group=Instance.new("Folder")
	group.Name="Local audition"
	group.Parent=folder
	local ok,result=pcall(function()
		local self=Audition.new(pack)
		local sink=Instance.new("AudioDeviceOutput")
		sink.Player=game:GetService("Players").LocalPlayer
		sink.Parent=group
		local writer=Instance.new("AudioStreamWriter")
		writer.Layout=Enum.AudioChannelLayout.Stereo
		-- Both properties are read-only. AudioStreamWriter takes planar floats.
		assert(writer.SampleFormat==Enum.AudioSampleFormat.Float32 and writer.SampleRate==rate)
		writer.WindowSize=Enum.AudioWindowSize.Large
		writer.Parent=group
		local wire=Instance.new("Wire")
		wire.SourceInstance,wire.TargetInstance=writer,sink
		wire.Parent=group
		self.writer,self.group=writer,group
		return self
	end)
	if ok then return result end
	group:Destroy()
	warn("Studio audio streaming unavailable. Using the live arrangement.",result)
	return nil
end

local function feed(self,music,audio)
	local writer=self.writer
	local free=writer:Space()
	self.capacity=math.max(free,self.capacity or 0)
	local queued=self.capacity-free
	local count=math.min(free//block,math.max(0,8-queued//block))
	if count==0 then
		self.stalled+=1
		return self.stalled<90
	end
	self.stalled=0
	local eye=workspace.CurrentCamera.CFrame
	for _=1,count do
		local a,b=self:mix(music,audio,eye)
		local n=writer:Write({a,b})
		if n~=block then return false end
	end
	return true
end

function Audition:render(music,audio)
	local ok,accepted=pcall(feed,self,music,audio)
	if ok and accepted then return true end
	warn("Studio stream stopped. Falling back to live parts.",accepted)
	return false
end

function Audition:pause()
	-- Drain already queued frames. Do not advance the musical cursor.
	self.stalled=0
end

function Audition:destroy()
	self.group:Destroy()
end

return Audition
