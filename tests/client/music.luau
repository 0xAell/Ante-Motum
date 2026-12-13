-- Exercise the same conductor in live, imported and embedded playback modes.
local r = require("@lune/roblox")
local function stubStem()
	local s={TimeLength=96,TimePosition=0,IsLoaded=true}
	function s:Play() self.started=(self.started or 0)+1 end
	function s:Stop() self.started=nil end
	function s:Pause() self.paused=true end
	function s:Resume() self.paused=false end
	return s
end

local function materialTails(music,sfx,bank)
	local session={mode="play",level={scene="bindery"},vault={},paused=false}
	local frame={clock=0}
	local function mode(name)
		session.mode=name
		music:update(session,frame,sfx,1/60,{})
	end
	mode("play")
	for _,recorded in {false,true} do
		bank.IsLoaded=recorded
		local reference
		for _,hz in {5,30,60,120,240} do
			sfx:reset()
			sfx:spill(r.Vector3.zero)
			local shard=sfx.banks.glass[sfx.cursor.glass]
			local sheet=sfx:note("paper",r.Vector3.zero,1,.5,.3,0)
			local note=sfx:note("tone",r.Vector3.zero,1,.5,.3,0)
			local function advance(clock)
				for _=1,hz/5 do sfx:update(1/hz,clock,1) end
			end
			-- A delayed contact starts partway through a 200 ms frame.
			-- Its pitch and decay should agree with high refresh rates.
			advance(0)
			assert(shard.sound.Playing and shard.sound.PlaybackSpeed<.75*shard.pitch)
			assert(sheet.sound.PlaybackSpeed<.4*sheet.pitch and note.sound.PlaybackSpeed==note.pitch)
			assert(sheet.duration-sheet.remaining<.13)
			local frozen={shard.remaining,shard.sound.PlaybackSpeed,sheet.remaining}
			sfx:update(0,0,1)
			assert(not shard.sound.Playing and shard.remaining==frozen[1])
			advance(1)
			assert(shard.sound.Playing and shard.sound.PlaybackSpeed>frozen[2])
			assert(note.sound.Playing==recorded)
			table.insert(frozen,shard.remaining)
			table.insert(frozen,sheet.remaining)
			if reference then
				for i,value in frozen do assert(math.abs(value-reference[i])<1e-5) end
			end
			reference=frozen
			for i=1,18 do sfx:update(.05,i%2,1) end
			advance(0)
			advance(0)
			assert(sfx.pressure==0 and sfx.wind.Volume>0 and sfx.wind.Playing)
			for _=1,3 do advance(0) end
			assert(not sfx.wind.Playing and not shard.sound.Playing and not sheet.sound.Playing)
		end
	end
	sfx:reset()
	local sheet=sfx:note("paper",r.Vector3.zero,1,.5,.3,0)
	sfx:update(.024,0,1)
	assert(math.abs(sheet.sound.PlaybackSpeed-sheet.pitch)<1e-6)
	sfx:update(.1,0,1)
	assert(sheet.sound.PlaybackSpeed<.5*sheet.pitch)
	-- Reusing a slot for a clerk's paper must clear the old rate.
	mode("concourse")
	for _=1,#sfx.banks.paper do sfx:note("paper",r.Vector3.zero,1,.5,.3,0) end
	sfx:update(.15,0,1)
	assert(math.abs(sheet.sound.PlaybackSpeed-sheet.pitch)<1e-6)
	mode("replay")
	sfx:update(.1,0,.25)
	assert(math.abs(sheet.sound.PlaybackSpeed-.25*sheet.pitch)<1e-6)
	sfx:reset()
	bank.IsLoaded=false
	mode("title")
	print("Glass and paper | 24 ms attacks, late contact, freeze, pause, flow, rapid reversals and replay at 5–240 Hz")
end

return function(scripts,loadModule)
	local notes=loadModule(scripts.Arrangement)
	local times,count,used=0,0,{}
	for _,e in notes do
		assert(e[1]>=times and e[1]<96000 and e[2]>=1 and e[2]<=4 and e[3]>=1 and e[3]<=10 and e[5]>0)
		times=e[1]
		used[e[2]]=true
	end
	assert(#notes==1040 and used[1] and used[2] and used[3] and used[4])
	local offices=loadModule(scripts.Departments)
	local seen={}
	local previous=0
	for _,event in offices.parts do
		local layer=event[2]
		assert(event[1]<96000 and event[1]>=previous and layer>4 and layer<=12)
		previous=event[1]
		seen[layer]=(seen[layer] or 0)+1
	end
	assert(#offices.locations==8 and #offices.balances==8)
	for i,loc in offices.locations do
		assert(seen[i+4]>100 and loc[2]==(i-1)%4)
	end
	local cues=loadModule(scripts.Cues)
	local occupied={}
	for _,cue in cues do
		for i=cue[1],cue[1]+cue[2]-1 do
			assert(i>=0 and i<41 and not occupied[i])
			occupied[i]=true
			count+=1
		end
	end
	assert(count==41)
	local comfort=loadModule(scripts.Comfort).new()
	local music=loadModule(scripts.Music).new(comfort)
	local host=r.Instance.new("Folder")
	local sfx=loadModule(scripts.Audio).new(host,comfort)
	assert(sfx.music==music)
	for kind in sfx.banks do assert(kind=="stream" or cues[kind]) end

	local run={mode="title",level={},vault={},shift={concourse={}}}
	local frame={clock=1,wave=3}
	local function advance(n)
		for _=1,n do music:update(run,frame,sfx,1/60,{}) end
	end
	-- The A at 575 ms must survive a 200 ms hitch in frozen room time.
	run.mode,frame.clock="play",0
	advance(33)
	music:update(run,frame,sfx,.2,{})
	local function heldKey()
		for _,v in music.pool do
			if v.age and v.layer==1 and math.abs(v.sound.PlaybackSpeed-440/390)<1e-5 and v.sound.Playing then return v end
		end
	end
	local key=heldKey()
	assert(key and math.abs(key.age-.175)<1e-6 and key.sound.Volume>0)
	assert(math.abs(key.sound.TimePosition-(.006+.175*440/390))<1e-5)
	music.stems={stubStem(),stubStem(),stubStem(),stubStem()}
	advance(1)
	assert(music.playing and not heldKey())
	music.stems[3].IsLoaded=false
	advance(1)
	key=heldKey()
	assert(not music.playing and key and math.abs(key.age-(music.time-.575))<1e-6)
	for _,part in music.stems do assert(not part.started) end
	music.stems[3].IsLoaded=true
	advance(1)
	assert(music.playing and not heldKey())
	for _,part in music.stems do assert(part.TimePosition==music.time) end
	music.stems[3].TimeLength=94
	advance(1)
	assert(not music.playing and heldKey())
	music.stems={}
	run.mode,frame.clock="title",1
	advance(45)
	assert(music.levels[1]>.31 and music.levels[2]==0 and music.levels[3]==0)
	assert(music.cursor>0 and not music.playing and music.pool[1].sound.SoundGroup==comfort.bus)
	run.mode="play"
	advance(100)
	assert(music.levels[2]>.18 and music.levels[3]>.18)
	music:update(run,frame,sfx,1/60,{{kind="kill"}})
	assert(music.duck>.3)
	frame.clock=0
	advance(60)
	assert(music.levels[2]<.001 and music.levels[3]<.001 and music.levels[1]>.14)
	run.mode,run.shift.concourse.read="concourse",true
	advance(120)
	assert(music.levels[4]>.23 and music.levels[1]<.061 and music.time>5)
	local pos=music.time
	run.vault.open=true
	advance(20)
	run.vault.open=false
	run.mode,run.paused="replay",true
	advance(6)
	assert(music.paused and music.time==pos)
	-- A paused highlight keeps only the room's music audible. Even
	-- embedded playback must never advance a suspended material cue.
	run.still={}
	local blocks=0
	music.preview={
		render=function(_,score,cues)
			assert(score==music and not cues)
			blocks+=1
			return true
		end,
		pause=function() end,
	}
	frame.clock=1
	advance(60)
	assert(not music.paused and music.time>pos and music.levels[1]>.12)
	assert(music.levels[2]<.001 and music.levels[3]<.001 and blocks==60)
	music:update(run,frame,sfx,0,{})
	assert(music.paused and blocks==60)
	music.preview,run.still=nil,nil
	frame.clock=0
	run.paused=false
	music.time,music.index=95.99,#notes-1
	advance(1)
	assert(music.time<.01 and music.index==3 and not music.paused)

	-- Do not bring in a half-loaded recording or let loops drift apart.
	music.stems={stubStem(),stubStem(),stubStem(),stubStem()}
	music.stems[2].IsLoaded=false
	advance(3)
	assert(not music.playing and not music.stems[1].started)
	music.stems[2].IsLoaded=true
	advance(1)
	assert(music.playing)
	for _,stem in music.stems do assert(stem.started==1 and stem.TimePosition==music.time) end
	music.stems[4].TimePosition=11
	advance(61)
	assert(music.stems[4].TimePosition==music.stems[1].TimePosition)
	run.paused=true
	advance(2)
	assert(music.stems[1].paused)
	run.paused=false
	advance(1)
	assert(not music.stems[2].paused and music.stems[1].started==1)
	-- The active floor follows the same musical position after a retry,
	-- a missing recording and an actual pause, including the last bank slot.
	run.mode="play"
	frame.clock=0
	for i,loc in offices.locations do
		run.level={scene=loc[3]}
		advance(54)
		assert(music.levels[i+4]>.12 and music.levels[2]<.002 and music.levels[3]<.002)
		assert(music.airOn and music.air.Volume>0 and music.air.Playing and music.air.SoundGroup==comfort.bus)
	end
	local office=stubStem()
	office.TimeLength=384
	music.rooms[12]=office
	music.stems[1].TimePosition=75
	advance(1)
	assert(music.tracking[12] and office.TimePosition==363)
	advance(145)
	assert(not music.airOn and not music.air.Playing and office.started==1)
	run.vault.open=true
	advance(1)
	assert(office.paused)
	run.vault.open=false
	advance(1)
	assert(not office.paused)
	office.IsLoaded=false
	advance(2)
	assert(not music.tracking[12] and music.air.Playing and not office.started)
	run.mode="title"
	advance(145)
	assert(not music.airOn)
	local bank={IsLoaded=true,TimeLength=82,SoundId="rbxassetid://100001"}
	music.loads.Materials=bank
	for i=1,5 do
		sfx:note("body",r.Vector3.zero,1,.5,.25,-.2)
		local voice=sfx.banks.body[sfx.cursor.body]
		local start=20+2*((i-1)%4)
		assert(voice.sound.SoundId==bank.SoundId and voice.sound.PlaybackRegionsEnabled)
		assert(voice.sound.PlaybackRegion.Min==start and voice.sound.PlaybackRegion.Max<start+2)
		assert(math.abs(voice.sound.TimePosition-start-.04)<.0001)
	end
	bank.IsLoaded=false
	sfx:note("body",r.Vector3.zero,1,.5,.25,-.2)
	local rebound=sfx.banks.body[sfx.cursor.body]
	assert(not rebound.sound.PlaybackRegionsEnabled and rebound.sound.SoundId~=bank.SoundId)
	sfx:reset()
	materialTails(music,sfx,bank)

	-- A block that straddles both a page edge and the end of the loop.
	local folder=r.Instance.new("Folder")
	for _,name in {"Room","Motion","Pressure","Window","Materials","Air","Lobby","Transit","Voices"} do
		local x=r.Instance.new("Folder")
		x.Name,x.Parent=name,folder
	end
	local monitor=loadModule(scripts.Audition).new(folder)
	local a,b=buffer.create(96000),buffer.create(96000)
	buffer.writei16(a,96000-4,20000)
	buffer.writei16(a,96000-2,-20000)
	buffer.writei16(b,0,-20000)
	buffer.writei16(b,2,20000)
	monitor.layers[1].cache={[191]=a,[0]=b}
	monitor.cursor=96*48000-128
	music.levels={1,0,0,0}
	local lft,rgt=monitor:mix(music,nil,r.CFrame.identity)
	assert(buffer.len(lft)==256*4 and monitor.cursor==128)
	assert(buffer.readf32(lft,127*4)>.1 and buffer.readf32(rgt,127*4)<-.1)
	assert(buffer.readf32(lft,128*4)<-.1 and buffer.readf32(rgt,128*4)>.1)
	monitor.layers[4].cache[0]=b
	music.levels={0,0,0,1}
	monitor.cursor=0
	comfort:mix(3)
	lft,rgt=monitor:mix(music,nil,r.CFrame.identity)
	for offset=0,1020,4 do
		assert(buffer.readf32(lft,offset)==0 and buffer.readf32(rgt,offset)==0)
	end
	comfort:mix(2)
	monitor.cursor=0
	lft,rgt=monitor:mix(music,nil,r.CFrame.identity)
	assert(buffer.readf32(lft,0)<0 and buffer.tostring(lft)==buffer.tostring(rgt))
	local officePage=buffer.create(48000)
	buffer.writei16(officePage,0,20000)
	monitor.layers[12].cache[576]=officePage
	music.levels=table.create(12,0)
	music.levels[12]=1
	monitor.cursor,monitor.lowL,monitor.lowR=0,0,0
	monitor.gains[4]=0
	lft,rgt=monitor:mix(music,nil,r.CFrame.identity)
	assert(buffer.readf32(lft,0)>0 and buffer.tostring(lft)==buffer.tostring(rgt))
	local writer={frames=0}
	function writer:Space() return 4096-self.frames end
	function writer:Write(buffers)
		assert(#buffers==2 and buffer.len(buffers[1])==1024 and buffer.len(buffers[2])==1024)
		self.frames+=256
		return 256
	end
	monitor.writer=writer
	assert(monitor:render(music,nil) and writer.frames==2048)
	assert(monitor:render(music,nil) and writer.frames==2048)
	-- A voice spans two half-second PCM pages and ends halfway through
	-- the output block. Adjacent speech must never bleed across a cue.
	local first,second=buffer.create(48000),buffer.create(48000)
	buffer.writei16(first,47998,22000)
	buffer.writei16(second,0,-22000)
	buffer.writei16(second,2,22000)
	monitor.voices.cache={[0]=first,[1]=second}
	monitor.gains=table.create(12,0)
	music.levels=table.create(12,0)
	music.speech.cursor,music.speech.limit=23999,24001/48000
	comfort:mix(1)
	lft,rgt=monitor:mix(music,nil,r.CFrame.identity)
	assert(buffer.readf32(lft,0)>.1 and buffer.readf32(lft,4)<-.1)
	assert(buffer.readf32(lft,8)==0 and buffer.tostring(lft)==buffer.tostring(rgt))
	assert(music.speech.cursor==24001)
	folder:Destroy()
	music:destroy()
	assert(comfort.music==nil)
	comfort:destroy()
	host:Destroy()
	print("Eight departments, continuous air, score phrases, booth reply, partial imports, 41 cuts, synchronized loops, mute and stereo blocks verified")
end
