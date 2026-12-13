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
					assert((localPose.Position-rest.Position).Magnitude<.0001 and localPose.LookVector:Dot(rest.LookVector)>.9999,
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
		send(key.R) tick(4)
		if id~=0 then send(if id==5 then key.V else key.Two) tick(21) end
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
	-- Totality has a clear center approach. Check both cuffs through
	-- the pane and through a shot while the wrists are still yielding.
	send(key.M) tick()
	for _=1,3 do send(key.Right) tick() end
	assert(session.level.scene=="eclipse")
	send(key.Space) tick(4)
	for _,id in {0,2,5} do
		send(key.R) tick(4)
		if id~=0 then send(if id==2 then key.Two else key.V) tick(22) end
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
	send(key.M) tick()
	for _=1,3 do send(key.Left) tick() end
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
