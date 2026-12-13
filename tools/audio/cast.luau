-- Offline excerpt from the packed audition. Play the first window, then
-- cut between short exchanges. No dialogue or mix timings are copied here.
local r=require("@lune/roblox")
local fs=require("@lune/fs")

return function(scripts,shared,loadModule,music,audio)
	local Relief=loadModule(shared.Relief)
	local Shift=loadModule(shared.NightShift)
	local Concourse=loadModule(scripts.Concourse)
	local Book=loadModule(shared.Voicebook)
	local run={mode="concourse",level={},vault={},age=0}
	local eye=r.CFrame.new(0,3.881,4.3)
	local block,rate=256,48000
	local dt=block/rate
	local out=buffer.create(96*rate*4)
	local n=0
	local desk
	local function advance(seconds,action,fade)
		local steps=math.ceil(seconds/dt)
		for i=1,steps do
			if run.mode=="concourse" then
				local s=desk.stop
				if s.time>0 or desk.rang or action then
					s:step(dt,0,0,0,0,if i==1 and action then {action} else {})
				end
				Concourse.sound(desk,dt,eye.Position,true)
			else
				run.age+=dt
				audio:update(dt,0,1)
			end
			music:update(run,{},audio,dt,{})
			local left,right=music.preview:mix(music,audio,eye)
			for j=0,block-1 do
				local gain=if fade then (1-((i-1)*block+j)/(steps*block))^2 else 1
				buffer.writei16(out,n*4,math.round(buffer.readf32(left,j*4)*32767*gain))
				buffer.writei16(out,n*4+2,math.round(buffer.readf32(right,j*4)*32767*gain))
				n+=1
			end
		end
	end
	local function exchange(id,platform,intro)
		local shift=Shift.load(Shift.revisit(id))
		run.shift,run.mode=shift,"concourse"
		if platform then shift.number+=3 end
		local s=Relief.enter(shift)
		if not intro then
			s:confirm()
			s:step(s.response+s.talkFor,0,0,0,0,{})
		end
		audio:reset()
		desk={stop=s,step=0,audio=audio,heard=s.cue,punch=s.read}
		print(string.format("%.2f   %s   %s",n/rate,s.title,s.kind))
		if intro then
			advance(s.talkFor+.13)
			advance(s.response+.01,"start")
			advance(s.talkFor+.24)
		end
		advance(dt,"bell")
		for i=1,#s.exchange do
			assert(s.turn==i and music.speech.clip==s.take)
			advance(if i==#s.exchange then s.talkFor+.61 else s.nextAt-s.time+dt)
		end
	end

	exchange(1,false,true)
	exchange(1,true)
	run.mode,run.age="results",0
	run.shift.number,run.shift.options=5,{1,2}
	advance(Book.lines[desk.stop.file.home].ms/1000+.67)
	exchange(3,false)
	exchange(4,false)
	exchange(5,true)
	exchange(6,false)
	exchange(8,false)
	advance(1.8,nil,true)
	local trim=buffer.create(n*4)
	buffer.copy(trim,0,out,0,n*4)
	fs.writeFile("dist/Cast.pcm",buffer.tostring(trim))
	print("Night clerks",n/rate,"seconds")
end
