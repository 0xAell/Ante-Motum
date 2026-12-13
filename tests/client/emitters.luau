-- Exercise the live art bindings from the Rojo place, including the
-- unprivileged path, a cancelled bake and every high-detail silhouette.
local roblox = require("@lune/roblox")
local V, C = roblox.Vector3, roblox.CFrame

-- The first frame carries an impulse. Recovery, case flight and the next
-- impulse must agree even when the render loop subdivides time differently.
local function response(workspace,scripts,loadModule,shell)
	-- Keep the legacy timings as stress inputs without loading retired art.
	local function style(id)
		return shell.style(id) or shell.style(0)
	end
	local effects=loadModule(scripts.Discharge)
	local parent=roblox.Instance.new("Folder")
	parent.Parent=workspace
	local model=effects.new(parent)
	local count=#parent:GetDescendants()
	local function compare(a,b)
		assert(math.abs(a-b)<.000001)
	end
	local function sequence(id,hz)
		model:reset()
		local samples={}
		local elapsed=0
		local function step(t)
			while elapsed+1/hz<t do
				elapsed+=1/hz
				model:advance(1/hz)
				model:render(C.identity,C.new(0,0,-1),true)
			end
			model:advance(t-elapsed)
			model:render(C.identity,C.new(0,0,-1),true)
			elapsed=t
		end
		for i=1,27 do
			local at=(i-1)/15
			step(at)
			model:launch({frame=id,id=i,gun="pulse"},style(id))
			assert(model.offset>0 and model.heat==1 and model.hue==style(id).glow)
			step(at)
			step(at+.048)
			compare(model.heat, math.exp(-.048*31))
			local slot=model.slots[model.index]
			local cf=slot.core.CFrame
			assert(cf.X>.35 and slot.core.Transparency==0)
			model:advance(0)
			model:render(C.identity,C.new(0,0,-1),true)
			assert(slot.core.CFrame==cf)
			local pitch,yaw=model:camera(1):ToOrientation()
			assert(math.abs(pitch)<.024 and math.abs(yaw)<.012)
			table.insert(samples,{model.offset,model.roll,cf.X,cf.Y,cf.LookVector.Z,pitch,yaw,model.age})
		end
		step(3.2)
		assert(model:collectCell() and model.collect==1)
		step(3.25)
		assert(not model:collectCell())
		compare(model.collect,1-.05/.32)
		model:advance(0)
		compare(model.collect,1-.05/.32)
		step(3.4)
		compare(model.collect,.375)
		step(3.53)
		assert(model.collect==0 and model.energy==0)
		assert(model.offset==0 and model.roll==0 and model.heat==0 and model:camera(0)==C.identity)
		for _,slot in model.slots do assert(slot.core.Transparency==1) end
		return samples
	end
	for id=0,6 do
		local expected=sequence(id,240)
		for _,hz in {20,30,60,144} do
			local result=sequence(id,hz)
			for i,row in expected do
				for j,value in row do compare(value,result[i][j]) end
			end
		end
	end
	-- Every pair of keys has its own travel, even as case recoil overlaps.
	model:reset()
	for beat=1,3 do
		model:launch({frame=6,id=beat,beat=beat,gun="pulse"},style(6))
		for j=1,beat do compare(model.keys[j],(beat-j)/15) end
		model:advance(1/15)
	end
	model:advance(.02)
	assert(not model.keys[1] and model.keys[2] and model.keys[3])
	model:reset()
	assert(not model.keys)
	-- A string has one closing stroke, independent of how frames divide
	-- the hand time. Neither a draw nor a retry can emit a stale one.
	for id=0,6 do
		for _,hz in {20,30,60,144,240} do
			model:reset()
			local count=0
			for j=1,27 do
				model:launch({frame=id,id=j,gun="pulse"},style(id))
				local energy=model.energy
				assert(energy>0 and energy<=1 and model.sweep==0)
				model:advance(0)
				assert(model.energy==energy and not model.settled)
				model:advance(1/15)
				assert(not model.settled and model.energy<energy)
			end
			for _=1,hz do
				model:advance(1/hz)
				if model.settled then
					assert(model.sweep<.33 and model.energy>0)
					count+=1
				end
			end
			assert(count==1 and model.energy==0 and model.sweep==0)
		end
	end
	model:launch({frame=0,id=19,gun="prism"},shell.style(0))
	model:render(C.identity,C.new(0,0,-1),true)
	model:advance(1/20)
	local shoulder=model:camera(0)
	local spent=model.slots[model.index]
	assert(shoulder~=C.identity and spent.time>0)
	model.handoff=.39
	model:seat()
	assert(not model.handoff and model.offset==0 and model.heat==0)
	assert(model:camera(0)==shoulder and spent.time>0)
	model.handoff=.39
	model:launch({frame=2,id=20,gun="pulse"},shell.style(2))
	assert(not model.handoff and model.frame==2 and model.heat==1 and model.energy>0)
	model:reset()
	assert(model.velocity==0 and model.spin==0 and model:camera(1)==C.identity and model.age==1 and model.energy==0 and not model.settled)
	assert(#parent:GetDescendants()==count)
	for _,slot in model.slots do
		for _,part in slot.parts do assert(part.Transparency==1 and not part.CanQuery) end
	end
	parent:Destroy()
	print("Seven discharge responses, 27-shot overlaps, frozen cells, pause and reset agree at 20–240 Hz")
end

local function reflections(workspace,scripts,loadModule)
	local group=roblox.Instance.new("Folder")
	group.Parent=workspace
	local audio=loadModule(scripts.Audio).new(group)
	-- Land on alternating sides. Slowing releases the extra voice.
	local initial=#group:GetDescendants()
	for frame=0,6 do
		local previous=audio.cursor.click
		audio:stride(V.zero,V.xAxis,1,1,0,frame)
		local left=audio.banks.knock[audio.cursor.knock].origin.Position
		assert(left.X<0 and left.Y<0 and previous==audio.cursor.click)
		audio:stride(V.zero,V.xAxis,2,1,.89,frame)
		local right=audio.banks.knock[audio.cursor.knock].origin.Position
		assert(left.X==-right.X and left.Y==right.Y)
		local latch=audio.banks.click[audio.cursor.click]
		assert(previous~=audio.cursor.click and latch.delay>0 and latch.origin.Position.X<0)
	end
	assert(initial==#group:GetDescendants())
	audio:reset()
	-- Counter hits can interrupt a turn. No paid-back latch should
	-- survive the refill, even when the hand clock was paused.
	for _, frame in {0,1,2,3,4,6} do
		local s={ammo=0,refill=.79,weapon="pulse"}
		audio:cycle(V.zero,1,frame)
		audio:turn(s)
		local click,knock=audio.cursor.click,audio.cursor.knock
		s.refill=.41
		local cell=V.new(-.33,-.45,-.87)
		audio:turn(s,cell)
		assert((audio.banks.ring[audio.cursor.ring].origin.Position-cell).Magnitude<.0001,"misplaced cell sound")
		if frame==1 then assert(audio.cursor.click~=click) end
		local hold=audio.cursor.ring
		audio:turn(s)
		assert(audio.cursor.ring==hold and audio.cursor.knock==knock)
		s.ammo=5
		audio:turn(s)
		assert(not audio.dial and audio.cursor.knock==knock)
		audio:cycle(V.zero,1,frame)
		s.ammo,s.reload=0,.16
		audio:turn(s)
		assert(not audio.dial and audio.cursor.knock~=knock)
	end
	audio:reset()
	local bank=audio.banks.reflection
	local count=#group:GetDescendants()
	assert(#bank==6)
	audio:reflections(V.zero,-V.zAxis,{frame=5,left=3,right=23})
	local near,far=bank[1],bank[2]
	assert(near.origin.Position.X==-3 and far.origin.Position.X==7)
	assert(near.delay<far.delay and near.gain>far.gain)
	audio:update(.04,0,1)
	assert(near.sound.Playing and not far.sound.Playing)
	local t=near.remaining
	audio:update(0,0,1)
	assert(not near.sound.Playing and near.remaining==t)
	audio:update(.06,0,1)
	assert(near.sound.Playing and far.sound.Playing)
	audio:reset()
	-- The maximum-rate Spindle still leaves room for its own echoes.
	for i=1,27 do
		local pair=audio.cursor.reflection%#bank+1
		for j=pair,pair+1 do
			assert(bank[j].remaining==0 and bank[j].delay<=0)
		end
		audio:reflections(V.zero,-V.zAxis,{frame=1,left=40,right=2,overprint=i%4==0})
		for _=1,8 do audio:update(1/120,1,1) end
	end
	audio:reset()
	audio:update(1,0,1)
	for _,v in bank do assert(not v.sound.Playing and v.delay==0) end
	assert(count==#group:GetDescendants())
	-- At full cadence the player still owns the front and body. Neither
	-- three simultaneous fractures nor hostile shots can steal those.
	local voices={}
	local attacks={}
	for frame=0,6 do
		local event={gun=if frame==5 then "noon" else "pulse",frame=frame,id=7,focus=1,cells=6}
		local function trigger()
			audio:release(V.zero,event)
			local body=audio.banks.body[audio.cursor.body]
			local edge=audio.banks.edge[audio.cursor.edge]
			assert(body.sound.Playing and edge.sound.Playing)
			return body.pitch,edge.start
		end
		audio:reset()
		local pitch,start=trigger()
		if frame==6 then
			local prior=0
			for beat=1,3 do
				event.beat,event.id=beat,6+beat
				local note=trigger()
				assert(note>prior)
				prior=note
				audio:update(1/15,1/15,1)
			end
			event.beat,event.id=nil,7
		end
		assert(not voices[pitch])
		voices[pitch]=true
		event.gun=if frame==5 then "noon" else "prism"
		local nextPitch,nextStart=trigger()
		assert(pitch==nextPitch and nextStart==start)
		event.overprint=true
		assert(trigger()<pitch)
		audio:reset()
		local p,s=trigger()
		assert(p==pitch*.81 and s==start)
		audio:update(.031,0,.25)
		local v=audio.banks.body[audio.cursor.body]
		assert(v.sound.PlaybackSpeed>0 and v.sound.PlaybackSpeed<pitch*.25)
		audio:afterglow(V.zero,frame,.6)
		assert(audio.banks.bloom[audio.cursor.bloom].remaining>0)
	end
	audio:reset()
	for i=1,27 do
		for _,kind in {"body","edge","wash"} do
			local bank=audio.banks[kind]
			local nextVoice=bank[audio.cursor[kind]%#bank+1]
			assert(nextVoice.remaining==0 and (nextVoice.delay or 0)<=0)
		end
		audio:release(V.zero,{frame=1,id=i,gun="pulse",cells=27-i})
		local v=audio.banks.body[audio.cursor.body]
		for j=1,3 do
			audio:fracture(V.new(j,0,0),true)
			audio:note("crack",V.new(-j,0,0),1.3,.4,.22,-.4)
		end
		assert(v.sound.Playing and v.origin.Position==V.zero)
		attacks[audio.banks.edge[audio.cursor.edge].start]=true
		for _=1,8 do audio:update(1/120,0,1) end
	end
	local variations=0
	for _ in attacks do variations+=1 end
	assert(variations==4)
	-- Flyby moves with the round, drops in pitch on the far side,
	-- follows the room to silence, and survives pausing at half speed.
	audio:reset()
	local stream=audio.banks.stream[1]
	audio:update(.4,1,1)
	audio:flyby(.4,-V.xAxis,1,1)
	assert(stream.sound.Playing and stream.origin.Position==-V.xAxis)
	local high=stream.sound.PlaybackSpeed
	audio:update(0,0,1)
	audio:flyby(0,V.xAxis,1,-1)
	assert(not stream.sound.Playing and stream.origin.Position==-V.xAxis)
	audio:update(.05,1,.5)
	audio:flyby(.05,V.xAxis,1,-1)
	assert(stream.sound.Playing and stream.origin.Position==V.xAxis and stream.sound.PlaybackSpeed<high*.5)
	for _=1,60 do
		audio:update(1/60,0,1)
		audio:flyby(1/60,V.xAxis,1,-1)
	end
	assert(not stream.sound.Playing)
	audio:reset()
	audio:update(.5,1,1)
	audio:flyby(.5,nil,12,0)
	assert(not stream.sound.Playing)
	audio:reset()
	assert(count==#group:GetDescendants())
	for _,pool in audio.banks do
		for _,v in pool do assert(not v.sound.Playing and v.remaining==0 and v.delay==0) end
	end
	print("Seven voices, flight, time stop, precision clusters, fast fire, pitch and silent cuts verified")
	group:Destroy()
	print("Stereo returns, pause, 27-shot reuse and reset verified")
end

-- Check both the visible pieces and the actual vertex colors. A white
-- MeshPart instance can otherwise mask an accidentally saturated surface.
local function neutral(color)
	return color.R==color.G and color.R==color.B
end

local function finish(model,geometry)
	for _,p in model:GetDescendants() do
		if p:IsA("BasePart") then
			assert(neutral(p.Color), p.Name)
			if p:IsA("MeshPart") then
				local dark,total=0,0
				for _,face in geometry:shape(p).t do
					assert(neutral(face.tint))
					if face.tint.R<=.32 then dark+=1 end
					total+=1
				end
				assert(dark>total*.94)
			end
		end
	end
end

-- Project the entire exhibit, including the separate lower group, across
-- a revolution. Check the narrower of the two inventory viewports.
local function fit(model,style,geometry)
	local points={}
	for _,p in model:GetChildren() do
		if p:IsA("MeshPart") then
			for _,v in geometry:shape(p).v do table.insert(points,p.CFrame*v) end
		elseif p.Transparency<1 then
			for i=0,7 do
				local extent=V.new(i%2-.5,math.floor(i/2)%2-.5,math.floor(i/4)-.5)
				table.insert(points,p.CFrame*(p.Size*extent))
			end
		end
	end
	local maxX,maxY=0,0
	for i=0,31 do
		local a=.32+i*math.pi/16
		local tail=math.sin(a)
		local eye=V.new(-math.cos(a),.156-.128*math.max(0,tail),tail)
		local cam=C.lookAt(style.display+eye*style.distance,style.display)
		for _,v in points do
			local p=cam:PointToObjectSpace(v)
			local top=-p.Z*math.tan(math.rad(11))
			assert(top>0)
			maxX=math.max(maxX,math.abs(p.X)*193/(548*top))
			maxY=math.max(maxY,math.abs(p.Y)/top)
		end
	end
	assert(maxX<.94 and maxY<.977 and maxY>.67,style.name.." framing")
end

return function(workspace,scripts,loadModule,geometry)
	reflections(workspace,scripts,loadModule)
	local art=loadModule(scripts.Art)
	local shell=loadModule(scripts.EmitterShell)
	response(workspace,scripts,loadModule,shell)

	local function exercise(id)
		local style=shell.style(id)
		local rig=art.hands(workspace,id)
		local model=rig.model
		local parts=model:GetChildren()
		local detail=shell.get(id)
		if detail then assert(#parts<100) end
		assert(#parts<220)
		local exhibit=art.exhibit(workspace,{frame=id,capacity=7,grade=3})
		finish(exhibit,geometry)
		fit(exhibit,style,geometry)
		exhibit:Destroy()
		local function pose(width,zoom,kick,amount,reload,heat)
			return rig:pose(C.identity,if id==5 then "noon" else "pulse",kick,0,0,0,false,width,0,amount,true,
				zoom,reload,0,true,4,{heat=heat,collect=heat,energy=heat,sweep=.3,chorus=true})
		end
		for _,width in {.49,1} do
			for rank=1,3 do
				rig.grade=rank
				local mount=pose(width,1,0,3,0,0)
				assert(math.abs(mount.X)<.0001 and math.abs(mount.Y)<.0001)
				assert((rig:muzzle()-mount*style.tip).Magnitude<.00001)
				finish(model,geometry)
				local sum,n=V.zero,0
				for _,p in parts do
					if p.Name=="Sightline" then sum+=p.Position n+=1 end
				end
				assert(n==2 and math.abs(sum.X)<.0001 and math.abs(sum.Y)<.045)
				local anchor=if id==0 then model.Return else model.Sightline
				local rest,origin=anchor.CFrame,rig:muzzle()
				local active=pose(width,1,.74,2,0,1)
				assert((active:PointToObjectSpace(anchor.Position)-mount:PointToObjectSpace(rest.Position)).Z>.06)
				assert((rig:muzzle()-active*style.tip).Magnitude<.00001)
				assert(rig:muzzle().Y>origin.Y+.06)
				finish(model,geometry)
				pose(width,1,0,3,0,0)
				assert(anchor.CFrame==rest)
			end
			if id==5 then
				for n=0,3 do
					pose(width,1,0,n,0,0)
					for j=1,3 do
						assert((model["Sun "..j].Material==roblox.Enum.Material.Neon)==(j<=n))
						local strip,cover=model["Reserve "..j],model["Shutter "..j]
						assert((strip.Color.R>.5)==(j<=n))
						local relative=strip.CFrame:ToObjectSpace(cover.CFrame)
						assert((relative.LookVector.Y>.2)==(j<=n))
					end
				end
			else
				for _,zoom in {0,1} do
					local last,mid,contact,bend
					local hand,trace=model["Thumb tip"],model["Cell trace 2"]
					local home=pose(width,zoom,0,3,0,0)
					local seat=home:PointToObjectSpace(trace.Position)
					assert(trace.Transparency==1)
					for j=0,120 do
						local root=pose(width,zoom,0,0,1-j/120,0)
						local v=root:PointToObjectSpace(hand.Position)
						if last then assert((v-last).Magnitude<.088,"jump in hand pose") end
						local thumb=hand.CFrame.LookVector
						if bend then assert(thumb:Dot(bend)>.965,"thumb snapped during recharge") end
						bend=thumb
						if j>=34 and j<=90 then
							local link=trace.CFrame:ToObjectSpace(hand.CFrame)
							contact=contact or link
							assert((link.Position-contact.Position).Magnitude<.0001 and (link.UpVector-contact.UpVector).Magnitude<.0001)
						end
						if j==60 then
							mid=hand.CFrame
							assert(trace.Transparency<.1 and (root:PointToObjectSpace(trace.Position)-seat).Magnitude>.36)
						end
						assert(v.Y<-.24)
						last=v
					end
					pose(width,zoom,0,0,.5,0)
					assert(hand.CFrame==mid)
					local back=pose(width,zoom,0,3,0,0)
					assert(trace.Transparency==1 and (back:PointToObjectSpace(trace.Position)-seat).Magnitude<.00001)
				end
			end
		end
		assert(#model:GetChildren()==#parts)
		rig:destroy()
	end

	local function noon()
		local rig=art.hands(workspace,5)
		local model=rig.model
		local count=#model:GetChildren()
		-- Frame the lift as a fraction of screen height at full focus.
		-- The longer arc clears the center to the right and settles
		-- before the next normal release. Each pair returns sooner.
		local holder=roblox.Instance.new("Folder")
		local response=loadModule(scripts.Discharge).new(holder)
		for _,power in {0,1,2} do
			response:reset()
			response:launch({frame=5,id=1,gun="noon",zenith=if power>0 then power else nil},shell.style(5))
			local delay=if power>0 then .033 else .055
			response:advance(delay)
			local mount=rig:pose(C.identity,"noon",response.offset,0,0,0,false,1,0,2,false,1,0,response.roll)
			local view=response:camera(1)
			local bead=view:PointToObjectSpace(mount*V.new(0,-.024,-.934))
			local rear=view:PointToObjectSpace(mount.Position)
			local span=2*math.tan(math.rad(38))/1.70
			local frontLift=bead.Y/(-bead.Z*span)
			local rearDip=rear.Y/(rear.Z*span)
			assert(bead.X>0 and rear.X>bead.X and rear.Y<0)
			if power==0 then
				assert(frontLift>.25 and frontLift<.27)
				assert(rearDip>.14 and rearDip<.17)
			else
				assert(frontLift>.12 and frontLift<.20)
			end
			response:advance((if power>0 then .2 else .375)-delay)
			assert(math.abs(response.offset)<.04)
		end
		holder:Destroy()
		-- Exercise every hand tick, including a random access jump from
		-- rest back into the middle of a wind as in the replay viewer.
		local fx={heat=0,winding=0,zenith=6}
		for _,width in {.44,1} do
			local prev,glove,mid,rest
			local function pose(w,n,focus)
				fx.winding,fx.zenith=w,n
				rig:pose(C.identity,"noon",0,0,0,0,false,width,0,n,false,focus,0,0,false,0,fx)
				return model["Zenith dial"]
			end
			for i=144,0,-1 do
				local dial=pose(i/144,6,0)
				local lens=dial["Hour 1"].Position
				if prev then assert((lens-prev).Magnitude<.054) end
				prev=lens
				if i==72 then
					glove=model["Winding hand"]
					mid=glove.Thumb.CFrame
					assert((glove.Palm.Position-(dial["Hour 1"].Position+dial["Hour 4"].Position)*.5).Magnitude<.30)
				end
				if i==144 then rest=dial["Hour 6"].Color end
				for j,limit in {88,69,50} do
					assert((dial["Hour "..j*2].Color~=rest)==(i<=limit))
					assert((model["Sun "..j].Material==roblox.Enum.Material.Neon)==(i<=limit))
				end
			end
			assert(not glove.Parent and #model:GetChildren()==count+1)
			for n=6,0,-1 do
				local dial=pose(0,n,1)
				assert(math.abs(rig:muzzle().X)<.0001 and math.abs(model.Sightline.Position.Y+.018)<.0001)
				for j=1,6 do assert((dial["Hour "..j].Color~=rest)==(j<=n)) end
				for _,p in dial:GetChildren() do assert(p.Position.Y<-.025) end
			end
			local dial=pose(.5,6,0)
			assert(glove.Parent==model and glove.Thumb.CFrame==mid)
			rig:pose(C.identity,"noon",0,0,0,0,false,width,0,3,false,1,0,0,false,0)
			assert(not glove.Parent and not dial.Parent and #model:GetChildren()==count)
		end
		rig:destroy()
	end

	local designs={0,2,5}
	geometry.limit=0
	for _,id in designs do
		shell.request(id)
		assert(not shell.get(id))
		exercise(id)
	end
	noon()
	shell.clear()
	geometry.limit=nil
	geometry.pauseAt=geometry.builds+1
	local request=coroutine.create(function() shell.request(0) end)
	assert(coroutine.resume(request) and not shell.get(0) and geometry.live==1)
	shell.clear()
	assert(coroutine.resume(request) and geometry.live==0 and not shell.get(0))
	geometry.pauseAt=nil

	-- Fail after the first part has finished. Only complete models can
	-- be cached, and a cancelled second part must release the first.
	geometry.limit=1
	shell.request(2)
	assert(not shell.get(2) and geometry.live==0)
	shell.clear()
	geometry.limit=nil
	for id,count in {[5]=2,[2]=3} do
		geometry.pauseAt=geometry.builds+count
		local pending=coroutine.create(function() shell.request(id) end)
		assert(coroutine.resume(pending) and not shell.get(id) and geometry.live==count)
		shell.clear()
		assert(coroutine.resume(pending) and geometry.live==0 and not shell.get(id))
	end
	geometry.pauseAt=nil
	local start=geometry.builds
	for _,id in designs do
		shell.request(id)
		local record=assert(shell.get(id))
		assert(record.faces>1000 and record.faces<10000)
		exercise(id)
		shell.request(id)
		assert(record==shell.get(id))
	end
	noon()
	for _,old in {1,3,4,6} do
		shell.request(old)
		assert(not shell.get(old) and not shell.style(old))
	end
	assert(geometry.builds==start+7 and geometry.live==7)
	shell.clear()
	assert(geometry.live==0)
	print("Three monochrome silhouettes, visible sights, timed movement, replays, loadout framing and solid fallbacks verified")
end
