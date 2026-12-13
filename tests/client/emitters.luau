-- Exercise the live art bindings from the Rojo place, including the
-- unprivileged path, a cancelled bake and every high-detail silhouette.
local roblox = require("@lune/roblox")
local V, C = roblox.Vector3, roblox.CFrame

-- The first frame carries an impulse. Recovery, case flight and the next
-- impulse must agree even when the render loop subdivides time differently.
local function response(workspace,scripts,loadModule,shell)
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
			model:launch({frame=id,id=i,gun="pulse"},shell.style(id))
			assert(model.offset>0 and model.heat==1 and model.hue==shell.style(id).glow)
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
		model:launch({frame=6,id=beat,beat=beat,gun="pulse"},shell.style(6))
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
				model:launch({frame=id,id=j,gun="pulse"},shell.style(id))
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
		audio:turn(s)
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

-- Cuff and fingertip centers must clear the solid envelope of the
-- frame as the palm leaves the guard and tucks under the side dial.
local function checkGrip(rig,style)
	local sample={Palm=.09,["Thumb tip"]=.056,Cuff=.106,Ring=.125,Gauntlet=.165,Knuckle=.043,Finger=.042,Thumb=.058}
	local points={}
	for name,radius in sample do points[rig.model:FindFirstChild(name)]=radius*radius end
	local function gap(p,w,top,bottom,near,far)
		local dx=math.max(0,math.abs(p.X)-w)
		local dy=math.max(0,bottom-p.Y,p.Y-top)
		local dz=math.max(0,far-p.Z,p.Z-near)
		return dx*dx+dy*dy+dz*dz
	end
	for _,width in {1,.49} do
		for _,focus in {0,1} do
			for k=0,120 do
				local origin=rig:pose(C.identity,"pulse",0,0,0,0,false,width,0,0,false,focus,1-k/120,0,false,0)
				local mount=origin*style.seat
				for part,limit in points do
					local p=mount:PointToObjectSpace(part.Position)
					local dist=math.min(gap(p,.159,-.2,-.406,.36,-.33),gap(p,.114,-.253,-.398,-.33,-.91))
					assert(dist>limit,`grip {rig.frame} {part.Name} at {k}`)
				end
				if k==60 then
					local stem=rig.model["Spindle stem"]
					assert((stem.Position-rig.model["Flux dial"].Position).Magnitude>.22)
				end
			end
		end
	end
end

return function(workspace, scripts, loadModule, geometry)
	reflections(workspace,scripts,loadModule)
	local art = loadModule(scripts.Art)
	local shell = loadModule(scripts.EmitterShell)
	response(workspace,scripts,loadModule,shell)
	local function exercise(id)
		local rig = art.hands(workspace, id)
		local model = rig.model
		local parts = model:GetChildren()
		assert(#parts < 220)
		local function pose(zoom, ammo, recharge, width, hot)
			rig:pose(C.new(), "pulse", 0, 0, 0, 0, false, width or 1, 0, ammo, hot, zoom, recharge or 0, 0)
			local sum, n, lit, strips = V.zero, 0, 0, 0
			for _, part in parts do
				if part.Name == "Sightline" then
					sum += part.Position
					n += 1
				elseif part.Name == "Readout" then
					strips += 1
					if part.Color.R > .15 or part.Color.G > .15 then lit += 1 end
				end
			end
			assert(n == 2 and strips == 14)
			assert(lit == (if ammo == 8 then 13 elseif ammo == 7 then 9 else 12))
			return sum / n
		end
		if id>0 then
			local lens=pose(1,7)
			local metal=model["Flux dial"].Color
			for _,rank in {2,3,1} do
				rig.grade=rank
				assert(pose(1,7)==lens and #model:GetChildren()==#parts)
				local lit=0
				for _,p in parts do
					if p.Name:match("^Inlay %d$") and p.Material==roblox.Enum.Material.Neon then lit+=1 end
				end
				assert(lit==2*rank and (model["Flux dial"].Color==metal)==(rank==1))
				local exhibit=art.exhibit(workspace,{frame=id,capacity=7,grade=rank})
				assert(exhibit["Flux dial"].Color==model["Flux dial"].Color)
				exhibit:Destroy()
			end
			rig.grade=nil
		end
		if id==6 then
			local keys,measures={},{}
			for _,p in parts do
				if p.Name=="Key" then table.insert(keys,p) end
				if p.Name=="Measure" then table.insert(measures,p) end
			end
			assert(#keys==6 and #measures==6)
			local function animate(beat)
				local d={heat=0,offset=0,roll=0,age=1,keys={[beat]=.022}}
				rig:pose(C.new(),"pulse",0,0,0,0,false,1,0,7,false,1,0,0,false,0,d)
			end
			animate(0)
			local rest={}
			for i,p in keys do rest[i]=p.Position end
			local base=measures[1].Color
			for beat=1,3 do
				animate(beat)
				for i,p in keys do
					local active=math.ceil(i/2)==beat
					assert(((p.Position-rest[i]).Magnitude>.02)==active)
					assert((measures[i].Color~=base)==active)
				end
			end
		end
		-- All frames have independent marks for stored Triptych energy,
		-- including the solid model seen while a mesh request is pending.
		for energy = 0,4 do
			rig:pose(C.new(),"pulse",0,0,0,0,false,1,0,7,true,0,0,0,true,energy)
			for j = 1,4 do
				local mark = assert(model:FindFirstChild("Reservoir "..j))
				assert((mark.Material == roblox.Enum.Material.Neon) == (j <= energy))
				local x,y,z = mark.Position.X, mark.Position.Y, -mark.Position.Z
				local height = z*math.tan(math.rad(38))
				assert(z > 0 and math.abs(x)<height*16/9 and math.abs(y)<height, "charge off screen "..id)
			end
		end
		local hip = pose(0, 8)
		assert(model["Reservoir 1"].Material == roblox.Enum.Material.SmoothPlastic)
		assert(hip.X > .5 and math.abs(hip.Y) < .11 and rig:muzzle().Z < -1.5)
		if id==0 then
			local u=.5+hip.X/(-hip.Z*2*math.tan(math.rad(38))*16/9)
			assert(math.abs(u-.66)<.01, "hip framing")
		end
		local lens = model.Glass.Transparency
		assert(model.Foil.Position.Y < -20)
		local function aligned(width)
			local eye = pose(1, 7, 0, width, true)
			assert(math.abs(eye.X) < .0001 and math.abs(eye.Y) < .0001 and eye.Z < -.5)
			assert(model.Glass.Transparency > lens and model.Foil.Position.Y > -1)
			assert(model.Ring.Material == roblox.Enum.Material.Neon)
		end
		aligned(.49)
		aligned(1)
		if id==0 then
			local span=shell.style(id).width/(-pose(1,7,0,1,true).Z*math.tan(math.rad(27)))
			assert(span>.20 and span<.23,"focused window width / viewport height")
		end
		-- The counter reuses its fourteen strips. Both loops meet in the
		-- middle and changing patterns restores every size and position.
		local saved={}
		for _,part in parts do
			if part.Name=="Readout" then saved[part]={part.Size,part.CFrame} end
		end
		local mount=rig:pose(C.identity,"pulse",0,0,0,0,false,1,0,7,true,1,0,0,false,0,{chorus=true,heat=0})
		local center=0
		for part in saved do
			local screen=mount*(shell.style(id).counter or C.identity)
			local near=screen:PointToObjectSpace(part.Position)
			assert(part.Color.G>.5 and math.abs(near.X)<.031 and math.abs(near.Y+.16)<.014)
			if math.abs(near.X)<.009 then center+=1 end
		end
		assert(center==4)
		aligned(1)
		for part,prior in saved do
			assert(part.Size==prior[1] and part.CFrame==prior[2])
		end
		-- At the highest lift the dot still looks through the glass. Use
		-- the returned frame so the test includes the pitch of the bezel.
		local styles = shell.style(id)
		local name = ({"Louver","Second hand","Feather","Tooth"})[id]
		local piece = if name and shell.get(id) then model:FindFirstChild(name) else nil
		local function sample(kick,width,twist)
			local mount=rig:pose(C.identity,"pulse",kick,0,0,0,false,width,0,7,false,1,0,twist)
			local base = mount:PointToObjectSpace(V.zero)
			local ray = mount:VectorToObjectSpace(V.new(0,0,-1))
			for _,z in {-.054,.054} do
				local p=base+ray*((z-base.Z)/ray.Z)
				assert(math.abs(p.X)<styles.width-.03 and math.abs(p.Y)<styles.height*.88-.016,"occluded center")
			end
			return if piece then mount:ToObjectSpace(piece.CFrame) else nil
		end
		for _,width in {1,.49} do
			local rest=sample(0,width,0)
			local peak=sample(1,width,.53)
			sample(1,width,-.53)
			sample(-.13,width,0)
			if name and shell.get(id) then
				assert((rest.Position-peak.Position).Magnitude>.001 or rest.UpVector:Dot(peak.UpVector)<.9999,name)
				assert(sample(0,width,0)==rest)
			end
		end
		aligned(1)
		local plate = model["Pulse plate"].CFrame
		rig:pose(C.new(),"pulse",.55,0,0,0,false,1,0,7,true,1,0,.19)
		assert((model["Pulse plate"].Position-plate.Position).Magnitude>.08)
		aligned(1)
		assert(model["Pulse plate"].CFrame==plate)
		-- Stored Triptych energy and residual light can change independently.
		local function vent(energy,sweep,charge)
			local d={age=.21,energy=energy,sweep=sweep,heat=0}
			rig:pose(C.identity,"pulse",0,0,0,0,false,1,0,7,true,1,0,0,false,charge,d)
			local luminous=roblox.Enum.Material.Neon
			assert((model["Reservoir 1"].Material==luminous)==(charge>0))
			local lit=0
			for _,p in parts do
				if p.Name=="Vent" and p.Material==luminous then lit+=1 end
			end
			return lit
		end
		assert(vent(1,0,4)==3)
		assert((plate.Position-model["Pulse plate"].Position).Magnitude>.04)
		assert(vent(1,0,0)==3)
		assert(vent(.54,.63,0)<3)
		assert(vent(0,0,0)==0 and model["Pulse plate"].CFrame==plate)
		-- Reflected gold crosses the lower edge, the counter and then
		-- the hub, without shifting the glass or adding a reserve light.
		local function collect(value)
			local d={age=1,heat=0,collect=value}
			rig:pose(C.identity,"pulse",0,0,0,0,false,1,0,7,true,1,0,0,false,0,d)
		end
		collect(0)
		local lensColor,hubColor,center=model.Glass.Color,model.Flux.Color,rig:muzzle()
		collect(.5)
		assert(model.Glass.Color~=lensColor and model.Flux.Color==hubColor)
		collect(.16)
		assert(model.Glass.Color==lensColor and model.Flux.Color~=hubColor)
		assert(model["Reservoir 1"].Material~=roblox.Enum.Material.Neon and rig:muzzle()==center)
		collect(0)
		assert(model.Flux.Color==hubColor)
		local dial = model["Flux dial"].Position
		pose(1, 0, .5)
		assert(model.Ring.Material == roblox.Enum.Material.SmoothPlastic)
		assert((model["Flux dial"].Position - dial).Magnitude > .1)
		pose(1, 0, 1)
		assert((model["Flux dial"].Position - dial).Magnitude < .0001)
		local pad=model["Thumb tip"]
		local function wind(progress,width)
			rig:pose(C.identity,"pulse",0,0,0,0,false,width,0,0,false,0,1-progress,0)
			local disk=model["Flux dial"].Position
			local thumb=(pad.Position-disk).Magnitude
			if progress==.5 then
				assert(disk.Z<-.76 and disk.Z>-1.3 and math.abs(disk.X)<.19)
				assert(thumb<.115 and pad.Position.Z>disk.Z,"loose thumb "..id)
			end
			return disk
		end
		for _,width in {.49,1} do
			local start=wind(0,width)
			local last=start
			for t=1,60 do
				local p=wind(t/60,width)
				assert((last-p).Magnitude<.22,"dial jumped "..id)
				last=p
			end
			assert((last-start).Magnitude<.0001)
			local atHalf=wind(.5,width)
			wind(.82,width)
			assert(wind(.5,width)==atHalf)
		end
		if id>0 then checkGrip(rig,styles) end
		if id==1 then
			for n=0,7 do
				rig:pose(C.identity,"pulse",0,0,0,0,false,1,0,n,false,1,if n==0 then 1 else 0,0)
				local bright=0
				for _,p in parts do
					if p.Name=="Scale" and p.Color.G>.6 then bright+=1 end
				end
				assert(bright==math.min(6,n))
			end
		elseif id==2 then
			local edge=model.Crescent
			pose(0,7)
			assert(edge.Transparency==1)
			local at=pose(1,7)
			assert(edge.Transparency<.35)
			local span=styles.width/(-at.Z*math.tan(math.rad(38))/2.59)
			assert(span>.50 and span<.55)
		elseif id==4 then
			for k=0,20 do
				sample(k/20,1,.35)
				assert(model.Star.Position.Y<-.023)
			end
		end
		if id==0 then
			-- Check the swept centers of the left glove and cuff against
			-- the clock's outer cylinder through the entire recharge.
			local hub=loadModule(scripts.Origin).hub
			local limits={Gauntlet=.18,Porcelain=.14,Ring=.14,Palm=.145,["Thumb tip"]=.075}
			for _,width in {1,.49} do
				for _,focus in {0,1} do
					for k=0,120 do
						local origin=rig:pose(C.identity,"pulse",0,0,0,0,false,width,0,0,false,focus,1-k/120,0,false,0)
						local face=origin*styles.seat*hub
						for name,clearance in limits do
							local p=face:PointToObjectSpace(model:FindFirstChild(name).Position)
							local radial=math.max(0,math.sqrt(p.X*p.X+p.Y*p.Y)-.216)
							local depth=math.max(0,math.abs(p.Z)-.19)
							assert(radial^2+depth^2>clearance^2,"clock clearance "..name.." at "..k)
						end
					end
				end
			end
			local links={}
			local function clock(age,heat)
				local state={age=age,heat=heat}
				local origin=rig:pose(C.identity,"pulse",0,0,0,0,false,1,0,8,false,0,0,0,false,0,state)
				local frames={}
				for i,p in links do frames[i]=origin:ToObjectSpace(p.CFrame) end
				return frames
			end
			for _,p in parts do
				if p.Name=="Link" then table.insert(links,p) end
			end
			assert(#links==7)
			local rest=clock(1,0)
			local mid=clock(.036,.4)
			assert((rest[4].Position-mid[4].Position).Magnitude>.04)
			assert(clock(.036,.4)[4]==mid[4])
			local complete=clock(.073,0)
			for i,cf in rest do assert(complete[i]==cf) end
		end
		assert(#model:GetChildren() == #parts)
		rig:destroy()
	end

	local function noon()
		local rig=art.hands(workspace,5)
		local model=rig.model
		local count=#model:GetChildren()
		assert(count<145 and model:FindFirstChild("Vambrace"))
		for _,width in {.44,1} do
			for n=0,3 do
				local mount=rig:pose(C.identity,"noon",0,0,0,0,false,width,0,n,false,1,0,0,false,0)
				assert(math.abs(mount.X)<.0001 and math.abs(mount.Y)<.0001)
				assert(math.abs(model.Bead.Position.Y+.009)<.0001)
				assert(math.abs(model.Ivory.Position.Y)<.002 and model.Gnomon.Position.Y<-.23)
				assert(math.abs(rig:muzzle().X)<.0001 and rig:muzzle().Z < -1.91)
				for i=1,3 do
					assert((model["Sun "..i].Material==roblox.Enum.Material.Neon)==(i<=n))
				end
				local rest=model.Pointer.CFrame
				local low=rig:muzzle()
				local crest=model.Crest.Color
				rig:pose(C.identity,"noon",0,0,0,0,false,width,0,n,false,1,0,0,false,0,{heat=0,collect=.82})
				assert(model.Crest.Color~=crest and model.Pointer.CFrame==rest)
				for i=1,3 do assert((model["Sun "..i].Material==roblox.Enum.Material.Neon)==(i<=n)) end
				rig:pose(C.identity,"noon",.91,0,0,0,false,width,0,n,false,1,0,.36,false,0,{heat=.7})
				assert(rig:muzzle().Y>low.Y+.05 and model.Pointer.CFrame~=rest)
				rig:pose(C.identity,"noon",0,0,0,0,false,width,0,n,false,1,0,0,false,0)
				assert(model.Pointer.CFrame==rest)
			end
		end
		assert(#model:GetChildren()==count)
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
			local bead=view:PointToObjectSpace(model.Bead.Position)
			local rear=view:PointToObjectSpace(mount.Position)
			local span=2*math.tan(math.rad(38))/1.70
			local frontLift=bead.Y/(-bead.Z*span)
			local rearDip=rear.Y/(rear.Z*span)
			assert(bead.X>0 and rear.X>bead.X and rear.Y<0)
			if power==0 then
				assert(frontLift>.24 and frontLift<.26)
				assert(rearDip>.14 and rearDip<.17)
			else
				assert(frontLift>.12 and frontLift<.19)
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
				assert(math.abs(rig:muzzle().X)<.0001 and math.abs(model.Bead.Position.Y+.009)<.0001)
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

	geometry.limit = 0
	for _, id in {0,1,2,3,4,6} do
		shell.request(id)
		assert(not shell.get(id))
		exercise(id)
	end
	shell.request(5)
	assert(not shell.get(5))
	noon()
	shell.clear()
	geometry.limit = nil
	geometry.pauseAt = geometry.builds + 1
	local request = coroutine.create(function() shell.request(1) end)
	assert(coroutine.resume(request) and not shell.get(1) and geometry.live == 1)
	shell.clear()
	assert(coroutine.resume(request) and geometry.live == 0 and not shell.get(1))
	geometry.pauseAt = nil

	local start = geometry.builds
	for _, id in {0,1,2,3,4,6} do
		shell.request(id)
		local record = assert(shell.get(id))
		assert(record.faces > 1000 and record.faces < 12000)
		exercise(id)
		shell.request(id)
		assert(record == shell.get(id))
	end
	shell.request(5)
	assert(shell.get(5) and shell.get(5).faces<8000)
	noon()
	assert(geometry.builds == start + 7 and geometry.live == 7)
	shell.clear()
	assert(geometry.live == 0)
	print("Six primary models, Noon and their solid fallbacks align in both aspect ratios, count down and recover without rebaking")
end
