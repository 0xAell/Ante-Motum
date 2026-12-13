-- Watch the hands driven by the packed client. A held grip must be
-- rigid relative to the case, even when the two arms change direction.
return function(session,camera,V2,key,device,keys,input,press,switch,tick,run,gui,geometry,client,moveMouse)
	local view,render=nil,client.render
	client.render=function(self,...)
		view=self
		render(self,...)
	end
	local function send(k)
		switch(device.Keyboard)
		press(k)
	end
	local function startWith(id)
		send(key.R) tick(4)
		if id~=0 then send(if id==5 then key.V else key.Two) tick(22) end
		assert(view.hands.frame==id)
	end
	local function observe()
		local held=view.grip
		local palms,liners,cuffs={},{},{}
		for _,p in view.hands.model:GetChildren() do
			if p.Name=="Palm" then palms[p]=held:ToObjectSpace(p.CFrame)
			elseif p.Name=="Cuff" then table.insert(cuffs,p)
			elseif p.Name=="Sleeve" and p.Size.X<2 then table.insert(liners,p) end
		end
		assert(#cuffs==#liners and #cuffs==(if view.hands.frame==5 then 1 else 2))
		local last={}
		assert(next(palms))
		return function(locked)
			for i,liner in liners do
				local joint=liner.Position-liner.CFrame.RightVector*(liner.Size.X*.5)
				assert((joint-cuffs[i].Position).Magnitude<.0001,"gap between wrist and sleeve")
			end
			for palm,rest in palms do
				if locked then
					local localPose=view.grip:ToObjectSpace(palm.CFrame)
					assert((localPose.Position-rest.Position).Magnitude<.0001 and localPose.LookVector:Dot(rest.LookVector)>.9999
						and localPose.UpVector:Dot(rest.UpVector)>.9999,
						"palm slipped on the grip")
				end
				local p=camera.CFrame:ToObjectSpace(palm.CFrame)
				local a=last[palm]
				if a then
					assert(p.LookVector:Dot(a.LookVector)>.97 and p.UpVector:Dot(a.UpVector)>.97,"abrupt grip rotation")
				end
				last[palm]=p
			end
		end
	end
	send(key.Space) tick(4)
	for _,id in {0,2,5} do
		startWith(id)
		moveMouse(V2.new(1.427/.0027,0)) tick(12)
		local check=observe()
		keys[key.W]=true
		for _=1,111 do run.callback(1/240) check(true) end
		assert(session.sim.handPose.cruise>.84)
		if id==2 then
			-- Catch the outgoing grip while the incoming Noon is already
			-- equipped in the simulation. It must finish its own stride.
			send(key.V)
			for _=1,11 do run.callback(1/240) check(false) end
			assert(view.hands.frame==2 and session.sim.weapon=="noon")
		else
			switch(device.MouseButton1) press(nil)
			for _=1,16 do run.callback(1/240) check(true) end
			input.InputEnded:fire({UserInputType=device.MouseButton1})
			assert(session.sim.shotsFired==1)
		end
		keys[key.W]=nil
	end
	-- Reverse halfway up and halfway down while the room is still.
	-- Measure the change in visible velocity on both sides of each
	-- press in camera space, independent of the changing field of view.
	for _,id in {0,2,5} do
		startWith(id)
		tick(18)
		local check=observe()
		local before=camera.CFrame:ToObjectSpace(view.grip).Position
		local velocity=before*0
		local function move(raise,count,turn)
			if raise then switch(device.MouseButton2) press(nil)
			else input.InputEnded:fire({UserInputType=device.MouseButton2}) end
			for i=1,count do
				run.callback(1/240)
				check(true)
				local p=camera.CFrame:ToObjectSpace(view.grip).Position
				local v=(p-before)*240
				if turn and i==1 then
					assert(v:Dot(velocity)>0 and (v-velocity).Magnitude<2.6,
						"grip reversed in one frame")
				end
				velocity,before=v,p
			end
		end
		move(true,if id==0 then 24 elseif id==2 then 26 else 18)
		move(false,60,true)
		move(true,60)
		move(false,if id==0 then 18 elseif id==2 then 22 else 14)
		move(true,60,true)
		move(false,60)
		assert(session.sim.zoom==0 and not session.sim.handFocus)
	end
	print("All three grips hold palm contact and wrist velocity through six focus reversals")
	-- Totality has a clear center approach. Check both cuffs through
	-- the pane and through a shot while the wrists are still yielding.
	send(key.M) tick()
	for _=1,3 do send(key.Right) tick() end
	assert(session.level.scene=="eclipse")
	send(key.Space) tick(4)
	for _,id in {0,2,5} do
		startWith(id)
		if id==2 then switch(device.MouseButton2) press(nil) tick(18) end
		local check=observe()
		keys[key.W]=true
		local fired,peak,glass=false,0,false
		for _=1,158 do
			run.callback(1/240)
			check(true)
			local s=session.sim
			local brace=s.handPose.brace
			peak=math.max(peak,brace)
			if brace>.5 and not fired then
				assert(not s.panes[1])
				for _,piece in view.debris.active do
					if piece.sheet and piece.sheet.core then glass=true break end
				end
				switch(device.MouseButton1) press(nil)
				input.InputEnded:fire({UserInputType=device.MouseButton1})
				fired=true
			end
		end
		keys[key.W]=nil
		if id==2 then input.InputEnded:fire({UserInputType=device.MouseButton2}) end
		assert(peak>.86 and fired and glass and session.sim.shotsFired==1)
	end
	-- In Lightwell the opening shot arrives on axis. Follow the same
	-- grip through focus, impact, the fall, reverse and a fresh duck.
	-- Compare in camera space so the camera roll can't hide a wrist snap.
	send(key.M) tick()
	send(key.Left) tick()
	send(key.Space) tick(4)
	local samples=0
	for _,rate in {30,60,120,240} do
		-- Allow the wider roll on the way down. Use limits per second
		-- so a one-frame jump is easier to catch at high frame rates.
		local turn,roll=math.cos(math.rad(210)/rate),math.cos(math.rad(270)/rate)
		for _,id in {0,2,5} do
			startWith(id)
			tick(35)
			local check=observe()
			local prior=camera.CFrame:ToObjectSpace(view.grip)
			local function follow(seconds,untilLoss)
				for _=1,math.floor(seconds*rate) do
					run.callback(1/rate)
					check(true)
					local pose=camera.CFrame:ToObjectSpace(view.grip)
					assert(view.hands.frame==id and (pose.Position-prior.Position).Magnitude*rate<12,
						"grip jumped during Retake")
					assert(pose.LookVector:Dot(prior.LookVector)>turn and pose.UpVector:Dot(prior.UpVector)>roll,
						"grip snapped during Retake")
					prior=pose
					samples+=1
					if untilLoss and session.mode=="dead" then break end
				end
			end
			switch(device.MouseButton2) press(nil)
			follow(.35)
			keys[key.Space]=true
			follow(3,true)
			assert(session.mode=="dead" and session.retake)
			keys[key.Space]=nil
			input.InputEnded:fire({UserInputType=device.MouseButton2})
			follow(.65)
			send(key.F)
			follow(1)
			assert(session.waiting)
			switch(device.MouseButton2) press(nil)
			follow(.33)
			keys[key.C]=true
			follow(.12)
			assert(not session.waiting and session.mode=="play" and session.sim.crouch>0)
			keys[key.C]=nil
			input.InputEnded:fire({UserInputType=device.MouseButton2})
		end
	end
	print("Retake |",samples,"frames of palm contact and wrist travel on three grips at 30–240 Hz")
	send(key.M) tick()
	for _=1,2 do send(key.Left) tick() end
	send(key.Space) tick(4)
	local size=camera.ViewportSize
	camera.ViewportSize=V2.new(390,844)
	send(key.R) tick(5)
	send(key.T) tick(45)
	assert(gui.AnteMotumHands.Enabled)
	send(key.Two)
	tick(6)
	local function hidden(id)
		assert(view.hands.frame==id)
		local height=math.tan(math.rad(camera.FieldOfView*.5))
		local width=height*camera.ViewportSize.X/camera.ViewportSize.Y
		for _,p in view.hands.model:GetChildren() do
			if not p:IsA("MeshPart") then continue end
			local pose=camera.CFrame:ToObjectSpace(p.CFrame)
			for _,v in geometry:shape(p).v do
				local point=pose*v
				assert(math.abs(point.X)>=-point.Z*width or point.Y<=point.Z*height,"visible handoff")
			end
		end
	end
	hidden(0)
	run.callback(1/240)
	hidden(2)
	camera.ViewportSize=size
	send(key.M) tick()
	client.render=render
	assert(session.mode=="title")
	print("Continuous grips, both cuff seams, running fire, shooting through glass, Noon swap and portrait handoff verified")
end
